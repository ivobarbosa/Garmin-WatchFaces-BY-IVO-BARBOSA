# Connect IQ watch faces for Garmin watches

**English** · [Português](README.pt.md)

Original watch faces written in **Monkey C** with the Connect IQ SDK.
Currently supported: **fēnix 7 Pro** (Solar/Sapphire, with and without Wi-Fi – 47 mm, 260×260 MIP).
More models may be added later. Every face can be customised on the watch and in the Connect IQ app:
time font (LCD segments, Garmin, Condensed, Italic), colours for hours, minutes and accent,
and the data shown in each field, arc or ring.

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](01-WatchFaces/01-Solar/Design/simulator.png) | ![Brasa](01-WatchFaces/02-Brasa/Design/simulator.png) | ![Aurora](01-WatchFaces/03-Aurora/Design/simulator.png) | ![Cume](01-WatchFaces/04-Cume/Design/simulator.png) | ![Cumeada](01-WatchFaces/05-Cumeada/Design/simulator.png) |
| simple, solar focus | warm tones, tick ring | stacked time + bars | outdoor, elevation profile | LCD + data grid |

Connect IQ simulator screenshots with the default settings.

## Layout
```
01-WatchFaces\<NN-Name>\
    Build release.bat    double-click: builds Release\<Name>.prg
    Project\             source code (open in VS Code with the Monkey C extension)
    Release\             <Name>.prg ready to install
    Design\              design proposal and simulator screenshot
    Store\               Connect IQ Store texts and images
02-Tools\
    build-all.ps1        builds all faces (fenix7pro and fenix7pronowifi), shows errors and warnings
    build-release.ps1    builds the release of one face
    build-store.ps1      exports the Connect IQ Store packages (.iq) into Store\
    build-manuals.ps1    builds the installation guides (PDF) from 03-Manuals\source
    common\              shared customisation code and generators (time fonts, settings)
03-Manuals\              BUILDING.md, installation guides (PDF, EN and PT) and their HTML sources
Build all.bat / Build releases (all).bat / Build store packages (all).bat    double-click shortcuts
```

## Build
Requirements: Java JDK, Connect IQ SDK Manager (an active SDK + the fēnix 7 Pro devices) and your own
developer key at `02-Tools\developer_key` (not included in the repository).

- Double-click `Build all.bat` (check) or `Build releases (all).bat` (update `Release\`).
- Or: `powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume]`

Step-by-step guide: [03-Manuals/BUILDING.md](03-Manuals/BUILDING.md).

## Install
📄 **Installation guide (PDF):** [English](03-Manuals/Installation-Guide-EN.pdf) · [Português](03-Manuals/Installation-Guide-PT.pdf)

In short: connect the watch over USB and copy the `.prg` from `Release\` to `GARMIN\APPS\`.
On the watch: hold UP/MENU → Watch Face → pick the face. To customise it: … → Customize.

## Author
Ivo Barbosa · Enjoy these faces? [Buy me a coffee](https://ko-fi.com/ivobarbosa) ☕

## License
[CC BY-NC 4.0](LICENSE.md): free to use, modify and share with attribution, **non-commercial only**
(selling these faces or modified versions is not allowed). For commercial use, contact the author.

Fonts used in the images and time digits: Roboto and Anton (SIL Open Font License 1.1).
Garmin, fēnix and Connect IQ are trademarks of Garmin Ltd.; this project is not affiliated with Garmin.
