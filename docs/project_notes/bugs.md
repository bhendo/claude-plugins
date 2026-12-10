# Bug Log

Recurring bugs, root causes, and solutions. Focus on what was learned.

Entry format: `### YYYY-MM-DD - <what went wrong> (#issue)`, then **Issue**, **Root Cause**, **Solution**, and **Prevention** bullets. Newest first.

## Entries

### 2026-12-09 - `repo-settings.sh --apply` reported drift it had just fixed (#2)

- **Issue**: The first live `--apply` (on this repo, #1) changed the merge settings and created the ruleset, but its closing check listed all five merge settings as drifted and exited 1. A second `--apply` seconds later found nothing to change
- **Root Cause**: GitHub's REST API can serve the old repo settings for a few seconds after a `PATCH`. The tests' fake `gh` applied writes instantly, so they never saw it
- **Solution**: After a write, `--apply` re-checks quietly, up to 4 times 2 seconds apart (`REPO_SETTINGS_TRIES` and `REPO_SETTINGS_DELAY` override), before the check it reports. The fake `gh` can serve stale reads after a `PATCH` (`$FIX/lag`), and the test fails on the old script
- **Prevention**: When a fake stands in for a remote API, give it the remote's lag as well as its answers. Don't trust a read straight after a write to GitHub
