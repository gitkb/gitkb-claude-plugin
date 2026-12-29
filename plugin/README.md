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

`git-kb init` writes a `.kb/` directory in the repository. It needs no account and contacts nothing. `git-kb init claude` installs GitKB's skills and its MCP server for the project. Start a new session and ask:

- "Write a task for adding rate limiting to the API, with acceptance criteria."
- "What is on the board?"
- "Pick up the active task and tell me what is left."
- "Record why we chose Postgres over SQLite as a decision."

Close the session, open a new one, and ask what is in flight. The answer comes from the documents, not from a transcript.

If the project has no knowledge base, the plugin tells Claude to offer one when you start non-trivial work, and to create it only if you agree.

## Code questions

GitKB also keeps a call graph of the repository, and it works before `git-kb init`:

- "What calls `authenticate()`?"
- "What's the blast radius of changing `src/auth.rs`?"
- "Find likely dead code in this project."

Claude uses `git-kb code symbols`, `callers`, `callees`, `impact`, `dead` and `query` with `--json`. From GitKB 1.0.0 they come from the separate `git-kb-code` extension; when `git-kb code --help` fails, Claude falls back to grep and file reads.

## Prerequisites

Install GitKB:

```bash
brew install gitkb/tap/gitkb
# or
curl -fsSL https://get.gitkb.com/install.sh | bash
```

If `git-kb` is missing, the plugin tells Claude how to guide you through installation instead of failing through MCP startup.

## Canonical assets

`git-kb init claude` is the source of truth for canonical GitKB Claude assets. It installs shared skills under `.kb/skills` and symlinks Claude-specific views under `.claude/skills`.

## What This Plugin Ships

- one skill for the working habit: read what the project knows, write the task first, record decisions, commit before stopping;
- one SessionStart hook that detects GitKB state and tells Claude to read the knowledge base, or to offer one where there is none;
- no mandatory MCP server configuration;
- no vendored copy of the full canonical `git-kb init claude` skill set.

## MCP

This marketplace plugin registers no MCP server and does not need one for first value: Claude uses the CLI. MCP is available separately. The core `git-kb mcp` server needs a full KB (`git-kb init && git-kb init claude`). From GitKB 1.0.0, the code extension's `git-kb-code mcp` server also works in a plain Git repo; `git-kb code init claude` adds it to `.mcp.json`.

## Documentation

- [Getting Started](https://gitkb.com/docs/getting-started/quick-start/)
- [Claude Code Guide](https://gitkb.com/docs/getting-started/claude-code/)
- [Code Intelligence](https://gitkb.com/docs/core-concepts/code-intelligence/)
- [MCP Setup](https://gitkb.com/docs/getting-started/mcp-setup/)

## License

MIT
