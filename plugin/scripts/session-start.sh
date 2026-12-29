#!/usr/bin/env bash
# SessionStart hook — inject lightweight GitKB bootstrap guidance.
# Fires on: startup, resume, clear, compact
# Returns: additionalContext with install, knowledge-base and code-intel guidance
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./plugin/scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

INPUT=$(cat)
CWD=$(resolve_cwd "$INPUT") || { echo '{}'; exit 0; }

NL=$'\n'
CONTEXT=""
KB_OFFER="This repository has no GitKB knowledge base yet. GitKB keeps a project's tasks, specs and decisions as versioned documents beside the code, so the next session, and every other agent, starts from what this one worked out. When the user starts non-trivial work or asks about tasks, specs, decisions or project memory, offer to create one, and run these only if they agree:${NL}${NL}\`\`\`bash${NL}git-kb init${NL}git-kb init claude${NL}\`\`\`"
CODE_MISSING="GitKB code intelligence is unavailable: \`git-kb code --help\` failed. From GitKB 1.0.0, \`git-kb code\` is the separate \`git-kb-code\` extension, which \`git-kb\` runs from PATH. Use grep and file reads for code questions, and offer to install the extension: put \`git-kb-code\` from the release's \`gitkb-code-<platform>.tar.gz\` on PATH beside \`git-kb\`, or run \`curl -fsSL https://get.gitkb.com/install.sh | bash\`, which installs the extensions with GitKB 1.0.0 and later."

# Built into git-kb before 1.0.0, an extension from 1.0.0: ask git-kb itself.
code_available() {
  git-kb code --help >/dev/null 2>&1
}

if ! command_exists git-kb; then
  CONTEXT="# GitKB Setup${NL}${NL}The GitKB CLI is not installed, so the project's knowledge base and GitKB code intelligence are unavailable in this session.${NL}${NL}Install it with:${NL}${NL}\`\`\`bash${NL}brew install gitkb/tap/gitkb${NL}# or${NL}curl -fsSL https://get.gitkb.com/install.sh | bash${NL}\`\`\`${NL}${NL}After installing, check \`git-kb code --help\`. If it succeeds, use \`git-kb code doctor --json\`, \`git-kb code index\`, and related \`git-kb code ... --json\` commands in any Git repo. If it fails, the \`git-kb-code\` extension (separate from GitKB 1.0.0) is missing: use grep and file reads for code questions. Full persistent KB setup is optional via \`git-kb init && git-kb init claude\`."
elif GITKB_ROOT="$CWD" git-kb info >/dev/null 2>&1; then
  CONTEXT="# GitKB Ready${NL}${NL}This project has a GitKB knowledge base. Before non-trivial work, read what it already knows: \`git-kb board --json\` for what is in flight, \`git-kb search <query> --json\`, and \`git-kb show <slug> --json\` for the task or spec that covers the work. If no task covers it, write one first. Record decisions as you go and commit the documents you changed before you stop.${NL}${NL}This project has a full \`.kb\` setup. For durable tasks, knowledge, sync, or full Claude integration, use the canonical assets installed by \`git-kb init claude\`. If setup appears stale or missing, ask the user before running \`git-kb init claude --dry-run\` or \`git-kb doctor --check repos,kb --json\`."
  if code_available; then
    CONTEXT+=" Use \`git-kb code doctor --json\` for code-intelligence health."
  else
    CONTEXT+="${NL}${NL}${CODE_MISSING}"
  fi
elif ! code_available; then
  CONTEXT="# GitKB${NL}${NL}${KB_OFFER}${NL}${NL}## GitKB Code Intelligence${NL}${NL}${CODE_MISSING}"
elif git -C "$CWD" rev-parse --show-toplevel >/dev/null 2>&1; then
  CONTEXT="# GitKB${NL}${NL}${KB_OFFER}${NL}${NL}## GitKB Code Intelligence${NL}${NL}Until then, GitKB code intelligence works without initialization.${NL}${NL}**Prefer \`git-kb code ... --json\` over grep for code exploration.** Grep matches text; \`git-kb code\` understands the AST and call graph, and JSON output preserves complete symbol IDs and stable fields.${NL}${NL}For code questions, prefer these local CLI commands:${NL}${NL}- \`git-kb code doctor --json\` to inspect language/index health.${NL}- \`git-kb code index\` before first analysis or after large changes.${NL}- \`git-kb code symbols --json\`, \`git-kb code callers <symbol> --json\`, \`git-kb code callees <symbol> --json\`, \`git-kb code impact <path> --json\`, \`git-kb code dead --json\`, and \`git-kb code query hotspots --json\` for code intelligence.${NL}${NL}Do not require \`git-kb init\` for code intelligence. If the user wants durable tasks, knowledge, sync, or full Claude integration, guide them through:${NL}${NL}\`\`\`bash${NL}git-kb init${NL}git-kb init claude${NL}\`\`\`${NL}${NL}This plugin registers no MCP server; use the CLI when MCP is unavailable."
else
  CONTEXT="# GitKB Setup${NL}${NL}GitKB is installed, but this directory is not inside a Git repo and does not have a full \`.kb\` project.${NL}${NL}For immediate code intelligence, open a Git repo and run \`git-kb code doctor --json\` or \`git-kb code index\`. For persistent project memory, initialize GitKB with:${NL}${NL}\`\`\`bash${NL}git-kb init${NL}git-kb init claude${NL}\`\`\`"
fi

CONTEXT_JSON=$(json_escape "$CONTEXT")

if [ -z "$CONTEXT" ]; then
  echo '{}'
  exit 0
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s","watchPaths":[]}}\n' \
  "$CONTEXT_JSON"
