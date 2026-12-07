# Claude Code API Kit

用 API Key 在 Claude Code 里使用 **Claude Fable 5.2\***：VS Code 的智能体面板（Claude Code 模式）、Claude 扩展、终端都能用。不需要 Claude 账号，不登录。

它是**加在**你现有用法旁边的：VS Code 经 GitHub Copilot 提供的 Claude 模型、你登录的 Claude 账号，都照常可用。

English: [README.md](README.md)

## 做了什么

所有设置放在独立目录 `~/.claude-vscode-api`。Claude Code 每个会话只读一个配置目录，所以用默认目录（`~/.claude`）的一切都不受影响。

| 在哪用 | 怎么用 |
| --- | --- |
| VS Code 智能体面板 → Claude Code | 模型列表里选 **Claude Fable 5.2\***（Copilot 提供的模型仍在） |
| VS Code 的 Claude 扩展 | 照常打开 |
| 终端 | `claude-api`（原来的 `claude` 不变） |

API 模式下：

- 只用这一个模型：主对话、子智能体（即使指定 `opus`、`haiku`）、后台任务都用它，其他模型一律拒绝。
- Key 需要时从钥匙串读取，不写进文件，Claude 执行的命令也看不到。
- 没有 Key 就拒绝启动，不会退回其他方式。
- `claude-api` 使用自己的一份 Claude Code，从不使用 PATH 里的 `claude`。

## 需要准备

- 发给你的 API Key。
- VS Code（用面板和扩展时），以及 Node.js／npm（用来安装 API 模式自己的 Claude Code）。

## 安装

```bash
./bin/claude-api install
```

它会让你粘贴一次 Key（存进钥匙串，名为 `claude-api-key`，屏幕不显示），然后：

1. 写好 `~/.claude-vscode-api`（设置、自己的 Claude Code、改动记录）；
2. 装一个登录项（`~/Library/LaunchAgents/local.claude-api.config-dir.plist`），每次登录时设好系统环境变量 `CLAUDE_CONFIG_DIR=~/.claude-vscode-api`，让 VS Code 的 Claude 智能体与 Claude 扩展都读这个目录——不论 VS Code 怎么打开；自行指定目录的启动器不受影响（旧版装在 `~/.zshrc` 的片段会被移除）；
3. 如果有 `~/.local/bin`，把命令链接为 `~/.local/bin/claude-api`。

然后**完全退出 VS Code，再打开**（Dock、Finder 或终端 `code` 都可以）。

检查：

```bash
claude-api status
./scripts/check-key.sh        # Key 与模型能正常应答
```

## 日常

| 命令 | |
| --- | --- |
| `claude-api` | 在终端以 API 模式启动 Claude Code |
| `claude-api status` | 列出本工具改过的所有地方及是否正常 |
| `claude-api update` | 更新 API 模式自己的 Claude Code |
| `claude-api install` | 换 Key 或改选项后再运行一次 |
| `claude-api uninstall` | 全部撤销；历史记录保留在 `~/.claude-vscode-api`（`--purge` 连同钥匙串条目一起删除） |
| `claude-api key` | 只输出 Key（供 `apiKeyHelper` 或其他启动器调用） |
| `claude-api config` | 输出 JSON：`interface`（现为 1）、`base_url`、`default_model`、`models`；格式不兼容地改动时 `interface` 加一 |
| `claude-api vscode-images on\|off\|status` | 让 VS Code 智能体能给这些模型附图（VS Code 把它们标成不支持图片；只改一个值，`off` 撤销；VS Code 更新后再运行一次 `on`），然后完全退出并重开 VS Code |

`install` 可选参数：`--base-url`、`--model`、`--label`、`--key-command <输出 Key 的命令>`、`--no-vscode`。

## 常见问题

| 现象 | 处理 |
| --- | --- |
| VS Code 列表里没有 Claude Fable 5.2\* | 完全退出 VS Code 再打开。`claude-api status` 会显示登录项与系统环境变量是否就绪。 |
| `no API key` | 重新运行 `claude-api install`。 |
| `authentication_error`／HTTP 401 | Key 错误或已吊销：`security delete-generic-password -s claude-api-key`，再 `claude-api install`。 |

## Key 使用规则

- 只限指定的使用者，不再转给他人。
- 不提交进仓库，不贴进聊天，不写进任何设置文件。
- 一旦泄露，马上告诉 Key 的持有人吊销。
