---
title: claude-code-api-kit 需求
date: 2026-12-04
---

# claude-code-api-kit 需求

## 1. 问题

Walter 有第三方 Claude API，可以访问 Fable 5.2、Opus 5.5、Sonnet 5.5 等模型，但 VS Code 和 Claude CLI 默认只能用官方账号登录。每次需要切换账号或手动配置 endpoint，操作繁琐且容易出错。配置文件分散，模型列表注册不清晰，经常需要口头确认标准。

## 2. 成果

在 VS Code 和 CLI 中都能方便地使用第三方 API 的模型，配置标准明确，切换简单。具体：
- VS Code Claude agent 显示三个模型（Fable 5.2、Opus 5.5、Sonnet 5.5），每个显示正确的 effort level 和上下文大小
- 提供切换脚本，可以在 API 模式和官方模式之间快速切换
- CLI 和 VS Code 可以独立配置（CLI 用参数指定配置文件）
- 配置标准文档化，不需要反复口头确认

## 3. 验收标准

- 当重新加载窗口后，模型列表应显示三个模型，名称、effort、上下文都正确
- 当运行 `tools/claude-switch api` 后，VS Code 和 CLI 都使用 API endpoint
- 当运行 `tools/claude-switch official` 后，VS Code 和 CLI 都使用官方账号
- 当运行 `tools/claude-switch status` 时，显示当前使用哪个模式
- 当运行 `claude --settings ~/.claude/settings.api.json` 时，CLI 独立使用 API 模式
- 当查看 `docs/配置标准.md` 时，能找到所有配置规则和模型标准

## 4. 不做什么

- 不支持同时让 VS Code 用 API、CLI 用官方（配置文件共享，只能统一切换或用参数指定）
- 不自动检测网络或 API 可用性
- 不提供图形界面配置工具
- 不支持其他第三方 API endpoint（只针对 aimasscloud.com）
