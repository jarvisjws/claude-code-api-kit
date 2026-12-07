---
description: VS Code Agent (Claude) 接入 Fable API 的安装配置指南
updated: 2026-12-03
---

# VS Code Agent (Claude) 接入 Fable API

## 快速开始

### 一键安装

```bash
git clone https://github.com/jarvisjws/claude-code-api-kit.git
cd claude-code-api-kit
./scripts/install-vscode.sh
```

安装完成后：
1. 完全退出 VS Code (Cmd+Q)
2. 重新打开
3. 模型列表同时显示官方模型和 Claude Fable 5.2*

### 验证

```bash
./scripts/test-vscode.sh
```

所有测试应通过。

## 功能说明

在 VS Code 的 Claude Agent 中添加 Fable 5.2* 模型选项，同时保留官方账号模型（Opus/Sonnet/Haiku）。

**特性：**
- 官方模型和 API 模型共存，互不影响
- 配置隔离（`~/.claude-vscode-api/`），不污染账号配置
- 旧会话自动兼容
- 1M 上下文窗口

## 前置条件

- 已安装 VS Code
- 有 Claude 账号（官方模型需要）
- 有 Fable API 密钥
- macOS 系统（其他系统需调整路径）

## 安装步骤

### 1. 创建配置目录

```bash
mkdir -p ~/.claude-vscode-api
```

### 2. 配置 API 设置

创建 `~/.claude-vscode-api/settings.json`：

```json
{
  "apiKeyHelper": "密钥获取命令（见下方说明）",
  "model": "claude-fable-5-2",
  "availableModels": ["claude-fable-5-2"],
  "modelPicker": {
    "replaceBuiltInOptions": false,
    "options": [{
      "model": "claude-fable-5-2",
      "label": "Claude Fable 5.2*",
      "description": "API access (1M context)",
      "behavesAs": "claude-fable-5-1",
      "maxTokens": 1000000,
      "baseUrl": "https://aimasscloud.com",
      "apiKeyHelper": "密钥获取命令"
    }]
  }
}
```

**密钥获取命令：**
- 如果密钥存在钥匙串：`security find-generic-password -s claude-api-key -w`
- 或直接返回密钥的脚本路径（需要有执行权限）

### 3. 软链接会话目录

让新旧会话数据共享：

```bash
ln -s ~/.claude/projects ~/.claude-vscode-api/projects
```

### 4. 添加环境变量钩子

在 `~/.zshrc` 末尾添加：

```bash
# >>> claude-api >>>
# Managed by claude-api. Applies only while VS Code reads its environment.
if [ -n "$VSCODE_RESOLVING_ENVIRONMENT" ]; then 
  export CLAUDE_CONFIG_DIR="$HOME/.claude-vscode-api"
elif [ "$TERM_PROGRAM" = vscode ] && [ "$CLAUDE_CONFIG_DIR" = "$HOME/.claude-vscode-api" ]; then 
  unset CLAUDE_CONFIG_DIR
fi
# <<< claude-api <<<
```

### 5. 重启 VS Code

完全退出（Cmd+Q）后重新打开。

## 验证

### 1. 检查模型列表

新建会话，点击模型选择器，应同时显示：
- Claude Opus 5.5
- Claude Sonnet 5.5
- Claude Haiku 5.5
- Claude Haiku 4.5
- Claude Sonnet 5
- **Claude Fable 5.2*** ← 新增

### 2. 测试官方模型

选择 `Claude Opus 5.5`，发送消息，验证能正常响应。

### 3. 测试 API 模型

选择 `Claude Fable 5.2*`，发送消息，验证：
- 能正常响应
- 上下文显示为"1M"或"1.1M"

### 4. 验证旧会话

打开之前的 Claude 会话，确认能正常访问历史内容。

## 卸载

### 1. 移除配置

```bash
rm -rf ~/.claude-vscode-api
```

### 2. 移除钩子

从 `~/.zshrc` 删除 `# >>> claude-api >>>` 到 `# <<< claude-api <<<` 之间的内容。

### 3. 重启 VS Code

完全退出后重新打开。

## 故障排查

### 问题 1：模型列表里没有 Fable 5.2*

**原因：** 配置未生效

**解决：**
1. 检查 `~/.claude-vscode-api/settings.json` 是否存在且格式正确
2. 检查 `~/.zshrc` 钩子是否添加
3. 完全重启 VS Code（Cmd+Q）

### 问题 2：选择 Fable 5.2* 后报认证错误

**原因：** API 密钥无效或获取失败

**解决：**
1. 在终端测试密钥获取命令
2. 验证密钥有效性

### 问题 3：官方模型不能用了

**原因：** 配置错误，全局环境变量影响了账号模式

**解决：**
1. 检查 `settings.json` 中 `replaceBuiltInOptions` 是否为 `false`
2. 检查 `~/.zshrc` 钩子格式是否正确

### 问题 4：旧会话打不开

**原因：** 软链接未创建

**解决：**
```bash
ls -la ~/.claude-vscode-api/projects
# 应显示 -> /Users/YOUR_USERNAME/.claude/projects

# 如果不是软链接，重新创建：
rm -rf ~/.claude-vscode-api/projects
ln -s ~/.claude/projects ~/.claude-vscode-api/projects
```

## 技术说明

### 架构

```
~/.claude/              官方账号配置
  └── projects/         会话数据（真实存储）

~/.claude-vscode-api/          API 配置（独立）
  ├── projects/         → ~/.claude/projects（软链接）
  └── settings.json     API 配置
```

### 模型共存机制

`replaceBuiltInOptions: false` 让 API 模型添加到列表末尾，而不是替换官方模型。

## 更新日志

- 2026-12-03：初版，完成 VS Code 面板接入
