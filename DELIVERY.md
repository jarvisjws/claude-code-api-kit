# VS Code Agent (Claude) 接入 Fable API - 交付说明

## 给同事的快速指引

### 你会收到

1. **API 密钥**（一串字符串）
2. **仓库地址**：https://github.com/jarvisjws/claude-code-api-kit

### 安装步骤（5 分钟）

1. **克隆仓库**
   ```bash
   git clone https://github.com/jarvisjws/claude-code-api-kit.git
   cd claude-code-api-kit
   ```

2. **运行安装脚本**
   ```bash
   ./scripts/install-vscode.sh
   ```
   
   脚本会询问密钥获取命令，输入：
   ```bash
   security find-generic-password -s claude-api-key -w
   ```
   
   如果密钥还没存入钥匙串，先运行：
   ```bash
   security add-generic-password -s claude-api-key -w
   # 粘贴密钥后回车
   ```

3. **重启 VS Code**
   - 完全退出（Cmd+Q）
   - 从 Dock 重新打开

4. **验证**
   ```bash
   ./scripts/test-vscode.sh
   ```
   应显示"所有测试通过"。

### 使用

新建 Agent 会话，模型列表里会同时显示：
- Claude Opus 5.5（官方账号）
- Claude Sonnet 5.5（官方账号）
- Claude Haiku 5.5（官方账号）
- **Claude Fable 5.2\***（API）

选择 `Claude Fable 5.2*` 即走 API，官方模型不受影响。

### 故障排查

| 问题 | 解决 |
|------|------|
| 模型列表没有 Fable 5.2* | 确认完全重启了 VS Code |
| 认证错误 | 检查密钥是否正确存入钥匙串 |
| 旧会话打不开 | 运行 `./scripts/test-vscode.sh` 检查软链接 |

### 完整文档

详细说明和手动配置方法见仓库 `docs/VS-Code-接入指南.md`。

## 交付清单

- [x] API 密钥
- [x] 仓库地址
- [x] 安装脚本（自动配置）
- [x] 测试脚本（验证安装）
- [x] 完整文档

## 联系

遇到问题联系提供密钥的人。
