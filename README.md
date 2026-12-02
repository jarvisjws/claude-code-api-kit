# Claude Code with Fable

Use Claude Fable through an Anthropic API key in Claude Code, in the terminal and in VS Code.

中文版见 [README.zh.md](README.zh.md).

## What you need

- An Anthropic API key with access to Fable (given to you separately).
- Claude Code installed: <https://code.claude.com/docs/en/setup>
- For VS Code: the **Claude Code** extension (publisher: Anthropic).

The terminal `claude` and the VS Code extension read the same settings file (`~/.claude/settings.json`), so you configure once and both use Fable.

## 1. Store the key (macOS)

Keep the key in the Keychain, not in a file or your shell profile:

```bash
security add-generic-password -a "$USER" -s claude-fable-api-key -w
# paste the key when prompted
```

Check it works:

```bash
./scripts/check-key.sh
# OK: key works, model claude-fable-5-1 answered.
```

## 2. Point Claude Code at the key and the model

Add these two lines to `~/.claude/settings.json` (create the file if it does not exist; keep any other settings you already have):

```json
{
  "apiKeyHelper": "security find-generic-password -s claude-fable-api-key -w",
  "model": "claude-fable-5-1"
}
```

- `apiKeyHelper` runs that command to fetch the key each time; the key never sits in the settings file.
- `model` makes Fable the default. You can still switch inside a session with `/model`.

If you previously signed in to Claude Code with a Claude.ai subscription, run `/logout` once so the API key is used.

## 3. Verify

Terminal:

```bash
claude
```

Then type `/status`. You should see the API key as the auth source and `claude-fable-5-1` as the model.

VS Code: open the Claude Code panel, run `/status` the same way.

## Other systems

- **Linux / Windows**: there is no `security` command. Set `"apiKeyHelper"` to any command that prints the key (for example a password manager CLI), or set the environment variable `ANTHROPIC_API_KEY` before starting `claude`.
- **Without a helper**: `export ANTHROPIC_API_KEY=...` in the terminal works too; Claude Code asks once whether to use it.

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `/status` still shows a Claude.ai account | Run `/logout`, restart `claude`. |
| `HTTP 403` / `Request not allowed` | The network or region is not supported by Anthropic. Use a supported location. |
| `authentication_error` | Key is wrong or revoked. Re-run step 1, then `check-key.sh`. |
| `not_found_error` for the model | The key has no access to Fable. Ask for a key that does. |
| VS Code ignores the settings | Fully restart VS Code after editing `~/.claude/settings.json`. |

## Rules for the key

- This key is for the named users only. Do not share it further.
- Never commit it to a repository, paste it into chat, or put it in a project's `.claude/settings.json`.
- If it leaks, tell the key owner at once so it can be revoked.
