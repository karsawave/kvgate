# Changelog

## Unreleased

- README: "Related skills" lists kvarti, for articles

## 3.4.1 (2026-12-31)

- `SKILL.md` names the repository
- README: "Related skills" lists the other skills of the family

## 3.4.0 (2026-12-31)

- The skill description focuses on changes and merge or deploy verdicts. For a full project audit it prefers a project audit skill such as kwav when one is installed. `/kvgate full` works as before.
- Repository layout matches kwav and GuShot: `skills/kvgate/`, `agents/`, `hooks/`, and `claude-code/` replace `.agents/` and `.claude/`. If you symlinked `.agents/skills/kvgate` from a clone, point the link at `skills/kvgate`.
- `install.sh` replaces `install-global.sh`. New `--project <dir>` installs kvgate in one project instead of copying folders by hand. The global install writes the same files as before.
- CI tests the installer. Releases are published by a workflow with `kvgate.skill` attached.
- `AGENTS.md` and `CLAUDE.md` for contributors.
- README: same title, badges, and section layout as GuShot.

## 3.3.1 (2026-12-21)

- Social preview image for the repository (`.github/social-preview.png`).
- README: license line matches kwav and GuShot.

## 3.3.0 (2026-12-21)

- Tutorials in `docs/` (English and Indonesian): first gate, choosing a target, the guard hook.
- CI on every push and pull request: hook self-test, `skills-ref validate`, version matches this changelog, banned typography scan.
- Issue forms for wrong verdicts, false or missed findings, blocked safe commands, and ideas.
- This changelog, and README badges, documentation, and contributing sections.
- Reports mark empty categories with `-` instead of an em dash.

## 3.2.1 (2026-12-21)

Fixes five guard gaps that `/kvgate full` found in this repo.

- RuboCop combined short flags (`-Da`, `-DA`, `-Do`) are blocked.
- `mypy --install-types` is blocked (install prefix).
- `php artisan test --env` allows only `--env=testing`.
- The Read/Grep secret check strips NTFS streams (`.env::$DATA`) and trailing spaces or dots.
- Grep in `content` mode is allowed only on a single file.
- `safety.md` tells the auditor how to grep folders. 18 new hook tests.

## 3.2.0 (2026-12-21)

- New `install-global.sh` installs the skill, the `kvgate-auditor` subagent, and the hook into `~/.claude`.
- `kvgate-guard` also guards Read and Grep (matcher `Bash|Read|Grep`), so secret files stay blocked for `kvgate-auditor` without a global deny rule that would affect every session.
- The hook parses its input once instead of once per field. The hook tests take about 1 minute instead of 3 without `jq`.
- README: global install section.

## 3.1.0 (2026-12-07)

- The model can now start the skill on its own (`disable-model-invocation` removed), so [kwav](https://github.com/karsawave/kwav) can run kvgate through `/kwav gate`.
- README: how kvgate runs from kwav.

## 3.0.0 (2026-12-07)

Renamed to kvgate (Karsa Wave Gate). `/audit` becomes `/kvgate`.

- Skill folders are now `.agents/skills/kvgate` and `.claude/skills/kvgate`.
- The `auditor` subagent is renamed `kvgate-auditor`, and the hook matches the new `agent_type`.
- Hooks renamed to `kvgate-guard.sh` and `test-kvgate-guard.sh`.
- READMEs retitled. `.claude/settings.local.json` is git-ignored.

## 2.0.0 (2026-11-20, not tagged)

The skill was named `audit` in this release.

- Portable skill in `.agents/skills/audit` following the Agent Skills format, with details in `references/` (scope, safety, checklist, report). `.claude/skills/audit` is a thin Claude Code wrapper.
- Bilingual README (English and Indonesian) and MIT license.
- The guard hook rejects quotes, backslashes, tabs, wildcards, globs, braces, and git magic pathspecs, and blocks arguments that point to secret files.
- Longer denylist: RuboCop autocorrect and `-x`, Go `-exec`/`-vettool`/profiles/`-c`, report/trace/log flags, pytest `--basetemp`/`--pastebin`, ruff `--add-noqa`, git `--no-index`, and long write/exec flag prefixes matched without case (`--outputFile`, `--coverage.*`, `--debug`, and others). Go double-dash flags are normalized. `dotnet test -l/-d/-r/-o` is blocked.
- `gitleaks` needs exactly one `--redact`. Maven/Gradle accept only flags after `test`.
- Secret file names are matched without case. Added `.npmrc`, `.pypirc`, `.netrc`, `.git-credentials`, `.htpasswd`, `.envrc`.
- `settings.json` denies Read of `.env*` and common credential files.
- `allowed-tools` narrowed to match the hook allowlist.
- Hook regression test `test-audit-guard.sh` (86 cases), which checks the exit code and the reason.
- README and safety rules document the guarantee limits, including secrets already committed to git.

## Before 2.0.0 (2026-11-19)

- First version: `/audit` skill with diff, full, path, branch, range, and commit modes, an `auditor` subagent limited to Read, Grep, Glob, and Bash, and the `audit-guard.sh` PreToolUse hook.
