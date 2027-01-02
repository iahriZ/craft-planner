# Security Policy

## Supported Versions

Security fixes are provided for the **latest stable SemVer release** (`vMAJOR.MINOR.PATCH`) published to [iahriZ/craft-planner](https://github.com/iahriZ/craft-planner/releases). Older releases and prereleases are not maintained.

## Scope & Safety Guarantees

PoE2 Craft Planner (`poe2-craft-planner` and `craft-planner-agent`) is strictly an offline crafting probability and expected-cost calculator:

- It does **not** read Path of Exile 2 process memory, hook/inject into the game client, automate gameplay, or execute trades.
- It does **not** collect accounts, session cookies, or personal telemetry.
- Network access is limited to:
  1. Optional league price refreshes from `poe.ninja`.
  2. Optional release checks and verified binary updates from GitHub Releases (`iahriZ/craft-planner`), enforced over HTTPS with `SHA256SUMS.txt` verification and isolated `--version` / `--self-check` validation before replacing any executable.
- The embedded Web State Cabin binds exclusively to loopback (`127.0.0.1`).
- Feedback drafts are prepared locally. Opening a prefilled issue link sends its fields to GitHub through your browser, which may retain them in its history. Review the draft before opening the link. Attachments and submission are manual.

## Verifying Official Binaries

Always download binaries only from [iahriZ/craft-planner Releases](https://github.com/iahriZ/craft-planner/releases) and verify their SHA-256 hash against the accompanying `SHA256SUMS.txt`:

```powershell
# Windows (PowerShell)
Get-FileHash .\poe2-craft-planner-0.39.0-windows-amd64.exe -Algorithm SHA256
```

```bash
# macOS / Linux
shasum -a 256 craft-planner-agent-0.39.0-*.tar.gz
```

## Reporting a Vulnerability

Keep vulnerability details and attachments out of public GitHub issues, pull requests, and comments.

If the [repository's Security tab](https://github.com/iahriZ/craft-planner/security) offers **Report a vulnerability**, use it to open a private report. If the option is unavailable, contact the maintainer privately to arrange a secure way to share the report. Keep the initial message free of vulnerability details and attachments.

Once you have a private channel, include the affected version, operating system and architecture, steps to reproduce, and potential impact. Remove credentials and personal information from any attachments.

We aim to acknowledge reports promptly, investigate, and ship a patched SemVer release before public disclosure.

### 报告安全漏洞

请将漏洞细节和附件留在私下报告中，避免发布到公开的 GitHub Issue、Pull Request 或评论里。

如果[仓库的 Security 页面](https://github.com/iahriZ/craft-planner/security)提供 **Report a vulnerability**，请使用该按钮提交私密报告。如果没有该选项，请先私下联系维护者，商定安全的提交方式。首次联系时请省去漏洞细节和附件。

确认私密渠道后，请提供受影响的版本、操作系统和架构、复现步骤及潜在影响，并移除附件中的凭据和个人信息。
