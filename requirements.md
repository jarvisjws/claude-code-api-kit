---
title: claude-code-api-kit 需求
date: 2026-12-08
---

# 需求

## 问题

在 VS Code 和 CLI 中使用 Claude agent 时，需要在两种认证方式间切换：
1. **官方登录方式**：通过 Anthropic 官方认证（OAuth 或其他官方登录机制）
2. **自定义 API**：使用第三方 API endpoint (https://aimasscloud.com)，用 API token 认证

当前问题：
- VS Code 的两个 agent（Copilot 和 Claude agent）和 CLI 共享同一个配置文件
- 无法让 VS Code 和 CLI 使用不同的认证方式
- 切换认证方式时配置容易冲突（如 ANTHROPIC_AUTH_TOKEN 和 apiKeyHelper 同时存在）
- 模型列表在不同认证方式下显示不一致

## 成果

完成后：
1. VS Code Copilot 和 Claude 智能体都显示自定义 API 的三个模型（Claude Fable 5.2*、Claude Opus 5.5*、Claude Sonnet 5.5*），名称带星号，显示上下文或 effort
2. Claude Code CLI 能在“官方账号 / 自定义 API”两种模式间切换；切换只选择不同的配置目录，不改任何设置文件
3. VS Code 的 Claude 固定使用独立配置目录 `~/.claude-vscode-api`，无论 VS Code 以何种方式打开
4. 对外提供 `claude-api key`、`claude-api config`（JSON，带 `interface` 版本号），任何启动器都可调用
5. 密钥只经 secret 工具与钥匙串，不明文出现在任何配置里
6. VS Code 的 Claude 会话按模型真实上下文窗口工作（1M 模型不在 200K 压缩），由配置基线生成，重新安装不丢
7. 能在本地检测中转站真伪与注水（参照 apitest 的 10 项，针对 Claude 调整），Key 不交给第三方网站
8. VS Code 智能体面板里，能直接给自定义 API 的模型（至少 Claude Fable 5.2*）附图片，模型能读到图片；VS Code 更新后仍然可用，或能一步恢复

## 验收标准

1. VS Code 重启后，Copilot 显示三个模型（Fable 5.2*、Opus 5.5*、Sonnet 5.5*），Fable 显示上下文 1.1M
2. VS Code 智能体运行时，其 Claude 进程的 `CLAUDE_CONFIG_DIR` 为 `~/.claude-vscode-api` 的绝对路径（从 Dock 打开、从终端 `code` 打开各测一次）；显示三个带星号的模型与 effort（High）
3. 修改 `~/.claude/settings.json` 后重开 VS Code，VS Code 的模型列表不变
4. `claude-api config` 输出合法 JSON 且含 `"interface": 1`；`claude-api key` 只输出 Key
5. CLI 两种模式各启动一次、来回切换三次，VS Code 的列表与 `~/.claude-vscode-api` 均不变
6. 设置文件、日志、提交里都没有 Key 明文
7. 中转对超过 200K token 的请求正常回复；重开后的 VS Code Fable 会话按 1M 窗口工作，不在约 177K 处压缩
8. `scripts/relay-audit.py` 对指定模型跑完 10 项评分与参考项，给出总分与等级；每项结论有可复现的数据，Key 不出现在输出里
9. 在 VS Code 智能体面板新建 Claude Fable 5.2* 会话，粘贴一张图片并提问，模型正确描述图片内容；VS Code 更新到新版本后重复一次仍通过（若要恢复，只需运行一条命令）

## 不做什么

1. 不修改 Claude CLI 或 VS Code 的源码。例外（Walter 12-08 确认）：成果 8 若没有不改 VS Code 的路线，允许一处最小补丁，要求可撤销、VS Code 更新后一条命令即可重做
2. 不让 VS Code 的两个 Claude（插件与智能体）使用不同的认证方式：二者共用 `~/.claude-vscode-api`
3. 不再维护靠改写 `settings.json` 切换模式的脚本（`tools/claude-switch` 停用）
4. 不实现自动检测当前使用哪种认证方式
