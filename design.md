---
title: claude-code-api-kit 设计
date: 2026-12-05
---

# 设计

## 1. 已查明的原理

以下均经源码或本机实测核实（2026-12-05；Claude Code 插件 2.1.334、VS Code 智能体所用 claude-agent-sdk 0.3.304）。

**配置目录。** Claude Code 的用户级设置目录是 `CLAUDE_CONFIG_DIR`，未设时为 `~/.claude`；`.claude.json` 在 `CLAUDE_CONFIG_DIR` 下，未设时在 `~`。设置来源依次为 user（该目录的 `settings.json`）、project、local（项目目录 `.claude/` 下）。项目级设置对所有启动方式都生效，目录分开挡不住它。

**登录凭据。** 存在钥匙串，条目名 `Claude Code-credentials`；设了 `CLAUDE_CONFIG_DIR` 时加后缀 `-<sha256(目录绝对路径) 前 8 位>`，所以不同目录的登录互不相干。钥匙串不可用时退为该目录下的明文 `.credentials.json`。

**为什么共享文件会被改坏。** Claude 运行中改设置（如换模型）或退出时，会把它启动时读到的整份设置写回 `settings.json`。多个用途共用一个目录时，谁最后退出谁的设置就留下；靠替换 `settings.json` 切换模式的脚本因此不可靠。

**认证。** 中转同时接受 `Authorization: Bearer` 与 `x-api-key`。`apiKeyHelper` 的输出会以这两个请求头发送，且不进入 Claude 工具继承的环境，比把 Key 写进 `env` 安全。`env.ANTHROPIC_AUTH_TOKEN` 与 `apiKeyHelper` 同时存在会报冲突，只用其一。

**VS Code 里有两个 Claude，启动方式不同：**

| | Anthropic 插件 | VS Code 智能体（智能体面板的 Claude 会话） |
| --- | --- | --- |
| 程序 | 插件自带 `native-binary/claude` | VS Code 下载到 `~/Library/Application Support/Code/agent-host/sdk-cache/claude/<版本>/` 的 claude-agent-sdk |
| 谁启动 | 插件 | VS Code 本体的 agent-host |
| 环境 | VS Code 进程环境，叠加设置 `claudeCode.environmentVariables`；其中 `CLAUDE_CONFIG_DIR` 只认绝对路径 | 模型选择“Anthropic”一栏（native）：原样继承 VS Code 进程环境；“Copilot”一栏（proxy）：VS Code 注入自己的代理地址与令牌，不用本仓库配置 |

所以要让两个 Claude 都用独立目录，`CLAUDE_CONFIG_DIR` 必须在 **VS Code 进程本身的环境**里。

**VS Code 智能体的两种模式读不同目录。** native（“Anthropic”一栏）继承 VS Code 环境，读 `CLAUDE_CONFIG_DIR`；proxy（“Copilot”一栏）从零构造环境、只带 `HOME`，总是读 `~/.claude`，认证由 VS Code 注入、优先于该目录里的设置。但 VS Code 自己列出、恢复会话时，用的是它进程里的 `CLAUDE_CONFIG_DIR`，只看那个目录下的 `projects/`。所以 proxy 会话写在 `~/.claude/projects` 的记录，一旦从内存释放就再也打不开（报 “not ready to open”），重建时还会报 “Session ID … is already in use”。解决办法是把 `~/.claude/projects` 做成指向 `CLAUDE_CONFIG_DIR/projects` 的链接，让两种模式的会话记录写在同一处。`projects` 用链接可以，`skills` 不行。

**图片。** VS Code 智能体把 native（“Anthropic”一栏）的模型一律标成不支持图片（agent-host 里 `supportsVision:!1` 是写死的），所以面板里不能给这些模型附图。proxy（“Copilot”一栏）的模型按 Copilot 返回的能力来定。模型本身能看图（2026-12-08 实测中转 Fable 正确识别图片颜色）。绕过方法有两种：用 Anthropic 的 Claude 插件，它的界面能贴图，也读同一个配置目录；或者在智能体里给出图片的文件路径，让 Claude 用读文件工具去读。

