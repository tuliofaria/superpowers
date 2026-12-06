# Superpowers Project Config

Per-project defaults for this fork of superpowers. Three optional JSON
files, all with the same flat shape:

```json
{
  "mode": "auto",
  "finish": "ask",
  "crossReview": false,
  "blastRadius": false,
  "verify": false,
  "execution": "ask",
  "watchPr": false
}
```

| Key | Values | Default | Layers read | Effect |
|---|---|---|---|---|
| `mode` | `"auto"` \| `"manual"` | `"auto"` | all | `manual`: superpowers stays quiet until your human partner runs `/sp`. Applies in harnesses that run the SessionStart hook (not Codex) — the hook reads it. |
| `finish` | `"ask"` \| `"pr"` | `"ask"` | all | `pr`: `finishing-a-development-branch` skips its menu and opens a PR. |
| `crossReview` | `true` \| `false` | `false` | all | `true`: before any PR push, run the cross-provider review loop. |
| `blastRadius` | `true` \| `false` | `false` | all | `true`: before any PR push, finishing runs `superpowers:blast-radius` on `<base>..HEAD` — see [pre-pr-checks.md](../finishing-a-development-branch/pre-pr-checks.md). |
| `verify` | `true` \| `false` | `false` | all | `true`: before any PR push, finishing runs the project's `verify-<app>` skill on the features the diff touches; asks whether to generate one when none exists — see [pre-pr-checks.md](../finishing-a-development-branch/pre-pr-checks.md). |
| `execution` | `"ask"` \| `"subagent"` \| `"native"` | `"ask"` | all | How an approved plan is executed: `subagent` → `superpowers:subagent-driven-development`, `native` → `superpowers:executing-plans`, `ask` → ask each time. `subagent` without a subagent tool runs as `native`, said out loud. Never skips plan review. A method your human partner states explicitly in the conversation wins over this setting. |
| `watchPr` | `true` \| `false` | `false` | all | `true`: after finishing opens a PR, it watches the PR until checks and reviews settle — see [pr-watch.md](../finishing-a-development-branch/pr-watch.md). GitHub only. |
| `factory` | `true` \| `false` | `false` | project only | The repo takes part in the factory. |
| `profile` | a profile name from the org policy | none | project | Selects the profile layer in factory runs. |
| `requires` | array of worker tags | `[]` | project | Tags a worker must have to take this repo's issues. |
| `gates` | `"async"` \| `"auto"` | `"async"` | all | Plan gate in factory runs. No effect elsewhere. |
| `allowGateSkip` | `true` \| `false` | `false` | all | `true`: an issue carrying `plan-gate:skip` skips the plan and decomposition gates in factory runs — see [protocol.md](../sp-factory/protocol.md#gate-skip). No effect elsewhere. |
| `models` | `{spec, build, review}`, each `{provider, model, effort}` | none | org, project | Models per role in factory runs. Merged per role. |
| `limits` | `maxParallel`, `maxPerRepo`, `maxReviewRounds`, `maxPrWatchRounds`, `maxAutoChildren`, `gateSkipMaxFiles` | 4, 1, 2, 3, 3, 15 | org only | A repo cannot raise org limits. |

Unknown keys are ignored. An unknown value for a known key means that
key's default.

Interactive precedence is unchanged. `profile`, `gates`, `allowGateSkip` and
`models` have no effect outside factory runs.

## Files

From the working directory, `<repo>` is `git rev-parse --show-toplevel`
(outside a git repo: the working directory itself). `<main>` is the parent
directory of `git rev-parse --path-format=absolute --git-common-dir` — the
main checkout, which differs from `<repo>` inside a linked worktree.

| Layer | Path |
|---|---|
| local (untracked, personal) | `<repo>/.superpowers/config.local.json`, else `<main>/.superpowers/config.local.json` |
| project (committed, shared) | `<repo>/.superpowers.json` |
| global | `~/.config/superpowers/config.json` |

The committed file lives at the repo root, not inside `.superpowers/`:
projects commonly gitignore `.superpowers/` (superpowers' own scratch
space), and git cannot re-include a file under an ignored directory.

`config.local.json` is untracked, so it never exists inside a linked
worktree — that is why `<main>` is checked.

## Resolve the effective config

1. Read each file that exists, in this order: local (`<repo>` first, then
   `<main>`; use the first one found), project, global.
2. A file that exists but is not valid JSON: tell your human partner once
   ("ignoring <path>: not valid JSON") and skip it.
3. For each key, take the value from the first layer that defines it with a
   valid value; otherwise the default.
4. Missing files are normal. Config never blocks work.

## Factory runs

Factory runs (`/sp-factory` workers) resolve config with a different
precedence:

`project > profile > org > global > default`

The local layer is ignored in factory runs.

| Layer | Contents |
|---|---|
| project | The repo's `.superpowers.json`. |
| profile | `policy.profiles[<profile>]`: `gates`, `allowGateSkip`, `finish`, `execution`, `crossReview`, `blastRadius`, `verify`, `watchPr`. |
| org | The policy's `models` and `limits`. |

- `models` is merged per role: a project `models.review` replaces the org's
  `models.review` and leaves `models.spec` and `models.build` alone.
- `limits` is read from the org layer only. A repo cannot raise org limits.
- The policy is read at the SHA pinned by the dispatch, so the foreman and
  the worker see the same policy.
