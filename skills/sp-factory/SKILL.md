---
name: sp-factory
description: Use only when your human partner or a scheduled task explicitly runs /sp-factory — runs one foreman pass over the org backlog
argument-hint: <owner>/factory [--dry-run]
disable-model-invocation: true
---

# sp-factory — Foreman

Run with: $ARGUMENTS

If `$ARGUMENTS` appears literally above, take the inputs from the message
that invoked this skill.

**Announce:** "factory foreman: <owner>/factory" (add "— dry run" with
`--dry-run`).

<HARD-GATE>
Never dispatch to, or run the foreman on, an environment listed in
placement.never. Every dispatch carries an explicit worker environmentId
taken from factory.json. With no free worker, leave the issue untouched
for the next run: whenNoWorker is "wait", never a fallback to the
caller's machine and never a dispatch without environmentId. If this
environment is not the worker marked "foreman": true, stop — unless
--dry-run, which computes and reports without labeling or dispatching.
</HARD-GATE>

One pass: find work, place each item on a worker, claim it, dispatch it,
report, end. The foreman never runs an issue itself and never waits for a
worker.

Every label, marker, branch name and comment format comes from
[protocol.md](protocol.md). Do not paraphrase a marker.

## Inputs

| Input | Form | When missing |
|---|---|---|
| Policy repo | `<owner>/factory` | Required. Without it there is no policy: say so and stop. |
| Dry run | `--dry-run` | A real run. |

**Dry run** computes everything and writes nothing: no clone, no project,
no label, no comment, no dispatch, no status comment. The report says what
would have happened.

## Harness

Dispatch needs an adapter. The only one is [Adapter: T3](#adapter-t3).
In any other harness, stop before Step 1 with
"sp-factory: no dispatch adapter for this harness". This holds with
`--dry-run` too: counting live runs needs the adapter.

## Steps

### 1. Who am I

Read this environment's id and keep it. Step 2 checks it right after the
policy is read.

### 2. Policy

Read `factory.json` at the policy's current head, and pin that SHA:

```bash
sha=$(gh api repos/<owner>/factory/commits/HEAD --jq .sha)
gh api "repos/<owner>/factory/contents/factory.json?ref=$sha" --jq .content | base64 -d
```

Every claim comment and every dispatch of this run uses that SHA.

Fields used:

| Field | Use |
|---|---|
| `workers[]`: `env`, `label`, `tags`, `maxParallel`, `foreman` | The fleet. `env` is the worker's environmentId. |
| `placement.never` | Environment ids that are never a worker and never run the foreman. |
| `placement.whenNoWorker` | Must be `"wait"`. |
| `placement.projectRoot` | The expected layout, for documentation only. Never used as a path: each worker's factory root is resolved in Step 3. |
| `limits.maxParallel`, `limits.maxPerRepo` | Fleet and per-repo caps. |
| `models.spec` | The dispatched run's model, unless the repo overrides it. |
| `profiles`, `exclude` | Backlog filters. |

Then check, in this order:

1. This environment is in `placement.never`: stop, even with `--dry-run`.
   Write nothing.
2. Not exactly one `workers[]` entry has `foreman: true`: stop and report
   why.
3. This environment is not the `workers[]` entry with `foreman: true`, and
   this is not `--dry-run`: stop.
4. `version` is not `1`, `placement.whenNoWorker` is not `"wait"`, or the
   policy has no `limits` or no `models.spec`: stop and report why.
5. One foreman at a time. A foreman thread is a thread on this
   environment titled `factory: foreman`, or starting with
   `factory: foreman ` (for example `factory: foreman (webhook)`), in
   status `preparing`, `queued`, `starting` or `running`.
   - This run's own thread is unknown, or is not a foreman thread: stop,
     write nothing, and report "a real run needs a foreman thread: title
     the scheduled task `factory: foreman`". Run it from that task (its
     run-now button counts). A manual run elsewhere is invisible to the
     other runs, so it must not write.
   - Another foreman thread is live: stop, write nothing, and report
     "another foreman run is live" with its thread, however old it is.
     When its last update is more than 2 hours old, add "possibly stuck:
     stop it by hand".
   - The lookup fails, or a page of it cannot be read: stop, write
     nothing, and report "single-run check incomplete".
   - With `--dry-run`, report what these checks found and go on.

### 3. Fleet preflight

A `workers[]` entry without `env` has capacity 0, reported "no env".
Never make a dispatch call without an explicit environmentId.

For each `workers[]` entry whose `env` is not in `placement.never`:

- Follow [Preflight](../sp-worker-check/SKILL.md#preflight). A worker that
  fails it has capacity 0 for this run. Report the reason.
- Resolve the worker's factory root, an absolute path: the parent
  directory of the worker's `factory` home project, the project whose
  repository identity is `github.com/<owner>/factory`. A worker without
  that project has capacity 0, reported "no factory home project (run
  sp-worker-check)".
- List live factory runs on the worker: runs titled
  `factory: <owner>/<repo>#<n>` in status `preparing`, `queued`,
  `starting` or `running`. A run that ended its turn to wait for a PR wake
  is not live and holds no slot. Do this on every worker whose thread list
  can be read, even one that failed preflight or has capacity 0: its live
  runs count toward `limits.maxPerRepo` and the fleet cap. A worker whose
  thread list cannot be read has unknown live runs. Report it.
- Free slots: 0 for a worker with capacity 0; otherwise the worker's
  `maxParallel` minus its live runs, never below 0.
- Last dispatch: the creation time of the worker's newest run titled
  `factory: <owner>/<repo>#<n>`, in any status, settled or not. None if
  the worker has no such run. Placement uses it to rotate. If the lookup
  fails or a page cannot be read, Last dispatch is "unknown", never None:
  report it.

A dispatch is allowed only while the fleet's live runs, all workers
together, are fewer than `limits.maxParallel`. Every dispatch of this run
counts as a live run, on its worker and for its repo, from then on.

### 4. Queues

Read the claimed issues once:

```bash
gh search issues --owner <owner> --label ai-in-progress --state open \
  --limit 1000 --json repository,number,title,labels \
  -- -label:needs-human
```