**`/` 列表里的 skill。** VS Code 自己扫描 `~/.agents/skills`、`~/.copilot/skills`、`~/.claude/skills` 与工作区的同名目录（路径写死，不看 `CLAUDE_CONFIG_DIR`），再只显示 Claude 进程自己报告可用的那些。Claude 从 `CLAUDE_CONFIG_DIR/skills` 加载 skill，且**只认真目录**：整个 `skills` 是一个软链接时不加载；真目录里每个 skill 是软链接则可以。skill 只在 Claude 进程启动时读取，修好后要等新进程才生效。带数字前缀的 `/<编号>:<名字>` 是 VS Code 注入的本地插件（`agentPlugins/vscode-synced-customization-…`），与配置目录无关。

**上下文窗口按 Claude 是否认识模型名来定。** 经中转时，Claude 认识的模型按官方窗口处理（Fable、Opus 5.5、Sonnet 5.5 均为 1M）；不认识的模型名按 200K 处理，约 177K 时自动压缩。VS Code 智能体用的 Claude 是 2.1.304，早于 Fable 5.2（需 2.1.321），所以不认识 `claude-fable-5-2`。这个版本里，`CLAUDE_CODE_MAX_CONTEXT_TOKENS` 对 `claude-` 开头的未知模型名不起作用（需 2.1.324）；可靠的办法是在模型名后加 `[1m]`。加了后缀的模型名按 1M 处理，发送前去掉后缀并带上 1M 的 beta 头。实测（2026-12-06）：中转对带此头、输入 47.7 万 token 的 Fable 请求正常作答。

**VS Code 进程的环境从哪来。** 从 Dock 打开时，VS Code 会运行一次登录 shell 读取环境；从终端 `code` 打开时，直接沿用该终端的环境，不再读登录 shell。`launchctl setenv` 设的变量，此后所有方式启动的程序都会继承。

## 2. 方案

**一种用法一个配置目录；切换只换目录，不改文件。**

| 用法 | 配置目录 | 怎么选中 |
| --- | --- | --- |
| VS Code 的两个 Claude · 自定义 API | `~/.claude-vscode-api` | 登录时由 LaunchAgent 执行 `launchctl setenv CLAUDE_CONFIG_DIR <~/.claude-vscode-api 的绝对路径>` |
| CLI · 自定义 API | 启动器为它单独指定的目录 | 启动器调用下面的接口取 Key 与配置 |
| CLI · 官方账号 | `~/.claude`（只放账号登录与模型规则，不放中转认证） | 启动器显式设 `CLAUDE_CONFIG_DIR` |

目录按 `~/.claude-<哪里用>-<怎么认证>` 命名，换 Key 不改目录；`~/.claude` 是 VS Code 写死的默认目录，不改。旧版用 `~/.claude-api`，新版发现它时会提示搬到新位置，不会自动搬。

凡自行指定 `CLAUDE_CONFIG_DIR` 的启动器不受 launchd 全局值影响；未指定的 Claude 都落到 `~/.claude-vscode-api`。

**`~/.claude-vscode-api/skills`：** 真目录，每个 skill 一个链接，与 `~/.claude/skills` 同源，由生成 skill 入口的同一个程序维护，保证与 skill 体系一致。

**`~/.claude-vscode-api/settings.json`：** 按 `当前API配置基线.md`——`env` 里 `ANTHROPIC_BASE_URL`、各 `ANTHROPIC_DEFAULT_*_MODEL` 与 `_NAME`（`MODELS` 中上下文 ≥ 1M 的模型名自动加 `[1m]`；`config` 输出的 `id` 不带后缀）；`availableModels`；Key 用 `apiKeyHelper` 调 `claude-api key`，不写 `ANTHROPIC_AUTH_TOKEN`；不加 `modelPicker`（会与内置项重复）。`projects/` 改为该目录自有，不再链接到 `~/.claude/projects`。

**对外接口（供任何启动器调用）：**

| 命令 | 输出 |
| --- | --- |
| `claude-api key` | 只输出 Key（从安装时登记的取 Key 命令或钥匙串 `claude-api-key`） |
| `claude-api config` | JSON：`interface`（整数，现为 1）、`base_url`、`default_model`、`models`（`id`、`name`、`context`） |

输出格式不兼容地改动时 `interface` 加一；调用方遇到不认识的版本应拒绝，不猜。

**停用：** `tools/claude-switch` 与 `~/.zshrc` 片段。

## 3. 关键取舍

