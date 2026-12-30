# Connect IQ watch faces for Garmin watches

**English** · [Português](README.pt.md)

Original watch faces written in **Monkey C** with the Connect IQ SDK.
Every face scales to the round MIP (memory-in-pixel) screens of the fēnix, tactix and Enduro watches listed below,
and can be customised on the watch and in the Connect IQ app:
time font (LCD segments, System, Condensed, Italic; Basalto also has Oxanium), colours for hours, minutes and accent,
and the data shown in each field, arc or ring. Consoada, the Christmas face, has its own settings (style, background colour, countdown).

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](01-WatchFaces/01-Solar/Design/simulator_en.png) | ![Brasa](01-WatchFaces/02-Brasa/Design/simulator_en.png) | ![Aurora](01-WatchFaces/03-Aurora/Design/simulator_en.png) | ![Cume](01-WatchFaces/04-Cume/Design/simulator_en.png) | ![Cumeada](01-WatchFaces/05-Cumeada/Design/simulator_en.png) |
| simple, solar focus | warm tones, tick ring | stacked time + bars | outdoor, elevation profile | LCD + data grid |

| Meridiano | Farol | Horizonte | Serra | Basalto |
|:-:|:-:|:-:|:-:|:-:|
| ![Meridiano](01-WatchFaces/06-Meridiano/Design/simulator_en.png) | ![Farol](01-WatchFaces/07-Farol/Design/simulator_en.png) | ![Horizonte](01-WatchFaces/08-Horizonte/Design/simulator_en.png) | ![Serra](01-WatchFaces/09-Serra/Design/simulator_en.png) | ![Basalto](01-WatchFaces/10-Basalto/Design/simulator_en.png) |
| 24-hour day/night ring | bold two-colour time | navy dial, heart-rate ring | side bands, 24-hour scale | hexagon, six data sectors |

**Consoada**, the Christmas face: seven illustrated styles, or a different one every day, and a countdown to Christmas.

| Santa Claus | Hat on the time | Christmas night | Waving Santa |
|:-:|:-:|:-:|:-:|
| ![Santa Claus](01-WatchFaces/11-Consoada/Design/styles/1-santa_en.png) | ![Hat on the time](01-WatchFaces/11-Consoada/Design/styles/2-hat_en.png) | ![Christmas night](01-WatchFaces/11-Consoada/Design/styles/3-christmas-night_en.png) | ![Waving Santa](01-WatchFaces/11-Consoada/Design/styles/4-waving-santa_en.png) |

| Analogue | Reindeer | Sleigh |
|:-:|:-:|:-:|
| ![Analogue](01-WatchFaces/11-Consoada/Design/styles/5-analogue_en.png) | ![Reindeer](01-WatchFaces/11-Consoada/Design/styles/6-reindeer_en.png) | ![Sleigh](01-WatchFaces/11-Consoada/Design/styles/7-sleigh_en.png) |

Connect IQ simulator screenshots with the default settings (Consoada: one per style, with sample data).

