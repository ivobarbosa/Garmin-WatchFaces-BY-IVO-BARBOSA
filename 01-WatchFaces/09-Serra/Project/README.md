# Serra – utility watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Outer 24-hour scale (even numbers) with a marker at the current time of day (accent colour)
- Edge bands that light from yellow to red: step goal (left) and battery (right)
- Upper left: 10-segment ring (Body Battery) around the current weather icon (sun/moon, cloud, rain, snow) and temperature
- Upper right: heart rate and calories
- Date (in the watch language) | steps
- Large time (white hours, orange minutes, red colon); a red vertical seconds bar when you raise your wrist;
  AM/PM and alarm on the left, notifications on the right
- Three columns: floors climbed, distance today, battery
- Next sunrise or sunset (needs a recent location: GPS or the phone weather) | altitude
- Bottom: a stepped "mountain" of the last 4 hours of altitude – the width of each level is the share of time spent at
  or above that altitude (orange = current level). Without altitude history a dimmer decorative shape is shown.

## Customisation
On the watch: hold UP·MENU → Watch Face → Serra → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, Garmin, Condensed, Italic), hour, minute and accent colours, the data of the left and right
bands and of the weather ring, the 2 fields at the upper right and the 3 columns.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 48` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 44` and `-Height 52`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- No background bitmap: everything is drawn in code, scaled to the screen size (`FaceScale.s()`)
- `resources/drawables/` – launcher icon only
- `source/SerraView.mc` – drawing; `source/SerraApp.mc` – app and settings menu

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Serra.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
