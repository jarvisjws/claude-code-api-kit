#!/bin/bash
# End-to-end check of bin/claude-fable. Uses a throwaway config folder; spends a few cents.
#   scripts/test-launcher.sh            # uses `claude` on PATH
#   CLAUDE_FABLE_CLAUDE=/path/to/claude scripts/test-launcher.sh
set -uo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
LAUNCHER="$HERE/bin/claude-fable"
MODEL="${CLAUDE_FABLE_MODEL:-claude-fable-5-2}"
TMP="$(mktemp -d)"; WORK="$(mktemp -d)"
trap 'rm -rf "$TMP" "$WORK"' EXIT
export CLAUDE_FABLE_HOME="$TMP/cfg"
PASS=0; FAILED=0
ok()  { echo "PASS  $1"; PASS=$((PASS+1)); }
bad() { echo "FAIL  $1"; FAILED=$((FAILED+1)); }

# 1. No key: refuses, creates nothing.
if CLAUDE_FABLE_KEY_COMMAND=true "$LAUNCHER" -p hi >/dev/null 2>&1 || [ -d "$TMP/cfg" ]; then
  bad "refuses to start without a key"
else
  ok "refuses to start without a key"
fi

# 2. Real run: subagent asks for another model, tools must not see the key.
(cd "$WORK" && ANTHROPIC_API_KEY=outside-key ANTHROPIC_MODEL=claude-opus-5-5 "$LAUNCHER" -p \
  'Do two steps. 1) Run this exact bash command and report only its number: env | grep -c -E "^(ANTHROPIC_AUTH_TOKEN|ANTHROPIC_API_KEY)=" ; 2) Use the Agent tool with model "opus" and subagent_type "general-purpose" asking it to reply with the single word PONG, and report its reply.' \
  --allowedTools "Bash,Agent" --output-format json >"$TMP/out.json" 2>"$TMP/err.txt")
OUT="$(tr -d '\n' <"$TMP/out.json")"

case "$OUT" in *'"is_error":false'*) ok "starts and answers without any login" ;; *) bad "starts and answers (see stderr below)"; cat "$TMP/err.txt" ;; esac
case "$OUT" in *PONG*) ok "subagent ran" ;; *) bad "subagent ran" ;; esac
USED="$(printf '%s' "$OUT" | sed -n 's/.*"modelUsage":{\(.*\)/\1/p' | grep -o '"claude-[a-z0-9-]*"' | sort -u | tr '\n' ' ')"
if [ "$USED" = "\"$MODEL\" " ]; then ok "only $MODEL used (subagent asked for opus)"; else bad "models used: $USED"; fi
if printf '%s' "$OUT" | grep -q -E 'result":"[^"]*\b0\b'; then ok "key not visible to Claude's tools"; else bad "key may be visible to tools: check result"; fi
# Claude Code keeps one folder per working directory; the account folder must not get one.
if ls "$HOME/.claude/projects" 2>/dev/null | grep -q -- "$(basename "$WORK")"; then
  bad "session left a trace in ~/.claude (account)"
else
  ok "nothing written to ~/.claude (account)"
fi
[ -d "$TMP/cfg/projects" ] && ok "session kept in its own config folder" || bad "session not in its own config folder"

echo "$PASS passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
