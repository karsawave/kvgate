# AGENTS.md

This repo is one Agent Skill: `skills/kvgate/` (see its `SKILL.md`). To audit code, follow that skill. kvgate is read-only and never changes the audited code.

Working on kvgate itself:

- This skill must work on its own and when any agent or skill calls it. kwav is one caller, never a requirement: do not make a step depend on kwav being installed, on its files, or on another skill. Anything from another skill is optional input with a fallback, and the subagent talks about "the caller", not kwav.
- Portable skill: `skills/kvgate/` (the skill text and reports are Indonesian). It must pass `skills-ref validate`, so Claude Code fields go in `claude-code/skill-frontmatter.md`.
- Subagent: `agents/kvgate-auditor.md`. Do not rename it: `hooks/kvgate-guard.sh` only acts when `agent_type` is exactly `kvgate-auditor`. This is also why the repo has no Claude Code plugin files. Before adding them, check which name a plugin subagent gets.
- A new allowed command goes in three places: `skills/kvgate/references/safety.md`, `allowed-tools` in `claude-code/skill-frontmatter.md`, and the `allowed` regex in `hooks/kvgate-guard.sh`. Add a case to `hooks/test-kvgate-guard.sh`.
- After every hook change: `bash hooks/test-kvgate-guard.sh` (exit 0 = pass).
- Paths like `.claude/hooks/...` in the hook and in `safety.md` are the installed location, not this repo.
- No em dash, en dash, ellipsis character, or curly quotes (CI fails on them).
- User-visible changes go under `## Unreleased` in `CHANGELOG.md`. Docs come in pairs: `name.md` (English) and `name.id.md` (Indonesian).

## Branches

The same in all seven repos of the family. GitHub keeps two branches: `main` is what users install, `development` is where the work happens.

- Commit on `development`. For a large or risky change, start a short branch from `development`, merge it back, and delete it.
- Changes reach `main` only through a pull request from `development`, merged when `check` is green. CI may not run on a plain push to `development`, so run the tests before you push.
- Merge with a merge commit: `gh pr merge --merge`. Squash and rebase create new commits on `main`, and the two branches drift apart. Leave out `--delete-branch`, because `development` stays.
- Right after the merge, bring `development` up to date:

  ```
  git switch development && git pull --ff-only
  git fetch origin && git merge --ff-only origin/main && git push
  ```

- Never force push `main` or `development`. If `--ff-only` fails, stop and look at the commits that differ.
- An agent commits, pushes, and merges only when asked.

## Code style

Write code that a programmer who has never seen this repo can follow.

- English for everything in code: names of files, functions, variables, and tests, plus comments, docstrings, log lines, and commit messages. Text shown to the user, and the content of a skill, may be Indonesian. Keep that text apart from the logic.
- Names say what a thing is or does: `parse_report`, not `proc` or `data2`. Follow the language's convention (PEP 8 for Python, camelCase for JavaScript).
- One function, one job. Return early instead of nesting deeply. Give a number or string with a special meaning a named constant.
- Comments explain why, not what. Delete dead code instead of commenting it out.
- Use the standard library and helpers that already exist before adding a dependency or an abstraction. Pin the dependencies you do add.
- Validate input from users, files, and the network. Error messages say what went wrong and what to do. Never swallow an error silently.
- No secrets in code, logs, or tests. Never build a shell command or SQL query by joining strings with input.
- Logic that can break gets a test. Run the tests before every commit.
- Older code that is still in Indonesian: do not mix languages in one file. Translate the whole file in its own commit, with no change in behavior, before adding to it. Command flags, config keys, file formats, and status words that users or other skills rely on keep their names, unless the old name keeps working as an alias.
