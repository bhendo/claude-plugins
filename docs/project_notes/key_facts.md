# Key Facts

Project configuration and important reference information: layout, build quirks, internals, and debugging tips, grouped under a heading per area. No secrets: this file is committed.

## Scripts

- **`#!/usr/bin/env bash` is bash 3.2 on a stock Mac.** Its pattern substitution is roughly cubic on a multi-KB value in a UTF-8 locale: `${html//[[:space:]]/}` on a 7.7 KB table took 22 s. Check file contents with `grep`, or a glob such as `[[ $v == *[![:space:]]* ]]`, not by building a stripped copy

## copy-as-html

- **Testing a clipboard write without the clipboard:** `NSPasteboard.pasteboardWithName("<name>")` is a private pasteboard that works like the general one, from JXA too. `copy-html.sh` writes one when `COPY_HTML_PASTEBOARD` is set, and the test releases it (`releaseGlobally`) on exit
- **shellcheck and JXA:** `$.NSPasteboard` inside a single-quoted `osascript -e` script lints clean, but JXA's `$("…")` string wrapper trips SC2016 because it looks like command substitution. Leave it out: JS strings convert to `NSString` on their own when passed to an ObjC method
