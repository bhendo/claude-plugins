# dev-workflow

An issue-to-PR delivery loop for GitHub repos with one maintainer and their agents, packaged so any repo can opt in.

## The loop

Every change, however small, gets a GitHub issue, a branch in its own worktree, and a passing gate (`make check` by convention). Then a PR that references the issue goes up for review. PRs merge with merge commits only, and `main` takes no direct pushes, agents included. [`docs/merge-policy.md`](docs/merge-policy.md) explains why.

The PR body is the record of a change: it becomes the merge commit's message, so `git log --first-parent main` is the work log and nothing else is kept. `docs/project_notes/` holds only what is true now and can't be read off the code, in `decisions.md` and `key_facts.md`; a change that makes a note wrong fixes it in the same PR.

| Skill | Invoked by | Does |
|---|---|---|
| `/dev-workflow:adopt` | you only | Sets a repo up, or refreshes one: managed CLAUDE.md block, `.claude/settings.json`, `docs/project_notes/`, and GitHub merge settings plus the `Protect main` ruleset |
| `/dev-workflow:deliver` | you or Claude | Runs one change through the loop, or resumes one in flight |

## Adopting a repo

Add the `bhendo` marketplace once per machine, then install the plugin in the repo:

```sh
claude plugin marketplace add bhendo/claude-plugins
claude plugin install dev-workflow@bhendo --scope project
```

Start a session there and run `/dev-workflow:adopt`. It surveys the repo, shows a plan, and asks before changing GitHub settings. For an existing repo, the adoption itself goes through an issue and a PR.

Adoption commits `.claude/settings.json` with the marketplace and `enabledPlugins`, so the plugin is on only in repos that adopt it. On a new machine, a clone still needs both lines above: project settings that declare the marketplace and enable the plugin neither add the one nor install the other. Without the marketplace, the install fails with `Plugin "dev-workflow" not found in marketplace "bhendo"`.

## What lives where

- **In the plugin:** the skills, the merge policy, the scripts, and the CLAUDE.md block template
- **In each repo:** a copy of the CLAUDE.md block between `<!-- dev-workflow:begin -->` and `<!-- dev-workflow:end -->` markers, followed by the repo's own `## Workflow Specifics` (its gate, its reason for the merge policy, worktree and build caveats). The block is copied rather than referenced because cloud sessions don't load plugins from a repo's marketplaces, so the rules have to be in CLAUDE.md itself. Re-run `/dev-workflow:adopt` to refresh the block after it changes here
