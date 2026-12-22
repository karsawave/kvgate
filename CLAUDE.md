# CLAUDE.md

@AGENTS.md

## Releases

Only when asked. A release:

1. Bump the version in `skills/kvgate/SKILL.md` and the placeholder in `.github/ISSUE_TEMPLATE/false-finding.yml`.
2. Rename `## Unreleased` in `CHANGELOG.md` to `## X.Y.Z (YYYY-MM-DD)`.
3. Commit `Release X.Y.Z`, tag `vX.Y.Z`, push both. The `release` workflow builds `kvgate.skill` and publishes the release with that CHANGELOG section as notes.
