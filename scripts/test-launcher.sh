#!/bin/bash
# End-to-end check of bin/claude-api in a throwaway home: install, VS Code folder, key/config, run, status, uninstall.
# Spends a few cents. Needs an installed Claude Code program to link to:
#   CLAUDE_API_TEST_CLAUDE=/path/to/claude CLAUDE_API_TEST_KEY_COMMAND='…' scripts/test-launcher.sh
set -uo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
CLI="$HERE/bin/claude-api"
SRC="${CLAUDE_API_TEST_CLAUDE:?set CLAUDE_API_TEST_CLAUDE to a claude program}"
KEYCMD="${CLAUDE_API_TEST_KEY_COMMAND:-security find-generic-password -s claude-api-key -w}"
MODEL=claude-fable-5-2
TMP="$(mktemp -d)"; WORK="$(mktemp -d)"
trap 'rm -rf "$TMP" "$WORK"' EXIT
export CLAUDE_API_HOME="$TMP/api" CLAUDE_API_RC="$TMP/rc" CLAUDE_API_AGENTS="$TMP/agents" CLAUDE_API_NO_LAUNCHCTL=1
printf 'export KEEP=1\n# >>> claude-api >>>\nold hook\n# <<< claude-api <<<\n' >"$CLAUDE_API_RC"
PASS=0; FAILED=0
ok()  { echo "PASS  $1"; PASS=$((PASS+1)); }
bad() { echo "FAIL  $1"; FAILED=$((FAILED+1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# Install refuses without a key and leaves no settings.
"$CLI" install --claude "$SRC" --key-command true >/dev/null 2>&1
check "install refuses without a key" '[ ! -f "$CLAUDE_API_HOME/settings.json" ]'

"$CLI" install --claude "$SRC" --key-command "$KEYCMD" >/dev/null
check "install writes settings, config and manifest" '[ -f "$CLAUDE_API_HOME/settings.json" ] && [ -f "$CLAUDE_API_HOME/config" ] && [ -f "$CLAUDE_API_HOME/install.json" ]'
check "settings lock the model" 'grep -q "\"availableModels\": \[\"$MODEL\"\]" "$CLAUDE_API_HOME/settings.json"'

# VS Code: a login-time launchd variable replaces the old shell-file hook.
AGENT="$CLAUDE_API_AGENTS/local.claude-api.config-dir.plist"
check "VS Code folder set at login" 'plutil -lint "$AGENT" >/dev/null && grep -q "$CLAUDE_API_HOME" "$AGENT"'
check "old shell hook removed, other lines kept" '! grep -q "claude-api" "$CLAUDE_API_RC" && grep -q "export KEEP=1" "$CLAUDE_API_RC"'
check "key prints only the key" '[ "$("$CLI" key)" = "$(bash -c "$KEYCMD")" ]'
check "config is JSON, interface 1" '"$CLI" config | /usr/bin/python3 -c "import json,sys; d=json.load(sys.stdin); sys.exit(0 if d[\"interface\"]==1 and d[\"default_model\"] else 1)"'

# A `claude` on PATH (e.g. an account entry) must never be used.
mkdir -p "$TMP/path" && printf '#!/bin/sh\necho ACCOUNT-CLAUDE\n' >"$TMP/path/claude" && chmod +x "$TMP/path/claude"

# Real run: outside settings and a subagent asking for opus must not change the model; tools must not see the key.
(cd "$WORK" && PATH="$TMP/path:$PATH" ANTHROPIC_API_KEY=outside ANTHROPIC_BASE_URL=http://127.0.0.1:9 ANTHROPIC_MODEL=claude-opus-5-5 "$CLI" -p \
  'Do two steps. 1) Run this exact bash command and report only its number: env | grep -c -E "^(ANTHROPIC_AUTH_TOKEN|ANTHROPIC_API_KEY)=" ; 2) Use the Agent tool with model "opus" and subagent_type "general-purpose" asking it to reply with the single word PONG, and report its reply.' \
  --allowedTools "Bash,Agent" --output-format json >"$TMP/out.json" 2>"$TMP/err.txt")
OUT="$(tr -d '\n' <"$TMP/out.json")"
case "$OUT" in *ACCOUNT-CLAUDE*) bad "used the claude on PATH" ;; *'"is_error":false'*) ok "runs its own Claude Code, no login" ;; *) bad "run failed"; head -5 "$TMP/err.txt" ;; esac
case "$OUT" in *PONG*) ok "subagent ran" ;; *) bad "subagent ran" ;; esac
USED="$(printf '%s' "$OUT" | sed -n 's/.*"modelUsage":{\(.*\)/\1/p' | grep -o '"claude-[a-z0-9-]*"' | sort -u | tr '\n' ' ')"
check "only $MODEL used (subagent asked for opus)" '[ "$USED" = "\"$MODEL\" " ]'
check "key not visible to Claude's tools" 'printf "%s" "$OUT" | grep -q -E "result\":\"[^\"]*\b0\b"'
check "nothing written to ~/.claude (account)" '! ls "$HOME/.claude/projects" 2>/dev/null | grep -q -- "$(basename "$WORK")"'
check "session kept in its own folder" '[ -d "$CLAUDE_API_HOME/projects" ]'

# Several models: a 1M model gets [1m] so an older Claude Code doesn't compact it at 200K.
printf 'MODELS=%q\n' 'fable=claude-fable-5-2|Fable*|1000000;sonnet=claude-sonnet-5-5|Sonnet*|200000' >>"$CLAUDE_API_HOME/config"
"$CLI" install --claude "$SRC" --key-command "$KEYCMD" >/dev/null
check "1M model declared with [1m], others unchanged" '/usr/bin/python3 -c "import json,sys; e=json.load(open(sys.argv[1]))[\"env\"]; sys.exit(0 if e[\"ANTHROPIC_DEFAULT_FABLE_MODEL\"]==\"claude-fable-5-2[1m]\" and e[\"ANTHROPIC_DEFAULT_SONNET_MODEL\"]==\"claude-sonnet-5-5\" else 1)" "$CLAUDE_API_HOME/settings.json"'
check "config keeps the plain model id" '"$CLI" config | grep -q "\"claude-fable-5-2\"" && ! "$CLI" config | grep -q "\[1m\]"'

STATUS="$("$CLI" status)"
check "status reports key and VS Code folder" 'printf "%s" "$STATUS" | grep -q "readable" && printf "%s" "$STATUS" | grep -q "VS Code folder"'

"$CLI" uninstall >/dev/null
check "uninstall removes the login item and keeps the shell file" '[ ! -f "$AGENT" ] && grep -q "export KEEP=1" "$CLAUDE_API_RC"'
check "uninstall removes settings, keeps history" '[ ! -f "$CLAUDE_API_HOME/settings.json" ] && [ -d "$CLAUDE_API_HOME/projects" ]'
"$CLI" -p hi >/dev/null 2>&1
check "refuses to run when not installed" '[ $? -ne 0 ]'

echo "$PASS passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
