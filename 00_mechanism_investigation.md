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

## 调查记录 2026-12-05 09:42

**问题：** CLI 是否支持账号登录？

**已知：**
- `claude --help` 说 "OAuth and keychain are never read"，但这是在 `--simple` 模式下
- 有 `auth` 子命令存在
- 直接运行 `claude auth` 报 MCP 配置错误，可能是调用方式不对

**待确认：**
- `auth` 子命令的正确用法
- 是否支持 OAuth 或其他账号登录方式
- 如果支持，凭证存储在哪里

## 当前状态

正在查找 CLI 实际二进制位置和 auth 命令的正确用法。

`claude` 是一个 shell 脚本包装器，实际二进制可能在 `~/.local/share/claude/` 目录下。

需要找到实际二进制后才能查看 auth 子命令的完整功能。
