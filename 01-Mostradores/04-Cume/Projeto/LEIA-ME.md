# Cume – mostrador outdoor para fēnix 7 Pro Solar (47 mm)

**Autor:** Ivo Barbosa  
**Apoiar (oferece-me um café):** https://ko-fi.com/ivobarbosa

## O que mostra
- Topo: nascer e pôr do sol (precisa de uma localização recente: GPS ou meteorologia do telemóvel)
- Data em português; hora grande (horas em branco, minutos em laranja); segundos com o pulso levantado
- Esquerda: Body Battery, stress, calorias, andares subidos
- Direita: frequência cardíaca, intensidade solar, notificações
- Arcos: bateria (verde-água, esquerda) e % do objetivo de passos (laranja, direita)
- Em baixo: perfil de elevação das últimas 4 horas, altitude e passos.

## Personalização
No relógio: manter UP/MENU → Mostrador → Cume → Personalizar (ou na app Connect IQ do telemóvel).
Letra da hora (Segmentos LCD, Garmin, Condensada, Itálico), cor das horas, dos minutos e de destaque, e os 4 dados da coluna esquerda, os 2 de baixo e os dados de cada arco.
- `definicoes.txt` – lista de opções e valores por omissão; depois de o alterar, na pasta Projeto:
  `powershell -ExecutionPolicy Bypass -File ..\..\..\02-Ferramentas\comum\gen_definicoes.ps1`
- `resources/fonts/` – letras da hora, geradas com `gen_letras.ps1 -Altura 51` (mesma pasta)
- `source/FaceCommon.mc` – código comum (cópia de `02-Ferramentas\comum`)

## Ficheiros
- `resources/drawables/` – fundo pré-desenhado (marcas, trilhos dos arcos, ícones fixos)
- `resources/fonts/` – letras da hora (Roboto e Anton, licença OFL)
- `gen.py` – gera o fundo e o ícone (precisa de Python + Pillow)
- `source/CumeView.mc` – desenha o que muda

## Compilar e instalar
1. Uma vez: Java JDK, Connect IQ SDK Manager (https://developer.garmin.com/connect-iq/sdk/) com o dispositivo
   **fēnix 7 Pro** (e **fēnix 7 Pro – Solar Edition (no Wi-Fi)**), VS Code + extensão **Monkey C**,
   e `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key**.
2. Abrir a pasta `04-Cume` no VS Code → `F5` → `fenix7pro` para ver no simulador.
3. `Ctrl+Shift+P` → **Monkey C: Build for Device** (`fenix7pro` com Wi-Fi/Sapphire, `fenix7pronowifi` sem Wi-Fi)
   e copiar o `.prg` para `GARMIN\APPS\` com o relógio ligado por USB.
