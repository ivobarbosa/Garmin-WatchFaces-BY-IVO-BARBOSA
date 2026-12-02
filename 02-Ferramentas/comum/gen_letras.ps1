# Gera as três letras da hora do projeto (Segmentos/LCD, Condensada, Itálico) com a altura de dígito pedida.
# Versão Windows do gen_letras.py (não precisa de Python nem de instalar fontes).
#   - Segmentos (LCD): polígonos desenhados aqui (mesma geometria do gen_letras.py)
#   - Condensada (Anton) e Itálico (Roboto Black Italic): redimensionadas a partir de letras_base\ (geradas
#     pelo gen_letras.py/gen.py da Cumeada; fontes com licença OFL)
# Uso (na pasta Projeto do mostrador):
#   powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_letras.ps1 -Altura 52
# Resultado: resources\fonts\hora_lcd|hora_cond|hora_ital (.fnt/.png) + fonts.xml
# Autor: Ivo Barbosa
param(
    [Parameter(Mandatory = $true)][int]$Altura,
    [string]$Projeto = (Get-Location).Path
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$H    = $Altura
$out  = Join-Path $Projeto "resources\fonts"
$base = Join-Path $PSScriptRoot "letras_base"
New-Item -ItemType Directory -Force -Path $out | Out-Null

# glyph = @{ C = char; Img = Bitmap (branco + alfa); XO; YO; Adv }
function Write-Fnt([string]$name, $glyphs, [int]$lh) {
    $aw = 512; $x = 1; $y = 1; $rowh = 0; $places = @()
    foreach ($g in $glyphs) {
        $w = $g.Img.Width; $h = $g.Img.Height
        if ($x + $w + 1 -gt $aw) { $x = 1; $y += $rowh + 1; $rowh = 0 }
        $places += @{ G = $g; X = $x; Y = $y }
        $x += $w + 2; $rowh = [Math]::Max($rowh, $h)
    }
    $need = $y + $rowh + 1; $ah = 1; while ($ah -le $need) { $ah *= 2 }
    $atlas = New-Object System.Drawing.Bitmap($aw, $ah, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $gr = [System.Drawing.Graphics]::FromImage($atlas)
    $gr.Clear([System.Drawing.Color]::FromArgb(0, 255, 255, 255))
    $gr.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $lines = @(
        "info face=`"$name`" size=$lh bold=1 italic=0 charset=`"`" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1",
        "common lineHeight=$lh base=$lh scaleW=$aw scaleH=$ah pages=1 packed=0",
        "page id=0 file=`"$name.png`"",
        "chars count=$($places.Count)")
    foreach ($p in $places) {
        $g = $p.G
        $gr.DrawImageUnscaled($g.Img, $p.X, $p.Y)
        $lines += "char id=$([int][char]$g.C) x=$($p.X) y=$($p.Y) width=$($g.Img.Width) height=$($g.Img.Height) xoffset=$($g.XO) yoffset=$($g.YO) xadvance=$($g.Adv) page=0 chnl=15"
    }
    $gr.Dispose()
    $atlas.Save((Join-Path $out "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $atlas.Dispose()
    [IO.File]::WriteAllText((Join-Path $out "$name.fnt"), (($lines -join "`n") + "`n"))
}

# imagem branca com alfa = cobertura de uma máscara desenhada a preto/branco
function New-Glyph([int]$w, [int]$h, [scriptblock]$draw) {
    $S = 4
    $big = New-Object System.Drawing.Bitmap(($w * $S), ($h * $S), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($big)
    $g.Clear([System.Drawing.Color]::Black)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    & $draw $g $S
    $g.Dispose()
    $small = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g2 = [System.Drawing.Graphics]::FromImage($small)
    $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g2.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g2.DrawImage($big, 0, 0, $w, $h)
    $g2.Dispose(); $big.Dispose()
    for ($yy = 0; $yy -lt $h; $yy++) {
        for ($xx = 0; $xx -lt $w; $xx++) {
            $a = $small.GetPixel($xx, $yy).R
            $small.SetPixel($xx, $yy, [System.Drawing.Color]::FromArgb($a, 255, 255, 255))
        }
    }
    return $small
}

# ---------------- Segmentos (LCD) ----------------
$SEG = @{ '0' = 'abcdef'; '1' = 'bc'; '2' = 'abged'; '3' = 'abgcd'; '4' = 'fgbc'; '5' = 'afgcd'; '6' = 'afgedc'; '7' = 'abc'; '8' = 'abcdefg'; '9' = 'abcdfg' }
$SL = 0.12
$W  = [int][Math]::Round($H * 0.57)
$T  = [Math]::Max(3, [int][Math]::Round($H / 7.0))
$GP = [Math]::Max(2, [int][Math]::Round($H / 11.0))
$g_ = $T * 0.55; $hy = $H / 2.0; $w_ = $W; $h_ = $H; $t_ = $T
$RAW = @{
    'a' = @(@($g_, 0), @(($w_ - $g_), 0), @(($w_ - $t_ - $g_ * .2), $t_), @(($t_ + $g_ * .2), $t_))
    'b' = @(@($w_, $g_), @($w_, ($hy - $g_)), @(($w_ - $t_ * .4), ($hy - $g_ * .4)), @(($w_ - $t_), ($hy - $t_ / 2 - $g_ * .2)), @(($w_ - $t_), ($t_ + $g_ * .2)))
    'c' = @(@($w_, ($hy + $g_)), @($w_, ($h_ - $g_)), @(($w_ - $t_), ($h_ - $t_ - $g_ * .2)), @(($w_ - $t_), ($hy + $t_ / 2 + $g_ * .2)), @(($w_ - $t_ * .4), ($hy + $g_ * .4)))
    'd' = @(@(($t_ + $g_ * .2), ($h_ - $t_)), @(($w_ - $t_ - $g_ * .2), ($h_ - $t_)), @(($w_ - $g_), $h_), @($g_, $h_))
    'e' = @(@(0, ($hy + $g_)), @(($t_ * .4), ($hy + $g_ * .4)), @($t_, ($hy + $t_ / 2 + $g_ * .2)), @($t_, ($h_ - $t_ - $g_ * .2)), @(0, ($h_ - $g_)))
    'f' = @(@(0, $g_), @($t_, ($t_ + $g_ * .2)), @($t_, ($hy - $t_ / 2 - $g_ * .2)), @(($t_ * .4), ($hy - $g_ * .4)), @(0, ($hy - $g_)))
    'g' = @(@(($t_ * .6 + $g_ * .3), ($hy - $t_ / 2)), @(($w_ - $t_ * .6 - $g_ * .3), ($hy - $t_ / 2)), @(($w_ - $t_ * .1 - $g_ * .3), $hy),
            @(($w_ - $t_ * .6 - $g_ * .3), ($hy + $t_ / 2)), @(($t_ * .6 + $g_ * .3), ($hy + $t_ / 2)), @(($t_ * .1 + $g_ * .3), $hy))
}
$gw = [int][Math]::Floor($W + $H * $SL) + 2
$glyphs = @()
foreach ($c in "0123456789".ToCharArray()) {
    $segs = $SEG["$c"]
    $img = New-Glyph $gw $H {
        param($g, $S)
        foreach ($k in $segs.ToCharArray()) {
            $pts = foreach ($pt in $RAW["$k"]) {
                New-Object System.Drawing.PointF(([float](($pt[0] + ($H - $pt[1]) * $SL + 1) * $S)), ([float]($pt[1] * $S)))
            }
            $g.FillPolygon([System.Drawing.Brushes]::White, [System.Drawing.PointF[]]$pts)
        }
    }
    $glyphs += @{ C = $c; Img = $img; XO = 0; YO = 0; Adv = ($W + $GP) }
}
$cw = [int][Math]::Round($T * 1.5) + 2
$img = New-Glyph $cw $H {
    param($g, $S)
    foreach ($yy in @(($H * .3), ($H * .7))) {
        $ccx = $cw / 2.0 + ($H - $yy) * $SL * 0.5
        $g.FillRectangle([System.Drawing.Brushes]::White, [float](($ccx - $T / 2.0) * $S), [float](($yy - $T / 2.0) * $S), [float]($T * $S), [float]($T * $S))
    }
}
$glyphs += @{ C = ':'; Img = $img; XO = 0; YO = 0; Adv = ($cw + $GP) }
Write-Fnt "hora_lcd" $glyphs $H

# ---------------- Condensada e Itálico (redimensionadas) ----------------
function Convert-Base([string]$name) {
    $fnt = Get-Content (Join-Path $base "$name.fnt")
    $lh = [int]([regex]::Match(($fnt -join "`n"), "lineHeight=(\d+)").Groups[1].Value)
    $s = $H / [double]$lh
    $src = [System.Drawing.Bitmap]::FromFile((Join-Path $base "$name.png"))
    $gl = @()
    foreach ($line in $fnt) {
        if ($line -notmatch "^char id=") { continue }
        $v = @{}; foreach ($m in [regex]::Matches($line, "(\w+)=(-?\d+)")) { $v[$m.Groups[1].Value] = [int]$m.Groups[2].Value }
        $nw = [Math]::Max(1, [int][Math]::Round($v.width * $s)); $nh = [Math]::Max(1, [int][Math]::Round($v.height * $s))
        $crop = $src.Clone((New-Object System.Drawing.Rectangle($v.x, $v.y, $v.width, $v.height)), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $img = New-Object System.Drawing.Bitmap($nw, $nh, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($img)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
        $att = New-Object System.Drawing.Imaging.ImageAttributes
        $att.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
        $g.DrawImage($crop, (New-Object System.Drawing.Rectangle(0, 0, $nw, $nh)), 0, 0, $v.width, $v.height, [System.Drawing.GraphicsUnit]::Pixel, $att)
        $g.Dispose(); $crop.Dispose()
        $gl += @{ C = [char]$v.id; Img = $img; XO = [int][Math]::Round($v.xoffset * $s); YO = [int][Math]::Round($v.yoffset * $s); Adv = [int][Math]::Round($v.xadvance * $s) }
    }
    $src.Dispose()
    Write-Fnt $name $gl $H
}
Convert-Base "hora_cond"
Convert-Base "hora_ital"

[IO.File]::WriteAllText((Join-Path $out "fonts.xml"), "<fonts>`n" +
    "    <font id=`"HoraLcd`" filename=`"hora_lcd.fnt`" antialias=`"true`" />`n" +
    "    <font id=`"HoraCond`" filename=`"hora_cond.fnt`" antialias=`"true`" />`n" +
    "    <font id=`"HoraItal`" filename=`"hora_ital.fnt`" antialias=`"true`" />`n</fonts>`n")
Write-Host "letras da hora geradas, altura $H -> $out"
