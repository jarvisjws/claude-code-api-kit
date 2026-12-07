# Claude Code API Kit

Use **Claude Fable 5.2\*** in Claude Code with an API key — in VS Code's agent panel (Claude Code mode), the Claude extension and the terminal. No Claude account or login needed.

It is **added next to** what you already have: Claude models that VS Code provides through GitHub Copilot, and any Claude account you sign in to, keep working as before.

中文版见 [README.zh.md](README.zh.md).

## What it does

All settings live in their own folder, `~/.claude-vscode-api`. Claude Code reads exactly one config folder per session, so nothing that uses the normal folder (`~/.claude`) is affected.

| Where | How you use it |
| --- | --- |
| VS Code agent panel → Claude Code | pick **Claude Fable 5.2\*** in the model list (the Copilot-provided models are still there) |
| Claude extension for VS Code | open it as usual |
| Terminal | `claude-api` (your normal `claude` is unchanged) |

In API mode:

- Only the one model is used: the main chat, subagents (even when they ask for `opus` or `haiku`) and background tasks; any other model is refused.
- The key is fetched from the Keychain when needed; it is not stored in a file and the commands Claude runs cannot see it.
- Without a key it refuses to start rather than falling back to anything else.
- `claude-api` uses its own copy of Claude Code, never whatever `claude` is on your PATH.

## You need

- The API key you were given.
- VS Code (for the panel and the extension) and Node.js / npm (to install API mode's own Claude Code).

## Install

```bash
./bin/claude-api install
```

It asks for the key once (stored in the Keychain as `claude-api-key`, not shown on screen), then:

1. writes `~/.claude-vscode-api` (settings, its own Claude Code, a record of what was changed);
2. installs a login item (`~/Library/LaunchAgents/local.claude-api.config-dir.plist`) that sets the session variable `CLAUDE_CONFIG_DIR=~/.claude-vscode-api` at every login, so VS Code's Claude agent and the Claude extension read that folder however VS Code is opened; launchers that pick their own folder are not affected (an older `~/.zshrc` block is removed);
3. links the command to `~/.local/bin/claude-api` if that folder exists.

Then **quit VS Code completely and open it again** (Dock, Finder or `code` in a terminal).

Check everything:

```bash
claude-api status
./scripts/check-key.sh        # the key and the model answer
```

## Day to day

| Command | |
| --- | --- |
| `claude-api` | start Claude Code in API mode in the terminal |
| `claude-api status` | everything this kit touched, and whether it works |
| `claude-api update` | update API mode's own Claude Code |
| `claude-api install` | run again after changing the key or options |
| `claude-api uninstall` | undo everything; history stays in `~/.claude-vscode-api` (`--purge` deletes it and the Keychain item) |
| `claude-api key` | print only the key (for `apiKeyHelper` or another launcher) |
| `claude-api config` | print JSON: `interface` (now 1), `base_url`, `default_model`, `models`; `interface` goes up on incompatible changes |
| `claude-api vscode-images on\|off\|status` | let the VS Code agent attach images to these models (VS Code marks them as no-image; one value is changed, undo with `off`; run `on` again after a VS Code update), then quit and reopen VS Code |

Options for `install`: `--base-url`, `--model`, `--label`, `--key-command <command that prints the key>`, `--no-vscode`.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Claude Fable 5.2\* not in the VS Code list | Quit VS Code fully and open it again. `claude-api status` shows whether the login item and session variable are in place. |
| `no API key` | Run `claude-api install` again. |
| `authentication_error` / HTTP 401 | Key wrong or revoked: `security delete-generic-password -s claude-api-key`, then `claude-api install`. |

## Rules for the key

- Only for the named users. Do not pass it on.
- Never commit it, paste it into chat, or write it into a settings file.
- If it leaks, tell the key owner at once so it can be revoked.
