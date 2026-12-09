# Architectural Decisions

Entry format: `### ADR-NNN: <decision> (YYYY-MM-DD)`, then **Context**, **Decision**, and **Consequences** bullets (add **Alternatives Considered** when there were real ones). Newest first; number each one after the highest.

## Entries

### ADR-001: Merge pull requests with merge commits; main only changes through PRs (2026-12-09)

**Context:**

- This repo is the release channel for its plugins: with no `version` and `autoUpdate` on in adopted repos, a commit on `main` reaches every repo that uses a plugin. Each change should be reviewed in a PR first, the same loop dev-workflow prescribes
- The repo is public, because adopted repos include public ones and anyone who clones them must be able to reach the marketplace. Public repos get rulesets on the free plan

**Decision:**

- Every change follows the [dev-workflow](https://github.com/bhendo/claude-plugins/tree/main/plugins/dev-workflow) delivery loop: issue, worktree branch, gate, polish, work-log entry, PR
- Merge commits are the only merge method in the repo settings. A merge commit takes the PR title as its subject and the PR body as its message; GitHub deletes the head branch on merge
- Ruleset `Protect main` on the default branch, with no bypass actors: a change needs a pull request merged with a merge commit, and force pushes and deletion are blocked. No approving review is required, since there is one maintainer
- Branches stay linear: rebase onto `origin/main`, never merge `main` into them

The plugin's [merge policy](https://github.com/bhendo/claude-plugins/blob/main/plugins/dev-workflow/docs/merge-policy.md) gives the full rationale.

**Consequences:**

- `main` holds the same commits as the PR branch, so `git branch -d` and worktree removal treat merged branches as merged, and `git log --first-parent main` lists one commit per PR
- Nothing reaches `main` without a PR, project-notes logs and agent work included. Loosening that means editing the ruleset, not adding a bypass
- Plugin changes ship when their PR merges, so a PR is tried with `claude --plugin-dir` before it's opened
- The repo is public, so nothing private is committed
