<p align="center">
  <img src="apps/desktop/assets/seiva.svg" width="132" alt="Ícone do Seiva: uma gota vermelha e brilhante de seiva">
</p>

<h1 align="center">Seiva</h1>

<p align="center">
  <b>O navegador que corre leve.</b><br>
  Barra lateral, espaços e tela dividida em uma janela escrita do zero.<br>
  Sem Chromium, sem Electron, sem webview.
</p>

<p align="center">
  <a href="https://seiva-navegador.pages.dev">Site</a> ·
  <a href="#plantar">Instalar</a> ·
  <a href="#folhas">O que ele faz</a> ·
  <a href="#atalhos">Atalhos</a> ·
  <a href="#raizes">Como funciona</a> ·
  <a href="#podas">O que ainda falta</a> ·
  <a href="ROADMAP.md">Para onde vai</a>
</p>

<p align="center">
  <a href="apps/desktop/docs/seiva.mp4"><img src="apps/desktop/docs/seiva.webp" width="880" alt="Gravação do Seiva em uso: abrir um site pela barra de comando, dividir a tela, buscar na página, trocar de espaço, esconder a barra lateral e abrir uma aba privada"></a>
</p>
<p align="center"><sub>O programa de verdade, gravado da tela, com páginas que ele já tinha aberto antes. <a href="apps/desktop/docs/seiva.mp4">Ver o vídeo em alta qualidade</a></sub></p>

