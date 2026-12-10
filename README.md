# claude-plugins

A personal Claude Code plugin marketplace, `bhendo`.

| Plugin | What it does |
|---|---|
| [dev-workflow](plugins/dev-workflow) | An issue-to-PR delivery loop for GitHub repos: `/dev-workflow:adopt` sets a repo up, `/dev-workflow:deliver` runs each change through it |
| [copy-as-html](plugins/copy-as-html) | Puts tables and other formatted content on the macOS clipboard as HTML, so they paste into rich-text editors with their structure |

## Install

Once per machine, register the marketplace:

```sh
claude plugin marketplace add bhendo/claude-plugins
```

Then install a plugin where you want it. For one repo only:

```sh
claude plugin install <plugin>@bhendo --scope project
```

For every session on the machine, leave out `--scope project`.

## Updates

No plugin here sets a `version`, so each commit to `main` is a new release of every plugin. Repos that adopt `dev-workflow` turn on `autoUpdate` for this marketplace. To update by hand: `claude plugin update <plugin>@bhendo`, or `/plugin marketplace update bhendo` in a session.

## License

MIT
