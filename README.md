# PoE2 Craft Planner (`craft-planner` & `craft-planner-agent`)

[![iAhri制作 · B站](https://img.shields.io/static/v1?label=iAhri%E5%88%B6%E4%BD%9C%20%C2%B7%20B%E7%AB%99&message=iAhri%E9%80%B2%E8%BB%8D&color=00AEEC&logo=bilibili&logoColor=white)](https://space.bilibili.com/777537)
[![Releases](https://img.shields.io/github/v/release/iahriZ/craft-planner?label=%E5%8F%91%E5%B8%83%E9%A1%B5&color=24292F&logo=github)](https://github.com/iahriZ/craft-planner/releases)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL--3.0-blue.svg)](LICENSE)

**简体中文** | [English](README.en.md)

PoE2 Craft Planner 帮你规划《流放之路 2》（Path of Exile 2）的装备制作步骤，估算成功概率和期望成本。桌面版和 Agent 共用同一套工艺规则和数据。

1. **`poe2-craft-planner`（Windows Standalone 桌面版）**：单文件独立 `.exe`，纯原生 Direct3D 11 渲染、零外部依赖，双击即用，内置自动更新。
2. **`craft-planner-agent`（跨平台 AI MCP + 本地 Web/HTML 状态舱）**：纯静态单二进制（Windows / macOS / Linux），一键接入 Antigravity / Claude Desktop / Claude Code / Cursor / Windsurf / Codex，支持发装备截图或 `Ctrl+C` 文本精确建档、实时 `poe.ninja` 拉价（含 Verisium 合金精华实价同步）、MDP 期望成本求解、可点击「装备状态舱」分支跳转，以及后台自动更新。

> 本工具仅做离线/本地概率与期望成本规划，不执行任何游戏内自动操作、内存读取或自动交易。

## 版本说明

[最新正式版与更新日志](https://github.com/iahriZ/craft-planner/releases/latest) · [全部版本](https://github.com/iahriZ/craft-planner/releases)

- [v0.60.0](https://github.com/iahriZ/craft-planner/releases/tag/v0.60.0) 同步了 **PoE2 1.0.1**「瓦尔克拉斯征服者」赛季的工艺数据，收录 61 类底材和 3,589 条词缀记录。桌面版新增「锁词收益计算」，可比较不同锁词方案预计节省的制作成本。

打开桌面版的「数据与规则」，或让 Agent 调用 `get_database_info`，即可查看本机加载的游戏数据版本、底材类别数和词缀数。

---

## 一、`poe2-craft-planner`（Windows Standalone 桌面版）

1. 打开[最新正式版](https://github.com/iahriZ/craft-planner/releases/latest)，在 **Assets** 中下载 `poe2-craft-planner-<版本号>-windows-amd64.exe`。
2. （可选）对照同版本的 `SHA256SUMS.txt` 校验文件完整性。
3. 将文件放在任意可写目录，双击运行。程序内置装备数据和离线价格快照，配置保存在 `%APPDATA%\poe2-craft-planner\`。

### 桌面版自动更新

- 内置自动更新，可在右上角「设置 -> 更新」中控制自动检查与自动下载安装，也可手动检查更新或点击一键重启生效（有新版本就绪时，设置按钮会显示提示点）。
- 更新前会自动核对 `SHA256SUMS.txt` 并执行新版本 `--version` / `--self-check` 自检，校验通过后才会替换程序，当前会话不受打断。
- 支持命令行参数：`--version`、`--check-update`、`--update`、`--no-auto-update`；设置环境变量 `CRAFT_PLANNER_NO_AUTO_UPDATE=1` 也可关闭后台自动检查。
- **`v39` 及更早版本**没有自动更新功能。请按上面的步骤手动下载最新正式版，替换旧的 `.exe` 文件。

---

## 二、`craft-planner-agent`（AI MCP 一键自动部署）

无需安装 Go 环境，一键完成：**自动获取最新正式版压缩包（Windows `.zip` / macOS & Linux `.tar.gz`）→ SHA-256 校验 → 解压单二进制与 `SKILL.md` → `--version` / `--self-check` 自检 → 自动检测并写入已安装的 AI 客户端 MCP 配置与 `SKILL.md`**（支持 Antigravity / Claude Desktop / Claude Code / Cursor / Windsurf；改写前自动生成 `.bak` 备份，保留已有配置）。

### 方式一：直接复制下面这段话发给你的 AI Agent（推荐）

如果你正在使用 Antigravity、Claude Code、Cursor、Windsurf 或 Codex，不需要自己敲命令，直接把下面整段话复制发给它即可自动装好：

```text
请帮我安装并配置 PoE2 Craft Planner 的本地 MCP 工具 `craft-planner-agent`：
1. 根据当前操作系统，把仓库 https://github.com/iahriZ/craft-planner.git 克隆到合适的本地目录（如 ~/craft-planner；若已存在则先拉取最新代码）。
2. 进入仓库目录并运行对应的一键安装脚本：
   - Windows (PowerShell): powershell -ExecutionPolicy Bypass -File .\scripts\install-agent.ps1
   - macOS / Linux: bash ./scripts/install-agent.sh
3. 确认脚本下载最新正式版压缩包、通过 SHA-256 校验并成功跑通 `--version` 与 `--self-check`。
4. 如果当前正在使用的 AI 客户端（如 Antigravity / Claude Code / Cursor / Windsurf / Codex）未被脚本自动识别，请帮我把 `craft-planner-agent`（args: ["--mcp"]）合并写入其 MCP 配置，并把解压出的 `SKILL.md` 复制到对应 Skills 目录（改写配置前先保留备份）。
5. 完成后告诉我安装路径、版本号、已配置的客户端列表，以及是否需要重启/重载客户端使其生效。
```

### 方式二：手动在终端执行安装脚本

#### Windows (PowerShell)
```powershell
git clone https://github.com/iahriZ/craft-planner.git
cd craft-planner
powershell -ExecutionPolicy Bypass -File .\scripts\install-agent.ps1
```

#### macOS / Linux
```bash
git clone https://github.com/iahriZ/craft-planner.git
cd craft-planner
bash ./scripts/install-agent.sh
```

执行完成后，**重启/重载你的 AI 客户端（或新开对话）**即可在发装备截图或提问做装流程时默认自动调用 `craft-planner-agent`。

> 常用选项：
> - 默认安装最新正式版。要指定版本，可在 PowerShell 命令末尾加上 `-Version v0.60.0`，或在 macOS/Linux 上运行 `bash ./scripts/install-agent.sh v0.60.0`。将 `v0.60.0` 换成所需的版本号。
> - 跳过自动写入、仅下载并打印手动配置：`-NoAutoConfig`（PowerShell）或 `--no-auto-config`（macOS/Linux）。

### Agent 自动更新

- 在 `--mcp` 模式下默认每 24 小时后台检查一次稳定版更新，自动完成 `SHA256SUMS.txt` 校验、`--self-check` 验证、无感替换二进制并同步已安装的 `SKILL.md`，下次重启 AI 客户端即可生效。
- 可随时手动执行 `craft-planner-agent --check-update` 检查更新或 `craft-planner-agent --update` 立即更新；如需关闭后台自动更新，可在 MCP `args` 中加入 `--no-auto-update` 或设置环境变量 `CRAFT_PLANNER_NO_AUTO_UPDATE=1`。
- **`v39` 及更早版本**没有自动更新功能。请重新运行上方安装脚本，升级到最新正式版。

<details>
<summary>手动配置参考（仅在未自动检测到客户端时使用）</summary>

将以下片段合并到客户端的 MCP 配置文件，再将与 Agent 同一压缩包内的 `SKILL.md` 复制到客户端的 Skills 目录。

```json
{
  "mcpServers": {
    "craft-planner-agent": {
      "command": "/path/to/craft-planner/bin/craft-planner-agent",
      "args": ["--mcp"]
    }
  }
}
```

</details>

### MCP 工具一览

| 工具名 | 作用 |
| --- | --- |
| `get_database_info` | 查看程序版本（`app_version`）、游戏数据版本（`active_version`）、底材类别数、词缀数、价格和更新状态（`update_status`） |
| `search_mods` | 按底材与中英文关键词检索真实 `mod_id` 与 T 级区间 |
| `parse_item_text` | 确定性解析游戏内 `Ctrl+C` / `Ctrl+Alt+C` 装备文本 |
| `resolve_visual_item` | 将 AI 看图草稿对齐本地数据库并输出歧义确认清单 |
| `refresh_prices` | 按赛季从 `poe.ninja` 拉取带 TTL 缓存的最新汇率（含合金精髓与预兆） |
| `override_price` | 覆盖单品材料价格（或恢复在线价） |
| `validate_plan` | 校验起始锁词同步占位、前后缀上限与同族互斥 |
| `solve_plan` | 精确 MDP 求解（默认 48,000 态，支持 `-1` 无上限），输出精简摘要 + 本地 Web 状态舱 URL + 离线 HTML |
| `get_step` | 按需展开任意 `step_key`（`step-1` / `loop-1` / `branch-N`） |
| `re_solve_from_branch` | 以指定分支的实际掉落结果设为新起点滚动重算 |

---

## 三、问题反馈

[反馈桌面版问题](https://github.com/iahriZ/craft-planner/issues/new?template=desktop-bug.yml) · [反馈 Agent / MCP 问题](https://github.com/iahriZ/craft-planner/issues/new?template=agent-mcp-bug.yml) · [提交功能建议](https://github.com/iahriZ/craft-planner/issues/new?template=feature-request.yml)

请写明复现步骤、实际结果和预期结果。**Issue 和附件均公开**。提交前请检查预填内容、装备文本、截图和附件，移除姓名、账号、私人路径、密码、令牌等敏感信息。安全漏洞请按[安全政策](SECURITY.md)私下报告。

### 桌面版

支持生成草稿的版本可按以下步骤反馈。

1. 点击左侧菜单中 **设置** 上方的 **问题反馈**，或通过 **设置 → 关于 → 反馈问题** 新建草稿。可在 **设置 → 数据 → 诊断日志与反馈 → 反馈问题** 选择最近的异常，也可以从解析错误、计算结果或崩溃后的启动提示进入。
2. 填写问题描述，选择要附带的信息，点击 **预览报告**。装备及目标配置默认关闭，勾选后只附带识别出的配置。原始剪贴板文本不会自动加入报告。
3. 点击 **在 GitHub 中打开**，确认内容后自行提交。打开链接时 GitHub 就会收到预填内容，浏览器也可能保留记录。链接过长时，请按按钮提示复制并粘贴未预填的内容。

如果表单没有预填内容，可尝试在 **设置 → 数据 → 诊断日志与反馈** 点击 **复制诊断信息** 并手动粘贴。也可以填写你知道的应用版本和 Windows 版本。如果应用无法启动，直接打开上方的桌面版表单，说明启动方式和报错。诊断信息和日志均为选填。

如果需要提供日志，可以在诊断设置中使用 **导出诊断包**。请先打开并检查 ZIP 的内容，只附上已移除敏感信息的诊断包，或从 `desktop.log` 中摘取相关日志。

### Agent / MCP

在支持反馈的版本中，可以请 MCP 客户端调用 `get_database_info` 并传入 `{"include_feedback": true}`，查看环境、最近的异常及预填链接。Agent 不会自动打开浏览器、提交 Issue 或上传日志。

手动填写时，请提供 `craft-planner-agent --version` 显示的版本号、操作系统和处理器架构。如果命令无法运行，可填写安装时使用的版本号，或注明版本未知。请附上相关的 MCP 客户端或运行方式、工具名和经过脱敏的复现步骤。

### 诊断日志

默认日志目录和文件名如下。

| 系统 | 默认目录 | 日志文件 |
| --- | --- | --- |
| Windows | `%APPDATA%\poe2-craft-planner\logs\` | `desktop.log`、`agent-<pid>.log` |
| macOS | `~/Library/Application Support/poe2-craft-planner/logs/` | `agent-<pid>.log` |
| Linux | `~/.config/poe2-craft-planner/logs/` | `agent-<pid>.log` |

在 Linux 上，如果设置了 `XDG_CONFIG_HOME`，请到其下的 `poe2-craft-planner/logs/` 查找。

---

## 四、数据来源与致谢

- 游戏词缀、底材与多语译名数据：整理自 [PoE2DB（流亡編年史）](https://poe2db.tw/)。
- 赛季实时通货/精髓/预兆/符文汇率：获取自 [poe.ninja (PoE2 Economy)](https://poe.ninja/poe2/economy)。
- 桌面端原生图形界面框架：[egoist/mygo](https://github.com/egoist/mygo)（MIT License）。

---

## 五、开源协议

本项目采用 [GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE) 协议开源。
