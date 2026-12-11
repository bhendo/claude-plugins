---
name: adopt
description: Set a repo up to follow the dev-workflow delivery loop, or bring an adopted repo up to date. Writes the managed CLAUDE.md block, project settings and project notes, and checks or applies the GitHub merge policy.
disable-model-invocation: true
argument-hint: "[repo path, default: the current repo]"
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/scaffold.sh *), Bash(${CLAUDE_SKILL_DIR}/scripts/repo-settings.sh --check *)
---

# Adopt dev-workflow

Bring the repo at $ARGUMENTS (default: the current repo) onto the dev-workflow loop. Every step is safe to repeat: re-running on an adopted repo refreshes the managed CLAUDE.md block and reports drift in the GitHub settings.

What an adopted repo has:

- **CLAUDE.md**: the managed block (`${CLAUDE_SKILL_DIR}/templates/claude-md-block.md`) with the generic rules, followed by a `## Workflow Specifics` section that the project owns: its gate, its reason for the merge policy, and its caveats
- **.claude/settings.json**: the `bhendo` marketplace and `dev-workflow@bhendo` enabled, so the plugin is on in this repo only
- **docs/project_notes/**: decisions and key facts, both kept true of the project as it is. There is no work log: the PR body is the record
- **GitHub**: merge commits only, head branches deleted on merge, and the `Protect main` ruleset. `${CLAUDE_PLUGIN_ROOT}/docs/merge-policy.md` explains why

## 1. Survey (read-only)

Gather these, then show the user a short plan before changing anything:

- The repo root (`git rev-parse --show-toplevel`), whether `main` has commits, and `git status`. A dirty tree: stop and ask
- `${CLAUDE_SKILL_DIR}/scripts/repo-settings.sh --check <root>`: the GitHub repo, its visibility, and its drift from the merge policy. With no GitHub remote, say so; the GitHub step waits until there is one
- **The gate.** By convention it's `make check`. Without a Makefile `check` target, find what the project runs (CI workflow, package.json scripts) and propose adding the target, or ask
- **CLAUDE.md.** Is the managed block there yet? Which existing sections it replaces (delivery loop, git workflow, branch naming, plans, project-memory protocols), and which lines inside them are project-specific and must move to Workflow Specifics
- **`.claude/skills/`**: copies of the plugin's skills (`deliver`, `adopt`), and a `polish-branch` left from an earlier version
- **`docs/project_notes/`**: does it exist, and does it still have `issues.md` or `bugs.md` from an earlier version?

## 2. Branch

Adopting is a change like any other:

- **`main` has commits:** run it through the loop in `/dev-workflow:deliver`: file the issue ("Adopt the dev-workflow plugin"), work on `chore/<n>-adopt-dev-workflow` in a worktree, and do steps 3 to 5 there
- **New repo, no commits yet:** do steps 3 to 5 on `main`, make the initial commit, and push it before step 6. Once the ruleset is on, `main` takes no direct pushes

## 3. Scaffold

Run `${CLAUDE_SKILL_DIR}/scripts/scaffold.sh <root>`. It prints each change and:

- merges the marketplace and `enabledPlugins` entries into `.claude/settings.json`
- adds `.claude/worktrees`, `.claude/settings.local.json` and `CLAUDE.local.md` to `.gitignore`
- creates whichever of `docs/project_notes/decisions.md` and `key_facts.md` are missing, from templates
- replaces the managed block in CLAUDE.md between its markers, or appends it (creating CLAUDE.md if needed)
- notes project skills that share a name with a plugin skill, and what an earlier version left: `docs/project_notes/issues.md`, `bugs.md`, and a `polish-branch` skill

If the project's formatter covers JSON or Markdown, run it on the touched files.

## 4. CLAUDE.md

When the block is new, the script only appended it. Finish by hand:

- Move the block to where the old workflow sections were, ahead of closing sections such as License
- Delete what the block now covers. Keep anything project-specific, rewritten as bullets in a `## Workflow Specifics` section right after the end marker. Always state the gate first (``- **Gate:** `make check` ``), then the merge policy: one bullet with this project's own reason for it and what shaped it (e.g. the repo went public because the free plan refuses rulesets on private repos), linking `https://github.com/bhendo/claude-plugins/blob/main/plugins/dev-workflow/docs/merge-policy.md` for the rest. A repo with an ADR about the merge policy keeps it and points the bullet there. Then whatever applies: worktree setup or build caveats, test status, where logs go when debugging, repo constraints (public repo: no secrets or private notes)
- Repoint references to sections you removed (e.g. "see Project Memory System")
- Leave the rest of CLAUDE.md alone

Show the user the CLAUDE.md diff.

## 5. Skill copies and earlier notes

- **Project skill copies:** diff each against `${CLAUDE_PLUGIN_ROOT}/skills/<name>`. Identical, or an older copy with nothing project-specific: `git rm -r` it, since it would show up next to the plugin's. With project-specific changes: ask. A `polish-branch` the scaffold noted has no plugin skill to match any more, and the loop no longer calls it: ask whether it goes
- **`issues.md` and `bugs.md`**, where the scaffold noted them: the plugin no longer keeps a work log or a bug log, because the PR body is the merge commit's message and both files went stale. Ask before removing them. With the user's OK, move each bug lesson that is still true and can't be read off the code into `key_facts.md`, then `git rm` both; their text stays in git
- **Notes that are no longer true:** list the ADRs a later ADR replaced and the design docs in `docs/plans/` for a design that's gone. Offer to mark those ADRs `superseded by ADR-NNN` in their headings and delete those docs, here or in a change of its own

## 6. GitHub settings

Repo settings change outside the repo, so show the `--check` output and get the user's OK first. Then run `${CLAUDE_SKILL_DIR}/scripts/repo-settings.sh --apply <root>`. It changes only what drifted, then checks again.

GitHub's free plan refuses rulesets on private repos (HTTP 403). Never change a repo's visibility yourself. Give the user the options (make it public, a paid plan, or convention alone) and record their choice in the merge-policy bullet in Workflow Specifics.

## 7. Finish

- Existing repo: finish the loop from `/dev-workflow:deliver` (project notes, simplify, gate, PR)
- Report what changed in the repo, what changed on GitHub, and anything left for the user. Remind them the plugin loads in this repo only once it's installed on each machine, in two steps. The settings declare the marketplace but don't add it, and the install fails with "not found in marketplace" until it's added:
  - once per machine: `claude plugin marketplace add bhendo/claude-plugins`
  - once per repo on each machine: `claude plugin install dev-workflow@bhendo --scope project`
- Cloud sessions don't load the plugin; the CLAUDE.md block carries the rules there
