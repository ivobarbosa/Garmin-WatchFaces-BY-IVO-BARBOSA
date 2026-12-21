# Builds the Connect IQ Store cover icon (Store\icon_500.png, 500x500) of each watch face from its real screen
# (Store\screenshot.png, 520x520): the round face inside a dark watch bezel, so the store list shows the face itself.
# Usage:
#   build-icons.ps1                    all watch faces
#   build-icons.ps1 -Faces Meridiano   only these (name with or without number)
#   build-icons.ps1 -OutName icon_new.png   write to another file name (to compare before replacing)
#   build-icons.ps1 -Source screenshot_en.png -OutName icon_en_500.png   the English pictures
# Author: Ivo Barbosa
param([string[]]$Faces = @(), [string]$OutName = 'icon_500.png', [string]$Source = 'screenshot.png')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Faces = @($Faces | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$root = Split-Path $PSScriptRoot -Parent
$dirs = Get-ChildItem (Join-Path $root '01-WatchFaces') -Directory | Sort-Object Name
if ($Faces.Count -gt 0) {
    $dirs = $dirs | Where-Object { $n = $_.Name; $Faces | Where-Object { $n -eq $_ -or ($n -replace '^\d+-', '') -eq $_ } }
}

$S = 500                 # icon size
$bezelOuter = 236        # radius of the watch case
$bezelInner = 212        # radius of the screen
foreach ($d in $dirs) {
    $src = Join-Path $d.FullName "Store\$Source"
    if (-not (Test-Path $src)) { Write-Host "$($d.Name): no Store\$Source" -ForegroundColor Yellow; continue }
    $shot = [Drawing.Image]::FromFile($src)
    $bmp = New-Object Drawing.Bitmap $S, $S
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
    $c = $S / 2

    # background: dark, with a soft lighter centre
    $g.Clear([Drawing.Color]::FromArgb(255, 18, 18, 20))
    $bgPath = New-Object Drawing.Drawing2D.GraphicsPath
    $bgPath.AddEllipse(-60, -60, $S + 120, $S + 120)
    $bgBrush = New-Object Drawing.Drawing2D.PathGradientBrush $bgPath
    $bgBrush.CenterColor = [Drawing.Color]::FromArgb(255, 48, 48, 54)
    $bgBrush.SurroundColors = @([Drawing.Color]::FromArgb(255, 14, 14, 16))
    $g.FillRectangle($bgBrush, 0, 0, $S, $S)

    # watch case: metallic ring (light top-left, dark bottom-right) with a thin highlight
    $caseRect = New-Object Drawing.RectangleF ($c - $bezelOuter), ($c - $bezelOuter), (2 * $bezelOuter), (2 * $bezelOuter)
    $caseBrush = New-Object Drawing.Drawing2D.LinearGradientBrush $caseRect, ([Drawing.Color]::FromArgb(255, 120, 122, 128)), ([Drawing.Color]::FromArgb(255, 28, 28, 32)), 45.0
    $g.FillEllipse($caseBrush, $caseRect)
    $g.DrawEllipse((New-Object Drawing.Pen ([Drawing.Color]::FromArgb(160, 200, 200, 210)), 2), ($c - $bezelOuter + 1), ($c - $bezelOuter + 1), (2 * $bezelOuter - 2), (2 * $bezelOuter - 2))
    # inner black rim around the screen
    $rim = $bezelInner + 7
    $g.FillEllipse([Drawing.Brushes]::Black, ($c - $rim), ($c - $rim), (2 * $rim), (2 * $rim))

    # the face, clipped to a circle
    $clip = New-Object Drawing.Drawing2D.GraphicsPath
    $clip.AddEllipse(($c - $bezelInner), ($c - $bezelInner), (2 * $bezelInner), (2 * $bezelInner))
    $g.SetClip($clip)
    $g.DrawImage($shot, ($c - $bezelInner), ($c - $bezelInner), (2 * $bezelInner), (2 * $bezelInner))
    $g.ResetClip()
    # faint glass reflection on the top-left
    $glass = New-Object Drawing.Drawing2D.GraphicsPath
    $glass.AddEllipse(($c - $bezelInner), ($c - $bezelInner), (2 * $bezelInner), (2 * $bezelInner))
    $g.SetClip($glass)
    $gl = New-Object Drawing.Drawing2D.LinearGradientBrush (New-Object Drawing.RectangleF ($c - $bezelInner), ($c - $bezelInner), (2 * $bezelInner), (2 * $bezelInner)), ([Drawing.Color]::FromArgb(28, 255, 255, 255)), ([Drawing.Color]::FromArgb(0, 255, 255, 255)), 60.0
    $g.FillEllipse($gl, ($c - $bezelInner - 40), ($c - $bezelInner - 60), (2 * $bezelInner), (1.2 * $bezelInner))
    $g.ResetClip()

    $out = Join-Path $d.FullName "Store\$OutName"
    $bmp.Save($out, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose(); $shot.Dispose()
    Write-Host "$($d.Name): $out"
}
