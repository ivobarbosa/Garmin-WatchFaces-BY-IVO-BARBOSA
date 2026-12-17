# Exports the Connect IQ Store package (.iq) of each watch face into its Store folder.
# The .iq contains the builds for every device listed in the watch face manifest.xml.
# Usage:
#   build-store.ps1                   export all watch faces
#   build-store.ps1 -Faces Cume,Solar only these watch faces (name with or without number)
# Output: 01-WatchFaces\<NN-Name>\Store\<Name>.iq  (not committed: *.iq is in .gitignore)
# Author: Ivo Barbosa
param([string[]]$Faces = @())
$ErrorActionPreference = "Continue"
$Faces = @($Faces | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$root = Split-Path $PSScriptRoot -Parent
$key  = Join-Path $PSScriptRoot "developer_key"

# Find the active SDK (set in the Connect IQ SDK Manager)
$ciq = Join-Path $env:APPDATA "Garmin\ConnectIQ"
$cfg = Join-Path $ciq "current-sdk.cfg"
if (Test-Path $cfg) {
    $sdk = (Get-Content $cfg -Raw).Trim().TrimEnd('\', '/')
} else {
    $sdk = Get-ChildItem (Join-Path $ciq "Sdks") -Directory | Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
}
$monkeyc = Join-Path $sdk "bin\monkeyc.bat"
if (-not (Test-Path $monkeyc)) { Write-Host "Compiler not found at $monkeyc" -ForegroundColor Red; exit 1 }
if (-not (Test-Path $key)) { Write-Host "Developer key not found at $key" -ForegroundColor Red; exit 1 }

$dirs = Get-ChildItem (Join-Path $root "01-WatchFaces"), (Join-Path $root "04-DataFields") -Directory -ErrorAction SilentlyContinue |
    Where-Object { Test-Path (Join-Path $_.FullName "Project\monkey.jungle") } | Sort-Object Name
if ($Faces.Count -gt 0) {
    $dirs = $dirs | Where-Object { $n = $_.Name; $Faces | Where-Object { $n -eq $_ -or ($n -replace '^\d+-', '') -eq $_ } }
}
if (-not $dirs) { Write-Host "No watch faces found." -ForegroundColor Red; exit 1 }

Write-Host "SDK: $sdk"
$failed = 0
foreach ($f in $dirs) {
    $name  = $f.Name -replace '^\d+-', ''
    $store = Join-Path $f.FullName "Store"
    New-Item -ItemType Directory -Force -Path $store | Out-Null
    $out = Join-Path $store "$name.iq"
    if (Test-Path $out) { Remove-Item $out -Force }
    $version = $null
    try { $version = & (Join-Path $PSScriptRoot "common\gen_version.ps1") -Project (Join-Path $f.FullName "Project") } catch { Write-Host "$_" -ForegroundColor Red }
    if (-not $version) { Write-Host "$name : no version" -ForegroundColor Red; exit 1 }
    $lines = & $monkeyc -e -f (Join-Path $f.FullName "Project\monkey.jungle") -o $out -y $key -r -w 2>&1 | ForEach-Object { "$_" }
    $ok = ($LASTEXITCODE -eq 0 -and (Test-Path $out))
    $warn = @($lines | Where-Object { $_ -match "WARNING" })
    $err  = @($lines | Where-Object { $_ -match "ERROR" })
    if ($ok) {
        Write-Host ("{0,-10} {4,-7} OK     {1} ({2:N0} KB)  warnings: {3}" -f $name, $out, ((Get-Item $out).Length / 1KB), $warn.Count, $version) -ForegroundColor $(if ($warn.Count) { "Yellow" } else { "Green" })
    } else {
        $failed++
        Write-Host ("{0,-10} FAILED" -f $name) -ForegroundColor Red
    }
    foreach ($l in ($err + $warn)) { Write-Host ("    " + ($l -replace '^.*\\source\\', '')) }
    if (-not $ok -and $err.Count -eq 0) { $lines | Select-Object -Last 5 | ForEach-Object { Write-Host "    $_" -ForegroundColor Red } }
}
Write-Host ""
if ($failed -gt 0) { Write-Host "Summary: $failed export(s) failed." -ForegroundColor Red; exit 1 }
Write-Host "Summary: $(@($dirs).Count) store package(s) exported." -ForegroundColor Green
exit 0
