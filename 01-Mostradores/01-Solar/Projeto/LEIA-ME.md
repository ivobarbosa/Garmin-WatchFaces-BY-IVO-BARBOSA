# Solar Face – mostrador para fēnix 7 Pro Solar (47 mm)

**Autor:** Ivo Barbosa  
**Apoiar (oferece-me um café):** https://ko-fi.com/ivobarbosa

## O que mostra
- Topo: intensidade solar atual (%)
- Data (no idioma do relógio)
- Hora (respeita 12h/24h do relógio)
- Frequência cardíaca (vermelho) e Body Battery (azul)
- Passos
- Arco esquerdo = bateria (verde/amarelo/vermelho), arco direito = progresso de passos (laranja quando atinges o objetivo)

## Personalização
No relógio: manter UP/MENU → Mostrador → Solar Face → Personalizar (ou na app Connect IQ do telemóvel).
Letra da hora (Segmentos LCD, Garmin, Condensada, Itálico), cor das horas, dos minutos e de destaque, e o dado do topo, esquerda, direita, baixo e de cada arco.
- `definicoes.txt` – lista de opções e valores por omissão; depois de o alterar, na pasta Projeto:
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_definicoes.ps1`
- `resources/fonts/` – letras da hora, geradas com `gen_letras.ps1 -Altura 52` (mesma pasta)
- `source/FaceCommon.mc` – código comum (cópia de `02-Ferramentas\comum`)

## Preparar o PC (só uma vez)
1. Instalar o Java JDK (ex.: Temurin 17).
2. Descarregar o **Connect IQ SDK Manager**: https://developer.garmin.com/connect-iq/sdk/
   - Entrar com a conta Garmin, instalar o SDK mais recente
   - No separador *Devices*, descarregar **fēnix 7 Pro** e **fēnix 7 Pro – Solar Edition (no Wi-Fi)**
3. Instalar o VS Code + extensão **Monkey C** (Garmin).
4. No VS Code: `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key** (guarda o ficheiro .der num sítio seguro).

## Testar no simulador
1. Abrir a pasta `01-Solar` no VS Code.
2. `F5` (ou *Run → Run Without Debugging*) e escolher **fenix7pro**.
3. No simulador: *Simulation → Activity Data* para simular passos/FC.

## Instalar no relógio
1. `Ctrl+Shift+P` → **Monkey C: Build for Device** → escolher o teu modelo:
   - Solar *com* Wi-Fi / Sapphire → `fenix7pro`
   - Solar Edition *sem* Wi-Fi → `fenix7pronowifi`
2. Ligar o relógio por USB e copiar o `.prg` gerado para `GARMIN\APPS\`.
3. Desligar o cabo; no relógio: manter *Up/Menu* → Mostrador → escolher **Solar Face**.
