# Aurora – watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Date (Portuguese, e.g. QUA 2 DEZ)
- Hours above minutes, right-aligned, in a bold italic font; seconds when you raise your wrist
- Right column: steps, heart rate (last hour as bars), Body Battery and battery, each with a label
- Solar intensity, temperature and next sunrise or sunset at the bottom

## Customisation
On the watch: hold UP·MENU → Watch Face → Aurora → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, and the data of the 4 rows.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 61` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 56` and `-Height 66`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- After generating fonts, save the PNGs as grey without alpha (`Image.open(f).convert("RGBA").split()[-1].save(f)`);
  with alpha the compiler makes every edge pixel solid. `aurora_fonts.py` (label and value fonts) already does it
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- No background bitmap: the background (divider lines, sun), time, data and bars are all drawn in code,
  scaled to the screen size (`FaceScale.s()` in `source/FaceCommon.mc`)
- `resources/drawables/` – launcher icon only
- `gen.py` – only generates the launcher icon (needs Python + Pillow + the Roboto font)
- `source/AuroraView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Aurora.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
