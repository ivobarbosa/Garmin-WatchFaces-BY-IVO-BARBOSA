# Compila todos os mostradores (01-Mostradores\*\Projeto) para os relogios indicados e mostra um resumo.
# Falha (codigo de saida 1) se houver erros; os avisos sao contados e mostrados (objetivo: 0 avisos).
# Uso:
#   compilar-todos.ps1                         compila todos para fenix7pro e fenix7pronowifi
#   compilar-todos.ps1 -Release                tambem atualiza Release\<Nome>.prg (fenix7pro) de cada mostrador
#   compilar-todos.ps1 -Mostradores Cume,Solar so os mostradores indicados (nome com ou sem numero)
#   compilar-todos.ps1 -Devices fenix7pro      so um relogio
# Autor: Ivo Barbosa
param(
    [string[]]$Mostradores = @(),
    [string[]]$Devices = @("fenix7pro", "fenix7pronowifi"),
    [switch]$Release
)
$ErrorActionPreference = "Continue"
# vindo do .bat, "Cume,Solar" chega como um so texto
$Mostradores = @($Mostradores | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Devices = @($Devices | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$root = Split-Path $PSScriptRoot -Parent
$key  = Join-Path $PSScriptRoot "developer_key"

# Localizar o SDK ativo (definido no Connect IQ SDK Manager)
$ciq = Join-Path $env:APPDATA "Garmin\ConnectIQ"
$cfg = Join-Path $ciq "current-sdk.cfg"
if (Test-Path $cfg) {
    $sdk = (Get-Content $cfg -Raw).Trim().TrimEnd('\', '/')
} else {
    $sdk = Get-ChildItem (Join-Path $ciq "Sdks") -Directory | Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
}
$monkeyc = Join-Path $sdk "bin\monkeyc.bat"
if (-not (Test-Path $monkeyc)) { Write-Host "Nao encontrei o compilador em $monkeyc" -ForegroundColor Red; exit 1 }
if (-not (Test-Path $key)) { Write-Host "Nao encontrei a chave em $key" -ForegroundColor Red; exit 1 }

$faces = Get-ChildItem (Join-Path $root "01-Mostradores") -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName "Projeto\monkey.jungle") } | Sort-Object Name
if ($Mostradores.Count -gt 0) {
    $faces = $faces | Where-Object { $n = $_.Name; $Mostradores | Where-Object { $n -eq $_ -or ($n -replace '^\d+-', '') -eq $_ } }
}
if (-not $faces) { Write-Host "Nenhum mostrador encontrado." -ForegroundColor Red; exit 1 }

Write-Host "SDK: $sdk"
$tmp = Join-Path $env:TEMP ("ciq-build-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
$results = @()
try {
    foreach ($f in $faces) {
        $nome = $f.Name -replace '^\d+-', ''
        $jungle = Join-Path $f.FullName "Projeto\monkey.jungle"
        foreach ($d in $Devices) {
            $out = Join-Path $tmp "$nome-$d.prg"
            $lines = & $monkeyc -d $d -f $jungle -o $out -y $key -w 2>&1 | ForEach-Object { "$_" }
            $code = $LASTEXITCODE
            $warn = @($lines | Where-Object { $_ -match "^WARNING" })
            $err  = @($lines | Where-Object { $_ -match "^ERROR" })
            $ok = ($code -eq 0 -and (Test-Path $out))
            $cor = if (-not $ok) { "Red" } elseif ($warn.Count -gt 0) { "Yellow" } else { "Green" }
            Write-Host ("{0,-10} {1,-16} {2,-5} avisos: {3}  erros: {4}" -f $nome, $d, $(if ($ok) { "OK" } else { "FALHOU" }), $warn.Count, $err.Count) -ForegroundColor $cor
            foreach ($l in ($err + $warn)) { Write-Host ("    " + ($l -replace '^.*\\source\\', '')) -ForegroundColor $cor }
            if (-not $ok -and $err.Count -eq 0) { $lines | Select-Object -Last 5 | ForEach-Object { Write-Host "    $_" -ForegroundColor Red } }
            $results += [pscustomobject]@{ Nome = $nome; Device = $d; Ok = $ok; Avisos = $warn.Count; Prg = $out; Pasta = $f.FullName }
        }
    }

    if ($Release) {
        Write-Host ""
        foreach ($r in ($results | Where-Object { $_.Device -eq "fenix7pro" -and $_.Ok })) {
            $rel = Join-Path $r.Pasta "Release"
            New-Item -ItemType Directory -Force -Path $rel | Out-Null
            Get-ChildItem $rel -Force | Where-Object { $_.Name -ne "$($r.Nome).prg" } | Remove-Item -Recurse -Force
            Copy-Item $r.Prg (Join-Path $rel "$($r.Nome).prg") -Force
            Write-Host "Release -> $rel\$($r.Nome).prg" -ForegroundColor Green
        }
    }
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

$falhas = @($results | Where-Object { -not $_.Ok }).Count
$avisos = ($results | Measure-Object -Property Avisos -Sum).Sum
Write-Host ""
if ($falhas -gt 0) {
    Write-Host "Resumo: $falhas compilacao(oes) falharam, $avisos aviso(s)." -ForegroundColor Red
    exit 1
}
Write-Host "Resumo: $($results.Count) compilacoes OK, $avisos aviso(s)." -ForegroundColor $(if ($avisos -gt 0) { "Yellow" } else { "Green" })
exit 0
