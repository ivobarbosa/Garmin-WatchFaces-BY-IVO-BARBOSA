# Cume – outdoor watch face for the fēnix 7 Pro (47 mm)

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Top: sunrise and sunset (needs a recent location: GPS or the phone weather)
- Date (Portuguese); large time (white hours above orange minutes); seconds when you raise your wrist
- Left column: Body Battery, stress, calories, floors climbed
- Right: heart rate, solar intensity, notifications
- Arcs: battery (left) and step goal progress (right)
- Bottom: elevation profile of the last 4 hours, altitude and steps

## Customisation
On the watch: hold UP·MENU → Watch Face → Cume → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, Garmin, Condensed, Italic), hour, minute and accent colours, the 4 data fields of the left
column, the 2 at the bottom and the data of each arc.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts, generated with `gen_fonts.ps1 -Height 51` (same folder)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- `resources/drawables/` – pre-drawn background (ticks, arc tracks, fixed icons)
- `gen.py` – generates the background and the launcher icon (needs Python + Pillow + the Roboto font)
- `source/CumeView.mc` – draws what changes

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` → copy `..\Release\Cume.prg` to `GARMIN\Apps` on the watch.
