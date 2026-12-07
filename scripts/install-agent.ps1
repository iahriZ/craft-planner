param(
    [string]$Version = "v38",
    [string]$Repo = "iahriZ/craft-planner",
    [string]$OutBin = ".\bin\craft-planner-agent.exe",
    [switch]$NoAutoConfig
)

$ErrorActionPreference = "Stop"

$assetName = "craft-planner-agent-$Version-windows-amd64.exe"
$baseUrl = "https://github.com/$Repo/releases/download/$Version"
$binUrl = "$baseUrl/$assetName"
$sumUrl = "$baseUrl/SHA256SUMS.txt"

$outDir = Split-Path -Parent $OutBin
if ($outDir -and -not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

Write-Host "[1/5] Downloading $assetName from $binUrl ..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $binUrl -OutFile $OutBin -UseBasicParsing -TimeoutSec 180

Write-Host "[2/5] Verifying SHA-256 checksum against SHA256SUMS.txt ..." -ForegroundColor Cyan
$sumsRaw = (Invoke-WebRequest -Uri $sumUrl -UseBasicParsing -TimeoutSec 60).Content
$expected = $null
foreach ($line in ($sumsRaw -split "`r?`n")) {
    if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
        if ($Matches[2].Trim() -eq $assetName) {
            $expected = $Matches[1].ToLower()
            break
        }
    }
}
if (-not $expected) {
    throw "Could not find $assetName in SHA256SUMS.txt"
}
$actual = (Get-FileHash -Path $OutBin -Algorithm SHA256).Hash.ToLower()
if ($actual -ne $expected) {
    Remove-Item -Path $OutBin -Force -ErrorAction SilentlyContinue
    throw "SHA-256 mismatch! expected=$expected actual=$actual"
}
Write-Host "  SHA-256 OK: $actual" -ForegroundColor Green

Write-Host "[3/5] Running --self-check ..." -ForegroundColor Cyan
& $OutBin --self-check
if ($LASTEXITCODE -ne 0) {
    throw "--self-check failed with exit code $LASTEXITCODE"
}

