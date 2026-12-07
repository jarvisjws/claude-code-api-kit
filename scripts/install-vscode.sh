#!/bin/bash
set -e

API_DIR="$HOME/.claude-vscode-api"
ZSHRC="$HOME/.zshrc"

echo "=== VS Code Agent (Claude) 接入 Fable API 安装脚本 ==="
echo

# 检查是否已安装
if [ -f "$API_DIR/settings.json" ] && grep -q "claude-api" "$ZSHRC" 2>/dev/null; then
  echo "检测到已安装，是否重新安装？(y/N)"
  read -r answer
  if [ "$answer" != "y" ] && [ "$answer" != "Y" ]; then
    echo "取消安装"
    exit 0
  fi
fi

# 1. 创建配置目录
echo "→ 创建配置目录 $API_DIR"
mkdir -p "$API_DIR"

# 2. 询问密钥获取命令
echo
echo "请输入 API 密钥获取命令（如存在钥匙串，直接回车使用默认）："
echo "默认：security find-generic-password -s claude-api-key -w"
read -r key_cmd
if [ -z "$key_cmd" ]; then
  key_cmd="security find-generic-password -s claude-api-key -w"
fi

# 测试密钥命令
echo "→ 测试密钥获取..."
if ! eval "$key_cmd" >/dev/null 2>&1; then
  echo "✗ 密钥获取失败，请检查命令或密钥"
  exit 1
fi
echo "✓ 密钥获取成功"

# 3. 写入配置文件
echo "→ 写入配置文件"

# 使用配置生成器
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config-generator.sh"

generate_vscode_config "$key_cmd" > "$API_DIR/settings.json"
echo "✓ 配置文件已创建"

# 4. 软链接会话目录
echo "→ 软链接会话目录"
if [ -L "$API_DIR/projects" ]; then
  # 检查软链接目标是否正确
  current_target=$(readlink "$API_DIR/projects")
  if [ "$current_target" = "$HOME/.claude/projects" ]; then
    echo "  软链接已存在且正确"
  else
    echo "  软链接目标错误，重新创建"
    rm "$API_DIR/projects"
    ln -s "$HOME/.claude/projects" "$API_DIR/projects"
  fi
elif [ -e "$API_DIR/projects" ]; then
  echo "  目录已存在，改为备份"
  mv "$API_DIR/projects" "$API_DIR/projects.backup-$(date +%Y%m%d-%H%M%S)"
  ln -s "$HOME/.claude/projects" "$API_DIR/projects"
else
  ln -s "$HOME/.claude/projects" "$API_DIR/projects"
fi

# 验证软链接
if [ -L "$API_DIR/projects" ] && [ -d "$HOME/.claude/projects" ]; then
  echo "✓ 会话目录已链接到 $HOME/.claude/projects"
else
  echo "✗ 软链接创建失败"
  exit 1
fi

# 5. 添加环境变量钩子
echo "→ 添加环境变量钩子"
if grep -q "# >>> claude-api >>>" "$ZSHRC" 2>/dev/null; then
  echo "  钩子已存在，跳过"
else
  cat >> "$ZSHRC" << 'EOF'

# >>> claude-api >>>
# Managed by claude-api. Applies only while VS Code reads its environment.
if [ -n "$VSCODE_RESOLVING_ENVIRONMENT" ]; then 
  export CLAUDE_CONFIG_DIR="$HOME/.claude-vscode-api"
elif [ "$TERM_PROGRAM" = vscode ] && [ "$CLAUDE_CONFIG_DIR" = "$HOME/.claude-vscode-api" ]; then 
  unset CLAUDE_CONFIG_DIR
fi
# <<< claude-api <<<
EOF
  echo "✓ 钩子已添加"
fi

echo
echo "=== 安装完成 ==="
echo
echo "下一步："
echo "1. 完全退出 VS Code (Cmd+Q)"
echo "2. 重新打开 VS Code"
echo "3. 新建会话，模型列表应同时显示官方模型和 Claude Fable 5.2*"
echo
echo "验证："
echo "  - 官方模型（Opus 5.5 等）能正常使用"
echo "  - Claude Fable 5.2* 能正常使用"
echo "  - 旧会话能正常打开"
echo
echo "卸载："
echo "  - 删除配置：rm -rf ~/.claude-vscode-api"
echo "  - 删除钩子：编辑 ~/.zshrc，删除 claude-api 标记块"
