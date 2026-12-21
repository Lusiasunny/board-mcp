# board-mcp

一块 Excalidraw 白板 + 一台云端 VS Code 的 MCP 服务（AI Builder 第 2 课作业）。
装好以后，可以在 Claude Code / Codex / Kimi Code 里说「在白板上画一下 MCP 的工作流程」「写一个 fib.py 并运行」。

- 白板：https://lusiasunny.builder.openlabs.live （地址后面加 `?board=名字` 换一块板）
- MCP 地址：`https://lusiasunny.builder.openlabs.live/api/mcp`
- 账号：向白板主人要（不能自己注册）。网页和插件用同一个账号密码；每个账号的白板各自分开，别人看不到你的，你也看不到别人的。云端 VS Code 大家共用一台机器。
- 插件第一次连时会打开浏览器里的登录页（OAuth），登录一次就记住，不用再配钥匙。

## Claude Code（插件）

```text
/plugin marketplace add Lusiasunny/board-mcp
/plugin install board@board-mcp
```

安装时问「MCP 地址」，直接回车用默认值。
装好后重开 Claude Code，输入 `/mcp`，选 `plugin:board:board` → Authenticate，浏览器会打开登录页，填账号密码后自动回到 Claude Code，状态变成已连接。登录状态由 Claude Code 自己保存（系统钥匙串），过期了会自动续；要换账号就在 `/mcp` 里先 Clear authentication。

从 1.x（填钥匙的版本）升级：`/plugin update board@board-mcp`，重开后按上面登录一次。

插件还带一个本机闸门（`hooks/gate.sh`）：`code_run` 之前先看一眼命令，会删掉根目录 / 家目录 / `~/project`、写坏磁盘、关机、fork 炸弹、关掉 VS Code 或终端的命令直接拦下，并告诉模型原因。

## Codex

```bash
codex mcp add board --url https://lusiasunny.builder.openlabs.live/api/mcp
codex mcp login board   # 打开浏览器登录页，填账号密码
```

`codex mcp login` 要较新的 Codex；提示没有这个命令就先升级 Codex。

`codex exec`（无人值守）模式下要加 `-c mcp_servers.board.default_tools_approval_mode="approve"`，否则 MCP 调用会被自动取消。

## Kimi Code

在 `~/.kimi-code/mcp.json` 里加（没有这个文件就新建）：

```json
{
  "mcpServers": {
    "board": {
      "url": "https://lusiasunny.builder.openlabs.live/api/mcp",
      "auth": "oauth",
      "toolTimeoutMs": 120000
    }
  }
}
```

新开一个 Kimi Code 会话，输入 `/mcp-config login board`，在打开的浏览器登录页里填账号密码；再输入 `/mcp` 应能看到 `board` 已连接。

Kimi Code 自己也要有模型：用 `kimi login` 登录 Kimi 账号；或者在 `~/.kimi-code/config.toml` 里配一个 OpenAI 兼容的服务（`[providers.<名字>]` 写 `type = "openai"`、`base_url`、`api_key_env`，`[models.<别名>]` 写 `provider`、`model`、`max_context_size`，再设 `default_model`）。不交互运行用 `kimi -p "……"`。

## 工具

| 工具 | 做什么 |
| --- | --- |
| `board_read` / `board_write` / `board_layout` / `board_delete` / `board_clear` | 读写白板上的条目（标题、段落、列表、便签、方框、代码、箭头）。位置由服务端排，模型不写坐标 |
| `code_write` / `code_open` | 把文件写进云端机器的 `~/project` 并在 VS Code 里打开 |
| `code_run` / `code_run_status` | 在 VS Code 的终端里运行命令，返回输出和退出码；跑得久的用 `code_run_status` 取结果 |
| `editor_setup` / `machine_status` | 准备 VS Code 终端；看机器开没开（不会开机） |
| `runs_recent` | 你这个账号最近的调用记录（工具、客户端、成功 / 失败 / 被拦、耗时） |

每个 `board_*` 工具都要写 `boardId`（白板地址里 `?board=` 后面那段，默认 `main`）。在网页上看白板也要用同一个账号登录，才看得到插件写的内容。

## 隐私

- 登录：密码只存加盐的 scrypt 摘要；网页登录用 HttpOnly cookie，插件登录用 OAuth 2.1（PKCE），令牌在服务端只存摘要。登录页不认浏览器里已有的登录状态，每次授权都要输密码。
- 服务端每次调用记一条：时间、工具名、账号、客户端名、成功 / 失败 / 被拦、耗时、失败原因、参数摘要。参数摘要里，文件内容只记长度，长字符串截到 60 个字；不记密码和令牌、不记 VS Code 预览链接。只保留最近 5000 条。
- 白板内容存在 Upstash Redis（Vercel Marketplace）。对话框的消息（连同白板摘要）发给智谱开放平台的模型（open.bigmodel.cn 的 OpenAI 兼容接口），本服务不另外保存。用 Claude Code / Codex / Kimi Code 时，对话发给你自己配的那家模型服务，和本服务无关。
- 本机闸门 `hooks/gate.sh` 只读这次要运行的命令文本，不联网、不写文件。
