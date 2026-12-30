---
name: gitkb
description: Read and update a project's GitKB knowledge base with the git-kb command. Use before non-trivial work in a project that has a .kb directory, when the user mentions GitKB, and when the user wants to record or look up the project's tasks, specs, decisions or incidents, or pick up where an earlier session left off. Also use for code questions about callers, callees, change impact, symbols and dead code.
---

# GitKB

GitKB is the project's knowledge base. It keeps tasks, specs, decisions and incidents as versioned Markdown documents in `.kb/`, beside the code. Your context is gone when the session ends; these documents are what the next session, and every other agent on the project, starts from.

A task says what should be done. A spec says what should exist. Both stay open until reality matches.

## Is there a knowledge base here?

```bash
command -v git-kb   # is GitKB installed?
git-kb info         # does this project have a knowledge base?
```

If `git-kb` is missing, tell the user that GitKB is not installed and point them to the [installation instructions](https://gitkb.com/docs/getting-started/installation/). Leave the installation to them.

If `git-kb info` fails with `No gitkb knowledge base found`, the project has none. Offer to create one, and run this only when the user agrees:

```bash
git-kb init claude
```

Before they agree, tell the user what it adds to the repository:

- `.kb/`: the knowledge base. The documents stay on this machine.
- `.claude/skills/` and `.claude/rules/`: GitKB's full skill set and rules.
- `.claude/settings.json`: one command, `git-kb hook claude`, that runs when a session starts and after each Bash or Grep call. It reminds Claude to use the knowledge base, starts GitKB's background process, and adds code context to search results when the `git-kb-code` extension is installed.
- `.mcp.json`: GitKB's MCP server.
- `CLAUDE.md`: a short GitKB section.

If the user only wants to see the changes, run `git-kb init claude --dry-run`: it lists the files and writes nothing. Report what it lists, or its error, and stop there. A preview is not agreement to the setup, so run nothing it recommends.

Once the user has agreed and you have run `git-kb init claude`:

- If it says to run `git-kb code index`, run that too: it builds the local code index.
- If it answers `No gitkb knowledge base found`, this `git-kb` is an older one: run `git-kb init`, then `git-kb init claude`.
- The setup takes effect in the next session.

If the project has a knowledge base but `.claude/settings.json` does not run `git-kb hook claude`, offer the same command. It keeps the user's own settings.

After that, the canonical skills and Claude assets come from `git-kb init claude`; do not recreate or vendor them from this plugin.

## Before you start work

1. See what is in flight: `git-kb board --json`.
2. Search before you create: `git-kb search "<query>" --json`. Extend the document that exists.
3. Read the task or spec that covers the work: `git-kb show <slug> --json`. Continue open work before starting something new.
4. If the work is more than a one-line fix and no task covers it, write the task first: a goal and acceptance criteria you can check. The document is the plan.

```bash
git-kb create --type task --slug tasks/<name> --title "<title>" --json
```

## While you work

- Check off acceptance criteria as they pass.
- Add a short dated note for each decision, dead end or surprise. Write what the next reader could not guess, not what the diff already shows.
- Link documents to each other with `[[slug]]`, and name the task in the Git commit message the same way.

## Edit, then commit

```bash
git-kb checkout <slug>             # put the document in your workspace
# edit the file under .kb/workspaces/
git-kb status --json               # see what changed
git-kb commit -m "<message>" <slug>
```

Always name the documents you commit. A bare `git-kb commit` takes every change in the workspace, including another agent's. Commit before you stop: an uncommitted document is invisible to the next session.

Do not push, pull or sync unless the user asks. Those commands talk to the remote the project configured.

## Code Intelligence

GitKB also keeps a call graph of the repository, and it works before `git-kb init`.

```bash
git rev-parse --show-toplevel
git-kb code --help >/dev/null 2>&1 && echo code-available || echo code-missing
```

If the current directory is not a Git repo, explain that code intelligence needs a Git repo.

If the last check prints `code-missing`, `git-kb code` is not available: from GitKB 1.0.0 it is the separate `git-kb-code` extension, which `git-kb` runs from PATH. Do not run `git-kb code` commands. Use grep and file reads for code questions, and tell the user that the install script in the [installation instructions](https://gitkb.com/docs/getting-started/installation/) adds the extension with GitKB 1.0.0 and later. The knowledge base needs only `git-kb`.

### Prefer code intelligence over grep

When `git-kb code` is available, prefer it over grep for code relationships. Grep matches text; `git-kb code` understands the AST and call graph.

| Instead of | Use |
|---|---|
| grep for function callers | `git-kb code callers "<symbol>" --json` |
| grep for definitions | `git-kb code symbols --file <path> --json` |
| grep to assess change impact | `git-kb code impact <path> --json` |
| manual dead code search | `git-kb code dead --json` |

### Without `.kb`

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

## MCP

This plugin registers no MCP server. `git-kb init claude` registers GitKB's for the project. If MCP is unavailable, stale, or not initialized, use the CLI and continue.
