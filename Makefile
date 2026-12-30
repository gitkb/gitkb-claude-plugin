CLAUDE_PLUGIN_VALIDATE ?= claude plugin validate
CLAUDE_PLUGIN_VALIDATE_STANDALONE ?= claude-plugin-validate

.PHONY: all lint lint-json lint-policy lint-directory lint-validate validate validate-marketplace validate-plugin validate-standalone diff-check release-check clean

all: lint

lint: lint-json lint-policy lint-directory lint-validate
	@echo "All checks passed."

lint-json:
	@echo "Checking marketplace.json is valid JSON..."
	@jq empty .claude-plugin/marketplace.json
	@echo "Checking plugin.json is valid JSON..."
	@jq empty plugin/.claude-plugin/plugin.json

lint-policy:
	@echo "Checking plugin does not require MCP for first value..."
	@test ! -f plugin/.mcp.json
	@! jq -e 'has("mcpServers")' plugin/.claude-plugin/plugin.json >/dev/null
	@echo "Checking plugin does not vendor duplicated command surface..."
	@test ! -d plugin/commands || [ -z "$$(find plugin/commands -type f -print -quit)" ]

# The Claude plugin directory's rules for organizations that aren't Verified:
# https://claude.com/docs/plugins/pre-submission-checklist
lint-directory:
	@echo "Checking plugin ships only its manifest, icon, license, README and skills..."
	@extra=$$(find plugin ! -type d ! \( -type f \( \
		-path plugin/.claude-plugin/plugin.json -o -path plugin/.claude-plugin/icon.png \
		-o -path plugin/LICENSE -o -path plugin/README.md -o -path 'plugin/skills/*/SKILL.md' \) \)); \
	[ -z "$$extra" ] || { echo "FAIL: not allowed in the plugin:"; echo "$$extra"; exit 1; }
	@! jq -e 'has("hooks")' plugin/.claude-plugin/plugin.json >/dev/null
	@echo "Checking plugin text shows no install or download command..."
	@! grep -rnE --include='*.md' '(brew|npm|pip|cargo) install|curl |wget |npx |uvx ' plugin
	@echo "Checking skills run no inline shell..."
	@! grep -rnF --include='*.md' '!`' plugin
	@echo "Checking icon is a square PNG, 512 to 2048 px, under 2 MB..."
	@file plugin/.claude-plugin/icon.png | awk '/PNG image data/ { \
		match($$0, /[0-9]+ x [0-9]+/); split(substr($$0, RSTART, RLENGTH), d, " x "); \
		ok = (d[1] == d[2] && d[1] >= 512 && d[1] <= 2048) } \
		END { if (!ok) { print "FAIL: icon.png is not a square PNG of 512 to 2048 px"; exit 1 } }'
	@test "$$(wc -c < plugin/.claude-plugin/icon.png)" -lt 2000000

lint-validate:
	@if command -v claude >/dev/null 2>&1; then \
		echo "Validating plugin manifest with Claude CLI..."; \
		$(CLAUDE_PLUGIN_VALIDATE) plugin; \
	else \
		echo "Skipping plugin validation (claude CLI not available)"; \
	fi

validate: validate-marketplace validate-plugin

validate-marketplace:
	$(CLAUDE_PLUGIN_VALIDATE) .

validate-plugin:
	$(CLAUDE_PLUGIN_VALIDATE) plugin

validate-standalone:
	$(CLAUDE_PLUGIN_VALIDATE_STANDALONE) plugin

diff-check:
	git diff --check

release-check: lint validate diff-check

clean:
	@echo "Nothing to clean."
