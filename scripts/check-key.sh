#!/bin/bash
# Check that the API key works on the API address and the model answers. The key is never printed.
#   scripts/check-key.sh [model]
set -euo pipefail

MODEL="${1:-${CLAUDE_API_MODEL:-claude-fable-5-2}}"
BASE_URL="${CLAUDE_API_BASE_URL:-https://aimasscloud.com}"
KEY_COMMAND="${CLAUDE_API_KEY_COMMAND:-$( [ -f "$HOME/.claude-api/config" ] && . "$HOME/.claude-api/config"; echo "${KEY_COMMAND:-security find-generic-password -s claude-api-key -w}")}"
KEY="$(bash -c "$KEY_COMMAND" 2>/dev/null || true)"
[ -n "$KEY" ] || { echo "No key found. Store it first (see README)." >&2; exit 1; }

BODY=$(mktemp)
trap 'rm -f "$BODY"' EXIT
STATUS=$(curl -sS -m 60 -o "$BODY" -w '%{http_code}' "${BASE_URL%/}/v1/messages" \
  -H "x-api-key: $KEY" \
  -H "anthropic-version: 2023-06-01" \
  -H "content-type: application/json" \
  -d "{\"model\":\"$MODEL\",\"max_tokens\":16,\"messages\":[{\"role\":\"user\",\"content\":\"Reply with OK.\"}]}")

if [ "$STATUS" = "200" ]; then
  echo "OK: key works, model $(tr -d '\n' < "$BODY" | sed -n 's/.*"model": *"\([^"]*\)".*/\1/p') answered."
else
  echo "Failed (HTTP $STATUS):" >&2
  tr -d '\n' < "$BODY" | sed -n 's/.*"message": *"\([^"]*\)".*/  \1/p' >&2; echo >&2
  exit 1
fi
