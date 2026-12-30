# Mostradores Connect IQ para relógios Garmin

[English](README.md) · **Português**

Mostradores (watch faces) originais escritos em **Monkey C** com o Connect IQ SDK.
Todos se adaptam aos ecrãs redondos MIP (memory-in-pixel) dos relógios fēnix, tactix e Enduro indicados abaixo,
e são personalizáveis no relógio e na app Connect IQ:
letra da hora (Segmentos LCD, Sistema, Condensada, Itálico; o Basalto tem também Oxanium), cores das horas, dos minutos e de destaque,
e o dado mostrado em cada posição, arco ou anel. A Consoada, o mostrador de Natal, tem definições próprias (estilo, cor de fundo, contagem).

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](01-WatchFaces/01-Solar/Design/simulator.png) | ![Brasa](01-WatchFaces/02-Brasa/Design/simulator.png) | ![Aurora](01-WatchFaces/03-Aurora/Design/simulator.png) | ![Cume](01-WatchFaces/04-Cume/Design/simulator.png) | ![Cumeada](01-WatchFaces/05-Cumeada/Design/simulator.png) |
| simples, foco solar | tons quentes, anel de marcas | horas empilhadas + barras | outdoor, perfil de elevação | LCD + grelha de dados |

| Meridiano | Farol | Horizonte | Serra | Basalto |
|:-:|:-:|:-:|:-:|:-:|
| ![Meridiano](01-WatchFaces/06-Meridiano/Design/simulator.png) | ![Farol](01-WatchFaces/07-Farol/Design/simulator.png) | ![Horizonte](01-WatchFaces/08-Horizonte/Design/simulator.png) | ![Serra](01-WatchFaces/09-Serra/Design/simulator.png) | ![Basalto](01-WatchFaces/10-Basalto/Design/simulator.png) |
| anel de 24 h dia/noite | hora forte em duas cores | disco azul, anel cardíaco | bandas laterais, escala de 24 h | hexágono, seis setores de dados |

**Consoada**, o mostrador de Natal: sete estilos ilustrados, ou um diferente em cada dia, e a contagem para o Natal.

| Pai Natal | Gorro na hora | Noite de Natal | Pai Natal a acenar |
|:-:|:-:|:-:|:-:|
| ![Pai Natal](01-WatchFaces/11-Consoada/Design/styles/1-santa.png) | ![Gorro na hora](01-WatchFaces/11-Consoada/Design/styles/2-hat.png) | ![Noite de Natal](01-WatchFaces/11-Consoada/Design/styles/3-christmas-night.png) | ![Pai Natal a acenar](01-WatchFaces/11-Consoada/Design/styles/4-waving-santa.png) |

| Analógico | Rena | Trenó |
|:-:|:-:|:-:|
| ![Analógico](01-WatchFaces/11-Consoada/Design/styles/5-analogue.png) | ![Rena](01-WatchFaces/11-Consoada/Design/styles/6-reindeer.png) | ![Trenó](01-WatchFaces/11-Consoada/Design/styles/7-sleigh.png) |

Capturas do simulador do Connect IQ com as opções por omissão (Consoada: uma por estilo, com valores de exemplo).

