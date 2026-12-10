#!/usr/bin/env bash
# Runs copy-html.sh against a private named pasteboard (COPY_HTML_PASTEBOARD),
# so the real clipboard is never touched. Needs macOS; elsewhere it skips.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script=$here/skills/copy-as-html/scripts/copy-html.sh

if ! command -v osascript >/dev/null; then
  echo "skip: no osascript, so not macOS"
  exit 0
fi

export COPY_HTML_PASTEBOARD="copy-html-test-$$"
work=$(mktemp -d)

# pb read <type> | types | seed <text> | release, on the test pasteboard.
pb() {
  osascript -l JavaScript -e '
ObjC.import("AppKit");
function run(argv) {
  var pb = $.NSPasteboard.pasteboardWithName(argv[0]);
  switch (argv[1]) {
    case "read": var s = pb.stringForType(argv[2]); return s.isNil() ? "" : s.js;
    case "types": return (ObjC.deepUnwrap(pb.types) || []).join(", ");
    case "seed": pb.clearContents; pb.setStringForType(argv[2], "public.utf8-plain-text"); return "";
    case "release": pb.releaseGlobally; return "";
  }
}' "$COPY_HTML_PASTEBOARD" "$@"
}
trap 'pb release >/dev/null; rm -rf "$work"' EXIT
cd "$work"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok: $*"; }

cat >table.html <<'EOF'
<table><thead><tr><th>Finding</th><th>Severity</th></tr></thead>
<tbody><tr><td>R&amp;D &lt;admin&gt; panel exposed</td><td>Élevée ✓</td></tr></tbody></table>
EOF
want=$(<table.html)

# A file lands on the pasteboard as both flavours.
pb seed previous >/dev/null
out=$("$script" table.html) || fail "copy exited non-zero"
[[ $(pb read public.html) == "$want" ]] || fail "public.html differs from the file: $(pb read public.html)"
[[ $(pb read public.utf8-plain-text) == "$want" ]] || fail "public.utf8-plain-text differs from the file"
[[ $out == *"pasteboard $COPY_HTML_PASTEBOARD"*public.html* ]] || fail "no report of the write: $out"
pass "a file is copied as public.html and plain text"

# A report-sized table copies at once. Checking it in a bash variable took
# 22 s at 120 rows on macOS's bash 3.2.
{
  echo '<table><thead><tr><th>Host</th><th>Port</th><th>Finding</th></tr></thead><tbody>'
  for i in $(seq 1 100); do echo "<tr><td>host-$i.example.internal</td><td>443</td><td>TLS 1.0 still enabled</td></tr>"; done
  echo '</tbody></table>'
} >big.html
start=$SECONDS
"$script" big.html >/dev/null || fail "a 100-row table: exited non-zero"
((SECONDS - start <= 3)) || fail "a 100-row table took $((SECONDS - start)) s"
[[ $(pb read public.html) == "$(<big.html)" ]] || fail "a 100-row table: public.html differs from the file"
pass "a 100-row table copies in $((SECONDS - start)) s"

# Bad input fails loudly and leaves the pasteboard as it was.
printf '<p>caf\xe9</p>' >latin1.html
printf '| a | b |\n|---|---|\n| 1 | 2 |\n' >table.md
refuses() { # <description> <stderr pattern> <args...>
  local what=$1 pattern=$2 out
  shift 2
  pb seed previous >/dev/null
  if out=$("$script" "$@" 2>&1); then fail "$what: exited 0"; fi
  [[ $out == *"$pattern"* ]] || fail "$what: no '$pattern' in: $out"
  [[ $(pb read public.utf8-plain-text) == previous && -z $(pb read public.html) ]] ||
    fail "$what: the pasteboard changed: $(pb types)"
  pass "refuses $what"
}
refuses "a missing file" "can't read" missing.html
refuses "markdown" "no HTML tags" table.md
refuses "non-UTF-8 input" "not UTF-8" latin1.html
refuses "no arguments" "usage"
refuses "two arguments" "usage" table.html table.html
