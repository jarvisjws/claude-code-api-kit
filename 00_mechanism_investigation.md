---
title: CLI 配置机制调查
date: 2026-12-05
status: 进行中
---

# CLI 配置机制调查

## 目标

查清楚 claude CLI 和 VS Code Claude agent 的配置加载机制，才能设计 CLI 和 VS Code 的独立配置方案。

## 待查清的问题

1. CLI 配置读取顺序：环境变量、默认文件、--settings 参数的优先级
2. --settings 叠加规则：哪些字段覆盖、哪些合并
3. 官方登录凭证存储位置和读取方式
4. VS Code Claude agent 配置读取路径

## 调查方法

1. 阅读 `claude --help` 完整输出
2. 实际测试不同配置组合
3. 追踪文件读取（如可行）
4. 查官方文档

## 调查记录

（待补充）
