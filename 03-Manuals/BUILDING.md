# Building the watch faces (.prg)

## Supported devices
Every watch face lists these 13 Connect IQ devices in its `manifest.xml` (all round MIP screens):

| Screen | Device ids |
|---|---|
| 240×240 | `fenix7s`, `fenix7spro` |
| 260×260 | `fenix7`, `fenix7pro`, `fenix7pronowifi`, `fenix8solar47mm`, `fenix9prosolar47mm` |
| 280×280 | `fenix7x`, `fenix7xpro`, `fenix7xpronowifi`, `fenix8solar51mm`, `fenix9prosolar51mm`, `enduro3` |

The layouts are designed at 260 px and scaled in code (`FaceScale.s()` in `FaceCommon.mc`, `sc()` in `CumeadaView.mc`).
All the faces except Consoada (and Brasa without the black and white Instinct models) also list the black and white Instinct models, the AMOLED Instinct 3, epix and Forerunner 165, and the fēnix 6 Pro models: see the
[Farol README](../01-WatchFaces/07-Farol/Project/README.md). fēnix 8 AMOLED and the other Forerunner models are not supported.

A `.prg` only runs on the device it was built for, so releases are kept per device:
`01-WatchFaces\<NN-Name>\Release\<device id>\<Name>.prg` (e.g. `Release\fenix7spro\Cume.prg`).

## Before the first build (once)
1. Install the Java JDK, the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/)
   (activate an SDK with **Use as Active SDK** and download the devices listed above) and VS Code with the
   **Monkey C** extension.
2. Create your own developer key (`Ctrl+Shift+P` → **Monkey C: Generate a Developer Key**) and save it as
   `02-Tools\developer_key` (it is not in the repository and must never be shared).
3. In VS Code: `Ctrl+,` (Settings) → search **Developer Key Path** → paste the full path of that file
   (needed for the simulator; the build scripts already use the key on their own).

## Build everything at once (recommended)
In the repository root:
- **`Build all.bat`** (double-click) – builds all the watch faces for every device in their manifests and shows,
  per watch face and device, **OK/FAILED** and the number of **warnings** and **errors** (goal: 0 warnings).
- **`Build releases (all).bat`** – the same, and updates `Release\<device>\<Name>.prg` of every watch face and device.

From the command line (options):
```
powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume,Solar] [-Devices fenix7pro,fenix7spro]
```
By default every device of each manifest is built; `-Devices` restricts the build to the given ids.
Exits with code 1 if any build fails. Script: `02-Tools\build-all.ps1`.

