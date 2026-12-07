# Claude Code extras for `/kvgate`

See the main documentation: [README.md](../README.md) (English) | [README.id.md](../README.id.md) (Bahasa Indonesia).

Hooks are registered in `settings.json` (not in skill/agent frontmatter) because frontmatter hooks are not invoked for forked subagents in Claude Code 2.1.x. The hook identifies the `kvgate-auditor` subagent via the `agent_type` field of the hook input, so the main session is unaffected.