For each one, read its comments
(`gh api --paginate repos/<owner>/<repo>/issues/<n>/comments`) and its
events (`gh api --paginate repos/<owner>/<repo>/issues/<n>/events`). Find
the latest `claim`, `plan`, `decomposition` and `children` comments by
their markers, read the work branch head
(`gh api "repos/<owner>/<repo>/git/matching-refs/heads/factory/<n>-"`),
and decide whether its gate is open
([protocol.md](protocol.md#open-gate)). Labels do not decide it: an issue
whose `awaiting-plan-approval` was swapped for `plan-approved` still has an
open gate.

An issue with a live run titled `factory: <owner>/<repo>#<n>` is never
resumed or revised. Its run is still going, often because your human
partner continued it in its thread.

Three queues, in priority order:

1. **Resume:** an open gate and `plan-approved`, with a valid
   approval ([protocol.md](protocol.md#approval-validity)). The foreman has
   no checkout, so it checks a plan's two SHA conditions on GitHub:
   - the work branch: `gh api "repos/<owner>/<repo>/git/matching-refs/heads/factory/<n>-"`;
   - `gh api repos/<owner>/<repo>/compare/<sha>...<branch>`: `status` is
     `ahead` or `identical` (the SHA is an ancestor of the head), and no
     entry of `files` is under `docs/superpowers/specs/` or
     `docs/superpowers/plans/`.
   - The compare API lists at most 300 files. With 300 or more, the foreman
     cannot prove the spec and plan unchanged: it dispatches the resume
     anyway, and sp-issue's own `git diff` check decides (a mismatch there
     goes to `needs-human`).
2. **Revision:** an open gate, no valid approval, and human
   feedback after the latest `plan` or `decomposition` comment
   ([protocol.md](protocol.md#human-feedback)).
3. **Backlog:**

   ```bash
   gh search issues --owner <owner> --label ai-ready --state open \
     --sort created --order asc --limit 1000 \
     --json repository,number,title,labels \
     -- -label:ai-in-progress -label:needs-human
   ```

   Then drop, and report each drop with its reason:
   - repos whose name matches an `exclude` glob ("excluded");
   - repos without `"factory": true` in `.superpowers.json` on the default
     branch ("not opted in");
   - repos whose `profile` is missing or is not a key of `profiles`
     ("no profile");
   - issues with an open "blocked by" dependency
     (`gh api repos/<owner>/<repo>/issues/<n>/dependencies/blocked_by`),
     reported as "blocked by #<x>".

   Exactly 1000 results means the search cap was hit. Say so in the report.

   For the overlap hold of Step 5, also read, for each repo with a
   backlog item, every open issue the factory is working on there,
   with or without `needs-human`. Read every page; drop entries that
   carry a `pull_request` key:

   ```bash
   gh api --paginate \
     "repos/<owner>/<repo>/issues?labels=ai-in-progress&state=open&per_page=100"
   ```

   If this lookup fails for a repo, its backlog items are "waiting:
   overlap check incomplete".

Read `.superpowers.json` once per repo per run, for every repo with an item
in any queue:
`gh api repos/<owner>/<repo>/contents/.superpowers.json --jq .content | base64 -d`.
No file means not opted in. Placement reads its `requires`, and dispatch
reads its `models.spec`.

An issue is dispatched at most once per run. An issue found in both the
resume and the revision queue is a resume: resume wins over revision.

### 5. Placement

For each item, in queue order:

- **Overlap hold (backlog only):** two issues that clearly ask for the
  same change must not run side by side. Each would start from a default
  branch without the other's work, and both PRs would make the change.
  - Compare the item with the open `ai-in-progress` issues of the same
    repo (Step 4) and with the backlog items of the same repo that come
    before it in this run, whatever happened to them. Read titles and
    bodies:
    `gh issue view <n> --repo <owner>/<repo> --json title,body,comments`.
  - Hold the item when both clearly ask for the same change, even in
    different apps or places of the repo: for example, titles that differ
    only in the app name. Different requests on the same screen or feature
    are not an overlap. When unsure, do not hold. That rule is only for
    issues that were read: if a read fails, the item is "waiting: overlap
    check incomplete".
  - Release: a comment on the item whose first line is exactly
    `factory: independent of #<x>` turns the hold against #<x> off, and
    only against #<x>: `#12` is not `#123`. Any author counts: the `gh`
    account is shared with your human partner.
  - A held item is "waiting: overlaps #<x>". Leave it untouched: no
    label, no comment. The hold ends once #<x> is closed or no longer
    carries `ai-in-progress`; a later run then places the item. Only when
    #<x>'s PR was merged does the item's worker start from a default
    branch that has #<x>'s change. A hand-back puts #<x> back in the
    backlog, and the comparison with earlier backlog items holds the item
    again, since #<x> is older.
- **Candidates:** the workers of Step 3 (never one in `placement.never`)
  whose `tags` include every tag in the repo's
  `requires`, with a free slot, and with fewer than `limits.maxPerRepo`
  live runs for this repo across the fleet. Runs for a repo are counted by
  the title prefix `factory: <owner>/<repo>#`.
- **Choice:** the least recently dispatched candidate: a worker with no
  Last dispatch first, then the oldest Last dispatch, then `factory.json`
  order. A worker whose Last dispatch is "unknown" ranks after every
  worker whose Last dispatch predates this run, and before any worker
  that already got a dispatch in this run.
- **Reserve:** a worker with `"reserve": true` in `factory.json`.
  Pick a reserve worker only when no other worker is a candidate.
  Among reserve workers the same rotation applies.
- **This run:** every dispatch of this run (with `--dry-run`, every
  would-dispatch) becomes its worker's Last dispatch and takes one of its
  free slots, so two items of one run go to different workers when both
  are candidates.
- **None, or the fleet is at `limits.maxParallel`:** the item is
  "waiting". Leave it untouched and report why (no worker with the tags,
  no free slot, repo at `maxPerRepo`, fleet full, overlaps #<x>).

### 6. Project on the worker

Find the repo's project on the chosen worker:

1. Keep the worker's projects whose repository identity is
   `github.com/<owner>/<repo>`. Identity comes from that key, never from a
   path.
2. Among those, use only the one whose root is `<root>/<repo>`, where
   `<root>` is the worker's factory root from Step 3. The path selects
   among matches and never defines identity.
3. None: clone `<owner>/<repo>` to `<root>/<repo>` on the worker and
   register it as a project. With `--dry-run`, record "would clone" and go
   on.
4. Any failure here is a placement failure: no claim, the slot stays free,
   and it goes in the report.

### 7. Claim

- **New issue:** re-read it first
  (`gh issue view <n> --repo <owner>/<repo> --json state,labels`). It must
  be open, carry `ai-ready`, and carry neither `ai-in-progress` nor
  `needs-human`. Otherwise skip it and report "changed since the search".
  Then:
  1. Create `ai-worker:<label>` if the repo lacks it:
     `gh label create "ai-worker:<label>" --repo <owner>/<repo>` (an
     "already exists" error is fine).
  2. `gh issue edit <n> --repo <owner>/<repo> --add-label ai-in-progress --add-label "ai-worker:<label>"`,
     plus `--remove-label "<old>"` for every other `ai-worker:*` label the
     issue carries (a stale one left by a hand-back).
  3. Post the `claim` comment:
     `gh issue comment <n> --repo <owner>/<repo> --body-file <file>`, the
     body starting with `<!-- sp-factory:claim worker=<label> policy=<sha> -->`.
- **Resume or revision:** re-read it first. It must be open, still have
  an open gate, and not carry `needs-human`. Then remove
  `awaiting-plan-approval` if it carries it, swap `ai-worker:` if the
  worker changed (remove the old one, add `ai-worker:<label>`), and post
  a `claim` comment. That comment closes the gate, so the next run does
  not dispatch it again.
- **A claim that fails partway:** restore the labels this claim changed,
  report it, and do not dispatch.
- **`--dry-run`:** stop here for this item and record what would have
  happened.

### 8. Dispatch

Dispatch to the worker's environment: a new run in the repo's project on
that worker, in a new worktree from `origin/<default-branch>`, titled
`factory: <owner>/<repo>#<n>`, delegated from this foreman run. The model
is the resolved `models.spec`: the repo's `.superpowers.json`
`models.spec` when set, otherwise the policy's
([project-config.md](../sp-init/project-config.md#factory-runs)). The
default branch comes from
`gh repo view <owner>/<repo> --json defaultBranchRef`.

The message is exactly:

```
/superpowers:sp-issue <issue-url> policy=<owner>/factory@<sha> stage=<new|revise|resume>
```

- `<issue-url>`: `https://github.com/<owner>/<repo>/issues/<n>`.
- `stage`: `new` for the backlog, `revise` for a revision, `resume` for a
  resume. It is a hint; the worker reads GitHub and GitHub wins.
- No secrets go in the message.

If the dispatch fails after the claim, undo the claim: restore the labels
as they were before it (a new issue loses `ai-in-progress` and
`ai-worker:<label>`; a resume or revision gets back
`awaiting-plan-approval` if it carried it, and its previous `ai-worker:`).
Delete the `claim` comment the claim posted, so the gate is open again.
Post a `needs-human` comment, with the reason and the hand-back sentence
([protocol.md](protocol.md#hand-back)), only if the undo itself fails. The
slot stays free.

After a successful dispatch, settle the issue's earlier threads
([protocol.md, Threads](protocol.md#threads)): on every worker whose
thread list was read in Step 3, each thread titled exactly
`factory: <owner>/<repo>#<n>` that is not running and is not the run just
launched. A failed settle goes in the report and changes nothing else.
With `--dry-run`, report what would be settled.

### 9. No waiting

The foreman does not track workers after the launch. A worker's outcome is
on GitHub (labels and marked comments) and in its thread's final line. The
next run's report covers it.

### 10. Report

**In the thread,** always:

- dispatched (issue, worker, stage, run link), resumed, revised;
- waiting, and why;
- skipped: excluded, not opted in, no profile, blocked by #<x>, changed
  since the search;
- placement, claim and dispatch failures;
- the fleet table: worker (with "reserve: yes" for a reserve worker),
  preflight (PASS, or FAIL with the reason), live runs, free slots, Last
  dispatch, dispatched this run;
- **Stale claims** (see below);
- **Stuck watches** (see below);
- the backlog size, and the 1000 cap if hit.

With `--dry-run`, the same report in "would" form.

**Stale claims:** from the claimed issues of Step 4, those without an
open gate (and, by the search, without `needs-human`) that have:
- no open PR from `factory/<n>-*`: list the branches with
  `gh api "repos/<owner>/<repo>/git/matching-refs/heads/factory/<n>-"`,
  then `gh pr list --repo <owner>/<repo> --head <branch> --state open --json url`
  for each;
- no `children` comment (a decomposed parent is not stale);
- no live run titled exactly `factory: <owner>/<repo>#<n>`. Dispatches of
  this run count as live.

If the thread list of the worker named by the issue's `ai-worker:<label>`
could not be read (Step 3), its run could be live there unseen: report
the issue as "unknown (<label> unreadable)", never as a stale claim.

**Stuck watches:** from the same issues, those with an open PR from
`factory/<n>-*`, no `pr-ready` comment, and no live run, whose last factory
activity is more than 2 hours old. Last activity is the latest of the PR's
head commit date and its latest comment or review
(`gh pr view <url> --json commits,comments,reviews`). The `gh` account is
shared with your human partner, so any author counts.

**On the "Factory status" issue** (an open issue titled exactly
"Factory status" in `<owner>/factory`; create it on first use), post a
`status` comment, starting with `<!-- sp-factory:status -->`, only when
there is something to act on:

- an unhealthy worker;
- a new `needs-human`: an open issue with `needs-human` whose latest
  `needs-human` comment is newer than the latest `status` comment
  (`gh search issues --owner <owner> --label needs-human --state open --limit 1000 --json repository,number,url`);
- a stale claim;
- a stuck watch;
- a repo flagged for onboarding: an `ai-ready` issue in a repo that is not
  opted in or has no known profile;
- the backlog cap.

Skip the comment when its list is the same as the latest `status`
comment's. Never with `--dry-run`.

Freshness and this dedupe compare only `status` comments. The `fleet`
comments (`<!-- sp-factory:fleet -->`) that sp-worker-check posts on the
same issue are ignored here.

**Overlapping runs:** a cron task and a webhook task can start the
foreman while another run is live. Check 5 of Step 2 stops the second
run before it writes anything. Two runs that start together can both
stop; the next trigger picks the work up. The re-read before the claim
still guards against a double claim.

## Adapter: T3

Used when the T3 tools are available. Every call that takes an
`environmentId` gets it explicitly, from `workers[].env`. Read every page
of a paged list (`cursor`).

| Step | Tool and arguments |
|---|---|
| 1. Who am I | `t3_environment_read()` → `environmentId`. |
| 2. Single run | `t3_thread_list(environmentId: this environment, allProjects: true, titleContains: "factory: foreman", statuses: [preparing, queued, starting, running])`. Keep exact titles as Step 2 says. This run's own thread is the response's `currentThreadId`: it must be in the list; drop it, and use each remaining `updatedAt` for the age. |
| 3. Preflight | As [Preflight](../sp-worker-check/SKILL.md#preflight) says: `t3_environment_links` (linked and answering), `orchestrator_capabilities(environmentId)` (providers without `constraints`, models in the catalog). |
| 3. Live runs | `t3_thread_list(environmentId, allProjects: true, titleContains: "factory: ", statuses: [preparing, queued, starting, running])`. Keep the titles that start with `factory: ` and read `<owner>/<repo>#<n>` from them. |
| 3. Last dispatch | `t3_thread_list(environmentId, allProjects: true, includeSubagents: true, titleContains: "factory: ")`, all statuses, settled or not (`includeSubagents` also lists runs started by the `delegate_task` fallback). Keep titles of the form `factory: <owner>/<repo>#<n>` and take the newest `createdAt`. The list is newest-updated first: once a match is found, stop paging at the first thread whose `updatedAt` is older than the newest `createdAt` found; with no match yet, page with `cursor` to the end. |
| 3. Factory root | `t3_project_list(environmentId)` → the project with `repositoryIdentity.canonicalKey == "github.com/<owner>/factory"`. `<root>` is the parent directory of its `workspaceRoot`. |
| 6. Project | `t3_project_list(environmentId)` → keep `repositoryIdentity.canonicalKey == "github.com/<owner>/<repo>"`, then the one whose `workspaceRoot` is `<root>/<repo>`. None: `t3_project_clone(environmentId, repository: "<owner>/<repo>", destinationPath: "<root>/<repo>")`, then `t3_project_create(environmentId, title: "<repo>", workspaceRoot: "<root>/<repo>")`. |
| 8. Dispatch | `t3_thread_launch` (below). |
| 8. Settle earlier threads | `t3_thread_list(environmentId, allProjects: true, titleContains: "factory: <owner>/<repo>#<n>", settled: false)`. Keep exact title matches only (`#38` must not match `#384`), drop threads whose status is preparing, queued, starting, running or waiting, and drop the new `threadId`. Then `t3_thread_organize(environmentId, threadId, action: "settle")` for each. |

**Dispatch:** `t3_thread_launch` with:

- `environmentId`: the worker's `env`, always explicit;
- `projectId`: from Step 6;
- `modelSelection: {instanceId: models.spec.provider, model: models.spec.model, options: {effort: models.spec.effort}}`;
- `workspaceStrategy: {type: "worktree", baseRef: "origin/<default-branch>", startFromOrigin: true}`;
- `delegatedFrom: {environmentId, threadId, title}` of this foreman thread,
  only when its id is known: `threadId` is `currentThreadId` from a
  `t3_thread_list` response, and `title` is this thread's title. If the id
  is not known, omit `delegatedFrom` entirely. Never pass a partial object;
- `title: "factory: <owner>/<repo>#<n>"`;
- `message`: the dispatch message from Step 8.

**Remote fallback.** Only for a remote worker (its `env` is not this
environment) that refuses the launch: `delegate_task` with
`target: {environmentId, projectId, providerInstanceId: models.spec.provider, model: models.spec.model, options: {effort: models.spec.effort}}`,
`isolation: "worktree"`, `title: "factory: <owner>/<repo>#<n>"`, and the
dispatch message as `task`. Never use `delegate_task` for this
environment: there it runs only in the caller's project (spike S3). If
the fallback fails too, the dispatch has failed: undo the claim (Step 8).
