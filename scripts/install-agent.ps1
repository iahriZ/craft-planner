param(
    [string]$Version = "latest",
    [string]$Repo = "iahriZ/craft-planner",
    [string]$OutBin = ".\bin\craft-planner-agent.exe",
    [switch]$NoAutoConfig
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

if (-not $PSBoundParameters.ContainsKey("Repo") -and $env:CRAFT_PLANNER_REPO) {
    $Repo = $env:CRAFT_PLANNER_REPO
}
$githubBase = if ($env:CRAFT_PLANNER_GITHUB_URL) { $env:CRAFT_PLANNER_GITHUB_URL.TrimEnd("/") } else { "https://github.com" }
$apiBase = if ($env:CRAFT_PLANNER_API_URL) { $env:CRAFT_PLANNER_API_URL.TrimEnd("/") } else { "https://api.github.com" }

function Resolve-LatestTag {
    param(
        [string]$RepoName,
        [string]$GitHubUrl,
        [string]$ApiUrl
    )
    $latestPage = "$GitHubUrl/$RepoName/releases/latest"
    try {
        $req = [System.Net.HttpWebRequest]::Create($latestPage)
        $req.Method = "HEAD"
        $req.AllowAutoRedirect = $false
        $req.UserAgent = "craft-planner-installer"
        $req.Timeout = 30000
        $resp = $req.GetResponse()
        try {
            $loc = $resp.Headers["Location"]
        } finally {
            $resp.Close()
        }
        if ($loc -and $loc -match '/releases/tag/([^/?#]+)$') {
            return $Matches[1]
        }
    } catch [System.Net.WebException] {
        if ($_.Exception.Response) {
            $webResp = $_.Exception.Response
            try {
                $loc = $webResp.Headers["Location"]
            } finally {
                $webResp.Close()
            }
            if ($loc -and $loc -match '/releases/tag/([^/?#]+)$') {
                return $Matches[1]
            }
        }
    } catch {
        # Fall through to GitHub Releases API
    }

    $endpoint = "$ApiUrl/repos/$RepoName/releases/latest"
    $headers = @{
        "User-Agent" = "craft-planner-installer"
        "Accept"     = "application/vnd.github+json"
    }
    $release = Invoke-RestMethod -Uri $endpoint -Headers $headers -TimeoutSec 30
    if ($release -and $release.tag_name) {
        return [string]$release.tag_name
    }
    throw "Could not determine latest release tag for $RepoName"
}

$tag = if ([string]::IsNullOrWhiteSpace($Version) -or $Version.Equals("latest", [System.StringComparison]::OrdinalIgnoreCase)) {
    Resolve-LatestTag -RepoName $Repo -GitHubUrl $githubBase -ApiUrl $apiBase
} elseif ($Version -cmatch '^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$') {
    "v$Version"
} else {
    $Version.Trim()
}

if ($tag -cnotmatch '^v((0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*))$') {
    throw "Release tag '$tag' is not a SemVer release (expected vMAJOR.MINOR.PATCH, e.g. v0.39.0)."
}
$ver = $Matches[1]

$assetName = "craft-planner-agent-$ver-windows-amd64.zip"
$baseUrl = "$githubBase/$Repo/releases/download/$tag"
$archiveUrl = "$baseUrl/$assetName"
$sumUrl = "$baseUrl/SHA256SUMS.txt"

$outDir = Split-Path -Parent $OutBin
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$tmpDir = Join-Path ([IO.Path]::GetTempPath()) ("craft-planner-install-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
$tmpArchive = Join-Path $tmpDir $assetName
$extractDir = Join-Path $tmpDir "extract"
New-Item -ItemType Directory -Path $extractDir -Force | Out-Null

$extractedSkillDst = $null
try {
    Write-Host "[1/5] Downloading $assetName ($tag) from $archiveUrl ..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $archiveUrl -OutFile $tmpArchive -UseBasicParsing -TimeoutSec 180

    Write-Host "[2/5] Verifying SHA-256 checksum and extracting archive ..." -ForegroundColor Cyan
    $sumResp = Invoke-WebRequest -Uri $sumUrl -UseBasicParsing -TimeoutSec 60
    if ($sumResp.Content -is [byte[]]) {
        $sumsRaw = [System.Text.Encoding]::UTF8.GetString($sumResp.Content)
    } else {
        $sumsRaw = [string]$sumResp.Content
    }

    $expected = $null
    foreach ($line in ($sumsRaw -split "`r?`n")) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ($Matches[2].Trim() -ceq $assetName) {
                if ($expected) {
                    throw "Duplicate checksum entry for $assetName in SHA256SUMS.txt"
                }
                $expected = $Matches[1].ToLowerInvariant()
            }
        }
    }
    if (-not $expected) {
        throw "Could not find $assetName in SHA256SUMS.txt"
    }
    $actual = (Get-FileHash -LiteralPath $tmpArchive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -cne $expected) {
        throw "SHA-256 mismatch! expected=$expected actual=$actual"
    }
    Write-Host "  SHA-256 OK: $actual" -ForegroundColor Green

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($tmpArchive)
    try {
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -cne "craft-planner-agent.exe" -and $entry.FullName -cne "SKILL.md") {
                throw "Unexpected archive entry in ${assetName}: $($entry.FullName)"
            }
            $dest = Join-Path $extractDir $entry.FullName
            if (Test-Path -LiteralPath $dest) {
                throw "Duplicate archive entry in ${assetName}: $($entry.FullName)"
            }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $false)
        }
    } finally {
        $zip.Dispose()
    }

    $extractedBin = Join-Path $extractDir "craft-planner-agent.exe"
    if (-not (Test-Path -LiteralPath $extractedBin -PathType Leaf)) {
        throw "Archive $assetName is missing craft-planner-agent.exe"
    }
    Copy-Item -LiteralPath $extractedBin -Destination $OutBin -Force

    $extractedSkill = Join-Path $extractDir "SKILL.md"
    if (Test-Path -LiteralPath $extractedSkill -PathType Leaf) {
        $binDir = Split-Path -Parent (Resolve-Path -LiteralPath $OutBin).Path
        $extractedSkillDst = Join-Path $binDir "SKILL.md"
        Copy-Item -LiteralPath $extractedSkill -Destination $extractedSkillDst -Force
    }
} finally {
    if (Test-Path -LiteralPath $tmpDir) {
        Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "[3/5] Running --version and --self-check ..." -ForegroundColor Cyan
& $OutBin --version
if ($LASTEXITCODE -ne 0) {
    throw "--version failed with exit code $LASTEXITCODE"
}
& $OutBin --self-check
if ($LASTEXITCODE -ne 0) {
    throw "--self-check failed with exit code $LASTEXITCODE"
}

$absBin = (Resolve-Path -LiteralPath $OutBin).Path
$absBinSlash = $absBin.Replace('\', '/')
$absBinJson = $absBin.Replace('\', '\\')
$skillSrc = $extractedSkillDst
if (-not $skillSrc) {
    $repoSkill = Join-Path (Split-Path -Parent $PSScriptRoot) "skills\craft-planner-agent\SKILL.md"
    if (Test-Path -LiteralPath $repoSkill -PathType Leaf) {
        $skillSrc = (Resolve-Path -LiteralPath $repoSkill).Path
    }
}

function Register-McpJson {
    param(
        [string]$ClientName,
        [string]$ConfigPath,
        [string]$CommandPath
    )
    $parentDir = Split-Path -Parent $ConfigPath
    if (-not (Test-Path -LiteralPath $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }
    $obj = $null
    if (Test-Path -LiteralPath $ConfigPath) {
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
        @{ Name = "Antigravity";    Detect = (Join-Path $homeDir ".gemini");           Path = (Join-Path $homeDir ".gemini\config\mcp_config.json") },
        @{ Name = "Claude Desktop"; Detect = (Join-Path $appData "Claude");            Path = (Join-Path $appData "Claude\claude_desktop_config.json") },
        @{ Name = "Claude Code";    Detect = (Join-Path $homeDir ".claude");           Path = (Join-Path $homeDir ".claude.json") },
        @{ Name = "Cursor";         Detect = (Join-Path $homeDir ".cursor");           Path = (Join-Path $homeDir ".cursor\mcp.json") },
        @{ Name = "Windsurf";       Detect = (Join-Path $homeDir ".codeium\windsurf"); Path = (Join-Path $homeDir ".codeium\windsurf\mcp_config.json") }
    )
    foreach ($t in $mcpTargets) {
        if ($t.Detect -and (Test-Path -LiteralPath $t.Detect)) {
            if (Register-McpJson -ClientName $t.Name -ConfigPath $t.Path -CommandPath $absBinSlash) {
                $configuredClients += $t.Name
            }
        }
    }

    # 2. Skill installations (aligned with updater syncSkills targets)
    if ($skillSrc) {
        $skillTargets = @(
            @{ Name = "Global Agents (~/.agents)"; Always = $true;  Detect = $homeDir;                       Dir = (Join-Path $homeDir ".agents\skills\craft-planner-agent") },
            @{ Name = "Gemini (~/.gemini)";        Always = $false; Detect = (Join-Path $homeDir ".gemini"); Dir = (Join-Path $homeDir ".gemini\skills\craft-planner-agent") },
            @{ Name = "Claude Code (~/.claude)";   Always = $false; Detect = (Join-Path $homeDir ".claude"); Dir = (Join-Path $homeDir ".claude\skills\craft-planner-agent") },
            @{ Name = "Cursor (~/.cursor)";        Always = $false; Detect = (Join-Path $homeDir ".cursor"); Dir = (Join-Path $homeDir ".cursor\skills\craft-planner-agent") }
        )
        foreach ($st in $skillTargets) {
            if ($st.Always -or ($st.Detect -and (Test-Path -LiteralPath $st.Detect))) {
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

Write-Host "[5/5] Installation complete ($tag)!" -ForegroundColor Green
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
Write-Host "  Auto-update: enabled in --mcp mode (checks every 24h; manual: --check-update / --update; disable: --no-auto-update or CRAFT_PLANNER_NO_AUTO_UPDATE=1)." -ForegroundColor DarkGray
if ($skillSrc) {
    Write-Host "  Source SKILL.md: $skillSrc" -ForegroundColor DarkGray
}
