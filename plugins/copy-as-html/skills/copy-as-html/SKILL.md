---
name: copy-as-html
description: Use when the user wants a table, list or other formatted content put on the clipboard for pasting into a rich-text (WYSIWYG) editor such as Plate.js, Google Docs, Notion, Confluence or a mail composer, including the loose form "copy that to my clipboard, I need it in the report", or when a paste came through flat (markdown pipes, tab-separated text, raw HTML source). macOS.
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/copy-html.sh *)
---

# Copy to clipboard as HTML

## Overview

Rich-text editors rebuild structure only from the clipboard's `text/html` flavour. `pbcopy` writes `text/plain`, so a table copied that way pastes as pipes or tabs however well it was formatted. The destination decides the clipboard format, not the source.

## Recipe

1. Render the content as clean semantic HTML. Tables: `<table><thead><tr><th>…</th></tr></thead><tbody><tr><td>…</td></tr></tbody></table>`. Escape `&`, `<`, `>` in cell text. No inline styles; the editor applies its own.
2. Write the HTML to a file in the session scratchpad (else `mktemp`).
3. Put it on the clipboard:

   ```bash
   ${CLAUDE_SKILL_DIR}/scripts/copy-html.sh /abs/path/clip.html
   ```

   It sets `public.html` (what the editor reads) and the same text as `public.utf8-plain-text`. A non-zero exit means nothing was copied; stderr says why.

4. Tell the user: click into the editor and press Cmd-V. Cmd-Shift-V pastes as plain text and flattens the table.

## If it still pastes flat

- **Plate.js without its table plugin** collapses any pasted table to paragraphs regardless of clipboard format. The fix is on the editor side: insert a node tree programmatically, `editor.tf.insertNodes([{ type: 'table', children: [...] }])`.
- **Other platforms (untested):** the script is macOS only. Linux: `xclip -selection clipboard -t text/html < clip.html`. Windows: `System.Windows.Forms.Clipboard` with the HTML data format.

## Common mistakes

| Thought | Reality |
|---|---|
| "pbcopy is built in" | Piping HTML through `pbcopy` pastes as visible source text. |
| "Markdown is what the table already is" | Markdown pastes as pipe characters. Render it as HTML. |
| "I'll offer HTML if the plain paste fails" | The failed paste costs the user a round trip. Set the HTML flavour first. |
