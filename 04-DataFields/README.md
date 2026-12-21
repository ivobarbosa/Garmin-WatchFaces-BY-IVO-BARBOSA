# Data fields (campos de dados)

Author: Ivo Barbosa · Support (buy me a coffee): https://ko-fi.com/ivobarbosa

Free Connect IQ data fields for the same round MIP watches as the watch faces (fēnix 7/8/9 Pro, Enduro 3; 240 to 280 px).
Each one shows everything when it fills the screen and only its main number in a half screen or smaller field.

| Folder | Field | Shows | Settings (watch or phone app) |
|---|---|---|---|
| 01-Prova | Prova | predicted finish (effort km = km + D+/100), goal difference, finish before dark? (uses the position), battery lasts? | distance, D+, goal h:mm |
| 02-Subida | Subida | metres and minutes to the summit, VAM, grade, last 2 km profile | summit altitude or total D+ |
| 03-Abastece | Abastece | countdown to the next gel and drink, vibration + tone, kcal | intervals (min), vibration |
| 04-Dupla | Dupla | two of the three above in one screen, because a watch takes only two Connect IQ fields per activity | top and bottom field + the settings of the three |

Shared code: `02-Tools/common/DFCommon.mc` and `DFSettings.mc`, the settings menu on the watch (copy to `source/` of each data field after changing it).
`build-all.ps1` and `build-store.ps1` build these folders too; the version comes from `Store/store_description.txt` as for the watch faces.
Texts follow the watch language: Portuguese on a watch set to Portuguese, English on the others.
