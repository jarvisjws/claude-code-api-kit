#!/bin/bash
# Offline check of `claude-api vscode-images` on a copy of VS Code's agent host; the real app is not touched.
#   CLAUDE_API_TEST_AGENT_HOST=/path/to/agentHostMain.js scripts/test-vscode-images.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"; CLI="$HERE/bin/claude-api"
SRC="${CLAUDE_API_TEST_AGENT_HOST:-/Applications/Visual Studio Code.app/Contents/Resources/app/out/vs/platform/agentHost/node/agentHostMain.js}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export CLAUDE_API_HOME="$TMP/api" CLAUDE_API_VSCODE_APP="$TMP/VS Code.app"
JS="$CLAUDE_API_VSCODE_APP/Contents/Resources/app/out/vs/platform/agentHost/node/agentHostMain.js"
mkdir -p "$(dirname "$JS")" "$CLAUDE_API_HOME" && cp "$SRC" "$JS" && "$CLI" vscode-images off >/dev/null
ORIG="$(shasum "$JS" | cut -d' ' -f1)"; cp "$JS" "$TMP/orig"
PASS=0; FAILED=0
check() { if eval "$2"; then echo "PASS  $1"; PASS=$((PASS+1)); else echo "FAIL  $1"; FAILED=$((FAILED+1)); fi; }
check "status reads off" '"$CLI" vscode-images status | grep -q ": off$"'
"$CLI" vscode-images on >/dev/null
check "on flips exactly one byte" '[ "$(cmp -l "$JS" "$TMP/orig" | wc -l | tr -d " ")" = 1 ] && "$CLI" vscode-images status | grep -q ": on$"'
check "on again changes nothing" '"$CLI" vscode-images on | grep -q ": on$"'
"$CLI" vscode-images off >/dev/null
check "off restores the original bytes" '[ "$(shasum "$JS" | cut -d" " -f1)" = "$ORIG" ]'
printf 'unrelated' >"$JS"
check "unknown version is refused, file unchanged" '! "$CLI" vscode-images on 2>/dev/null && [ "$(cat "$JS")" = unrelated ]'
check "bad action is refused" '! "$CLI" vscode-images maybe 2>/dev/null'
echo "$PASS passed, $FAILED failed"; [ "$FAILED" -eq 0 ]