## Relógios suportados
| Ecrã | Relógios | Pasta em `Release\` |
|---|---|---|
| 240×240 | fēnix 7S | `fenix7s` |
| | fēnix 7S Pro | `fenix7spro` |
| 260×260 | fēnix 7 | `fenix7` |
| | fēnix 7 Pro | `fenix7pro` |
| | fēnix 7 Pro – Solar Edition (sem Wi-Fi) | `fenix7pronowifi` |
| | fēnix 8 Solar 47 mm | `fenix8solar47mm` |
| | fēnix 9 Pro Solar 47 mm | `fenix9prosolar47mm` |
| 280×280 | fēnix 7X / tactix 7 / Enduro 2 | `fenix7x` |
| | fēnix 7X Pro | `fenix7xpro` |
| | fēnix 7X Pro – Solar Edition (sem Wi-Fi) | `fenix7xpronowifi` |
| | fēnix 8 Solar 51 mm / tactix 8 Solar 51 mm | `fenix8solar51mm` |
| | fēnix 9 Pro Solar 51 mm | `fenix9prosolar51mm` |
| | Enduro 3 | `enduro3` |

O **Farol**, o **Cumeada** e o **Serra** (a partir da 1.2.0), o **Meridiano** (a partir da 1.2.0), o **Aurora** e o **Brasa** (a partir da 1.2.2), o **Cume** e o **Horizonte** (a partir da 1.2.0), o **Basalto** (a partir da 1.1.0) e o **Solar** (a partir da 1.3.0) funcionam também em:

| Relógios | Pasta em `Release\` |
|---|---|
| Instinct 2 / 2S / 2X (Brasa a partir da 1.2.4) | `instinct2`, `instinct2s`, `instinct2x` |
| Instinct 3 Solar 45 e 50 mm (Brasa a partir da 1.2.4) | `instinct3solar45mm` |
| Instinct E 40 / 45 mm (Brasa a partir da 1.2.4) | `instincte40mm`, `instincte45mm` |
| Instinct 3 AMOLED 45 / 50 mm | `instinct3amoled45mm`, `instinct3amoled50mm` |
| epix (Gen 2) | `epix2` |
| epix Pro (Gen 2) 42 / 47 / 51 mm | `epix2pro42mm`, `epix2pro47mm`, `epix2pro51mm` |
| Forerunner 165 / 165 Music (Farol a partir da 1.2.1) | `fr165`, `fr165m` |
| fēnix 6 Pro / 6S Pro / 6X Pro, também Solar e Sapphire (Cumeada e Serra a partir da 1.2.1, Farol a partir da 1.2.2) | `fenix6pro`, `fenix6spro`, `fenix6xpro` |

O Consoada não suporta os modelos Instinct, AMOLED nem fēnix 6. O fēnix 8 AMOLED e os outros Forerunner não são suportados.

## Organização
```
01-WatchFaces\<NN-Nome>\
    Build release.bat    duplo clique: gera Release\<dispositivo>\<Nome>.prg para todos os relógios suportados
    Project\             código-fonte (abrir no VS Code com a extensão Monkey C)
    Release\<dispositivo>\  <Nome>.prg pronto a instalar, uma pasta por modelo (ex.: Release\fenix7pro\)
    Design\              imagens para este README e os manuais (captura do simulador, proposta, estilos)
    Store\               tudo o que vai para a loja Connect IQ: .iq, textos, ícone, hero e imagens do ecrã
02-Tools\
    build-all.ps1        compila todos para todos os relógios suportados, mostra erros e avisos
    build-release.ps1    release de um mostrador (todos os relógios, ou -Device a,b)
    build-store.ps1      exporta os pacotes da loja Connect IQ (.iq) para Store\
    upload-store.ps1     preenche o formulário de envio da loja Connect IQ e pergunta antes de cada Submit (precisa de Node.js + Chrome)
    build-manuals.ps1    gera os manuais de instalação (PDF) a partir de 03-Manuals\source
    common\              código comum da personalização e geradores (letras da hora, definições)
03-Manuals\              BUILDING.md, manuais de instalação (PDF, EN e PT) e as fontes HTML
Build all.bat / Build releases (all).bat / Build store packages (all).bat    atalhos de duplo clique
```

## Compilar
Requisitos: Java JDK, Connect IQ SDK Manager (SDK ativo + os dispositivos da tabela acima) e uma chave de
programador própria em `02-Tools\developer_key` (não incluída no repositório).

- Duplo clique em `Build all.bat` (verificar) ou `Build releases (all).bat` (atualizar `Release\<dispositivo>\`).
- Ou: `powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume] [-Devices fenix7pro,enduro3]`

Detalhes (em inglês): [03-Manuals/BUILDING.md](03-Manuals/BUILDING.md).

## Instalar
📄 **Manual de instalação (PDF):** [Português](03-Manuals/Installation-Guide-PT.pdf) · [English](03-Manuals/Installation-Guide-EN.pdf)

Em resumo: na pasta `Release\` do mostrador escolher a pasta do modelo do relógio (ver a tabela acima),
ligar o relógio por USB e copiar o `.prg` dessa pasta para `GARMIN\APPS\`.
Cada `.prg` só funciona no modelo para o qual foi compilado.
No relógio: manter UP/MENU → Mostrador → escolher. Para personalizar: … → Personalizar.

## Autor
Ivo Barbosa · Gostas dos mostradores? [Oferece-me um café](https://ko-fi.com/ivobarbosa) ☕

## Licença
[CC BY-NC 4.0](LICENSE.md): uso, alteração e partilha livres com atribuição, **sem fins comerciais**
(não é permitido vender estes mostradores nem versões alteradas). Para uso comercial, contactar o autor.

Tipos de letra usados nas imagens e letras da hora: Roboto, Anton e Oxanium (SIL Open Font License 1.1).
Garmin, fēnix e Connect IQ são marcas da Garmin Ltd.; este projeto não é afiliado à Garmin.