$absBin = (Resolve-Path $OutBin).Path
$absBinSlash = $absBin.Replace('\', '/')
$absBinJson = $absBin.Replace('\', '\\')
$skillSrc = Join-Path (Split-Path -Parent $PSScriptRoot) "skills\craft-planner-agent\SKILL.md"
if (Test-Path $skillSrc) {
    $skillSrc = (Resolve-Path $skillSrc).Path
} else {
    $skillSrc = $null
}

function Register-McpJson {
    param(
        [string]$ClientName,
        [string]$ConfigPath,
        [string]$CommandPath
    )
    $parentDir = Split-Path -Parent $ConfigPath
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }
    $obj = $null
    if (Test-Path $ConfigPath) {
        $raw = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8
        if ($raw -and $raw.Trim().Length -gt 0) {
            try {
                $obj = $raw | ConvertFrom-Json
            } catch {
                Write-Warning "  [$ClientName] Skipped (invalid JSON in $ConfigPath)"
                return $false
            }
            Copy-Item -LiteralPath $ConfigPath -Destination "$ConfigPath.bak" -Force
        }
    }
    if (-not $obj) {
        $obj = [PSCustomObject]@{}
    }
    if (-not ($obj.PSObject.Properties.Name -contains "mcpServers") -or -not $obj.mcpServers) {
        $obj | Add-Member -MemberType NoteProperty -Name "mcpServers" -Value ([PSCustomObject]@{}) -Force
    }
    $entry = [PSCustomObject]@{
        command = $CommandPath
        args    = @("--mcp")
    }
    $obj.mcpServers | Add-Member -MemberType NoteProperty -Name "craft-planner-agent" -Value $entry -Force
    $jsonOut = $obj | ConvertTo-Json -Depth 20
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($ConfigPath, $jsonOut + "`n", $utf8NoBom)
    Write-Host "  [MCP] $ClientName -> $ConfigPath" -ForegroundColor Green
    return $true
}

$configuredClients = @()
$installedSkills = @()

if (-not $NoAutoConfig) {
    Write-Host "[4/5] Auto-configuring detected AI clients (MCP + SKILL.md) ..." -ForegroundColor Cyan

    $homeDir = $env:USERPROFILE
    $appData = $env:APPDATA

    # 1. MCP registrations (only for clients whose config root exists)
    $mcpTargets = @(
        @{ Name = "Antigravity";    Detect = (Join-Path $homeDir ".gemini");                  Path = (Join-Path $homeDir ".gemini\config\mcp_config.json") },
        @{ Name = "Claude Desktop"; Detect = (Join-Path $appData "Claude");                   Path = (Join-Path $appData "Claude\claude_desktop_config.json") },
        @{ Name = "Claude Code";    Detect = (Join-Path $homeDir ".claude");                  Path = (Join-Path $homeDir ".claude.json") },
        @{ Name = "Cursor";         Detect = (Join-Path $homeDir ".cursor");                  Path = (Join-Path $homeDir ".cursor\mcp.json") },
        @{ Name = "Windsurf";       Detect = (Join-Path $homeDir ".codeium\windsurf");        Path = (Join-Path $homeDir ".codeium\windsurf\mcp_config.json") }
    )
    foreach ($t in $mcpTargets) {
        if ($t.Detect -and (Test-Path $t.Detect)) {
            if (Register-McpJson -ClientName $t.Name -ConfigPath $t.Path -CommandPath $absBinSlash) {
                $configuredClients += $t.Name
            }
        }
    }

    # 2. Skill installations
    if ($skillSrc) {
        $skillTargets = @(
            @{ Name = "Global Agents (~/.agents)"; Always = $true;  Detect = $homeDir;                        Dir = (Join-Path $homeDir ".agents\skills\craft-planner-agent") },
            @{ Name = "Claude Code (~/.claude)";   Always = $false; Detect = (Join-Path $homeDir ".claude");  Dir = (Join-Path $homeDir ".claude\skills\craft-planner-agent") },
            @{ Name = "Cursor (~/.cursor)";        Always = $false; Detect = (Join-Path $homeDir ".cursor");  Dir = (Join-Path $homeDir ".cursor\skills\craft-planner-agent") }
        )
        foreach ($st in $skillTargets) {
            if ($st.Always -or ($st.Detect -and (Test-Path $st.Detect))) {
                New-Item -ItemType Directory -Path $st.Dir -Force | Out-Null
                $dstSkill = Join-Path $st.Dir "SKILL.md"
                Copy-Item -LiteralPath $skillSrc -Destination $dstSkill -Force
                Write-Host "  [Skill] $($st.Name) -> $dstSkill" -ForegroundColor Green
                $installedSkills += $dstSkill
            }
        }
    }
} else {
    Write-Host "[4/5] Skipped auto-configuration (-NoAutoConfig)." -ForegroundColor Yellow
}

Write-Host "[5/5] Installation complete!" -ForegroundColor Green
if ($configuredClients.Count -gt 0) {
    Write-Host "  Auto-configured MCP for: $($configuredClients -join ', ')" -ForegroundColor Green
    Write-Host "  Please restart/reload your AI client (or open a new chat) to activate craft-planner-agent." -ForegroundColor Cyan
} else {
    Write-Host "  No known AI client config directory detected (or -NoAutoConfig set). Add this MCP config manually:" -ForegroundColor Yellow
    Write-Host @"
{
  "mcpServers": {
    "craft-planner-agent": {
      "command": "$absBinJson",
      "args": ["--mcp"]
    }
  }
}
"@
}
if ($skillSrc) {
    Write-Host "  Source SKILL.md: $skillSrc" -ForegroundColor DarkGray
}
