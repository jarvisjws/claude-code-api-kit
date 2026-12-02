# 在 Claude Code 中使用 Fable（API Key，不登录）

用 API Key 让 Claude Code 跑在 Claude Fable 上。不需要 Claude 账号、不登录，整个会话只用给定的那一个模型。

English: [README.md](README.md)

## 包含什么

- `claude-fable`：以 API 方式启动 Claude Code 的命令。
  - 独立配置目录 `~/.claude-fable`，和你可能在用的 Claude 账号互不干扰；原来的 `claude` 不受影响。
  - 锁定一个模型（`claude-fable-5-2`）：主对话、子智能体（即使指定 `opus`、`haiku`）、后台任务都用它；其他模型一律拒绝。
  - Key 每次从钥匙串读取，不写进任何文件，Claude 执行的命令也看不到它。
  - 没有 Key 就拒绝启动，不会退回其他方式。
- `scripts/check-key.sh`：检查 Key 和模型是否可用。
- `scripts/test-launcher.sh`：端到端检查以上各项。

## 需要准备

- 发给你的 API Key 和 API 地址（地址默认 `https://aimasscloud.com`）。
- 已安装 Claude Code：<https://code.claude.com/docs/en/setup>
- macOS（Linux／Windows 见下文）。

## 配置

**1. 把 Key 存进钥匙串**

```bash
security add-generic-password -a "$USER" -s claude-fable-api-key -w
```

按提示粘贴 Key（要粘贴两次），屏幕上不会显示。

**2. 检查 Key**

```bash
./scripts/check-key.sh
# OK: key works, model claude-fable-5-2 answered.
```

**3. 安装命令**

```bash
mkdir -p ~/.local/bin
cp bin/claude-fable ~/.local/bin/
# 确认 ~/.local/bin 在 PATH 里
```

**4. 启动**

```bash
claude-fable
```

首次启动会让你选配色、确认是否信任当前文件夹，没有登录步骤。顶部显示 `claude-fable-5-2 · API Usage Billing`。输入 `/status` 可看到 `Auth token: apiKeyHelper`、API 地址和模型。

可选：运行 `./scripts/test-launcher.sh` 做完整检查（会消耗几美分）。

## 可调整的设置

需要时在运行 `claude-fable` 前设置这些环境变量：

| 变量 | 默认值 | 含义 |
| --- | --- | --- |
| `CLAUDE_FABLE_BASE_URL` | `https://aimasscloud.com` | API 地址 |
| `CLAUDE_FABLE_MODEL` | `claude-fable-5-2` | 唯一允许的模型 |
| `CLAUDE_FABLE_KEY_COMMAND` | 钥匙串条目 `claude-fable-api-key` | 输出 Key 的命令 |
| `CLAUDE_FABLE_HOME` | `~/.claude-fable` | 本模式的配置目录 |

**Linux／Windows（WSL）**：没有钥匙串。把 `CLAUDE_FABLE_KEY_COMMAND` 设成任何能输出 Key 的命令，比如密码管理器的命令行（`pass show claude-fable`）。

## 常见问题

| 现象 | 原因／处理 |
| --- | --- |
| `no API key found` | 第 1 步没做，或钥匙串条目名字不对。 |
| 提示 `Model "claude-fable-5-2" isn't recognized` | 无害：模型比你的 Claude Code 新。照常可用，上下文按 200k 估算。 |
| `authentication_error`／HTTP 401 | Key 错误或已吊销。重做第 1 步，再跑 `check-key.sh`。 |
| 模型 `not_found` | 这把 Key 没有该模型的权限。 |

## Key 使用规则

- 只限指定的使用者，不再转给他人。
- 不提交进仓库，不贴进聊天，不写进任何设置文件。
- 一旦泄露，马上告诉 Key 的持有人吊销。
