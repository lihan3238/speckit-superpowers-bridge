$ErrorActionPreference = "Stop"

# Focused PowerShell 5.1 release smoke for the bridge script flavor.
# This test creates a synthetic Spec Kit repo so source handoff state is not mutated.

function Fail {
    param([string]$Message)
    Write-Output "FAIL: $Message"
    exit 1
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$BridgeRoot = Join-Path $RepoRoot ".specify/extensions/speckit-superpowers-bridge"
$BridgeSource = Join-Path $BridgeRoot "scripts/powershell"
if (-not (Test-Path -LiteralPath $BridgeSource -PathType Container)) {
    Fail "PowerShell bridge script source not found: $BridgeSource"
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) "bridge-ps-smoke-$([Guid]::NewGuid().ToString('N').Substring(0,8))"
try {
    New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null
    Push-Location $tempRoot
    git init | Out-Null

    $bridgeDest = Join-Path $tempRoot ".specify/extensions/speckit-superpowers-bridge"
    New-Item -ItemType Directory -Force -Path $bridgeDest | Out-Null
    Copy-Item -Recurse -Path (Join-Path $BridgeRoot "*") -Destination $bridgeDest
    $scriptDir = Join-Path $bridgeDest "scripts/powershell"

    $featureDir = Join-Path $tempRoot "specs/001-ps-release-smoke"
    New-Item -ItemType Directory -Force -Path $featureDir | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $tempRoot ".specify/memory") | Out-Null
    Set-Content -LiteralPath (Join-Path $tempRoot ".specify/memory/constitution.md") -Value "# Constitution`n" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $featureDir "spec.md") -Value "# Spec`n" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $featureDir "plan.md") -Value "# Plan`n" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $featureDir "tasks.md") -Value "- [ ] T001 Smoke task`n" -Encoding UTF8

    $featureJson = Join-Path $tempRoot ".specify/feature.json"
    Set-Content -LiteralPath $featureJson -Value '{ "feature_directory": "specs/001-ps-release-smoke" }' -Encoding UTF8

    $update = Join-Path $scriptDir "update-handoff.ps1"
    $guard = Join-Path $scriptDir "guard-command.ps1"
    $status = Join-Path $scriptDir "bridge-status.ps1"
    $archive = Join-Path $scriptDir "auto-archive-handoff.ps1"

    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $update -Status ready -FeatureDirectory "specs/001-ps-release-smoke" -Actor codex -ArtifactOwner codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "update-handoff ready failed" }

    $statusOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $status -Actor codex | Out-String
    if ($LASTEXITCODE -ne 0) { Fail "bridge-status failed" }
    if ($statusOutput -notmatch "Status:\s+ready") { Fail "bridge-status did not show ready status" }
    if ($statusOutput -notmatch "Pending tasks:\s+1") { Fail "bridge-status did not show pending task count" }

    $readinessOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $status -Readiness -Actor codex | Out-String
    if ($LASTEXITCODE -ne 0) { Fail "bridge-status readiness failed" }
    foreach ($needle in @("[bridge readiness]", "Script flavor:", "Required tools:", "Namespace:", "Package files:", "Bridge state:", "Agents:", "Next:")) {
        if ($readinessOutput -notmatch [regex]::Escape($needle)) {
            Fail "bridge-status readiness output missing $needle"
        }
    }

    $readinessJsonRaw = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $status -Readiness -Json -Actor codex | Out-String
    if ($LASTEXITCODE -ne 0) { Fail "bridge-status readiness JSON failed" }
    $readinessJson = $readinessJsonRaw | ConvertFrom-Json
    if ($readinessJson.script_flavor -ne "ps") { Fail "readiness JSON script_flavor was not ps" }
    if (-not $readinessJson.required_tools.status) { Fail "readiness JSON missing required_tools.status" }
    if (-not $readinessJson.namespace.status) { Fail "readiness JSON missing namespace.status" }
    if (-not $readinessJson.package_files.status) { Fail "readiness JSON missing package_files.status" }
    if (-not $readinessJson.bridge_state.status) { Fail "readiness JSON missing bridge_state.status" }
    if (-not $readinessJson.agents.status) { Fail "readiness JSON missing agents.status" }
    if (-not $readinessJson.next) { Fail "readiness JSON missing next" }

    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action speckit.plan -Actor codex -TargetFeatureDirectory "specs/001-ps-release-smoke" | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "guard-command speckit.plan failed" }

    # Issue #21: a ready handoff owns implementation, so core implement is denied.
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action speckit.implement -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 1) { Fail "issue #21: guard allowed speckit.implement while the handoff is ready" }

    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $update -Status complete -FeatureDirectory "specs/001-ps-release-smoke" -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "update-handoff complete failed" }

    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $archive -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "auto-archive-handoff failed" }

    # An archived handoff (ready, no feature directory) does not own implementation.
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action speckit.implement -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "guard denied speckit.implement for an archived handoff" }

    # Issue #22: with no handoff feature, only the explicit target can trigger the planning rule.
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action "superpowers:writing-plans" -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "guard denied writing-plans with no handoff feature and no target" }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action "superpowers:writing-plans" -Actor codex -TargetFeatureDirectory "specs/001-ps-release-smoke" | Out-Null
    if ($LASTEXITCODE -ne 1) { Fail "issue #22: guard ignored a relative target with spec.md and plan.md" }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action "superpowers:writing-plans" -Actor codex -TargetFeatureDirectory $featureDir | Out-Null
    if ($LASTEXITCODE -ne 1) { Fail "issue #22: guard allowed writing-plans for an absolute in-repo target" }

    $handoffPath = Join-Path $tempRoot ".specify/superpowers-handoff.json"

    # Issue #20: a new ready handoff follows .specify/feature.json, not the prior handoff.
    $secondFeature = Join-Path $tempRoot "specs/002-ps-next-feature"
    New-Item -ItemType Directory -Force -Path $secondFeature | Out-Null
    foreach ($artifact in @("spec.md", "plan.md", "tasks.md")) {
        Set-Content -LiteralPath (Join-Path $secondFeature $artifact) -Value "# $artifact`n" -Encoding UTF8
    }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $update -Status complete -FeatureDirectory "specs/001-ps-release-smoke" -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "update-handoff complete (issue #20 setup) failed" }
    Set-Content -LiteralPath $featureJson -Value '{ "feature_directory": "specs/002-ps-next-feature" }' -Encoding UTF8
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $update -Status ready -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "update-handoff ready (issue #20) failed" }
    $handoff = Get-Content -LiteralPath $handoffPath -Raw | ConvertFrom-Json
    if ($handoff.feature_directory -ne "specs/002-ps-next-feature") {
        Fail "issue #20: ready handoff resolved '$($handoff.feature_directory)' instead of feature.json"
    }

    # Issue #22: a sibling directory that shares the repo-root prefix stays absolute.
    $siblingRoot = "$tempRoot-extra"
    $siblingFeature = Join-Path $siblingRoot "specs/003-ps-sibling"
    New-Item -ItemType Directory -Force -Path $siblingFeature | Out-Null
    foreach ($artifact in @("spec.md", "plan.md", "tasks.md")) {
        Set-Content -LiteralPath (Join-Path $siblingFeature $artifact) -Value "# $artifact`n" -Encoding UTF8
    }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $update -Status ready -FeatureDirectory $siblingFeature -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "update-handoff ready (issue #22 sibling) failed" }
    $handoff = Get-Content -LiteralPath $handoffPath -Raw | ConvertFrom-Json
    if (-not [System.IO.Path]::IsPathRooted([string]$handoff.feature_directory) -or
        -not ([string]$handoff.feature_directory).EndsWith("-extra/specs/003-ps-sibling")) {
        Fail "issue #22: sibling feature directory was stored as '$($handoff.feature_directory)'"
    }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard -Action "superpowers:writing-plans" -Actor codex | Out-Null
    if ($LASTEXITCODE -ne 1) { Fail "issue #22: guard allowed writing-plans for an absolute handoff feature" }

    $psFiles = Get-ChildItem -LiteralPath $BridgeSource -Filter "*.ps1" -File
    foreach ($file in $psFiles) {
        $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
        $text = [System.Text.Encoding]::UTF8.GetString($bytes)
        if ($text -notmatch "`r`n") {
            Fail "PowerShell script appears to lack CRLF line endings: $($file.Name)"
        }
    }
} finally {
    Pop-Location
    Remove-Item -Recurse -Force -LiteralPath $tempRoot -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force -LiteralPath "$tempRoot-extra" -ErrorAction SilentlyContinue
}

Write-Output "release-powershell-tests-ok"
exit 0
