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

Please **do not** report security vulnerabilities in public GitHub Issues or pull requests.

If you discover a security issue (for example, in the installer scripts, auto-updater, archive extraction, local HTTP Web State Cabin, or clipboard/HTML handling):

1. Open a private report via **GitHub Security Advisories** (`Security -> Advisories -> Report a vulnerability`) on this repository.
2. Include the affected version, OS/architecture, minimal reproduction steps, and potential impact.

We aim to acknowledge reports promptly, investigate, and ship a patched SemVer release before public disclosure.
