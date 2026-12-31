#!/usr/bin/env bash
# Structural checks for the fork's project-config skills.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FAILURES=0

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILURES=$((FAILURES + 1)); }

require_file() {
    if [ -f "$REPO_ROOT/$1" ]; then pass "exists: $1"; else fail "missing: $1"; fi
}

require_text() {
    if [ -f "$REPO_ROOT/$1" ] && grep -qF -- "$2" "$REPO_ROOT/$1"; then
        pass "$1 contains: $2"
    else
        fail "$1 lacks: $2"
    fi
}

forbid_text() {
    if [ -f "$REPO_ROOT/$1" ] && ! grep -qF -- "$2" "$REPO_ROOT/$1"; then
        pass "$1 omits: $2"
    else
        fail "$1 has or is missing: $2"
    fi
}

require_order() {
    local a b
    a=$(grep -nF -- "$2" "$REPO_ROOT/$1" 2>/dev/null | head -1 | cut -d: -f1 || true)
    b=$(grep -nF -- "$3" "$REPO_ROOT/$1" 2>/dev/null | head -1 | cut -d: -f1 || true)
    if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then
        pass "$1 orders: $2 before $3"
    else
        fail "$1 order wrong or missing: $2 before $3"
    fi
}

echo "Project config skill structure"

# --- sp-init + project-config reference ---
require_file "skills/sp-init/project-config.md"
require_text "skills/sp-init/project-config.md" "## Resolve the effective config"
require_text "skills/sp-init/project-config.md" ".superpowers/config.local.json"
require_text "skills/sp-init/project-config.md" "--git-common-dir"
require_text "skills/sp-init/project-config.md" "~/.config/superpowers/config.json"
require_file "skills/sp-init/SKILL.md"
require_text "skills/sp-init/SKILL.md" "name: sp-init"
require_text "skills/sp-init/SKILL.md" "disable-model-invocation: true"
require_text "skills/sp-init/SKILL.md" "project-config.md"
require_text "skills/sp-init/SKILL.md" "codex login status"
require_text "skills/sp-init/SKILL.md" "\`execution\`"
require_text "skills/sp-init/project-config.md" '"execution": "ask"'
require_text "skills/sp-init/project-config.md" '"watchPr": false'
require_text "skills/sp-init/project-config.md" '| `watchPr` |'
require_text "skills/sp-init/SKILL.md" '`watchPr`'
require_text "skills/sp-init/SKILL.md" "gh auth status"
require_text "skills/sp-init/SKILL.md" ".gitignore"
require_text "skills/sp-init/SKILL.md" "git check-ignore -q .superpowers/config.local.json"
require_text "skills/sp-init/SKILL.md" "git check-ignore -q .superpowers.json"
require_text "skills/sp-init/SKILL.md" "Never commit"
require_text "skills/sp-init/project-config.md" '"blastRadius": false'
require_text "skills/sp-init/project-config.md" '"verify": false'
require_text "skills/sp-init/project-config.md" '| `blastRadius` |'
require_text "skills/sp-init/project-config.md" '| `verify` |'
require_text "skills/sp-init/SKILL.md" '`blastRadius` — run blast-radius before every PR?'
require_text "skills/sp-init/SKILL.md" "\`verify\` — verify the real app (the project's \`verify-<app>\` skill) before every PR?"
require_order "skills/sp-init/SKILL.md" '`crossReview` —' '`blastRadius` —'
require_order "skills/sp-init/SKILL.md" '`verify` —' '`execution` —'

