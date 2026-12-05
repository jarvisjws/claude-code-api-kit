---
title: claude-code-api-kit 设计
date: 2026-12-05
---

# 设计

## 1. 已查明的认证机制

**官方登录：** CLI 通过 `claude auth` 命令登录，凭证存储在 `~/.claude/.claude.json`，启动时自动读取

**自定义 API：** 在 `settings.json` 的 `env` 块设置：
```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://aimasscloud.com",
    "ANTHROPIC_AUTH_TOKEN": "sk-..."
  }
}
```

**冲突：** 当 `.claude.json` 存在且 `settings.json` 有 `ANTHROPIC_AUTH_TOKEN` 时，CLI 报错

## 2. 方案

### VS Code（已完成）

**Copilot：** `~/Library/Application Support/Code/User/chatLanguageModels.json` 注册自定义 provider，三个模型带星号和上下文

**Claude agent：** `~/.claude/settings.json` 配置：
- `env.ANTHROPIC_BASE_URL`: API endpoint
- `env.ANTHROPIC_AUTH_TOKEN`: API 密钥
- `env.ANTHROPIC_DEFAULT_{FABLE,OPUS,SONNET}_MODEL_NAME`: 自定义显示名
- `availableModels: ['fable','opus','sonnet']`: 用别名触发自定义名

### CLI 切换（待验证）

**方案 A：移除官方凭证**
- API 模式：保留 `~/.claude/.claude.json`，settings.json 有 env 块
- 官方登录模式：删除 settings.json 的 env 块，或临时移走 `.claude.json`
- 缺点：需要改动凭证文件

**方案 B：环境变量覆盖**
- 用 wrapper 脚本设置环境变量来选择认证方式
- 待验证是否能覆盖文件配置

**方案 C：完全分离的配置目录**
- 创建两套独立的 `~/.claude-*` 目录
- 待查 CLI 是否支持指定配置目录

## 3. 下一步验证

1. 查清楚 `--settings` 加 `"env": {}` 能否屏蔽官方凭证
2. 或查 CLI 是否有参数指定配置目录
3. 确定可行方案后实施
