#!/usr/bin/env bash
# Runs scaffold.sh against throwaway repos: first run, re-run, a hand-edited
# block, broken markers, and an empty repo.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
scaffold=$here/skills/adopt/scripts/scaffold.sh
block=$here/skills/adopt/templates/claude-md-block.md
plugin_skill=$here/skills/deliver

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# shellcheck disable=SC2016 # literal backticks
gate_line='- **Gate:** `make check`'

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }
tree_sum() { (cd "$1" && find . -path ./.git -prune -o -type f -print0 | sort -z | xargs -0 shasum | shasum); }
new_repo() { mkdir -p "$work/$1" && git -C "$work/$1" init -q && echo "$work/$1"; }
# Prints the lines from the begin marker through the end marker.
managed_block() { sed -n '/^<!-- dev-workflow:begin/,/^<!-- dev-workflow:end/p' "$1"; }

# An existing repo: CLAUDE.md, a .gitignore without a final newline, settings
# with other keys, and a project copy of a plugin skill.
repo=$(new_repo existing)
printf '# Proj\n\n## License\n\nMIT.\n' >"$repo/CLAUDE.md"
printf 'node_modules\n.claude/worktrees/' >"$repo/.gitignore"
mkdir -p "$repo/.claude/skills"
printf '{\n    "permissions": {"allow": ["Bash(make check)"]}\n}\n' >"$repo/.claude/settings.json"
cp -R "$plugin_skill" "$repo/.claude/skills/"

out=$("$scaffold" "$repo")
jq -e '.permissions.allow == ["Bash(make check)"]' "$repo/.claude/settings.json" >/dev/null ||
  fail "settings.json lost its existing keys"
jq -e '.enabledPlugins["dev-workflow@bhendo"] == true
  and .extraKnownMarketplaces.bhendo.source == {source: "github", repo: "bhendo/claude-plugins"}' \
  "$repo/.claude/settings.json" >/dev/null || fail "settings.json lacks the marketplace or plugin"
pass "settings merged"

for line in .claude/settings.local.json CLAUDE.local.md; do
  [[ $(grep -cxF "$line" "$repo/.gitignore") == 1 ]] || fail ".gitignore should list $line once"
done
grep -qxF '.claude/worktrees' "$repo/.gitignore" && fail ".gitignore re-added .claude/worktrees despite .claude/worktrees/"
grep -qxF 'node_modules' "$repo/.gitignore" || fail ".gitignore lost its last line"
pass ".gitignore entries added once"

# No work log or bug log: the PR body is the record of a change.
[[ $(ls "$repo/docs/project_notes") == $'decisions.md\nkey_facts.md' ]] ||
  fail "expected only decisions.md and key_facts.md: $(ls "$repo/docs/project_notes")"
grep -q 'no longer part of dev-workflow' <<<"$out" && fail "noted retired files in a repo that has none"
pass "project notes created"

[[ $(grep -c '^<!-- dev-workflow:begin' "$repo/CLAUDE.md") == 1 ]] || fail "expected one begin marker"
diff <(managed_block "$repo/CLAUDE.md") "$block" >/dev/null || fail "appended block differs from the template"
grep -q 'identical to the plugin' <<<"$out" || fail "did not note the identical skill copy"
pass "block appended, skill copy noted"

# A repo adopted under an earlier version still has the work log, the bug log
# and its own polish-branch skill. A re-run names them and leaves them alone.
retired=(docs/project_notes/issues.md docs/project_notes/bugs.md .claude/skills/polish-branch)
printf '# Issues / Work Log\n' >"$repo/${retired[0]}"
printf '# Bug Log\n' >"$repo/${retired[1]}"
mkdir "$repo/${retired[2]}" && printf '# Polish Branch\n' >"$repo/${retired[2]}/SKILL.md"

before=$(tree_sum "$repo")
out=$("$scaffold" "$repo")
grep -q 'nothing to change' <<<"$out" || fail "re-run reported changes: $out"
[[ $(tree_sum "$repo") == "$before" ]] || fail "re-run changed files"
pass "re-run changes nothing"
for path in "${retired[@]}"; do
  grep -qF "note: $path is no longer part of dev-workflow" <<<"$out" || fail "did not note the retired $path: $out"
done
pass "retired files noted and left alone"

# A hand edit inside the block is replaced; text after the block survives.
printf '\n## Workflow Specifics\n\n%s\n' "$gate_line" >>"$repo/CLAUDE.md"
sed -i '' 's/^## Delivery Workflow$/## Delivery Workflow (edited)/' "$repo/CLAUDE.md"
out=$("$scaffold" "$repo")
grep -q 'refreshed the dev-workflow block' <<<"$out" || fail "did not refresh an edited block"
diff <(managed_block "$repo/CLAUDE.md") "$block" >/dev/null || fail "refreshed block differs from the template"
grep -qF -- "$gate_line" "$repo/CLAUDE.md" || fail "lost the text after the block"
grep -q '^## License' "$repo/CLAUDE.md" || fail "lost the text before the block"
pass "edited block refreshed, surrounding text kept"

# Markers out of order: refuse and leave CLAUDE.md alone.
repo=$(new_repo broken)
printf '# Broken\n<!-- dev-workflow:end -->\n<!-- dev-workflow:begin -->\nkeep me\n' >"$repo/CLAUDE.md"
before=$(shasum "$repo/CLAUDE.md")
if "$scaffold" "$repo" >/dev/null 2>&1; then fail "accepted markers out of order"; fi
[[ $(shasum "$repo/CLAUDE.md") == "$before" ]] || fail "changed CLAUDE.md despite bad markers"
pass "markers out of order refused"

# An empty repo gets everything.
repo=$(new_repo empty)
"$scaffold" "$repo" >/dev/null
for f in CLAUDE.md .gitignore .claude/settings.json docs/project_notes/key_facts.md; do
  [[ -f $repo/$f ]] || fail "empty repo: missing $f"
done
[[ $(head -1 "$repo/CLAUDE.md") == '# empty' ]] || fail "empty repo: CLAUDE.md title"
# Claude Code's own order, so `claude plugin install` leaves the file as it is.
[[ $(jq -c keys_unsorted "$repo/.claude/settings.json") == '["enabledPlugins","extraKnownMarketplaces"]' ]] ||
  fail "empty repo: settings keys in the wrong order: $(jq -c keys_unsorted "$repo/.claude/settings.json")"
pass "empty repo scaffolded"
