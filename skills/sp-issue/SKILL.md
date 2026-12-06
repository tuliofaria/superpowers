---
name: sp-issue
description: Use only when a factory dispatch, or your human partner, asks to run sp-issue on a GitHub issue URL — runs one issue to a PR (or to a plan gate) under the factory's run contract
argument-hint: <issue-url> policy=<owner>/factory@<sha> stage=<new|revise|resume>
---

# sp-issue — Run one issue

Run with: $ARGUMENTS

If `$ARGUMENTS` appears literally above, take the inputs from the message
that invoked this skill.

**Announce:** "factory run: <issue-url>. Superpowers is active for the rest
of this session."

## Inputs

| Input | Form | When missing |
|---|---|---|
| Issue | `https://github.com/<owner>/<repo>/issues/<n>` | Required. Without it there is nothing to run: say so and stop. |
| Policy | `policy=<owner>/factory@<sha>` | `<owner>/factory` at its default-branch HEAD. Note that SHA and use it for the whole run. |
| Stage hint | `stage=<new\|revise\|resume>` | None. |

The stage hint is only a hint. Stage detection reads GitHub, and
**GitHub wins**. When the two differ, say so in the thread and run the
detected stage.

## Start

1. Announce. Superpowers is active for the rest of the session, as with
   `/sp`, even when the project config sets `mode: "manual"`. Invoke
   `superpowers:using-superpowers` and follow it.
2. Load [unattended.md](unattended.md) and
   [protocol.md](../sp-factory/protocol.md). Both hold for the whole run.
   Every label, marker, branch name and final line comes from protocol.md.
3. Check the checkout: `gh repo view --json nameWithOwner,defaultBranchRef`
   must name `<owner>/<repo>`. Otherwise end with
   `Needs human: <issue-url> — not a checkout of <owner>/<repo>`, without
   commenting on the issue. Note `<default-branch>`.
