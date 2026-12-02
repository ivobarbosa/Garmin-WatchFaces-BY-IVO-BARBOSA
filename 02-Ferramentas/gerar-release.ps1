# Gera a release (.prg) de um mostrador e deixa na pasta Release apenas <Nome>.prg
# Uso: gerar-release.ps1 -Projeto <pasta Projeto> [-Device fenix7pro|fenix7pronowifi]
# Autor: Ivo Barbosa
param(
    [Parameter(Mandatory = $true)][string]$Projeto,
    [string]$Device = "fenix7pro"
)
$ErrorActionPreference = "Stop"

$proj    = (Resolve-Path $Projeto).Path
$skinDir = Split-Path $proj -Parent
$nome    = (Split-Path $skinDir -Leaf) -replace '^\d+-', ''      # "04-Cume" -> "Cume"
$release = Join-Path $skinDir "Release"
$key     = Join-Path $PSScriptRoot "developer_key"

# Localizar o SDK ativo (definido no Connect IQ SDK Manager)
$ciq = Join-Path $env:APPDATA "Garmin\ConnectIQ"
$cfg = Join-Path $ciq "current-sdk.cfg"
if (Test-Path $cfg) {
    $sdk = (Get-Content $cfg -Raw).Trim().TrimEnd('\', '/')
} else {
    $sdk = Get-ChildItem (Join-Path $ciq "Sdks") -Directory | Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
}
$monkeyc = Join-Path $sdk "bin\monkeyc.bat"
if (-not (Test-Path $monkeyc)) { throw "Nao encontrei o compilador em $monkeyc - confirma o SDK no Connect IQ SDK Manager." }

Write-Host "Mostrador : $nome"
Write-Host "Relogio   : $Device"
Write-Host "SDK       : $sdk"

# Compilar numa pasta temporaria (os ficheiros intermedios nao vao para a Release)
$tmp = Join-Path $env:TEMP ("ciq-release-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $out = Join-Path $tmp "$nome.prg"
    & $monkeyc -d $Device -f (Join-Path $proj "monkey.jungle") -o $out -y $key -r -w
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { throw "A compilacao falhou (ver mensagens acima)." }

    New-Item -ItemType Directory -Force -Path $release | Out-Null
    # Limpar a Release: fica so o .prg do mostrador
    Get-ChildItem $release -Force | Where-Object { $_.Name -ne "$nome.prg" } | Remove-Item -Recurse -Force
    Copy-Item $out (Join-Path $release "$nome.prg") -Force
    Write-Host ""
    Write-Host "OK -> $release\$nome.prg" -ForegroundColor Green
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
