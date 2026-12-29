# Serra – utility watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 6S/6/6X Pro (and Solar), fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3. Also Instinct 2, 3 Solar and E (black and white) and Instinct 3 AMOLED, epix Gen 2, epix Pro and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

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
- Next sunrise or sunset (needs a recent location: GPS or the phone weather; fēnix 6: intensity minutes instead) | altitude
- Bottom: a stepped "mountain" of the last 4 hours of altitude – the width of each level is the share of time spent at
  or above that altitude (orange = current level). Without altitude history a dimmer decorative shape is shown.

## Customisation
On the watch: hold UP·MENU → Watch Face → Serra → Customize (or in the Connect IQ phone app when installed from the store).
Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, the data of the left and right
bands and of the weather ring, the 2 fields at the upper right and the 3 columns.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 48` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 44` and `-Height 52`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc`, `source/FaceSun.mc` – shared code, ahead of `02-Tools\common` (same files as Farol): do not overwrite them with the common ones

## Files
- No background bitmap: everything is drawn in code, scaled to the screen size (`FaceScale.s()`)
- `resources/drawables/` – launcher icon only
- `source/SerraView.mc` – drawing; `source/SerraApp.mc` – app and settings menu
- `source/SerraBase.mc` – readings and icons shared by the colour and the black and white versions
- `source/SerraMono.mc` – the black and white Instinct (176x176, 166x166, 163x156): same layout, with the round window
- `monkey.jungle` – which class and resources each watch gets (`mono`, `amoled`, `mip` and `color` annotations)
- `resources-mono/` – settings of the Instinct (no colours); edit by hand, the generators do not handle it
- `resources-semioctagon-*`, `resources-round-390x390|416x416|454x454`, `resources-fr165*` – time fonts and launcher icons of
  the new screens; on AMOLED `fina_*` is the outlined time of the resting screen (`drawRest`)

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Serra.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
