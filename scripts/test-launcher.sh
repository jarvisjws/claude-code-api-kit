#!/bin/bash
# End-to-end check of bin/claude-api in a throwaway home: install, VS Code hook, run, status, uninstall.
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
export CLAUDE_API_HOME="$TMP/api" CLAUDE_API_RC="$TMP/rc"
printf 'export KEEP=1\n' >"$CLAUDE_API_RC"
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

# The VS Code hook: set only while VS Code reads the environment, dropped in its terminals.
v=$(env -i HOME="$HOME" VSCODE_RESOLVING_ENVIRONMENT=1 /bin/zsh -c ". '$CLAUDE_API_RC'; echo \$CLAUDE_CONFIG_DIR")
check "hook sets the folder for VS Code" '[ "$v" = "$CLAUDE_API_HOME" ]'
v=$(env -i HOME="$HOME" /bin/zsh -c ". '$CLAUDE_API_RC'; echo \${CLAUDE_CONFIG_DIR:-unset}")
check "hook does nothing in normal shells" '[ "$v" = unset ]'
v=$(env -i HOME="$HOME" TERM_PROGRAM=vscode CLAUDE_CONFIG_DIR="$CLAUDE_API_HOME" /bin/zsh -c ". '$CLAUDE_API_RC'; echo \${CLAUDE_CONFIG_DIR:-unset}")
check "hook drops it in VS Code terminals" '[ "$v" = unset ]'
"$CLI" install --claude "$SRC" --key-command "$KEYCMD" >/dev/null
check "reinstall keeps one hook" '[ "$(grep -c "^# >>> claude-api >>>" "$CLAUDE_API_RC")" = 1 ]'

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

STATUS="$("$CLI" status)"
check "status reports key and hook" 'printf "%s" "$STATUS" | grep -q "readable" && printf "%s" "$STATUS" | grep -q "VS Code hook    ✔"'

"$CLI" uninstall >/dev/null
check "uninstall removes the hook and keeps other lines" '! grep -q "claude-api" "$CLAUDE_API_RC" && grep -q "export KEEP=1" "$CLAUDE_API_RC"'
check "uninstall removes settings, keeps history" '[ ! -f "$CLAUDE_API_HOME/settings.json" ] && [ -d "$CLAUDE_API_HOME/projects" ]'
"$CLI" -p hi >/dev/null 2>&1
check "refuses to run when not installed" '[ $? -ne 0 ]'

echo "$PASS passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