## Supported watches
| Screen | Watches | `Release\` folder |
|---|---|---|
| 240×240 | fēnix 7S | `fenix7s` |
| | fēnix 7S Pro | `fenix7spro` |
| 260×260 | fēnix 7 | `fenix7` |
| | fēnix 7 Pro | `fenix7pro` |
| | fēnix 7 Pro – Solar Edition (no Wi-Fi) | `fenix7pronowifi` |
| | fēnix 8 Solar 47 mm | `fenix8solar47mm` |
| | fēnix 9 Pro Solar 47 mm | `fenix9prosolar47mm` |
| 280×280 | fēnix 7X / tactix 7 / Enduro 2 | `fenix7x` |
| | fēnix 7X Pro | `fenix7xpro` |
| | fēnix 7X Pro – Solar Edition (no Wi-Fi) | `fenix7xpronowifi` |
| | fēnix 8 Solar 51 mm / tactix 8 Solar 51 mm | `fenix8solar51mm` |
| | fēnix 9 Pro Solar 51 mm | `fenix9prosolar51mm` |
| | Enduro 3 | `enduro3` |

**Farol**, **Cumeada** and **Serra** (from 1.2.0), **Meridiano** (from 1.2.0), **Aurora** and **Brasa** (from 1.2.2), **Cume** and **Horizonte** (from 1.2.0), **Basalto** (from 1.1.0) and **Solar** (from 1.3.0) also run on:

| Watches | `Release\` folder |
|---|---|
| Instinct 2 / 2S / 2X (Brasa from 1.2.4) | `instinct2`, `instinct2s`, `instinct2x` |
| Instinct 3 Solar 45 and 50 mm (Brasa from 1.2.4) | `instinct3solar45mm` |
| Instinct E 40 / 45 mm (Brasa from 1.2.4) | `instincte40mm`, `instincte45mm` |
| Instinct 3 AMOLED 45 / 50 mm | `instinct3amoled45mm`, `instinct3amoled50mm` |
| epix (Gen 2) | `epix2` |
| epix Pro (Gen 2) 42 / 47 / 51 mm | `epix2pro42mm`, `epix2pro47mm`, `epix2pro51mm` |
| Forerunner 165 / 165 Music (Farol from 1.2.1) | `fr165`, `fr165m` |
| fēnix 6 Pro / 6S Pro / 6X Pro, also Solar and Sapphire (Cumeada and Serra from 1.2.1, Farol from 1.2.2) | `fenix6pro`, `fenix6spro`, `fenix6xpro` |

Consoada does not support Instinct, AMOLED or fēnix 6 models. fēnix 8 AMOLED and the other Forerunner models are not supported.

## Layout
```
01-WatchFaces\<NN-Name>\
    Build release.bat    double-click: builds Release\<device>\<Name>.prg for every supported watch
    Project\             source code (open in VS Code with the Monkey C extension)
    Release\<device>\    <Name>.prg ready to install, one folder per watch model (e.g. Release\fenix7pro\)
    Design\              pictures for this README and the manuals (simulator screenshot, design proposal, styles)
    Store\               everything sent to the Connect IQ Store: .iq, texts, icon, hero and screen images
02-Tools\
    build-all.ps1        builds all faces for every supported watch, shows errors and warnings
    build-release.ps1    builds the release of one face (all its watches, or -Device a,b)
    build-store.ps1      exports the Connect IQ Store packages (.iq) into Store\
    upload-store.ps1     fills the Connect IQ Store upload form, asks before each Submit (needs Node.js + Chrome)
    build-manuals.ps1    builds the installation guides (PDF) from 03-Manuals\source
    common\              shared customisation code and generators (time fonts, settings)
03-Manuals\              BUILDING.md, installation guides (PDF, EN and PT) and their HTML sources
Build all.bat / Build releases (all).bat / Build store packages (all).bat    double-click shortcuts
```

## Build
Requirements: Java JDK, Connect IQ SDK Manager (an active SDK + the devices in the table above) and your own
developer key at `02-Tools\developer_key` (not included in the repository).

- Double-click `Build all.bat` (check) or `Build releases (all).bat` (update `Release\<device>\`).
- Or: `powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume] [-Devices fenix7pro,enduro3]`

Step-by-step guide: [03-Manuals/BUILDING.md](03-Manuals/BUILDING.md).

## Install
📄 **Installation guide (PDF):** [English](03-Manuals/Installation-Guide-EN.pdf) · [Português](03-Manuals/Installation-Guide-PT.pdf)

In short: in the face's `Release\` folder pick the folder of your watch model (see the table above),
connect the watch over USB and copy the `.prg` from that folder to `GARMIN\APPS\`.
A `.prg` only runs on the model it was built for.
On the watch: hold UP/MENU → Watch Face → pick the face. To customise it: … → Customize.

## Author
Ivo Barbosa · Enjoy these faces? [Buy me a coffee](https://ko-fi.com/ivobarbosa) ☕

## License
[CC BY-NC 4.0](LICENSE.md): free to use, modify and share with attribution, **non-commercial only**
(selling these faces or modified versions is not allowed). For commercial use, contact the author.

Fonts used in the images and time digits: Roboto, Anton and Oxanium (SIL Open Font License 1.1).
Garmin, fēnix and Connect IQ are trademarks of Garmin Ltd.; this project is not affiliated with Garmin.
