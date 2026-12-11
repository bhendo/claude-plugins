# Merge policy

Every repo that follows dev-workflow lands changes on `main` the same way. `/dev-workflow:adopt` applies the GitHub side with `skills/adopt/scripts/repo-settings.sh --apply`; `--check` reports a repo's drift without changing anything.

A repo that adopts the policy states its own reason in one bullet of its CLAUDE.md's Workflow Specifics and links here for the rest.

## Rules

- **Merge commits only.** The repo allows no squash or rebase merges. A merge commit takes the PR title as its subject and the PR body as its message, and GitHub deletes the head branch on merge
- **Ruleset `Protect main`** on the default branch, with no bypass actors: a change needs a pull request merged with a merge commit, and force pushes and deletion are blocked. No approving review is required, since each repo has one maintainer
- **Linear branches.** Rebase a branch onto `origin/main` and push it with `--force-with-lease`; never merge `main` into a branch, so each PR is one short loop off a straight first-parent line

## Why

- **Rebase and squash merges rewrite SHAs.** GitHub's "Rebase and merge" rewrites every commit (new committer date, so a new SHA) even when the branch could fast-forward, and a squash replaces the commits outright. Git then can't tell a merged branch was merged: `git branch -d` and worktree removal warn about unmerged commits, so stale branches and worktrees pile up, and `git cherry` can't match a squashed commit to its branch's commits
- **The PR body is the only record of a change.** This workflow keeps no work log, and a PR can carry several commits. The merge commit marks where the PR begins and ends on `main` and takes the PR body as its message. Rebased onto `main`, nothing marks where one PR ended and the next began, and the body is in no commit
- **The rule has to bind agents too.** GitHub's web UI has no fast-forward merge, so landing a branch without a merge commit means pushing it to `main`, and a ruleset requiring PRs would then need a bypass for the maintainer. Agents push with the maintainer's credentials, so that bypass would stop nothing, and a commit could reach `main` without a PR

## Consequences

- `main` holds the same commits as the PR branch, so `git branch -d`, `git branch --merged` and worktree removal treat merged branches as merged
- `git log --first-parent main` lists one commit per PR, `git revert -m1 <merge>` undoes a whole PR, and `git bisect --first-parent` visits only states that were the tip of `main`
- Costs: one extra commit per PR; plain `git log` interleaves branch commits by date, and GitHub's commit list for `main` shows them flat
- The merged result isn't tested before it lands when `main` moved after the PR's last CI run. A CI run on pushes to `main` catches it afterwards, so each repo should have one
- Nothing reaches `main` without a PR, project notes and agent work included. Loosening that means editing the ruleset, not adding a bypass

## GitHub plan constraint

GitHub's free plan refuses rulesets and branch protection on private repos (HTTP 403). Such a repo goes public, moves to a paid plan, or relies on convention alone, which agents pushing with the maintainer's credentials won't reliably keep. Going public also makes standard GitHub Actions runners free, which matters most for macOS jobs, billed at a premium on private repos. A public repo commits no secrets and no private notes.
