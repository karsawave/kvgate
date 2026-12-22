# Claude Code parts

`install.sh` combines these with the portable skill in `skills/kvgate/`:

- `skill-frontmatter.md`: replaces the frontmatter of `SKILL.md`, so `/kvgate` runs in the `kvgate-auditor` subagent with a narrow `allowed-tools` list. These fields are Claude Code only and fail `skills-ref validate`, so they stay out of the portable skill.
- `settings.json`: registers the guard hook for a project install.

The hook is registered in `settings.json`, not in skill or agent frontmatter, because frontmatter hooks are not invoked for forked subagents in Claude Code 2.1.x. It recognizes the auditor by `agent_type` in the hook input, so the main session is unaffected.
