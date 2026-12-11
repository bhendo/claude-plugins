#!/usr/bin/env bash
# Write the files dev-workflow expects into a repo. Safe to re-run: it adds
# what is missing, rewrites only the managed CLAUDE.md block, and prints each
# change it makes.
#
# usage: scaffold.sh [REPO_ROOT]
set -euo pipefail

MARKETPLACE=bhendo
MARKETPLACE_REPO=bhendo/claude-plugins
PLUGIN=dev-workflow
BEGIN='<!-- dev-workflow:begin'
END='<!-- dev-workflow:end'
GITIGNORE=(.claude/worktrees .claude/settings.local.json CLAUDE.local.md)
# What an earlier dev-workflow used and this one doesn't: the work log, the bug
# log, and a project copy of the polish-branch skill.
RETIRED=(docs/project_notes/issues.md docs/project_notes/bugs.md .claude/skills/polish-branch)

skill_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
plugin_root=$(cd "$skill_dir/../.." && pwd)
templates=$skill_dir/templates

die() { echo "scaffold: $*" >&2; exit 1; }
changes=0
did() { printf '  %s\n' "$*"; changes=$((changes + 1)); }
note() { printf '  note: %s\n' "$*"; }

# Appends stdin to FILE, one blank line after any text already there.
append() {
  local file=$1 lead=''
  if [[ -s $file ]]; then
    lead=$'\n'
    [[ -z $(tail -c1 "$file") ]] || lead=$'\n\n'
  fi
  printf '%s' "$lead" >>"$file"
  cat >>"$file"
}

command -v jq >/dev/null || die "jq is required"
root=$(cd "${1:-.}" && git rev-parse --show-toplevel) || die "not a git repo: ${1:-.}"
cd "$root"
echo "$root"

# Project settings: register the marketplace and enable the plugin here only.
# enabledPlugins comes first because Claude Code writes the keys in that order:
# written the other way round, `claude plugin install` rewrites the file.
settings=.claude/settings.json
want=$(jq -n --arg m "$MARKETPLACE" --arg r "$MARKETPLACE_REPO" --arg p "$PLUGIN@$MARKETPLACE" '{
  enabledPlugins: {($p): true},
  extraKnownMarketplaces: {($m): {source: {source: "github", repo: $r}, autoUpdate: true}}
}')
if [[ -f $settings ]]; then
  merged=$(jq --argjson want "$want" '. * $want' "$settings") || die "$settings is not valid JSON"
  if [[ $merged != "$(jq . "$settings")" ]]; then
    printf '%s\n' "$merged" >"$settings"
    did "updated $settings"
  fi
else
  mkdir -p .claude
  printf '%s\n' "$want" >"$settings"
  did "created $settings"
fi

# .gitignore: worktrees and personal Claude files stay out of git.
missing=()
for line in "${GITIGNORE[@]}"; do
  if ! grep -qxF -e "$line" -e "$line/" -e "/$line" .gitignore 2>/dev/null; then
    missing+=("$line")
  fi
done
if ((${#missing[@]})); then
  printf '%s\n' '# Claude Code' "${missing[@]}" | append .gitignore
  did "added ${missing[*]} to .gitignore"
fi

# Project notes: create whichever files are missing; never touch existing ones.
mkdir -p docs/project_notes
for template in "$templates"/project_notes/*.md; do
  dest=docs/project_notes/$(basename "$template")
  if [[ ! -e $dest ]]; then
    cp "$template" "$dest"
    did "created $dest"
  fi
done

# CLAUDE.md: replace the managed block in place, or append it.
block=$templates/claude-md-block.md
if [[ ! -f CLAUDE.md ]]; then
  printf '# %s\n' "$(basename "$root")" >CLAUDE.md
  did "created CLAUDE.md"
fi
begin_lines=$(grep -n -F -- "$BEGIN" CLAUDE.md | cut -d: -f1 || true)
end_lines=$(grep -n -F -- "$END" CLAUDE.md | cut -d: -f1 || true)
if [[ -z $begin_lines && -z $end_lines ]]; then
  append CLAUDE.md <"$block"
  did "appended the dev-workflow block to CLAUDE.md (move it into place)"
elif [[ $begin_lines =~ ^[0-9]+$ && $end_lines =~ ^[0-9]+$ ]] && ((begin_lines < end_lines)); then
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  awk -v block="$block" -v b="$begin_lines" -v e="$end_lines" '
    NR == b { while ((getline line < block) > 0) print line; next }
    NR > b && NR <= e { next }
    { print }' CLAUDE.md >"$tmp"
  if ! cmp -s "$tmp" CLAUDE.md; then
    cat "$tmp" >CLAUDE.md
    did "refreshed the dev-workflow block in CLAUDE.md"
  fi
else
  die "CLAUDE.md needs exactly one begin marker before one end marker; fix them by hand"
fi

# Project copies of the plugin's skills would show up twice.
for dir in "$plugin_root"/skills/*/; do
  name=$(basename "$dir")
  if [[ -d .claude/skills/$name ]]; then
    if diff -rq ".claude/skills/$name" "$dir" >/dev/null; then
      note ".claude/skills/$name is identical to the plugin's $PLUGIN:$name"
    else
      note ".claude/skills/$name differs from the plugin's $PLUGIN:$name"
    fi
  fi
done

# Removing these is the maintainer's call: only say they're there.
for path in "${RETIRED[@]}"; do
  if [[ -e $path ]]; then
    note "$path is no longer part of dev-workflow"
  fi
done

if ((changes == 0)); then
  echo "  nothing to change"
fi