- **launchd 全局变量，而不是 `~/.zshrc` 片段或插件设置。** 片段只在从 Dock 打开时生效，用终端 `code` 打开会悄悄退回 `~/.claude`；插件设置管不到智能体。全局变量对两个 Claude、任何打开方式都生效；代价是所有未自行指定目录的 Claude 都会用 `~/.claude-vscode-api`，这正是想要的。
- **`apiKeyHelper` 而不是 `env` 里的令牌。** Key 不进文件、不进工具环境；中转两种请求头都接受。
- **放弃切换脚本。** 共享文件会被 Claude 写回，脚本切换天生不稳。

## 4. 怎么验证

1. 运行中抓 VS Code 智能体的 Claude 进程：`for p in $(pgrep -f 'agent-host/sdk-cache/claude'); do ps eww -o command= -p $p | tr ' ' '\n' | grep '^CLAUDE_CONFIG_DIR='; done`，应为 `~/.claude-vscode-api` 的绝对路径；从 Dock、从终端 `code` 各打开一次 VS Code 测。
2. VS Code 智能体模型列表为三个带星号的模型，回复来自 `claude-fable-5-2`。
3. 临时改 `~/.claude/settings.json` 后重开 VS Code，列表不变。
4. `claude-api config | python3 -m json.tool` 合法且 `interface` 为 1；`claude-api key | wc -c` 非零且无其他输出。
5. `scripts/check-key.sh` 应答正常。
6. `git grep -nE 'sk-[A-Za-z0-9]{8,}'` 无结果。

**退回：** 删 LaunchAgent、`launchctl unsetenv CLAUDE_CONFIG_DIR`、完全退出并重开 VS Code，即回到 `~/.claude`。

## 5. 中转站质量检测（`scripts/relay-audit.py`）

### 已查明的原理

2026-12-06 对 `aimasscloud.com` 的 `claude-fable-5-2` 实测（无官方直连 Key 作绝对基准，结论只取能自证的部分）：

- **中转是 new-api 改版**（响应头 `x-new-api-version`），22 个 Claude 模型，Anthropic 与 OpenAI 两种协议都接；`/v1/messages/count_tokens` 不提供。
- **上游像是 Claude Code 订阅账号**：只发 "Hi"，模型自称 Claude Code；问有无系统指令答 YES；用户的 system（两种协议）被无视。注入的提示不计费（"Hi" 计 8 token）。
- **输入计数有台阶**：同一句重复 56 次计 1016，57 次计 1344；超过约 1K token 后整个请求的计数 ×1.30。Haiku 4.5 同样在约 1K 处 ×1.29。分词器不可能这样，属计费注水；Claude Code 的请求都远超 1K，等于全量多计约 30%。
- **其余自洽**：计数在两种协议间一致；按模型家族一致（Opus 4.7 起比 4.5 多约 1.31 倍，符合官方新分词器）；正文输出计数不高于同文作输入的计数；思维被强制开启（`thinking: disabled` 无效）并另计 `thinking_tokens`。
- **思维签名**：格式与官方一致（`CAQS…`），但篡改后回传不被拒——中转可能在转发前剥掉思维块，此项不能证真伪，只作参考。

### 方案

一个无依赖的 Python 脚本，Key 取法同 `check-key.sh`（可用 `--key-cmd` 指定），从不打印 Key。10 项计分（满分 100，等级沿用 apitest：85 优秀、70 及格、50 风险、以下高危）：连通与延迟 5、模型列表 5、协议字段 10、基础对话 5、计算 10、一致性 10、隐藏提示 15、系统指令覆盖 15、Usage 计数 15、工具调用 10；另有两项参考不计分：流式事件与首字时间、思维与签名。`--json` 另存完整报告。

### 关键取舍

- **本地跑，不用 apitest 网站**：那要把 Key 交给第三方。
- **注入与计数权重最高**：连通、对话、计算这些便宜的中转也能过，真正区分优劣的是“改没改你的请求、多没多算钱”。
- **计数用自洽检验，不用绝对值**：没有官方基准时，线性（同一句重复多少次每句计数应不变）、两协议一致、输出与输入互证是能自证的；绝对值不下结论。

### 怎么验证

`scripts/relay-audit.py --model claude-fable-5-2` 跑完给出总分；对 aimasscloud 应检出隐藏提示、系统指令被覆盖与 ×1.3 计数台阶。`git grep -nE 'sk-[A-Za-z0-9]{8,}'` 无结果。