# --- sp router ---
require_file "skills/sp/SKILL.md"
require_text "skills/sp/SKILL.md" "name: sp"
require_text "skills/sp/SKILL.md" "disable-model-invocation: true"
require_text "skills/sp/SKILL.md" '$ARGUMENTS'
require_text "skills/sp/SKILL.md" "superpowers:using-superpowers"
require_text "skills/sp/SKILL.md" "superpowers:systematic-debugging"
require_text "skills/sp/SKILL.md" "superpowers:brainstorming"
require_text "skills/sp/SKILL.md" "superpowers:subagent-driven-development"
require_text "skills/sp/SKILL.md" "superpowers:executing-plans"
require_text "skills/sp/SKILL.md" "../sp-init/project-config.md"
require_text "skills/sp/SKILL.md" "superpowers:finishing-a-development-branch"
require_text "skills/sp/SKILL.md" "rest of this session"
require_text "skills/sp/SKILL.md" "it wins over the config"

# --- cross-provider review ---
F="skills/requesting-code-review/cross-provider-review.md"
require_file "$F"
require_text "$F" "codex review --base"
require_text "$F" "claude -p"
require_text "$F" "code-reviewer.md"
require_text "$F" "superpowers:receiving-code-review"
require_text "$F" "No round 3"
require_text "$F" "## Cross-provider review ("
require_text "$F" "Never skip the review silently"
require_text "$F" "escalated"
require_text "$F" "[BASE_SHA]"
require_text "$F" "exit="

# --- finishing honors config ---
F="skills/finishing-a-development-branch/SKILL.md"
require_text "$F" "## Step 2b: Load Project Config"
require_text "$F" "../sp-init/project-config.md"
require_text "$F" 'finish: "pr"'
require_text "$F" "../requesting-code-review/cross-provider-review.md"
require_text "$F" "Config says \`pr\`, but this one feels like a local merge"
require_text "$F" "\`watchPr\`"
require_text "$F" "[pr-watch.md](pr-watch.md)"
require_text "$F" "Checks are still running — I'll report the URL and stop"
require_text "README.md" "watchPr"
require_text "README.md" "blastRadius"
require_text "README.md" "verify-<app>"
require_text "README.md" "docs/vendored/pstack/"

# --- writing-plans honors execution ---
F="skills/writing-plans/SKILL.md"
require_text "$F" "../sp-init/project-config.md"
require_text "$F" "Project config sets \`execution: <value>\`"
require_text "$F" "stated explicitly in the conversation wins over the config"

# --- PR watch ---
F="skills/finishing-a-development-branch/pr-watch.md"
require_file "$F"
require_text "$F" "gh auth status"
require_text "$F" "Before the push, record the check names on the PR"
require_text "$F" "each name you recorded before the push"
require_text "$F" "gh pr checks"
require_text "$F" "rate limited by coderabbit.ai"
require_text "$F" "review in progress by coderabbit.ai"
require_text "$F" "No actionable comments"
require_text "$F" "headCommitId"
require_text "$F" "@coderabbitai review"
require_text "$F" "Run on-demand review"
require_text "$F" "by Grok PR Reviewer"
require_text "$F" "does not end with \`by Grok PR Reviewer\`"
require_text "$F" "superpowers:receiving-code-review"
require_text "$F" "superpowers:systematic-debugging"
require_text "$F" "gh run rerun"
require_text "$F" "3 rounds"
require_text "$F" "2 re-triggers"
require_text "$F" "20 minutes"
require_text "$F" "no push on a red suite"
require_text "$F" "## PR watch"
require_text "$F" "leave the rest of the body untouched"
require_text "$F" "never force-push"
# fix round and final-review wave
require_text "$F" "**Register first.**"
require_text "$F" "no checks reported"
require_text "$F" "CodeRabbit's own status, always green, is"
require_text "$F" "until that check is no longer"
require_text "$F" "reads \"Review finished\""
require_text "$F" "Act only on a block whose \`updated_at\` is after your last"
require_text "$F" "**Otherwise, stop.**"
require_text "$F" "Outside diff range comments"
require_text "$F" "\"Nitpick comments\""
require_text "$F" "60 minutes"
require_text "$F" "headRefName"
require_text "$F" "git push origin HEAD:<headRefName>"
require_text "$F" "post no \"Fixed in\" reply"
require_text "$F" "Only after the push succeeds"
require_text "$F" "\`coderabbitai\` (GraphQL)"
require_text "$F" "-F body=@<file>"
require_text "$F" "Ours are the replies you posted in"
require_text "$F" "compare \`date -u\` with the target time"
require_text "$F" "<what is left, and why>"

