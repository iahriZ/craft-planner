# PoE2 Craft Planner (`craft-planner` & `craft-planner-agent`)

[![By iAhri · Bilibili](https://img.shields.io/static/v1?label=By%20iAhri%20%C2%B7%20Bilibili&message=iAhri%E9%80%B2%E8%BB%8D&color=00AEEC&logo=bilibili&logoColor=white)](https://space.bilibili.com/777537)
[![Releases](https://img.shields.io/github/v/release/iahriZ/craft-planner?label=Releases&color=24292F&logo=github)](https://github.com/iahriZ/craft-planner/releases)

[简体中文](README.md) | **English**

An offline expected-cost crafting planner suite for **Path of Exile 2 (PoE2 `0.5.5h`)**, shipping two zero-dependency binaries powered by the same core engine:

1. **`poe2-craft-planner` (Windows Standalone Desktop App)**: Single-file `.exe` with native Direct3D 11 rendering, zero external dependencies, ready to run on double-click, with built-in auto-updates.
2. **`craft-planner-agent` (Cross-Platform AI MCP + Local Web/HTML State Cabin)**: Static single binary (Windows / macOS / Linux) with one-command setup for Antigravity, Claude Desktop, Claude Code, Cursor, Windsurf, and Codex. Supports item screenshots and `Ctrl+C` text parsing, live `poe.ninja` pricing (including Verisium alloy essences), exact MDP expected-cost solving, clickable Equipment State Cabin branch navigation, and background self-updates.

> This tool performs offline probability modeling and expected-cost optimization only. It does not automate gameplay, read game memory, or execute trades.

---

## 1. `poe2-craft-planner` (Windows Standalone Desktop App)

1. Go to [Releases](https://github.com/iahriZ/craft-planner/releases/latest) and download `poe2-craft-planner-<version>-windows-amd64.exe` (for example, `poe2-craft-planner-0.39.0-windows-amd64.exe`).
2. (Optional) Verify the file integrity against `SHA256SUMS.txt` from the same release.
3. Place it in any writable folder and double-click to launch. All 55 base item classes, 3,005 mod definitions, and offline price snapshots are embedded; settings and caches are stored automatically under `%APPDATA%\poe2-craft-planner\`.

### Desktop Auto-Update

- Built-in auto-updates can be configured under **Settings -> Updates** (toggle automatic checks, automatic download and install, run a manual check, or relaunch in one click; a dot indicator appears on the Settings button when an update is ready).
- Before replacing the executable, the updater verifies `SHA256SUMS.txt` and runs the candidate binary's `--version` and `--self-check` in an isolated environment so your active session is never interrupted.
- CLI flags: `--version`, `--check-update`, `--update`, and `--no-auto-update`. Setting `CRAFT_PLANNER_NO_AUTO_UPDATE=1` also disables background checks.
- **Upgrading from older versions**: Releases `v39` and earlier do not include the updater. Download and replace manually once to move to `v0.39.0` or newer, and future updates will apply automatically.

---

## 2. `craft-planner-agent` (One-Command AI MCP Setup)

No Go toolchain required. The installer automatically **fetches the latest stable release archive (`.zip` on Windows, `.tar.gz` on macOS/Linux) -> verifies SHA-256 -> extracts the binary and `SKILL.md` -> runs `--version` and `--self-check` -> detects installed AI clients and updates their MCP configs and `SKILL.md`** (supports Antigravity, Claude Desktop, Claude Code, Cursor, and Windsurf; creates a `.bak` backup before editing and preserves existing entries):

### Windows (PowerShell)
```powershell
git clone https://github.com/iahriZ/craft-planner.git
cd craft-planner
powershell -ExecutionPolicy Bypass -File .\scripts\install-agent.ps1
```

### macOS / Linux
```bash
git clone https://github.com/iahriZ/craft-planner.git
cd craft-planner
bash ./scripts/install-agent.sh
```

After installation, **restart or reload your AI client (or open a new chat)** so it uses `craft-planner-agent` whenever you share an item screenshot or ask for a crafting plan.

> Common options:
> - Pin a specific release: `-Version v0.39.0` (PowerShell) or `bash ./scripts/install-agent.sh v0.39.0` (macOS/Linux).
> - Skip automatic client configuration and print the manual snippet only: `-NoAutoConfig` (PowerShell) or `--no-auto-config` (macOS/Linux).

### Agent Auto-Update

- In `--mcp` mode, the agent checks for stable releases in the background every 24 hours, verifies `SHA256SUMS.txt` and `--self-check`, replaces the binary safely, and syncs installed `SKILL.md` files. The new version takes effect the next time your AI client restarts the MCP server.
- Run `craft-planner-agent --check-update` or `craft-planner-agent --update` anytime to check or update manually. To disable background updates, pass `--no-auto-update` in the MCP `args` list or set `CRAFT_PLANNER_NO_AUTO_UPDATE=1`.
- **Upgrading from older versions**: Releases `v39` and earlier do not include the updater. Re-run the installer once to upgrade to `v0.39.0` or newer, and future updates will apply automatically.

<details>
<summary>Manual Configuration Reference (if your client was not detected automatically)</summary>

Merge the following snippet into your client's MCP configuration file, and copy `SKILL.md` from the release archive (or [skills/craft-planner-agent/SKILL.md](skills/craft-planner-agent/SKILL.md)) into your client's Skills directory:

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
| `get_database_info` | Inspect embedded PoE2 database version, 55 base classes, current pricing status, `app_version`, and `update_status` (including `restart_required`) |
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

## 3. Data Sources & Credits

- Game affixes, base classes, and multilingual translations: curated from [PoE2DB](https://poe2db.tw/).
- Live league currency, essence, omen, and rune rates: sourced from [poe.ninja (PoE2 Economy)](https://poe.ninja/poe2/economy).
- Native desktop GUI framework: [egoist/mygo](https://github.com/egoist/mygo) (MIT License).

---

<div align="right">Made by iAhri · Bilibili: iAhri進軍</div>
