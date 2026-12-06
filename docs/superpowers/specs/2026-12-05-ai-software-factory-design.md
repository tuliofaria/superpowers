# AI Software Factory — Design

Date: 2026-12-05
Status: approved by Tulio (in-session); spec pending review
Branch: `feat/sp-factory` off `main` (fork: `tuliofaria/superpowers`)

## Goal

GitHub issues labeled `ai-ready` in any opted-in repo of the `id49` org
become pull requests without a chat session blocking on them. T3 is the
runner and orchestrator. This fork's existing chain does the per-issue work
(brainstorming → writing-plans → subagent-driven-development or
executing-plans → finishing, with blastRadius / verify / crossReview /
watchPr). This design adds what is missing:

- **Backlog intake:** a foreman finds work, places it on a worker, claims it,
  and dispatches it.
- **Approvals that don't block a chat:** labels and issue comments replace
  in-chat approval.
- **Fan-out across machines:** dispatch to T3 linked environments.
- **A T3 adapter for PR watching:** register a watch and end the turn,
  instead of polling.
- **Proof on every PR:** screenshots and recordings in the PR body, so the
  human reviewer can approve without running anything.

## Inputs

**Org policy** lives in the private repo `id49/factory`, already merged:

- `README.md`: the three layers, the flow, the placement rules.
- `factory.json`: backlog, limits, models, profiles `app` / `site` / `docs`,
  `exclude` globs, placement, workers.
- `factory.schema.json`: its JSON Schema.
- `labels.json`: the five standard labels.
- `docs/workers.md`: how a machine becomes a worker.

This design consumes that policy as is, except for the companion changes
listed at the end.

**Workers** (T3 linked environments over Tailscale HTTPS):

| Label | Env | Notes |
|---|---|---|
| `foreman-host` | `<foreman-env-id>` | Linux, `foreman: true` |
| `linux-worker` | `<linux-worker-env-id>` | Linux, personal desktop |
| `mac-worker` | `<mac-worker-env-id>` | macOS + Xcode; keychain locked over SSH, so its logins are checked through T3; needs a user login after a restart |

`placement.never` holds Tulio's MacBook Pro
(`<laptop-env-id>`).

## Facts verified in this session

- **Links are per machine.** On `linux-worker`,
  `t3_environment_links` returns no links at all. The existing links were
  made from the MacBook, so a foreman on `foreman-host` sees no other worker
  until it gets its own links.
- **A worker can look healthy and still be unable to work.** On
  `linux-worker`, `orchestrator_capabilities` reports for the Codex
  provider: "Your access token could not be refreshed because your refresh
  token was revoked." `codex --version` would still pass. Health checks must
  read the provider `constraints`, and run login checks, not version
  checks.
