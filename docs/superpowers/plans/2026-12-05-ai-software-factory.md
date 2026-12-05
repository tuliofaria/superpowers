# AI Software Factory Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Issues labeled `ai-ready` in opted-in repos of a GitHub org become PRs, through four new skills (`sp-factory`, `sp-issue`, `sp-worker-check`, `sp-factory-onboard`) and changes to the fork's config, pr-watch, pre-PR checks and cross-review.

**Architecture:**
- A foreman skill reads an org policy repo, places issues on T3 worker environments, claims them, and dispatches `sp-issue`.
- `sp-issue` runs the existing chain under a written run contract (`unattended.md`), with GitHub labels and marked comments as its only state.
- A shared `protocol.md` defines that state.
- Everything is Markdown skill text, checked by structural `grep` tests. Three T3 behaviors are confirmed by spikes first.

**Tech Stack:** Markdown skills, Bash 3.2-compatible test script, `git`, `gh`, T3 MCP tools.

**Spec:** `docs/superpowers/specs/2026-12-05-ai-software-factory-design.md`. Every task implements a component of it; read that component before writing.

## Global Constraints

- **Language and voice.** English, in the fork's voice: short declarative sentences and tables. "Your human partner" where a human is meant. Harness-neutral prose, with T3 specifics only under a `## Adapter: T3` heading.
- **Frontmatter.** `disable-model-invocation: true` in `sp-factory`, `sp-worker-check` and `sp-factory-onboard`. Never in `sp-issue`.
- **Do not edit** brainstorming, writing-plans, subagent-driven-development, executing-plans, `hooks/session-start`, `skills/sp/SKILL.md`, or `finishing-a-development-branch/SKILL.md`.
- **Do not add** the new skills to `.muse-plugin/plugin.json`. The fork's `sp` and `sp-init` aren't listed there either.
- **Labels (exact):** `ai-ready`, `ai-in-progress`, `awaiting-plan-approval`, `plan-approved`, `needs-human`, and `ai-worker:<label>` created on demand.
- **Branches (exact):** work branch `factory/<n>-<slug>`. Evidence branch `<repo>-<n>`, in the evidence repo.
- **Markers (exact):**
  - `<!-- sp-factory:claim worker=<label> policy=<sha> -->`
  - `<!-- sp-factory:plan sha=<branch-head-sha> -->`
  - `<!-- sp-factory:decomposition -->`
  - `<!-- sp-factory:children -->`
  - `<!-- sp-factory:pr-ready pr=<url> head=<sha> -->`
  - `<!-- sp-factory:needs-human -->`
  - `<!-- sp-factory:status -->`
- **Final lines (exact):**
  - `PR <url>, head <sha>, checks <state>`
  - `Plan posted <comment-url>, branch <branch>@<sha>, awaiting approval`
  - `Decomposition posted <comment-url>, awaiting approval`
  - `Children created: <urls>`
  - `Needs human: <issue-url> — <reason>`
- **Backlog query (exact):**

  ```bash
  gh search issues --owner <owner> --label ai-ready --state open --sort created --order asc --limit 1000 --json repository,number,title,labels -- -label:ai-in-progress -label:needs-human
  ```
