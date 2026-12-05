# Factory protocol

The GitHub-side protocol of the factory. The foreman ([SKILL.md](SKILL.md)) and the worker both follow it. Every label, marker and rule here is exact. Do not paraphrase a marker or a final line.

## Labels

The labels are `ai-ready`, `ai-in-progress`, `awaiting-plan-approval`, `plan-approved` and `needs-human`. The foreman also creates `ai-worker:<label>` on demand.

`ai-in-progress` means "the factory owns this issue". That covers a run, an open plan gate, a decomposition in progress, and an open PR. It stays until the issue closes, so the issue never returns to the backlog on its own. Capacity is not read from labels.

| Event | Who | Labels |
|---|---|---|
| Claim | foreman | + `ai-in-progress`, + `ai-worker:<label>`, − any other `ai-worker:*` (a stale one left by a hand-back) |
| Plan or decomposition posted | worker | + `awaiting-plan-approval`, − `plan-approved` |
| Human approves | human | + `plan-approved` |
| Resume or revision dispatched | foreman | − `awaiting-plan-approval`; `ai-worker:<label>` swapped if the worker changed |
| Revision posted | worker | + `awaiting-plan-approval`, − `plan-approved` |
| Blocked | worker | + `needs-human` (`ai-in-progress` stays) |
| Hand back | human | − `needs-human`, − `ai-in-progress` (the issue keeps `ai-ready` and is claimed afresh) |
| PR merged | GitHub | the issue closes through `Closes #<n>` |

Posting a plan, a revised plan or a decomposition also removes `plan-approved` when the issue carries it, so your human partner can approve again.

A PR closed without merging is left to your human partner.

## Branches

- Work branch: `factory/<n>-<slug>`. `<slug>` is the issue title lowercased, non-alphanumerics collapsed to `-`, and cut to 40 characters. Create it from `origin/<default-branch>`.
- Evidence branch, in the evidence repo: `<repo>-<n>`.

## Markers

Every comment the factory writes starts with a marker, so the factory can tell its own comments from human ones. The `gh` account is usually your human partner's own, so the comment author cannot be used for this.

| Marker | Comment |
|---|---|
| `<!-- sp-factory:claim worker=<label> policy=<sha> -->` | "Claimed by `<label>`." |
| `<!-- sp-factory:plan sha=<branch-head-sha> -->` | The plan, with **Assumptions** and **Needs attention** sections and a link to the branch. If it exceeds GitHub's comment limit, a summary with links to the spec and plan files at that SHA. |
| `<!-- sp-factory:decomposition -->` | One line per child: repo, scope, order. Plus **Assumptions** and **Needs attention**. |
| `<!-- sp-factory:children -->` | Links to the created child issues. |
| `<!-- sp-factory:pr-ready pr=<url> head=<sha> -->` | "PR ready for review." |
| `<!-- sp-factory:needs-human -->` | The reason, the question or the Open list, and how to hand back. |
| `<!-- sp-factory:status -->` | On the "Factory status" issue: one attention report. |
| `<!-- sp-factory:fleet -->` | On the "Factory status" issue: one sp-worker-check report of failed checks. |

## Approval validity

`plan-approved` is valid when the issue carries it now and the latest `labeled` event for it (from `GET /repos/{o}/{r}/issues/{n}/events`) comes after the latest `plan` or `decomposition` comment. For a plan, two more conditions apply:

- the comment's `sha` is an ancestor of the branch head;
- the spec and plan files are unchanged between that `sha` and the head (`git diff --quiet <sha> <head> -- docs/superpowers/specs docs/superpowers/plans`).

Execution commits on top of an approved plan keep the approval. If the spec or plan changed after the approved SHA, the worker sets `needs-human` with the reason "the approval does not match the current plan".

**Work is never left only on a worker.** Before any `needs-human` stop after the work branch exists, the worker commits what it has and pushes the branch with a normal push. A hand-back can then continue on any worker.

## Human feedback

Feedback is any comment created after the latest `plan` or `decomposition` comment that does not start with `<!-- sp-factory`.

An issue with no `plan` and no `decomposition` comment has no feedback, so it is never a revision. Its human comments are only answers to the latest `needs-human`.

Feedback after the latest `plan` or `decomposition` comment makes the next run a revision, whether or not the issue carries `awaiting-plan-approval`. A hand-back in the middle of a gate is a revision too.

## Decomposition

After a valid approval of a `decomposition` comment, the worker:

1. Lists the parent's existing sub-issues first. A child whose title is already among the existing sub-issues is not created again, so an interrupted decomposition can be re-run. Then it creates each missing child in its repo, in order. Each child gets:
   - a body with the scope from the decomposition and a link to the parent;
   - the `ai-ready` label. Scope approval is inherited from the parent's approval.

   If a child's repo is missing `"factory": true`, create that child without `ai-ready`. Then set `needs-human` on the parent, naming the repo to onboard.
2. Adds each child as a sub-issue of the parent: `POST /repos/{o}/{r}/issues/{n}/sub_issues`.
3. Adds the "blocked by" dependencies that encode the order: `POST /repos/{o}/{r}/issues/{child}/dependencies/blocked_by`.
4. Posts the `children` comment on the parent.

The parent keeps `ai-in-progress`, has no PR of its own, and is closed by your human partner.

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
