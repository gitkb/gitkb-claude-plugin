# GitKB for Claude Code

GitKB is the knowledge layer for your agents. It keeps a project's tasks, specs and decisions as versioned Markdown documents beside the code, so Claude starts each session knowing what earlier sessions, and your other agents, already worked out.

It is a companion to Git, built for knowledge instead of code: documents have history, diffs and three-way merges, they link to each other and to commits, and they stay on your machine unless you choose to sync them.

## Install

```
/plugin install gitkb --marketplace gitkb/gitkb-claude-plugin
```

## First Value

Give the project a knowledge base, once per repository:

```bash
git-kb init
git-kb init claude
```

`git-kb init` writes a `.kb/` directory in the repository. It needs no account, and your documents stay on your machine. `git-kb init claude` sets the project up for Claude Code: it adds GitKB's skills and rules, a `CLAUDE.md` section, hooks in `.claude/settings.json` and its MCP server in `.mcp.json`. To see the changes first, run `git-kb init claude --dry-run`. Start a new session and ask:

- "Write a task for adding rate limiting to the API, with acceptance criteria."
- "What is on the board?"
- "Pick up the active task and tell me what is left."
- "Record why we chose Postgres over SQLite as a decision."

Close the session, open a new one, and ask what is in flight. The answer comes from the documents, not from a transcript.

If the project has no knowledge base, ask Claude to set one up. Claude may also offer one when it uses the plugin's skill, and creates it only if you agree.

## Code questions

GitKB also keeps a call graph of the repository, and it works before `git-kb init`:

- "What calls `authenticate()`?"
- "What's the blast radius of changing `src/auth.rs`?"
- "Find likely dead code in this project."

Claude uses `git-kb code symbols`, `callers`, `callees`, `impact`, `dead` and `query` with `--json`. From GitKB 1.0.0 they come from the separate `git-kb-code` extension; when `git-kb code --help` fails, Claude falls back to grep and file reads.

## Prerequisites

The plugin needs the `git-kb` command. Follow GitKB's [installation instructions](https://gitkb.com/docs/getting-started/installation/).

If `git-kb` is missing, the plugin's skill tells Claude to point you to those instructions. The plugin installs nothing itself.

## Canonical assets

`git-kb init claude` is the source of truth for canonical GitKB Claude assets. It installs shared skills under `.kb/skills` and symlinks Claude-specific views under `.claude/skills`.

## What This Plugin Ships

- one skill for the working habit: read what the project knows, write the task first, record decisions, commit before stopping;
- no hooks, scripts or other programs;
- no MCP server configuration;
- no vendored copy of the full canonical `git-kb init claude` skill set.

## MCP

This marketplace plugin registers no MCP server and does not need one for first value: Claude uses the CLI. MCP is available separately. The core `git-kb mcp` server needs a full KB (`git-kb init && git-kb init claude`). From GitKB 1.0.0, the code extension's `git-kb-code mcp` server also works in a plain Git repo; `git-kb code init claude` adds it to `.mcp.json`.

## Privacy

The plugin itself collects and sends nothing. Current releases of the `git-kb` command it uses send usage data to GitKB by default: which commands run, whether they succeed and how long they take. It never includes your content, file paths or search queries. To turn it off, set `GITKB_ANALYTICS=0`. See the [privacy policy](https://gitkb.com/legal/privacy/).

Your documents leave your machine only if you add a remote and sync them.

## Troubleshooting and support

- `git-kb` not found: follow the [installation instructions](https://gitkb.com/docs/getting-started/installation/), then start a new session.
- Claude doesn't use the knowledge base: ask it to use GitKB, or run `/gitkb:gitkb`.
- Anything else: [open an issue](https://github.com/gitkb/gitkb-claude-plugin/issues). Report security problems through [gitkb.com/security](https://gitkb.com/security/).

## Documentation

- [Getting Started](https://gitkb.com/docs/getting-started/quick-start/)
- [Claude Code Guide](https://gitkb.com/docs/getting-started/claude-code/)
- [Code Intelligence](https://gitkb.com/docs/core-concepts/code-intelligence/)
- [MCP Setup](https://gitkb.com/docs/getting-started/mcp-setup/)

## License

MIT
