# Aurora – mostrador para fēnix 7 Pro Solar (47 mm)

**Autor:** Ivo Barbosa  
**Apoiar (oferece-me um café):** https://ko-fi.com/ivobarbosa

## O que mostra
- Anel de 60 marcas: acende (ciano/lima) com o progresso dos passos
- Data em português (ex.: SEXTA · 27 NOV)
- Horas (branco metálico) por cima dos minutos (gradiente ciano→lima), em itálico grosso
- Segundos quando levantas o pulso
- Coluna à direita: passos, frequência cardíaca e bateria, cada um com barra em gradiente
- Intensidade solar em baixo

## Personalização
No relógio: manter UP/MENU → Mostrador → Aurora → Personalizar (ou na app Connect IQ do telemóvel).
Letra da hora (Segmentos LCD, Garmin, Condensada, Itálico), cor das horas, dos minutos e de destaque, e os dados das 3 linhas e do anel de marcas.
- `definicoes.txt` – lista de opções e valores por omissão; depois de o alterar, na pasta Projeto:
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_definicoes.ps1`
- `resources/fonts/` – letras da hora, geradas com `gen_letras.ps1 -Altura 61` (mesma pasta)
- `source/FaceCommon.mc` – código comum (cópia de `02-Ferramentas\comum`)

## Como está feito
- `resources/drawables/` – fundo (marcas apagadas, linha, sol) é uma imagem pré-desenhada; hora, dados e barras são desenhados no código
- `resources/fonts/` – tipos de letra próprios da hora (ver Personalização; Roboto e Anton, licença OFL)
- `gen.py` – script que gera essas imagens/fontes (para mudar cores ou posições)
- `source/AuroraView.mc` – desenha só o que muda

## Preparar o PC (só uma vez)
1. Instalar o Java JDK (ex.: Temurin 17).
2. Connect IQ SDK Manager: https://developer.garmin.com/connect-iq/sdk/
   - instalar o SDK mais recente e, em *Devices*, o **fēnix 7 Pro** e o **fēnix 7 Pro – Solar Edition (no Wi-Fi)**
3. VS Code + extensão **Monkey C**; `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key**.

## Testar e instalar
1. Abrir a pasta `03-Aurora` no VS Code → `F5` → escolher `fenix7pro`.
2. Para o relógio: `Ctrl+Shift+P` → **Monkey C: Build for Device**
   - Solar com Wi-Fi / Sapphire → `fenix7pro`
   - Solar Edition sem Wi-Fi → `fenix7pronowifi`
3. Copiar o `.prg` para `GARMIN\APPS\` com o relógio ligado por USB.
