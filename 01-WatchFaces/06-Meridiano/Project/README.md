# Meridiano – 24-hour utility watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Outer 24-hour ring (noon at the top, midnight at the bottom): hour numbers every 3 h, hourly ticks,
  daylight arc from sunrise to sunset (accent colour) and a white triangle at the current time of day
- Top: battery
- Upper grid: weather (icon + temperature), date (Portuguese) | calories and a 7-day steps histogram (today in the accent colour)
- Centre: large time (colon in the accent colour), AM/PM box in 12 h mode, seconds when you raise your wrist,
  Bluetooth (blue = phone connected) and alarm (white = alarm set) status
- Row: floors climbed, heart rate, Body Battery
- Lower grid: steps | next sunrise or sunset
- Bottom: time left until the next sunrise/sunset

Sunrise/sunset and the daylight arc need a recent location (GPS or the phone weather); without it they show "--".

## Customisation
On the watch: hold UP·MENU → Watch Face → Meridiano → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, the 3 fields of the row,
the 2 fields of the lower grid and the bottom field. In the lower-right and bottom fields the option "Nenhum" (none)
shows the sun (next sunrise/sunset time, time left until it).
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 46` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 42` and `-Height 50`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- No background bitmap: ring, grid lines and icons are drawn in code, scaled to the screen size
  (`FaceScale.s()` in `source/FaceCommon.mc`)
- `resources/drawables/` – launcher icon only
- `source/MeridianoView.mc` – drawing

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Meridiano.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
