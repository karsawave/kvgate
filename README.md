# kvgate · Karsa Wave Gate

A read-only audit gate for code before it merges or deploys.

**English** | [Bahasa Indonesia](README.id.md)

[![check](https://github.com/karsawave/kvgate/actions/workflows/check.yml/badge.svg)](https://github.com/karsawave/kvgate/actions/workflows/check.yml)
[![version](https://img.shields.io/github/v/tag/karsawave/kvgate?label=version&sort=semver)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/format-Agent%20Skills-blue)](https://agentskills.io/specification)

kvgate is a strict, **read-only** code audit skill for AI coding agents. Run it with `/kvgate`. It reviews your changes (or the whole repo) for security, logic bugs, data integrity, performance, test quality, dependencies, and production readiness, then gives a clear verdict: **BLOCK**, **FIX BEFORE MERGE**, or **OK WITH NOTES**.

It follows the open [Agent Skills](https://agentskills.io/specification) format, so it works with any AI builder that supports skills (Claude Code, Codex, GitHub Copilot, Gemini CLI, Cursor, and others).

> The audit report is written in **Indonesian**. To get it in English, see [Changing the report language](#changing-the-report-language).

## Contents
- [Features](#features)
- [Repository layout](#repository-layout)
- [Installation](#installation)
- [Usage](#usage)
- [Example output](#example-output)
- [Safety model](#safety-model)
- [Customization](#customization)
- [Limitations](#limitations)
- [Documentation](#documentation)
- [Contributing](#contributing)
- [License](#license)

## Features
- **Any language:** PHP, JS/TS, Python, Dart/Flutter, Go, Rust, Java/Kotlin, C#, Ruby, Swift, Elixir, SQL, Docker/CI.
- **7 audit areas:** logic and edge cases, data integrity, security (OWASP Top 10 + API), performance, test quality, dependencies and supply chain, production readiness.
- **Evidence-based findings:** every finding has `file:line`, a concrete failure scenario, a `CONFIRMED`/`PLAUSIBLE` status, and a 1-2 line fix direction.
- **Self-challenge step:** the agent tries to disprove each finding before reporting it, which cuts false positives.
- **Read-only:** never edits files, never installs dependencies, never reads secrets.
- **Progressive disclosure:** a short `SKILL.md`, with details loaded from `references/` only when needed.

## Repository layout
```
.agents/skills/kvgate/          # Canonical, portable skill (works in any tool)
├── SKILL.md                    # Workflow, finding rules, verdict
└── references/
    ├── scope.md                # How to pick the audit target
    ├── safety.md               # Read-only rules and allowed commands
    ├── checklist.md            # 7 audit areas + per-language checks
    └── report.md               # Report format + example finding
.claude/                        # Optional Claude Code extras
├── skills/kvgate/SKILL.md      # Thin wrapper: fork context, kvgate-auditor agent, allowed-tools
├── agents/kvgate-auditor.md    # Subagent limited to Read, Grep, Glob, Bash
├── hooks/kvgate-guard.sh       # PreToolUse hook that blocks write/install commands
├── hooks/test-kvgate-guard.sh  # Regression tests for the hook
└── settings.json               # Registers the hook (Bash, Read, Grep), denies reading secret files
```

## Installation

### Any AI builder
Copy or symlink `.agents/skills/kvgate/` into the skills folder your tool reads:

| Tool | Project skills folder |
|---|---|
| Codex and other `.agents`-aware agents | `.agents/skills/kvgate/` (works as-is) |
| GitHub Copilot | `.github/skills/kvgate/` |
| Gemini CLI | `.gemini/skills/kvgate/` |
| Cursor | `.cursor/skills/kvgate/` |
| Other tools | Point the tool at `SKILL.md`, or paste its content as instructions |

Folder names vary between tools and versions, so check your tool's documentation.

```bash
# Example: copy into a target project for GitHub Copilot
mkdir -p /path/to/project/.github/skills
cp -r .agents/skills/kvgate /path/to/project/.github/skills/
```

### Claude Code (full setup with enforcement)
Copy both `.agents/` and `.claude/` into your project root. This adds the `/kvgate` slash command, the isolated `kvgate-auditor` subagent, and the guard hook.

Requirements: `git`, `bash`, and `jq` (or `python3`) for the hook. On Windows, run Claude Code from Git Bash or WSL.

### Claude Code, every project (global install)
Installs kvgate once for all projects, into `~/.claude/skills`, `~/.claude/agents`, and `~/.claude/hooks`:

```bash
bash install-global.sh
```

Then add the hook to `~/.claude/settings.json` (merge with any `hooks` you already have):

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|Read|Grep",
        "hooks": [{ "type": "command", "command": "bash \"$HOME/.claude/hooks/kvgate-guard.sh\"" }]
      }
    ]
  }
}
```

The hook acts only on the `kvgate-auditor` subagent, so your normal sessions keep full access, including reading `.env` when you ask. Run `install-global.sh` again after every update.

### Validate the skill (optional)
```bash
npx skills-ref validate .agents/skills/kvgate
```

## Usage

### Claude Code
| Command | What gets audited |
|---|---|
| `/kvgate` | Working changes: `git diff HEAD` + untracked files |
| `/kvgate full` | The whole repo (high-risk files first) |
| `/kvgate src/api` | Changes in that path; if none, the whole path |
| `/kvgate main` | Current branch against `main` + uncommitted changes |
| `/kvgate main..feature` | A commit range |
| `/kvgate a1b2c3d` | A single commit |

Claude can also start kvgate on its own when you ask for a code review or a merge check, and [kwav](https://github.com/karsawave/kwav) runs it through `/kwav gate`. The `kvgate-auditor` subagent and the guard hook apply either way.

### Other agents
Ask in plain language. The skill's description tells the agent when to load it:

- "Audit my current changes."
- "Run a security review of this branch against main."
- "Audit the `src/payments` folder before we deploy."
- "Check commit a1b2c3d for bugs."

### Changing the report language
The report format is defined in `.agents/skills/kvgate/references/report.md` and is in Indonesian by default. To get English reports, either:
- add "write the report in English" to your request, or
- change the first line of `report.md` to require English and translate its headings.

## Example output
```markdown
**Verdict:** BLOCK
**Scope:** diff mode - git diff HEAD (3 files)
**Stack terdeteksi:** PHP 8.3, Laravel 11
**Tool dijalankan:** vendor/bin/phpunit - 42 pass, 1 fail; composer audit - 0 advisories

### [CRITICAL] wajib diperbaiki sebelum merge/deploy
- `app/Http/Controllers/OrderController.php:42` - Order is loaded without an ownership check.
  - Scenario: user A calls `GET /orders/{id}` with user B's id → B's order is exposed.
  - Status: CONFIRMED
  - Fix direction: add `$this->authorize('view', $order)` or scope the query to `auth()->id()`.
```

## Safety model
| Layer | Claude Code | Other tools |
|---|---|---|
| Instructions in `SKILL.md` + `references/safety.md` | ✅ | ✅ |
| Isolated subagent with no Write/Edit tools | ✅ | depends on tool |
| `kvgate-guard` hook blocking write/install/chained commands | ✅ | ❌ |
| Secret files blocked for Read/Grep (hook, auditor only) and by deny rules (project install) | ✅ | use your tool's ignore/permission settings |

In tools without hooks, read-only behavior relies on the agent following instructions. Run audits in a sandbox or in a read-only or ask-before-acting permission mode where possible.

### Guarantee limits
The `kvgate-guard` hook is a **best-effort filter, not a sandbox**. It combines a command allowlist with a denylist of write/exec flags, and every tool has dozens of flags, so new bypasses can always appear. Specifically:
- It cannot stop `git show <commit>` or `git log -p` from printing a secret file that is already committed. The skill tells the agent to report such files without quoting them.
- It only activates when the hook input carries `agent_type: "kvgate-auditor"` (Claude Code 2.1.x). Without that field, only the narrow `allowed-tools` and the Write/Edit-free subagent remain.
- Tests and linters still execute project code.

For untrusted code, run the audit inside a container or VM with no secrets and no write access to anything you care about. Run `bash .claude/hooks/test-kvgate-guard.sh` after every hook change.

## Customization
- **Add a test/analyzer command:** update the table in `references/safety.md`, the `allowed-tools` list in `.claude/skills/kvgate/SKILL.md`, and the `allowed` regex in `.claude/hooks/kvgate-guard.sh`.
- **Add language checks:** extend `references/checklist.md`.
- **Test the hook** (run after every change to `kvgate-guard.sh`; add a case for each new rule):
  ```bash
  bash .claude/hooks/test-kvgate-guard.sh
  ```

## Limitations
- Tests and linters **execute project code** (`conftest.py`, PHPUnit bootstrap, ESLint/Jest config, `build.rs`). Audit untrusted code inside a container or sandbox.
- Tests that touch a database run only when the test config clearly uses a separate database.
- Dependencies are never downloaded. Tools that need missing dependencies are skipped and listed under limitations in the report.
- An AI audit does not prove code is bug-free. Keep CI, human code review, and production monitoring in place.

## Documentation
Step-by-step tutorials are in [docs/](docs/README.md):

- [Your first gate](docs/getting-started/first-gate.md): install, register the hook, run `/kvgate`, read the verdict
- [Choose a target](docs/targets/choose-a-target.md): working diff, path, branch, range, commit, or `full`
- [The guard hook](docs/safety/guard-hook.md): what is allowed and blocked, the self-test, what to do when a safe command is blocked

Release notes are in [CHANGELOG.md](CHANGELOG.md).

## Contributing
Run the hook self-test before sending changes:

```bash
bash .claude/hooks/test-kvgate-guard.sh
```

CI runs it on every push to `main` and every pull request, together with `skills-ref validate`, a check that `version` in `SKILL.md` matches the top of [CHANGELOG.md](CHANGELOG.md), and a scan for em dashes, en dashes, ellipsis characters, and curly quotes. Every docs page comes as `name.md` and `name.id.md`.

Wrong verdicts, false or missed findings, safe commands blocked by the hook, and ideas go in [issues](https://github.com/karsawave/kvgate/issues/new/choose).

## License
[MIT](LICENSE) © 2026 Roma
