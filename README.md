# Superpowers

Superpowers is a complete software development methodology for your coding agents, built on top of a set of composable skills and some initial instructions that make sure your agent uses them.

## Table of Contents

- [How it works](#how-it-works)
- [Commercial Services](#commercial-services)
- [Getting Started](#installation)
  - [Claude Code](#claude-code)
  - [Antigravity](#antigravity)
  - [Codex App](#codex-app)
  - [Codex CLI](#codex-cli)
  - [Cursor](#cursor)
  - [Devin CLI](#devin-cli)
  - [Factory Droid](#factory-droid)
  - [Gemini CLI](#gemini-cli)
  - [GitHub Copilot CLI](#github-copilot-cli)
  - [Grok Build CLI](#grok-build-cli)
  - [Kimi Code](#kimi-code)
  - [OpenCode](#opencode)
  - [Pi](#pi)
  - [Qwen Code](#qwen-code)
  - [Hermes Agent](#hermes-agent)
  - [Muse](#muse)
- [Fork: Project Config, `/sp`, Cross-Provider Review, and Pre-PR Checks](#fork-project-config-sp-cross-provider-review-and-pre-pr-checks)
- [The Basic Workflow](#the-basic-workflow)
- [When Something Goes Wrong](#when-something-goes-wrong)
- [Community](#community)
- [What's Inside](#whats-inside)
- [Philosophy](#philosophy)
- [Contributing](#contributing)
- [Updating](#updating)
- [License](#license)
- [Visual companion telemetry](#visual-companion-telemetry)

## How it works

It starts from the moment you fire up your coding agent. As soon as it sees that you're building something, it *doesn't* just jump into trying to write code. Instead, it steps back and asks you what you're really trying to do. 

Once it's teased a spec out of the conversation, it shows it to you in chunks short enough to actually read and digest. 

After you've signed off on the design, your agent puts together an implementation plan that's clear enough for an enthusiastic junior engineer with poor taste, no judgement, no project context, and an aversion to testing to follow. It emphasizes true red/green TDD, YAGNI (You Aren't Gonna Need It), and DRY. 

Next up, once you say "go", it launches a *subagent-driven-development* process, having agents work through each engineering task, inspecting and reviewing their work, and continuing forward. It's not uncommon for your agent to work autonomously for a couple hours at a time without deviating from the plan you put together.

There's a bunch more to it, but that's the core of the system. And because the skills trigger automatically, you don't need to do anything special. Your coding agent just has Superpowers.

## Commercial Services

If you're using Superpowers in enterprise and could benefit from commercial support, additional tooling, or managed spending, please don't hesitate to drop us a line at sales@primeradiant.com.

## Installation

Installation differs by harness. If you use more than one, install Superpowers separately for each one.

### Claude Code

Superpowers is available via the [official Claude plugin marketplace](https://claude.com/plugins/superpowers)

#### Official Marketplace

- Install the plugin from Anthropic's official marketplace:

  ```bash
  /plugin install superpowers@claude-plugins-official
  ```

#### Superpowers Marketplace

The Superpowers marketplace provides Superpowers and some other related plugins for Claude Code.

- Register the marketplace:

  ```bash
  /plugin marketplace add obra/superpowers-marketplace
  ```

- Install the plugin from this marketplace:

  ```bash
  /plugin install superpowers@superpowers-marketplace
  ```

### Antigravity

Install Superpowers as a plugin from this repository:

```bash
agy plugin install https://github.com/obra/superpowers
```

Antigravity runs the plugin's session-start hook, so Superpowers is active from
the first message. Reinstall with the same command to update.

### Codex App

Superpowers is available via the [official Codex plugin marketplace](https://github.com/openai/plugins).

- In the Codex app, click on Plugins in the sidebar.
- You should see `Superpowers` in the Coding section.
- Click the `+` next to Superpowers and follow the prompts.

### Codex CLI

Superpowers is available via the [official Codex plugin marketplace](https://github.com/openai/plugins).

- Open the plugin search interface:

  ```bash
  /plugins
  ```

- Search for Superpowers:

  ```bash
  superpowers
  ```

- Select `Install Plugin`.

### Cursor

- In Cursor Agent chat, install from marketplace:

  ```text
  /add-plugin superpowers
  ```

- Or search for "superpowers" in the plugin marketplace.

### Devin CLI

- Install the plugin from this repository:

  ```bash
  devin plugins install obra/superpowers
  ```

- Update to the latest version with:

  ```bash
  devin plugins update superpowers
  ```

### Factory Droid

- Register the marketplace:

  ```bash
  droid plugin marketplace add https://github.com/obra/superpowers
  ```

- Install the plugin:

  ```bash
  droid plugin install superpowers@superpowers
  ```

### Gemini CLI

- Install the extension:

  ```bash
  gemini extensions install https://github.com/obra/superpowers
  ```

- Update later:

  ```bash
  gemini extensions update superpowers
  ```

### GitHub Copilot CLI

- Register the marketplace:

  ```bash
  copilot plugin marketplace add obra/superpowers-marketplace
  ```

- Install the plugin:

  ```bash
  copilot plugin install superpowers@superpowers-marketplace
  ```

### Grok Build CLI

Superpowers is available via the [official Grok plugin marketplace](https://github.com/xai-org/plugin-marketplace).

- Install the plugin from xAI's official marketplace:

  ```bash
  grok plugin install superpowers@xai-official --trust
  ```

- Or open the marketplace in the TUI, search for Superpowers, and install it:

  ```text
  /marketplace
  ```

### Kimi Code

Superpowers is available in Kimi Code's plugin marketplace.

- Open Kimi Code's plugin manager:

  ```text
  /plugins
  ```

- Go to `Marketplace` > `Superpowers` and install it.

- Or install directly from this repository:

  ```text
  /plugins install https://github.com/obra/superpowers
  ```

- Detailed docs: [docs/README.kimi.md](docs/README.kimi.md)

### OpenCode

OpenCode uses its own plugin install; install Superpowers separately even if you
already use it in another harness.

- Tell OpenCode:

  ```
  Fetch and follow instructions from https://raw.githubusercontent.com/obra/superpowers/refs/heads/main/.opencode/INSTALL.md
  ```

- Detailed docs: [docs/README.opencode.md](docs/README.opencode.md)

### Pi

Install Superpowers as a Pi package from this repository:

```bash
pi install git:github.com/obra/superpowers
```

For local development, run Pi with this checkout loaded as a temporary package:

```bash
pi -e /path/to/superpowers
```

The Pi package loads the Superpowers skills and a small extension that injects the `using-superpowers` bootstrap at session startup and again after compaction. Pi has native skills, so no compatibility `Skill` tool is required. Subagent and task-list tools remain optional Pi companion packages.

### Qwen Code

Qwen Code installs plugins from Claude Code marketplaces directly.

- Install the plugin from this repository, and pick `superpowers` when prompted:

  ```bash
  qwen extensions install obra/superpowers
  ```

- Update later:

  ```bash
  qwen extensions update superpowers
  ```

### Hermes Agent

Install Superpowers as a Hermes plugin from this repository:

```bash
hermes plugins install obra/superpowers --enable
```

Restart any active Hermes sessions after installing. Note: Hermes has no
post-compaction hook, so a very long session that compacts over its first
turn loses the bootstrap — start a fresh session if skills stop triggering.

### Muse

Superpowers is available as a native Muse plugin — same repo, same skills, all harnesses. The `using-superpowers` bootstrap is injected via the native `SessionStart` hook alongside Claude Code, Codex, Cursor, Gemini, Pi, and the rest — no per-session opt-in.

- Install from a local checkout:

  ```bash
  muse plugins install ./
  muse plugins approve superpowers
  ```

  Or clone and install:

  ```bash
  git clone https://github.com/obra/superpowers.git
  muse plugins install ./superpowers
  muse plugins approve superpowers
  ```

- Update later:

  ```bash
  muse plugins update superpowers
  ```

Restart any active Muse sessions after installing so the `SessionStart` hook takes effect — skills are active immediately, hooks require approval on first install. To verify, start a fresh session and send `Let's make a react todo list` — a working install auto-triggers `brainstorming` before any code is written. Version is tracked in `.version-bump.json` so `scripts/bump-version.sh` keeps it in sync.

## Fork: Project Config, `/sp`, Cross-Provider Review, and Pre-PR Checks

This fork adds per-project defaults. Run `/sp-init` to write them, or edit
the JSON by hand — details in
[`skills/sp-init/project-config.md`](skills/sp-init/project-config.md).

```json
{ "mode": "manual", "finish": "pr", "crossReview": true, "watchPr": true, "blastRadius": true, "verify": true, "execution": "native" }
```

- **`mode: "manual"`** (harnesses that run the SessionStart hook, not Codex) — superpowers stays quiet until
  you run `/sp <task>`; `/sp` routes the task (bug → debugging, feature →
  brainstorming, plan → execution, "finish" → finishing) and stays active
  for the rest of the session.
- **`finish: "pr"`** — finishing skips its menu and opens a PR.
- **`crossReview: true`** — before every PR, the other provider reviews the
  branch (Claude Code → `codex review`, Codex → `claude -p`), verified
  findings are fixed in at most two rounds, and the PR body lists fixed /
  rejected / open findings.
- **`watchPr: true`** — after the PR opens, finishing watches it: waits
  for CI, fixes failures, answers review threads (CodeRabbit, Grok PR
  Reviewer, humans), waits out CodeRabbit's rate limit and re-triggers it,
  and writes a `## PR watch` report into the PR body. GitHub only; at most
  3 fix rounds.
- **`blastRadius: true`** — before every PR, finds what the change could
  break beyond the diff and proves the fact it's safe because of.
- **`verify: true`** — before every PR, drives the real app through the
  project's `verify-<app>` skill, offers to generate one with
  `/superpowers:create-verification-skill`, and maintains it with
  `/superpowers:maintain-verification-skill`.
- **`execution: "subagent" | "native"`** — after you approve a plan, it
  runs with that method without asking (`subagent` → subagent-driven
  development, `native` → in-session execution). You still review the plan.

blast-radius and the verification skills are adapted from
[pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan
(MIT) — see `docs/vendored/pstack/`.

Files, highest precedence first: `.superpowers/config.local.json`
(personal — add it to `.gitignore`), `.superpowers.json`
(committed), `~/.config/superpowers/config.json` (global).

**Install the fork instead of, not alongside, the official plugin.** The
official plugin's SessionStart hook injects the full bootstrap regardless
of this config, so manual mode has no effect while both are enabled.

### AI software factory

A foreman reads an org-wide backlog of GitHub issues and hands each one to a worker, which runs it to a PR. Four skills:

| Skill | Role |
|---|---|
| `/sp-factory <owner>/factory` | Foreman. One pass: finds `ai-ready` issues, claims one, dispatches it to a free worker environment, ends. Never runs an issue itself. |
| `sp-issue` | Worker. Runs one issue to a PR, or to a plan gate. Dispatched by the foreman. |
| `/sp-worker-check` | Fleet readiness: checks that each worker is set up, and links one by hand. Read-only. |
| `/sp-factory-onboard` | Prepares one repo for the factory: labels, config, verify skill, a PR from `factory/onboard`. |

Three layers: the methodology (these skills), the org policy (`factory.json` and `labels.json` in `<owner>/factory`, for example `id49/factory`), and the project contract (each repo's `.superpowers.json`). In factory runs the precedence is project > profile > org > global > default. The local layer is ignored.

Hard rules:

- Never on a machine listed in `placement.never`. Every dispatch carries an explicit worker `environmentId`. With no free worker, the issue waits.
- The factory never merges, never force-pushes and never resolves others' review threads.
- `needs-human` and stop on product ambiguity, two failed attempts, secrets, and migrations under `gates: auto`.

Placement rotates: each dispatch goes to the free worker that received one least recently. A worker with `"reserve": true` in `factory.json` (for example the foreman host) gets work only when no other worker is eligible, that is, has a free slot, the tags the repo requires, and room under `limits.maxPerRepo`.

Two issues of one repo that clearly ask for the same change, for example the same fix in two apps, never run side by side. The newer one waits ("overlaps #<x>") until the other is closed or no longer `ai-in-progress`; when the other's PR was merged, it then starts from a default branch that has that change. To run it anyway, comment `factory: independent of #<x>` on it, alone on the first line.

Labels: `ai-ready` (your human partner approves the scope), `ai-in-progress` (the factory owns it), `awaiting-plan-approval`, `plan-approved`, `needs-human`, and `ai-worker:<label>`, created on demand. With `gates: async` the worker posts the plan as an issue comment and waits for your human partner to add `plan-approved` (removing `awaiting-plan-approval` at the same time is fine). With `gates: auto` there is no plan gate. Decompositions into child issues always wait for a human.

Onboard a repo: run `/sp-factory-onboard` in it. It checks the repo against the policy's `exclude` globs, offers the labels, writes the factory keys, and opens the PR. Merge it, and the next foreman pass sees the repo.

Scheduling is not set up for you. Create two tasks on the foreman host (the `foreman: true` worker), in its `factory` home project, with `freshSession: true`:

| Task | Interval |
|---|---|
| `sp-factory id49/factory` | every 30 minutes |
| `sp-worker-check` (full) | every 6 hours |

Title the foreman task `factory: foreman` (an existing task with another title must be renamed: from 6.4.2-tf.8 the foreman stops in any other thread). To also run it when an issue changes, add a webhook task titled `factory: foreman (webhook)` with the same prompt, and point a GitHub org webhook for "Issues" and "Issue comments" at it. GitHub cannot filter by sender, so the task must: give it the filter `body.sender.login` `notEquals` the factory's own account (for example `id49auto`), or the factory's own labels and comments wake it in a loop. Without that filter, leave the webhook off. A foreman run that finds another one live stops before it writes anything. For a manual pass, use the task's run-now: in any other thread the foreman only does `--dry-run`.

### Issue intake

`sp-intake` turns a brain dump, spoken or typed, into one well-specified GitHub issue the factory can run without asking again. It works in the Claude app's voice mode and in Claude Code. It listens, asks a few short questions about the *what* and *why* (never the *how*), reads back the title, repo and labels, then creates the issue. It sets `ai-ready` only when nothing is left open and the repo is opted in.

The issue body starts with `<!-- sp-intake v1 -->`. Decisions in it bind: `sp-issue` does not re-ask them. An objection stops at the plan gate, or at `needs-human` when there is none, in the form "The issue decides X; I think it is wrong because Y; I propose Z."

App setup (once):

1. Create a fine-grained personal access token with Issues: read and write, Contents: read-only, and Metadata: read-only, on the repos the factory handles and on the policy repo (`sp-intake` reads `factory.json` there). Keep it at exactly that. The connector exposes every tool of the GitHub MCP server (merge, push, file edits) whatever toolset header you set, so only the token's permissions limit what it can do.
2. Add a custom connector in Claude. URL `https://api.githubcopilot.com/mcp/`, header `Authorization: Bearer <token>`.
3. Zip the skill outside the repo and upload `/tmp/sp-intake.zip` in Settings → Capabilities → Skills:

   ```bash
   cd skills && zip -r /tmp/sp-intake.zip sp-intake
   ```

4. Add a line to your claude.ai instructions (Settings → Your Claude → Instructions): "My factory policy repo is `<owner>/factory`."

In Claude Code or T3, run `/sp-intake <owner>/<policy-repo>`. Without an argument it uses the repo named in your own instructions, else asks once.

Re-upload the zip when the format version (`sp-intake v1`) changes.

## The Basic Workflow

1. **brainstorming** - Activates before writing code. Refines rough ideas through questions, explores alternatives, presents design in sections for validation. Saves design document.

2. **using-git-worktrees** - Activates after design approval. Creates isolated workspace on new branch, runs project setup, verifies clean test baseline.

3. **writing-plans** - Activates with approved design. Breaks work into bite-sized tasks (2-5 minutes each). Every task has exact file paths, complete code, verification steps.

4. **subagent-driven-development** or **executing-plans** - Activates with plan. Either dispatches a fresh subagent per task with a review after each (most thorough), or implements every task inline in the current session with one fresh review of the whole branch at the end (cheapest).

5. **test-driven-development** - Activates during implementation. Enforces RED-GREEN-REFACTOR: write failing test, watch it fail, write minimal code, watch it pass, commit. Deletes code written before tests.

6. **requesting-code-review** - Activates between tasks. Reviews against plan, reports issues by severity. Critical issues block progress.

7. **finishing-a-development-branch** - Activates when tasks complete. Verifies tests, presents options (merge/PR/keep/discard), cleans up worktree.

**The agent checks for relevant skills before any task.** Mandatory workflows, not suggestions.

## When Something Goes Wrong

Sometimes a session misbehaves: a skill fires when it shouldn't, stays silent when it should, or the agent ignores its plan, repeats work, or burns more tokens than you'd expect. Ask your coding agent to "figure out what went wrong with superpowers in this session" and it will invoke the **diagnosing-superpowers** skill. To examine an earlier session, name it: "figure out what went wrong with superpowers in session `<id>`".

The skill reads the session transcript, reports what happened with line-level evidence, and, if you want, packages a scrubbed bundle for a bug report.

## Community

Superpowers is built by [Jesse Vincent](https://blog.fsck.com) and the rest of the folks at [Prime Radiant](https://primeradiant.com).

- **Discord**: [Join us](https://discord.gg/35wsABTejz) for community support, questions, and sharing what you're building with Superpowers
- **Issues**: https://github.com/obra/superpowers/issues
- **Release announcements**: [Sign up](https://primeradiant.com/superpowers/) to get notified about new versions

## What's Inside

### Skills Library

**Testing**
- **test-driven-development** - RED-GREEN-REFACTOR cycle (includes testing anti-patterns reference)

**Debugging**
- **systematic-debugging** - 4-phase root cause process (includes root-cause-tracing, defense-in-depth, condition-based-waiting techniques)
- **verification-before-completion** - Ensure it's actually fixed
- **diagnosing-superpowers** - Work out what went wrong in a session, with evidence; export a scrubbed bundle or file an issue

**Collaboration** 
- **brainstorming** - Socratic design refinement
- **writing-plans** - Detailed implementation plans
- **executing-plans** - Inline plan execution: one context, one final review
- **dispatching-parallel-agents** - Concurrent subagent workflows
- **requesting-code-review** - Pre-review checklist
- **receiving-code-review** - Responding to feedback
- **using-git-worktrees** - Parallel development branches
- **finishing-a-development-branch** - Merge/PR decision workflow
- **subagent-driven-development** - Fast iteration with two-stage review (spec compliance, then code quality)

**Meta**
- **writing-skills** - Create new skills following best practices (includes testing methodology)
- **using-superpowers** - Introduction to the skills system

## Philosophy

- **Test-Driven Development** - Write tests first, always
- **Systematic over ad-hoc** - Process over guessing
- **Complexity reduction** - Simplicity as primary goal
- **Evidence over claims** - Verify before declaring success

Read [the original release announcement](https://blog.fsck.com/2025/10/09/superpowers/).

## Contributing

The general contribution process for Superpowers is below. Keep in mind that we don't generally accept contributions of new skills and that any updates to skills must work across all of the coding agents we support.

1. Fork the repository
2. Switch to the 'dev' branch
3. Create a branch for your work
4. Follow the `writing-skills` skill for creating and testing new and modified skills
5. Submit a PR, being sure to fill in the pull request template.

Skill-behavior tests use the drill eval harness from [superpowers-evals](https://github.com/prime-radiant-inc/superpowers-evals/), cloned into `evals/` — see `evals/README.md` for setup. Plugin-infrastructure tests live at `tests/` and run via the relevant `run-*.sh` or `npm test`.

See `skills/writing-skills/SKILL.md` for the complete guide.

## Updating

Superpowers updates are somewhat coding-agent dependent, but are often automatic.

## License

MIT License - see LICENSE file for details

## Visual companion telemetry

Because skills and plugins don't provide any feedback to creators, we have no idea how many of you are using Superpowers. By default, the Prime Radiant logo on brainstorming's optional visual companion feature is loaded from our website. It includes the version of Superpowers in use. It does not include any details about your project, prompt, or coding agent. We don't see your clicks or anything about what you're building. This helps us have a rough idea of how many folks are using Superpowers and which version of Superpowers they're using. It's 100% optional. To disable this, set the environment variable `SUPERPOWERS_DISABLE_TELEMETRY` to any true value. Superpowers also honors Claude Code's `DISABLE_TELEMETRY` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` opt-outs.
