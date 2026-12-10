#!/usr/bin/env bash
# Runs repo-settings.sh against a fake gh that serves fixture JSON and applies
# writes to it, so --apply is tested without touching GitHub.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script=$here/skills/adopt/scripts/repo-settings.sh

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat >"$work/bin/gh" <<'EOF'
#!/usr/bin/env bash
# Fake `gh api` for repo o/r, ruleset id 7. Reads and writes $FIX/*.json and
# logs each write to $FIX/calls. $FIX/refuse makes rulesets answer HTTP 403.
# $FIX/lag holds N: the next N reads of the repo after a PATCH return the old
# settings, as GitHub's API can for a few seconds.
set -euo pipefail
[[ $1 == api ]] || { echo "fake gh: unsupported: $*" >&2; exit 1; }
shift
method=GET path='' filter=.
while (($#)); do
  case $1 in
    -X) method=$2; shift 2 ;;
    --jq) filter=$2; shift 2 ;;
    --input) shift 2 ;;
    *) path=$1; shift ;;
  esac
done
if [[ $path == repos/o/r/rulesets* && -f $FIX/refuse ]]; then
  echo "gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)" >&2
  exit 1
fi
case $method:$path in
  GET:repos/o/r)
    file=repo
    stale=$(cat "$FIX/stale" 2>/dev/null || echo 0)
    if ((stale > 0)); then
      echo $((stale - 1)) >"$FIX/stale"
      file=repo.old
    fi ;;
  GET:repos/o/r/rulesets) file=rulesets ;;
  GET:repos/o/r/rulesets/7) file=ruleset ;;
  PATCH:repos/o/r)
    cp "$FIX/repo.json" "$FIX/repo.old.json"
    if [[ -f $FIX/lag ]]; then cp "$FIX/lag" "$FIX/stale"; fi
    jq -s '.[0] * .[1]' "$FIX/repo.json" - >"$FIX/next" && mv "$FIX/next" "$FIX/repo.json" ;;
  POST:repos/o/r/rulesets)
    jq '. + {id: 7}' >"$FIX/ruleset.json"
    jq '[{id, name}]' "$FIX/ruleset.json" >"$FIX/rulesets.json" ;;
  PUT:repos/o/r/rulesets/7)
    jq '. + {id: 7}' >"$FIX/ruleset.json" ;;
  *) echo "fake gh: unexpected $method $path" >&2; exit 1 ;;
esac
if [[ $method != GET ]]; then
  echo "$method $path" >>"$FIX/calls"
  exit 0
fi
jq -r "$filter" "$FIX/$file.json"
EOF
chmod +x "$work/bin/gh"
export PATH="$work/bin:$PATH"
export REPO_SETTINGS_DELAY=0
cd "$work"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }

COMPLIANT_REPO='{"visibility": "public", "allow_merge_commit": true, "allow_squash_merge": false,
  "allow_rebase_merge": false, "merge_commit_title": "PR_TITLE", "merge_commit_message": "PR_BODY",
  "delete_branch_on_merge": true, "allow_auto_merge": false}'
DEFAULT_REPO='{"visibility": "public", "allow_merge_commit": true, "allow_squash_merge": true,
  "allow_rebase_merge": true, "merge_commit_title": "MERGE_MESSAGE", "merge_commit_message": "PR_TITLE",
  "delete_branch_on_merge": false}'
# A compliant ruleset as GitHub returns it, including fields the policy doesn't set.
GOOD_RULESET='{"id": 7, "name": "Protect main", "target": "branch", "enforcement": "active",
  "bypass_actors": [], "conditions": {"ref_name": {"exclude": [], "include": ["~DEFAULT_BRANCH"]}},
  "rules": [{"type": "deletion"}, {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {"allowed_merge_methods": ["merge"],
      "required_approving_review_count": 0, "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": false, "require_extra_approval_for_unattributed_changes": false,
      "require_last_push_approval": false, "required_review_thread_resolution": false,
      "required_reviewers": []}}]}'
BAD_RULESET=$(jq '.enforcement = "evaluate"
  | .bypass_actors = [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}]
  | .rules = [.rules[] | select(.type != "non_fast_forward")]
  | (.rules[] | select(.type == "pull_request") | .parameters.allowed_merge_methods) = ["merge", "squash"]' \
  <<<"$GOOD_RULESET")

