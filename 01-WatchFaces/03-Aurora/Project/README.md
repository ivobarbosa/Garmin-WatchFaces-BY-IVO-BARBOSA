# Aurora – watch face for the fēnix 7 Pro (47 mm)

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- 60-tick ring that lights up with the step goal progress
- Date (Portuguese, e.g. QUA 2 DEZ)
- Hours above minutes, right-aligned, in a bold italic font; seconds when you raise your wrist
- Right column: steps, heart rate and battery, each with a progress bar
- Solar intensity at the bottom

## Customisation
On the watch: hold UP·MENU → Watch Face → Aurora → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, Garmin, Condensed, Italic), hour, minute and accent colours, the data of the 3 rows and
of the tick ring.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts, generated with `gen_fonts.ps1 -Height 61` (same folder)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- `resources/drawables/` – pre-drawn background (unlit ticks, divider line, sun); time, data and bars are drawn in code
- `gen.py` – generates the background and the launcher icon (needs Python + Pillow + the Roboto font)
- `source/AuroraView.mc` – draws what changes

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` → copy `..\Release\Aurora.prg` to `GARMIN\Apps` on the watch.
