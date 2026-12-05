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

## 1.1 已查明的原理（2026-12-04，读 VS Code 与 Claude SDK 源码核实）

| 入口 | 模型列表来源 | 名称 | effort | 上下文 |
|---|---|---|---|---|
| VS Code Copilot | `chatLanguageModels.json`（`customendpoint` provider） | `name` 字段 | `thinkingLevel` | `maxInputTokens`，选择器显示 |
| VS Code Claude agent | agent host 合并两路：proxy（GitHub 账号的 Anthropic 模型）+ native（本机 Claude SDK 读 `~/.claude/settings.json`），"Anthropic" 标签页即 native | SDK `supportedModels().displayName` | SDK `supportedEffortLevels` | **无字段**：agent host 映射函数只传 name 与 effort，上下文只能写进名称 |

- native 名称可由 `env` 中的 `ANTHROPIC_DEFAULT_{FABLE,OPUS,SONNET}_MODEL` 与对应 `_NAME`、`_DESCRIPTION`、`_SUPPORTED_CAPABILITIES`（逗号列表，如 `effort,xhigh_effort,max_effort`）定制；`availableModels` 限定列表。
- 未解之处：脚本直接调 SDK 得到 `Claude Opus 5.5*` 长名，VS Code 里却是 `Opus` 短名，差异来源尚未查明；查明前不改 Claude agent 的名称配置。
- 改这些文件前先备份；`chatLanguageModels.json` 曾被清空（写入方不明），恢复用本文件记录的标准。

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

**已验证的修复方案（2026-12-04 22:18）：**
- SDK 判定：`availableModels` 用完整 id（`claude-fable-5-2`）→ 短名；用别名（`fable`）→ 自定义名
- 修改：`~/.claude/settings.json` 的 `availableModels` 从 `['claude-fable-5-2','claude-opus-5-5','claude-sonnet-5-5']` 改成 `['fable','opus','sonnet']`
- 预期：重启 VS Code 后 Claude agent 显示 `Claude Fable 5.2* | Claude Opus 5.5* | Claude Sonnet 5.5*`

## 5. VS Code 和 CLI 分别配置方案（2026-12-05）

**核心问题：** VS Code Claude agent 和 CLI 都读 `~/.claude/settings.json`，无法让两者用不同配置。

**方案 A（推荐）：** CLI 用 `--settings` 参数
- VS Code 继续用 `~/.claude/settings.json`（API 模式）
- CLI 创建独立配置 `~/.claude/settings.cli.json`（官方模式）
- CLI 启动时指定：`claude --settings ~/.claude/settings.cli.json`
- 或创建别名：`alias claude-cli='claude --settings ~/.claude/settings.cli.json'`

**方案 B：** 用切换脚本在两种模式间切换
- 适合"VS Code 和 CLI 同时用同一模式"的场景
- 切换后两者都生效，但不能独立

**验证步骤：**
1. 生成 CLI 官方配置文件 `~/.claude/settings.cli.json`
2. 在 CLI 中用 `--settings` 参数测试官方模式
3. 确认 VS Code 仍保持 API 模式

**已验证的机制（2026-12-05 09:18）：**
- `--settings` 参数是**叠加**，不是替换：先读默认 `~/.claude/settings.json`，再用指定文件覆盖
- 冲突：默认文件的 `env.ANTHROPIC_AUTH_TOKEN` 和 CLI 文件的 `apiKeyHelper` 同时存在导致报错
- 解决：CLI 配置文件必须显式设置 `"env": {}` 来覆盖默认文件的 env 块
