---
title: CLI 配置机制调查
date: 2026-12-05
---

# CLI 配置机制调查

## 1. 认证方式（已确认）

CLI 只支持两种认证：
- `ANTHROPIC_API_KEY` 或 `ANTHROPIC_AUTH_TOKEN`（环境变量或 settings.json 的 env 块）
- `apiKeyHelper`（通过 --settings 指定）

**不支持：** OAuth、钥匙串

来源：`claude --help` 第 48-50 行

## 2. 配置加载顺序（待验证）

假设：
1. 读取默认 `~/.claude/settings.json`
2. 读取 `--settings` 指定的文件
3. 叠加规则：后者覆盖前者

需要验证：`"env": {}` 能否清空前面的 env 块

## 3. 实验设计

测试用例：
- A: 默认文件有 ANTHROPIC_AUTH_TOKEN
- B: --settings 文件有空 env 块 + apiKeyHelper
- 预期：B 的空 env 覆盖 A 的 token，只用 apiKeyHelper
- 实际：（待测试）

## 4. 下一步

实际运行测试，记录输出
