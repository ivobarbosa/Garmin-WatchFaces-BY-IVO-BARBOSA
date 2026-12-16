# Fills the Connect IQ Store upload form and asks before every Submit. Author: Ivo Barbosa
#   upload-store.ps1 -Faces Serra[,Farol] [-Version 1.1.0] [-Update] [-Resubmit [-Cover] [-Hero]] [-HeroPt] [-Status] [-Beta] [-DryRun] [-Yes]
# Build the .iq first with build-store.ps1. On the first run Chrome opens the Garmin login: log in yourself.
param(
    [Parameter(Mandatory = $true)][string[]]$Faces,
    [string]$Version,
    [switch]$Update,
    [switch]$Resubmit,
    [switch]$Cover,
    [switch]$Hero,
    [switch]$HeroPt,
    [switch]$Status,
    [switch]$Beta,
    [switch]$DryRun,
    [switch]$Yes
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $PSScriptRoot 'store-upload'
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js is required (https://nodejs.org)' }
if (-not (Test-Path (Join-Path $dir 'node_modules\playwright-core'))) {
    Write-Host 'Installing playwright-core (first run only)...'
    Push-Location $dir; try { npm install --no-fund --no-audit | Out-Host } finally { Pop-Location }
}
$a = @((Join-Path $dir 'upload-store.js'), '--faces', ($Faces -join ','))
if ($Version) { $a += '--version', $Version }
if ($Update)  { $a += '--update' }
if ($Resubmit) { $a += '--resubmit' }
if ($Cover)    { $a += '--cover' }
if ($Hero)     { $a += '--hero' }
if ($HeroPt)   { $a += '--hero-pt' }
if ($Status)   { $a += '--status' }
if ($Beta)    { $a += '--beta' }
if ($DryRun)  { $a += '--dry-run' }
if ($Yes)     { $a += '--yes' }
& node @a
exit $LASTEXITCODE
