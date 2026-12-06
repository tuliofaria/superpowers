# Unattended run contract

Standing answers for a factory run. [SKILL.md](SKILL.md) loads this file at
the start of every run.

**In a factory run nobody reads the chat. Never end a turn with a question.
A question goes to the issue as a `needs-human` comment.**

Every gate in the chain below still exists. In a factory run, this file
answers it instead of your human partner.

## Approvals

| Chain gate | In a factory run |
|---|---|
| Brainstorming: clarifying questions | The issue is the brief. A gap with a reasonable default becomes a written assumption. Product-changing ambiguity → `needs-human` with the question. |
| Brainstorming: design and spec approval | Granted by `ai-ready`. Write the spec and go on. |
| Writing-plans: plan approval | `gates: async` → post and stop. `gates: auto` → go on. Decompositions stop. A taken gate skip ([protocol.md](../sp-factory/protocol.md#gate-skip)) → post with `gate=skip` and go on, for plans and decompositions alike. |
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

## When to stop for a human

`needs-human` is for what no human checkpoint catches in time, or for work
that cannot continue. The checkpoints are plan approval (`gates: async`,
unless a gate skip is taken) and PR review (always; the factory never merges). Everything else: decide,
record it, and let the next checkpoint catch it.

| Situation | `gates: async` (app) | `gates: auto` (site, docs) |
|---|---|---|
| A gap with a reasonable default | Assume. List it under **Assumptions** in the plan. | Assume. List it under **Assumptions** in the PR body. |
| Product-changing ambiguity (two readings give different products; a business rule, price, legal text, or data deletion) | `needs-human` with the question | `needs-human` with the question |
| Migration | Allowed if the plan lists it under **Needs attention**. Approving the plan approves the migration. A migration is a gate-skip trigger, so the plan waits even under `plan-gate:skip`. | `needs-human` |
| Secrets (create, rotate, read production env) | `needs-human` | `needs-human` |
| Two failed attempts (BLOCKED, red suite, rejected push) | `needs-human` | `needs-human` |
| No verify skill, environment problem, cross-review failed | Go on; record "not run — reason" in the PR | Same |

## Models per role

From the resolved `models`. A missing role keeps the harness default.

| Role | Used for |
|---|---|
| `spec` | The dispatched thread's model, set by the foreman. |
| `build` | Implementer subagents in subagent-driven-development. Pass `models.build` model and effort to the subagent tool when it accepts them; otherwise the harness default, said in the thread. |
| `review` | Cross-provider review. |

## Handing back

Every `needs-human` comment ends with the hand-back sentence in
[protocol.md](../sp-factory/protocol.md#hand-back).
