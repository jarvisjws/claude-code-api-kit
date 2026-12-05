---
title: NetEnv 交接说明
date: 2026-12-05
---

# NetEnv 交接说明

## 1. 目标

**Claude Code CLI：**
- 模式 1：使用我们的 API
- 模式 2：官方账号登录
- 要求：切换时互不影响

**VS Code Claude 插件：**
- 当前：固定使用我们的 API
- 目标：保持当前配置，不被 CLI 切换影响

## 2. "我们的 API"是什么

**服务信息：**
- 地址：aimasscloud.com
- 性质：（待确认：自建网关 / 第三方中转）
- 接口：Anthropic 兼容（Messages API）
- 鉴权：Bearer token（header: Authorization: Bearer <secret>）

**可用模型：**
- claude-fable-5-2（推荐，1M context）
- claude-opus-5-5（1M context）
- claude-sonnet-5-5（200K context）

**密钥存储：**
- 位置：~/yushi/30_shu/tools/secret
- 获取：`~/yushi/30_shu/tools/secret get claude-api-key`
- 返回：sk-... 格式

## 3. "官方"分别指什么

**CLI 官方：**
- 类型：（待 NetEnv 查明）
- 可能是：Claude 账号订阅登录（OAuth）
- 或者是：Anthropic 官方 API Key（按量计费）

**VS Code 官方：**
- 当前未启用
- 可能类型：（待确认）

## 4. 已改动的文件

### 4.1 ~/.claude/ 目录
- **settings.json**：当前在用，含我们 API 的配置
  - env.ANTHROPIC_BASE_URL: https://aimasscloud.com
  - env.ANTHROPIC_AUTH_TOKEN: <secret>
  - env.ANTHROPIC_DEFAULT_*_MODEL_NAME: 自定义显示名
  - availableModels: ['fable','opus','sonnet']
  
- **settings.cli.json**：尝试建立的 CLI 独立配置（失败）
  - 有 apiKeyHelper 和空 env 块
  - 用 `claude --settings ~/.claude/settings.cli.json` 仍报冲突

- **settings.json.bak-***: 多个备份文件

### 4.2 切换脚本
- 路径：~/Developer/Projects/claude-code-api-kit/tools/claude-switch
- 用法：
  - `./claude-switch api` - 切换到 API 模式
  - `./claude-switch official` - 切换到官方模式
  - `./claude-switch status` - 查看当前模式
- 作用：修改 ~/.claude/settings.json（会同时影响 VS Code 和 CLI）

### 4.3 VS Code 配置
- **文件：** ~/Library/Application Support/Code/User/chatLanguageModels.json
- **改动：** 注册 "Claude API" provider，三个模型
- **用户 settings.json：** 未修改
- **环境变量：** 未设置 CLAUDE_CONFIG_DIR 或 ANTHROPIC_*

### 4.4 Shell 配置
- 未修改 ~/.zshrc

### 4.5 密钥存储
- 钥匙串：未新增
- yushi secret：使用已有的 claude-api-key 条目

## 5. VS Code 插件配置目录（待核实）

**需要 NetEnv 核实：**
- VS Code Claude 插件实际读取哪个配置目录？
- 是否与 CLI 共用 ~/.claude/settings.json？
- 还是有独立配置路径？

**当前假设（未验证）：**
- VS Code Claude agent 读 ~/.claude/settings.json
- 与 CLI 共用同一个文件
- 这导致切换时互相影响

## 6. 当前状态

**VS Code Copilot：**
- ✓ 使用我们的 API
- ✓ 显示三个模型（Claude Fable 5.2*、Claude Opus 5.5*、Claude Sonnet 5.5*）
- ✓ Fable 显示 1.1M 上下文

**VS Code Claude agent：**
- ✓ 使用我们的 API
- ✓ 显示三个模型（带星号），High effort
- ✓ 实际运行正常（实测回复 claude-fable-5-2）

**CLI：**
- ✗ 官方登录模式失败
- 报错：`Both ANTHROPIC_AUTH_TOKEN and apiKeyHelper set · auth may not work as expected`
- 原因：`--settings` 叠加配置，导致两种认证方式冲突

## 7. 需要 NetEnv 配合的点

1. **查清 CLI 官方登录机制：**
   - CLI 是否支持 Anthropic 账号登录？
   - 如果支持，登录命令和凭证存储位置？
   - 或者只支持 API Key？

2. **查清 VS Code 配置读取路径：**
   - 实际读取哪个配置目录和文件？
   - 是否与 CLI 共用 ~/.claude？

3. **设计 CLI 独立切换方案：**
   - 不能动 ~/.claude/settings.json（VS Code 在用）
   - 可选方向：环境变量覆盖、独立配置目录、wrapper 脚本

4. **验收标准：**
   - CLI 两种模式都能正常启动
   - CLI 切换时 VS Code 仍显示三个带星号的模型
   - 切换方法可重复执行
