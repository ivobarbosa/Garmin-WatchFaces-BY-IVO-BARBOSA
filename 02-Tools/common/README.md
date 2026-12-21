# Shared customisation code (every watch face except Cumeada)

Author: Ivo Barbosa · Support (buy me a coffee): https://ko-fi.com/ivobarbosa

## Files
- `FaceCommon.mc` → copy to `source/` of each watch face (identical in all of them; after changing it, copy it again to all of them):
  options (`FaceOptions`), on-watch menu (`FaceSettingsMenu`/`FaceSettingsDelegate`), data and icons (`FaceData`),
  side arcs (`FaceArc.draw`), time font (`FaceHourFont.get`, `drawTime`, `hourText`).
- `FaceSun.mc` → copy to `source/` of the faces that show the sunrise or sunset (Cume, Meridiano, Farol, Horizonte, Serra, Basalto).
  It reads the times from the watch (Complications); the manifest needs the `ComplicationSubscriber` permission.
- `gen_  `resources/properties|settings/*.xml`, `resources-por/strings/strings.xml` and `source/FaceConfig.mc`..ps1` (Windows) / `gen_settings.py` (Python) – reads the watch face `settings.txt` and generates
  `resources/properties|settings|strings/*.xml` and `source/FaceConfig.mc`.
- `gen_version.ps1` – writes `source/FaceInfo.mc` (version and author, last row of the on-watch menu) from the first line of
  `RELEASE NOTES` in `Store/store_description.txt`. The build scripts call it; never edit the version by hand.
- `translations.txt` – the Portuguese and English texts of the menus and phone settings. `gen_lang.ps1` (called by
  `gen_version.ps1`, so before every build) reads the Portuguese texts in `resources-por/strings` and generates
  `resources/strings/*.xml` in English and `source/FaceLang.mc` (`FaceLang.t("Passos")` gives the text in the watch language).
- `gen_fonts.ps1` (Windows) / `gen_fonts.py` (Python, needs the Anton/Roboto fonts) – generates the time fonts
  `resources/fonts/hora_lcd|hora_cond|hora_ital` + `fonts.xml` with the requested height.
  The Windows version draws the LCD segments and resizes Condensed/Italic from `base_fonts/`.

## Usage (in the watch face `Project` folder)
```
powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_fonts.ps1 -Height 52
powershell -ExecutionPolicy Bypass -File ..\..\..\02-Tools\common\gen_settings.ps1
```
Heights used by each watch face and screen size: table in `03-Manuals\BUILDING.md`.
`-Oxanium` also generates `hora_oxan` (Oxanium ExtraBold, digits only, from `base_fonts/`); only Basalto uses it, with its own
time font setting (`BasaltoSettings.mc`).

`settings.txt`: 1st line = app name; then `Key|Title|type|default`
(type: `font`, `color`, `data`, `arc`; the title is shown on the watch – text in brackets only appears in the phone app).

In the App class: `getSettingsView() { return [new FaceSettingsMenu().withAbout(), new FaceSettingsDelegate()]; }` and
`onSettingsChanged() { WatchUi.requestUpdate(); }`.

Cumeada has its own files (CumeadaOptions/CumeadaSettings) and was the reference implementation.

## Data fields
- `DFCommon.mc` → copy to `source/` of each data field in `04-DataFields` (identical in all of them):
  colours for dark/light activity backgrounds, field size, settings, time/number text, sunset, bar/pill/ring drawing.
