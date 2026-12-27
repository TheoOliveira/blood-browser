# Blood Desktop

Um navegador de janela, leve, no estilo do Arc, escrito em [Blood](https://github.com/anomalyco/blood).
Sem Chromium, Electron ou webview: a interface usa o pacote `ui` do Blood (GPU, via wgpu) e as
páginas são desenhadas pelo motor deste repositório, o `blood-browser`.

![Duas páginas lado a lado](docs/split.png)

![A barra de comando](docs/bar.png)

## Rodar (Linux x86-64)

```sh
sudo apt-get install clang-19 lld-19 git curl unzip libwayland-dev libxkbcommon-dev \
  libxcb1-dev libxcb-randr0-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libdbus-1-dev

./install.sh                  # na raiz: o motor, em ~/.local/bin
./install.sh toolchain        # na raiz: o compilador
cd apps/desktop
./build.sh deps               # uma vez: wgpu-native em /usr/local
./build.sh install            # compila e instala em ~/.local
blood-desktop exemplo.com
```

É preciso um driver Vulkan. Para testar sem instalar: `./build.sh && out/blood-desktop`.

## O que tem

- **Barra lateral** que some com `Ctrl+S`: favoritos (em todos os espaços), abas fixadas e abas de hoje
- **Espaços**, cada um com nome, cor e abas próprias. Clique no nome para renomear e na bolinha para trocar a cor
- **Barra de comando** (`Ctrl+T`, `Ctrl+L`): endereço, busca, abas abertas e histórico
- **Tela dividida** (`Ctrl+\`)
- **Abas que dormem**: uma página escondida e intocada por 30 minutos é descarregada; ao abrir o navegador, só a aba visível carrega
- Sessão restaurada, downloads em `~/Downloads`, popups como abas, `alert`/`confirm`/`prompt`

| Atalho | |
| --- | --- |
| `Ctrl+T` / `Ctrl+W` / `Ctrl+Shift+T` | nova aba / fechar / reabrir |
| `Ctrl+L` / `Ctrl+Shift+C` | editar / copiar o endereço |
| `Ctrl+Tab`, `Ctrl+1`…`9` | trocar de aba |
| `Ctrl+D` / `Ctrl+Shift+D` | fixar / favoritar |
| `Ctrl+Shift+N`, `Alt+1`…`9` | novo espaço / trocar de espaço |
| `Ctrl+\` | dividir a tela |
| `Alt+←` `→`, `Ctrl+[` `]` | voltar / avançar |
| `Ctrl+R`, `F5`, `Esc` | recarregar / parar |

## O que ainda não tem

- **Áudio e vídeo** não tocam, aplicativos web pesados ficam lentos e nem todo site aparece certo: são [limites do motor](../../docs/SUPPORT.md)
- O motor **não passou por auditoria de segurança**. Não use para banco nem para páginas em que você não confia
- Sem menu do botão direito, extensões, gerenciador de senhas, busca na página, zoom ou ícones dos sites (uma letra colorida fica no lugar)
- Uma janela por perfil. Só foi testado em Linux com X11; Wayland, macOS e Windows não foram

## Como funciona

`main.blood` abre a janela, inicia `blood-browser --remote-debugging-pipe` e espera os dois, sem
gastar CPU parado. `engine.blood` fala o protocolo DevTools por esse pipe (nenhuma porta é aberta)
e recebe as páginas como imagens (`Page.startScreencast`). `model.blood` é o estado, sem E/S;
`view.blood` o desenha; `input.blood` leva teclado e mouse à página; `store.blood` guarda a sessão.
Nada do motor foi alterado, então o fork continua fácil de atualizar.

- `BLOOD_BROWSER`: caminho do motor (senão, ao lado do programa ou no `PATH`)
- `BLOOD_DESKTOP_DATA`: dados (senão, `~/.local/share/blood-desktop`)
- O buscador é o campo `search` de `session.json`; edite com o navegador fechado

`./build.sh test` roda os testes.
