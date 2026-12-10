# Issues / Work Log

Entry format: `### YYYY-MM-DD - #<issue>: <title>`, then **Status**, **Description**, **URL**, and **Notes** bullets. Newest first.

## Entries

### 2026-12-10 - #6: Add a copy-as-html plugin

- **Status**: Completed on branch `feature/6-copy-as-html-plugin` (PR pending review)
- **Description**: A loose user-level skill became the `copy-as-html` plugin: the skill, `scripts/copy-html.sh` (osascript/JXA, no dependencies) and its tests, a marketplace entry, and a README row
- **URL**: https://github.com/bhendo/claude-plugins/issues/6
- **Notes**: The skill's `uv run --with pyobjc` snippet gave way to the JXA route it listed as a fallback, which needs nothing beyond macOS and keeps scripts bash. The issue asked for a stubbed `osascript`; the tests instead run the real script against a private named pasteboard (`COPY_HTML_PASTEBOARD`), which covers the JXA code without touching the clipboard. The default path, the real clipboard, isn't covered by `make test`. The script takes a file only, no stdin, and checks it with `grep`: a first draft read it into a bash variable and stripped whitespace, which took tens of seconds on a 100-row table in bash 3.2 (see key_facts.md); a timed 100-row case guards against that. Tried with `--plugin-dir` in a headless session: the skill ran the script without a permission prompt and the pasteboard held `public.html`. The skill text no longer names any one user's editor

### 2026-12-10 - #4: Installing in an adopted repo fails until the marketplace is added, and rewrites settings.json

- **Status**: Completed on branch `bug/4-install-needs-marketplace` (PR pending review)
- **Description**: The adopt reminder and the plugin README give both install steps (add the marketplace once per machine, then install per repo). The scaffold writes `.claude/settings.json` in Claude Code's key order, as does this repo's own file
- **URL**: https://github.com/bhendo/claude-plugins/issues/4
- **Notes**: skriv and oversetter still have the old key order committed, so the first install on each new machine reorders their settings file. That's harmless: discard it, or commit the new order there

### 2026-12-09 - #2: repo-settings --apply reports drift it just fixed

- **Status**: Completed on branch `bug/2-apply-stale-recheck` (PR pending review)
- **Description**: `--apply` waits for GitHub's API to show its writes before reporting drift. A stale-read case in the fake `gh` covers it
- **URL**: https://github.com/bhendo/claude-plugins/issues/2
- **Notes**: Found by the first live `--apply`, in #1

### 2026-12-09 - #1: Adopt the dev-workflow plugin

- **Status**: Completed on `main`, committed directly because the repo is new; the `Protect main` ruleset goes on after this push
- **Description**: Ran `/dev-workflow:adopt` on the marketplace repo itself: the managed CLAUDE.md block with Workflow Specifics, `.claude/settings.json`, project notes, ADR-001, then the GitHub merge settings and ruleset
- **URL**: https://github.com/bhendo/claude-plugins/issues/1
- **Notes**: The first live run of `repo-settings.sh --apply`; the tests had only run it against a stubbed `gh`
