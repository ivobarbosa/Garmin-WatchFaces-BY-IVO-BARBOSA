# Mostradores Connect IQ para relógios Garmin

[English](README.md) · **Português**

Mostradores (watch faces) originais escritos em **Monkey C** com o Connect IQ SDK.
Relógios suportados de momento: **fēnix 7 Pro** (Solar/Sapphire, com e sem Wi-Fi – 47 mm, 260×260 MIP).
Outros modelos poderão ser acrescentados. Todos são personalizáveis no relógio e na app Connect IQ:
letra da hora (Segmentos LCD, Garmin, Condensada, Itálico), cores das horas, dos minutos e de destaque,
e o dado mostrado em cada posição, arco ou anel.

| Solar | Brasa | Aurora | Cume | Cumeada |
|:-:|:-:|:-:|:-:|:-:|
| ![Solar](01-WatchFaces/01-Solar/Design/simulator.png) | ![Brasa](01-WatchFaces/02-Brasa/Design/simulator.png) | ![Aurora](01-WatchFaces/03-Aurora/Design/simulator.png) | ![Cume](01-WatchFaces/04-Cume/Design/simulator.png) | ![Cumeada](01-WatchFaces/05-Cumeada/Design/simulator.png) |
| simples, foco solar | tons quentes, anel de marcas | horas empilhadas + barras | outdoor, perfil de elevação | LCD + grelha de dados |

Capturas do simulador do Connect IQ com as opções por omissão.

## Organização
```
01-WatchFaces\<NN-Nome>\
    Build release.bat    duplo clique: gera Release\<Nome>.prg
    Project\             código-fonte (abrir no VS Code com a extensão Monkey C)
    Release\             <Nome>.prg pronto a instalar
    Design\              proposta e captura do simulador
    Store\               textos e imagens para a loja Connect IQ
02-Tools\
    build-all.ps1        compila todos (fenix7pro e fenix7pronowifi), mostra erros e avisos
    build-release.ps1    release de um mostrador
    build-store.ps1      exporta os pacotes da loja Connect IQ (.iq) para Store\
    build-manuals.ps1    gera os manuais de instalação (PDF) a partir de 03-Manuals\source
    common\              código comum da personalização e geradores (letras da hora, definições)
03-Manuals\              BUILDING.md, manuais de instalação (PDF, EN e PT) e as fontes HTML
Build all.bat / Build releases (all).bat / Build store packages (all).bat    atalhos de duplo clique
```

## Compilar
Requisitos: Java JDK, Connect IQ SDK Manager (SDK ativo + dispositivos fēnix 7 Pro) e uma chave de
programador própria em `02-Tools\developer_key` (não incluída no repositório).

- Duplo clique em `Build all.bat` (verificar) ou `Build releases (all).bat` (atualizar `Release\`).
- Ou: `powershell -ExecutionPolicy Bypass -File 02-Tools\build-all.ps1 [-Release] [-Faces Cume]`

Detalhes (em inglês): [03-Manuals/BUILDING.md](03-Manuals/BUILDING.md).

## Instalar
📄 **Manual de instalação (PDF):** [Português](03-Manuals/Installation-Guide-PT.pdf) · [English](03-Manuals/Installation-Guide-EN.pdf)

Em resumo: ligar o relógio por USB e copiar o `.prg` de `Release\` para `GARMIN\APPS\`.
No relógio: manter UP/MENU → Mostrador → escolher. Para personalizar: … → Personalizar.

## Autor
Ivo Barbosa · Gostas dos mostradores? [Oferece-me um café](https://ko-fi.com/ivobarbosa) ☕

## Licença
[CC BY-NC 4.0](LICENSE.md): uso, alteração e partilha livres com atribuição, **sem fins comerciais**
(não é permitido vender estes mostradores nem versões alteradas). Para uso comercial, contactar o autor.

Tipos de letra usados nas imagens e letras da hora: Roboto e Anton (SIL Open Font License 1.1).
Garmin, fēnix e Connect IQ são marcas da Garmin Ltd.; este projeto não é afiliado à Garmin.
