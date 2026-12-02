# Builds the installation guides (PDF, EN and PT) from 03-Manuals\source\*.html with headless Chrome/Edge.
# Usage: build-manuals.ps1
# Output: 03-Manuals\Installation-Guide-EN.pdf and 03-Manuals\Installation-Guide-PT.pdf
# Author: Ivo Barbosa
$ErrorActionPreference = "Stop"
$root  = Split-Path $PSScriptRoot -Parent
$src   = Join-Path $root "03-Manuals\source"
$out   = Join-Path $root "03-Manuals"

$browser = @(
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { throw "Chrome or Edge not found." }

$manuals = @(
    @{ Html = "manual-en.html"; Pdf = "Installation-Guide-EN.pdf" },
    @{ Html = "manual-pt.html"; Pdf = "Installation-Guide-PT.pdf" }
)
$tmpProfile = Join-Path $env:TEMP ("pdf-profile-" + [guid]::NewGuid().ToString("N"))
try {
    foreach ($m in $manuals) {
        $html = Join-Path $src $m.Html
        $pdf  = Join-Path $out $m.Pdf
        if (Test-Path $pdf) { Remove-Item $pdf -Force }
        $url = "file:///" + ($html -replace '\\', '/')
        $p = Start-Process -FilePath $browser -PassThru -Wait -WindowStyle Hidden -ArgumentList @(
            "--headless=new", "--disable-gpu", "--no-first-run", "--user-data-dir=`"$tmpProfile`"",
            "--no-pdf-header-footer", "--print-to-pdf=`"$pdf`"", "`"$url`"")
        if (-not (Test-Path $pdf)) { throw "Failed: $($m.Pdf)" }
        Write-Host ("OK -> {0} ({1:N0} KB)" -f $pdf, ((Get-Item $pdf).Length / 1KB)) -ForegroundColor Green
    }
}
finally {
    Remove-Item $tmpProfile -Recurse -Force -ErrorAction SilentlyContinue
}