- **Evidence rendering** (spike, `id49/factory#2`, closed). Files in the
  private repo `id49/factory-evidence` referenced from an issue in the
  private repo `id49/factory`:

  | Reference | Result for a logged-in member |
  |---|---|
  | `![](https://github.com/<repo>/blob/<sha>/x.png?raw=true)` | renders inline |
  | GIF, same URL form | renders inline |
  | `<img src="…/blob/<sha>/x.png?raw=true" width="…">` | renders inline, width honored |
  | `https://raw.githubusercontent.com/<repo>/<sha>/x.png` | broken |
  | MP4 as a link or bare URL | link only (T3's viewer opens it) |
  | `<video src=…>` | stripped by the sanitizer |

  `id49/factory-evidence` now exists, private, with a `main` branch holding
  only a README.
- **Sub-issues and dependencies** are available on the `id49` org:
  `GET /repos/{o}/{r}/issues/{n}/sub_issues` and
  `GET /repos/{o}/{r}/issues/{n}/dependencies/blocked_by` both answer.
- **T3 tool shapes** used by this design:
  - `delegate_task`: takes `target {environmentId, projectId,
    providerInstanceId, model, options}`, `isolation`, `mode`, `title`.
    Aimed at the caller's own environment, it runs only in the caller's
    project (spike S3).
  - `t3_thread_launch`: takes `environmentId`, `projectId`,
    `modelSelection`, `workspaceStrategy` (`worktree` with `baseRef` and
    `startFromOrigin`), `delegatedFrom`, `title` and `message`. It reaches
    any project on the current environment (spike S3b).
  - `watch_pull_request`: wakes the thread on failed checks, passing
    required checks, new comments or reviews, conflicts, and merge or close.
    After the call the agent ends its turn.
  - `schedule_task`: supports `once` with `runAt` and `bindToCurrentThread`.
  - `t3_thread_list`: filters by `environmentId`, `titleContains` and
    `statuses`.
  - `t3_project_clone` and `t3_project_create`: take `environmentId`.
- **Provider instance ids** match the policy's `provider` values:
  `claudeAgent`, `codex`.

## Scope decisions (settled with Tulio)

1. **Fork only.** Nothing goes to `obra/superpowers`. The final PR targets
   `main` of `tuliofaria/superpowers`.
2. **Foreman links are a foreman-host prerequisite** (option A).
   `sp-worker-check` run on the foreman host compares `factory.json` workers
   with `t3_environment_links`. Run by hand, it guides linking: `t3 pair` on
   the target, the token through `request_secret`, then
   `t3_environment_link`. During a run, an unlinked or silent worker has
   capacity 0 and is reported. There is no fallback.
3. **Fleet health runs on `foreman-host`, not the MacBook.** Links are per
   machine, so only the foreman host can prove the foreman's paths. The
   MacBook sleeps, and rule 1 stays clean. There are two levels: a cheap
   preflight in every foreman run, and a scheduled full check.
4. **Reports go to two channels.** The full report always goes in the T3
   thread. A comment on a "Factory status" issue in the policy repo is
   posted only when something needs Tulio.
5. **Spec and plan live on a remote branch plus an issue comment.** The
   worker pushes `factory/<n>-<slug>` with the spec and plan commits, no PR.
   The plan comment carries the branch head SHA. `plan-approved` approves
   that SHA only. Any worker can resume from the branch.
6. **Plan feedback by comment.** While the issue is awaiting approval, any
   comment after the latest plan comment that lacks the factory marker is
   human feedback. The foreman dispatches a revision run. There is no cap,
   because each revision is triggered by a human.
7. **Decide, record, and let the next human checkpoint catch it.** The human
   checkpoints are plan approval (`gates: async`) and PR review (always; the
   factory never merges). `needs-human` is reserved for what no checkpoint
   catches in time, or for work that cannot continue. The table is in
   Component 3.
8. **No `needs-human` with a review thread pending.** Before any stop that
   is not clean, every review point gets a fix (while rounds remain) or a
   reply.
9. **Prove it works.** A `## Proof` section at the top of every factory PR,
   with evidence hosted in `id49/factory-evidence` (one branch per issue).
   Images and GIFs go inline by `blob/<sha>/…?raw=true`. Video goes as a
   link.
10. **Architecture: `sp-issue` is a run contract on top of the existing
    chain** (approach 1). Brainstorming, writing-plans, SDD and
    executing-plans are not edited. Only fork-owned files change.
11. **Org and profile layers apply only in factory runs.** Interactive
    sessions keep `local > project > global > default`.
12. **Factory runs ignore the local config layer** and use **dedicated
    factory clones** under `placement.projectRoot`, never a personal clone.
13. **Multi-PR work is decomposed into sub-issues** after a human approves
    the decomposition, even under `gates: auto`. Order is enforced with
    "blocked by" dependencies, and a child starts only after its blockers
    are closed.
14. **Dispatch uses `t3_thread_launch`** for every worker, local or remote,
    decided after spike S3. `delegate_task` cannot reach another project on
    the foreman's own host. If a remote launch fails (spike S4b), the
    fallback for remote workers is `delegate_task`.

## Hard rules

These go into the skills as stated. Rule 1 is a HARD-GATE in `sp-factory`,
written in the style of brainstorming's.

1. **Never on the MacBook.** No dispatch targets an environment in
   `placement.never`. The foreman never runs in one. Every dispatch carries
   an explicit worker `environmentId` taken from `factory.json`. With no
   free worker, the issue stays untouched (`whenNoWorker: "wait"`). There
   is never a fallback to the caller's machine, and never a dispatch
   without `environmentId`.
2. **Never merge, never force-push, never resolve others' threads.** The
   existing pr-watch rules stay.
3. **Approval gates stay; `sp-issue` defines what approval is.**
   - The `ai-ready` label approves the issue's scope.
   - With `gates: async`, the plan is posted as an issue comment, the issue
     gets `awaiting-plan-approval`, and the run ends.
   - A human adding `plan-approved` approves the plan. A later foreman run
     resumes it.
   - With `gates: auto`, there is no plan gate, except for decompositions,
     which always wait for a human.
4. **`needs-human` and stop** for:
   - ambiguity that changes the product;
   - two failed attempts;
   - secrets;
   - migrations under `gates: auto`.

   The full table is in Component 3.

## Components

| File | Status | Role |
|---|---|---|
| `skills/sp-factory/SKILL.md` | new | Foreman. `disable-model-invocation: true`. |
| `skills/sp-factory/protocol.md` | new | Single source for the GitHub protocol: labels, transitions, branch names, markers, comment formats, decomposition, evidence branches. Read by the foreman and the worker. |
| `skills/sp-issue/SKILL.md` | new | Worker. Model-invocable with a narrow description. |
| `skills/sp-issue/unattended.md` | new | Standing answers for every question the chain would ask a human, the `needs-human` table, and models per role. |
| `skills/sp-worker-check/SKILL.md` | new | Fleet checklist through T3. `disable-model-invocation: true`. |
| `skills/sp-factory-onboard/SKILL.md` | new | Per-repo onboarding. `disable-model-invocation: true`. |
| `skills/sp-init/project-config.md` | changed | New keys, org and profile layers, factory-run precedence. |
| `skills/sp-init/SKILL.md` | changed | One line: the factory keys are written by `/sp-factory-onboard`. |
| `skills/finishing-a-development-branch/pr-watch.md` | changed | T3 adapter; answer everything before a non-clean stop; factory-only Grok replies; re-proof at the end. |
| `skills/finishing-a-development-branch/pre-pr-checks.md` | changed | Step B2, publish evidence; the `## Proof` section (factory runs only). |
| `skills/requesting-code-review/cross-provider-review.md` | changed | Uses `models.review` when the config has it. |
| `README.md` | changed | Fork section: the factory, the skills, scheduling. |
| `tests/project-config/test-skill-structure.sh` | changed | Structural checks for all of the above. |

Unchanged: brainstorming, writing-plans, subagent-driven-development,
executing-plans, the SessionStart hook, `skills/sp/SKILL.md`, and
`finishing-a-development-branch/SKILL.md`.

Each skill is written in harness-neutral prose, with an **"Adapter: T3"**
section naming the concrete tools. In a harness without a dispatch adapter,
`sp-factory` stops with "no dispatch adapter for this harness".
`sp-worker-check` then checks only the local machine and says so.

## Component 1: `skills/sp-factory/protocol.md`

### Labels

From `labels.json`: `ai-ready`, `ai-in-progress`, `awaiting-plan-approval`,
`plan-approved`, `needs-human`. The foreman also creates
`ai-worker:<label>` on demand.

`ai-in-progress` means "the factory owns this issue". That covers a run, an
open plan gate, a decomposition in progress, and an open PR. It stays until
the issue closes, so the issue never returns to the backlog on its own.
Capacity is not read from labels (see Component 2).

| Event | Who | Labels |
|---|---|---|
| Claim | foreman | + `ai-in-progress`, + `ai-worker:<w>` |
| Plan or decomposition posted | worker | + `awaiting-plan-approval` |
| Human approves | human | + `plan-approved` |
| Resume or revision dispatched | foreman | − `awaiting-plan-approval`; `ai-worker:` swapped if the worker changed |
| Revision posted | worker | + `awaiting-plan-approval` |
| Blocked | worker | + `needs-human` (`ai-in-progress` stays) |
| Hand back | human | − `needs-human`, − `ai-in-progress` (the issue keeps `ai-ready` and is claimed afresh) |
| PR merged | GitHub | the issue closes through `Closes #<n>` |

A PR closed without merging is left to the human.

### Branches

- Work branch: `factory/<n>-<slug>`, where `<slug>` is the issue title
  lowercased, non-alphanumerics collapsed to `-`, and cut to 40 characters.
  It is created from `origin/<default-branch>`.
- Evidence branch, in the evidence repo: `<repo>-<n>`.

### Markers

Every comment the factory writes starts with a marker, so that it can tell
its own comments apart from human ones. The `gh` account is usually the
human's own, so the author cannot be used for this.

| Marker | Comment |
|---|---|
| `<!-- sp-factory:claim worker=<label> policy=<sha> -->` | "Claimed by `<label>`." |
| `<!-- sp-factory:plan sha=<branch-head-sha> -->` | Plan, with **Assumptions** and **Needs attention** sections and a link to the branch. If it exceeds GitHub's comment limit, a summary with links to the spec and plan files at that SHA. |
| `<!-- sp-factory:decomposition -->` | One line per child: repo, scope, order. Plus Assumptions and Needs attention. |
| `<!-- sp-factory:children -->` | Links to the created child issues. |
| `<!-- sp-factory:pr-ready pr=<url> head=<sha> -->` | "PR ready for review." |
| `<!-- sp-factory:needs-human -->` | The reason, the question or the Open list, and how to hand back. |
| `<!-- sp-factory:status -->` | On the "Factory status" issue: one attention report. |

### Approval validity

`plan-approved` is valid when the latest `labeled` event for it (from
`GET /repos/{o}/{r}/issues/{n}/events`) comes after the latest `plan` or
`decomposition` comment. For a plan, two more conditions apply:

- the comment's `sha` is an ancestor of the branch head;
- the spec and plan files are unchanged between that `sha` and the head
  (`git diff --quiet <sha> <head> -- docs/superpowers/specs docs/superpowers/plans`).

Execution commits on top of an approved plan keep the approval. If the
spec or plan changed after the approved SHA, the worker sets `needs-human`
("the approval does not match the current plan").

**Work is never left only on a worker.** Before any `needs-human` stop
after the work branch exists, the worker commits what it has and pushes
the branch with a normal push. A hand-back can then continue on any
worker.

### Human feedback

Feedback is any comment created after the latest `plan` or `decomposition`
comment that does not start with `<!-- sp-factory`.

### Decomposition

After a valid approval of a decomposition comment, the worker:

1. Lists the parent's existing sub-issues first. A child whose title is
   already among them is not created again, so an interrupted
   decomposition can be re-run. Then it creates each missing child in its
   repo, in order. Each child gets:
   - a body with the scope from the decomposition and a link to the parent;
   - the `ai-ready` label (scope approval is inherited from the parent's
     approval).

   If a child's repo is missing `"factory": true`, the worker creates that
   child without `ai-ready`. The parent then gets `needs-human`, naming the
   repo to onboard.
2. Adds each child as a sub-issue of the parent
   (`POST /repos/{o}/{r}/issues/{n}/sub_issues`).
3. Adds the "blocked by" dependencies that encode the order
   (`POST …/issues/{child}/dependencies/blocked_by`).
4. Posts the `children` comment on the parent.

The parent keeps `ai-in-progress`, has no PR of its own, and is closed by
the human.

## Component 2: `skills/sp-factory/SKILL.md` (foreman)

Frontmatter: `name: sp-factory`, `disable-model-invocation: true`, a
description saying it runs only when the human partner or a scheduled task
explicitly runs it. Arguments: `<owner>/factory` (the policy repo) and
optional `--dry-run`.

### HARD-GATE

```
<HARD-GATE>
Never dispatch to, or run the foreman on, an environment listed in
placement.never. Every dispatch carries an explicit worker environmentId
taken from factory.json. With no free worker, leave the issue untouched
for the next run: whenNoWorker is "wait", never a fallback to the
caller's machine and never a dispatch without environmentId. If this
environment is not the worker marked "foreman": true, stop — unless
--dry-run, which computes and reports without labeling or dispatching.
</HARD-GATE>
```

### Steps

1. **Who am I.** `t3_environment_read`. If this environment is in
   `placement.never`: stop, even with `--dry-run`. If it is not the
   `foreman: true` worker and this is not `--dry-run`: stop.
2. **Policy.** Read `factory.json` from the policy repo
   (`gh api repos/<owner>/factory/contents/factory.json`) and note the
   commit SHA. Check `version == 1` and `placement.whenNoWorker == "wait"`.
   Otherwise stop and report.
3. **Fleet preflight.** Follow `sp-worker-check`'s preflight for every
   worker. A worker that fails it has capacity 0 for this run.
   - Live threads per worker: `t3_thread_list(environmentId, allProjects:
     true, titleContains: "factory: ", statuses: [preparing, queued,
     starting, running])`. A thread that has ended its turn while waiting
     for a PR wake does not hold a slot.
   - Free slots per worker: `maxParallel` minus its live threads.
   - Fleet total: the sum of live threads must stay below
     `limits.maxParallel`.
4. **Queues, in priority order.**
   1. **Resume:** open issues with `ai-in-progress`,
      `awaiting-plan-approval` and `plan-approved` whose approval is valid
      (Component 1).
   2. **Revision:** open issues with `ai-in-progress` and
      `awaiting-plan-approval`, without `plan-approved`, with human
      feedback after the latest plan or decomposition comment.
   3. **Backlog:**

      ```bash
      gh search issues --owner <owner> --label ai-ready --state open \
        --sort created --order asc --limit 1000 \
        --json repository,number,title,labels \
        -- -label:ai-in-progress -label:needs-human
      ```

      Then drop:
      - repos matching an `exclude` glob;
      - repos without `"factory": true` in `.superpowers.json` on the
        default branch, read with `gh api` once per repo per run;
      - repos whose `profile` is missing or unknown (reported);
      - issues with an open "blocked by" dependency (reported as
        "blocked by #x").

      Exactly 1000 results means the cap was hit; say so in the report.
5. **Placement**, for each item in queue order:
   - **Candidates:** workers whose `tags` cover the repo's `requires`, with
     a free slot, and with fewer than `limits.maxPerRepo` live threads for
     this repo across the fleet. Live threads are counted by title
     `factory: <owner>/<repo>#`.
   - **Choice:** the most free slots, then `factory.json` order.
   - **None:** the item is "waiting" and is left untouched.
6. **Project on the worker.**
   1. `t3_project_list(environmentId)` → keep the projects whose
      `repositoryIdentity.canonicalKey == "github.com/<owner>/<repo>"`.
      Identity comes from that key, never from a path.
   2. Among those, use only the one whose root is
      `<projectRoot>/<repo>`. The path selects among matches and never
      defines identity.
   3. If none: `t3_project_clone(environmentId, repository:
      "<owner>/<repo>", destinationPath: "<projectRoot>/<repo>")`, then
      `t3_project_create(environmentId, workspaceRoot: <same>)`.
   4. Any failure here is a placement failure: no claim, and it goes in the
      report.
7. **Claim.**
   - **New issue:** re-read it first. It must be open, carry `ai-ready`,
     and carry neither `ai-in-progress` nor `needs-human`. Then add
     `ai-in-progress` and `ai-worker:<label>` (create the label if needed)
     and post the `claim` comment.
   - **Resume or revision:** remove `awaiting-plan-approval`, swap
     `ai-worker:` if the worker changed, and post a `claim` comment.
   - **`--dry-run`:** stop here and record what would have happened.
8. **Dispatch.** `t3_thread_launch`:
   - `environmentId` (always explicit), `projectId`;
   - `modelSelection: {instanceId: models.spec.provider, model:
     models.spec.model, options: {effort}}`;
   - `workspaceStrategy: {type: "worktree", baseRef:
     "origin/<default-branch>", startFromOrigin: true}`;
   - `delegatedFrom`: this foreman thread;
   - `title: "factory: <owner>/<repo>#<n>"`;
   - `message: "/superpowers:sp-issue <issue-url> policy=<owner>/factory@<sha> stage=<new|revise|resume>"`.
     No secrets go in the message.

   For a remote worker, if the launch is refused, fall back to
   `delegate_task` with `target {environmentId, projectId,
   providerInstanceId, model, options}`, `isolation: "worktree"`, and the
   same text as `task`.

   If the dispatch fails after the claim, undo the claim: remove the labels
   just added, and post a `needs-human` comment only if the undo itself
   fails.
9. **No waiting.** The foreman does not track workers after the launch. A
   worker's outcome is on GitHub (labels and marked comments) and in its
   thread's final line. The next run's report covers it.
10. **Report.**
    - **In the thread:** dispatched, resumed, revised, waiting (and why),
      skipped (excluded, not opted in, no profile, blocked), and the fleet
      table.
    - **Stale claims:** open issues with `ai-in-progress`, without
      `awaiting-plan-approval` or `needs-human`, with no open PR from
      `factory/<n>-*`, no `children` comment (a decomposed parent), and no
      live thread.
    - **Stuck watches:** an open factory PR whose last factory activity is
      more than 2 hours old while the issue has neither `pr-ready` nor
      `needs-human`.
    - **Backlog size,** and the 1000 cap if hit.
    - **On the "Factory status" issue** (title "Factory status" in the
      policy repo, created on first use), a `status` comment only when there
      is something to act on: an unhealthy worker, a new `needs-human`, a
      stale claim, a stuck watch, a repo flagged for onboarding, or the
      backlog cap.

**Overlapping runs:** the schedule interval must exceed a run's duration.
The re-read before the claim prevents double claims. There is no lock.

## Component 3: `skills/sp-issue/` (worker)

### `SKILL.md`

Frontmatter: `name: sp-issue`, model-invocable. The description: use only
when a factory dispatch, or your human partner, asks to run sp-issue on a
GitHub issue URL.

Input: the issue URL, the policy `<owner>/factory@<sha>`, and an optional
stage hint. The worker checks the hint against GitHub state; **GitHub
wins**.

**Start:**
1. Announce "factory run". Superpowers is active for the rest of the
   session, as with `/sp`.
2. Load `unattended.md` and the protocol.
3. Resolve the effective config (Component 4).
4. Fetch `origin`.
5. Read the issue: body, labels, and every comment. Human comments after
   the latest factory comment are answers to the last `needs-human` and
   bind this run, in every stage.

**Stage detection.** Evaluate the rows top to bottom; the first match wins.

| GitHub state | Stage |
|---|---|
| An open PR from `factory/<n>-*` | **watch** (run pr-watch only) |
| A valid approval on a `decomposition` comment and no `children` comment | **decompose** |
| Human feedback after the latest `plan` or `decomposition` comment, and no valid approval | **revise** (with or without `awaiting-plan-approval`; a hand-back mid-gate lands here) |
| `plan-approved` after the latest `plan` comment, but the approved SHA is no longer an ancestor of the branch head, or the spec or plan changed after it | `needs-human`: "the approval does not match the current plan" |
| A valid approval on a `plan` comment | **execute** |
| A `factory/<n>-*` branch exists with no `plan` and no `decomposition` comment (crash, or handed back from `needs-human`) | **continue**: read the whole issue thread, the human's answers included, and redo from the spec on that branch |
| No `factory/<n>-*` branch and no `decomposition` comment | **new** |
| Anything else (e.g. a gate still open with no feedback) | Nothing to do. End with `Needs human: <issue-url> — no actionable stage` |

**continue, first:** if the branch already holds a committed spec and
plan for this issue, do not redo them. Under `gates: async`, post the
`plan` comment for the branch head and stop at the gate. Under
`gates: auto`, go to **execute**, which resumes from the first plan task
the branch's commits do not cover. Otherwise continue as **new** on the
existing branch.

**new / continue:**
1. Check out `factory/<n>-<slug>` from `origin/<default>` (new), or the
   existing branch (continue).
2. Brainstorming, with the issue as the brief.
   - **Spec and plan are always written,** because the gate needs
     artifacts. Bounded work gets a short spec.
   - **Spike issue** ("can we…?"): post the findings in a `needs-human`
     comment. No PR.
   - **Work that needs more than one PR** (different repos, or deliveries
     that must merge in order): write a decomposition instead of a spec,
     post the `decomposition` comment, add `awaiting-plan-approval`, and
     end. This applies under `gates: async` and `gates: auto` alike.
3. Commit the spec and plan, then push the branch (normal push).
4. **`gates: async`:** post the `plan` comment with the pushed head SHA, add
   `awaiting-plan-approval`, and end. **`gates: auto`:** go on to execute.

**revise:** check out the branch, read the feedback, update the spec and
plan (or the decomposition), commit and push, post a new `plan` (or
`decomposition`) comment, add `awaiting-plan-approval`, and end.

**execute:**
1. Check out the branch head. The approval covers it (protocol.md,
   "Approval validity").
2. Execute with the profile's `execution`: `subagent` →
   subagent-driven-development, with implementer subagents on
   `models.build`; `native` → executing-plans.
3. Finishing, under the profile's settings: `finish: pr`, then
   pre-pr-checks (with Proof), then cross-review (rounds capped by
   `limits.maxReviewRounds`). The PR body has, in order: `## Proof`,
   `Closes #<n>`, the summary, Assumptions, Needs attention, then the
   existing pre-PR and cross-review sections.
4. pr-watch (Component 5) runs inside finishing when the resolved
   `watchPr` is `true`, once, with rounds capped by
   `limits.maxPrWatchRounds`. With `watchPr: false` the run ends after the
   PR opens.

**decompose:** follow protocol.md, "Decomposition".

**Final line of the thread**, always exactly one of:
- `PR <url>, head <sha>, checks <state>`
- `Plan posted <comment-url>, branch <branch>@<sha>, awaiting approval`
- `Decomposition posted <comment-url>, awaiting approval`
- `Children created: <urls>`
- `Needs human: <issue-url> — <reason>`

### `unattended.md`

Opens with the rule: **in a factory run nobody reads the chat. Never end a
turn with a question. A question goes to the issue as a `needs-human`
comment.**

**Approvals:**

| Chain gate | In a factory run |
|---|---|
| Brainstorming: clarifying questions | The issue is the brief. A gap with a reasonable default becomes a written assumption. Product-changing ambiguity → `needs-human` with the question. |
| Brainstorming: design and spec approval | Granted by `ai-ready`. Write the spec and go on. |
| Writing-plans: plan approval | `gates: async` → post and stop. `gates: auto` → go on. Decompositions always stop. |
| Writing-plans: execution method | The resolved `execution`; `ask` resolves to `subagent` when a subagent tool exists, else `native`. |
| Brainstorming: visual companion offer | Never offered. |
| SDD: implementer BLOCKED / NEEDS_CONTEXT | Two attempts, then `needs-human`. |
| Finishing: base branch | The repo's default branch. |
| Finishing: menu | `finish: pr`, always (a resolved `finish: ask` is overridden in factory runs). |
| Pre-PR checks: no `verify-<app>` | Skip. Proof reads "not run — repo has no verify skill (run /sp-factory-onboard)". The repo is flagged in the report. |
| Pre-PR checks: environment problem | Skip that feature and record it as not run, with the reason. |
| Pre-PR checks: more than one `verify-*` skill | Run each one whose features the diff reaches. |
| Pre-PR checks: drift persists after one harness fix | Skip that feature and record it as not run, with the reason. |
| Cross-review failed (CLI, login, timeout) | Open the PR with "Cross-provider review: not run — <reason>", and report it as a worker problem. |
| pr-watch: red suite it cannot fix, push rejected | Answer every thread first, then `needs-human` with the Open list. |

**`needs-human` table:**

| Situation | `gates: async` (app) | `gates: auto` (site, docs) |
|---|---|---|
| A gap with a reasonable default | Assume. List it under **Assumptions** in the plan. | Assume. List it under Assumptions in the PR body. |
| Product-changing ambiguity (two readings give different products; a business rule, price, legal text, or data deletion) | `needs-human` with the question | `needs-human` with the question |
| Migration | Allowed if the plan lists it under **Needs attention**. Approving the plan approves the migration. | `needs-human` |
| Secrets (create, rotate, read production env) | `needs-human` | `needs-human` |
| Two failed attempts (BLOCKED, red suite, rejected push) | `needs-human` | `needs-human` |
| No verify skill, environment problem, cross-review failed | Go on; record "not run — reason" in the PR | Same |

**Models per role** (from the resolved `models`; a missing role keeps the
harness default):

- `spec`: the dispatched thread's model (set by the foreman).
- `build`: implementer subagents in subagent-driven-development.
- `review`: cross-provider review.

**Handing back:** every `needs-human` comment ends with: "To hand this back
to the factory, answer here and remove `needs-human` and
`ai-in-progress`."

## Component 4: project config (`skills/sp-init/project-config.md`)

**New keys:**

| Key | Values | Default | Layers read | Effect |
|---|---|---|---|---|
| `factory` | `true` \| `false` | `false` | project only | The repo takes part in the factory. |
| `profile` | a profile name from the org policy | none | project | Selects the profile layer. |
| `requires` | array of worker tags | `[]` | project | Tags a worker must have to take this repo's issues. |
| `gates` | `"async"` \| `"auto"` | `"async"` | all | Plan gate in factory runs. No effect elsewhere. |
| `models` | `{spec, build, review}`, each `{provider, model, effort}` | none | org, project; merged per role | Models per role in factory runs. |
| `limits` | `maxParallel`, `maxPerRepo`, `maxReviewRounds`, `maxPrWatchRounds` | 4, 1, 2, 3 | org only | A repo cannot raise org limits. |

**Precedence:**
- Interactive sessions (unchanged): local > project > global > default.
  `profile`, `gates` and `models` have no effect there.
- Factory runs: project > profile > org > global > default. The local layer
  is ignored. The profile layer is
  `policy.profiles[<profile>]`: `gates`, `finish`, `execution`,
  `crossReview`, `blastRadius`, `verify`, `watchPr`. The org layer is the
  policy's `models` and `limits`. The policy is always read at the SHA
  pinned by the dispatch, so the foreman and the worker see the same
  policy.

## Component 5: `pr-watch.md` changes

### Adapter: T3

Used when `watch_pull_request` is available. The current gh procedure stays
as the fallback for every other harness.

1. **Register.** After the PR is created, call
   `watch_pull_request(url, until: "checks")` once, then end the turn. Do
   not call it again on a wake.
2. **On every wake:** read the PR with the same `gh api` queries as today,
   run EVALUATE → STOP? → ACT once, then end the turn. "Register first"
   applies as today: if the last action has not registered yet, end the
   turn and wait for the next wake.
3. **Budget state comes from GitHub,** not from the thread's memory. Rounds
   are the `fix: address PR review and CI` commits made after the PR was
   created. Re-triggers are our `@coderabbitai review` comments. This
   survives context compaction.
4. **Time-based waits** produce no wake: the CodeRabbit rate-limit wait,
   and the watchdog for a reviewer or CI that never answers. For these, the
   adapter schedules one `schedule_task` with `schedule: {type: "once",
   runAt}` and `bindToCurrentThread: true`, which wakes this thread at that
   time. This is a single timer, not polling (confirmed by spike S2). The
   foreman's "stuck watch" report remains the safety net.
5. **On every stop:** call `unwatch_pull_request` before handing back.

### Answer everything before a non-clean stop (all harnesses)

Before any stop that is not clean (budget spent, a non-thread blocker,
CodeRabbit stuck):

- Every pending thread gets a fix commit while rounds remain, or a reply:
  "rejected — <reason>", or "not fixed in this PR: <why>; left for human
  review".
- Every outside-diff finding is recorded as Fixed, Rejected or Deferred in
  the report.
- Replies never use a round.
- **Factory runs only:** Grok Minor and pre-existing threads also get a
  one-line reply ("noted, out of scope for this PR: minor / pre-existing").

### Stop in a factory run

- **Clean** (checks green, everything answered): post the `pr-ready`
  comment on the issue.
- **Otherwise:** `needs-human` with the Open list, once every thread is
  answered.

### Re-proof (factory runs)

At the stop, if fix commits touched features listed in `## Proof`, re-run
the verification for those features once and republish their evidence.
Update `## Proof` in the same single PR-body edit that writes `## PR watch`.
A failed or impossible re-run marks that entry "stale since `<sha>`".

## Component 6: `pre-pr-checks.md` changes (Proof)

Applies only in factory runs whose policy names an evidence repo
(`evidence.repo`, a companion change). Outside factory runs nothing changes:
evidence stays local and is never committed. Evidence never enters the PR
branch in any mode.

### Step B2: Publish evidence (after Step B)

1. Clone the evidence repo lightly:
   `git clone --depth 1 --filter=blob:none --no-checkout`.
2. Check out branch `<repo>-<n>`, or create it as an orphan.
3. Copy evidence to `<pr-head-short-sha>/<feature>/<file>`. Skip files over
   10 MB and note it in Proof.
4. Commit, then push normally. If the push is rejected, Proof reads
   "evidence not published — <reason>". This never blocks the PR.
5. Reference files by the evidence commit SHA:
   - image or GIF:
     `<img src="https://github.com/<evidence-repo>/blob/<sha>/<path>?raw=true" width="640">`
   - video: `[▶ <feature>.mp4](https://github.com/<evidence-repo>/blob/<sha>/<path>)`
   - never `raw.githubusercontent.com` (broken for private repos) and never
     `<video>` (stripped).

### `## Proof` (top of the PR body)

```markdown
## Proof
Checked at `<sha>` · verify-<app>

### <feature / journey>
✅ <what was done and what was seen>
<img …> <img …>
[▶ recording](…)
```

**By profile:**
- `app`: the `verify-<app>` journeys the diff touches.
- `site`: the changed pages at desktop and mobile widths ("after" only;
  "before" only if the repo's verify skill already captures it).
- `docs`: no Proof section.

**No proof possible:** "Proof: not run — <reason>". Reasons include "repo
has no verify skill (run /sp-factory-onboard)" and environment problems.
This is reported, not `needs-human`.

## Component 7: `cross-provider-review.md` change

When the resolved config has `models.review`, the reviewer CLI uses that
model and effort. The flags are confirmed against the installed CLIs during
implementation. Without `models.review`, behavior is unchanged.

## Component 8: `skills/sp-worker-check/SKILL.md`

Frontmatter: `name: sp-worker-check`, `disable-model-invocation: true`.
Arguments: optional worker `<label>`, optional `--preflight`.

**Home project.** Each worker has the project `<projectRoot>/factory`, a
clone of the policy repo, registered in T3. Read-only checks are dispatched
there, and the scheduled tasks on `foreman-host` run there.

**Preflight** (no dispatch; also used by the foreman):
- not in `placement.never`;
- linked (in `t3_environment_links`) or the current environment;
- answers;
- `orchestrator_capabilities(environmentId)` lists every provider named in
  `models` with no `constraints`, and the policy's models exist in the
  catalog.

**Full check:** one read-only `delegate_task` per worker (async; it wakes
this thread on completion), to the home project. Each line is PASS or FAIL:
- `claude --version` and `claude auth status` (`loggedIn: true`);
- `codex login status`;
- `gh auth status` (logged in, scopes `repo` and `read:org`);
- `node -v`, `pnpm -v`;
- the installed superpowers fork version, which must match across workers;
- `xcodebuild -version` on workers tagged `ios`.

**On the foreman host, also:**
- this environment is the `foreman: true` worker;
- every worker not in `never` appears in `t3_environment_links` and
  answers.

**Guided link** (only when run by hand, never on a schedule):
1. Ask for the worker's `https://<host>.<tailnet>.ts.net` URL.
2. Tell the human partner to run
   `t3 pair --label "<this host> (factory)" --ttl 30m` on that worker.
3. Take the token through `request_secret`.
4. Call `t3_environment_link`.
5. Re-run the preflight for that worker.

**Output:** a table per worker. When run on a schedule, any FAIL becomes a
`status` comment on the "Factory status" issue.

## Component 9: `skills/sp-factory-onboard/SKILL.md`

Frontmatter: `name: sp-factory-onboard`, `disable-model-invocation: true`.
Argument: optional `<owner>/<repo>` (default: the current repo). It is
interactive and asks one question at a time.

1. **Policy.** Read the policy. Refuse repos that match `exclude`.
2. **Labels.** Show the `labels.json` set. On approval, create or update
   each one with `gh label create <name> --color --description --force`.
3. **Profile.** Suggest from the repo: `astro.config.*` → `site`, only
   markdown → `docs`, otherwise `app`. The human confirms. Suggest
   `requires: ["ios"]` when the repo has an Xcode project.
4. **Test command.** Detect it from the `package.json` scripts. Run it in a
   clean worktree (install, then test). A red result is reported, and the
   human decides whether to go on.
5. **Verify skill.** If the profile has `verify: true` and no `verify-*`
   skill exists, offer `superpowers:create-verification-skill`. If it is
   declined, do not set `factory: true`, and say why.
6. **Config.** Write `.superpowers.json` with `factory: true`, `profile`,
   and `requires` (omitted when empty), keeping the other keys.
7. **PR.** Open a PR from `factory/onboard` with the config and the verify
   skill. The factory sees the repo once the human merges it. Onboarding
   never merges.

## Component 10: README and scheduling

The fork section gains a short "AI software factory" part:

- the four skills;
- the three layers (methodology, org policy, project contract);
- the hard rules;
- the labels;
- how to onboard a repo;
- how to schedule the foreman.

Scheduling is documented, not performed by this PR. Both tasks run on
`foreman-host` in the `factory` home project, with `freshSession: true`:

| Task | Interval |
|---|---|
| `sp-factory id49/factory` | every 30 minutes |
| `sp-worker-check` (full) | every 6 hours |

## Spikes (first plan tasks, before the prose that depends on them)

Results in `2026-12-05-ai-software-factory-spikes.md`.

| # | Question | Result |
|---|---|---|
| S1 | Does T3 expand `/superpowers:<skill>` in a launched thread's message and in a scheduled prompt? | PASS for both, `disable-model-invocation` skills included |
| S2 | Does a `once` `schedule_task` with `bindToCurrentThread: true` wake the thread that created it? | PASS |
| S3 | Does `delegate_task` reach another project on the current environment? | FAIL: local tasks run only in the caller's project |
| S3b | Does `t3_thread_launch` reach another project on the current environment, in a new worktree? | PASS; adopted for all dispatch (decision 14) |
| S4 | Does `orchestrator_capabilities(environmentId)` for a remote worker return that worker's `constraints`? | Deferred; needs `foreman-host`'s links. Fallback: preflight through a read-only task. |
| S4b | Does `t3_thread_launch` work against a remote worker? | Deferred; checked on the first `sp-worker-check` on `foreman-host`. Fallback: `delegate_task` for remote workers. |

## Testing

**Automated:** extend `tests/project-config/test-skill-structure.sh` in its
existing style:

- **Files and frontmatter:** every new file exists.
  `disable-model-invocation: true` is present in `sp-factory`,
  `sp-worker-check` and `sp-factory-onboard`, and absent in `sp-issue`.
- **`sp-factory`:** the HARD-GATE text, `placement.never`, `whenNoWorker`,
  `canonicalKey`, `t3_thread_launch`, `workspaceStrategy`, `delegatedFrom`,
  `-label:needs-human`, and `--dry-run`.
- **`protocol.md`:** all five labels, every marker, all five final-line
  formats, `sub_issues`, and `blocked_by`.
- **`unattended.md`:** "Never end a turn with a question", and the
  `needs-human` table rows.
- **`project-config.md`:** every new key, and the factory-run precedence
  line.
- **`pr-watch.md`:** `watch_pull_request`, `unwatch_pull_request`, "end the
  turn", `bindToCurrentThread`, and the answer-everything rule.
- **`pre-pr-checks.md`:** `?raw=true` and `## Proof` are present. The only
  mention of `raw.githubusercontent.com` is the "never" line.

**Behavioral** (after implementation). Steps that need Tulio are marked:

1. **Foreman `--dry-run`** from `linux-worker` against the real
   `id49` backlog. It is read-only, and proves the policy read, the
   queries, the filters and placement.
2. **`sp-issue` end to end on a `docs`-profile repo** (`gates: auto`),
   dispatched to `linux-worker`. Tulio picks a low-risk issue.
3. **`sp-issue` on an `app`-profile repo** (`gates: async`): the plan is
   posted, a feedback comment triggers a revision, `plan-approved` triggers
   a resume, then a PR with Proof, then pr-watch. Tulio comments and
   approves.
4. **A parent issue needing two PRs:** the decomposition is posted,
   approved, and the children are created with sub-issue and blocked-by
   links. The foreman skips the blocked child. Tulio approves.
5. **`sp-worker-check`** locally now, and on `foreman-host` once its links
   exist. Tulio creates the links.

## Companion changes outside this PR

- **`id49/factory`:**
  - add `evidence: { repo: "id49/factory-evidence" }` to `factory.json` and
    the schema;
  - README: the local layer is ignored in factory runs;
  - README: the backlog query adds `-label:needs-human`;
  - README: decomposition into sub-issues.
- **Operations:**
  - links from `foreman-host` to the other workers;
  - `codex login` on `linux-worker`;
  - the `factory` home project on each worker;
  - the two scheduled tasks;
  - the "Factory status" issue (the foreman creates it on first use).

## Out of scope

- Cleaning up evidence branches.
- A lock between overlapping foreman runs.
- Forges other than GitHub.
- Dispatch adapters other than T3.
- "Before" screenshots for `site`.
- Stacked PRs. Decomposed children wait for their blockers to merge.
- Responding to PR comments after the watch has stopped.
- Any change to `obra/superpowers`.

## Amendments from execution (final review)

These refine the components above. Where they differ, the amendment wins.

- **Answers.** Human comments created after the latest `needs-human`
  comment are its answers. They bind every stage. The foreman's `claim`
  comment always comes later, so "after the latest factory comment" never
  matched.
- **Feedback.** With no `plan` or `decomposition` comment there is no
  feedback, so a hand-back under `gates: auto` never lands in revise.
- **Approval reset.** Posting a plan, a revised plan or a decomposition
  removes `plan-approved`, so a human can approve again. Approval also
  requires the label to be on the issue now.
- **Fleet marker.** `sp-worker-check` posts on the "Factory status" issue
  with `<!-- sp-factory:fleet -->`. The foreman compares only its own
  `status` comments.
- **`watchPr: false`.** The worker posts `pr-ready` right after the PR
  opens.
- **Worker placement check.** `sp-issue` checks its own environment
  against the pinned policy's `placement.never` before any write, and ends
  without writing if it is listed.
- **Claim** removes any stale `ai-worker:*` label. A policy without
  `limits` or `models.spec`, or without exactly one `foreman: true`
  worker, stops the foreman.

## Amendment: open gate by markers (2026-12-06)

In the first live runs, Tulio approved plans by swapping
`awaiting-plan-approval` for `plan-approved` in one edit. The foreman
required both labels, so three approved plans (motobay#382, motobay#384,
pipes-bot#107) were never resumed.

The foreman now decides whether a gate is waiting from markers, not
labels (protocol.md, "Open gate"). A gate is open when the latest `plan` or
`decomposition` comment without `gate=skip` is newer than the latest
`claim`, and the work has not moved since: the branch head is still the
plan's `sha`, or no `children` comment follows the decomposition. A live
run for the issue blocks resume and revision.

The second condition and the live-run check cover runs Tulio continued in
their own thread after approving (pipes-bot#103, motobay#371). Their gate
comment is newer than the claim, but the work moved on, so they are not
resumed again. `awaiting-plan-approval` stays as a signal for humans.

## Amendment: settle finished threads (2026-12-06)

Every resume, revision and hand-back starts a new thread with the same
title, and a thread that stops at a gate never settles. Tulio's active
list would fill with threads that need nothing from him.

protocol.md gains `## Threads`. The worker settles its own thread when
it ends with `Plan posted`, `Decomposition posted` or `Children created`,
and never on `Needs human` or `PR`. A PR thread settles when its linked PR
merges. After each dispatch, the foreman settles every earlier thread of
that issue: exact title, not running, on every worker it read. Nothing is
archived or deleted, and a failed settle never blocks a run.
