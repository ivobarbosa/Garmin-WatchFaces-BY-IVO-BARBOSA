# Takes a fresh picture of each watch face in the Connect IQ simulator (fēnix 7 Pro, 260x260) and writes
#   <face>\Design\simulator.png  (260x260, used by the manuals)
#   <face>\Store\screenshot.png  (520x520, used by the store and by build-icons.ps1)
# Usage: build-screenshots.ps1 [-Faces Solar,Meridiano] [-English]
#   -English: the watch in English; writes Design\simulator_en.png and Store\screenshot_en.png instead
# The simulator window must be visible and not covered while it runs (it is brought to the front).
# Author: Ivo Barbosa
param([string[]]$Faces, [switch]$English)
$ErrorActionPreference = "Stop"
$Faces = @($Faces | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$suffix = if ($English) { "_en" } else { "" }
$language = if ($English) { "English (eng)" } else { "Portuguese (por)" }
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class SimWin {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetMenu(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll")] public static extern IntPtr GetSubMenu(IntPtr m, int i);
  [DllImport("user32.dll")] public static extern uint GetMenuItemID(IntPtr m, int i);
  [DllImport("user32.dll")] public static extern uint GetMenuState(IntPtr m, uint i, uint f);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetMenuString(IntPtr m, uint i, System.Text.StringBuilder s, int n, uint f);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  public struct R { public int L, T, Ri, B; } }
"@

$root = Split-Path $PSScriptRoot -Parent
$sdk = Get-ChildItem "$env:APPDATA\Garmin\ConnectIQ\Sdks" -Directory | Sort-Object Name | Select-Object -Last 1
$monkeyc = Join-Path $sdk.FullName "bin\monkeyc.bat"
$monkeydo = Join-Path $sdk.FullName "bin\monkeydo.bat"
$key = Join-Path $PSScriptRoot "developer_key"
$tmp = Join-Path $env:TEMP "face-shots"; New-Item -ItemType Directory -Force $tmp | Out-Null

# where the 260x260 screen sits inside the simulator window (fēnix 7 Pro, default window size)
$SCREEN_X = 100; $SCREEN_Y = 217; $SIZE = 260

function Save-Round($src, $size, $path) {
    $b = New-Object Drawing.Bitmap $size, $size
    $g = [Drawing.Graphics]::FromImage($b)
    $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
    $g.Clear([Drawing.Color]::Black)
    $clip = New-Object Drawing.Drawing2D.GraphicsPath; $clip.AddEllipse(0, 0, $size, $size); $g.SetClip($clip)
    $g.DrawImage($src, 0, 0, $size, $size)
    $b.Save($path, [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $b.Dispose()
}

# Settings > Language of the simulator (the list depends on the device, so it is read with a watch face running).
# Returns true when the language had to be changed.
function Find-Menu($menu, $text) {
    for ($i = 0; $i -lt [SimWin]::GetMenuItemCount($menu); $i++) {
        $s = New-Object Text.StringBuilder 200
        [SimWin]::GetMenuString($menu, $i, $s, 200, 0x400) | Out-Null
        if (($s.ToString() -replace "&", "") -eq $text) { return $i }
    }
    return -1
}
function Set-Language($window, $text) {
    $bar = [SimWin]::GetMenu($window)
    $settings = [SimWin]::GetSubMenu($bar, (Find-Menu $bar "Settings"))
    $list = [SimWin]::GetSubMenu($settings, (Find-Menu $settings "Language"))
    $i = Find-Menu $list $text
    if ($i -lt 0) { throw "The simulator has no language $text" }
    if ([SimWin]::GetMenuState($list, $i, 0x400) -band 8) { return $false }
    [SimWin]::SendMessage($window, 0x111, [IntPtr][int][SimWin]::GetMenuItemID($list, $i), [IntPtr]::Zero) | Out-Null
    return $true
}

if (-not (Get-Process simulator -ErrorAction SilentlyContinue)) {
    Start-Process (Join-Path $sdk.FullName "bin\simulator.exe"); Start-Sleep 8
}
# File > Reset All App Data: the faces are pictured with their default settings, not ones left over from tests
Add-Type -AssemblyName System.Windows.Forms
$p = Get-Process simulator | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
[SimWin]::ShowWindow($p.MainWindowHandle, 9) | Out-Null; [SimWin]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
foreach ($k in '{ESC}', '%f', '{END}', '{UP}', '{UP}', '{UP}', '{ENTER}') { [Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds 500 }
Start-Sleep 2
$dirs = Get-ChildItem (Join-Path $root "01-WatchFaces") -Directory | Where-Object { $_.Name -match '^\d\d-' }
foreach ($d in $dirs) {
    $name = $d.Name -replace '^\d\d-', ''
    if ($Faces -and $Faces -notcontains $name) { continue }
    $prg = Join-Path $tmp "$name.prg"
    & (Join-Path $PSScriptRoot "common\gen_version.ps1") -Project (Join-Path $d.FullName "Project") | Out-Null
    $out = & $monkeyc -d fenix7pro -f (Join-Path $d.FullName "Project\monkey.jungle") -o $prg -y $key 2>&1 | ForEach-Object { "$_" }
    if (-not (Test-Path $prg)) { Write-Host "$name : build failed`n$($out -join "`n")" -ForegroundColor Red; continue }
    Start-Process -FilePath $monkeydo -ArgumentList "`"$prg`"", 'fenix7pro' -WindowStyle Hidden
    Start-Sleep 10
    $p = Get-Process simulator | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if (Set-Language $p.MainWindowHandle $language) {
        Start-Sleep 2
        Start-Process -FilePath $monkeydo -ArgumentList "`"$prg`"", "fenix7pro" -WindowStyle Hidden
        Start-Sleep 10
    }
    [SimWin]::ShowWindow($p.MainWindowHandle, 9) | Out-Null; [SimWin]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
    Start-Sleep -Milliseconds 800
    $r = New-Object SimWin+R; [SimWin]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
    $shot = New-Object Drawing.Bitmap $SIZE, $SIZE
    [Drawing.Graphics]::FromImage($shot).CopyFromScreen($r.L + $SCREEN_X, $r.T + $SCREEN_Y, 0, 0, $shot.Size)
    Save-Round $shot 260 (Join-Path $d.FullName "Design\simulator$suffix.png")
    Save-Round $shot 520 (Join-Path $d.FullName "Store\screenshot$suffix.png")
    $shot.Dispose()
    Write-Host "$name : Design\simulator$suffix.png and Store\screenshot$suffix.png updated" -ForegroundColor Green
}
