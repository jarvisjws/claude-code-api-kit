#!/bin/bash
# 测试脚本：验证安装结果

set -e

API_DIR="$HOME/.claude-vscode-api"
PASS=0
FAIL=0

pass() {
  echo "  ✓ $1"
  PASS=$((PASS + 1))
}

fail() {
  echo "  ✗ $1"
  FAIL=$((FAIL + 1))
}

echo "=== VS Code API 配置测试 ==="
echo

# 测试 1: 配置文件存在
echo "→ 配置文件"
if [ -f "$API_DIR/settings.json" ]; then
  pass "配置文件存在"
else
  fail "配置文件不存在"
fi

# 测试 2: JSON 有效
if python3 -m json.tool "$API_DIR/settings.json" >/dev/null 2>&1; then
  pass "JSON 格式有效"
else
  fail "JSON 格式无效"
fi

# 测试 3: 必需字段
if grep -q '"behavesAs"' "$API_DIR/settings.json"; then
  pass "包含 behavesAs 字段"
else
  fail "缺少 behavesAs 字段"
fi

if grep -q '"replaceBuiltInOptions".*false' "$API_DIR/settings.json"; then
  pass "replaceBuiltInOptions 设为 false"
else
  fail "replaceBuiltInOptions 配置错误"
fi

# 测试 4: 禁止的配置
if grep -q '"env"' "$API_DIR/settings.json"; then
  fail "存在全局 env（会导致模型重复）"
else
  pass "无全局 env 配置"
fi

# 测试 5: 软链接
echo
echo "→ 会话目录"
if [ -L "$API_DIR/projects" ]; then
  target=$(readlink "$API_DIR/projects")
  if [ "$target" = "$HOME/.claude/projects" ]; then
    pass "软链接正确指向 $HOME/.claude/projects"
  else
    fail "软链接目标错误: $target"
  fi
else
  fail "软链接不存在"
fi

# 测试 6: 钩子
echo
echo "→ 环境变量钩子"
if grep -q "CLAUDE_CONFIG_DIR.*\.claude-api" "$HOME/.zshrc" 2>/dev/null; then
  pass "钩子已添加到 ~/.zshrc"
else
  fail "钩子未添加"
fi

# 总结
echo
echo "=== 测试结果 ==="
echo "通过: $PASS"
echo "失败: $FAIL"

if [ $FAIL -eq 0 ]; then
  echo "✓ 所有测试通过"
  exit 0
else
  echo "✗ 有 $FAIL 项测试失败"
  exit 1
fi
