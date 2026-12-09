# Builds the release of one watch face: Release\<device>\<Name>.prg for every device in its manifest.xml
# (a .prg only runs on the device it was built for).
# Usage: build-release.ps1 -Project <Project folder> [-Device fenix7pro,fenix7spro]
# Author: Ivo Barbosa
param(
    [Parameter(Mandatory = $true)][Alias("Projeto")][string]$Project,
    [string[]]$Device = @()
)
$ErrorActionPreference = "Stop"
$Device = @($Device | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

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

$all = @([regex]::Matches((Get-Content (Join-Path $proj "manifest.xml") -Raw), 'iq:product id="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
$devices = if ($Device.Count -gt 0) { $Device } else { $all }

$version = & (Join-Path $PSScriptRoot "common\gen_version.ps1") -Project $proj

Write-Host "Watch face : $name $version"
Write-Host "Devices    : $($devices -join ', ')"
Write-Host "SDK        : $sdk"

# Build in a temporary folder (intermediate files never reach Release)
$tmp = Join-Path $env:TEMP ("ciq-release-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $built = @{}
    foreach ($d in $devices) {
        $out = Join-Path $tmp "$d.prg"
        & $monkeyc -d $d -f (Join-Path $proj "monkey.jungle") -o $out -y $key -r -w
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { throw "Build failed for $d (see the messages above)." }
        $built[$d] = $out
    }

    New-Item -ItemType Directory -Force -Path $release | Out-Null
    # On a full build, Release keeps only one folder per device of the manifest
    if ($Device.Count -eq 0) {
        Get-ChildItem $release -Force | Where-Object { -not ($_.PSIsContainer -and $all -contains $_.Name) } | Remove-Item -Recurse -Force
    }
    foreach ($d in $built.Keys) {
        $dir = Join-Path $release $d
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Copy-Item $built[$d] (Join-Path $dir "$name.prg") -Force
    }
    Write-Host ""
    Write-Host "OK -> $release\<device>\$name.prg ($($built.Count) devices)" -ForegroundColor Green
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