- **Thread title (exact):** `factory: <owner>/<repo>#<n>`. Live statuses: `preparing`, `queued`, `starting`, `running`.
- **Factory-run precedence (exact):** `project > profile > org > global > default`. The local layer is ignored in factory runs.
- **Limit defaults:** `maxParallel` 4, `maxPerRepo` 1, `maxReviewRounds` 2, `maxPrWatchRounds` 3.
- **Evidence image (exact form):** `<img src="https://github.com/<evidence-repo>/blob/<sha>/<path>?raw=true" width="640">`. Video as a link. Never `raw.githubusercontent.com`, never `<video>`. Per-file cap 10 MB.
- **Structural test command:** `bash tests/project-config/test-skill-structure.sh`. It passes when it prints `STATUS: PASSED`. Each task appends its checks as a `# --- <name> ---` block before the final `if [[ "$FAILURES" ...`, using the existing `require_file`, `require_text`, `forbid_text` and `require_order` helpers.
- **Fork version after this work:** `6.4.2-tf.3`, set with `scripts/bump-version.sh 6.4.2-tf.3`.
- **Commit trailer** on every commit: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **The same issue is seen by two queues, or by a queue and the backlog in one run.** For example, an issue carries both `plan-approved` and new human feedback. Expected: it is dispatched at most once per run, and resume wins over revision. Pinned in Task 5 (`"dispatched at most once per run"`).
2. **The approval is older than the latest plan.** A human added `plan-approved`, then commented, and a revision was posted. Expected: the old approval does not count, because the `labeled` event must follow the latest plan comment. Pinned in Task 3 (`"comes after the latest"`).
3. **The dispatch fails after the claim.** Expected: the claim is undone, so the issue is not stranded with `ai-in-progress` and no worker. Pinned in Task 5 (`"undo the claim"`).
4. **A decomposition child lands in a repo that isn't onboarded.** Expected: the child is created without `ai-ready`, and the parent gets `needs-human` naming the repo. Pinned in Task 3 (`"without \`ai-ready\`"`).
5. **A worker's provider is "installed but logged out"** (the revoked Codex token seen on `tuliofaria-pc-ubuntu`). Expected: the preflight fails that worker on `constraints`, not on `--version`. Pinned in Task 6 (`"constraints"` and the `--version` sentence).

---

### Task 1: T3 spikes S1–S3

The controller runs this task itself. It needs T3 tools, and its results decide wording in Tasks 4, 5 and 9. No subagent.

**Files:**
- Create: `docs/superpowers/specs/2026-12-05-ai-software-factory-spikes.md`

**Interfaces:**
- Produces: the spikes file, with one `## S<n>` section per spike, each stating `Result: PASS` or `Result: FAIL`, the evidence, and the wording later tasks must use. Tasks 4, 5 and 9 read it.

- [ ] **Step 1: Scratch project.** In the scratchpad, create a git repo `spike-factory` holding `.claude/skills/spike-echo/SKILL.md`:
  - frontmatter: `name: spike-echo`, `description: Spike only`, `disable-model-invocation: true`;
  - body: `Reply with exactly: SPIKE-ECHO-EXPANDED`.

  Register it with `t3_project_create` (`workspaceRoot` = that folder) on this environment, `8041a1f3-2b22-489f-bb18-a1a331a185a3`.
- [ ] **Step 2: S1 + S3 (dispatch).** Run `delegate_task` with:
  - `target: {environmentId: "8041a1f3-2b22-489f-bb18-a1a331a185a3", projectId: <scratch>, providerInstanceId: "claudeAgent", model: "claude-sonnet-5-5"}`;
  - `isolation: "worktree"`, `title: "spike: S1"`;
  - `task: "/spike-echo"`.

  Read the result.
  - **S3:** PASS if the task was accepted and ran.
  - **S1 (dispatch):** PASS if the final text is `SPIKE-ECHO-EXPANDED`.
- [ ] **Step 3: S1 (schedule).** Run `schedule_task` with `projectId: <scratch>`, `environmentId` as above, `schedule: {type: "once", runAt: <now + 2 min, ISO>}`, `prompt: "/spike-echo"`, `title: "spike: S1 schedule"`. Wait about 3 minutes with a Monitor until-loop on `t3_thread_list(titleContains: "spike: S1 schedule")`, or check after the next turn. PASS if the run's reply is `SPIKE-ECHO-EXPANDED`.
- [ ] **Step 4: S2 (timer wakes a child).** Run `delegate_task` (same target, `title: "spike: S2"`) with this task: "Call `schedule_task` with `schedule: {type: \"once\", runAt: <now + 2 min>}`, `bindToCurrentThread: true`, `prompt: \"Reply with exactly: SPIKE-TIMER-WOKE\"`, then end your turn." After about 3 minutes, `t3_thread_read` the child thread. PASS if that same thread contains `SPIKE-TIMER-WOKE`.
- [ ] **Step 5: Clean up.**
  - Delete the scheduled tasks (`delete_scheduled_task`).
  - Delete the scratch project (`t3_project_delete`).
  - Leave the spike threads alone; Tulio can archive them.
