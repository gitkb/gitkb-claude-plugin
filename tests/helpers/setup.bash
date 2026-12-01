#!/usr/bin/env bash
# Shared BATS helpers for hook script tests

# Create a temporary KB project for testing
setup_test_kb() {
  local tmpdir
  tmpdir=$(mktemp -d)
  export TEST_DIR="$tmpdir"
  export TEST_KB_ROOT="$TEST_DIR/project"
  mkdir -p "$TEST_KB_ROOT"

  # Initialize a minimal KB
  cd "$TEST_KB_ROOT" || return 1
  git init --quiet
  git commit --allow-empty -m "init" --quiet

  GITKB_ROOT="$TEST_KB_ROOT" git-kb init --quiet 2>/dev/null || true

  # Add repos config for commit linking tests
  local repo_name
  repo_name=$(basename "$TEST_KB_ROOT")
  printf '\n[repos]\n%s = { path = "." }\n' "$repo_name" >> "$TEST_KB_ROOT/.kb/config.toml"

  # Create a test task
  GITKB_ROOT="$TEST_KB_ROOT" git-kb create \
    --type task \
    --slug tasks/test-1 \
    --title "Test Task" \
    --json 2>/dev/null

  GITKB_ROOT="$TEST_KB_ROOT" git-kb commit -m "test task" tasks/test-1 2>/dev/null

  # Set it active
  GITKB_ROOT="$TEST_KB_ROOT" git-kb set tasks/test-1 status=active 2>/dev/null
  GITKB_ROOT="$TEST_KB_ROOT" git-kb commit -m "activate" tasks/test-1 2>/dev/null

  export SCRIPTS_DIR="${BATS_TEST_DIRNAME}/../plugin/scripts"

  # `git-kb code` works unless a test removes it: git-kb before 1.0.0 has it
  # built in, from 1.0.0 it runs this stub extension. The stub answers only the
  # hook's probe, `git-kb code --help`, so a changed probe fails the tests.
  mkdir -p "$TEST_DIR/ext-bin"
  cat > "$TEST_DIR/ext-bin/git-kb-code" <<'EOF'
#!/usr/bin/env bash
[ "$#" -eq 1 ] && [ "$1" = --help ]
EOF
  chmod +x "$TEST_DIR/ext-bin/git-kb-code"
  export PATH="$TEST_DIR/ext-bin:$PATH"
}

teardown_test_kb() {
  if [ -n "$TEST_DIR" ] && [ -d "$TEST_DIR" ]; then
    rm -rf "$TEST_DIR"
  fi
}

# Build a hook input JSON payload
build_hook_input() {
  local event="$1"
  local cwd="${2:-$TEST_KB_ROOT}"
  shift 2 || true

  # Base fields
  local json
  json=$(jq -n \
    --arg event "$event" \
    --arg cwd "$cwd" \
    --arg sid "test-session-$(date +%s)" \
    '{
      hook_event_name: $event,
      session_id: $sid,
      cwd: $cwd,
      transcript_path: "/tmp/test-transcript.jsonl"
    }')

  # Merge extra fields from remaining args (key=value pairs)
  for arg in "$@"; do
    local key="${arg%%=*}"
    local val="${arg#*=}"
    json=$(echo "$json" | jq --arg k "$key" --arg v "$val" '. + {($k): $v}')
  done

  echo "$json"
}

# Assert JSON output has hookSpecificOutput with correct eventName
assert_hook_output_valid() {
  local output="$1"
  local expected_event="$2"

  # Must be valid JSON
  if ! echo "$output" | jq empty 2>/dev/null; then
    echo "Output is not valid JSON: $output"
    return 1
  fi

  # Must have hookSpecificOutput
  local event_name
  event_name=$(echo "$output" | jq -r '.hookSpecificOutput.hookEventName // empty')
  [ "$event_name" = "$expected_event" ] || {
    echo "Expected hookEventName=$expected_event, got: $event_name"
    return 1
  }
}

# Assert output is a no-op (empty output, empty JSON, or no hookSpecificOutput)
assert_hook_noop() {
  local output="$1"
  # Empty output is valid noop
  [ -z "$output" ] && return 0
  [ "$output" = "{}" ] && return 0
  local has_hso
  has_hso=$(echo "$output" | jq -r 'has("hookSpecificOutput")' 2>/dev/null)
  [ "$has_hso" = "false" ] && return 0
  echo "Expected no-op, got: $output"
  return 1
}
