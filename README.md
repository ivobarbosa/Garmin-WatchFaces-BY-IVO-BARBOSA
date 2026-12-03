# Connect IQ watch faces and apps for Garmin watches

**English** · [Português](README.pt.md)

Original watch faces (and, later, apps) written in **Monkey C** with the Connect IQ SDK.
The watch faces are in [Watches](Watches); the [Apps](Apps) folder is ready for Connect IQ apps.

Every face scales to the round MIP (memory-in-pixel) screens of the fēnix, tactix and Enduro watches listed below,
and can be customised on the watch and in the Connect IQ app:
time font (LCD segments, Garmin, Condensed, Italic), colours for hours, minutes and accent,
and the data shown in each field, arc or ring.

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](Watches/01-WatchFaces/01-Solar/Design/simulator.png) | ![Brasa](Watches/01-WatchFaces/02-Brasa/Design/simulator.png) | ![Aurora](Watches/01-WatchFaces/03-Aurora/Design/simulator.png) | ![Cume](Watches/01-WatchFaces/04-Cume/Design/simulator.png) | ![Cumeada](Watches/01-WatchFaces/05-Cumeada/Design/simulator.png) |
| simple, solar focus | warm tones, tick ring | stacked time + bars | outdoor, elevation profile | LCD + data grid |

| Meridiano | Farol | Horizonte | Serra |
|:-:|:-:|:-:|:-:|
| ![Meridiano](Watches/01-WatchFaces/06-Meridiano/Design/simulator.png) | ![Farol](Watches/01-WatchFaces/07-Farol/Design/simulator.png) | ![Horizonte](Watches/01-WatchFaces/08-Horizonte/Design/simulator.png) | ![Serra](Watches/01-WatchFaces/09-Serra/Design/simulator.png) |
| 24-hour day/night ring | bold two-colour time | navy dial, heart-rate ring | side bands, 24-hour scale |

Connect IQ simulator screenshots with the default settings.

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

AMOLED models (epix, fēnix 8 AMOLED, Forerunner) are not supported: they need burn-in protection,
which these faces do not have.

## Layout
```
Watches\                 watch faces
  01-WatchFaces\<NN-Name>\
      Build release.bat    double-click: builds Release\<device>\<Name>.prg for every supported watch
      Project\             source code (open in VS Code with the Monkey C extension)
      Release\<device>\    <Name>.prg ready to install, one folder per watch model (e.g. Release\fenix7pro\)
      Design\              design proposal and simulator screenshot
      Store\               Connect IQ Store texts and images
  02-Tools\
      build-all.ps1        builds all faces for every supported watch, shows errors and warnings
      build-release.ps1    builds the release of one face (all its watches, or -Device a,b)
      build-store.ps1      exports the Connect IQ Store packages (.iq) into Store\
      upload-store.ps1     fills the Connect IQ Store upload form, asks before each Submit (needs Node.js + Chrome)
      build-manuals.ps1    builds the installation guides (PDF) from 03-Manuals\source
      common\              shared customisation code and generators (time fonts, settings)
  03-Manuals\              BUILDING.md, installation guides (PDF, EN and PT) and their HTML sources
  Build all.bat / Build releases (all).bat / Build store packages (all).bat    double-click shortcuts
Apps\                    Connect IQ apps (empty for now)
```

## Build
Requirements: Java JDK, Connect IQ SDK Manager (an active SDK + the devices in the table above) and your own
developer key at `Watches\02-Tools\developer_key` (not included in the repository).

- In `Watches\`, double-click `Build all.bat` (check) or `Build releases (all).bat` (update `Release\<device>\`).
- Or: `powershell -ExecutionPolicy Bypass -File Watches\02-Tools\build-all.ps1 [-Release] [-Faces Cume] [-Devices fenix7pro,enduro3]`

Step-by-step guide: [03-Manuals/BUILDING.md](Watches/03-Manuals/BUILDING.md).

## Install
📄 **Installation guide (PDF):** [English](Watches/03-Manuals/Installation-Guide-EN.pdf) · [Português](Watches/03-Manuals/Installation-Guide-PT.pdf)

In short: in the face's `Release\` folder pick the folder of your watch model (see the table above),
connect the watch over USB and copy the `.prg` from that folder to `GARMIN\APPS\`.
A `.prg` only runs on the model it was built for.
On the watch: hold UP/MENU → Watch Face → pick the face. To customise it: … → Customize.

## Author
Ivo Barbosa · Enjoy these faces? [Buy me a coffee](https://ko-fi.com/ivobarbosa) ☕

## License
[CC BY-NC 4.0](LICENSE.md): free to use, modify and share with attribution, **non-commercial only**
(selling these faces or modified versions is not allowed). For commercial use, contact the author.

Fonts used in the images and time digits: Roboto and Anton (SIL Open Font License 1.1).
Garmin, fēnix and Connect IQ are trademarks of Garmin Ltd.; this project is not affiliated with Garmin.
