# 1. Your first gate

**English** · [Bahasa Indonesia](first-gate.id.md)

In this tutorial you install kvgate once for every project in Claude Code, register the guard hook, run an audit, and read the verdict.

```mermaid
flowchart LR
    A[install-global.sh] --> B[Register hook] --> C["/kvgate"] --> D[Read the verdict]
```

## Before you start

- Claude Code. On Windows, run it from Git Bash or WSL.
- `git`, `bash`, and `jq` or `python3` (the hook needs one of them).
- The repo cloned: `git clone https://github.com/karsawave/kvgate.git`

To use kvgate in one project only, copy `.agents/` and `.claude/` into that project's root instead. The project's `.claude/settings.json` registers the hook for you, so you can skip step 2.

## Step 1: install

From the kvgate repo root:

```bash
bash install-global.sh
```

It copies the skill, the `kvgate-auditor` subagent, and the hook into `~/.claude/skills`, `~/.claude/agents`, and `~/.claude/hooks` (or into `$CLAUDE_CONFIG_DIR` if you set it). Run it again after every update.

## Step 2: register the hook

Add this to `~/.claude/settings.json`. If you already have `hooks`, merge it in.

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

The hook acts only on the `kvgate-auditor` subagent. Your normal sessions keep full access.

## Step 3: run it

Open Claude Code in a project with uncommitted changes and type:

```
/kvgate
```

With no argument, kvgate audits `git diff HEAD` plus untracked files. To audit something else, see [tutorial 2](../targets/choose-a-target.md).

The audit runs in the `kvgate-auditor` subagent. It reads the changes and the code around them, runs the tests and analyzers that are already installed for your stack, and tries to disprove each finding before it reports it.

If you also use [kwav](https://github.com/karsawave/kwav), you can start the same audit with `/kwav gate [target]`. kwav hands the work to kvgate, which still runs in its own `kvgate-auditor` subagent with the hook on.

## Step 4: read the verdict

The report is in Indonesian. Its first line is the verdict:

| Verdict | When |
|---|---|
| **BLOCK** | at least one `[CRITICAL]` finding is `CONFIRMED` |
| **FIX BEFORE MERGE** | a `[CRITICAL]` finding is `PLAUSIBLE`, or a `[WARNING]` affects data or security |
| **OK WITH NOTES** | anything else |

Every finding has a `file:line`, a concrete failure scenario, a status, and a short fix direction. `CONFIRMED` means the code or a test run proves it. `PLAUSIBLE` means you should check it by hand.

Also read these sections:

- `[PRE-EXISTING]`: failing tests and bugs that were there before this change.
- `Keterbatasan` (limitations): what was not audited or not run, and why. A skipped test suite here means the verdict covers less than you may think.

kvgate never says code is "safe". OK WITH NOTES means no problem was found in what it checked, not that there are none.

Next: [2. Choose a target](../targets/choose-a-target.md).
