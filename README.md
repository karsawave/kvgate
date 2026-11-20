# audit — Read-only Code Audit Agent Skill

**English** | [Bahasa Indonesia](README.id.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/format-Agent%20Skills-blue)](https://agentskills.io/specification)

A strict, **read-only** code audit skill for AI coding agents. It reviews your changes (or the whole repo) for security, logic bugs, data integrity, performance, test quality, dependencies, and production readiness, then gives a clear verdict: **BLOCK**, **FIX BEFORE MERGE**, or **OK WITH NOTES**.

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
- [License](#license)

## Features
- **Any language:** PHP, JS/TS, Python, Dart/Flutter, Go, Rust, Java/Kotlin, C#, Ruby, Swift, Elixir, SQL, Docker/CI.
- **7 audit areas:** logic and edge cases, data integrity, security (OWASP Top 10 + API), performance, test quality, dependencies and supply chain, production readiness.
- **Evidence-based findings:** every finding has `file:line`, a concrete failure scenario, a `CONFIRMED`/`PLAUSIBLE` status, and a 1–2 line fix direction.
- **Self-challenge step:** the agent tries to disprove each finding before reporting it, which cuts false positives.
- **Read-only:** never edits files, never installs dependencies, never reads secrets.
- **Progressive disclosure:** a short `SKILL.md`, with details loaded from `references/` only when needed.

## Repository layout
```
.agents/skills/audit/          # Canonical, portable skill (works in any tool)
├── SKILL.md                   # Workflow, finding rules, verdict
└── references/
    ├── scope.md               # How to pick the audit target
    ├── safety.md              # Read-only rules and allowed commands
    ├── checklist.md           # 7 audit areas + per-language checks
    └── report.md              # Report format + example finding
.claude/                       # Optional Claude Code extras
├── skills/audit/SKILL.md      # Thin wrapper: fork context, auditor agent, allowed-tools
├── agents/auditor.md          # Subagent limited to Read, Grep, Glob, Bash
├── hooks/audit-guard.sh       # PreToolUse hook that blocks write/install commands
├── hooks/test-audit-guard.sh  # Regression tests for the hook
└── settings.json              # Registers the hook, denies reading secret files
```

## Installation

### Any AI builder
Copy or symlink `.agents/skills/audit/` into the skills folder your tool reads:

| Tool | Project skills folder |
|---|---|
| Codex and other `.agents`-aware agents | `.agents/skills/audit/` (works as-is) |
| GitHub Copilot | `.github/skills/audit/` |
| Gemini CLI | `.gemini/skills/audit/` |
| Cursor | `.cursor/skills/audit/` |
| Other tools | Point the tool at `SKILL.md`, or paste its content as instructions |

Folder names vary between tools and versions, so check your tool's documentation.

```bash
# Example: copy into a target project for GitHub Copilot
mkdir -p /path/to/project/.github/skills
cp -r .agents/skills/audit /path/to/project/.github/skills/
```

### Claude Code (full setup with enforcement)
Copy both `.agents/` and `.claude/` into your project root. This adds the `/audit` slash command, the isolated `auditor` subagent, and the guard hook.

Requirements: `git`, `bash`, and `jq` (or `python3`) for the hook. On Windows, run Claude Code from Git Bash or WSL.

### Validate the skill (optional)
```bash
npx skills-ref validate .agents/skills/audit
```

## Usage

### Claude Code
| Command | What gets audited |
|---|---|
| `/audit` | Working changes: `git diff HEAD` + untracked files |
| `/audit full` | The whole repo (high-risk files first) |
| `/audit src/api` | Changes in that path; if none, the whole path |
| `/audit main` | Current branch against `main` + uncommitted changes |
| `/audit main..feature` | A commit range |
| `/audit a1b2c3d` | A single commit |

### Other agents
Ask in plain language. The skill's description tells the agent when to load it:

- "Audit my current changes."
- "Run a security review of this branch against main."
- "Audit the `src/payments` folder before we deploy."
- "Check commit a1b2c3d for bugs."

### Changing the report language
The report format is defined in `.agents/skills/audit/references/report.md` and is in Indonesian by default. To get English reports, either:
- add "write the report in English" to your request, or
- change the first line of `report.md` to require English and translate its headings.

## Example output
```markdown
**Verdict:** BLOCK
**Scope:** diff mode — git diff HEAD (3 files)
**Stack terdeteksi:** PHP 8.3, Laravel 11
**Tool dijalankan:** vendor/bin/phpunit — 42 pass, 1 fail; composer audit — 0 advisories

### [CRITICAL] wajib diperbaiki sebelum merge/deploy
- `app/Http/Controllers/OrderController.php:42` — Order is loaded without an ownership check.
  - Scenario: user A calls `GET /orders/{id}` with user B's id → B's order is exposed.
  - Status: CONFIRMED
  - Fix direction: add `$this->authorize('view', $order)` or scope the query to `auth()->id()`.
```

## Safety model
| Layer | Claude Code | Other tools |
|---|---|---|
| Instructions in `SKILL.md` + `references/safety.md` | ✅ | ✅ |
| Isolated subagent with no Write/Edit tools | ✅ | depends on tool |
| `audit-guard` hook blocking write/install/chained commands | ✅ | ❌ |
| Deny rules for secret files | ✅ | use your tool's ignore/permission settings |

In tools without hooks, read-only behavior relies on the agent following instructions. Run audits in a sandbox or in a read-only or ask-before-acting permission mode where possible.

### Guarantee limits
The `audit-guard` hook is a **best-effort filter, not a sandbox**. It combines a command allowlist with a denylist of write/exec flags, and every tool has dozens of flags, so new bypasses can always appear. Specifically:
- It cannot stop `git show <commit>` or `git log -p` from printing a secret file that is already committed. The skill tells the agent to report such files without quoting them.
- It only activates when the hook input carries `agent_type: "auditor"` (Claude Code 2.1.x). Without that field, only the narrow `allowed-tools` and the Write/Edit-free subagent remain.
- Tests and linters still execute project code.

For untrusted code, run the audit inside a container or VM with no secrets and no write access to anything you care about. Run `bash .claude/hooks/test-audit-guard.sh` after every hook change.

## Customization
- **Add a test/analyzer command:** update the table in `references/safety.md`, the `allowed-tools` list in `.claude/skills/audit/SKILL.md`, and the `allowed` regex in `.claude/hooks/audit-guard.sh`.
- **Add language checks:** extend `references/checklist.md`.
- **Test the hook** (run after every change to `audit-guard.sh`; add a case for each new rule):
  ```bash
  bash .claude/hooks/test-audit-guard.sh
  ```

## Limitations
- Tests and linters **execute project code** (`conftest.py`, PHPUnit bootstrap, ESLint/Jest config, `build.rs`). Audit untrusted code inside a container or sandbox.
- Tests that touch a database run only when the test config clearly uses a separate database.
- Dependencies are never downloaded. Tools that need missing dependencies are skipped and listed under limitations in the report.
- An AI audit does not prove code is bug-free. Keep CI, human code review, and production monitoring in place.

## License
[MIT](LICENSE) © 2026 Roma
