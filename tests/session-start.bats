#!/usr/bin/env bats

setup() {
  load helpers/setup
  setup_test_kb
}

teardown() {
  teardown_test_kb
}

@test "session-start: full KB returns canonical setup guidance" {
  local input
  input=$(build_hook_input "SessionStart" "$TEST_KB_ROOT" "source=startup")

  local output
  output=$(echo "$input" | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Ready"* ]]
  [[ "$ctx" == *"git-kb board --json"* ]]
  [[ "$ctx" == *"commit the documents you changed before you stop"* ]]
  [[ "$ctx" == *"git-kb init claude"* ]]
  [[ "$ctx" == *"git-kb doctor --check repos,kb --json"* ]]
  [[ "$ctx" == *"git-kb code doctor --json"* ]]
  [[ "$ctx" != *"tasks/test-1"* ]]

  local wp
  wp=$(echo "$output" | jq -r '.hookSpecificOutput.watchPaths | length')
  [ "$wp" -eq 0 ]
}

@test "session-start: compact source does not inject active task context" {
  local input
  input=$(build_hook_input "SessionStart" "$TEST_KB_ROOT" "source=compact")

  local output
  output=$(echo "$input" | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Ready"* ]]
  [[ "$ctx" != *"post-compaction"* ]]
  [[ "$ctx" != *"tasks/test-1"* ]]

  local wp
  wp=$(echo "$output" | jq -r '.hookSpecificOutput.watchPaths | length')
  [ "$wp" -eq 0 ]
}

@test "session-start: resume source returns context" {
  local input
  input=$(build_hook_input "SessionStart" "$TEST_KB_ROOT" "source=resume")

  local output
  output=$(echo "$input" | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Ready"* ]]
  [[ "$ctx" != *"tasks/test-1"* ]]
}

@test "session-start: no KB and no git repo returns setup guidance" {
  local no_kb_dir
  no_kb_dir=$(mktemp -d)

  local input
  input=$(build_hook_input "SessionStart" "$no_kb_dir" "source=startup")

  local output
  # Force GITKB_ROOT="" so the script won't walk up past the temp dir
  output=$(echo "$input" | GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"not inside a Git repo"* ]]
  [[ "$ctx" == *"git-kb init"* ]]

  rm -rf "$no_kb_dir"
}

@test "session-start: plain git repo returns init-free code-intel guidance" {
  local repo
  repo=$(mktemp -d)
  git -C "$repo" init --quiet

  local input
  input=$(build_hook_input "SessionStart" "$repo" "source=startup")

  local output
  output=$(echo "$input" | GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Code Intelligence"* ]]
  [[ "$ctx" == *"has no GitKB knowledge base yet"* ]]
  [[ "$ctx" == *"run these only if they agree"* ]]
  [[ "$ctx" == *"works without initialization"* ]]
  [[ "$ctx" == *"git-kb code doctor --json"* ]]
  [[ "$ctx" == *"git-kb code index"* ]]
  [[ "$ctx" == *"git-kb code symbols --json"* ]]
  [[ "$ctx" == *"git-kb code callers <symbol> --json"* ]]
  [[ "$ctx" == *"git-kb code query hotspots --json"* ]]
  [[ "$ctx" == *"JSON output preserves complete symbol IDs and stable fields"* ]]
  [[ "$ctx" == *"Do not require \`git-kb init\` for code intelligence"* ]]
  [[ "$ctx" != *"Repository root:"* ]]
  [[ "$ctx" != *"$repo"* ]]

  local wp
  wp=$(echo "$output" | jq -r '.hookSpecificOutput.watchPaths | length')
  [ "$wp" -eq 0 ]

  rm -rf "$repo"
}

@test "session-start: malformed hook input returns empty JSON" {
  local output
  output=$(printf '{not-json' | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  [ "$output" = "{}" ]
  echo "$output" | jq empty
}

@test "session-start: missing cwd returns empty JSON" {
  local output
  output=$(printf '{"hook_event_name":"SessionStart"}' | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  [ "$output" = "{}" ]
  echo "$output" | jq empty
}

@test "session-start: quoted repo path keeps output valid and does not leak path" {
  local repo
  repo=$(mktemp -d "${TMPDIR:-/tmp}/gitkb quote \" path.XXXXXX")
  git -C "$repo" init --quiet

  local input
  input=$(build_hook_input "SessionStart" "$repo" "source=startup")

  local output
  output=$(echo "$input" | GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Code Intelligence"* ]]
  [[ "$ctx" != *"Repository root:"* ]]
  [[ "$ctx" != *"$repo"* ]]

  rm -rf "$repo"
}

@test "session-start: missing git-kb returns install guidance" {
  local repo tmpbin
  repo=$(mktemp -d)
  tmpbin=$(mktemp -d)
  git -C "$repo" init --quiet

  ln -s "$(command -v awk)" "$tmpbin/awk"
  ln -s "$(command -v bash)" "$tmpbin/bash"
  ln -s "$(command -v cat)" "$tmpbin/cat"
  ln -s "$(command -v dirname)" "$tmpbin/dirname"

  local input
  input=$(build_hook_input "SessionStart" "$repo" "source=startup")

  local output
  output=$(echo "$input" | PATH="$tmpbin" GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB CLI is not installed"* ]]
  [[ "$ctx" == *"brew install gitkb/tap/gitkb"* ]]
  [[ "$ctx" == *"curl -fsSL https://get.gitkb.com/install.sh | bash"* ]]
  [[ "$ctx" == *"check \`git-kb code --help\`. If it succeeds, use \`git-kb code doctor --json\`"* ]]
  [[ "$ctx" == *"If it fails"*"use grep and file reads"* ]]

  rm -rf "$repo" "$tmpbin"
}

@test "session-start: git unavailable falls back to setup guidance" {
  local repo tmpbin
  repo=$(mktemp -d)
  tmpbin=$(mktemp -d)
  git -C "$repo" init --quiet

  ln -s "$(command -v awk)" "$tmpbin/awk"
  ln -s "$(command -v bash)" "$tmpbin/bash"
  ln -s "$(command -v cat)" "$tmpbin/cat"
  ln -s "$(command -v dirname)" "$tmpbin/dirname"
  printf '#!/usr/bin/env bash\n[ "$*" = "code --help" ] && exit 0\nexit 1\n' > "$tmpbin/git-kb"
  chmod +x "$tmpbin/git-kb"

  local input
  input=$(build_hook_input "SessionStart" "$repo" "source=startup")

  local output
  output=$(echo "$input" | PATH="$tmpbin" GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"not inside a Git repo"* ]]

  rm -rf "$repo" "$tmpbin"
}

# PATH whose git-kb has no `code` command (core 1.0 without the extension),
# whichever git-kb the test machine has. Only the hook's exact probe fails.
core_only_path() {
  local tmpbin="$1" tool
  for tool in awk bash cat dirname git; do
    ln -s "$(command -v "$tool")" "$tmpbin/$tool"
  done
  printf '#!/usr/bin/env bash\n[ "$*" = "code --help" ] && exit 2\nexec %q "$@"\n' "$(command -v git-kb)" > "$tmpbin/git-kb"
  chmod +x "$tmpbin/git-kb"
  echo "$tmpbin"
}

@test "session-start: core-only install offers the code extension instead of code commands" {
  local repo tmpbin
  repo=$(mktemp -d)
  tmpbin=$(mktemp -d)
  git -C "$repo" init --quiet

  local output
  output=$(build_hook_input "SessionStart" "$repo" "source=startup" \
    | PATH="$(core_only_path "$tmpbin")" GITKB_ROOT="" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"\`git-kb code --help\` failed"* ]]
  [[ "$ctx" == *"curl -fsSL https://get.gitkb.com/install.sh | bash"* ]]
  [[ "$ctx" != *"git-kb code doctor"* ]]
  [[ "$ctx" != *"Prefer \`git-kb code"* ]]

  rm -rf "$repo" "$tmpbin"
}

@test "session-start: full KB without the code extension omits git-kb code doctor" {
  local tmpbin
  tmpbin=$(mktemp -d)

  local output
  output=$(build_hook_input "SessionStart" "$TEST_KB_ROOT" "source=startup" \
    | PATH="$(core_only_path "$tmpbin")" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Ready"* ]]
  [[ "$ctx" == *"git-kb doctor --check repos,kb --json"* ]]
  [[ "$ctx" == *"\`git-kb code --help\` failed"* ]]
  [[ "$ctx" != *"git-kb code doctor"* ]]

  rm -rf "$tmpbin"
}

@test "session-start: invalid GITKB_ROOT does not report full KB readiness" {
  local repo bogus_root
  repo=$(mktemp -d)
  bogus_root=$(mktemp -d)
  git -C "$repo" init --quiet

  local input
  input=$(build_hook_input "SessionStart" "$repo" "source=startup")

  local output
  output=$(echo "$input" | GITKB_ROOT="$bogus_root" "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Code Intelligence"* ]]
  [[ "$ctx" != *"GitKB Ready"* ]]

  rm -rf "$repo" "$bogus_root"
}

@test "session-start: no active task still returns setup guidance only" {
  # Complete the test task so nothing is active
  GITKB_ROOT="$TEST_KB_ROOT" git-kb set tasks/test-1 status=completed 2>/dev/null
  GITKB_ROOT="$TEST_KB_ROOT" git-kb commit -m "complete" tasks/test-1 2>/dev/null

  local input
  input=$(build_hook_input "SessionStart" "$TEST_KB_ROOT" "source=startup")

  local output
  output=$(echo "$input" | "$SCRIPTS_DIR/session-start.sh" 2>/dev/null)

  assert_hook_output_valid "$output" "SessionStart"

  local ctx
  ctx=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  [[ "$ctx" == *"GitKB Ready"* ]]
  [[ "$ctx" != *"Active Task"* ]]
}
