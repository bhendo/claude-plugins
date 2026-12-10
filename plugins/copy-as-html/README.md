# copy-as-html

Puts a table, list or other formatted content on the macOS clipboard as HTML, so it pastes into a rich-text editor (Plate.js, Google Docs, Notion, Confluence, a mail composer) with its structure. `pbcopy` writes only plain text, so a table copied that way pastes as markdown pipes or tab-separated text.

| Skill | Invoked by | Does |
|---|---|---|
| `/copy-as-html:copy-as-html` | you or Claude | Renders the content as semantic HTML and puts it on the clipboard as `public.html`, with the same text as `public.utf8-plain-text` |

Claude uses it when you ask for something on the clipboard to paste into a document, report, wiki page or email, or when a paste came through flat.

## Install

macOS only. Add the `bhendo` marketplace once per machine, then install the plugin for every session:

```sh
claude plugin marketplace add bhendo/claude-plugins
claude plugin install copy-as-html@bhendo
```

## How it works

[`skills/copy-as-html/scripts/copy-html.sh`](skills/copy-as-html/scripts/copy-html.sh) takes an HTML file and writes it to the clipboard through `osascript -l JavaScript` and AppKit's `NSPasteboard`: no dependencies beyond macOS. It refuses a file with no HTML tags (empty, or markdown) or that isn't UTF-8, leaving the clipboard as it was, and fails if the pasteboard refuses either write.

The tests set `COPY_HTML_PASTEBOARD` to write a private named pasteboard instead, so `make test` never touches your clipboard.
