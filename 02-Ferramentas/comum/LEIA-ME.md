# Código comum da personalização (Solar, Brasa, Aurora, Cume)

Autor: Ivo Barbosa · Apoiar (oferece-me um café): https://ko-fi.com/ivobarbosa

Estado (02/12/2026): aplicado aos 4 mostradores, todos compilados sem erros (fenix7pro e fenix7pronowifi)
e vistos no simulador com as 4 letras da hora.

## Ficheiros
- `FaceCommon.mc` → copiar para `source/` de cada mostrador (igual em todos; ao alterar, voltar a copiar para os 4):
  opções (`FaceOptions`), menu no relógio (`FaceSettingsMenu`/`FaceSettingsDelegate`), dados e ícones (`FaceData`),
  arcos laterais (`FaceArc.draw`), letra da hora (`FaceHourFont.get`, `drawTime`, `hourText`).
- `gen_definicoes.ps1` (Windows) / `gen_definicoes.py` (Linux) – lê `definicoes.txt` do mostrador e gera
  `resources/properties|settings|strings/*.xml` e `source/FaceConfig.mc`.
- `gen_letras.ps1` (Windows) / `gen_letras.py` (Linux, precisa das fontes Anton/Roboto) – gera as letras da hora
  `resources/fonts/hora_lcd|hora_cond|hora_ital` + `fonts.xml` com a altura pedida.
  A versão Windows desenha os segmentos LCD e redimensiona Condensada/Itálico a partir de `letras_base/`.

## Uso (na pasta `Projeto` do mostrador)
```
powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_letras.ps1 -Altura 52
powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_definicoes.ps1
```
Alturas usadas: Solar 52, Brasa 52, Aurora 61, Cume 51.

`definicoes.txt`: 1.ª linha = nome da app; depois `Chave|Título|tipo|omissão`
(tipo: `letra`, `cor`, `dado`, `arco`; o texto entre parênteses no título só aparece na app do telemóvel).

No App: `getSettingsView() { return [new FaceSettingsMenu(), new FaceSettingsDelegate()]; }` e
`onSettingsChanged() { WatchUi.requestUpdate(); }`.

A Cumeada tem ficheiros próprios (CumeadaOptions/CumeadaSettings) e serviu de referência.
