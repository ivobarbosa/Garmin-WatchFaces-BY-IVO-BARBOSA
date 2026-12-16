# Consoada – Christmas watch face for fēnix, tactix and Enduro MIP watches

Scales to the round MIP screens of 240, 260 and 280 px: fēnix 7S/7/7X (and Pro), fēnix 8 Solar, fēnix 9 Pro Solar,
tactix 7/8 and Enduro 2/3 – full list in the [main README](../../../README.md#supported-watches).

**Author:** Ivo Barbosa  
**Support (buy me a coffee):** https://ko-fi.com/ivobarbosa

## What it shows
Seven styles, chosen in the settings, all with the background colour of your choice and the 3 data fields:
- **Santa Claus** (default): ring on the edge = watch battery (green, orange from 50 %, red from 20 %); an illustrated
  Santa who smiles above 30 % and falls asleep below; battery % with a funny line and the days to Christmas
- **Hat on the time**: very large time with a Santa hat on the first digit on a snowy night; ring = steps goal
- **Christmas night**: string of lights, temperature, and Santa with presents and trees on the snow
- **Waving Santa**: white half with the days to Christmas, slanted band with a large Santa
- **Analogue**: hands over a sky and snow scene
- **Reindeer**: Santa with his sack and a reindeer between the data
- **Sleigh**: six values around the time and the sleigh pulled by a reindeer
- **Random (daily)**: another of the seven styles every day

Countdown: "faltam N dias", "é amanhã!" on 24 December, "Feliz Natal!" on the 25th and "boas festas" until 6 January.
The texts on the face are in Portuguese on a watch set to Portuguese and in English on the others.

## Customisation
On the watch: hold UP·MENU → Watch Face → Consoada → Customize (or in the Connect IQ phone app when installed from the store).
Style, background colour (7 dark colours), Christmas countdown, hour colour and the 3 data fields (every style).
- `settings.txt` – hour colour and data fields; after editing it, run `gen_settings.ps1` (`02-Tools\common`) in this folder
- Style, background and countdown are its own settings: `source/ConsoadaSettings.mc` and `resources/*/consoada_*.xml`
- The sprites (`resources*/drawables/sprite_*.png`) come from `tools/gen_sprites.ps1`; the rest is drawn in code with the
  watch fonts; `resources/fonts` only holds the fonts that
  `FaceCommon.mc` refers to
- `source/FaceCommon.mc` – shared code (copy of `02-Tools\common`)

## Build and install
See [BUILDING.md](../../../03-Manuals/BUILDING.md) and the installation guide in `03-Manuals`.
