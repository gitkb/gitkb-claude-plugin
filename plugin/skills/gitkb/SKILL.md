---
name: gitkb
description: Use GitKB from Claude Code for local code intelligence first, with full persistent knowledge graph setup when the user wants tasks, decisions, architecture, sync, or team context. Use when the user asks about callers, callees, impact, symbols, dead code, codebase structure, GitKB setup, tasks, or knowledge management.
---

# GitKB Bootstrap

GitKB is a local CLI for code intelligence and a persistent knowledge graph for tasks, decisions, architecture, sync, and team context. Do not assume MCP is available. Use Bash/CLI first unless the project already has full GitKB/Claude setup.

## First Checks

Run these checks before using GitKB:

```bash
command -v git-kb
git rev-parse --show-toplevel
git-kb code --help >/dev/null 2>&1 && echo code-available || echo code-missing
```

If `git-kb` is missing, guide the user to install it:

```bash
brew install gitkb/tap/gitkb
# or
curl -fsSL https://get.gitkb.com/install.sh | bash
```

If the current directory is not a Git repo, explain that code intelligence needs a Git repo.

If the last check prints `code-missing`, `git-kb code` is not available: from GitKB 1.0.0 it is the separate `git-kb-code` extension, which `git-kb` runs from PATH. Do not run `git-kb code` commands. Use grep and file reads for code questions, and offer to install the extension: put `git-kb-code` from the release's `gitkb-code-<platform>.tar.gz` on PATH beside `git-kb`, or run the install script above, which adds the extensions with GitKB 1.0.0 and later. The full KB setup below needs only `git-kb`.

## Prefer Code Intelligence Over Grep

When `git-kb code` is available, prefer it over grep for code relationships. Grep matches text; `git-kb code` understands the AST and call graph.

| Instead of | Use |
|---|---|
| grep for function callers | `git-kb code callers "<symbol>" --json` |
| grep for definitions | `git-kb code symbols --file <path> --json` |
| grep to assess change impact | `git-kb code impact <path> --json` |
| manual dead code search | `git-kb code dead --json` |

## Code Intelligence Without `.kb`

When `git-kb code` is available, it works in a normal Git repo without `git-kb init`.

Use these commands for code questions:

```bash
git-kb code doctor --json
git-kb code index
git-kb code symbols --json
git-kb code symbols --file path/to/file --json
git-kb code callers "<symbol>" --json
git-kb code callees "<symbol>" --json
git-kb code impact path/to/file --json
git-kb code dead --json
git-kb code query hotspots --json
```

Run `git-kb code doctor --json` first when you need to understand index health or language support. Run `git-kb code index` before first analysis or after large code changes.

Use GitKB code intelligence before broad refactors, symbol renames, dead-code removal, dependency cleanup, service-edge analysis, or questions about how code flows through the repository.

## Full KB Setup

Only guide full setup when the user wants persistent tasks, project memory, sync, or complete Claude integration:

```bash
git-kb init
git-kb init claude
```

After full setup, canonical skills and Claude assets come from `git-kb init claude`. Do not recreate or vendor those assets from this plugin.

## MCP

This plugin registers no MCP server, and MCP is not required for first value in Claude Code. If MCP is unavailable, stale, or not initialized, use the CLI fallback and continue.
