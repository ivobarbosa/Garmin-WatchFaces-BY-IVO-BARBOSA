# Farol – bold two-tone digital watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Top: two-colour arc along the edge (Body Battery level / remaining) and the date (weekday + day, Portuguese)
- Row 1: next sunrise or sunset (arrow icon) | temperature with a weather icon (needs the phone weather)
- Large time: white hours with diagonal hatching, orange minutes; seconds when you raise your wrist and a
  notification count box above them
- Status icons left of the time: Bluetooth, Do Not Disturb, alarm (accent colour when on, grey when off)
- Row 2: heart rate | steps
- Bottom: battery % and a segmented arc (red low part, green segments)

## Customisation
On the watch: hold UP·MENU → Watch Face → Farol → Customize (or in the Connect IQ phone app when installed from the store).
- Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, data of the top and bottom arcs
  (`settings.txt`, generated with `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`)
- The 4 row values (sunrise/sunset, temperature or any data field) and the hour hatching on/off: extra settings
  that gen_settings does not handle – `FarolOptions` / `FarolSettingsMenu` in `source/FarolView.mc` and
  `resources/*/farol_*.xml` (keep them in sync when changing the list)
- In Farol the colour "Laranja" is the deeper MIP orange 0xFF5500 (default for minutes and accent)

## Files
- `source/FarolView.mc` – drawing (everything in code, scaled with `FaceScale.s()`), extra settings and menu
- `source/FaceCommon.mc` – shared code (unchanged copy of `02-Tools\common`)
- `resources/fonts/` – time fonts for 260 px: LCD and Italic with `gen_fonts.ps1 -Height 52`, Condensed with
  `-Height 60` (generated in a temporary folder and only `hora_cond.*` copied, as it is narrower);
  `resources-round-240x240/fonts/` 48/55 and `resources-round-280x280/fonts/` 56/65
- `resources/drawables/` – launcher icon only

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Farol.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
