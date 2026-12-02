# Versão Windows do gen_definicoes.py (não precisa de Python).
# Lê definicoes.txt e gera resources\properties|settings|strings\*.xml e source\FaceConfig.mc
# definicoes.txt: 1.ª linha = nome da app; depois "Chave|Título|tipo(cor/dado/arco/letra)|valor por omissão"
# Uso (na pasta Projeto do mostrador):
#   powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_definicoes.ps1
# Autor: Ivo Barbosa
param([string]$Projeto = (Get-Location).Path)
$ErrorActionPreference = "Stop"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$R = Join-Path $Projeto "resources"

$LISTS = @{
    "cor"   = @{ Opts = @("Branco", "Laranja", "Verde-água", "Azul", "Vermelho", "Amarelo", "Verde", "Rosa", "Cinzento"); Pre = "C"; Kind = 0 }
    "dado"  = @{ Opts = @("Passos", "Frequência cardíaca", "Body Battery", "Calorias", "Stress", "Altitude", "Bateria", "Andares",
                          "Minutos de intensidade", "Distância", "Notificações", "Intensidade solar", "Nenhum"); Pre = "D"; Kind = 1 }
    "arco"  = @{ Opts = @("Bateria", "Objetivo de passos", "Body Battery", "Stress", "Andares", "Minutos de intensidade",
                          "Intensidade solar", "Nenhum"); Pre = "A"; Kind = 2 }
    "letra" = @{ Opts = @("Segmentos (LCD)", "Garmin", "Condensada", "Itálico"); Pre = "F"; Kind = 3 }
}
function Esc([string]$s) { return [Security.SecurityElement]::Escape($s) }

$lines = [IO.File]::ReadAllLines((Join-Path $Projeto "definicoes.txt"), $utf8) |
    ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") }
$app = $lines[0]
$props = @($lines | Select-Object -Skip 1 | ForEach-Object { , ($_.Split("|")) })
foreach ($p in "properties", "settings", "strings") { New-Item -ItemType Directory -Force -Path (Join-Path $R $p) | Out-Null }

# properties.xml
$px = "<properties>`n"
foreach ($p in $props) { $px += "    <property id=`"$($p[0])`" type=`"number`">$($p[3])</property>`n" }
[IO.File]::WriteAllText((Join-Path $R "properties\properties.xml"), $px + "</properties>`n", $utf8)

# settings.xml + strings.xml
$strings = [ordered]@{ "AppName" = $app }
$sx = @("<settings>")
foreach ($p in $props) {
    $k = $p[0]; $L = $LISTS[$p[2]]
    if ($null -eq $L) { throw "Tipo desconhecido '$($p[2])' em $k" }
    $strings["T_$k"] = $p[1]
    $sx += "    <setting propertyKey=`"@Properties.$k`" title=`"@Strings.T_$k`">"
    $sx += "        <settingConfig type=`"list`">"
    for ($i = 0; $i -lt $L.Opts.Count; $i++) {
        $strings["$($L.Pre)$i"] = $L.Opts[$i]
        $sx += "            <listEntry value=`"$i`">@Strings.$($L.Pre)$i</listEntry>"
    }
    $sx += "        </settingConfig>"
    $sx += "    </setting>"
}
$sx += "</settings>"
[IO.File]::WriteAllText((Join-Path $R "settings\settings.xml"), ($sx -join "`n") + "`n", $utf8)
$st = "<strings>`n"
foreach ($k in $strings.Keys) { $st += "    <string id=`"$k`">$(Esc $strings[$k])</string>`n" }
[IO.File]::WriteAllText((Join-Path $R "strings\strings.xml"), $st + "</strings>`n", $utf8)

# source\FaceConfig.mc
$dq = [char]34
$keys = @(); $titles = @(); $kinds = @(); $defs = @()
foreach ($p in $props) {
    $keys   += $dq + $p[0] + $dq
    $titles += $dq + ($p[1] -split ' \(')[0] + $dq
    $kinds  += $LISTS[$p[2]].Kind
    $defs   += $p[3]
}
$mc = @("// Gerado por gen_definicoes a partir de definicoes.txt – não editar à mão", "import Toybox.Lang;", "", "module FaceConfig {",
    ("    const TITLE = " + $dq + $app + $dq + ";"),
    ("    const KEYS = [" + ($keys -join ", ") + "];"),
    ("    const TITLES = [" + ($titles -join ", ") + "];"),
    ("    const KINDS = [" + ($kinds -join ", ") + "];"),
    ("    const DEFAULTS = [" + ($defs -join ", ") + "];"))
for ($i = 0; $i -lt $props.Count; $i++) { $mc += "    const $($props[$i][0].ToUpper()) = $i;" }
$mc += "}"
[IO.File]::WriteAllText((Join-Path $Projeto "source\FaceConfig.mc"), ($mc -join "`n") + "`n", $utf8)
Write-Host "definições: $($props.Count)"
