# 3. The guard hook

**English** · [Bahasa Indonesia](guard-hook.id.md)

kvgate is read-only. In Claude Code three layers keep it that way. This page explains what each one allows and blocks, how to test the hook, and what to do when it blocks a command you think is safe.

## The layers

| Layer | What it does |
|---|---|
| `kvgate-auditor` subagent ([.claude/agents/kvgate-auditor.md](../../.claude/agents/kvgate-auditor.md)) | has only Read, Grep, Glob, and Bash. No Write or Edit tool |
| `allowed-tools` in [.claude/skills/kvgate/SKILL.md](../../.claude/skills/kvgate/SKILL.md) | narrows Bash to read-only git commands and a fixed list of test and analyzer commands |
| `kvgate-guard` hook ([.claude/hooks/kvgate-guard.sh](../../.claude/hooks/kvgate-guard.sh)) | checks every Bash, Read, and Grep call before it runs and blocks what breaks the rules |

The hook acts only when the call comes from the `kvgate-auditor` subagent (the `agent_type` field of the hook input). Your main session is not affected, so you can still read `.env` yourself when you ask.

## What the hook allows

Bash commands from the allowlist in [references/safety.md](../../.agents/skills/kvgate/references/safety.md), for example:

- read-only git: `git status`, `git diff`, `git log`, `git show`, `git ls-files`, `git rev-parse`, `git merge-base`, `git blame`, `git branch --show-current`
- tests and analyzers that need no download: `vendor/bin/phpunit`, `npx --no-install eslint`, `pytest`, `ruff check`, `GOPROXY=off go test`, `cargo test --offline`, `mvn -o test`, `dotnet test --no-restore`, and others
- advisory checks: `npm audit`, `composer audit`, `pip-audit`, `govulncheck`, `cargo audit`
- `gitleaks` with exactly one `--redact`
- the hook's own self-test, exactly `bash .claude/hooks/test-kvgate-guard.sh`

Read and Grep on normal source files are allowed.

## What the hook blocks

- More than one command: `;`, `&`, `|`, redirects, `$(...)`, backticks, new lines.
- Quotes, backslashes, and tabs, which could hide a flag.
- Wildcards, globs, braces, and git magic pathspecs (`*`, `?`, `[`, `{`, `:(`).
- Any command outside the allowlist, including `npm run`, `make`, and other task runners.
- Flags and subcommands that write files or change dependencies, such as `--fix`, `--write`, `-o`, `-u`, `--coverage`, `install`, `update`.
- Secret files, by name: `.env` and its variants (except `.env.example` and `.env.testing`), `*.pem`, `*.key`, `id_rsa*`, `credentials*.json`, `.npmrc`, and others. This applies to Bash arguments, Read paths, and Grep paths or globs.
- Grep in `content` mode on a folder. On a folder, Grep may only list files or counts, then Read opens them one by one.
- `php artisan test --env` with anything other than `--env=testing`.

A blocked call gets exit code 2 and a message that starts with `Diblokir oleh kvgate-guard (read-only):` followed by the reason and the command. The auditor is told not to look for a workaround and to list the command under `Keterbatasan` (limitations) in the report.

The hook is a filter, not a sandbox. It cannot stop `git show` or `git log -p` from printing a secret that is already committed, and tests still run project code. For untrusted code, run the audit in a container or VM with no secrets.

## Run the self-test

From the kvgate repo root:

```bash
bash .claude/hooks/test-kvgate-guard.sh
```

Each case prints `ok` or `FAIL` with the command. The last line is `SEMUA LULUS` (all passed, exit code 0) or `ADA YANG GAGAL` (something failed, exit code 1). It needs `jq` or `python3`. Run it after every change to `kvgate-guard.sh`. CI runs it on every push and pull request.

## When a safe command is blocked

1. Read the reason in the message. Often the command only needs to be written differently: no quotes (`git log --format=%h`, not `--format="%h"`), one command per call, an explicit path instead of a wildcard.
2. If the tool is missing from the allowlist and is read-only, add it in three places: the table in `references/safety.md`, `allowed-tools` in `.claude/skills/kvgate/SKILL.md`, and the `allowed` regex in `.claude/hooks/kvgate-guard.sh`. Add an `allow` case for it to `test-kvgate-guard.sh` and run the self-test.
3. If you installed globally, run `bash install-global.sh` again so `~/.claude/hooks` gets the new hook.
4. If you think the hook is wrong, open an issue with the [wrong verdict or false finding](https://github.com/karsawave/kvgate/issues/new/choose) template and paste the full message.

Back to the [docs index](../README.md).