4. Resolve the effective config with the factory-run precedence in
   [project-config.md](../sp-init/project-config.md#factory-runs). Read the
   policy at the pinned SHA:
   `gh api "repos/<owner>/factory/contents/factory.json?ref=<sha>" --jq .content | base64 -d`.
   The profile layer is the policy's `profiles[<profile>]`, where
   `<profile>` comes from the repo's `.superpowers.json`.
   Then check this environment against the policy's `placement.never`
   (T3: `t3_environment_read()` → `environmentId`). If it is listed, end
   with `Needs human: <issue-url> — this environment is in placement.never`,
   with no comment, no label and no push. If the harness cannot tell this
   environment's id, go on.
5. `git fetch origin`.
6. Read the issue: body, labels, and every comment
   (`gh issue view <n> --repo <owner>/<repo> --json body,labels` and
   `gh api --paginate repos/<owner>/<repo>/issues/<n>/comments`). Human
   comments (ones that do not start with `<!-- sp-factory`) created
   after the latest `needs-human` comment are answers to it. They bind
   this run, in every stage, **execute** and **watch** included.

## Read the state

- **Work branch:** `git branch -r --list 'origin/factory/<n>-*'`.
- **Open PR:** for each work branch,
  `gh pr list --repo <owner>/<repo> --head <branch> --state open --json url,headRefName,headRefOid`.
  `<branch>` is the name without `origin/`. Looking up by head keeps a busy
  repo's PR list from hiding it.
- **Comments** (read in Start step 6): find the latest `plan`, `decomposition` and `children` comments by their
  markers ([protocol.md](../sp-factory/protocol.md#markers)), and the human
  feedback after them
  ([protocol.md](../sp-factory/protocol.md#human-feedback)).
- **Approval:** valid or not, by
  [protocol.md](../sp-factory/protocol.md#approval-validity). A skip
  approval counts.
- **Gate skip:** in effect or not, by
  [protocol.md](../sp-factory/protocol.md#gate-skip): the issue carries
  `plan-gate:skip` and the resolved `allowGateSkip` is `true`.

## Stage detection

Evaluate the rows top to bottom; the first match wins.

| GitHub state | Stage |
|---|---|
| An open PR from `factory/<n>-*` | **watch** (run pr-watch only) |
| A valid approval on a `decomposition` comment and no `children` comment | **decompose** |
| A `plan` or `decomposition` comment exists, human feedback came after the latest one, and no valid approval | **revise** (with or without `awaiting-plan-approval`; a hand-back mid-gate lands here) |
| `plan-approved` or a skip approval on the latest `plan` comment, but the approved SHA is no longer an ancestor of the branch head, or the spec or plan changed after it | `needs-human`: "the approval does not match the current plan" |
| A valid approval on a `plan` comment | **execute** |
| A `factory/<n>-*` branch exists with no `plan` and no `decomposition` comment (crash, or handed back from `needs-human`) | **continue**: read the whole issue thread, the human's answers included, and redo from the spec on that branch |
| No `factory/<n>-*` branch and no `decomposition` comment | **new** |
| Anything else (e.g. a gate still open with no feedback) | Nothing to do. Write nothing (no comment, no label) and end with `Needs human: <issue-url> — no actionable stage` |

## new and continue

**continue, first:** if the branch already holds a committed spec and plan
for this issue, do not redo them.
- **`gates: async`:** if a gate skip is in effect and no trigger holds
  for that plan, post the `plan` comment with `gate=skip` for the branch
  head and go to **execute**. Otherwise post the `plan` comment for the
  branch head, add `awaiting-plan-approval`, remove `plan-approved` if
  present, and end at the gate.
- **`gates: auto`:** go to **execute**, which resumes from the first plan
  task the branch's commits do not cover.

Otherwise **continue** runs as **new** on the existing branch:

1. **Branch.**
   - **new:** `git switch -c factory/<n>-<slug> origin/<default-branch>`,
     with `<slug>` from [protocol.md](../sp-factory/protocol.md#branches).
   - **continue:** `git switch -c <branch> --track origin/<branch>` on the
     existing branch. Read the whole issue thread, the human's answers
     included.
2. **Design.** Invoke `superpowers:brainstorming` with the issue as the
   brief (for **continue**: the issue, the whole thread, and the spec
   already on the branch). Brainstorming hands off to
   `superpowers:writing-plans` as usual. [unattended.md](unattended.md)
   answers every gate.
   - **Spec and plan are always written,** because the gate needs
     artifacts. Bounded work gets a short spec.
   - **Spike issue** ("can we…?"): post the findings in a `needs-human`
     comment (see "Stop for a human"). No PR.
   - **Work that needs more than one PR** (different repos, or deliveries
     that must merge in order): write a decomposition instead of a spec.
     It lives in the `decomposition` comment, not on the branch. This
     applies under `gates: async` and `gates: auto` alike:
     - gate skip in effect and no trigger holds: post the comment with
       `gate=skip` and go to **decompose**;
     - otherwise: post the comment, add `awaiting-plan-approval`, remove
       `plan-approved` if present, and end.
3. **Push.** Commit the spec and plan, then push the branch:
   `git push -u origin <branch>` (normal push).
4. **Gate.**
   - **`gates: async`, gate skip in effect, no trigger:** post the `plan`
     comment with the pushed head SHA and `gate=skip`, and go on to
     **execute**.
   - **`gates: async`, otherwise:** post the `plan` comment with the
     pushed head SHA, add `awaiting-plan-approval`, remove `plan-approved`
     if present, and end. A trigger is named under **Needs attention**.
   - **`gates: auto`:** go on to **execute**.

## revise

1. Read the feedback: every comment that counts as human feedback.
   Product-changing ambiguity in it is a `needs-human` stop, as anywhere
   else.
2. **A plan:** `git switch -c <branch> --track origin/<branch>`. Update the
   spec and plan, commit, and push. Post a new `plan` comment with the
   pushed head SHA.
3. **A decomposition:** post a new `decomposition` comment with the revised
   children.
4. Add `awaiting-plan-approval`, remove `plan-approved` if present, and
   end. A revision always waits, even under a gate skip: the new comment
   never carries `gate=skip`.

## execute

1. **Branch.** `git switch -c <branch> --track origin/<branch>`, at its
   head. The valid approval covers the head: the approved SHA is an
   ancestor and the spec and plan are unchanged since. Execution commits
   already on the branch stay; continue from the first plan task they do
   not cover. Never reset or force-push the branch.
2. **Execute** with the resolved `execution`:
   - `subagent` → `superpowers:subagent-driven-development`, with
     implementer subagents on `models.build` ([unattended.md](unattended.md));
   - `native` → `superpowers:executing-plans`;
   - `subagent` without a subagent tool → `native`, said out loud;
   - `ask` resolves to `subagent` when a subagent tool exists, else
     `native`. It is never asked.
3. **Finish.** Invoke `superpowers:finishing-a-development-branch` under the
   resolved config, with `finish: pr` and the default branch as base. It
   runs pre-PR checks (with Proof) and cross-review, with review rounds
   capped by `limits.maxReviewRounds`. The PR body has, in order:
   1. `## Proof` (when pre-PR checks write one; the `docs` profile has none);
   2. `Closes #<n>`;
   3. the summary;
   4. **Assumptions**;
   5. **Needs attention**;
   6. the existing pre-PR and cross-review sections.
4. **Watch.** pr-watch
   ([pr-watch.md](../finishing-a-development-branch/pr-watch.md)) runs
   inside finishing when the resolved `watchPr` is `true`, once, with
   rounds capped by `limits.maxPrWatchRounds`. Its factory stop posts the
   `pr-ready` comment, or stops for a human. With `watchPr: false`, post
   the `pr-ready` comment right after the PR opens, with `head` the PR's
   head SHA, and end with the `PR` final line from
   [protocol.md](../sp-factory/protocol.md#final-lines).

## watch

`git switch -c <branch> --track origin/<branch>` on the PR's head branch.
Run pr-watch only
([pr-watch.md](../finishing-a-development-branch/pr-watch.md)), with
rounds capped by `limits.maxPrWatchRounds`. Its factory stop posts the
`pr-ready` comment, or stops for a human.

## decompose

Follow [protocol.md, Decomposition](../sp-factory/protocol.md#decomposition).
End with `Children created: <urls>`, or stop for a human
when protocol.md says so.

## Stop for a human

1. If the work branch exists, commit what you have and push it (normal
   push). Work is never left only on a worker
   ([protocol.md](../sp-factory/protocol.md#approval-validity)). In
   pr-watch, a failed attempt on a red suite is discarded instead, as its
   red-suite rule says.
2. Post the `needs-human` comment: the marker, the reason, the question or
   the Open list, and the hand-back sentence
   ([protocol.md](../sp-factory/protocol.md#hand-back)).
3. Add `needs-human`. `ai-in-progress` stays.
4. End with `Needs human: <issue-url> — <reason>`.

## Commands

- Comment: `gh issue comment <n> --repo <owner>/<repo> --body-file <file>`.
  It prints the comment URL. The body starts with the marker.
- Label: `gh issue edit <n> --repo <owner>/<repo> --add-label <label>`
  (`--remove-label <label>` to remove one).

Never merge, never force-push, never resolve others' threads.

## Final line

End with exactly one final line from protocol.md
([Final lines](../sp-factory/protocol.md#final-lines)). A turn that ends to
wait for a PR wake ends with the `PR` line, with the checks as they stand.

When the final line is `Plan posted`, `Decomposition posted` or
`Children created`, settle this thread first
([protocol.md, Threads](../sp-factory/protocol.md#threads)). On T3:
`t3_thread_organize(action: "settle")` with no `threadId`; it applies at
the end of the turn. Never settle on `Needs human` or `PR`.
