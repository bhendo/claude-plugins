# Architectural Decisions

Entry format: `### ADR-NNN: <decision> (YYYY-MM-DD)`, then **Context**, **Decision**, and **Consequences** bullets (add **Alternatives Considered** when there were real ones). Newest first; number each one after the highest.

When a later ADR replaces one, leave its text and add that to its heading: `(YYYY-MM-DD, superseded by ADR-NNN)`.

## Entries

### ADR-002: Project notes say what is true now; the PR body is the only work log (2026-12-11)

**Context:**

- dev-workflow kept four notes files in each repo. Two were history: `issues.md`, an entry per change, and `bugs.md`, an entry per fixed bug
- Every branch added its `issues.md` entry at the same line, so any two open PRs conflicted with each other whatever they changed
- Each entry was written with the status "PR pending review" and nothing updated it after the merge. In a repo with months of use most entries carried a false status, and the file had grown too long to read in one go
- The entry repeated the PR body, which the merge policy (ADR-001) already puts in the merge commit's message. A `bugs.md` entry repeated the fix's PR body in the same way
- Nothing told a session to correct a note. ADRs for a replaced design stayed unmarked, and design docs for removed code stayed where a search finds them
- `polish-branch` ran `/simplify` after the gate had passed, squashed against a local `main` that could be behind `origin/main`, and stopped for the user twice. Most branches had one or two commits

**Decision:**

- The plugin keeps no work log and no bug log. The PR body is the record of a change, and `git log --first-parent main` is the history
- `docs/project_notes/` has `decisions.md` and `key_facts.md`, and both say what is true now. A change that makes a fact, an ADR or a design doc wrong corrects it, marks it superseded, or deletes it in the same PR. A fixed bug's lasting lesson is a key fact
- `deliver` runs `/simplify` before the gate, and the gate is the last step before the push. Commits are tidied as they are made; `polish-branch` is gone
- The ADR template is gone. A repo gives its reason for the merge policy in one bullet of Workflow Specifics
- `/dev-workflow:adopt` notes an `issues.md` or `bugs.md` left in a repo and asks before removing it

**Alternatives Considered:**

- **One file per log entry** (`issues/<n>-<slug>.md`): ends the conflicts, but keeps a third copy of each change and its stale status
- **`merge=union` on the log files:** a local rebase then resolves itself, but by users' reports GitHub does not apply the attribute to pull requests, so a PR would still show a conflict until someone rebased it
- **Keep `polish-branch` and fix its base:** still a squash step and a stop for approval on branches that seldom need either

**Consequences:**

- Two open PRs conflict in the notes only when both edit the same fact or both add an ADR. A second ADR is renumbered after a rebase
- A reader looks for past work in `git log` and the issues, not in a file. That history can't go stale, but it is searched (`git log --first-parent main --grep`), not skimmed
- The PR body has to carry what the log entry did: what was decided, what was left out, and how it was tested
- The notes stay true only if each change corrects them. No script checks that
- Repos adopted earlier keep their old files and the old block until `/dev-workflow:adopt` runs there again

### ADR-001: Merge pull requests with merge commits; main only changes through PRs (2026-12-09)

**Context:**

- This repo is the release channel for its plugins: with no `version` and `autoUpdate` on in adopted repos, a commit on `main` reaches every repo that uses a plugin. Each change should be reviewed in a PR first, the same loop dev-workflow prescribes
- The repo is public, because adopted repos include public ones and anyone who clones them must be able to reach the marketplace. Public repos get rulesets on the free plan

**Decision:**

- Every change follows the [dev-workflow](https://github.com/bhendo/claude-plugins/tree/main/plugins/dev-workflow) delivery loop: issue, worktree branch, gate, PR
- Merge commits are the only merge method in the repo settings. A merge commit takes the PR title as its subject and the PR body as its message; GitHub deletes the head branch on merge
- Ruleset `Protect main` on the default branch, with no bypass actors: a change needs a pull request merged with a merge commit, and force pushes and deletion are blocked. No approving review is required, since there is one maintainer
- Branches stay linear: rebase onto `origin/main`, never merge `main` into them

The plugin's [merge policy](https://github.com/bhendo/claude-plugins/blob/main/plugins/dev-workflow/docs/merge-policy.md) gives the full rationale.

**Consequences:**

- `main` holds the same commits as the PR branch, so `git branch -d` and worktree removal treat merged branches as merged, and `git log --first-parent main` lists one commit per PR
- Nothing reaches `main` without a PR, project notes and agent work included. Loosening that means editing the ruleset, not adding a bypass
- Plugin changes ship when their PR merges, so a PR is tried with `claude --plugin-dir` before it's opened
- The repo is public, so nothing private is committed
