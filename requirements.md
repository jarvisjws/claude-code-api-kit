---
title: claude-code-api-kit 需求
date: 2026-12-05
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
1. VS Code Copilot 和 Claude agent 都能显示自定义 API 的三个模型（Claude Fable 5.2*、Claude Opus 5.5*、Claude Sonnet 5.5*），名称带星号，显示上下文或 effort
2. CLI 能在两种认证方式间切换，不影响 VS Code
3. 切换脚本或方法清晰可用，不会产生配置冲突
4. 密钥通过 secret 工具管理，不明文写在配置里

## 验收标准

1. 当 VS Code 重启后，Copilot 显示三个模型（Fable 5.2*、Opus 5.5*、Sonnet 5.5*），Fable 显示上下文 1.1M
2. 当 VS Code 重启后，Claude agent 显示三个模型（Claude Fable 5.2*、Claude Opus 5.5*、Claude Sonnet 5.5*），显示 effort（High）
3. 当在 CLI 运行指定命令时，能用官方登录方式启动，不报配置冲突错误
4. 当在 CLI 运行默认命令时，能用自定义 API 启动，显示 Fable 5.2*
5. 当切换 CLI 认证方式时，VS Code 的配置不受影响

## 不做什么

1. 不修改 Claude CLI 或 VS Code 的源码
2. 不让 VS Code 的两个 agent 使用不同的认证方式（它们共享配置）
3. 不实现自动检测当前使用哪种认证方式（只能通过配置文件判断）
4. 不支持同时运行两种认证方式的 CLI 实例
