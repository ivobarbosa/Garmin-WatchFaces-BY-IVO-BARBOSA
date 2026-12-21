# Puts the newest picture of each watch face into its store hero images (the texts and the background stay as they are):
#   Store\screenshot_en.png -> Store\hero_1440x720.png      Store\screenshot.png -> Store\hero_pt_1440x720.png
# Run it after build-screenshots.ps1 (with and without -English).
# Usage: build-heroes.ps1 -Faces Cume,Farol
# Author: Ivo Barbosa
param([Parameter(Mandatory = $true)][string[]]$Faces)
$ErrorActionPreference = "Stop"
$Faces = @($Faces | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
Add-Type -AssemblyName System.Drawing
$SIZE = 556; $CX = 390; $CY = 360          # the face in the 1440x720 hero
$root = Split-Path $PSScriptRoot -Parent
foreach ($d in Get-ChildItem (Join-Path $root "01-WatchFaces") -Directory) {
    $name = $d.Name -replace '^\d\d-', ''
    if ($Faces -notcontains $name) { continue }
    foreach ($pair in @(@("screenshot_en.png", "hero_1440x720.png"), @("screenshot.png", "hero_pt_1440x720.png"))) {
        $heroPath = Join-Path $d.FullName "Store\$($pair[1])"
        $ms = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($heroPath))
        $old = [Drawing.Image]::FromStream($ms)
        $hero = New-Object Drawing.Bitmap 1440, 720, ([Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $g = [Drawing.Graphics]::FromImage($hero)
        $g.DrawImage($old, 0, 0, 1440, 720)
        $face = [Drawing.Image]::FromFile((Join-Path $d.FullName "Store\$($pair[0])"))
        $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.SmoothingMode = 'AntiAlias'
        $brush = New-Object Drawing.TextureBrush $face
        $x = $CX - $SIZE / 2; $y = $CY - $SIZE / 2
        $brush.TranslateTransform($x, $y); $brush.ScaleTransform($SIZE / $face.Width, $SIZE / $face.Height)
        $g.FillEllipse($brush, $x, $y, $SIZE, $SIZE)
        $g.Dispose(); $face.Dispose(); $old.Dispose(); $ms.Dispose()
        $hero.Save($heroPath, [Drawing.Imaging.ImageFormat]::Png); $hero.Dispose()
        Write-Host "$name : Store\$($pair[1]) updated" -ForegroundColor Green
    }
}
