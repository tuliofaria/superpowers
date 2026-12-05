# AI Software Factory — T3 Spike Results

Date: 2026-12-05. Run on `tuliofaria-pc-ubuntu`
(`8041a1f3-2b22-489f-bb18-a1a331a185a3`), T3 server 0.1.13.

The setup was a scratch git repo, registered as a T3 project, holding a
project skill `spike-echo` (`disable-model-invocation: true`) whose body is
"Reply with exactly: SPIKE-ECHO-EXPANDED". The project was deleted
afterwards.

## S3 — `delegate_task` to the current environment

**Call.**

```
delegate_task(target: {environmentId: <this env>, projectId: <scratch>,
  providerInstanceId: "claudeAgent", model: "claude-sonnet-5-5"},
  isolation: "worktree", task: "/spike-echo")
```

**Result: FAIL.** The call was rejected with `invalid_request`: "A local
task runs in this thread's project. Omit target.projectId, or pass
target.environmentId to run it in that environment's project."

**Consequence.** On its own host, `delegate_task` can only run in the
caller's project. A foreman on `id49-auto` cannot use it to reach a repo
project on `id49-auto`.

## S3b — `t3_thread_launch` to the current environment

**Call.**

```
t3_thread_launch(environmentId: <this env>, projectId: <scratch>,
  modelSelection: {instanceId: "claudeAgent", model: "claude-sonnet-5-5"},
  workspaceStrategy: {type: "worktree", baseRef: "main",
  startFromOrigin: false, branch: "spike/s3b"},
  title: "spike: S3b", message: "/spike-echo")
```

**Result: PASS.** The thread was created in the scratch project, in a new
worktree on branch `spike/s3b`, and ran on the requested model.

**Consequence.** `t3_thread_launch` reaches any project on the current
environment, with an explicit `environmentId`, a model, and its own
worktree.

## S1 — slash-command expansion

| Entry point | Text | Reply | Result |
|---|---|---|---|
| `t3_thread_launch` `message` | `/spike-echo` | `SPIKE-ECHO-EXPANDED` | PASS |
| `schedule_task` `prompt` (`once`, unbound) | `/spike-echo` | `SPIKE-ECHO-EXPANDED` | PASS |
| `delegate_task` `task` | — | not testable locally (see S3) | untested |

**Consequence.**
- Scheduled prompts and launched threads may start with
  `/superpowers:<skill> <args>`. That works even for skills with
  `disable-model-invocation: true`.
- A scheduled run with no project default model ran on
  `claude-opus-5-5`, the server default. `schedule_task` takes no model.

## S2 — a `once` timer bound to a launched thread

**Call.** A launched thread called

```
schedule_task(schedule: {type: "once", runAt: T}, bindToCurrentThread: true,
  prompt: "Reply with exactly: SPIKE-TIMER-WOKE")
```

and ended its turn.

**Result: PASS.**
- At `T` (+5 s), the same thread got a second run whose message was the
  prompt, and it replied `SPIKE-TIMER-WOKE`.
- The `once` task was removed after it ran: `list_scheduled_tasks` was
  empty.

**Consequence.** The pr-watch T3 adapter can use this for rate-limit waits
and the watchdog.

## S4 — remote `orchestrator_capabilities` constraints

**Result: deferred.** It needs links from `id49-auto`.
