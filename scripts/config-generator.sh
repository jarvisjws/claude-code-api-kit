#!/bin/bash
# 配置生成函数：统一的配置来源，防止手工错误

generate_vscode_config() {
  local api_key_helper="$1"
  
  cat << EOF
{
  "apiKeyHelper": "$api_key_helper",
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
      "apiKeyHelper": "$api_key_helper"
    }]
  }
}
EOF
}

# 如果直接运行脚本，输出配置
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
  if [ -z "$1" ]; then
    echo "用法: $0 <密钥获取命令>"
    exit 1
  fi
  generate_vscode_config "$1"
fi
