# Building the watch faces (.prg)

## Before the first build (once)
1. Install the Java JDK, the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/)
   (activate an SDK with **Use as Active SDK** and download the **fēnix 7 Pro** devices) and VS Code with the
   **Monkey C** extension.
2. Create your own developer key (`Ctrl+Shift+P` → **Monkey C: Generate a Developer Key**) and save it as
   `02-Tools\developer_key` (it is not in the repository and must never be shared).
3. In VS Code: `Ctrl+,` (Settings) → search **Developer Key Path** → paste the full path of that file
   (needed for the simulator; the build scripts already use the key on their own).

## Build everything at once (recommended)
In the repository root:
- **`Build all.bat`** (double-click) – builds the 5 watch faces for `fenix7pro` and `fenix7pronowifi` and shows,
  per watch face and device, **OK/FAILED** and the number of **warnings** and **errors** (goal: 0 warnings).
- **`Build releases (all).bat`** – the same, and updates `Release\<Name>.prg` of every watch face.

From the command line (options):
```
powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume,Solar] [-Devices fenix7pro]
```
Exits with code 1 if any build fails. Script: `02-Tools\build-all.ps1`.

## Build one release – double-click
In the watch face folder (e.g. `01-WatchFaces\04-Cume\`) **double-click `Build release.bat`**.
A window opens, builds for the fēnix 7 Pro and leaves only `<Name>.prg` in `Release\`.
At the end a green **OK -> ...** line appears; press a key to close. VS Code is not needed.

## Build one release – inside VS Code
1. **File → Open Folder…** → choose the watch face **Project** folder, e.g. `01-WatchFaces\04-Cume\Project`
   (open it directly in Windows, not through a "WSL" window).
2. Press **`Ctrl+Shift+B`** (or `Ctrl+Shift+P` → **Tasks: Run Build Task**). It builds for `fenix7pro`.
3. Wait for the green **OK -> ...\Release\<Name>.prg** line in the bottom panel.

Result: the **Release** folder contains **only** `<Name>.prg` (e.g. `Cume.prg`).
Intermediate build files go to a temporary folder that is deleted at the end; any old file in Release is removed.
The script is `02-Tools\build-release.ps1`; the shortcut is `Project\.vscode\tasks.json`.

## Store packages (.iq) for the Connect IQ Store
Double-click **`Build store packages (all).bat`** in the root (or run `02-Tools\build-store.ps1 [-Faces Cume]`).
It exports `01-WatchFaces\<NN-Name>\Store\<Name>.iq` (all devices of the manifest in one package).
The .iq files are not committed (`*.iq` is in `.gitignore`). Publishing steps: `Store\HOW-TO-PUBLISH.txt` of each watch face.

## Test in the simulator (optional)
`Ctrl+Shift+P` → **Monkey C: Run** → `fenix7pro`.

## Install on the watch
See the installation guide: [Installation-Guide-EN.pdf](Installation-Guide-EN.pdf).
In short: connect the watch over USB, copy the `.prg` to `GARMIN\Apps`, disconnect, then hold **UP·MENU** →
**Watch Face** → pick the watch face.

## Regenerate generated files
Run these in the watch face `Project` folder (Solar, Brasa, Aurora and Cume):
- Settings (after editing `settings.txt`): `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- Time fonts: `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_fonts.ps1 -Height 52`
  (heights: Solar 52, Brasa 52, Aurora 61, Cume 51)
- Installation guides (PDF): `powershell -ExecutionPolicy Bypass -File 02-Tools\build-manuals.ps1` (from the root)

## Troubleshooting
- "Compiler not found" → open the Connect IQ SDK Manager and check there is an active SDK ("Use as Active SDK").
- "java" not recognised → install/reinstall the Java JDK and restart the PC.
- "developer key" / "private key" → check that `02-Tools\developer_key` exists.
- `Ctrl+Shift+B` shows no task → the open folder is not the watch face `Project` folder.

## Manual alternative (extension menu)
`Ctrl+Shift+P` → **Monkey C: Build for Device** → choose the device → choose a folder.
This creates many extra files and names the .prg after the folder ("Project.prg"),
so the automatic method above is recommended.
