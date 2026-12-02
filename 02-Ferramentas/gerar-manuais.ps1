# Gera os manuais de instalacao em PDF (EN e PT) a partir de 03-Manuais\fonte\*.html, com o Chrome/Edge headless.
# Uso: gerar-manuais.ps1
# Resultado: 03-Manuais\Installation-Guide-EN.pdf e 03-Manuais\Manual-Instalacao-PT.pdf
# Autor: Ivo Barbosa
$ErrorActionPreference = "Stop"
$root  = Split-Path $PSScriptRoot -Parent
$src   = Join-Path $root "03-Manuais\fonte"
$out   = Join-Path $root "03-Manuais"

$browser = @(
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { throw "Nao encontrei o Chrome nem o Edge." }

$manuais = @(
    @{ Html = "manual-en.html"; Pdf = "Installation-Guide-EN.pdf" },
    @{ Html = "manual-pt.html"; Pdf = "Manual-Instalacao-PT.pdf" }
)
$perfil = Join-Path $env:TEMP ("pdf-profile-" + [guid]::NewGuid().ToString("N"))
try {
    foreach ($m in $manuais) {
        $html = Join-Path $src $m.Html
        $pdf  = Join-Path $out $m.Pdf
        if (Test-Path $pdf) { Remove-Item $pdf -Force }
        $url = "file:///" + ($html -replace '\\', '/')
        $p = Start-Process -FilePath $browser -PassThru -Wait -WindowStyle Hidden -ArgumentList @(
            "--headless=new", "--disable-gpu", "--no-first-run", "--user-data-dir=`"$perfil`"",
            "--no-pdf-header-footer", "--print-to-pdf=`"$pdf`"", "`"$url`"")
        if (-not (Test-Path $pdf)) { throw "Falhou: $($m.Pdf)" }
        Write-Host ("OK -> {0} ({1:N0} KB)" -f $pdf, ((Get-Item $pdf).Length / 1KB)) -ForegroundColor Green
    }
}
finally {
    Remove-Item $perfil -Recurse -Force -ErrorAction SilentlyContinue
}
