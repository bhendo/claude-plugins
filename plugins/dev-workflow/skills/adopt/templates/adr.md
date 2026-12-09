### ADR-NNN: Merge pull requests with merge commits; main only changes through PRs (YYYY-MM-DD)

**Context:**

- <Why this project adopts the dev-workflow loop now: what went wrong without it, or what it gains>
- <Constraints that shaped it, e.g. the repo was private on the free plan, which refuses rulesets>

**Decision:**

- Every change follows the [dev-workflow](https://github.com/bhendo/claude-plugins/tree/main/plugins/dev-workflow) delivery loop: issue, worktree branch, gate, polish, work-log entry, PR
- Merge commits are the only merge method in the repo settings. A merge commit takes the PR title as its subject and the PR body as its message; GitHub deletes the head branch on merge
- Ruleset `Protect main` on the default branch, with no bypass actors: a change needs a pull request merged with a merge commit, and force pushes and deletion are blocked. No approving review is required, since there is one maintainer
- Branches stay linear: rebase onto `origin/main`, never merge `main` into them

The plugin's [merge policy](https://github.com/bhendo/claude-plugins/blob/main/plugins/dev-workflow/docs/merge-policy.md) gives the full rationale.

**Consequences:**

- `main` holds the same commits as the PR branch, so `git branch -d` and worktree removal treat merged branches as merged, and `git log --first-parent main` lists one commit per PR
- Nothing reaches `main` without a PR, project-notes logs and agent work included. Loosening that means editing the ruleset, not adding a bypass
- <Project-specific consequences, e.g. the repo is public, so nothing private is committed; CI needs a run on pushes to `main`>
