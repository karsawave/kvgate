# 2. Choose a target

**English** · [Bahasa Indonesia](choose-a-target.id.md)

`/kvgate` takes one argument that says what to audit. This page lists each target, the git command kvgate uses for it, and when to pick it. The rules come from [references/scope.md](../../.agents/skills/kvgate/references/scope.md).

## The targets

| Command | What gets audited | Use it when |
|---|---|---|
| `/kvgate` | `git diff HEAD` (staged and unstaged) plus untracked files | you are about to commit, or before you open a pull request |
| `/kvgate src/api` | `git diff HEAD -- src/api` plus untracked files there. With no changes, the whole path | you want to focus on one folder or file |
| `/kvgate main` | `git diff main...HEAD` plus uncommitted changes (`git diff HEAD`) | you check a feature branch before it merges into `main` |
| `/kvgate main..feature` | `git diff main..feature` (`a...b` also works) | you review a set of commits without checking them out |
| `/kvgate a1b2c3d` | `git show a1b2c3d` | you check one commit, for example a hotfix |
| `/kvgate full` | every file from `git ls-files` plus untracked files, high-risk files first | a first audit of a repo, or before a big release |

In a repo with no commits yet, `/kvgate` audits every file in `git status -uall` and `git diff --cached`.

## When an argument is ambiguous

A word like `api` can be both a path and a branch name. kvgate checks it with `git rev-parse --verify <arg>` and `git ls-files -- <arg>`, picks one, and says which in the report's `Scope` line. Read that line to make sure it audited what you meant.

## Large diffs and `full`

Above about 1,000 changed lines, and always in `full` mode, kvgate reads high-risk files first: auth and sessions, authorization and middleware, payments, migrations and queries, public endpoints and webhooks, crypto and tokens, file upload and download, jobs and queues, and production config (Dockerfile, CI). Files it skips are listed under `Keterbatasan` (limitations).

If that list is long, run a narrower target next, such as a path.

## From kwav

With [kwav](https://github.com/karsawave/kwav), pass the same target after `gate`:

```
/kwav gate main
```

kwav hands the target to kvgate, which runs it in its own `kvgate-auditor` subagent.

## Other agents

Agents without slash commands take the target from your request. Name it plainly: "audit the `src/payments` folder", "review this branch against main", "check commit a1b2c3d".

Next: [3. The guard hook](../safety/guard-hook.md).
