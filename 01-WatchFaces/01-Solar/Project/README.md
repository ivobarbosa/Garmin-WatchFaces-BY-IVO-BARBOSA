# Solar Face – watch face for the fēnix 7 Pro (47 mm)

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Top: current solar intensity (%)
- Date (in the watch language) in the accent colour
- Large time (follows the watch 12h/24h setting)
- Heart rate and Body Battery
- Steps
- Left arc = battery (green/yellow/red), right arc = step goal progress
- Battery percentage at the bottom

## Customisation
On the watch: hold UP·MENU → Watch Face → Solar Face → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, Garmin, Condensed, Italic), hour, minute and accent colours, and the data at the top, left, right,
bottom and on each arc.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts, generated with `gen_fonts.ps1 -Height 52` (same folder)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)
- `source/SolarFaceView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` → copy `..\Release\Solar.prg` to `GARMIN\Apps` on the watch.