> **Seiva** é o que corre dentro das plantas: leva o que é preciso até cada folha, sem motor e sem barulho.
> É também o sangue delas, e este navegador é escrito em [Blood](https://blood-lang.org).

<a id="folhas"></a>
## Folhas: o que ele faz

### Uma barra para tudo

<img align="right" width="420" src="apps/desktop/docs/barra.png" alt="A barra de comando listando os comandos">

`Ctrl+T` e comece a escrever. A mesma barra abre endereços, busca na web, acha uma aba que já está aberta e lembra por onde você passou.

Comece com `>` e ela lista os comandos: salvar em PDF, trocar de buscador, limpar cookies, novo espaço.

<br clear="both">

### Cada vida no seu espaço

<img align="right" width="420" src="apps/desktop/docs/espacos.png" alt="Dois espaços do Seiva, um azul e um âmbar">

Trabalho de um lado, estudos do outro. Cada **espaço** tem nome, cor e abas próprias, e `Alt+1` a `Alt+9` pula de um para outro.

Os **favoritos** ficam no alto e valem em todos eles. As abas **fixadas** moram no espaço. As de **hoje** vêm e vão.

<br clear="both">

### Duas páginas, uma janela

<img align="right" width="420" src="apps/desktop/docs/dividida.png" alt="Duas páginas lado a lado">

`Ctrl+\` põe outra página ao lado da atual, para comparar, copiar ou consultar. Um link também vai direto para lá pelo menu do botão direito.

Quer só a página? `Ctrl+S` e a barra lateral some.

<br clear="both">

### Um terminal é uma aba

<img align="right" width="420" src="apps/desktop/docs/terminal.png" alt="Uma página e, ao lado dela, o terminal que a serve">

`Ctrl+Shift+Enter`, ou o `>_` ao lado de "Nova aba", abre um terminal do seu computador, com o seu shell. Ponha-o ao lado da página em que você trabalha, fixe-o no espaço, e na próxima vez ele volta na mesma pasta.

Só você abre um terminal. Nenhuma página ou link consegue abrir, ler ou escrever em um. Se algo ainda roda ali, o Seiva pergunta antes de fechar a aba ou a janela.

<br clear="both">

### Buscar sem brigar com o acento

<img align="right" width="420" src="apps/desktop/docs/busca.png" alt="Busca por arvore encontrando árvore na página">

`Ctrl+F`, digite `arvore` e ele acha **árvore**. O zoom fica guardado por site: aumente uma vez a letra do jornal, e ela continua grande amanhã.

<br clear="both">

### E mais

- **Abas que dormem.** Página escondida e intocada por 30 minutos é descarregada. Ao abrir o navegador, só a aba visível carrega.
- **Abas privadas** em um perfil descartável, que some quando a última delas fecha.
- **Sessão de volta** ao abrir, e um botão que religa o motor se ele cair, sem perder as abas.
- **Downloads** na barra lateral, com progresso e cancelar.
- **Envio de arquivos** em formulários, com a janela de escolha do seu sistema.
- **Senhas no cofre do sistema** (GNOME Keyring, KWallet), pelo `secret-tool` do pacote `libsecret-tools`. Quando
  você entra em um site, o Seiva pergunta se deve guardar a senha; "Nunca aqui" faz com que não pergunte mais nele.
  Depois, `Ctrl+Shift+L` a preenche. "Guardar a senha digitada", no menu do endereço, guarda sem esperar a pergunta. Só em
  sites com HTTPS (ou no seu próprio computador), nunca dentro de molduras de outros sites.
  "Importar senhas de um arquivo CSV", na barra de comandos, traz as que o Chrome, o Firefox e outros exportam.
- **Bloqueio de anúncios e rastreadores** com as listas EasyList e EasyPrivacy, que você pode desligar em um
  site. O Seiva baixa as listas de `easylist.to` (ou do GitHub) com o `curl` ou o `wget` e as renova a cada quatro dias
  enquanto o bloqueio está ligado. Elas impedem pedidos e escondem os espaços
  vazios que os anúncios deixam.
- **Cadeado** quando o site usa HTTPS, **aviso** quando não usa.
- **Permissões por site.** Localização e notificações só com o seu sim. O ícone ao lado do endereço mostra o que cada site pode e deixa mudar.
- **Arrastar abas** para reordenar, fixar, favoritar ou levar a outro espaço. As pastas vão inteiras, com as abas dentro.
- **Pastas** para as abas fixadas: botão direito em uma aba, ou `>` e "nova pasta".
- **Largura da barra** ao seu gosto: arraste a borda dela.
- **Certificado do site** no cadeado do endereço.
- **Favoritos do outro navegador.** `Ctrl+T`, `>importar`, e os do Chrome, do Firefox ou de um arquivo HTML entram na busca. `*` lista só eles.
- **Histórico do outro navegador.** `>importar o histórico` traz as 10.000 páginas mais recentes do Chrome, dos parentes dele e do Firefox para a busca.
- **Botão direito** em páginas, links e abas. Salvar a página em PDF. Abrir em outro navegador quando precisar.

<a id="peso"></a>
## Quanto pesa

| | |
| --- | ---: |
| O programa da janela | menos de **5 MB** |
| O motor que desenha as páginas | **27 MB** |
| A biblioteca gráfica (wgpu) | **10 MB** |
| Processador com a janela parada | **0%** |
| Processador da janela em uma página animada | cerca de **3%** de um núcleo |
| Memória de cada site aberto | **50 a 115 MB** |

Medido em Linux, com placa de vídeo emulada por software. A linha da página animada conta só a janela, sem o motor. Nesse ambiente a janela ocupou por volta de 180 MB de memória, além dos sites; com uma placa de verdade ainda não foi medido.

<a id="plantar"></a>
## Plantar: como instalar

Baixe o pacote do seu sistema em [Releases](https://github.com/TheoOliveira/blood-browser/releases). O motor já vai dentro:

| Sistema | Pacote | |
| --- | --- | --- |
| Linux, x86-64 ou ARM | `Seiva-…AppImage` | um arquivo só: `chmod +x` nele e abra |
| Linux, x86-64 ou ARM | `seiva-…-linux-….tar.gz` | descompacte e rode `bin/seiva`, ou `./instalar.sh` para tê-lo no menu |
| macOS 15 ou mais novo, Apple Silicon | `Seiva-…-macos-arm64.dmg` | experimental, e o macOS barra a primeira abertura: libere em Ajustes do Sistema, Privacidade e Segurança |

No Linux é preciso um driver Vulkan e um sistema do Ubuntu 22.04 ou do Debian 12 para cá. Para Windows ainda não há pacote.

### Compilar

No Ubuntu 24.04, **x86-64**:

```sh
sudo apt-get install clang-19 lld-19 git curl unzip libwayland-dev libxkbcommon-dev \
  libxcb1-dev libxcb-randr0-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libdbus-1-dev

git clone https://github.com/TheoOliveira/blood-browser
cd blood-browser
./install.sh                  # o motor, em ~/.local/bin
./install.sh toolchain        # o compilador do Blood

cd apps/desktop
./build.sh deps               # uma vez: wgpu-native em /usr/local
./build.sh install            # compila, instala em ~/.local e entra no menu de aplicativos
seiva exemplo.com
```

Opcional: `zenity` ou `kdialog`, para escolher arquivos ao enviar formulários; `ffmpeg`, para [vídeos](apps/desktop/docs/video.md) (experimental).

Se `seiva` não for encontrado, ponha `~/.local/bin` no seu `PATH`. Com o Seiva já aberto, chamá-lo de novo com um endereço abre a página na mesma janela.

<a id="atalhos"></a>
## Atalhos

| Abas e barra | |
| --- | --- |
| <kbd>Ctrl</kbd> <kbd>T</kbd> | nova aba |
| <kbd>Ctrl</kbd> <kbd>L</kbd> | editar o endereço |
| <kbd>Ctrl</kbd> <kbd>W</kbd> | fechar a aba (ou o botão do meio sobre ela) |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>T</kbd> | reabrir a última fechada |
| <kbd>Ctrl</kbd> <kbd>Tab</kbd>, <kbd>Ctrl</kbd> <kbd>1</kbd> … <kbd>9</kbd> | trocar de aba |
| <kbd>Ctrl</kbd> <kbd>D</kbd> | fixar a aba no espaço |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>D</kbd> | pôr nos favoritos |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>P</kbd> | nova aba privada |

| Janela | |
| --- | --- |
| <kbd>Ctrl</kbd> <kbd>S</kbd> | mostrar ou esconder a barra lateral |
| <kbd>F11</kbd> | tela cheia |
| <kbd>Ctrl</kbd> <kbd>,</kbd> | ajustes, onde quase todos estes atalhos podem ser trocados |
| <kbd>Ctrl</kbd> <kbd>\\</kbd> | dividir a tela |
| <kbd>Alt</kbd> <kbd>1</kbd> … <kbd>9</kbd> | trocar de espaço |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>N</kbd> | novo espaço |

| Terminal | |
| --- | --- |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>Enter</kbd> | novo terminal |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>C</kbd>, <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>V</kbd> | copiar e colar |
| <kbd>Ctrl</kbd> e clique | abrir o link em uma aba |

Dentro de um terminal, `Ctrl` com uma letra é do shell. Os atalhos da janela com <kbd>T</kbd>, <kbd>W</kbd>, <kbd>L</kbd>, <kbd>S</kbd>, <kbd>D</kbd>, <kbd>F</kbd> e <kbd>\\</kbd> pedem ali também o <kbd>Shift</kbd>: `Ctrl+Shift+W` fecha a aba. Se você trocar um deles, vale a mesma regra.

| Página | |
| --- | --- |
| <kbd>Ctrl</kbd> <kbd>F</kbd> | buscar na página |
| <kbd>Ctrl</kbd> <kbd>+</kbd> <kbd>-</kbd> <kbd>0</kbd>, ou <kbd>Ctrl</kbd> e a roda do mouse | zoom |
| <kbd>Ctrl</kbd> <kbd>P</kbd> | salvar em PDF |
| <kbd>Alt</kbd> <kbd>←</kbd> <kbd>→</kbd>, <kbd>Ctrl</kbd> <kbd>[</kbd> <kbd>]</kbd> | voltar e avançar |
| <kbd>Ctrl</kbd> <kbd>R</kbd>, <kbd>F5</kbd> | recarregar |
| <kbd>Esc</kbd> | parar de carregar, ou fechar o que estiver aberto |
| <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>C</kbd> | copiar o endereço |
| <kbd>Ctrl</kbd> e clique, ou o botão do meio | abrir o link atrás |

<a id="podas"></a>
## Podas: o que ele ainda não faz

O Seiva é jovem. Melhor saber antes de instalar:

- **Não use para banco**, nem para páginas em que você não confia. O motor e a criptografia dele nunca passaram por uma auditoria de segurança.
- **Vídeo é experimental** e precisa do `ffmpeg`. [O que toca e o que não toca](apps/desktop/docs/video.md).
- **Aplicativos web pesados ficam lentos**, e alguns sites aparecem errados.
- **Sites que verificam robôs** podem barrar o Seiva.
- **Não há extensões.** As senhas ficam no cofre do sistema, sem uma tela própria para ver e editar.
- **Só foi testado em Linux com X11.** Wayland, macOS e Windows ainda não.

O que vem pela frente, e em que ordem, está no [ROADMAP](ROADMAP.md). O que o motor suporta, em detalhe, está em [docs/SUPPORT.md](docs/SUPPORT.md) (em inglês).

<a id="raizes"></a>
## Raízes: como funciona

```
     você
      │  teclado e mouse
      ▼
┌───────────┐   comandos, por um pipe   ┌───────────────┐
│   seiva   │ ────────────────────────▶ │ blood-browser │ ──▶ um processo por página
│  a janela │ ◀──────────────────────── │    o motor    │
└───────────┘    a página, em imagens   └───────────────┘
```

São dois programas. O **motor** busca, interpreta e desenha as páginas. A **janela** cuida de tudo o que você toca: abas, espaços, atalhos, sessão. Eles conversam pelo protocolo DevTools em um pipe, sem abrir porta de rede. A única porta que a janela abre, só neste computador e com senha, leva os vídeos ao `ffmpeg`, que não tem rede própria. A interface é desenhada na placa de vídeo pelo pacote `ui` do Blood, e parada ela não gasta processador.

| Onde | O quê |
| --- | --- |
| [`apps/desktop`](apps/desktop/README.md) | o Seiva: a janela, os testes e como mexer nela |
| [`apps/desktop/docs/testar-com-agente.md`](apps/desktop/docs/testar-com-agente.md) | quer ajudar? Entregue este guia ao seu agente de código: ele testa o Seiva e escreve um report |
| [`pkg`](docs/ARCHITECTURE.md) | o motor |
| [`docs/ENGINE.md`](docs/ENGINE.md) | o motor sozinho, na linha de comando: raspagem, automação, capturas |

## De onde veio

O Seiva é um **fork independente** do [Blood Browser](https://github.com/context-dot-dev/blood-browser), criado pela Context.dev e colaboradores. O motor que desenha cada página é trabalho deles, e sem ele o Seiva não existiria. A janela é nossa. Os dois projetos não têm vínculo: a Context.dev não participa do Seiva nem o endossa, e os problemas daqui devem ser relatados aqui.

A ideia da barra lateral com espaços vem do [Arc](https://arc.net), com o qual também não há vínculo. A linguagem e o pacote de interface são do [Blood](https://github.com/anomalyco/blood).

Licença [MIT](LICENSE), a mesma do original. Fontes e outros arquivos de terceiros seguem [os próprios termos](THIRD-PARTY.md).
