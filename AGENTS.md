# AGENTS.md

This repo is one Agent Skill: `skills/kvgate/` (see its `SKILL.md`). To audit code, follow that skill. kvgate is read-only and never changes the audited code.

Working on kvgate itself:

- Portable skill: `skills/kvgate/` (the skill text and reports are Indonesian). It must pass `skills-ref validate`, so Claude Code fields go in `claude-code/skill-frontmatter.md`.
- Subagent: `agents/kvgate-auditor.md`. Do not rename it: `hooks/kvgate-guard.sh` only acts when `agent_type` is exactly `kvgate-auditor`. This is also why the repo has no Claude Code plugin files. Before adding them, check which name a plugin subagent gets.
- A new allowed command goes in three places: `skills/kvgate/references/safety.md`, `allowed-tools` in `claude-code/skill-frontmatter.md`, and the `allowed` regex in `hooks/kvgate-guard.sh`. Add a case to `hooks/test-kvgate-guard.sh`.
- After every hook change: `bash hooks/test-kvgate-guard.sh` (exit 0 = pass).
- Paths like `.claude/hooks/...` in the hook and in `safety.md` are the installed location, not this repo.
- No em dash, en dash, ellipsis character, or curly quotes (CI fails on them).
- User-visible changes go under `## Unreleased` in `CHANGELOG.md`. Docs come in pairs: `name.md` (English) and `name.id.md` (Indonesian).
