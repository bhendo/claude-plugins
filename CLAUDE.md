# claude-plugins

A Claude Code plugin marketplace, `bhendo` (`.claude-plugin/marketplace.json`). Each plugin lives in `plugins/<name>/` and has an entry in the marketplace file. See README.md for the list.

Repos that use a plugin reference it as `<plugin>@bhendo`, from the GitHub repo `bhendo/claude-plugins`, in their committed `.claude/settings.json`. That pair is the stable identifier: the marketplace name and this repo's name never change. A plugin can move to its own repo by pointing its marketplace entry's `source` there, and no repo that uses it has to change.

## Layout

```
.claude-plugin/marketplace.json       # marketplace "bhendo"; one entry per plugin
plugins/dev-workflow/
  .claude-plugin/plugin.json          # no "version" (see below)
  README.md                           # what the plugin does and how to adopt it
  docs/merge-policy.md                # the policy adopted repos link to from Workflow Specifics
  skills/adopt/                       # /dev-workflow:adopt (user-only)
    scripts/scaffold.sh               # repo files: settings, .gitignore, notes, CLAUDE.md block
    scripts/repo-settings.sh          # GitHub merge settings + ruleset: --check / --apply
    templates/claude-md-block.md      # the managed block copied into each repo's CLAUDE.md
    templates/project_notes/          # decisions.md and key_facts.md
  skills/deliver/                     # the loop for one change
  tests/                              # scaffold.sh on throwaway repos; repo-settings.sh on a fake gh
plugins/copy-as-html/
  skills/copy-as-html/                # put formatted content on the macOS clipboard as HTML
    scripts/copy-html.sh              # osascript (JXA) write of public.html + plain text
  tests/                              # copy-html.sh on a private named pasteboard, never the clipboard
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
- **Names are hard-coded** in `scaffold.sh` (marketplace, repo, plugin), the block template (links), the skills, and the tests. Search for `bhendo` and `claude-plugins` before renaming anything

<!-- dev-workflow:begin. /dev-workflow:adopt rewrites this block from the plugin, so change it there (github.com/bhendo/claude-plugins, plugins/dev-workflow). This project's own rules go in "Workflow Specifics" after the block. -->

## Delivery Workflow

This repo follows the [dev-workflow](https://github.com/bhendo/claude-plugins/tree/main/plugins/dev-workflow) delivery loop. Where the plugin is installed, `/dev-workflow:deliver` runs it; the rules below hold either way.

- Every change, however small, goes through the loop: file a GitHub issue (`gh issue create`), branch from `origin/main` in a worktree, implement with regression tests, bring the project notes up to date, simplify what changed (`/simplify`), pass the gate (see Workflow Specifics), open a PR that references the issue, and wait for review. Never merge a PR yourself
- Never commit to `main`. PRs merge with a merge commit, the only method the repo allows; the PR title becomes the commit's subject and the PR body its message. The `Protect main` ruleset rejects every direct push, with no bypass, so all changes, project notes included, go through a PR
- The PR body is the record of the change, and the only one: what changed and why, what was decided or left out, and how it was tested. There is no work log to keep beside it
- Branch names: `<type>/<issue-number>-<short-description>`, where type is `feature`, `bug`, `chore`, `refactor`, `docs`, etc. (e.g. `feature/42-add-dark-mode`, `bug/15-fix-save-crash`)
- One worktree per task: `claude -w <name>` (or EnterWorktree) checks out `origin/main` in `.claude/worktrees/<name>` on a `worktree-<name>` branch. Rename it to the convention with `git branch -m`
- Keep a branch current by rebasing onto `origin/main` and pushing with `--force-with-lease`; never merge `main` into a branch. `git log --first-parent main` then reads one commit per PR, and merged branches stay ancestors of `main`, so `git branch -d` and worktree removal see them as merged
- Commit subjects: `<type>: <what changed> (#<issue>)` with `feat`, `fix`, `test`, `refactor`, `docs` or `chore`
- Design docs live in `docs/plans/` and are committed. Implementation plans are working documents: never commit them

## Project Memory

`docs/project_notes/` holds what a session can't read off the code, so the next one doesn't relearn it:

- **decisions.md**: ADRs with context and trade-offs. Check it before proposing an architectural change; if a proposal conflicts with an ADR, say so and why the decision should change
- **key_facts.md**: configuration, internals and gotchas. Check it when debugging, and add what took effort to find out, including the lesson of a bug you fixed
- **The notes say what is true now.** When a change makes one wrong, fix it in the same PR: correct or delete the fact, mark a replaced ADR `superseded by ADR-NNN` in its heading, and delete a design doc in `docs/plans/` whose design is gone. Past work is in `git log --first-parent main` and the issues, not in the notes

When debugging, instrument with logging before attempting a fix, and confirm the fix is actually running.

<!-- dev-workflow:end -->

## Workflow Specifics

- **Gate:** `make check`. It validates the marketplace and every plugin, shellchecks every script, and runs every plugin's tests. It needs `claude`, `jq` and `shellcheck` on the PATH; the tests stub `gh`, so they never touch GitHub
- **Merge policy:** ADR-001 records why this repo merges with merge commits and protects `main`; the plugin's [merge policy](plugins/dev-workflow/docs/merge-policy.md) has the rest
- **Every merge to `main` is a release.** No plugin has a `version` and adopted repos set `autoUpdate`, so a merged PR reaches every repo that uses the plugin on its next update. Try a change in a session with `claude --plugin-dir plugins/<name>` before opening the PR
- **This repo adopts its own plugin.** `.claude/settings.json` enables the installed `dev-workflow@bhendo`, and `--plugin-dir` loads the working copy in its place. After changing `templates/claude-md-block.md`, re-run `/dev-workflow:adopt` here so the block above stays in step
- **Public repo.** Anyone who adds the marketplace can read it: no secrets, private notes, or details of the repos that use these plugins
