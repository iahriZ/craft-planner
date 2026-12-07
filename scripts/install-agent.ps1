param(
    [string]$Version = "v37",
    [string]$Repo = "iahriZ/craft-planner",
    [string]$OutBin = ".\bin\craft-planner-agent.exe"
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

Write-Host "[1/4] Downloading $assetName from $binUrl ..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $binUrl -OutFile $OutBin -UseBasicParsing -TimeoutSec 180

Write-Host "[2/4] Verifying SHA-256 checksum against SHA256SUMS.txt ..." -ForegroundColor Cyan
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

Write-Host "[3/4] Running --self-check ..." -ForegroundColor Cyan
& $OutBin --self-check
if ($LASTEXITCODE -ne 0) {
    throw "--self-check failed with exit code $LASTEXITCODE"
}

$absBin = (Resolve-Path $OutBin).Path
$absBinJson = $absBin.Replace('\', '\\')
$skillPath = (Resolve-Path '.\skills\craft-planner-agent\SKILL.md').Path

Write-Host "[4/4] Ready! Add the following MCP server config to your AI client:" -ForegroundColor Green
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
Write-Host "Skill file: $skillPath" -ForegroundColor Yellow