# --- vendored pstack ---
F="skills/blast-radius/SKILL.md"
require_file "$F"
require_text "$F" "name: blast-radius"
require_text "$F" "### How sure are you"
require_text "$F" "git log <base>..HEAD"
require_text "$F" "When \`crossReview\` is on, a second model reviews after this step; do not run another."
forbid_text "$F" "disable-model-invocation"
for t in ".cursor/skills" "\`how\`" "\`why\`" "unslop" "arena"; do forbid_text "$F" "$t"; done
require_file "docs/vendored/pstack/LICENSE"
require_text "docs/vendored/pstack/LICENSE" "Lauren Tan"
for s in blast-radius create-verification-skill maintain-verification-skill; do
    require_text "skills/$s/LICENSE" "Lauren Tan"
done
require_text "docs/vendored/pstack/README.md" "Pinned SHA: ae5650febf4320793844c12c4adaa937f417f8da"
require_text "docs/vendored/pstack/README.md" "### blast-radius"
F="skills/create-verification-skill/SKILL.md"
require_file "$F"
require_text "$F" "name: create-verification-skill"
require_text "$F" ".claude/skills/verify-<app>/"
require_text "$F" "AskUserQuestion"
require_text "$F" "/superpowers:maintain-verification-skill"
forbid_text "$F" "disable-model-invocation"
for r in README.md create-note.md search.md; do
    require_file "skills/create-verification-skill/references/feature-map-example/$r"
done
F="skills/maintain-verification-skill/SKILL.md"
require_file "$F"
require_text "$F" "disable-model-invocation: true"
require_text "$F" ".claude/skills/verify-*/"
require_text "$F" "\`Explore\` subagent"
for F in skills/create-verification-skill/SKILL.md skills/maintain-verification-skill/SKILL.md; do
    for t in ".cursor/skills" "Claude Code adapter" "docs/harness"; do forbid_text "$F" "$t"; done
done
require_text "docs/vendored/pstack/README.md" "### create-verification-skill"
require_text "docs/vendored/pstack/README.md" "### maintain-verification-skill"
F="scripts/pstack-upstream-diff.sh"
require_file "$F"
if [[ -x "$REPO_ROOT/$F" ]]; then
    pass "$F is executable"
else
    fail "$F is not executable"
fi
require_text "$F" "mktemp -d"
require_text "$F" "Pinned SHA:"
require_text "$F" "trap"
tmp_readme=$(mktemp)
echo "no sha here" > "$tmp_readme"
if PSTACK_README="$tmp_readme" "$REPO_ROOT/scripts/pstack-upstream-diff.sh" >/dev/null 2>&1; then
    fail "pstack-upstream-diff.sh exits non-zero without a pinned SHA"
else
    pass "pstack-upstream-diff.sh exits non-zero without a pinned SHA"
fi
rm -f "$tmp_readme"

