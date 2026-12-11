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
