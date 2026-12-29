# Horizonte – stylish watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Navy disc inside a white minute ring, red accent ticks every 5 minutes and the numbers 10–50
- Top: battery with a bolt (green / yellow / red), steps with the goal bar, date "MMM DD WEEKDAY" in the watch
  language (day in the accent colour)
- Upper right: heart rate ring, filled and coloured by your heart rate zone (needs the UserProfile permission)
- Large time; floors climbed (left) and weekly intensity minutes (right) beside it
- Under the time: next sunrise or sunset (needs a recent location: GPS or the phone weather), a 12-bar histogram of the
  steps of the last 12 hours (one bar per hour), and the weather temperature with a condition icon
- Lower edges: two segmented gauges – Body Battery (left, yellow → orange) and battery (right, blue shades)
- Bottom: 4-zone strip (blue / green / yellow / red) with a marker at the stress level; seconds under it when you
  raise your wrist

## Customisation
On the watch: hold UP·MENU → Watch Face → Horizonte → Customize (or in the Connect IQ phone app when installed from the
store). Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, the two fields beside the
time, the three slots under the time, the two gauges and the strip.
- Under-time left / right: "None" (Nenhum) = sunrise/sunset / weather; any other choice shows that data (icon + value).
- Under-time centre: steps, heart rate, Body Battery, stress and altitude are shown as a 12-hour histogram; other data
  as icon + value. The hourly steps are recorded by the face itself (the API has no hourly steps), so hours when the
  face was not running count in the next hour it runs.
- `settings.txt` – list of settings and defaults; after editing it, in this folder run
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- `resources/fonts/` – time fonts for 260 px, generated with `gen_fonts.ps1 -Height 48` (same folder);
  `resources-round-240x240/fonts/` and `resources-round-280x280/fonts/` – the same at `-Height 44` and `-Height 52`
  (add `-Resources resources-round-240x240` / `-Resources resources-round-280x280`)
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Files
- No background bitmap: everything is drawn in code, scaled to the screen size (`FaceScale.s()`)
- `resources/drawables/` – launcher icon only
- `source/HorizonteView.mc` – drawing; `source/HorizonteApp.mc` – app and settings menu

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Horizonte.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
