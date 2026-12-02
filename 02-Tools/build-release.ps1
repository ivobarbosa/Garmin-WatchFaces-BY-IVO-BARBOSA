# Builds the release (.prg) of one watch face and leaves only <Name>.prg in its Release folder.
# Usage: build-release.ps1 -Project <Project folder> [-Device fenix7pro|fenix7pronowifi]
# Author: Ivo Barbosa
param(
    [Parameter(Mandatory = $true)][Alias("Projeto")][string]$Project,
    [string]$Device = "fenix7pro"
)
$ErrorActionPreference = "Stop"

$proj    = (Resolve-Path $Project).Path
$faceDir = Split-Path $proj -Parent
$name    = (Split-Path $faceDir -Leaf) -replace '^\d+-', ''      # "04-Cume" -> "Cume"
$release = Join-Path $faceDir "Release"
$key     = Join-Path $PSScriptRoot "developer_key"

# Find the active SDK (set in the Connect IQ SDK Manager)
$ciq = Join-Path $env:APPDATA "Garmin\ConnectIQ"
$cfg = Join-Path $ciq "current-sdk.cfg"
if (Test-Path $cfg) {
    $sdk = (Get-Content $cfg -Raw).Trim().TrimEnd('\', '/')
} else {
    $sdk = Get-ChildItem (Join-Path $ciq "Sdks") -Directory | Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
}
$monkeyc = Join-Path $sdk "bin\monkeyc.bat"
if (-not (Test-Path $monkeyc)) { throw "Compiler not found at $monkeyc - check the active SDK in the Connect IQ SDK Manager." }

Write-Host "Watch face : $name"
Write-Host "Device     : $Device"
Write-Host "SDK        : $sdk"

# Build in a temporary folder (intermediate files never reach Release)
$tmp = Join-Path $env:TEMP ("ciq-release-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $out = Join-Path $tmp "$name.prg"
    & $monkeyc -d $Device -f (Join-Path $proj "monkey.jungle") -o $out -y $key -r -w
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { throw "Build failed (see the messages above)." }

    New-Item -ItemType Directory -Force -Path $release | Out-Null
    # Clean Release: keep only the watch face .prg
    Get-ChildItem $release -Force | Where-Object { $_.Name -ne "$name.prg" } | Remove-Item -Recurse -Force
    Copy-Item $out (Join-Path $release "$name.prg") -Force
    Write-Host ""
    Write-Host "OK -> $release\$name.prg" -ForegroundColor Green
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
