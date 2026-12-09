# claude-plugins

A Claude Code plugin marketplace, `bhendo` (`.claude-plugin/marketplace.json`). Each plugin lives in `plugins/<name>/` and has an entry in the marketplace file. See README.md for the list.

Repos that use a plugin reference it as `<plugin>@bhendo`, from the GitHub repo `bhendo/claude-plugins`, in their committed `.claude/settings.json`. That pair is the stable identifier: the marketplace name and this repo's name never change. A plugin can move to its own repo by pointing its marketplace entry's `source` there, and no repo that uses it has to change.

## Layout

```
.claude-plugin/marketplace.json       # marketplace "bhendo"; one entry per plugin
plugins/dev-workflow/
  .claude-plugin/plugin.json          # no "version" (see below)
  README.md                           # what the plugin does and how to adopt it
  docs/merge-policy.md                # the policy adopted repos link to from their ADR
  skills/adopt/                       # /dev-workflow:adopt (user-only)
    scripts/scaffold.sh               # repo files: settings, .gitignore, notes, CLAUDE.md block
    scripts/repo-settings.sh          # GitHub merge settings + ruleset: --check / --apply
    templates/claude-md-block.md      # the managed block copied into each repo's CLAUDE.md
    templates/adr.md, project_notes/
  skills/deliver/                     # the loop for one change
  skills/polish-branch/               # simplify + squash before a PR
  tests/                              # scaffold.sh on throwaway repos; repo-settings.sh on a fake gh
```

## Commands

```bash
make check      # validate the marketplace and every plugin, shellcheck, run every plugin's tests
make validate   # claude plugin validate
make lint       # shellcheck
make test       # plugins/*/tests/*.sh

claude --plugin-dir plugins/<name>    # try a working copy in a session; it overrides an installed copy
```

## Rules for every plugin

- **No `version`** in `plugin.json` or the marketplace entry. Without one, every commit to `main` is a release. With one, pushes reach nobody until it's bumped. `claude plugin validate` warns about the missing version; that's expected
- **Self-contained.** A plugin's docs, scripts and tests live in its own folder, so it can move to its own repo. Only the marketplace entry and the README table sit outside it
- **Skills reference their own files** through `${CLAUDE_SKILL_DIR}` and the plugin's through `${CLAUDE_PLUGIN_ROOT}`. Plugins run from an install cache, never from this checkout
- **Scripts are idempotent and loud.** Re-running changes nothing that's already right, and each change prints a line. Bash with `jq` and `gh`, clean under shellcheck
- **Adding a plugin:** `plugins/<name>/.claude-plugin/plugin.json`, a `README.md`, an entry in `.claude-plugin/marketplace.json`, and a row in README.md's table

## dev-workflow

- **The CLAUDE.md block is copied into each repo, not referenced.** Cloud sessions don't load a repo's marketplace plugins, so `templates/claude-md-block.md` must state the rules on its own, not just point at `/dev-workflow:deliver`. Changing it changes nothing in a repo until `/dev-workflow:adopt` runs there again. Keep it generic: anything one project needs goes in that project's Workflow Specifics
- **`repo-settings.sh --check` never writes; `--apply` writes only what drifted.** `plugins/dev-workflow/skills/adopt/scripts/repo-settings.sh --check <owner>/<repo>` is safe to run against any live repo
- **Names are hard-coded** in `scaffold.sh` (marketplace, repo, plugin), the block and ADR templates (links), the skills, and the tests. Search for `bhendo` and `claude-plugins` before renaming anything
