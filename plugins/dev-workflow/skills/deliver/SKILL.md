---
name: deliver
description: Run one change through the dev-workflow delivery loop (issue, worktree branch, project notes, simplify, gate, PR). Use when starting any change in a repo whose CLAUDE.md has the dev-workflow block, however small (a bug fix, feature, refactor, docs or config change), and to resume a change already in flight.
argument-hint: "[issue number | what to change]"
---

# Deliver

One change, from issue to an open PR waiting for review. The repo's CLAUDE.md holds the rules (the dev-workflow block) and this project's specifics (**Workflow Specifics**: the gate, worktree and build caveats, test status). Read both first; where Workflow Specifics differs from a step here, it wins.

Never push to `main`, and never merge the PR: the user does.

## 0. Find where the change stands

Before starting anything new, check for this change already in flight:

- `git branch --show-current` and `git worktree list`: on a `<type>/<n>-…` branch in `.claude/worktrees/`, resume at the first step not yet done
- `gh pr list --head <branch>`: a PR already open means only review fixes remain (step 8)

## 1. Issue

With an issue number in $ARGUMENTS, read it: `gh issue view <n>`. Otherwise check for a duplicate (`gh issue list --search "<keywords>"`), then file one: a title that names the outcome, and a body with the problem and what done looks like. Tell the user the number and URL.

## 2. Worktree branch

Unless already in this change's worktree:

1. `git fetch origin`
2. Enter a worktree (EnterWorktree, or `claude -w <name>` from a shell). It checks out `origin/main` in `.claude/worktrees/<name>` on `worktree-<name>`
3. Rename the branch to the convention: `git branch -m <type>/<n>-<short-description>`
4. Do the first-run setup Workflow Specifics lists for a new worktree, if any

## 3. Design, when the change has real choices

Check `docs/project_notes/decisions.md` for ADRs the change touches. A change with real design choices gets a design doc, `docs/plans/YYYY-MM-DD-<topic>-design.md`, committed with the change. Implementation plans stay out of git.

## 4. Implement

- Search `docs/project_notes/key_facts.md` for the area first. For earlier work on it, search the history: `git log --first-parent main --grep '<keyword>'` reads the PR bodies
- A bug fix comes with a regression test that fails without the fix; a feature comes with tests of its behavior. Where Workflow Specifics says the project has no tests yet, record what you checked by hand instead
- Commit in logical steps: `<type>: <what changed> (#<n>)`. Fold a correction into the commit it corrects (`git commit --amend`, or `git commit --fixup <sha>` and `git rebase --autosquash origin/main`), so the branch reads as its steps and needs no squash at the end

## 5. Project notes

`docs/project_notes/` says what is true of the project now, so a change touches it only when it changes that. Commit a note with the change it belongs to:

- **key_facts.md**: add what took effort to find out, under its area's heading. For a fixed bug that's the lesson that stops the next one, not the story of this one
- **decisions.md**: a decision with trade-offs gets a new ADR, numbered after the highest
- **What the change made wrong**: correct or delete the fact, add `superseded by ADR-NNN` to the heading of an ADR the change replaces, and delete design docs in `docs/plans/` for a design that's gone. Git keeps what you delete

There is no work log to write. The PR body is the record (step 8).

## 6. Simplify and gate

1. Run `/simplify` over the branch's changes and commit what it fixes
2. Run the gate from Workflow Specifics (`make check` by convention) and fix until it passes. Never skip or weaken a check to get through. If a check itself is wrong, fix it in its own commit and say why

The gate comes last: change anything after it passes, and it runs again.

## 7. Push

1. `git fetch origin && git rebase origin/main`. If `main` moved, run the gate again, and if `main` gained an ADR, renumber yours after it
2. Push: `git push -u origin <branch>` the first time, `git push --force-with-lease` after any rewrite

## 8. Pull request

`gh pr create --title "<type>: <what changed> (#<n>)"`. The title becomes the merge commit's subject and the body its message, and nothing else logs the change, so write both for `git log`: what changed and why, what was decided or left out, `Closes #<n>`, and how it was tested.

Then stop. Report the PR URL; the PR waits for review. Review fixes go on the same branch: commit, pass the gate, push (`--force-with-lease` after a rebase).

## After the merge

The merge commit keeps the branch's own commits, so git sees the branch as merged: `git worktree remove .claude/worktrees/<name>` and `git branch -d <branch>` work without forcing. Follow Workflow Specifics if it says anything about cleaning up builds.
