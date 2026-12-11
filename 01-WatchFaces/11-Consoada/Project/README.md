# Consoada – Christmas watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows
Two styles, chosen in the settings, both on the background colour of your choice:
- **Santa Claus** (default): ring on the edge = watch battery (green, orange from 50 %, red from 20 %); time and date
  on top; a flat Santa head that smiles with open eyes above 30 % and falls asleep below; steps, heart rate and
  Body Battery around the head (any data of your choice); battery % with a funny line and the days to Christmas
- **Hat on the time**: very large time with a Santa hat on the first digit; ring = steps goal; date, steps and the
  days to Christmas

Countdown: "faltam N dias", "é amanhã!" on 24 December, "Feliz Natal!" on the 25th and "boas festas" until 6 January.
The texts on the face are in Portuguese on a watch set to Portuguese and in English on the others.

## Customisation
On the watch: hold UP·MENU → Watch Face → Consoada → Customize (or in the Connect IQ phone app when installed from the store).
Style, background colour (7 dark colours), Christmas countdown, hour colour and the 3 data fields of the Santa style.
- `settings.txt` – hour colour and data fields; after editing it, run `gen_settings.ps1` (`02-Tools\common`) in this folder
- Style, background and countdown are its own settings: `source/ConsoadaSettings.mc` and `resources/*/consoada_*.xml`
- Everything is drawn in code with the watch fonts (no bitmaps); `resources/fonts` only holds the fonts that
  `FaceCommon.mc` refers to
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