# --- pre-PR checks ---
F="skills/finishing-a-development-branch/pre-pr-checks.md"
require_file "$F"
for t in "## Step A: Blast radius" "## Step B: Verify" "## Step C: Fix loop" "## Step D: PR body" \
         "## Interaction with cross-review and pr-watch" "superpowers:blast-radius" "superpowers:create-verification-skill" \
         ".claude/skills/" ".agents/skills/" ".cursor/skills/" \
         "Generate one now (create-verification-skill, once per repo) or skip verification for this PR?" \
         "chore: add verify-<app> skill" "fix: update verify-<app> skill" "fix: address pre-PR check findings" \
         "At most 2 fix rounds" "No PR is opened" "Never edit product code for drift" \
         "fix the environment, or skip verification for this PR?" \
         "Exclude the verification skill's own directory" "Never \`git add\` evidence" \
         "When only one of the two keys is \`true\`" \
         "## Verification (verify-<app>)" "Not run — " "do not re-run pre-PR checks" \
         "re-run that feature once" "still fails after a harness fix" \
         "fix all blocking findings from that pass" "Run every enabled step to completion" \
         "Never \`git add\` evidence in any of" "A skip your human partner chose holds for the rest of this run" \
         "When unsure, include the feature" "**Checked at:** \`<short sha>\`" \
         "Not re-run after cross-review fixes <shas>." "is a Product failure, not an Environment"; do
    require_text "$F" "$t"
done
forbid_text "$F" "treat that as an Environment"
require_text "$F" "the skill's files by explicit path (never evidence)"
forbid_text "$F" "\`git add -f\` the skill directory"
require_text "skills/finishing-a-development-branch/pr-watch.md" "verification was not re-run"
F="skills/finishing-a-development-branch/SKILL.md"
require_text "$F" "[pre-pr-checks.md](pre-pr-checks.md)"
require_text "$F" "\`blastRadius\`"
require_text "$F" "mark that file's sections as"
require_order "$F" "[pre-pr-checks.md](pre-pr-checks.md)" "../requesting-code-review/cross-provider-review.md"
require_text "$F" "The tests pass, so verification is redundant"
require_text "$F" "This risk is probably fine"
require_text "$F" "I'll simplify the journey so it passes"

# --- factory config ---
F="skills/sp-init/project-config.md"
for k in factory profile requires gates models limits; do require_text "$F" "| \`$k\` |"; done
require_text "$F" "| Key | Values | Default | Layers read | Effect |"
require_text "$F" "|---|---|---|---|---|"
require_text "$F" "| \`factory\` | \`true\` \\| \`false\` | \`false\` | project only | The repo takes part in the factory. |"
require_text "$F" "| \`mode\` | \`\"auto\"\` \\| \`\"manual\"\` | \`\"auto\"\` | all | "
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

# --- factory protocol ---
require_text "skills/sp-factory/protocol.md" "not from the parent body"
F="skills/sp-factory/protocol.md"
require_file "$F"
for l in ai-ready ai-in-progress awaiting-plan-approval plan-approved needs-human "ai-worker:<label>"; do require_text "$F" "\`$l\`"; done
for m in "<!-- sp-factory:claim worker=<label> policy=<sha> -->" "<!-- sp-factory:plan sha=<branch-head-sha> -->" \
         "<!-- sp-factory:decomposition -->" "<!-- sp-factory:children -->" \
         "<!-- sp-factory:pr-ready pr=<url> head=<sha> -->" "<!-- sp-factory:needs-human -->" "<!-- sp-factory:status -->"; do
    require_text "$F" "$m"; done
for s in "## Labels" "## Branches" "## Markers" "## Open gate" "## Threads" "## Approval validity" "## Human feedback" "## Decomposition" "## Final lines" "## Hand back"; do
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
require_text "$F" "is an ancestor of the branch head"
require_text "$F" "git diff --quiet <sha> <head> -- docs/superpowers/specs docs/superpowers/plans"
require_text "$F" "pushes the branch"
require_text "$F" "existing sub-issues"
forbid_text "$F" "must also equal"
require_text "$F" "<!-- sp-factory:fleet -->"
require_text "skills/sp-worker-check/SKILL.md" "\`maxParallel\`, \`foreman\`, \`reserve\`"
require_text "$F" "removes \`plan-approved\`"
require_text "$F" "the issue carries it now"
require_text "$F" "has no feedback"
require_text "$F" "## Gate skip"
require_text "$F" "\`plan-gate:skip\`"
require_text "$F" "<!-- sp-factory:plan sha=<branch-head-sha> gate=skip -->"
require_text "$F" "<!-- sp-factory:decomposition gate=skip -->"
require_text "$F" "<!-- sp-factory:child parent=<parent-issue-url> -->"
require_text "$F" "never by the worker on its own judgment"
require_text "$F" "limits.gateSkipMaxFiles"
require_text "$F" "limits.maxAutoChildren"
require_text "$F" "the revised plan or decomposition waits"
require_text "$F" "## Intake issues"
require_text "$F" "<!-- sp-intake v1 -->"
for s in "## Context" "## Goal" "## Expected behavior" "## Acceptance criteria" "## Out of scope" "## Decisions" "## Open questions"; do
    require_text "$F" "\`$s\`"; done
