---
name: sp-worker-check
description: Use only when your human partner or a scheduled task explicitly runs /sp-worker-check — checks that factory workers are ready, and links a worker by hand
argument-hint: [<label>] [--preflight]
disable-model-invocation: true
---

# sp-worker-check — Fleet Readiness

Run with: $ARGUMENTS

If `$ARGUMENTS` appears literally above, take the inputs from the message
that invoked this skill.

- `<label>` (optional): check only the worker with that `label` in
  `factory.json`. Without it, check every worker.
- `--preflight` (optional): run only [Preflight](#preflight). No full check.

This skill is read-only. It never edits policy and never merges. It
writes only two things: the `fleet` comment on the "Factory status" issue
(when run on a schedule) and the `t3_environment_link` of the
[Guided link](#guided-link).

## Policy

Read `factory.json` from the policy repo `<owner>/factory` at its current
head, as the foreman does. Fields used:

| Field | Use |
|---|---|
| `workers[]`: `env`, `label`, `tags`, `maxParallel`, `foreman`, `reserve` | The fleet. A worker with no `env` is reported "no env" and is not checked. A reserve worker is checked like any other; the report marks it "reserve". |
| `placement.never` | Env ids that are never checked and never dispatched to. List each in the output as "skipped (never)". |
| `placement.projectRoot` | The expected layout. Each worker's home project is `<projectRoot>/factory`. |
| `models` | The providers (for example `claudeAgent`, `codex`) and models the policy names. |

No check ever dispatches to an env listed in `placement.never`.

## Home project

Each worker has the project `<projectRoot>/factory`, a clone of the policy
repo, registered in your harness. Read-only checks are dispatched there, and
the scheduled tasks on the foreman host (the `foreman: true` worker) run
there. A worker's factory root is the parent directory of its home project.

## Preflight

No dispatch. The foreman uses this section too. For each worker, each line
is PASS or FAIL with a reason:

| Check | PASS when |
|---|---|
| Not in `placement.never` | The env is not listed. A listed env is "skipped (never)", not FAIL. |
| Reachable | The env is linked (in `t3_environment_links`) or is the current environment. |
| Answers | `t3_project_list(environmentId)` returns. |
| Providers | `orchestrator_capabilities(environmentId)` lists every provider named in `models` with no `constraints`, and the policy's models exist in the catalog. |
| Home project | The worker has a `factory` home project, the project whose repository identity is `github.com/<owner>/factory`. Without it: FAIL, "no factory home project". |

## Full check

Skipped with `--preflight`. A worker that failed Preflight is reported with
its Preflight reason and gets no full check.

**Where it runs.**

- The worker is the current environment: run the checks inline in this
  thread. This is the case when the check is scheduled on the foreman
  host in its home project.
- Any other worker: one read-only `delegate_task` with an explicit
  `target.environmentId`, to the worker's home project (async; it wakes
  this thread on completion). If it is refused, fall back to one read-only
  `t3_thread_launch` to that home project, again with an explicit
  `environmentId`. `delegate_task` cannot reach another project on its own
  host.
- Never to an env in `placement.never`.

**Checks.** Each line is PASS or FAIL:

| Check | PASS when |
|---|---|
| `claude --version` and `claude auth status` | The version prints and the status shows `loggedIn: true`. |
| `codex login status` | It reports a logged-in account. |
| `codex sandbox -- true` | Exits 0. On Ubuntu, a `bwrap` error here usually means AppArmor blocks user namespaces; the fix is in the policy repo's `docs/workers.md`. |
| `gh auth status` | Logged in, with scopes `repo` and `read:org`. |
| `node -v`, `pnpm -v` | Both print a version. |
| Fork version | The `superpowers@*` entry in `~/.claude/plugins/installed_plugins.json` has the same version on every worker. A mismatch is FAIL on every worker, with each worker's version listed. |
| `xcodebuild -version` | Prints a version. Only on workers whose `tags` include `ios`. |

`--version` alone does not prove a login. Always run the status command
too. A login does not prove that Codex can run commands: only the sandbox
check does.

## Foreman host

Run when the current environment is the `env` of the `foreman: true`
worker, including with `--preflight`. On any other host, skip this section.
Check that:

- exactly one worker has `foreman: true`;
- every worker not in `placement.never` appears in `t3_environment_links`
  and answers.

## Guided link

Only when run by hand, never on a schedule. A scheduled run reports the
missing link and stops. Use it for a worker that failed Preflight because
it is not linked.

1. Ask your human partner for the worker's `https://<host>.<tailnet>.ts.net`
   URL.
2. Tell your human partner to run
   `t3 pair --label "<this host> (factory)" --ttl 30m` on that worker.
3. Take the token through `request_secret`. Never ask for it in chat.
4. Call `t3_environment_link`.
5. Re-run Preflight for that worker.

## Output

A table, one row per worker, one column per check, then the reason for
every FAIL. Envs in `placement.never` are listed as "skipped (never)".

When run on a schedule, any FAIL becomes a `fleet` comment on the
"Factory status" issue, starting with `<!-- sp-factory:fleet -->`
([protocol.md](../sp-factory/protocol.md#markers)). No FAIL, no comment.

## Adapter: T3

Every call that takes an `environmentId` gets it explicitly, from
`workers[].env`.

| Step | Tool and arguments |
|---|---|
| Who am I | `t3_environment_read()` → `environmentId`. |
| Reachable | `t3_environment_links` lists linked environments. |
| Providers | `orchestrator_capabilities(environmentId)`. |
| Answers, Home project | `t3_project_list(environmentId)`. A response is Answers; the project with `repositoryIdentity.canonicalKey == "github.com/<owner>/factory"` is the home project. |
| Full check, other worker | `delegate_task` with `target.environmentId`, read-only; fallback `t3_thread_launch(environmentId, projectId)`, read-only. |
| Guided link | `request_secret`, then `t3_environment_link`. |
