# Basalto – hexagonal data watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3; also fēnix 6/6S/6X Pro, Instinct 2, 3 and E (black and white), Instinct 3 AMOLED, epix (Gen 2, Pro) and Forerunner 165 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows (defaults)
- Centre: hexagon with the hours (blue) above the minutes (white); seconds when you raise your wrist, notifications if any
- Top: weather, temperature and date
- Sides: steps, Body Battery, heart rate and altitude, each with its level in an arc on the edge
  (heart rate: 40 to 190 bpm; altitude: lowest to highest point of the last 4 hours; data without a level keep a grey arc)
- Bottom: heart rate of the last 4 hours (blue, violet from 90 bpm, pink from 120 bpm) and the next sunrise or sunset

## Customisation
On the watch: hold UP·MENU → Watch Face → Basalto → Customize (or in the Connect IQ phone app when installed from the store).
Time font (Oxanium, LCD segments, System, Condensed, Italic), hour, minute and accent colours and the 4 data fields.
- `settings.txt` – settings and defaults; after editing it, run `gen_settings.ps1` (`02-Tools\common`) in this folder
- The time font has its own setting with 5 options: `source/BasaltoSettings.mc` and `resources/*/basalto_*.xml`
- Time fonts: `gen_fonts.ps1 -Oxanium -Height 50`; 240 px: `-Height 46 -Resources resources-round-240x240`;
  280 px: `-Height 54 -Resources resources-round-280x280`
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
