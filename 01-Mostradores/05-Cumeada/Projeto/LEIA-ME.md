# Cumeada – mostrador para Garmin fēnix 7 Pro Solar (47 mm)

**Autor:** Ivo Barbosa  
**Apoiar (oferece-me um café):** https://ko-fi.com/ivobarbosa

## Personalizar (no relógio)
Manter **UP/MENU** → **Mostrador** → escolher **Cumeada** → **Personalizar** (ou "Definições").
- **Letra da hora**: Segmentos (LCD), Garmin (letra do relógio), Condensada, Itálico
- **Cor das horas**, **Cor dos minutos**, **Cor de destaque** (dois pontos, linha, segundos, dia atual,
  arco esquerdo, linha da elevação) – 9 cores da paleta do ecrã
- **Posição 1 a 4** (grelha 2×2): Passos, Frequência cardíaca, Body Battery, Calorias, Stress, Altitude,
  Bateria, Andares, Minutos de intensidade, Distância, Notificações, Intensidade solar, Nenhum
- **Arco esquerdo / direito**: Bateria, Objetivo de passos, Body Battery, Stress, Andares,
  Minutos de intensidade, Intensidade solar, Nenhum
As mesmas opções aparecem na app Connect IQ do telemóvel quando instalado pela loja.

## O que mostra
- Dias da semana (S T Q Q S S D) com o dia atual destacado; data
- Hora em segmentos LCD; segundos com o pulso levantado
- Arcos e grelha com os dados escolhidos (barras quando o dado tem objetivo/percentagem)
- Perfil de elevação das últimas 4 h + altitude
- Estado: Bluetooth (azul = ligado), notificações, bateria

## Ficheiros
- `source/CumeadaView.mc` – desenho; `CumeadaOptions.mc` – listas de opções; `CumeadaSettings.mc` – menu
- `source/CumeadaLayout.mc` – posições e polígonos dos dígitos (gerado por `gen.py`)
- `resources/` – fundo e letras da hora (`gen.py`), definições e textos (`gen_definicoes.py`)

## Compilar e instalar
Duplo clique em `..\Gerar release.bat` → fica `..\Release\Cumeada.prg` → copiar para GARMIN\Apps no relógio.