## Build one release – double-click
In the watch face folder (e.g. `01-WatchFaces\04-Cume\`) **double-click `Build release.bat`**.
A window opens, builds for every device in the manifest and leaves one `<device>\<Name>.prg` per device in `Release\`.
At the end green **OK -> ...** lines appear; press a key to close. VS Code is not needed.

## Build one release – inside VS Code
1. **File → Open Folder…** → choose the watch face **Project** folder, e.g. `01-WatchFaces\04-Cume\Project`
   (open it directly in Windows, not through a "WSL" window).
2. Press **`Ctrl+Shift+B`** (or `Ctrl+Shift+P` → **Tasks: Run Build Task**). It builds for every device in the manifest.
3. Wait for the green **OK -> ...\Release\<device>\<Name>.prg** lines in the bottom panel.

Result: the **Release** folder contains **only** one folder per device, each with `<Name>.prg`
(e.g. `Release\fenix7spro\Cume.prg`).
Intermediate build files go to a temporary folder that is deleted at the end; any old file in Release is removed.
The script is `02-Tools\build-release.ps1`; the shortcut is `Project\.vscode\tasks.json`.
To build only some devices, from the repository root:
```
powershell -ExecutionPolicy Bypass -File 02-Tools\build-release.ps1 -Project 01-WatchFaces\04-Cume\Project -Device fenix7pro,enduro3
```

## Store packages (.iq) for the Connect IQ Store
Double-click **`Build store packages (all).bat`** in the root (or run `02-Tools\build-store.ps1 [-Faces Cume]`).
It exports `01-WatchFaces\<NN-Name>\Store\<Name>.iq` (all supported devices of the manifest in one package).
The .iq files are not committed (`*.iq` is in `.gitignore`). Publishing steps: `Store\HOW-TO-PUBLISH.txt` of each watch face.

### Upload to the Connect IQ Store (semi-automatic)
`02-Tools\upload-store.ps1` fills the store upload form for you and **asks in the console before every Submit**.
Requirements: Node.js and Google Chrome (the first run installs `playwright-core` into `02-Tools\store-upload`).
```
powershell -ExecutionPolicy Bypass -File 02-Tools\upload-store.ps1 -Faces Serra -DryRun          # fill only, never submit
powershell -ExecutionPolicy Bypass -File 02-Tools\upload-store.ps1 -Faces Meridiano,Farol         # new apps
powershell -ExecutionPolicy Bypass -File 02-Tools\upload-store.ps1 -Faces Cume -Update -Version 1.1.0   # new version
```
- It opens its own Chrome window (profile in `02-Tools\store-upload\.chrome-profile`, not committed). On the
  first run log in to Garmin yourself in that window (and pass the Cloudflare check); the login is kept for later runs.
- New app: `Store\<Name>.iq`, title and EN/PT descriptions from `Store\store_description.txt`, What's New from
  `RELEASE NOTES` / `RELEASE NOTES (PT)` (the line of that version), category from `02-Tools\store-upload\faces.json`,
  images `hero_1440x720.png` (English tab), `icon_500.png` and `screenshot.png`. After Submit it writes the store
  app id into `faces.json`.
- Portuguese texts are written with accents. The script stops before opening Chrome when it finds common words without them.
- `-Update`: new version of an app already in the store (`storeAppId` in `faces.json`); it asks before
  "Upload and publish". `-Version` defaults to the first line of `RELEASE NOTES`. `-Beta` marks a new app as beta.
- `-Resubmit`: opens "Edit Details" of an app already in the store, fills the EN/PT descriptions, What's New and the
  contact email again and asks before Submit (e.g. after a rejection). The .iq and the images are not changed.
- `-Resubmit -Cover` also replaces the cover image (the store list icon) with `Store\icon_500.png` and the first
  screen image with `Store\screenshot.png`; `Store\screenshot_2.png` to `screenshot_5.png` are sent too when they exist
  (the store takes 5 at most; extra ones left in the store are removed). If `screenshot_1.png` exists it goes first instead
  of `screenshot.png`, which is still the source of the icon. `-Hero` also replaces the hero images: `hero_1440x720.png`
  (English) and `hero_pt_1440x720.png` (Portuguese, optional). `-HeroPt` sends only the Portuguese hero and nothing else. Make the icon
  from the real screen with `02-Tools\build-icons.ps1 [-Faces Meridiano]` (reads `Store\screenshot.png`, draws it
  inside a watch case, 500x500). Editing the details of an approved app was published at once (no new review).
- `-Status` shows the state and the published version of each app (changes nothing). After `-Update` the store
  records the new version at once ("Latest app version") but keeps showing the old one until Garmin has processed it.
  `-Update` fills only the English What's New: run `-Resubmit` afterwards to fill the Portuguese one too.
- `-Yes` answers "s" to every question: only when you have already decided to submit.
- Contact email: in `02-Tools\store-upload\contact.local.json` (`{ "contactEmail": "..." }`), only on this PC
  (`.gitignore`). Garmin sends the review result (and the rejection reason) to that address.
- Garmin refuses a second *new* app with the same manifest id ("The manifest app ID is already in use"): use `-Update`.

## After changing a watch face (always)
Every change to a face ends with all of these, so the manuals, the pictures, GitHub and the store never fall behind:
1. Pictures: `02-Tools\build-screenshots.ps1 [-Faces Meridiano]`. It resets the simulator's app data (default
   settings), runs each face on the fēnix 7 Pro and writes `Design\simulator.png` (260) and `Store\screenshot.png`
   (520). Leave the simulator window uncovered while it runs. With `-English` it writes the same
   pictures with the watch in English (`simulator_en.png`, `screenshot_en.png`). Then `02-Tools\build-icons.ps1` for the store icons.
   Then `02-Tools\build-heroes.ps1 -Faces ...` puts the new pictures into the store hero images.
   For the English pictures (`screenshot_en.png` -> `icon_en_500.png`): `build-icons.ps1 -Source screenshot_en.png -OutName icon_en_500.png`.
   The store, the English manual and `README.md` use the `_en` pictures; the Portuguese manual and `README.pt.md` the others.
2. Manuals: if a setting or what a face shows changed, update section 7 of `03-Manuals\source\manual-pt.html`
   and `manual-en.html`; then `02-Tools\build-manuals.ps1` (the pictures are always refreshed).
3. Version: a new first line in `RELEASE NOTES` and `RELEASE NOTES (PT)` of `Store\store_description.txt`, then
   `build-all.ps1 -Release` and `build-store.ps1`. The build scripts compile that version into the last row of the
   on-watch menu (`common\gen_version.ps1` → `source\FaceInfo.mc`), so write the new line before building.
4. Commit and push to GitHub.
5. Store: `upload-store.ps1 -Faces ... -Update -Yes`, then `-Resubmit -Cover -Yes` (Portuguese What's New, icon
   and screen image), then `-Status` to check.

## Adding a new watch face
1. `01-WatchFaces\<NN-Name>` with the same files as the others: `Build release.bat`, `Project` (new `id` in `manifest.xml`,
   the devices of the others, `README.md`, `.vscode`), `Design`, `Store` (`store_description.txt`, `HOW-TO-PUBLISH.txt`).
2. Check it in the simulator at 240, 260 and 280 px, with every time font, and try the Customise menu.
   **Always**: the menu must end with the row "Versão X.Y.Z / por Ivo Barbosa" (`getSettingsView()` in `<Name>App.mc`
   returns the menu with `.withAbout()`, and `source/FaceInfo.mc` is generated by the build scripts). The settings in the
   Connect IQ phone app end with the same text in a read-only "Versão" row: `common\gen_version.ps1` also writes
   `resources\*\sobre_*.xml`, and `onStart()` in `<Name>App.mc` must call `FaceInfo.store()`.
   **Always in Portuguese and English** (Portuguese on a watch set to Portuguese, English on the others): texts drawn on
   the face are chosen with `System.getDeviceSettings().systemLanguage == System.LANGUAGE_POR`; menu rows go through
   `FaceLang.t("...")`. Add every new setting text to `02-Tools\common\translations.txt` (the build stops if one is missing)
   and write the Portuguese ones in `resources-por\strings`; `resources\strings` (English) is generated by
   `common\gen_lang.ps1`. Check the face and the menu in the simulator in both languages (Settings > Language).
3. Pictures: `Design\simulator.png` (README and manuals) and, for the store, `Store\screenshot.png`, `icon_500.png`
   (`build-icons.ps1`) and `hero_1440x720.png`. A face with several styles has one picture per style in `Design\styles`.
4. `build-all.ps1 -Release` (0 errors, 0 warnings) and `build-store.ps1`.
5. Documentation: `README.md` and `README.pt.md` (picture table), both manuals (cover, list of names in section 5, settings in
   section 7, troubleshooting) and `build-manuals.ps1`, the font heights below, and `LICENSE.md` if it uses a new font.
6. Store: category in `02-Tools\store-upload\faces.json`, then `upload-store.ps1 -Faces <Name> -DryRun`, the same without
   `-DryRun`, and `-Status`.
7. Commit and push to GitHub.

## Test in the simulator (optional)
`Ctrl+Shift+P` → **Monkey C: Run** → pick a device (e.g. `fenix7s` for 240 px, `fenix7pro` for 260 px,
`enduro3` for 280 px).

## Install on the watch
See the installation guide: [Installation-Guide-EN.pdf](Installation-Guide-EN.pdf).
In short: take the `.prg` from `Release\<device>\` of your watch model, connect the watch over USB, copy it to
`GARMIN\Apps`, disconnect, then hold **UP·MENU** → **Watch Face** → pick the watch face.

## Regenerate generated files
Run these in the watch face `Project` folder:
- Settings (every watch face except Cumeada; after editing `settings.txt`):
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1`
- Time fonts: one set per screen size. `resources\fonts` is the 260 px set; `resources-round-240x240\fonts` and
  `resources-round-280x280\fonts` replace it on the 240 and 280 px watches. Example (Solar):
  ```
  powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_fonts.ps1 -Height 52
  powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_fonts.ps1 -Height 48 -Resources resources-round-240x240
  powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_fonts.ps1 -Height 56 -Resources resources-round-280x280
  ```

  | Watch face | 260 px | 240 px | 280 px |
  |---|---|---|---|
  | Solar | 52 | 48 | 56 |
  | Brasa | 52 | 48 | 56 |
  | Aurora | 61 | 56 | 66 |
  | Cume | 51 | 47 | 55 |
  | Cumeada | `gen.py` | 54 | 62 |
  | Meridiano | 46 | 42 | 50 |
  | Farol (`hora_cond` / the others) | 60 / 52 | 55 / 48 | 65 / 56 |
  | Horizonte | 48 | 44 | 52 |
  | Serra | 48 | 44 | 52 |
  | Basalto (add `-Oxanium`) | 50 | 46 | 54 |
  | Consoada | – | – | – |

  Consoada draws the time with the watch's own number fonts: its `resources\fonts` only keeps the fonts that
  `FaceCommon.mc` refers to, and it has no 240/280 px font folders.
  Cumeada: the 260 px fonts come from its `gen.py`; the 240/280 px folders keep only `hora_cond` and `hora_ital`
  (its LCD digits are polygons drawn in code).
- Backgrounds: Aurora, Cume and Cumeada no longer use a background bitmap (`bg.png`); the background is drawn in
  code so that it scales to every screen. For Aurora and Cume, `gen.py` now only generates the launcher icon.
- Installation guides (PDF): `powershell -ExecutionPolicy Bypass -File 02-Tools\build-manuals.ps1` (from the root)

## Troubleshooting
- "Compiler not found" → open the Connect IQ SDK Manager and check there is an active SDK ("Use as Active SDK").
- "java" not recognised → install/reinstall the Java JDK and restart the PC.
- "developer key" / "private key" → check that `02-Tools\developer_key` exists.
- `Ctrl+Shift+B` shows no task → the open folder is not the watch face `Project` folder.
- A device is missing → download it in the Connect IQ SDK Manager (**Devices**).

## Manual alternative (extension menu)
`Ctrl+Shift+P` → **Monkey C: Build for Device** → choose the device → choose a folder.
This creates many extra files and names the .prg after the folder ("Project.prg"),
so the automatic method above is recommended.
