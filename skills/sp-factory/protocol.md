# Factory protocol

The GitHub-side protocol of the factory. The foreman ([SKILL.md](SKILL.md)) and the worker both follow it. Every label, marker and rule here is exact. Do not paraphrase a marker or a final line.

## Labels

The labels are `ai-ready`, `ai-in-progress`, `awaiting-plan-approval`, `plan-approved`, `plan-gate:skip` and `needs-human`. The foreman also creates `ai-worker:<label>` on demand.

`plan-gate:skip` is set by your human partner, never by the worker on its own judgment. The worker only copies it to the children of a decomposition that ran under it ([Gate skip](#gate-skip)).

`ai-in-progress` means "the factory owns this issue". That covers a run, an open plan gate, a decomposition in progress, and an open PR. It stays until the issue closes, so the issue never returns to the backlog on its own. Capacity is not read from labels.

| Event | Who | Labels |
|---|---|---|
| Claim | foreman | + `ai-in-progress`, + `ai-worker:<label>`, − any other `ai-worker:*` (a stale one left by a hand-back) |
| Plan or decomposition posted | worker | + `awaiting-plan-approval`, − `plan-approved` |
| Plan or decomposition posted under a taken gate skip | worker | none (the run goes on) |
| Human approves | human | + `plan-approved` (removing `awaiting-plan-approval` too is fine) |
| Resume or revision dispatched | foreman | − `awaiting-plan-approval`; `ai-worker:<label>` swapped if the worker changed |
| Revision posted | worker | + `awaiting-plan-approval`, − `plan-approved` |
| Blocked | worker | + `needs-human` (`ai-in-progress` stays) |
| Hand back | human | − `needs-human`, − `ai-in-progress` (the issue keeps `ai-ready` and is claimed afresh) |
| PR merged | GitHub | the issue closes through `Closes #<n>` |

Posting a plan, a revised plan or a decomposition also removes `plan-approved` when the issue carries it, so your human partner can approve again.

`awaiting-plan-approval` is a signal for humans. The foreman never relies on it: whether a gate is waiting comes from the markers ([Open gate](#open-gate)).

A PR closed without merging is left to your human partner.

## Branches

- Work branch: `factory/<n>-<slug>`. `<slug>` is the issue title lowercased, non-alphanumerics collapsed to `-`, and cut to 40 characters. Create it from `origin/<default-branch>`.
- Evidence branch, in the evidence repo: `<repo>-<n>`.

**Rebase.** The factory force-pushes in one place only: the **rebase** stage of sp-issue, on a `factory/<n>-*` branch whose PR is open and conflicts with the default branch, when the resolved `rebase` is `true`. The push is always `git push --force-with-lease=<branch>:<old-head> origin HEAD:<branch>`, where `<old-head>` is the PR head the run read before rebasing, so a commit pushed in the meantime is never overwritten. Every other push is a normal push.

## Markers

Every comment the factory writes starts with a marker, so the factory can tell its own comments from human ones. The `gh` account is usually your human partner's own, so the comment author cannot be used for this.

| Marker | Comment |
|---|---|
| `<!-- sp-factory:claim worker=<label> policy=<sha> -->`, or `<!-- sp-factory:claim worker=<label> policy=<sha> rebase=<pr-url> -->` for a rebase dispatch | "Claimed by `<label>`." A claim with `rebase=` counts toward that PR's rebase budget; no other claim does. |
| `<!-- sp-factory:plan sha=<branch-head-sha> -->`, or `<!-- sp-factory:plan sha=<branch-head-sha> gate=skip -->` under a taken gate skip | The plan, with **Assumptions** and **Needs attention** sections and a link to the branch. If it exceeds GitHub's comment limit, a summary with links to the spec and plan files at that SHA. |
| `<!-- sp-factory:decomposition -->`, or `<!-- sp-factory:decomposition gate=skip -->` under a taken gate skip | One line per child: repo, scope, order. For an intake parent or one carrying copied `## Decisions`, each line lists the decisions that concern that child, as changed by any feedback the revision accepted. Plus **Assumptions** and **Needs attention**. |
| `<!-- sp-factory:children -->` | Links to the created child issues. |
| `<!-- sp-factory:child parent=<parent-issue-url> -->` | Not a comment: the first line of a child issue's body. |
| `<!-- sp-factory:pr-ready pr=<url> head=<sha> -->` | "PR ready for review." |
| `<!-- sp-factory:rebase pr=<url> from=<old-head> to=<new-head> onto=<base-sha> -->` | Posted on the issue and on the PR: "Rebased onto `<default-branch>` at `<base-sha>`." Then each conflicted file and how it was resolved, the commits by others that were replayed, and **Needs attention** (for example, migrations the default branch gained). |
| `<!-- sp-factory:needs-human -->` | The reason, the question or the Open list, and how to hand back. |
| `<!-- sp-factory:nudge thread=<thread-id> -->` | Posted by the foreman: "The run on `<label>` stopped without a final line; asked it to continue." |
| `<!-- sp-factory:status -->` | On the "Factory status" issue: one attention report. |
| `<!-- sp-factory:fleet -->` | On the "Factory status" issue: one sp-worker-check report of failed checks. |

## Open gate

A gate is **open** when both hold:

- the latest `plan` or `decomposition` comment without `gate=skip` was created after the latest `claim` comment;
- the work has not moved since that comment: for a plan, the work branch head is still the comment's `sha`; for a decomposition, no `children` comment came after it.

The worker posts its plan after the claim that dispatched it, and the foreman posts a new `claim` for every resume or revision, so the dispatch closes the gate. Your human partner may also continue a run in its own thread after approving. The work then moves (a push, a `children` comment), and that closes the gate too.

Labels do not decide it. Your human partner may approve by adding `plan-approved` alone, or by swapping `awaiting-plan-approval` for it.

## Approval validity

`plan-approved` is valid when the issue carries it now and the latest `labeled` event for it (from `GET /repos/{o}/{r}/issues/{n}/events`) comes after the latest `plan` or `decomposition` comment. For a plan, two more conditions apply:

- the comment's `sha` is an ancestor of the branch head;
- the spec and plan files are unchanged between that `sha` and the head (`git diff --quiet <sha> <head> -- docs/superpowers/specs docs/superpowers/plans`).

A **skip approval** is valid when the latest `plan` or `decomposition` comment carries `gate=skip`, the issue carries `plan-gate:skip` now, and no human feedback came after that comment ([Human feedback](#human-feedback)). For a plan, the same two SHA conditions apply. A valid skip approval is a valid approval everywhere in this protocol and in sp-issue.

A rebase rewrites the branch, so the approved SHA stops being an ancestor of the head. It happens only while a PR is open, and with an open PR the stage is **rebase** or **watch**: no approval check runs. Execution commits on top of an approved plan keep the approval. If the spec or plan changed after the approved SHA, the worker sets `needs-human` with the reason "the approval does not match the current plan".

**Work is never left only on a worker.** Before any `needs-human` stop after the work branch exists, the worker commits what it has and pushes the branch with a normal push. A hand-back can then continue on any worker.

## Human feedback

Feedback is any comment created after the latest `plan` or `decomposition` comment that does not start with `<!-- sp-factory`.

An issue with no `plan` and no `decomposition` comment has no feedback, so it is never a revision. Its human comments are only answers to the latest `needs-human`.

Feedback after the latest `plan` or `decomposition` comment makes the next run a revision, whether or not the issue carries `awaiting-plan-approval`. A hand-back in the middle of a gate is a revision too.

## Gate skip

Skip is **in effect** for a run when the issue carries `plan-gate:skip` and the resolved `allowGateSkip` is `true`. It is then **taken**, unless a trigger holds. A trigger sends the run through the normal gate, and the `plan` or `decomposition` comment lists "plan-gate:skip ignored: <trigger>" under **Needs attention**.

Triggers:

- the plan, or for a decomposition any child's scope, touches a migration, auth or permissions, payments or billing, infra or deploy, CI config, or secrets, or it deletes data;
- the plan's files (the union of every task's file list) number more than `limits.gateSkipMaxFiles`;
- a decomposition has more than `limits.maxAutoChildren` children;
- a decomposition of an issue whose body starts with the `child` marker (no nested decomposition without a human);
- a revision: once your human partner has given feedback, the revised plan or decomposition waits;
- an objection to a decision of an intake issue ([Intake issues](#intake-issues)).

A taken skip:

- **Plan** (`gates: async`): post the `plan` comment with `gate=skip`, add no label, and execute in the same run. Under `gates: auto` the plan never waits, so skip changes nothing for plans there.
- **Decomposition** (either `gates`): post the `decomposition` comment with `gate=skip`, add no label, and decompose in the same run.

The PR review still happens. The factory never merges.

## Intake issues

An issue whose body starts with `<!-- sp-intake v1 -->` is an intake issue: your human partner decided its points before the run. Its sections are `## Context`, `## Goal`, `## Expected behavior`, `## Acceptance criteria`, `## Out of scope`, `## Decisions` and `## Open questions`. Any other issue is unchanged.

**Decisions bind.** Each `## Decisions` item is an answer from your human partner given before the run, with the same weight as an answer in a comment after `needs-human`. Brainstorming does not re-ask a decided point and does not replace it with an assumption. A gap the decisions do not cover follows the usual rules: a written assumption, or `needs-human` when it changes the product. An `## Open questions` item still unanswered (not edited into the body, not answered in a comment) is an ordinary gap.

**Objection.** Object to a decision only when it:

- contradicts the code (for example, a field that does not exist);
- is unsafe;
- contradicts another decision;
- misses a materially simpler path to the same `## Goal`.

Style preferences are not objections. An objection is a gate trigger: it overrides `plan-gate:skip`, and it applies to plans and decompositions alike. Children created from a decomposition carry the parent's decisions that concern them, in their own `## Decisions` ([Decomposition](#decomposition)). A child's `## Decisions`, copied from an intake parent, binds the child's run the same way.

- `gates: async`: the plan follows the decision. The `plan` (or `decomposition`) comment states, under **Needs attention**, "The issue decides X; I think it is wrong because Y; I propose Z." with X, Y and Z filled in. Approval keeps X. Feedback asking for Z is a revision.
- `gates: auto`: there is no plan gate, so stop before committing a spec or plan that depends on the decision, and set `needs-human` with the same sentence. Neither proceed with a decision you object to nor swap it on your own. The human's answer after the `needs-human` comment settles the objection: follow it, and do not raise the same objection again. With no answer on hand-back, the issue's decision stands. A decomposition has its own gate under both `gates`: under `gates: auto` an objection in a decomposition waits at that gate, with the sentence under **Needs attention**. The `needs-human` stop applies to plans.

Two decisions that contradict each other cannot both be followed: set `needs-human` naming the conflict, under either `gates`.

**Version.** `v1` is the version this protocol knows. Any other version is an ordinary issue; say so under **Needs attention**.

## Decomposition

After a valid approval of a `decomposition` comment (a skip approval included), the worker:

1. Lists the parent's existing sub-issues first. A child whose title is already among the existing sub-issues is not created again, so an interrupted decomposition can be re-run. Then it creates each missing child in its repo, in order. Each child gets:
   - a body whose first line is the `child` marker, then the scope from the decomposition and a link to the parent;
   - when the parent is an intake issue or carries copied `## Decisions`, a `## Decisions` section in that body, holding the decisions that concern that child, copied as written from the approved `decomposition` comment, not from the parent body;
   - the `ai-ready` label. Scope approval is inherited from the parent's approval;
   - `plan-gate:skip` too, when the `decomposition` comment carries `gate=skip`. Create the label in the child's repo first if it lacks it (`gh label create plan-gate:skip --repo <owner>/<repo> --color bfdadc --description "Factory: low risk, clear scope; skip plan approval (PR review still applies)"`; an "already exists" error is fine). Whether it takes effect is decided by the child's own repo config, in the child's own run.

   If a child's repo is missing `"factory": true`, create that child without `ai-ready`. Then set `needs-human` on the parent, naming the repo to onboard.
2. Adds each child as a sub-issue of the parent: `POST /repos/{o}/{r}/issues/{n}/sub_issues`.
3. Adds the "blocked by" dependencies that encode the order: `POST /repos/{o}/{r}/issues/{child}/dependencies/blocked_by`.
4. Posts the `children` comment on the parent.

The parent keeps `ai-in-progress`, has no PR of its own, and is closed by your human partner.

## Threads

A run's thread stays in your human partner's active list only while it needs them. Settling a thread takes it off that list, and its history and search stay. The factory never archives or deletes a thread.

- **Worker.** A run that ends with `Plan posted`, `Decomposition posted` or `Children created` settles its own thread: the next step happens on GitHub. A run that ends with `Needs human` keeps its thread active. A run that ends with `PR` keeps it too, and the harness settles it when the linked PR merges.
- **Foreman.** After it dispatches a run for an issue (a claim, a resume or a revision), it settles every earlier thread of that issue on every worker it read: titled exactly `factory: <owner>/<repo>#<n>`, not running, not the run it just launched. This covers a `needs-human` thread after its hand-back and a gate thread whose run moved on.

A harness without settling skips this section. A settle that fails is reported and never blocks a run or a dispatch.

## Final lines

A worker's last message is exactly one of these lines.

| Outcome | Final line |
|---|---|
| PR opened | `PR <url>, head <sha>, checks <state>` |
| Plan posted | `Plan posted <comment-url>, branch <branch>@<sha>, awaiting approval` |
| Decomposition posted | `Decomposition posted <comment-url>, awaiting approval` |
| Children created | `Children created: <urls>` |
| Blocked | `Needs human: <issue-url> — <reason>` |

## Hand back

Every `needs-human` comment ends with this sentence: "To hand this back to the factory, answer here and remove `needs-human` and `ai-in-progress`."
