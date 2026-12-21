#!/usr/bin/env bash
# Install kvgate for every project (Claude Code, personal level): ~/.claude/{skills,agents,hooks}.
# The hook still has to be registered in ~/.claude/settings.json (see README, "Global install").
# Usage: bash install-global.sh   (run from the repo root)
set -eu

src="$(cd "$(dirname "$0")" && pwd)"
dst="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

mkdir -p "$dst/skills/kvgate/references" "$dst/agents" "$dst/hooks"

# One SKILL.md: the Claude Code wrapper's frontmatter + the portable skill's body.
{
  awk '{print} /^---$/ && ++c==2 {exit}' "$src/.claude/skills/kvgate/SKILL.md"
  awk 'c>=2 {print} /^---$/ {c++}' "$src/.agents/skills/kvgate/SKILL.md"
} > "$dst/skills/kvgate/SKILL.md"

cp "$src/.agents/skills/kvgate/references/"*.md "$dst/skills/kvgate/references/"
cp "$src/.claude/agents/kvgate-auditor.md" "$dst/agents/"
cp "$src/.claude/hooks/kvgate-guard.sh" "$src/.claude/hooks/test-kvgate-guard.sh" "$dst/hooks/"

echo "Installed to $dst: skills/kvgate, agents/kvgate-auditor.md, hooks/kvgate-guard.sh"
echo "Register the hook in $dst/settings.json if not done yet (README, \"Global install\")."