# fixture REPO_JSON RULESET_JSON|none [refuse]
fixture() {
  export FIX=$work/fix
  rm -rf "$FIX" && mkdir "$FIX" && : >"$FIX/calls"
  printf '%s\n' "$1" >"$FIX/repo.json"
  if [[ $2 == none ]]; then
    echo '[]' >"$FIX/rulesets.json"
  else
    printf '%s\n' "$2" >"$FIX/ruleset.json"
    jq '[{id, name}]' "$FIX/ruleset.json" >"$FIX/rulesets.json"
  fi
  if [[ ${3:-} == refuse ]]; then touch "$FIX/refuse"; fi
}
# run ARGS...: sets $out and $status
run() { status=0; out=$("$script" "$@" 2>&1) || status=$?; }

fixture "$COMPLIANT_REPO" "$GOOD_RULESET"
run --check o/r
[[ $status == 0 ]] || fail "compliant repo: exit $status: $out"
[[ $(grep -c ': ok$' <<<"$out") == 2 ]] || fail "compliant repo: $out"
pass "compliant repo checks clean"

fixture "$COMPLIANT_REPO" "$BAD_RULESET"
run --check o/r
[[ $status == 1 ]] || fail "drifted ruleset: exit $status"
for want in "enforcement is evaluate" "has bypass actors" "allows force pushes" "allows merge methods merge, squash"; do
  grep -qF "$want" <<<"$out" || fail "drifted ruleset: no \"$want\" in: $out"
done
pass "drifted ruleset reported"

fixture "$DEFAULT_REPO" none
run --check o/r
[[ $status == 1 ]] || fail "new repo: exit $status"
[[ $(grep -c ', want ' <<<"$out") == 5 ]] || fail "new repo: expected 5 drifted settings: $out"
grep -q '"Protect main": missing' <<<"$out" || fail "new repo: ruleset not reported missing"
[[ ! -s $FIX/calls ]] || fail "--check wrote: $(cat "$FIX/calls")"
pass "new repo drift reported, nothing written"

run --apply o/r
[[ $status == 0 ]] || fail "apply on new repo: exit $status: $out"
[[ $(cat "$FIX/calls") == $'PATCH repos/o/r\nPOST repos/o/r/rulesets' ]] || fail "apply on new repo calls: $(cat "$FIX/calls")"
run --check o/r
[[ $status == 0 ]] || fail "new repo after apply still drifts: $out"
pass "apply on new repo patches settings, creates ruleset, then checks clean"

fixture "$DEFAULT_REPO" none
echo 2 >"$FIX/lag"
run --apply o/r
[[ $status == 0 ]] || fail "apply with stale reads: exit $status: $out"
grep -q 'waiting for GitHub' <<<"$out" || fail "apply with stale reads didn't wait: $out"
fixture "$DEFAULT_REPO" none
echo 2 >"$FIX/lag"
export REPO_SETTINGS_TRIES=1
run --apply o/r
unset REPO_SETTINGS_TRIES
[[ $status == 1 ]] || fail "stale reads with one try should still drift: exit $status: $out"
pass "apply waits for GitHub to show its writes"

fixture "$COMPLIANT_REPO" "$BAD_RULESET"
run --apply o/r
[[ $status == 0 && $(cat "$FIX/calls") == 'PUT repos/o/r/rulesets/7' ]] || fail "apply on drifted ruleset: $(cat "$FIX/calls") $out"
pass "apply replaces a drifted ruleset only"

fixture "$COMPLIANT_REPO" "$GOOD_RULESET"
run --apply o/r
[[ $status == 0 && ! -s $FIX/calls ]] || fail "apply on compliant repo wrote: $(cat "$FIX/calls")"
pass "apply on compliant repo writes nothing"

fixture "$(jq '.visibility = "private"' <<<"$COMPLIANT_REPO")" none refuse
run --check o/r
[[ $status == 1 ]] || fail "private repo check: exit $status: $out"
grep -q 'free plan' <<<"$out" || fail "private repo check gave no hint: $out"
run --apply o/r
[[ $status == 2 && ! -s $FIX/calls ]] || fail "private repo apply: exit $status, calls: $(cat "$FIX/calls")"
grep -q 'free plan' <<<"$out" || fail "private repo apply gave no hint: $out"
pass "private free-plan repo explained, nothing written"
