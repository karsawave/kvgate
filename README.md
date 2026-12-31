# kvgate

[![check](https://github.com/karsawave/kvgate/actions/workflows/check.yml/badge.svg)](https://github.com/karsawave/kvgate/actions/workflows/check.yml)
[![release](https://img.shields.io/github/v/release/karsawave/kvgate)](https://github.com/karsawave/kvgate/releases)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**English** · [Bahasa Indonesia](README.id.md)

kvgate (Karsa Wave Gate) is a strict, read-only code audit skill for AI coding agents. Run it with `/kvgate`. It reviews your changes (or the whole repo) for security, logic bugs, data integrity, performance, test quality, dependencies, and production readiness, then gives one verdict: **BLOCK**, **FIX BEFORE MERGE**, or **OK WITH NOTES**.

It follows the open [Agent Skills](https://agentskills.io/specification) format, so it works with any AI builder that supports skills (Claude Code, Codex, GitHub Copilot, Gemini CLI, Cursor, and others).

The audit report is in Indonesian by default. To get it in English, see [Changing the report language](#changing-the-report-language).

## Contents

- [Features](#features)
- [Installation](#installation)
- [Usage](#usage)
- [Example output](#example-output)
- [Safety model](#safety-model)
- [Customization](#customization)
- [Limitations](#limitations)
- [Documentation](#documentation)
- [Related skills](#related-skills)
- [Contributing](#contributing)

## Features

- **Any language:** PHP, JS/TS, Python, Dart/Flutter, Go, Rust, Java/Kotlin, C#, Ruby, Swift, Elixir, SQL, Docker/CI.
- **7 audit areas:** logic and edge cases, data integrity, security (OWASP Top 10 + API), performance, test quality, dependencies and supply chain, production readiness.
- **Evidence-based findings:** every finding has `file:line`, a concrete failure scenario, a `CONFIRMED`/`PLAUSIBLE` status, and a 1-2 line fix direction.
- **Self-challenge step:** the agent tries to disprove each finding before reporting it, which cuts false positives.
- **Read-only:** never edits files, never installs dependencies, never reads secrets.
- **Progressive disclosure:** a short `SKILL.md`, with details loaded from `references/` only when needed.

## Installation

### Any AI builder

Copy or symlink `skills/kvgate/` into the skills folder your tool reads:

| Tool | Project skills folder |
|---|---|
| Codex and other `.agents`-aware agents | `.agents/skills/kvgate/` |
| GitHub Copilot | `.github/skills/kvgate/` |
| Gemini CLI | `.gemini/skills/kvgate/` |
| Cursor | `.cursor/skills/kvgate/` |
| Other tools | Point the tool at `SKILL.md`, or paste its content as instructions |

Folder names vary between tools and versions, so check your tool's documentation.

```bash
# Example: copy into a target project for GitHub Copilot
mkdir -p /path/to/project/.github/skills
cp -r skills/kvgate /path/to/project/.github/skills/
```

### Claude Code, one project

```bash
bash install.sh --project /path/to/project
```

This adds the `/kvgate` slash command, the isolated `kvgate-auditor` subagent, and the guard hook, plus `.agents/skills/kvgate/` for other agents. The installer writes `.claude/settings.json` only when the project has none. If one exists, merge [claude-code/settings.json](claude-code/settings.json) into it yourself, because the hook is off until you do.

Requirements: `git`, `bash`, and `jq` (or `python3`) for the hook. On Windows, run Claude Code from Git Bash or WSL.

### Claude Code, every project

Installs kvgate once for all projects, into `~/.claude/skills`, `~/.claude/agents`, and `~/.claude/hooks`:

```bash
bash install.sh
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

The hook acts only on the `kvgate-auditor` subagent, so your normal sessions keep full access, including reading `.env` when you ask. Run `install.sh` again after every update.

### Validate the skill (optional)

Install the `skills-ref` validator from the [agentskills](https://github.com/agentskills/agentskills) repo, then run it. CI does the same with a pinned commit (see `.github/workflows/check.yml`).

```bash
pip install "git+https://github.com/agentskills/agentskills.git#subdirectory=skills-ref"
skills-ref validate skills/kvgate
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

Claude can also start kvgate on its own when you ask for a code review or a merge check, and [kwav](https://github.com/karsawave/kwav) runs it through `/kwav gate` (Indonesian alias `/kwav gerbang`). The `kvgate-auditor` subagent and the guard hook apply either way.

### Other agents

Ask in plain language. The skill's description tells the agent when to load it:

- "Audit my current changes."
- "Run a security review of this branch against main."
- "Audit the `src/payments` folder before we deploy."
- "Check commit a1b2c3d for bugs."

### Changing the report language

The report format is defined in `skills/kvgate/references/report.md` and is in Indonesian by default. To get English reports, either:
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
| Instructions in `SKILL.md` + `references/safety.md` | yes | yes |
| Isolated subagent with no Write/Edit tools | yes | depends on tool |
| `kvgate-guard` hook blocking write/install/chained commands | yes | no |
| Secret files blocked for Read/Grep (hook, auditor only) and by deny rules (project install) | yes | use your tool's ignore/permission settings |

In tools without hooks, read-only behavior relies on the agent following instructions. Run audits in a sandbox or in a read-only or ask-before-acting permission mode where possible.

### Guarantee limits

The `kvgate-guard` hook is a best-effort filter, not a sandbox. It combines a command allowlist with a denylist of write/exec flags. Tools have many flags, so new bypasses can appear. Known gaps:
- It cannot stop `git show <commit>` or `git log -p` from printing a secret file that is already committed. The skill tells the agent to report such files without quoting them.
- It only activates when the hook input carries `agent_type: "kvgate-auditor"` (Claude Code 2.1.x). Without that field, only the narrow `allowed-tools` and the Write/Edit-free subagent remain.
- Tests and linters still execute project code.

For untrusted code, run the audit inside a container or VM with no secrets and no write access to anything you care about. Run `bash hooks/test-kvgate-guard.sh` after every hook change.

## Customization

- **Add a test/analyzer command:** update the table in `references/safety.md`, the `allowed-tools` list in `claude-code/skill-frontmatter.md`, and the `allowed` regex in `hooks/kvgate-guard.sh`.
- **Add language checks:** extend `references/checklist.md`.
- **Test the hook** (run after every change to `kvgate-guard.sh`; add a case for each new rule):
  ```bash
  bash hooks/test-kvgate-guard.sh
  ```

## Limitations

- Tests and linters execute project code (`conftest.py`, PHPUnit bootstrap, ESLint/Jest config, `build.rs`). Audit untrusted code inside a container or sandbox.
- Tests that touch a database run only when the test config clearly uses a separate database.
- Dependencies are never downloaded. Tools that need missing dependencies are skipped and listed under limitations in the report.
- An AI audit does not prove code is bug-free. Keep CI, human code review, and production monitoring in place.

## Documentation

Step-by-step tutorials are in [docs/](docs/README.md):

- [Your first gate](docs/getting-started/first-gate.md): install, register the hook, run `/kvgate`, read the verdict
- [Choose a target](docs/targets/choose-a-target.md): working diff, path, branch, range, commit, or `full`
- [The guard hook](docs/safety/guard-hook.md): what is allowed and blocked, the self-test, what to do when a safe command is blocked

Release notes are in [CHANGELOG.md](CHANGELOG.md).

## Related skills

kvgate works on its own. These skills from the same family are optional, and each has its own repo:

| Skill | Use it for |
|---|---|
| [kwav](https://github.com/karsawave/kwav) | Audit a whole project or one area, and save a report |
| [kvemo](https://github.com/karsawave/kvemo) | History of audit findings: open, fixed, back again |
| [kvmap](https://github.com/karsawave/kvmap) | What a change to a function or file can touch |
| [GuShot](https://github.com/karsawave/gushot) | Screenshots for user guides |
| [kvidi](https://github.com/karsawave/kvidi) | Videos, app demos, and tutorials |
| [kvarti](https://github.com/karsawave/kvarti) | Articles for a blog or website, with SEO and GEO metadata |

## Contributing

```
skills/kvgate/                  # The portable skill (works in any tool)
  SKILL.md                      # Workflow, finding rules, verdict
  references/                   # scope, safety, checklist, report format
agents/kvgate-auditor.md        # Subagent limited to Read, Grep, Glob, Bash
hooks/                          # kvgate-guard.sh and its self-test
claude-code/                    # Claude Code frontmatter and settings
install.sh                      # Installs all of it for Claude Code
docs/                           # Tutorials
```

Run the hook self-test before sending changes:

```bash
bash hooks/test-kvgate-guard.sh
```

CI runs it on every push to `main` and every pull request, together with `skills-ref validate`, a check that `version` in `SKILL.md` matches the top of [CHANGELOG.md](CHANGELOG.md), and a scan for em dashes, en dashes, ellipsis characters, and curly quotes. Every docs page comes as `name.md` and `name.id.md`.

Wrong verdicts, false or missed findings, safe commands blocked by the hook, and ideas go in [issues](https://github.com/karsawave/kvgate/issues/new/choose).

## License

[MIT](LICENSE)
