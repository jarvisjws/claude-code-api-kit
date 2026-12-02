# Claude Code with Fable (API key, no login)

Run Claude Code on Claude Fable with an API key. No Claude account and no login are needed, and the session uses only the one model you were given.

中文版见 [README.zh.md](README.zh.md).

## What you get

- `claude-fable`: a command that starts Claude Code in API mode.
  - Its own config folder (`~/.claude-fable`), so it never mixes with a Claude account you may also use. Your normal `claude` is unaffected.
  - Locked to one model (`claude-fable-5-2`). The main chat, subagents (even when they ask for `opus` or `haiku`) and background tasks all use it; any other model is refused.
  - The key is read from the Keychain each time. It is not stored in any file and is not visible to the commands Claude runs.
  - Refuses to start if the key is missing, instead of falling back to anything else.
- `scripts/check-key.sh`: checks the key and the model.
- `scripts/test-launcher.sh`: end-to-end check of all of the above.

## You need

- The API key and API address you were given (the address defaults to `https://aimasscloud.com`).
- Claude Code installed: <https://code.claude.com/docs/en/setup>
- macOS (for Linux / Windows see below).

## Setup

**1. Store the key in the Keychain**

```bash
security add-generic-password -a "$USER" -s claude-fable-api-key -w
```

Paste the key when asked (twice); it is not shown on screen.

**2. Check the key**

```bash
./scripts/check-key.sh
# OK: key works, model claude-fable-5-2 answered.
```

**3. Install the command**

```bash
mkdir -p ~/.local/bin
cp bin/claude-fable ~/.local/bin/
# make sure ~/.local/bin is on your PATH
```

**4. Start**

```bash
claude-fable
```

The first start asks for a color theme and whether you trust the folder; there is no login step. The top line shows `claude-fable-5-2 · API Usage Billing`. Type `/status` to see `Auth token: apiKeyHelper`, the API address and the model.

Optional: `./scripts/test-launcher.sh` runs the full check (a few cents of usage).

## Options

Set these environment variables before `claude-fable` if needed:

| Variable | Default | Meaning |
| --- | --- | --- |
| `CLAUDE_FABLE_BASE_URL` | `https://aimasscloud.com` | API address |
| `CLAUDE_FABLE_MODEL` | `claude-fable-5-2` | the only model allowed |
| `CLAUDE_FABLE_KEY_COMMAND` | Keychain item `claude-fable-api-key` | command that prints the key |
| `CLAUDE_FABLE_HOME` | `~/.claude-fable` | config folder for this mode |

**Linux / Windows (WSL)**: there is no Keychain. Point `CLAUDE_FABLE_KEY_COMMAND` at any command that prints the key, e.g. a password manager CLI (`pass show claude-fable`).

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `no API key found` | Step 1 was not done, or the Keychain item has a different name. |
| `Model "claude-fable-5-2" isn't recognized` warning | Harmless: the model is newer than your Claude Code. It still works; context is assumed to be 200k tokens. |
| `authentication_error` / HTTP 401 | Key wrong or revoked. Redo step 1, then `check-key.sh`. |
| model `not_found` | The key has no access to that model. |

## Rules for the key

- Only for the named users. Do not pass it on.
- Never commit it, paste it into chat, or write it into any settings file.
- If it leaks, tell the key owner at once so it can be revoked.
