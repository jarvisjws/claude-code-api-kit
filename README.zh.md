# 在 Claude Code 中使用 Fable

用 Anthropic API Key，在终端和 VS Code 的 Claude Code 里使用 Claude Fable。

English: [README.md](README.md)

## 需要准备

- 一把有 Fable 权限的 Anthropic API Key（另行发给你）。
- 已安装 Claude Code：<https://code.claude.com/docs/en/setup>
- VS Code 用户：安装 **Claude Code** 扩展（发布者 Anthropic）。

终端的 `claude` 和 VS Code 扩展读同一个设置文件 `~/.claude/settings.json`，配一次，两边都用 Fable。

## 1. 保存 Key（macOS）

Key 放进钥匙串，不写进文件或 shell 配置：

```bash
security add-generic-password -a "$USER" -s claude-fable-api-key -w
# 按提示粘贴 Key
```

检查能否使用：

```bash
./scripts/check-key.sh
# OK: key works, model claude-fable-5-1 answered.
```

## 2. 让 Claude Code 使用这把 Key 和 Fable

在 `~/.claude/settings.json` 中加入下面两行（文件不存在就新建；已有的其他设置保留）：

```json
{
  "apiKeyHelper": "security find-generic-password -s claude-fable-api-key -w",
  "model": "claude-fable-5-1"
}
```

- `apiKeyHelper`：每次用这条命令取 Key，设置文件里不出现 Key。
- `model`：默认用 Fable；会话中仍可用 `/model` 切换。

如果之前用 Claude.ai 订阅账号登录过 Claude Code，先执行一次 `/logout`，才会改用 API Key。

## 3. 验证

终端运行 `claude`，输入 `/status`：认证来源应为 API Key，模型为 `claude-fable-5-1`。

VS Code：打开 Claude Code 面板，同样输入 `/status`。

## 其他系统

- **Linux / Windows**：没有 `security` 命令。把 `apiKeyHelper` 换成任何能输出 Key 的命令（如密码管理器的命令行），或在启动 `claude` 前设置环境变量 `ANTHROPIC_API_KEY`。
- **不用 helper**：终端里 `export ANTHROPIC_API_KEY=...` 也可以，Claude Code 首次会问是否使用。

## 常见问题

| 现象 | 原因／处理 |
| --- | --- |
| `/status` 仍显示 Claude.ai 账号 | 执行 `/logout`，重启 `claude`。 |
| `HTTP 403` / `Request not allowed` | 所在网络或地区不在 Anthropic 支持范围，换到支持的地区使用。 |
| `authentication_error` | Key 错误或已吊销。重做第 1 步，再跑 `check-key.sh`。 |
| 模型报 `not_found_error` | 这把 Key 没有 Fable 权限，换一把有权限的。 |
| VS Code 没生效 | 改完 `~/.claude/settings.json` 后完全重启 VS Code。 |

## Key 使用规则

- 只限指定的使用者，不再转给他人。
- 不提交进任何仓库，不贴进聊天，不写进项目里的 `.claude/settings.json`。
- 一旦泄露，马上告诉 Key 的持有人吊销。
