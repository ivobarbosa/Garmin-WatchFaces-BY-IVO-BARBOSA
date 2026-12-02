# Como compilar um mostrador (.prg) no VS Code

## Antes da primeira vez (só uma vez)
1. Abrir o VS Code.
2. `Ctrl+,` (Definições) → pesquisar **Developer Key Path** → colar:
   `D:\Projectos\claude\Garmin\02-Ferramentas\developer_key`
   (necessário para o simulador; a release automática já usa esta chave sozinha)

## Compilar todos de uma vez (recomendado)
Na raiz da pasta `Garmin\`:
- **`Compilar todos.bat`** (duplo clique) – compila os 5 mostradores para `fenix7pro` e `fenix7pronowifi`
  e mostra, por mostrador e relógio, **OK/FALHOU** e o número de **avisos** e **erros** (objetivo: 0 avisos).
- **`Gerar releases (todos).bat`** – o mesmo e atualiza `Release\<Nome>.prg` de cada mostrador.

Pela linha de comandos (opções):
```
powershell -ExecutionPolicy Bypass -File 02-Ferramentas\compilar-todos.ps1 [-Release] [-Mostradores Cume,Solar] [-Devices fenix7pro]
```
Termina com código 1 se alguma compilação falhar. Script: `02-Ferramentas\compilar-todos.ps1`.

## Gerar a release – com duplo clique (mais simples)
Na pasta do mostrador (ex.: `01-Mostradores\04-Cume\`) fazer **duplo clique em `Gerar release.bat`**.
Abre uma janela, compila para o fēnix 7 Pro Solar e deixa em `Release\` só `<Nome>.prg`.
No fim aparece **OK -> ...** a verde; carregar numa tecla para fechar.
Não é preciso abrir o VS Code.

## Gerar a release – dentro do VS Code
1. **Ficheiro → Abrir Pasta…** → escolher a pasta **Projeto** do mostrador, por exemplo:
   `D:\Projectos\claude\Garmin\01-Mostradores\04-Cume\Projeto`
   (abrir diretamente no Windows, não pela entrada "WSL")
2. Carregar em **`Ctrl+Shift+B`** (ou `Ctrl+Shift+P` → **Tasks: Run Build Task**).
   Compila para o relógio do Ivo: **fēnix 7 Pro Solar com Wi-Fi** (`fenix7pro`).
3. Esperar pela linha verde **OK -> ...\Release\<Nome>.prg** no painel de baixo.

Resultado: na pasta **Release** do mostrador fica **apenas** `<Nome>.prg` (ex.: `Cume.prg`).
Os ficheiros intermédios da compilação são criados numa pasta temporária e apagados no fim;
qualquer ficheiro antigo na Release é removido.
O script está em `02-Ferramentas\gerar-release.ps1`; o atalho em `Projeto\.vscode\tasks.json`.

## Testar no simulador (opcional)
`Ctrl+Shift+P` → **Monkey C: Run** → `fenix7pro`.

## Instalar no relógio
1. Ligar o relógio ao PC com o cabo USB.
2. Explorador → **Este PC** → [nome do relógio] → **Internal Storage** → **GARMIN** → **Apps**
3. Copiar o `.prg` da pasta Release para lá (substituir se já existir).
4. Desligar o cabo, esperar uns segundos.
5. No relógio: manter **UP/MENU** → **Mostrador** → escolher o mostrador.

## Se der erro
- "Nao encontrei o compilador" → abrir o Connect IQ SDK Manager e confirmar que há um SDK ativo ("Use as Active SDK").
- "java" não reconhecido → instalar/reinstalar o Java JDK e reiniciar o PC.
- "developer key" / "private key" → confirmar que `02-Ferramentas\developer_key` existe.
- `Ctrl+Shift+B` não mostra a tarefa → a pasta aberta não é a `Projeto` do mostrador.
- Outro erro → copiar o texto do painel de baixo e enviar ao Claude.

## Alternativa manual (menu da extensão)
`Ctrl+Shift+P` → **Monkey C: Build for Device** → escolher o relógio → escolher uma pasta.
Este método gera muitos ficheiros extra e dá ao .prg o nome da pasta ("Projeto.prg");
por isso o método automático acima é o recomendado.