require_text "$F" "The issue decides X; I think it is wrong because Y; I propose Z."
require_text "$F" "an objection to a decision of an intake issue"
require_text "$F" "is an ordinary gap"
require_text "$F" "Any other version"
require_text "$F" "Style preferences are not objections"
require_text "$F" "carry the parent's decisions that concern them"
require_text "$F" "A child's \`## Decisions\`, copied from an intake parent, binds the child's run the same way."
require_text "$F" "when the parent is an intake issue or carries copied \`## Decisions\`"
require_text "$F" "holding the decisions that concern that child"
require_order "$F" "holding the decisions that concern that child" "2. Adds each child as a sub-issue"
require_text "$F" "stop before committing a spec or plan that depends on the decision"
require_text "$F" "do not raise the same objection again"
require_text "$F" "With no answer on hand-back, the issue's decision stands."
require_text "$F" "an objection in a decomposition waits at that gate"
require_text "$F" "Two decisions that contradict each other"
require_order "$F" "## Gate skip" "## Intake issues"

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
require_text "$F" "../sp-factory/protocol.md#threads"
require_text "$F" "Never settle on \`Needs human\` or \`PR\`"
for k in brainstorming writing-plans subagent-driven-development executing-plans finishing-a-development-branch; do
    require_text "$F" "superpowers:$k"; done
require_text "$F" "origin/<default-branch>"
require_text "$F" "Closes #<n>"
require_text "$F" "limits.maxReviewRounds"
require_text "$F" "limits.maxPrWatchRounds"
require_order "$F" "## Proof" "Closes #<n>"
require_text "$F" "**Gate skip:**"
require_text "$F" "A revision always waits"
F="skills/sp-issue/unattended.md"
require_file "$F"
require_text "$F" "Never end a turn with a question"
require_text "$F" "**Assumptions**"
require_text "$F" "**Needs attention**"
require_text "$F" "Decompositions stop"
forbid_text "$F" "Decompositions always stop"
require_text "$F" "A taken gate skip"
require_text "$F" "Two attempts, then \`needs-human\`"
require_text "$F" "\`finish: pr\`, always"
require_text "$F" "Cross-provider review: not run — <reason>"
require_text "$F" "repo has no verify skill (run /sp-factory-onboard)"
require_text "$F" "models.build"
require_text "$F" "Answer every thread first"
require_text "skills/sp-issue/SKILL.md" "no \`plan\` and no \`decomposition\` comment"
require_text "skills/sp-issue/SKILL.md" "--head <branch>"
require_text "skills/sp-issue/SKILL.md" "after the latest \`needs-human\` comment"
forbid_text "skills/sp-issue/SKILL.md" "after the latest factory comment"
require_text "skills/sp-issue/SKILL.md" "placement.never"
require_text "skills/sp-issue/SKILL.md" "Needs human: <issue-url> — this environment is in placement.never"
require_text "skills/sp-issue/SKILL.md" "t3_environment_read"
require_text "skills/sp-issue/SKILL.md" "remove \`plan-approved\`"
require_text "skills/sp-issue/unattended.md" "more than one \`verify-*\` skill"
require_text "skills/sp-issue/unattended.md" "Never offered"
require_text "skills/sp-issue/SKILL.md" "../sp-factory/protocol.md#intake-issues"
require_text "skills/sp-issue/SKILL.md" "\`## Decisions\`"
require_text "skills/sp-issue/unattended.md" "Brainstorming: an intake issue's \`## Decisions\`"
require_text "skills/sp-issue/unattended.md" "Objection to an intake decision"
require_text "skills/sp-issue/SKILL.md" "changes a decision the committed spec or plan depends on"
require_text "skills/sp-issue/unattended.md" "../sp-factory/protocol.md#intake-issues"

