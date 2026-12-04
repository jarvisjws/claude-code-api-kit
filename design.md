---
title: claude-code-api-kit 设计
date: 2026-12-04
---

# claude-code-api-kit 设计

## 1. 方案

**配置层次：**
- Copilot 配置（`chatLanguageModels.json`）：注册自定义 provider 和三个模型
- Claude 配置（`~/.claude/settings.json`）：设置 API endpoint 或官方 apiKeyHelper
- 密钥获取：`tools/secret` 工具，优先项目本地，回退到御势

**切换机制：**
- `tools/claude-switch` 脚本修改 `~/.claude/settings.json`
- 两个预设配置：API 模式（env 块）和官方模式（apiKeyHelper）
- CLI 独立配置：用 `--settings` 参数指定不同配置文件

**模型注册：**
- 只在 `chatLanguageModels.json` 注册一次
- 避免 `modelPicker` 重复注册
- 每个模型配置：id、name、url、maxInputTokens、thinkingLevel

## 2. 关键取舍

**选择：** VS Code 和 CLI 共享配置文件
- 优点：简单，配置统一
- 缺点：不能同时让两者用不同模式
- 理由：大部分时候需要统一模式，偶尔需要独立时用 CLI `--settings` 参数

**选择：** 切换脚本放在项目 tools/ 目录
- 优点：项目独立部署，御势只提供入口
- 理由：符合"工坊项目是完整单元"原则

**选择：** 密钥获取有回退机制
- 优点：项目独立部署和御势环境都能用
- 理由：tools/secret 优先本地，不存在时用御势的

**放弃：** 自动检测当前模式
- 只能通过配置文件内容判断，不实时探测网络

## 3. 怎么验证

- 重新加载窗口，检查模型列表是否正确显示三个模型
- 运行切换脚本，检查配置文件是否正确修改
- 运行 `claude --settings` 测试 CLI 独立配置
- 实际发送请求，验证能否调用 API

## 4. 风险

**配置文件冲突：**
- 风险：`~/.claude-api/settings.json` 可能干扰
- 应对：已移除重复的 modelPicker 配置

**密钥泄露：**
- 风险：配置文件包含明文密钥
- 应对：密钥由 secret 工具管理，配置文件运行时动态获取

**切换后未生效：**
- 风险：修改配置后 VS Code 未重新加载
- 应对：脚本提示需要重新加载窗口
