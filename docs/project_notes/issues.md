# Issues / Work Log

Entry format: `### YYYY-MM-DD - #<issue>: <title>`, then **Status**, **Description**, **URL**, and **Notes** bullets. Newest first.

## Entries

### 2026-12-09 - #1: Adopt the dev-workflow plugin

- **Status**: Completed on `main`, committed directly because the repo is new; the `Protect main` ruleset goes on after this push
- **Description**: Ran `/dev-workflow:adopt` on the marketplace repo itself: the managed CLAUDE.md block with Workflow Specifics, `.claude/settings.json`, project notes, ADR-001, then the GitHub merge settings and ruleset
- **URL**: https://github.com/bhendo/claude-plugins/issues/1
- **Notes**: The first live run of `repo-settings.sh --apply`; the tests had only run it against a stubbed `gh`
