# Farol – bold two-tone digital watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 6S/6/6X Pro (and Solar), fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3. Also Instinct 2, 3 Solar and E (black and white) and Instinct 3 AMOLED, epix Gen 2, epix Pro and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Top: two-colour arc along the edge that widens like a beam of light (Body Battery level / remaining) and the date (weekday + day, Portuguese)
- Row 1: next sunrise or sunset (arrow icon) | temperature with a weather icon (needs the phone weather)
- Large time: white hours cut by two horizontal bands, a small lighthouse as the colon, orange minutes; seconds when you raise your wrist and a
  notification count box above them
- Status icons left of the time: Bluetooth, Do Not Disturb, alarm (accent colour when on, grey when off)
- Row 2: heart rate | steps
- Bottom: battery % and a segmented arc (red low part, green segments)

## Customisation
On the watch: hold UP·MENU → Watch Face → Farol → Customize (or in the Connect IQ phone app when installed from the store).
- Time font (LCD segments, System, Condensed, Italic), hour, minute and accent colours, data of the top and bottom arcs
  (`settings.txt`, generated with `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`)
- The 4 row values (sunrise/sunset, temperature or any data field) and the hour stripes (the two bands) on/off: extra settings
  that gen_settings does not handle – `FarolOptions` / `FarolSettingsMenu` in `source/FarolView.mc` and
  `resources/*/farol_*.xml` (keep them in sync when changing the list)
- In Farol the colour "Laranja" is the deeper MIP orange 0xFF5500 (default for minutes and accent)

## Files
- `source/FarolView.mc` – drawing (everything in code, scaled with `FaceScale.s()`), extra settings and menu
- `source/FarolMono.mc` – the black and white Instinct (176x176, 166x166, 163x156): same layout, top arc in the round window
- `source/FaceCommon.mc`, `source/FaceSun.mc` – shared code, ahead of `02-Tools\common`: icons that scale on AMOLED, no colour
  items in black and white, and no crash without Complications (Instinct 2). Do not overwrite them with the common files
- `monkey.jungle` – which class and resources each watch gets (`mono`, `amoled`, `mip` and `color` annotations)
- `resources-mono/settings/` – phone settings of the Instinct (no colours); edit by hand, gen_settings does not handle it
- `resources-semioctagon-*`, `resources-round-390x390|416x416|454x454` – time fonts and launcher icons of the new screens;
  on AMOLED `fina_*` is the outlined time of the resting screen (`drawRest` in `FarolView.mc`)
- `resources/fonts/` – time fonts for 260 px: LCD and Italic with `gen_fonts.ps1 -Height 52`, Condensed with
  `-Height 60` (generated in a temporary folder and only `hora_cond.*` copied, as it is narrower);
  `resources-round-240x240/fonts/` 48/55 and `resources-round-280x280/fonts/` 56/65
- `resources/drawables/` – launcher icon only

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
Quick: double-click `..\Build release.bat` (builds every supported watch) → copy `..\Release\<device>\Farol.prg`,
from the folder of your watch model (e.g. `fenix7pro`), to `GARMIN\Apps` on the watch.
