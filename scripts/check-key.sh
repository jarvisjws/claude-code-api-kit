#!/bin/bash
# Check that the Anthropic API key works and can reach the Fable model.
# The key is read from ANTHROPIC_API_KEY, or from the macOS Keychain item
# "claude-fable-api-key". It is never printed.
set -euo pipefail

MODEL="${1:-claude-fable-5-1}"
KEY="${ANTHROPIC_API_KEY:-}"
if [ -z "$KEY" ] && command -v security >/dev/null; then
  KEY="$(security find-generic-password -s claude-fable-api-key -w 2>/dev/null || true)"
fi
if [ -z "$KEY" ]; then
  echo "No key found. Set ANTHROPIC_API_KEY or store it in the Keychain (see README)." >&2
  exit 1
fi

BODY=$(mktemp)
trap 'rm -f "$BODY"' EXIT
STATUS=$(curl -sS -o "$BODY" -w '%{http_code}' https://api.anthropic.com/v1/messages \
  -H "x-api-key: $KEY" \
  -H "anthropic-version: 2023-06-01" \
  -H "content-type: application/json" \
  -d "{\"model\":\"$MODEL\",\"max_tokens\":16,\"messages\":[{\"role\":\"user\",\"content\":\"Reply with OK.\"}]}")

if [ "$STATUS" = "200" ]; then
  echo "OK: key works, model $(tr -d '\n' < "$BODY" | sed -n 's/.*"model": *"\([^"]*\)".*/\1/p') answered."
else
  echo "Failed (HTTP $STATUS):" >&2
  tr -d '\n' < "$BODY" | sed -n 's/.*"message": *"\([^"]*\)".*/  \1/p' >&2; echo >&2
  [ "$STATUS" = "403" ] && echo "  HTTP 403 usually means this network or region is not allowed by Anthropic." >&2
  exit 1
fi