- [ ] **Step 6: Write the spikes file.** For each spike: question, call made, result, and the consequence. For example: "S1 dispatch FAIL → `sp-factory` dispatch text is `Use the superpowers:sp-issue skill on <url> …`; scheduled prompts read `Read <plugin-root>/skills/sp-factory/SKILL.md and follow it with arguments: …`". Add S4 as `Result: deferred — needs id49-auto links`.
- [ ] **Step 7: Gate.** If S3 is FAIL, stop and ask Tulio before Task 5 (spec: "Stop and consult Tulio"). Otherwise, commit:

```bash
git add docs/superpowers/specs/2026-12-05-ai-software-factory-spikes.md
git commit -m "docs: factory T3 spike results"
```

---

### Task 2: Config keys, factory precedence, cross-review models

**Files:**
- Modify: `skills/sp-init/project-config.md` (keys table, a new `## Factory runs` section after `## Resolve the effective config`)
- Modify: `skills/sp-init/SKILL.md` (one line under Step 2's list)
- Modify: `skills/requesting-code-review/cross-provider-review.md` (`## Run a round`)
- Test: `tests/project-config/test-skill-structure.sh` (`# --- factory config ---`)

**Interfaces:**
- Produces:
  - config keys `factory`, `profile`, `requires`, `gates`, `models`, `limits`, and the "Factory runs" resolution rule. Tasks 4 and 5 cite it as `[project-config.md](../sp-init/project-config.md), "Factory runs"`;
  - the cross-review flags: Codex `-c model="<model>" -c model_reasoning_effort="<effort>"`, Claude `--model <model> --effort <effort>`.

- [ ] **Step 1: Failing tests.**

```bash
# --- factory config ---
F="skills/sp-init/project-config.md"
for k in factory profile requires gates models limits; do require_text "$F" "| \`$k\` |"; done
require_text "$F" "## Factory runs"
require_text "$F" "project > profile > org > global > default"
require_text "$F" "The local layer is ignored in factory runs."
require_text "$F" "merged per role"
require_text "$F" "pinned by the dispatch"
require_text "skills/sp-init/SKILL.md" "/sp-factory-onboard"
F="skills/requesting-code-review/cross-provider-review.md"
require_text "$F" "models.review"
require_text "$F" "-c model_reasoning_effort="
require_text "$F" "--effort"
```

- [ ] **Step 2: Run them.** `bash tests/project-config/test-skill-structure.sh`. Expected: FAIL on `| \`factory\` |`.
- [ ] **Step 3: Write.**
  - **`project-config.md`:** add the six rows exactly as spec Component 4's table (values, defaults, layers, effect). Add `## Factory runs` with: the factory precedence line, "The local layer is ignored in factory runs.", what the profile and org layers contain, `models` merged per role, `limits` read from org only, and "the policy is read at the SHA pinned by the dispatch". Add one sentence to the existing intro: interactive precedence is unchanged, and `profile` / `gates` / `models` have no effect outside factory runs.
  - **`sp-init/SKILL.md`:** "The factory keys (`factory`, `profile`, `requires`) are written by `/sp-factory-onboard`, not here."
  - **`cross-provider-review.md`:** when the resolved config has `models.review`, the Codex command adds `-c model="<model>" -c model_reasoning_effort="<effort>"`, and the Claude command adds `--model <model> --effort <effort>`. Without it, behavior is unchanged.
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`. All earlier blocks still pass.
- [ ] **Step 5: Commit.**

```bash
git add skills/sp-init/project-config.md skills/sp-init/SKILL.md skills/requesting-code-review/cross-provider-review.md tests/project-config/test-skill-structure.sh
git commit -m "feat(config): factory keys, org and profile layers, review model"
```

---

### Task 3: Factory protocol

**Files:**
- Create: `skills/sp-factory/protocol.md`
- Test: `tests/project-config/test-skill-structure.sh` (`# --- factory protocol ---`)

**Interfaces:**
- Produces: the protocol sections `## Labels`, `## Branches`, `## Markers`, `## Approval validity`, `## Human feedback`, `## Decomposition`, `## Final lines`, and `## Hand back`. Tasks 4, 5, 6 and 9 link them as `[protocol.md](../sp-factory/protocol.md)`, adjusting the relative path per file.

- [ ] **Step 1: Failing tests.**

```bash
# --- factory protocol ---
F="skills/sp-factory/protocol.md"
require_file "$F"
for l in ai-ready ai-in-progress awaiting-plan-approval plan-approved needs-human "ai-worker:<label>"; do require_text "$F" "\`$l\`"; done
for m in "<!-- sp-factory:claim worker=<label> policy=<sha> -->" "<!-- sp-factory:plan sha=<branch-head-sha> -->" \
         "<!-- sp-factory:decomposition -->" "<!-- sp-factory:children -->" \
         "<!-- sp-factory:pr-ready pr=<url> head=<sha> -->" "<!-- sp-factory:needs-human -->" "<!-- sp-factory:status -->"; do
    require_text "$F" "$m"; done
for s in "## Labels" "## Branches" "## Markers" "## Approval validity" "## Human feedback" "## Decomposition" "## Final lines" "## Hand back"; do
    require_text "$F" "$s"; done
for f in "PR <url>, head <sha>, checks <state>" "Plan posted <comment-url>, branch <branch>@<sha>, awaiting approval" \
         "Decomposition posted <comment-url>, awaiting approval" "Children created: <urls>" "Needs human: <issue-url> — <reason>"; do
    require_text "$F" "$f"; done
require_text "$F" "factory/<n>-<slug>"
require_text "$F" "comes after the latest"
require_text "$F" "issues/{n}/events"
require_text "$F" "sub_issues"
require_text "$F" "dependencies/blocked_by"
require_text "$F" "without \`ai-ready\`"
require_text "$F" "does not start with \`<!-- sp-factory\`"
require_text "$F" "remove \`needs-human\` and \`ai-in-progress\`"
```

- [ ] **Step 2: Run them.** Expected: FAIL `missing: skills/sp-factory/protocol.md`.
- [ ] **Step 3: Write `protocol.md`** from spec Component 1:
  - the label meaning ("the factory owns this issue") and the transitions table;
  - the slug rule;
  - the markers table;
  - approval validity: the `plan-approved` `labeled` event "comes after the latest" `plan` or `decomposition` comment, plus the branch-head check;
  - human feedback;
  - the decomposition steps 1–4, with the REST paths;
  - the five final lines;
  - the hand-back sentence: "To hand this back to the factory, answer here and remove `needs-human` and `ai-in-progress`."
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`.
- [ ] **Step 5: Commit.** `git add skills/sp-factory/protocol.md tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(factory): GitHub protocol for the factory"`.

---

### Task 4: `sp-issue` worker and its run contract

**Files:**
- Create: `skills/sp-issue/SKILL.md`, `skills/sp-issue/unattended.md`
- Test: `tests/project-config/test-skill-structure.sh` (`# --- sp-issue ---`)

**Interfaces:**
- Consumes:
  - Task 2's "Factory runs" rule;
  - Task 3's sections;
  - the spikes file for the invocation wording;
  - the dispatch inputs from Task 5: issue URL, `policy <owner>/factory@<sha>`, and `stage <new|revise|resume>`.
- Produces: skill `superpowers:sp-issue`, which accepts those three inputs in its arguments or task text.

- [ ] **Step 1: Failing tests.**

```bash
# --- sp-issue ---
F="skills/sp-issue/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-issue"
forbid_text "$F" "disable-model-invocation"
require_text "$F" "[unattended.md](unattended.md)"
require_text "$F" "../sp-factory/protocol.md"
require_text "$F" "../sp-init/project-config.md"
require_text "$F" "GitHub wins"
require_text "$F" "first match wins"
for s in watch decompose revise execute continue new; do require_text "$F" "**$s**"; done
require_text "$F" "no actionable stage"
for k in brainstorming writing-plans subagent-driven-development executing-plans finishing-a-development-branch; do
    require_text "$F" "superpowers:$k"; done
require_text "$F" "origin/<default-branch>"
require_text "$F" "Closes #<n>"
require_text "$F" "limits.maxReviewRounds"
require_text "$F" "limits.maxPrWatchRounds"
require_order "$F" "## Proof" "Closes #<n>"
F="skills/sp-issue/unattended.md"
require_file "$F"
require_text "$F" "Never end a turn with a question"
require_text "$F" "**Assumptions**"
require_text "$F" "**Needs attention**"
require_text "$F" "Decompositions always stop"
require_text "$F" "Two attempts, then \`needs-human\`"
require_text "$F" "\`finish: pr\`, always"
require_text "$F" "Cross-provider review: not run — <reason>"
require_text "$F" "repo has no verify skill (run /sp-factory-onboard)"
require_text "$F" "models.build"
require_text "$F" "Answer every thread first"
```

- [ ] **Step 2: Run them.** Expected: FAIL `missing: skills/sp-issue/SKILL.md`.
- [ ] **Step 3: Write `unattended.md`** from spec Component 3, "`unattended.md`": the opening rule, the approvals table, the `needs-human` table, models per role, and the hand-back pointer to protocol.md.
- [ ] **Step 4: Write `SKILL.md`** from spec Component 3, "`SKILL.md`":
  - the description, exactly: "Use only when a factory dispatch, or your human partner, asks to run sp-issue on a GitHub issue URL — runs one issue to a PR (or to a plan gate) under the factory's run contract";
  - inputs, the start steps, and the ordered stage table ("first match wins"; "GitHub wins" over the hint);
  - each stage's steps, and the PR body order (`## Proof` before `Closes #<n>`);
  - "end with exactly one final line from protocol.md".

  Add `## Adapter: T3` only if the spikes file says the invocation needs harness specifics. Otherwise there is none.
- [ ] **Step 5: Run.** Expected: `STATUS: PASSED`.
- [ ] **Step 6: Commit.** `git add skills/sp-issue tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(factory): sp-issue worker and unattended run contract"`.

---

### Task 5: `sp-factory` foreman

**Files:**
- Create: `skills/sp-factory/SKILL.md`
- Test: `tests/project-config/test-skill-structure.sh` (`# --- sp-factory ---`)

**Interfaces:**
- Consumes: Task 3's protocol; Task 6's preflight, by link `[Preflight](../sp-worker-check/SKILL.md#preflight)`. Task 6 lands after this one; the link is checked there. Also the spikes file's dispatch wording.
- Produces: skill `superpowers:sp-factory`, arguments `<owner>/factory [--dry-run]`.

- [ ] **Step 1: Failing tests.**

```bash
# --- sp-factory ---
F="skills/sp-factory/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-factory"
require_text "$F" "disable-model-invocation: true"
require_text "$F" "<HARD-GATE>"
require_text "$F" "</HARD-GATE>"
require_order "$F" "<HARD-GATE>" "## Steps"
for t in "placement.never" "whenNoWorker" "--dry-run" "-label:ai-in-progress -label:needs-human" "--limit 1000" \
         "canonicalKey" "t3_thread_launch" "workspaceStrategy" "delegatedFrom" "titleContains: \"factory: \"" "t3_project_clone" "t3_project_create" \
         "maxPerRepo" "Factory status" "Stale claims" "Stuck watches" "undo the claim" "dispatched at most once per run" \
         "superpowers:sp-issue" "## Adapter: T3" "no dispatch adapter for this harness" "protocol.md" \
         "../sp-worker-check/SKILL.md#preflight" "blocked by #"; do
    require_text "$F" "$t"; done
```

- [ ] **Step 2: Run them.** Expected: FAIL `missing: skills/sp-factory/SKILL.md`.
- [ ] **Step 3: Write `SKILL.md`** from spec Component 2:
  - frontmatter: description "Use only when your human partner or a scheduled task explicitly runs /sp-factory — runs one foreman pass over the org backlog";
  - the HARD-GATE block verbatim from the spec;
  - `## Steps` 1–10 in harness-neutral words: "dispatch to the worker's environment", "list live factory runs on a worker";
  - the queue rule: an issue is "dispatched at most once per run", and resume wins over revision;
  - the report contents, with `Stale claims` and `Stuck watches` subsections;
  - `## Adapter: T3`, mapping each neutral step to its tool and exact arguments (`t3_environment_read`, `t3_environment_links`, `orchestrator_capabilities`, `t3_thread_list`, `t3_project_list` / `t3_project_clone` / `t3_project_create`, `t3_thread_launch`, and the remote `delegate_task` fallback);
  - the dispatch message `/superpowers:sp-issue <issue-url> policy=<owner>/factory@<sha> stage=<new|revise|resume>`;
  - the sentence for other harnesses: "no dispatch adapter for this harness".
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`.
- [ ] **Step 5: Commit.** `git add skills/sp-factory/SKILL.md tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(factory): sp-factory foreman"`.

---

### Task 6: `sp-worker-check`

**Files:**
- Create: `skills/sp-worker-check/SKILL.md`
- Test: `tests/project-config/test-skill-structure.sh` (`# --- sp-worker-check ---`)

**Interfaces:**
- Produces: a `## Preflight` section, which Task 5 links; arguments `[<label>] [--preflight]`.

- [ ] **Step 1: Failing tests.**

```bash
# --- sp-worker-check ---
F="skills/sp-worker-check/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-worker-check"
require_text "$F" "disable-model-invocation: true"
for t in "## Preflight" "## Full check" "## Foreman host" "## Guided link" "## Adapter: T3" "--preflight" \
         "constraints" "claude auth status" "loggedIn" "codex login status" "gh auth status" "read:org" \
         "node -v" "pnpm -v" "installed_plugins.json" "xcodebuild -version" "t3_environment_links" \
         "t3 pair" "request_secret" "t3_environment_link" "<projectRoot>/factory" "Factory status" \
         "\`--version\` alone does not prove a login" "never on a schedule"; do
    require_text "$F" "$t"; done
require_text "skills/sp-factory/SKILL.md" "../sp-worker-check/SKILL.md#preflight"
```

The last line checks that Task 5 links the section by its anchor.

- [ ] **Step 2: Run them.** Expected: FAIL `missing: skills/sp-worker-check/SKILL.md`.
- [ ] **Step 3: Write `SKILL.md`** from spec Component 8:
  - the home project;
  - Preflight, Full check (the plugin version read from `~/.claude/plugins/installed_plugins.json`, the `superpowers@*` entry, compared across workers), Foreman host, Guided link ("only when run by hand, never on a schedule");
  - output;
  - `## Adapter: T3`.

  Keep the heading exactly `## Preflight` so Task 5's `#preflight` anchor resolves.
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`.
- [ ] **Step 5: Commit.** `git add skills/sp-worker-check skills/sp-factory/SKILL.md tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(factory): sp-worker-check fleet checklist"`.

---

### Task 7: `sp-factory-onboard`

**Files:**
- Create: `skills/sp-factory-onboard/SKILL.md`
- Test: `tests/project-config/test-skill-structure.sh` (`# --- sp-factory-onboard ---`)

- [ ] **Step 1: Failing tests.**

```bash
# --- sp-factory-onboard ---
F="skills/sp-factory-onboard/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-factory-onboard"
require_text "$F" "disable-model-invocation: true"
for t in "labels.json" "gh label create" "--force" "exclude" "astro.config" "\`requires\`" '"ios"' \
         "superpowers:create-verification-skill" "do not set \`factory: true\`" "factory/onboard" \
         "never merges" "one question at a time" ".superpowers.json"; do
    require_text "$F" "$t"; done
```

- [ ] **Step 2: Run them.** Expected: FAIL `missing: skills/sp-factory-onboard/SKILL.md`.
- [ ] **Step 3: Write `SKILL.md`** from spec Component 9, steps 1–7, in sp-init's style: numbered steps, each question offering a default.
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`.
- [ ] **Step 5: Commit.** `git add skills/sp-factory-onboard tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(factory): sp-factory-onboard"`.

---

### Task 8: Proof — publish evidence and `## Proof`

**Files:**
- Modify: `skills/finishing-a-development-branch/pre-pr-checks.md`. Add `## Step B2: Publish evidence` after Step B and before Step C. Add a `## Proof (factory runs)` subsection to Step D.
- Test: `tests/project-config/test-skill-structure.sh` (`# --- proof ---`)

**Interfaces:**
- Consumes: `evidence.repo` from the policy, read as in Task 2's "Factory runs".
- Produces: the `## Proof` section format that Task 9's re-proof updates.

- [ ] **Step 1: Failing tests.**

```bash
# --- proof ---
F="skills/finishing-a-development-branch/pre-pr-checks.md"
for t in "## Step B2: Publish evidence" "evidence.repo" "--depth 1 --filter=blob:none --no-checkout" "<repo>-<n>" \
         "?raw=true\" width=\"640\">" "[▶ <feature>.mp4]" "10 MB" "evidence not published" "## Proof" \
         "Checked at \`<sha>\`" "Proof: not run — <reason>" "Outside factory runs" "never \`raw.githubusercontent.com\`"; do
    require_text "$F" "$t"; done
require_order "$F" "## Step B2: Publish evidence" "## Step C: Fix loop"
if [ "$(grep -c 'raw.githubusercontent.com' "$REPO_ROOT/$F")" -eq 1 ]; then
    pass "$F mentions raw.githubusercontent.com only to forbid it"
else
    fail "$F must mention raw.githubusercontent.com exactly once (the never line)"
fi
```

- [ ] **Step 2: Run them.** Expected: FAIL on `## Step B2`.
- [ ] **Step 3: Write** from spec Component 6:
  - Step B2: the scope sentence starting "Outside factory runs", then steps 1–5;
  - the Proof block template;
  - the by-profile rules;
  - the no-proof line.

  The existing "Never `git add` evidence" rules stay; add "Evidence never enters the PR branch."
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`, including the old `# --- pre-PR checks ---` block.
- [ ] **Step 5: Commit.** `git add skills/finishing-a-development-branch/pre-pr-checks.md tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(pre-pr): publish evidence and a Proof section in factory runs"`.

---

### Task 9: pr-watch — T3 adapter, answer everything, factory stop, re-proof

**Files:**
- Modify: `skills/finishing-a-development-branch/pr-watch.md`. Add `## Adapter: T3` after `## The loop`'s **Waiting** block, `## Answer everything before stopping` before `## Report`, and `## In a factory run` after `## Report`. Annotate the budget line.
- Test: `tests/project-config/test-skill-structure.sh` (`# --- pr-watch factory ---`)

**Interfaces:**
- Consumes: Task 3's markers (`pr-ready`, `needs-human`); the spikes file, S2, for the timer wording; Task 8's `## Proof` and Step B (re-proof calls Step B for the touched features, then Step B2).

- [ ] **Step 1: Failing tests.**

```bash
# --- pr-watch factory ---
F="skills/finishing-a-development-branch/pr-watch.md"
for t in "## Adapter: T3" "watch_pull_request" "until: \"checks\"" "end the turn" "Do not call it again on a wake" \
         "unwatch_pull_request" "Budget state comes from GitHub" "## Answer everything before stopping" \
         "left for human review" "Replies never use a round" "noted, out of scope for this PR" \
         "## In a factory run" "pr-ready" "stale since" "limits.maxPrWatchRounds" "../sp-factory/protocol.md"; do
    require_text "$F" "$t"; done
require_order "$F" "## Answer everything before stopping" "## Report"
```

Plus, per the spikes file:
- **S2 PASS:** `require_text "$F" "bindToCurrentThread"` and `require_text "$F" "type: \"once\""`.
- **S2 FAIL:** `require_text "$F" "stuck watch"`.

- [ ] **Step 2: Run them.** Expected: FAIL on `## Adapter: T3`.
- [ ] **Step 3: Write** from spec Component 5:
  - **Adapter:** steps 1–5. The timer wording follows S2.
  - **Answer everything:** all harnesses; Grok Minor and pre-existing only in factory runs.
  - **Factory stop:** `pr-ready` or `needs-human`, linking protocol.md, plus the re-proof paragraph.
  - **Budget line:** append "(in factory runs, `limits.maxPrWatchRounds`)" to the existing "at most 3 rounds" line, leaving the original words in place so the existing `3 rounds` check passes.
- [ ] **Step 4: Run.** Expected: `STATUS: PASSED`, including the old `# --- PR watch ---` block.
- [ ] **Step 5: Commit.** `git add skills/finishing-a-development-branch/pr-watch.md tests/project-config/test-skill-structure.sh`, then `git commit -m "feat(pr-watch): T3 adapter, answer every thread before stopping, factory stop"`.

---

### Task 10: README fork section and version

**Files:**
- Modify: `README.md`. Add a `### AI software factory` subsection at the end of `## Fork: Project Config, …` and before `## The Basic Workflow`. Leave the heading and the TOC unchanged.
- Modify: the manifests, through `scripts/bump-version.sh`.
- Test: `tests/project-config/test-skill-structure.sh` (`# --- factory README ---`)

- [ ] **Step 1: Failing tests.**

```bash
# --- factory README ---
for t in "### AI software factory" "/sp-factory" "sp-issue" "/sp-worker-check" "/sp-factory-onboard" \
         "\`ai-ready\`" "\`plan-approved\`" "placement.never" "every 30 minutes" "every 6 hours" "never merges"; do
    require_text "README.md" "$t"; done
```

- [ ] **Step 2: Run them.** Expected: FAIL on `### AI software factory`.
- [ ] **Step 3: Write** from spec Component 10. Keep it under about 40 lines. Name the policy repo generically as `<owner>/factory`, with `id49/factory` as the example.
- [ ] **Step 4: Bump.** Run `scripts/bump-version.sh 6.4.2-tf.3`, then `scripts/bump-version.sh --check`. Expected: every file reports `6.4.2-tf.3`. Run `git status` and commit only the files the script changed.
- [ ] **Step 5: Run the full suites.**
  - `bash tests/project-config/test-skill-structure.sh` → `STATUS: PASSED`.
  - `bash tests/hooks/test-session-start.sh` and `bash tests/version-bump/test-bump-version.sh` → no failures.
- [ ] **Step 6: Commit.** `git add README.md tests/project-config/test-skill-structure.sh <bumped files>`, then `git commit -m "docs: AI software factory in the fork README; version 6.4.2-tf.3"`.

---

### Task 11: Behavioral check, read-only

The controller runs this task itself. It needs T3 tools. Nothing is labeled or dispatched.

- [ ] **Step 1: Worker check, local.** Follow this worktree's `skills/sp-worker-check/SKILL.md` with `--preflight` for `tuliofaria-pc-ubuntu`. Expected: FAIL on Codex `constraints` while its token stays revoked. That is a real finding, and it proves the check. Record the table.
- [ ] **Step 2: Foreman dry run.** Follow this worktree's `skills/sp-factory/SKILL.md` with `id49/factory --dry-run`. Expected:
  - the policy loads at a SHA;
  - the backlog query runs;
  - excluded and non-opted-in repos are listed;
  - placement shows `tuliofaria-pc-ubuntu` capacity per preflight, and the other workers at capacity 0 ("not linked from this environment");
  - no labels, no comments, no dispatch.

  Confirm with `gh search issues --owner id49 --label ai-in-progress --state open` before and after (same count).
- [ ] **Step 3: Record results** for the PR body: both tables, plus the list of end-to-end checks left for after release, which are spec Testing items 2–5 and need the plugin at `6.4.2-tf.3` on the workers.
