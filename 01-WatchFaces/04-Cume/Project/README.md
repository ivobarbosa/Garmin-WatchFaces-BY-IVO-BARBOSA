# Cume – outdoor watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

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
Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, the 4 data fields of the left
column, the 2 at the bottom and the data of each arc.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 51` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 47` and `-Height 55`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- No background bitmap: the background (ticks, arc tracks, fixed icons) is drawn in code, scaled to the screen size
  (`FaceScale.s()` in `source/FaceCommon.mc`)
- `resources/drawables/` – launcher icon only
- `gen.py` – only generates the launcher icon (needs Python + Pillow + the Roboto font)
- `source/CumeView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Cume.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
