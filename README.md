# Connect IQ watch faces for Garmin watches

**English** · [Português](README.pt.md)

Original watch faces written in **Monkey C** with the Connect IQ SDK.
Currently supported: **fēnix 7 Pro** (Solar/Sapphire, with and without Wi-Fi – 47 mm, 260×260 MIP).
More models may be added later. Every face can be customised on the watch and in the Connect IQ app:
time font (LCD segments, Garmin, Condensed, Italic), colours for hours, minutes and accent,
and the data shown in each field, arc or ring.

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](01-Mostradores/01-Solar/Design/simulador.png) | ![Brasa](01-Mostradores/02-Brasa/Design/simulador.png) | ![Aurora](01-Mostradores/03-Aurora/Design/simulador.png) | ![Cume](01-Mostradores/04-Cume/Design/simulador.png) | ![Cumeada](01-Mostradores/05-Cumeada/Design/simulador.png) |
| simple, solar focus | warm tones, tick ring | stacked time + bars | outdoor, elevation profile | LCD + data grid |

Connect IQ simulator screenshots with the default settings.

## Layout
Folder and file names are in Portuguese (*Mostradores* = watch faces, *Ferramentas* = tools).
```
01-Mostradores\<NN-Name>\
    Projeto\   source code (open in VS Code with the Monkey C extension)
    Release\   <Name>.prg ready to install
    Design\    design proposal and screenshot
    Loja\      Connect IQ store texts and images
02-Ferramentas\
    compilar-todos.ps1   builds all faces (fenix7pro and fenix7pronowifi), shows errors and warnings
    gerar-release.ps1    builds the release of one face
    gerar-manuais.ps1    builds the installation guides (PDF) from 03-Manuais\fonte
    comum\               shared customisation code and generators (time fonts, settings)
03-Manuais\            installation guides (PDF, EN and PT) and their HTML sources
Compilar todos.bat / Gerar releases (todos).bat   double-click shortcuts
```

## Build
Requirements: Java JDK, Connect IQ SDK Manager (an active SDK + the fēnix 7 Pro devices) and your own
developer key at `02-Ferramentas\developer_key` (not included in the repository).

- Double-click `Compilar todos.bat` (check) or `Gerar releases (todos).bat` (update `Release\`).
- Or: `powershell -ExecutionPolicy Bypass -File 02-Ferramentas\compilar-todos.ps1 [-Release] [-Mostradores Cume]`

Step-by-step guide (Portuguese): [COMO-COMPILAR.md](COMO-COMPILAR.md).

## Install
📄 **Installation guide (PDF):** [English](03-Manuais/Installation-Guide-EN.pdf) · [Português](03-Manuais/Manual-Instalacao-PT.pdf)

In short: connect the watch over USB and copy the `.prg` from `Release\` to `GARMIN\APPS\`.
On the watch: hold UP/MENU → Watch Face → pick the face. To customise it: … → Customize.

## Author
Ivo Barbosa · Enjoy these faces? [Buy me a coffee](https://ko-fi.com/ivobarbosa) ☕

## License
[CC BY-NC 4.0](LICENSE.md): free to use, modify and share with attribution, **non-commercial only**
(selling these faces or modified versions is not allowed). For commercial use, contact the author.

Fonts used in the images and time digits: Roboto and Anton (SIL Open Font License 1.1).
Garmin, fēnix and Connect IQ are trademarks of Garmin Ltd.; this project is not affiliated with Garmin.
