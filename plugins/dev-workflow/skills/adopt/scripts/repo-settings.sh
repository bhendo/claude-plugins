#!/usr/bin/env bash
# Check or apply dev-workflow's merge policy on a repo's GitHub settings:
# merge commits only (PR title and body as the message), head branches
# deleted on merge, and the "Protect main" ruleset (docs/merge-policy.md).
#
# usage: repo-settings.sh [--check | --apply] [REPO_ROOT | OWNER/REPO]
#   --check  report drift and exit 1 if there is any (the default)
#   --apply  fix only what drifted, then check once GitHub shows the change
set -euo pipefail

RULESET='Protect main'
WANT_REPO='{
  "allow_merge_commit": true,
  "allow_squash_merge": false,
  "allow_rebase_merge": false,
  "merge_commit_title": "PR_TITLE",
  "merge_commit_message": "PR_BODY",
  "delete_branch_on_merge": true
}'
WANT_RULESET=$(jq -n --arg name "$RULESET" '{
  name: $name,
  target: "branch",
  enforcement: "active",
  bypass_actors: [],
  conditions: {ref_name: {include: ["~DEFAULT_BRANCH"], exclude: []}},
  rules: [
    {type: "deletion"},
    {type: "non_fast_forward"},
    {type: "pull_request", parameters: {
      allowed_merge_methods: ["merge"],
      required_approving_review_count: 0,
      dismiss_stale_reviews_on_push: false,
      require_code_owner_review: false,
      require_last_push_approval: false,
      required_review_thread_resolution: false
    }}
  ]
}')

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "repo-settings: $*" >&2; exit 2; }

mode=check
target=
for arg in "$@"; do
  case $arg in
    --check) mode=check ;;
    --apply) mode=apply ;;
    -h | --help) usage; exit 0 ;;
    -*) usage >&2; exit 2 ;;
    *) target=$arg ;;
  esac
done

command -v gh >/dev/null || die "gh is required"
command -v jq >/dev/null || die "jq is required"

# A directory is a checkout whose GitHub remote gh resolves; anything else is OWNER/REPO.
if [[ -z $target || -d $target ]]; then
  repo=$(cd "${target:-.}" && gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null) ||
    die "no GitHub repo for ${target:-.}; push it to GitHub first"
else
  repo=$target
fi

# Prints one indented line per merge setting that differs from WANT_REPO.
repo_drift() {
  gh api "repos/$repo" | jq -r --argjson want "$WANT_REPO" '
    . as $have | $want | to_entries[]
    | select($have[.key] != .value)
    | "    \(.key) is \($have[.key] | tojson), want \(.value | tojson)"'
}

# Prints the id of the ruleset named RULESET, or nothing. Fails when GitHub
# refuses rulesets (a private repo on the free plan).
ruleset_id() {
  gh api "repos/$repo/rulesets" --jq ".[] | select(.name == \"$RULESET\") | .id"
}

# Prints one indented line per way the ruleset falls short of the policy. Stricter
# settings, such as required reviews, are not drift.
ruleset_drift() {
  gh api "repos/$repo/rulesets/$1" | jq -r '"    " + (
    def rule($t): first(.rules[]? | select(.type == $t)) // null;
    (if .enforcement != "active" then "enforcement is \(.enforcement), want active" else empty end),
    (if (.bypass_actors // [] | length) > 0 then "has bypass actors, want none" else empty end),
    (if ((.conditions.ref_name.include // []) | index("~DEFAULT_BRANCH")) == null
      then "does not target the default branch" else empty end),
    (if rule("deletion") == null then "allows deleting the branch" else empty end),
    (if rule("non_fast_forward") == null then "allows force pushes" else empty end),
    (rule("pull_request") as $pr
      | if $pr == null then "does not require a pull request"
        elif $pr.parameters.allowed_merge_methods != ["merge"]
        then "allows merge methods \($pr.parameters.allowed_merge_methods | join(", ")), want merge"
        else empty end))'
}

refused_hint() {
  if [[ $(gh api "repos/$repo" --jq .visibility) == private ]]; then
    echo "    GitHub's free plan refuses rulesets on private repos: make the repo public, use a paid plan, or rely on convention"
  fi
}

check() {
  local drift=0 lines id
  echo "$repo ($(gh api "repos/$repo" --jq .visibility))"

  lines=$(repo_drift)
  if [[ -n $lines ]]; then
    drift=1
    echo "  merge settings:"
    echo "$lines"
  else
    echo "  merge settings: ok"
  fi

  if ! id=$(ruleset_id 2>&1); then
    drift=1
    echo "  ruleset \"$RULESET\": can't read rulesets: $id"
    refused_hint
  elif [[ -z $id ]]; then
    drift=1
    echo "  ruleset \"$RULESET\": missing"
  else
    lines=$(ruleset_drift "$id")
    if [[ -n $lines ]]; then
      drift=1
      echo "  ruleset \"$RULESET\":"
      echo "$lines"
    else
      echo "  ruleset \"$RULESET\": ok"
    fi
  fi
  return "$drift"
}

apply() {
  local id wrote=0 tries=${REPO_SETTINGS_TRIES:-5}
  if [[ -n $(repo_drift) ]]; then
    gh api -X PATCH "repos/$repo" --input - <<<"$WANT_REPO" >/dev/null
    echo "updated the merge settings"
    wrote=1
  fi

  id=$(ruleset_id) || { refused_hint >&2; die "can't read rulesets for $repo"; }
  if [[ -z $id ]]; then
    gh api -X POST "repos/$repo/rulesets" --input - <<<"$WANT_RULESET" >/dev/null ||
      { refused_hint >&2; die "GitHub refused the ruleset"; }
    echo "created ruleset \"$RULESET\""
    wrote=1
  elif [[ -n $(ruleset_drift "$id") ]]; then
    gh api -X PUT "repos/$repo/rulesets/$id" --input - <<<"$WANT_RULESET" >/dev/null
    echo "replaced ruleset \"$RULESET\""
    wrote=1
  fi

  # GitHub's API can serve the old values for a few seconds after a write,
  # so give it time to catch up before reporting drift.
  if ((wrote)); then
    while ((--tries > 0)) && ! check >/dev/null; do
      echo "waiting for GitHub to show the change"
      sleep "${REPO_SETTINGS_DELAY:-2}"
    done
  fi
  check
}

"$mode"
