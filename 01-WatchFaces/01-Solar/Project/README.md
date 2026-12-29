# Solar Face – watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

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
Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, and the data at the top, left, right,
bottom and on each arc.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 52` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 48` and `-Height 56`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)
- `source/SolarFaceView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Solar.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
