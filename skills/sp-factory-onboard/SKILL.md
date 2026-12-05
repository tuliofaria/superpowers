---
name: sp-factory-onboard
description: Use only when your human partner explicitly runs /sp-factory-onboard - prepares a repo so the AI software factory can take its issues
disable-model-invocation: true
---

# /sp-factory-onboard — Prepare a Repo for the Factory

Argument: optional `<owner>/<repo>`. Default: the repo of the current directory (`gh repo view --json nameWithOwner,defaultBranchRef`).

This skill is interactive. Ask one question at a time, and offer a default answer with each question. Wait for the answer before the next step.

Config keys: [../sp-init/project-config.md](../sp-init/project-config.md). Labels: [../sp-factory/protocol.md](../sp-factory/protocol.md).

## Rules

- The skill pushes only its own `factory/onboard` branch.
- It never force-pushes. It never merges.
- It never creates, changes or removes a label without your human partner's approval.
- It never clones the policy repo.
- It works in one temporary clone of the target repo. Your human partner's own checkout is never touched. At the end, and on any stop, run `rm -rf "$tmp"`.

## Step 1: Policy

Read the policy from the policy repo's current head. Do not clone it.

```bash
sha=$(gh api repos/<owner>/factory/commits/HEAD --jq .sha)
gh api "repos/<owner>/factory/contents/factory.json?ref=$sha" --jq .content | base64 -d
gh api "repos/<owner>/factory/contents/labels.json?ref=$sha" --jq .content | base64 -d
```

`<owner>` is the owner of the target repo. If `<owner>/factory` or either file is missing, stop and say which one.

Match the bare repo name (without the owner) against each `exclude` glob in `factory.json`. For example, `*-ads` matches `id49/foo-ads`. If any glob matches, refuse: name the glob, change nothing, stop.

## Step 2: Labels

Show the `labels.json` set as a table: name, color, description. Mark each label as `new`, `differs` or `same`, from `gh label list --repo <owner>/<repo> --limit 200 --json name,color,description`.

Ask: "Create or update these labels in `<owner>/<repo>`?" Default: yes.

On yes, for each label:

```bash
gh label create "<name>" --repo <owner>/<repo> --color "<color>" --description "<description>" --force
```

`--force` updates a label that already exists. On no, change no label and go on. Say that the factory needs these labels before it can claim issues.

## Clone the target

Steps 3 to 7 all happen in one temporary clone of the target repo, whether it is the current repo or another one.

```bash
tmp=$(mktemp -d)
gh repo clone <owner>/<repo> "$tmp"
```

Run every later command in `$tmp`. Check the ignore rule now, so a stop wastes no work: run `git check-ignore -v .superpowers.json` in `$tmp`. If a rule ignores `.superpowers.json`, warn your human partner, run `rm -rf "$tmp"` and stop. The file must be committed.

Check the onboarding branch now too: `git ls-remote --exit-code --heads origin factory/onboard` in `$tmp`. If `factory/onboard` already exists on the remote, stop and ask your human partner. Never force-push over it. Otherwise create the branch, once: `git switch -c factory/onboard origin/<default-branch>`. Every later step works on it.

## Step 3: Profile

Suggest a profile from the clone's contents:

| Repo contents | Suggested profile |
|---|---|
| an `astro.config.*` file | `site` |
| only markdown files (no code, no manifest) | `docs` |
| anything else | `app` |

List the profiles that `factory.json` defines. Ask: "Profile for this repo?" Default: the suggestion. The answer must be a profile name from the policy. Your human partner confirms it.

If the repo has an Xcode project (`*.xcodeproj` or `*.xcworkspace`), suggest `requires: ["ios"]`. Ask: "Only workers tagged `ios` may take this repo's issues?" Default: yes. With no Xcode project, do not ask, and omit `requires`.

## Step 4: Test command

Detect the test command from the `scripts` in `package.json`. Prefer `test`, then `check`, then `ci`. Ask: "Test command?" Default: the detected one, run with the repo's package manager (from its lockfile). With no `package.json`, ask for the command, or accept "none" and say that no test baseline was proven.

Run it in `$tmp`, which is a clean clone: install dependencies, then run the test command.

A red result is reported with the failing output. Ask: "The tests fail on the default branch. Go on anyway?" Default: no. Your human partner decides. On no, run `rm -rf "$tmp"` and stop. A green result is reported in one line.

## Step 5: Verify skill

Read `profiles.<profile>.verify` from `factory.json`.

If it is `true`, look for a `verify-*` skill in `$tmp` (`.claude/skills/verify-*`, `skills/verify-*`, `.agents/skills/verify-*`).

- One exists: say which, and go on.
- None exists: offer `superpowers:create-verification-skill`. Ask: "Create the verify skill now?" Default: yes. On yes, run it. Its files go into the onboarding PR.
- Declined: do not set `factory: true`. Say why: the profile requires a verify skill, and workers have nothing to verify the app with. Run `rm -rf "$tmp"`, and stop after reporting what was done so far (labels).

If `verify` is not `true` for the profile, skip this step.

## Step 6: Config

Write `.superpowers.json` at the root of `$tmp`, on the `factory/onboard` branch created after the clone. Keep every other key already there. If the file exists but is not valid JSON, show it and ask "Replace this with config?" On no, run `rm -rf "$tmp"` and stop.

Set:

| Key | Value |
|---|---|
| `factory` | `true` |
| `profile` | the confirmed profile |
| `requires` | the confirmed tags. Omit the key when empty. |

Write pretty-printed JSON with a trailing newline.

## Step 7: PR

Show your human partner the diff and ask: "Open the onboarding PR?" Default: yes.

1. In `$tmp`, on `factory/onboard`, commit `.superpowers.json`, plus the verify skill files if Step 5 created them. Message: `chore: onboard to the AI software factory`.
2. Push `factory/onboard`. Push nothing else.
3. Open the PR against the repo's default branch (`gh pr create --base <default-branch> --head factory/onboard`). The body lists the profile, `requires`, the test result and the verify skill.

4. Run `rm -rf "$tmp"`.

The factory sees the repo once your human partner merges the PR. Onboarding never merges.

## Report

Show: labels (created, updated, skipped), profile, `requires`, test result, verify skill, PR URL. State plainly that the repo is not onboarded until the PR is merged.
