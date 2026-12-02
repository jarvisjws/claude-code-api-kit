# Claude Code API Kit

用 API Key 在 Claude Code 里使用 **Claude Fable 5.2\***：VS Code 的智能体面板（Claude Code 模式）、Claude 扩展、终端都能用。不需要 Claude 账号，不登录。

它是**加在**你现有用法旁边的：VS Code 经 GitHub Copilot 提供的 Claude 模型、你登录的 Claude 账号，都照常可用。

English: [README.md](README.md)

## 做了什么

所有设置放在独立目录 `~/.claude-api`。Claude Code 每个会话只读一个配置目录，所以用默认目录（`~/.claude`）的一切都不受影响。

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

1. 写好 `~/.claude-api`（设置、自己的 Claude Code、改动记录）；
2. 在 shell 配置文件（`~/.zshrc`）里加一段带标记的内容，只在 VS Code 启动时生效，让 VS Code 也读取 `~/.claude-api`；
3. 如果有 `~/.local/bin`，把命令链接为 `~/.local/bin/claude-api`。

然后**完全退出 VS Code，再从 Dock 打开**（不要在终端里用 `code` 打开）。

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
| `claude-api uninstall` | 全部撤销；历史记录保留在 `~/.claude-api`（`--purge` 连同钥匙串条目一起删除） |

`install` 可选参数：`--base-url`、`--model`、`--label`、`--key-command <输出 Key 的命令>`、`--no-vscode`。

## 常见问题

| 现象 | 处理 |
| --- | --- |
| VS Code 列表里没有 Claude Fable 5.2\* | 完全退出 VS Code，再从 Dock 打开。`claude-api status` 会显示 VS Code 是否读到了设置。 |
| `no API key` | 重新运行 `claude-api install`。 |
| `authentication_error`／HTTP 401 | Key 错误或已吊销：`security delete-generic-password -s claude-api-key`，再 `claude-api install`。 |

## Key 使用规则

- 只限指定的使用者，不再转给他人。
- 不提交进仓库，不贴进聊天，不写进任何设置文件。
- 一旦泄露，马上告诉 Key 的持有人吊销。
