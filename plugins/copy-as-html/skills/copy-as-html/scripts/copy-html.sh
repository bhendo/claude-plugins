#!/usr/bin/env bash
# Puts an HTML file on the macOS clipboard as public.html, the flavour rich-text
# editors rebuild tables and lists from, and as public.utf8-plain-text for
# plain-text targets. pbcopy writes only the latter.
#
# COPY_HTML_PASTEBOARD names a private pasteboard to write in place of the
# clipboard: the tests use it so they never touch the real one.
set -euo pipefail

die() { echo "copy-html: $*" >&2; exit 1; }

(($# == 1)) || die "usage: copy-html.sh <file.html>"
[[ -r $1 ]] || die "can't read $1; the clipboard is unchanged"
# grep, not a bash variable: pattern substitution in macOS's bash 3.2 is cubic.
grep -q '<[^>]*>' "$1" || die "$1 has no HTML tags (render it as HTML first); the clipboard is unchanged"
command -v osascript >/dev/null || die "needs macOS: osascript not found"

# JXA: decode the file as UTF-8 before clearing anything, write both flavours,
# and return where it wrote.
dest=$(osascript -l JavaScript -e '
ObjC.import("AppKit");
function run(argv) {
  var data = $.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile;
  var html = $.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding);
  if (html.isNil()) throw new Error("the input is not UTF-8; the clipboard is unchanged");
  var pb = argv[0] ? $.NSPasteboard.pasteboardWithName(argv[0]) : $.NSPasteboard.generalPasteboard;
  pb.clearContents;
  if (!pb.setStringForType(html, "public.html") || !pb.setStringForType(html, "public.utf8-plain-text"))
    throw new Error("the pasteboard refused the write");
  return argv[0] ? "pasteboard " + argv[0] : "clipboard";
}' "${COPY_HTML_PASTEBOARD:-}" <"$1")

echo "copied $1 to the $dest as public.html and public.utf8-plain-text"
