# Key Facts

Project configuration and important reference information: layout, build quirks, internals, and debugging tips, grouped under a heading per area. No secrets: this file is committed.

Every fact here is true of the project as it is. Correct or delete one in the change that makes it wrong.

## Scripts

- **`#!/usr/bin/env bash` is bash 3.2 on a stock Mac.** Its pattern substitution is roughly cubic on a multi-KB value in a UTF-8 locale: `${html//[[:space:]]/}` on a 7.7 KB table took 22 s. Check file contents with `grep`, or a glob such as `[[ $v == *[![:space:]]* ]]`, not by building a stripped copy

## copy-as-html

- **Testing a clipboard write without the clipboard:** `NSPasteboard.pasteboardWithName("<name>")` is a private pasteboard that works like the general one, from JXA too. `copy-html.sh` writes one when `COPY_HTML_PASTEBOARD` is set, and the test releases it (`releaseGlobally`) on exit
- **shellcheck and JXA:** `$.NSPasteboard` inside a single-quoted `osascript -e` script lints clean, but JXA's `$("…")` string wrapper trips SC2016 because it looks like command substitution. Leave it out: JS strings convert to `NSString` on their own when passed to an ObjC method

## Claude Code CLI

- **A repo's `extraKnownMarketplaces` doesn't add the marketplace.** `claude plugin install <plugin>@bhendo --scope project` fails with `Plugin "<plugin>" not found in marketplace "bhendo"` until `claude plugin marketplace add bhendo/claude-plugins` has run on that machine. Give both commands wherever the install is described, and try an install from GitHub on a machine without the marketplace before documenting one
- **Claude Code writes `.claude/settings.json` keys in its own order:** known keys such as `permissions`, then `enabledPlugins` before `extraKnownMarketplaces`, with keys it adds at the end. A file in another order is rewritten by the first `claude plugin install`, which leaves a diff in the repo. `scaffold.sh` writes that order and its test checks it

## GitHub API

- **A read straight after a write can be stale.** The REST API can serve the old repo settings for a few seconds after a `PATCH`. `repo-settings.sh --apply` re-checks up to 4 times, 2 seconds apart (`REPO_SETTINGS_TRIES`, `REPO_SETTINGS_DELAY`), before the check it reports
- **A fake of a remote API needs the remote's lag as well as its answers.** The tests' fake `gh` serves stale reads after a `PATCH` when `$FIX/lag` is set; without that, the tests never saw the stale read
