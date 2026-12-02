# Brasa – watch face for the fēnix 7 Pro (47 mm)

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- 60-tick ring that lights up from yellow to red with the step goal progress
- Days of the week (Portuguese initials) with today in the accent colour
- Time: white hours, orange minutes, seconds when you raise your wrist
- Data row: altitude, heart rate and steps
- Battery and solar intensity (fixed)

## Customisation
On the watch: hold UP·MENU → Watch Face → Brasa → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, Garmin, Condensed, Italic), hour, minute and accent colours, the 3 data fields of the row
and the data of the tick ring.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts, generated with `gen_fonts.ps1 -Height 52` (same folder)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)
- `source/BrasaView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` → copy `..\Release\Brasa.prg` to `GARMIN\Apps` on the watch.
