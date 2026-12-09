# board-mcp

一块 Excalidraw 白板 + 一台云端 VS Code 的 MCP 服务（AI Builder 第 2 课作业）。
装好以后，可以在 Claude Code / Codex / Kimi Code 里说「在白板上画一下 MCP 的工作流程」「写一个 fib.py 并运行」。

- 白板：https://lusiasunny.builder.openlabs.live （地址后面加 `?board=名字` 换一块板）
- MCP 地址：`https://lusiasunny.builder.openlabs.live/api/mcp`
- 钥匙：向白板主人要一把。每人一把，单独可吊销；不要发给别人，也不要提交进 Git。

## Claude Code（插件）

```text
/plugin marketplace add Lusiasunny/board-mcp
/plugin install board@board-mcp
```

安装时会问两项：「MCP 地址」直接回车用默认值；「MCP 钥匙」填你拿到的那把（输入时不显示，存在系统钥匙串里，不写进 settings.json）。
装好后重开 Claude Code，输入 `/mcp` 应能看到 `plugin:board:board` 已连接。

插件还带一个本机闸门（`hooks/gate.sh`）：`code_run` 之前先看一眼命令，会删掉根目录 / 家目录 / `~/project`、写坏磁盘、关机、fork 炸弹、关掉 VS Code 或终端的命令直接拦下，并告诉模型原因。

## Codex

```bash
export BOARD_KEY='你的钥匙'   # 写进 ~/.zshrc 之类，别写进仓库
codex mcp add board --url https://lusiasunny.builder.openlabs.live/api/mcp --bearer-token-env-var BOARD_KEY
```

`codex exec`（无人值守）模式下要加 `-c mcp_servers.board.default_tools_approval_mode="approve"`，否则 MCP 调用会被自动取消。

## Kimi Code

钥匙同样放在环境变量 `BOARD_KEY` 里（见上一节），然后在 `~/.kimi-code/mcp.json` 里加（没有这个文件就新建）：

```json
{
  "mcpServers": {
    "board": {
      "url": "https://lusiasunny.builder.openlabs.live/api/mcp",
      "bearerTokenEnvVar": "BOARD_KEY",
      "toolTimeoutMs": 120000
    }
  }
}
```

新开一个 Kimi Code 会话，输入 `/mcp` 应能看到 `board` 已连接。

Kimi Code 自己也要有模型：用 `kimi login` 登录 Kimi 账号；或者在 `~/.kimi-code/config.toml` 里配一个 OpenAI 兼容的服务（`[providers.<名字>]` 写 `type = "openai"`、`base_url`、`api_key_env`，`[models.<别名>]` 写 `provider`、`model`、`max_context_size`，再设 `default_model`）。不交互运行用 `kimi -p "……"`。

## 工具

| 工具 | 做什么 |
| --- | --- |
| `board_read` / `board_write` / `board_layout` / `board_delete` / `board_clear` | 读写白板上的条目（标题、段落、列表、便签、方框、代码、箭头）。位置由服务端排，模型不写坐标 |
| `code_write` / `code_open` | 把文件写进云端机器的 `~/project` 并在 VS Code 里打开 |
| `code_run` / `code_run_status` | 在 VS Code 的终端里运行命令，返回输出和退出码；跑得久的用 `code_run_status` 取结果 |
| `editor_setup` / `machine_status` | 准备 VS Code 终端；看机器开没开（不会开机） |
| `runs_recent` | 最近的调用记录（工具、客户端、成功 / 失败 / 被拦、耗时） |

每个 `board_*` 工具都要写 `boardId`（白板地址里 `?board=` 后面那段，默认 `main`）。

## 隐私

- 服务端每次调用记一条：时间、工具名、哪把钥匙（客户端名）、成功 / 失败 / 被拦、耗时、失败原因、参数摘要。参数摘要里，文件内容只记长度，长字符串截到 60 个字；不记钥匙、不记 VS Code 预览链接。只保留最近 5000 条。
- 白板内容存在 Upstash Redis（Vercel Marketplace）。对话框的消息（连同白板摘要）发给智谱开放平台的模型（open.bigmodel.cn 的 OpenAI 兼容接口），本服务不另外保存。用 Claude Code / Codex / Kimi Code 时，对话发给你自己配的那家模型服务，和本服务无关。
- 本机闸门 `hooks/gate.sh` 只读这次要运行的命令文本，不联网、不写文件。
