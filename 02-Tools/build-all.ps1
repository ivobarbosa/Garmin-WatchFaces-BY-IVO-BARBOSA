# Builds every watch face (01-WatchFaces\*\Project) and data field (04-DataFields\*\Project) for the given devices and prints a summary.
# Exits with code 1 if any build fails; warnings are counted and shown (goal: 0 warnings).
# Usage:
#   build-all.ps1                         build all watch faces for every device in their manifest.xml
#   build-all.ps1 -Release                also update Release\<device>\<Name>.prg of each watch face
#   build-all.ps1 -Faces Cume,Solar       only these watch faces (name with or without number)
#   build-all.ps1 -Devices fenix7pro      only one device
# Author: Ivo Barbosa
param(
    [Alias("Mostradores")][string[]]$Faces = @(),
    [string[]]$Devices = @(),
    [switch]$Release
)
$ErrorActionPreference = "Continue"
# from the .bat, "Cume,Solar" arrives as a single string
$Faces = @($Faces | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Devices = @($Devices | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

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
$tmp = Join-Path $env:TEMP ("ciq-build-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
$results = @()
try {
    foreach ($f in $dirs) {
        $name = $f.Name -replace '^\d+-', ''
        $jungle = Join-Path $f.FullName "Project\monkey.jungle"
        $version = $null
        try { $version = & (Join-Path $PSScriptRoot "common\gen_version.ps1") -Project (Join-Path $f.FullName "Project") } catch { Write-Host "$_" -ForegroundColor Red }
        if (-not $version) { Write-Host "$name : no version" -ForegroundColor Red; exit 1 }
        Write-Host "$name $version"
        $devs = $Devices
        if ($devs.Count -eq 0) {
            $devs = @([regex]::Matches((Get-Content (Join-Path $f.FullName "Project\manifest.xml") -Raw), 'iq:product id="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
        }
        foreach ($d in $devs) {
            $out = Join-Path $tmp "$name-$d.prg"
            $lines = & $monkeyc -d $d -f $jungle -o $out -y $key -w 2>&1 | ForEach-Object { "$_" }
            $code = $LASTEXITCODE
            $warn = @($lines | Where-Object { $_ -match "^WARNING" })
            $err  = @($lines | Where-Object { $_ -match "^ERROR" })
            $ok = ($code -eq 0 -and (Test-Path $out))
            $color = if (-not $ok) { "Red" } elseif ($warn.Count -gt 0) { "Yellow" } else { "Green" }
            Write-Host ("{0,-10} {1,-19} {2,-6} warnings: {3}  errors: {4}" -f $name, $d, $(if ($ok) { "OK" } else { "FAILED" }), $warn.Count, $err.Count) -ForegroundColor $color
            foreach ($l in ($err + $warn)) { Write-Host ("    " + ($l -replace '^.*\\source\\', '')) -ForegroundColor $color }
            if (-not $ok -and $err.Count -eq 0) { $lines | Select-Object -Last 5 | ForEach-Object { Write-Host "    $_" -ForegroundColor Red } }
            $results += [pscustomobject]@{ Name = $name; Device = $d; Ok = $ok; Warnings = $warn.Count; Prg = $out; Folder = $f.FullName }
        }
    }

    if ($Release) {
        # Release\<device>\<Name>.prg - a .prg only runs on the device it was built for
        Write-Host ""
        foreach ($g in ($results | Where-Object { $_.Ok } | Group-Object Folder)) {
            $rel = Join-Path $g.Name "Release"
            New-Item -ItemType Directory -Force -Path $rel | Out-Null
            $keep = @($g.Group | ForEach-Object { $_.Device })
            # remove old files and folders of devices that were not built now (only on a full build)
            if ($Devices.Count -eq 0) {
                Get-ChildItem $rel -Force | Where-Object { -not ($_.PSIsContainer -and $keep -contains $_.Name) } | Remove-Item -Recurse -Force
            }
            foreach ($r in $g.Group) {
                $dir = Join-Path $rel $r.Device
                New-Item -ItemType Directory -Force -Path $dir | Out-Null
                Copy-Item $r.Prg (Join-Path $dir "$($r.Name).prg") -Force
            }
            Write-Host ("Release -> {0}\<device>\{1}.prg ({2} devices)" -f $rel, $g.Group[0].Name, $g.Group.Count) -ForegroundColor Green
        }
    }
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

$failed = @($results | Where-Object { -not $_.Ok }).Count
$warnings = ($results | Measure-Object -Property Warnings -Sum).Sum
Write-Host ""
if ($failed -gt 0) {
    Write-Host "Summary: $failed build(s) failed, $warnings warning(s)." -ForegroundColor Red
    exit 1
}
Write-Host "Summary: $($results.Count) builds OK, $warnings warning(s)." -ForegroundColor $(if ($warnings -gt 0) { "Yellow" } else { "Green" })
exit 0
