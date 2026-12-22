#!/usr/bin/env bash
# Install kvgate for Claude Code: the skill, the kvgate-auditor subagent, and the guard hook.
#
#   bash install.sh                    every project (~/.claude, or $CLAUDE_CONFIG_DIR)
#   bash install.sh --project <dir>    one project: <dir>/.claude, plus <dir>/.agents for other agents
#
# Global: register the hook in ~/.claude/settings.json yourself (see README).
# Project: settings.json registers the hook. An existing settings.json is never changed.
set -eu

src="$(cd "$(dirname "$0")" && pwd)"
usage() { sed -n '4,5p' "$0" | sed 's/^#   //' >&2; exit 2; }

project=""
case "${1:-}" in
  "") [ $# -eq 0 ] || usage ;;
  --project)
    [ $# -eq 2 ] || usage
    [ -d "$2" ] || { echo "Folder not found: $2" >&2; exit 2; }
    project="$(cd "$2" && pwd)" ;;
  *) usage ;;
esac
dst="${project:+$project/.claude}"
dst="${dst:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}}"

mkdir -p "$dst/skills/kvgate/references" "$dst/agents" "$dst/hooks"

# One SKILL.md: the Claude Code frontmatter + the portable skill's body.
{
  cat "$src/claude-code/skill-frontmatter.md"
  awk 'c>=2 {print} /^---$/ {c++}' "$src/skills/kvgate/SKILL.md"
} > "$dst/skills/kvgate/SKILL.md"

cp "$src/skills/kvgate/references/"*.md "$dst/skills/kvgate/references/"
cp "$src/agents/kvgate-auditor.md" "$dst/agents/"
cp "$src/hooks/kvgate-guard.sh" "$src/hooks/test-kvgate-guard.sh" "$dst/hooks/"
chmod +x "$dst/hooks/kvgate-guard.sh"
echo "Installed to $dst: skills/kvgate, agents/kvgate-auditor.md, hooks/kvgate-guard.sh"

if [ -z "$project" ]; then
  echo "Register the hook in $dst/settings.json if not done yet (README, \"Every project\")."
  exit 0
fi

mkdir -p "$project/.agents/skills/kvgate"
cp -r "$src/skills/kvgate/." "$project/.agents/skills/kvgate/"
echo "Installed to $project/.agents/skills/kvgate (Codex, Cursor, Copilot, Gemini CLI)"
if [ ! -e "$dst/settings.json" ]; then
  cp "$src/claude-code/settings.json" "$dst/settings.json"
  echo "Hook registered in $dst/settings.json"
elif ! grep -q "kvgate-guard.sh" "$dst/settings.json"; then
  echo "WARNING: the guard hook is NOT active yet. Merge $src/claude-code/settings.json into $dst/settings.json" >&2
fi