# --- sp-intake ---
F="skills/sp-intake/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-intake"
forbid_text "$F" "disable-model-invocation"
forbid_text "$F" "](../"
forbid_text "$F" "](./"
forbid_text "$F" "id49"
forbid_text "$F" "tuliofaria"
for t in "<!-- sp-intake v1 -->" "## Context" "## Goal" "## Expected behavior" "## Acceptance criteria" \
         "## Out of scope" "## Decisions" "## Open questions" "## Adapter: GitHub MCP" "## Adapter: gh" \
         "gh repo list" "gh api repos/<owner>/<repo>/contents/" "gh search issues" "gh issue create" "gh issue comment" "--label" \
         "\"factory\": true" "allowGateSkip" "\`plan-gate:skip\`" "\`ai-ready\`" "backlog.owner" \
         "one question at a time" "at most six" "same thing, or new?" "never *how*" \
         "only after your human partner says yes" "Read back"; do
    require_text "$F" "$t"; done
for t in "migration" "auth or permissions" "payments or billing" "infra or deploy" "CI config" "secrets" "deletes data"; do
    require_text "$F" "$t"; require_text "skills/sp-factory/protocol.md" "$t"; done
require_order "$F" "## Decisions" "## Open questions"
require_text "$F" "Never supply a reason yourself"
require_text "$F" "Never write \"your human partner\" in the issue"
require_text "$F" "two or three times, each with different key terms"
require_text "$F" "the repo is opted in;"
require_text "$F" "a key of \`profiles\`"
require_text "$F" "fails on a missing label"
require_text "$F" "without
\`ai-ready\` and without the gate-skip offer"
require_text "$F" "\`ai-in-progress\`, do not offer"
require_text "$F" "then adds \`ai-ready\` themselves"
require_text "$F" "decision in a few words"
forbid_text "$F" "so it can be changed later"
require_text "$F" "an owner other than"
require_text "$F" "even if it was never asked"
require_text "$F" "recompute opt-in"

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
         "../sp-worker-check/SKILL.md#preflight" "blocked by #" "protocol.md#open-gate" "2. **Resume:** an open gate" \
         "protocol.md#threads" "8. Settle earlier threads"; do
    require_text "$F" "$t"; done
require_text "skills/sp-factory/protocol.md" "removing \`awaiting-plan-approval\` too is fine"
# round-robin placement, reserve workers
for t in "Last dispatch" "\"reserve\": true" "least recently dispatched" "reserve worker only when no other worker is a candidate" \
         "reserve: yes"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
forbid_text "skills/sp-factory/SKILL.md" "**Choice:** the most free slots, then \`factory.json\` order."
# one foreman run at a time
for t in "5. One foreman at a time." "another foreman run is live" "\`factory: foreman (webhook)\`" \
         "a real run needs a foreman thread" "possibly stuck" "single-run check incomplete" "| 2. Single run |" "\`currentThreadId\`: it must be in the list"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
forbid_text "skills/sp-factory/SKILL.md" "There is no lock."
# overlap hold
for t in "**Overlap hold (backlog only):**" "clearly ask for the same change" "When unsure, do not hold." \
         "\`factory: independent of #<x>\`" "waiting: overlaps #<x>" "with or without \`needs-human\`" \
         "first line is exactly" "\`#12\` is not \`#123\`" "overlap check incomplete" "if a read fails" "issues?labels=ai-in-progress&state=open&per_page=100"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
require_order "skills/sp-factory/SKILL.md" "**Overlap hold (backlog only):**" "- **Candidates:**"
require_text "README.md" "factory: independent of #<x>"
# stale runs: the worker registers a wake, the foreman nudges once
require_text "skills/requesting-code-review/cross-provider-review.md" "t3_background_wait(taskIds"
require_text "skills/requesting-code-review/cross-provider-review.md" "**The round must wake you.**"
require_text "skills/sp-issue/SKILL.md" "with a wake registered for"
require_text "skills/sp-issue/SKILL.md" "t3_background_wait(taskIds)"
require_text "skills/sp-issue/unattended.md" "Never end a turn to wait without a registered wake."
require_text "skills/sp-factory/protocol.md" "<!-- sp-factory:nudge thread=<thread-id> -->"
for t in "**Recover a stale claim.**" "**Still busy:**" "**First stop:**" "**Second stop:**" "factory nudge: <issue-url>" \
         "needs-human after a nudge" "would nudge" "| 10. Nudge |" "t3_thread_send(environmentId, threadId, message"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
require_order "skills/sp-factory/SKILL.md" "**First stop:**" "**Second stop:**"
for t in "created after the latest \`claim\` comment" "**Re-read the issue** right before acting" "**Nudge used?**" \
         "nudge waits for a slot" "nudged run counts as a live run on its worker" "| 10. Nudge used |"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
require_order "skills/sp-factory/SKILL.md" "**Re-read the issue** right before acting" "**First stop:**"
for t in "runs in status \`waiting\` with a pending" "\`pendingBackgroundTasks\` is not empty" "--state closed --json mergedAt" "Read the thread again too"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
require_text "README.md" "records a \`nudge\` comment"
# rebase a conflicting factory PR
require_text "skills/sp-factory/protocol.md" "<!-- sp-factory:rebase pr=<url> from=<old-head> to=<new-head> onto=<base-sha> -->"
require_text "skills/sp-factory/protocol.md" "git push --force-with-lease=<branch>:<old-head> origin HEAD:<branch>"
require_text "skills/sp-factory/protocol.md" "<!-- sp-factory:claim worker=<label> policy=<sha> rebase=<pr-url> -->"
require_text "skills/sp-factory/SKILL.md" "<!-- sp-factory:claim worker=<label> policy=<sha> rebase=<pr-url> -->"
require_text "skills/sp-factory/SKILL.md" "carry no \`rebase=\` and do not count"
forbid_text "skills/sp-factory/SKILL.md" "\`claim\` comments created"
for t in "## rebase" "| **rebase**, then **watch** |" "stage=<new|revise|resume|rebase>" "git rebase origin/<default-branch>" \
         "git rebase --abort" "a migration file conflicts" "fix: adapt to <default-branch> after rebase" \
         "the branch moved during the rebase" "limits.maxRebases" "lease push"; do
    require_text "skills/sp-issue/SKILL.md" "$t"; done
require_order "skills/sp-issue/SKILL.md" "| **rebase**, then **watch** |" "| **watch** (run pr-watch only) |"
require_order "skills/sp-issue/SKILL.md" "## rebase" "## decompose"
for t in "1. **Rebase:** an issue whose open PR" "\`mergeable\` must be \`CONFLICTING\`" "limits.maxRebases" \
         "rebase budget (<N>) is spent" "a \`pr-ready\` comment after" "stage=<new|revise|resume|rebase>" \
         "no \`pr-ready\` comment after the latest \`claim\` comment"; do
    require_text "skills/sp-factory/SKILL.md" "$t"; done
require_order "skills/sp-factory/SKILL.md" "1. **Rebase:**" "2. **Resume:**"
require_text "skills/finishing-a-development-branch/pr-watch.md" "**Conflict with the base.**"
require_text "skills/finishing-a-development-branch/pr-watch.md" "before rebase onto"
require_order "skills/finishing-a-development-branch/pr-watch.md" "**Conflict with the base.**" "**Stop.**"
require_text "skills/sp-init/project-config.md" "| \`rebase\` |"
require_text "skills/sp-issue/unattended.md" "| rebase: a conflict to resolve |"
require_text "README.md" "--force-with-lease"

# --- sp-worker-check ---
F="skills/sp-worker-check/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-worker-check"
require_text "$F" "\`codex sandbox -- true\`"
require_text "$F" "disable-model-invocation: true"
for t in "## Preflight" "## Full check" "## Foreman host" "## Guided link" "## Adapter: T3" "--preflight" \
         "constraints" "claude auth status" "loggedIn" "codex login status" "gh auth status" "read:org" \
         "node -v" "pnpm -v" "installed_plugins.json" "xcodebuild -version" "t3_environment_links" \
         "t3 pair" "request_secret" "t3_environment_link" "<projectRoot>/factory" "Factory status" \
         "\`--version\` alone does not prove a login" "never on a schedule"; do
    require_text "$F" "$t"; done
require_text "skills/sp-factory/SKILL.md" "../sp-worker-check/SKILL.md#preflight"
for t in "placement.never" "skipped (never)" "no factory home project" "delegate_task" "t3_thread_launch"; do
    require_text "$F" "$t"; done
require_text "$F" "<!-- sp-factory:fleet -->"
forbid_text "$F" "<!-- sp-factory:status -->"
forbid_text "$F" "foreman-host"

# --- sp-factory-onboard ---
F="skills/sp-factory-onboard/SKILL.md"
require_file "$F"
require_text "$F" "name: sp-factory-onboard"
require_text "$F" "disable-model-invocation: true"
for t in "labels.json" "gh label create" "--force" "exclude" "astro.config" "\`requires\`" '"ios"' \
         "superpowers:create-verification-skill" "do not set \`factory: true\`" "factory/onboard" \
         "never merges" "one question at a time" ".superpowers.json"; do
    require_text "$F" "$t"; done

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

# --- pr-watch factory ---
F="skills/finishing-a-development-branch/pr-watch.md"
for t in "## Adapter: T3" "watch_pull_request" "until: \"checks\"" "end the turn" "Do not call it again on a wake" \
         "unwatch_pull_request" "Budget state comes from GitHub" "## Answer everything before stopping" \
         "left for human review" "Replies never use a round" "noted, out of scope for this PR" \
         "## In a factory run" "pr-ready" "stale since" "limits.maxPrWatchRounds" "../sp-factory/protocol.md" \
         "bindToCurrentThread" "type: \"once\""; do
    require_text "$F" "$t"; done
require_order "$F" "## Answer everything before stopping" "## Report"

# --- factory README ---
for t in "### AI software factory" "/sp-factory" "sp-issue" "/sp-worker-check" "/sp-factory-onboard" \
         "\`ai-ready\`" "\`plan-approved\`" "placement.never" "every 30 minutes" "every 6 hours" "never merges"; do
    require_text "README.md" "$t"; done
for t in "### Issue intake" "sp-intake" "<!-- sp-intake v1 -->" "https://api.githubcopilot.com/mcp/" \
         "Authorization: Bearer <token>" "Issues: read and write" "Contents: read-only" "cd skills && zip -r /tmp/sp-intake.zip sp-intake" \
         "Settings → Capabilities → Skills"; do
    require_text "README.md" "$t"; done
require_text "README.md" "and on the policy repo"
require_order "README.md" "### AI software factory" "### Issue intake"
require_text "README.md" "\"reserve\": true"
require_text "README.md" "factory: foreman (webhook)"

if [[ "$FAILURES" -gt 0 ]]; then
    echo "STATUS: FAILED ($FAILURES failure(s))"
    exit 1
fi
echo "STATUS: PASSED"
