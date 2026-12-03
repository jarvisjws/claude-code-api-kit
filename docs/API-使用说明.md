# API 使用说明

## API 信息

**Base URL:** `https://aimasscloud.com`

**认证方式:** API Key（通过 `x-api-key` 请求头）

**兼容:** Anthropic Messages API 格式

## 对接其他客户端

### 1. 基本请求格式

```bash
curl https://aimasscloud.com/v1/messages \
  -H "content-type: application/json" \
  -H "x-api-key: YOUR_API_KEY" \
  -H "anthropic-version: 2023-06-01" \
  -d '{
    "model": "claude-fable-5-2",
    "max_tokens": 1024,
    "messages": [
      {"role": "user", "content": "Hello"}
    ]
  }'
```

### 2. 可用模型

查询模型列表：
```bash
curl https://aimasscloud.com/v1/models \
  -H "x-api-key: YOUR_API_KEY" \
  -H "anthropic-version: 2023-06-01"
```

主要模型：
- `claude-fable-5-2`
- `claude-fable-5-1`
- `claude-opus-5.5`
- `claude-sonnet-5.5`

### 3. 对接自定义客户端

#### Python (Anthropic SDK)

```python
import anthropic

client = anthropic.Anthropic(
    api_key="YOUR_API_KEY",
    base_url="https://aimasscloud.com"
)

message = client.messages.create(
    model="claude-fable-5-2",
    max_tokens=1024,
    messages=[
        {"role": "user", "content": "Hello"}
    ]
)
print(message.content)
```

#### Node.js (Anthropic SDK)

```javascript
import Anthropic from '@anthropic-ai/sdk';

const client = new Anthropic({
  apiKey: 'YOUR_API_KEY',
  baseURL: 'https://aimasscloud.com'
});

const message = await client.messages.create({
  model: 'claude-fable-5-2',
  max_tokens: 1024,
  messages: [
    {role: 'user', content: 'Hello'}
  ]
});
console.log(message.content);
```

#### 通用配置

任何支持自定义 `base_url` 的 Anthropic 兼容客户端都可以使用：

| 配置项 | 值 |
|--------|-----|
| Base URL | `https://aimasscloud.com` |
| API Key | 你收到的密钥 |
| Model | `claude-fable-5-2` |
| Auth Header | `x-api-key` |

### 4. 对接其他 Agent 框架

#### LangChain

```python
from langchain_anthropic import ChatAnthropic

llm = ChatAnthropic(
    model="claude-fable-5-2",
    api_key="YOUR_API_KEY",
    base_url="https://aimasscloud.com"
)
```

#### OpenAI 兼容适配

如果你的 Harness 只支持 OpenAI 格式，需要一个转换层。可以使用：
- LiteLLM（支持 Anthropic → OpenAI 格式转换）
- 自建转换代理

### 5. 注意事项

- **认证头名称**：使用 `x-api-key`，不是 `Authorization: Bearer`
- **模型名称**：必须使用完整型号（如 `claude-fable-5-2`），不能用别名
- **上下文限制**：1M tokens 输入，8K tokens 输出
- **流式响应**：支持，设置 `"stream": true`

### 6. 验证连接

```bash
# 测试连通性
curl https://aimasscloud.com/health

# 测试认证
curl https://aimasscloud.com/v1/models \
  -H "x-api-key: YOUR_API_KEY" \
  -H "anthropic-version: 2023-06-01"
```

## 错误码

| 状态码 | 含义 | 解决 |
|--------|------|------|
| 401 | 认证失败 | 检查 API Key 是否正确 |
| 403 | 权限不足 | 密钥可能被禁用 |
| 429 | 请求过多 | 降低请求频率 |
| 500 | 服务错误 | 重试或联系支持 |

## 更多帮助

遇到问题查看仓库 `docs/` 或联系密钥提供者。
