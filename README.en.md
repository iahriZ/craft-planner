# PoE2 Craft Planner (`craft-planner` & `craft-planner-agent`)

[![By iAhri · Bilibili](https://img.shields.io/static/v1?label=By%20iAhri%20%C2%B7%20Bilibili&message=iAhri%E9%80%B2%E8%BB%8D&color=00AEEC&logo=bilibili&logoColor=white)](https://space.bilibili.com/777537)
[![Releases](https://img.shields.io/github/v/release/iahriZ/craft-planner?label=Releases&color=24292F&logo=github)](https://github.com/iahriZ/craft-planner/releases)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL--3.0-blue.svg)](LICENSE)

[简体中文](README.md) | **English**

PoE2 Craft Planner helps you plan how to craft items in **Path of Exile 2** and estimate success probabilities and expected costs. The desktop app and agent share the same crafting rules and data.

1. **`poe2-craft-planner` (Windows Standalone Desktop App)**: Single-file `.exe` with native Direct3D 11 rendering, zero external dependencies, ready to run on double-click, with built-in auto-updates.
2. **`craft-planner-agent` (Cross-Platform AI MCP + Local Web/HTML State Cabin)**: Static single binary (Windows / macOS / Linux) with one-command setup for Antigravity, Claude Desktop, Claude Code, Cursor, Windsurf, and Codex. Supports item screenshots and `Ctrl+C` text parsing, live `poe.ninja` pricing (including Verisium alloy essences), exact MDP expected-cost solving, clickable Equipment State Cabin branch navigation, and background self-updates.

> This tool performs offline probability modeling and expected-cost optimization only. It does not automate gameplay, read game memory, or execute trades.

## Release notes

[Latest stable release and changes](https://github.com/iahriZ/craft-planner/releases/latest) · [All releases](https://github.com/iahriZ/craft-planner/releases)

- [v0.60.0](https://github.com/iahriZ/craft-planner/releases/tag/v0.60.0) updated the crafting data for **PoE2 1.0.1** (Conquerors of Wraeclast), covering 61 base item classes and 3,589 mod records. The new **Calculate Fracture Savings** option in the desktop app compares estimated crafting costs for different fractured modifiers.

To check your installed game data version, base class count, and mod count, open **Data & Rules** in the desktop app or ask the agent to call `get_database_info`.

---

## 1. `poe2-craft-planner` (Windows Standalone Desktop App)

1. Open the [latest stable release](https://github.com/iahriZ/craft-planner/releases/latest) and download `poe2-craft-planner-<version>-windows-amd64.exe` under **Assets**.
2. (Optional) Verify the file integrity against `SHA256SUMS.txt` from the same release.
3. Place the file in any writable folder and double-click it to launch. The app includes item data and an offline price snapshot. It saves settings under `%APPDATA%\poe2-craft-planner\`.

### Desktop Auto-Update

- Built-in auto-updates can be configured under **Settings -> Updates** (toggle automatic checks, automatic download and install, run a manual check, or relaunch in one click; a dot indicator appears on the Settings button when an update is ready).
- Before replacing the executable, the updater verifies `SHA256SUMS.txt` and runs the candidate binary's `--version` and `--self-check` in an isolated environment so your active session is never interrupted.
- CLI flags: `--version`, `--check-update`, `--update`, and `--no-auto-update`. Setting `CRAFT_PLANNER_NO_AUTO_UPDATE=1` also disables background checks.
- **`v39` and earlier** lack the updater. Follow the steps above to replace the old `.exe` with the latest stable release.

---

## 2. `craft-planner-agent` (One-Command AI MCP Setup)

No Go toolchain required. The installer automatically **fetches the latest stable release archive (`.zip` on Windows, `.tar.gz` on macOS/Linux) -> verifies SHA-256 -> extracts the binary and `SKILL.md` -> runs `--version` and `--self-check` -> detects installed AI clients and updates their MCP configs and `SKILL.md`** (supports Antigravity, Claude Desktop, Claude Code, Cursor, and Windsurf; creates a `.bak` backup before editing and preserves existing entries).

### Option 1: Copy and Paste This Prompt to Your AI Agent (Recommended)

If you use Antigravity, Claude Code, Cursor, Windsurf, or Codex, copy the entire block below and paste it directly into a chat to let your agent install and configure everything for you:

```text
Please install and configure the local PoE2 Craft Planner MCP server (`craft-planner-agent`) for me:
1. Clone https://github.com/iahriZ/craft-planner.git into a sensible local directory (for example, ~/craft-planner; if it already exists, pull the latest changes first).
2. Run the matching one-command installer inside that repository for my current OS:
   - Windows (PowerShell): powershell -ExecutionPolicy Bypass -File .\scripts\install-agent.ps1
   - macOS / Linux: bash ./scripts/install-agent.sh
3. Verify that the script downloads the latest stable archive, passes SHA-256 verification, and passes both `--version` and `--self-check`.
4. If the AI client I am currently using (such as Antigravity, Claude Code, Cursor, Windsurf, or Codex) was not auto-configured by the script, merge the `craft-planner-agent` MCP entry (`args: ["--mcp"]`) into its MCP config (backing up the existing config first) and copy the extracted `SKILL.md` into its Skills directory.
5. When done, report the installed binary path, version, configured clients, and whether I need to restart or reload the client to activate it.
```

### Option 2: Run the Installer Manually in Your Terminal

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

After installation, **restart or reload your AI client (or open a new chat)** so it uses `craft-planner-agent` whenever you share an item screenshot or ask for a crafting plan.

> Common options:
> - The installer defaults to the latest stable release. To install a specific release, append `-Version v0.60.0` to the PowerShell command or run `bash ./scripts/install-agent.sh v0.60.0` on macOS/Linux. Replace `v0.60.0` with the desired release tag.
> - Skip automatic client configuration and print the manual snippet only: `-NoAutoConfig` (PowerShell) or `--no-auto-config` (macOS/Linux).

### Agent Auto-Update

- In `--mcp` mode, the agent checks for stable releases in the background every 24 hours, verifies `SHA256SUMS.txt` and `--self-check`, replaces the binary safely, and syncs installed `SKILL.md` files. The new version takes effect the next time your AI client restarts the MCP server.
- Run `craft-planner-agent --check-update` or `craft-planner-agent --update` anytime to check or update manually. To disable background updates, pass `--no-auto-update` in the MCP `args` list or set `CRAFT_PLANNER_NO_AUTO_UPDATE=1`.
- **`v39` and earlier** lack the updater. Run the installer again without a version to install the latest stable release.

<details>
<summary>Manual Configuration Reference (if your client was not detected automatically)</summary>

Merge the following snippet into your client's MCP configuration file. Copy `SKILL.md` from the same archive as the agent binary into your client's Skills directory.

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

### MCP Tools Overview

| Tool | Purpose |
| --- | --- |
| `get_database_info` | Check the app version (`app_version`), game data version (`active_version`), base class and mod counts, pricing, and update status (`update_status`) |
| `search_mods` | Search real `mod_id` values and tier ranges by base class and Chinese/English keywords |
| `parse_item_text` | Deterministically parse in-game `Ctrl+C` / `Ctrl+Alt+C` item text |
| `resolve_visual_item` | Ground AI screenshot drafts against the local database and emit disambiguation prompts |
| `refresh_prices` | Fetch TTL-cached live rates from `poe.ninja` by league (including alloy essences and omens) |
| `override_price` | Override a single material price (or clear the override to restore live pricing) |
| `validate_plan` | Validate starting locked-mod slot syncing, prefix/suffix caps, and mod-family exclusions |
| `solve_plan` | Exact MDP solver (default 48,000 states, `-1` for unlimited) returning a compact summary, local Web State Cabin URL, and offline HTML guide |
| `get_step` | Expand any `step_key` (`step-1` / `loop-1` / `branch-N`) on demand |
| `re_solve_from_branch` | Promote any branch drop outcome to a new starting item and run a rolling re-solve |

---

## 3. Reporting Issues

[Report a desktop bug](https://github.com/iahriZ/craft-planner/issues/new?template=desktop-bug.yml) · [Report an Agent / MCP bug](https://github.com/iahriZ/craft-planner/issues/new?template=agent-mcp-bug.yml) · [Request a feature](https://github.com/iahriZ/craft-planner/issues/new?template=feature-request.yml)

Include the steps to reproduce the problem, what happened, and what you expected. **Issues and attachments are public.** Review any prefilled text, item text, screenshots, and attachments. Remove names, account details, private paths, passwords, tokens, and other sensitive information before submitting. Use the [security policy](SECURITY.md) to report vulnerabilities privately.

### Desktop

In versions that support drafts, follow these steps.

1. Select **Report an issue** above **Settings** in the left sidebar or choose **Settings → About → Report a bug** to start a draft. To include a recent event, choose **Settings → Data → Diagnostic logs → Report a bug**. You can also start from an item parsing error, a calculation result, or a crash notice on the next launch.
2. Describe the problem, choose what to include, and select **Preview report**. The optional item summary is off by default. It uses recognized configuration values and excludes raw clipboard text.
3. Select **Open on GitHub** to review and submit the issue yourself. GitHub receives the prefilled fields as soon as you open the link. Your browser may keep them in its history. For long links, follow the copy prompt and paste the remaining text into the form.

If the form opens without prefilled text, try **Copy diagnostic info** under **Settings → Data → Diagnostic logs** and paste it into the form. You can also enter the app version and Windows version if known. If the app won't open, use the desktop form above and describe how you launched it and any error you saw. Diagnostics and logs are optional.

To share logs, use **Export diagnostics** from the diagnostic settings if available. Open and check the ZIP before attaching it. Attach a sanitized copy or paste relevant lines from `desktop.log`.

### Agent / MCP

In supported versions, ask your MCP client to call `get_database_info` with `{"include_feedback": true}` to review the environment, latest incident, and a prefilled link. The Agent never opens the link, submits an issue, or uploads logs automatically.

For a manual report, include the version number shown by `craft-planner-agent --version`, your OS, and your processor architecture. If the command fails, give the installed release tag or say the version is unknown. Include the MCP client or mode, tool name, and steps to reproduce with sensitive details removed.

### Diagnostic Logs

If logs are available, find them on your machine in the following locations.

| OS | Default folder | Log files |
| --- | --- | --- |
| Windows | `%APPDATA%\poe2-craft-planner\logs\` | `desktop.log`, `agent-<pid>.log` |
| macOS | `~/Library/Application Support/poe2-craft-planner/logs/` | `agent-<pid>.log` |
| Linux | `~/.config/poe2-craft-planner/logs/` | `agent-<pid>.log` |

On Linux, if you set `XDG_CONFIG_HOME`, look for `poe2-craft-planner/logs/` inside that directory.

---

## 4. Data Sources & Credits

- Game affixes, base classes, and multilingual translations: curated from [PoE2DB](https://poe2db.tw/).
- Live league currency, essence, omen, and rune rates: sourced from [poe.ninja (PoE2 Economy)](https://poe.ninja/poe2/economy).
- Native desktop GUI framework: [egoist/mygo](https://github.com/egoist/mygo) (MIT License).

---

## 5. License

This project is licensed under the [GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE).
