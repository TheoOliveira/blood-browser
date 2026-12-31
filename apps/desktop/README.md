# Seiva, por dentro

Notas para quem vai mexer no código. A apresentação, a instalação e os atalhos estão no [README da raiz](../../README.md).

## Compilar

Instale antes os pacotes, o motor e o compilador, como no README da raiz.

```sh
./build.sh deps       # uma vez: baixa o wgpu-native fixado para /usr/local
./build.sh            # compila out/seiva
./build.sh test       # roda os testes
./build.sh install    # compila e instala em ~/.local (ou em --prefix DIR)
```

Na primeira vez, `build.sh` baixa em `pkg/` os pacotes `ui`, `image`, `abi`, `pty`, `vt` e `verify` do Blood, no mesmo commit do compilador, e aplica quatro remendos. `buttons.patch` faz a janela receber os botões direito e do meio do mouse, que o `ui` ignora, e o F11, que o `ui` guarda para si. `terminal.patch` traduz o terminal e lhe tira a parte que fala com servidores; também acerta detalhes das imagens (as do Chafa, e o `clear`). `letters.patch` busca em outras fontes do sistema as letras que faltam na da janela, e desenha os emojis em cores, no Linux. `parts.patch` troca só um pedaço de uma imagem que já está na placa de vídeo, também no Linux. `pkg/` não vai para o git.

## Pacotes

O fluxo **Pacotes do Seiva** (`.github/workflows/seiva.yml`) compila tudo e faz os pacotes. Pelo botão Run workflow, na aba
Actions, eles ficam na página da execução e nada é publicado.

Para lançar uma versão, mude o número em `VERSION` e em `app/news.blood` no próprio PR. Quando ele chega à `main`, o fluxo cria a tag (`v0.2.0`) e
publica os pacotes em [Releases](https://github.com/TheoOliveira/blood-browser/releases). O último número sobe em correções; o do meio, em
novidades.

Aqui, para Linux x86-64 (precisa de `squashfs-tools` e `binutils`, além do que está acima):

```sh
root=$(pack/sysroot.sh x64 /tmp/sysroot)       # as bibliotecas do Ubuntu 22.04
SEIVA_SYSROOT=$root ./build.sh
(cd ../.. && BLOOD_SYSROOT=$root GLIBC_CLANG=clang-19 BLOOD_CC=$PWD/packaging/glibc/clang ./install.sh build --prefix /tmp/motor)
pack/linux.sh x64 $(cat VERSION) /tmp/motor/bin/blood-browser out/seiva "$root" /tmp/pacotes
pack/abre.sh /tmp/pacotes/*.AppImage /tmp/foto.png    # abre em uma tela de mentira e confere
```

Os programas são ligados contra o Ubuntu 22.04 (`pack/clang`), e abrem dele em diante. Vão junto o motor, o `wgpu-native`, o
`xkbcommon` e o `xcb-randr`; as outras bibliotecas são as do sistema. `pack/macos.sh` faz o `.dmg`, só em um Mac.

## Variáveis

| | |
| --- | --- |
| `SEIVA_ENGINE` | caminho do motor. Senão: `blood-browser` ao lado do programa, ou no `PATH` |
| `SEIVA_SOLTO` | com `1`, o motor roda sem isolamento, para descobrir se um problema vem dele |
| `SEIVA_DATA` | pasta de dados. Senão: `$XDG_DATA_HOME/seiva`, ou `~/.local/share/seiva` |

Para testar sem tocar na sua sessão:

```sh
SEIVA_DATA=$(mktemp -d) out/seiva exemplo.com
```

## Onde está o quê

| Arquivo em `app/` | |
| --- | --- |
| `main.blood` | abre a janela, inicia o motor e espera os dois. Com `player.blood` e `shell.blood`, é o único que toca o sistema |
| `model.blood` | o estado: abas, espaços, histórico, barra de comando. Sem E/S |
| `view.blood` | desenha o estado |
| `input.blood` | atalhos, e teclado e mouse levados à página |
| `drag.blood` | arrastar abas |
| `folders.blood` | as pastas de abas fixadas |
| `settings.blood` | a tela de ajustes |
| `keys.blood` | os atalhos, e como trocá-los |
| `cert.blood` | a conexão e o certificado do site, para mostrar |
| `permits.blood` | o que cada site pode: localização e notificações |
| `marks.blood` | favoritos importados |
| `past.blood` | o histórico importado |
| `sqlite.blood` | leitura de tabelas SQLite, só o bastante para o histórico |
| `vault.blood`, `keeper.blood` | senhas no cofre do sistema: o que se pede, e a conversa com o `secret-tool` |
| `page.blood` | o que se pede à página: busca, zoom, PDF, menus |
| `shield.blood` | o bloqueio de anúncios e rastreadores |
| `lists.blood` | a leitura das listas EasyList e EasyPrivacy, e o que elas recusam |
| `video.blood` | os vídeos da página: o que ela pede e onde aparecem ([estudo](docs/video.md)) |
| `mse.blood` | os vídeos que a página monta por JavaScript (MSE) |
| `player.blood` | os processos `ffprobe` e `ffmpeg` por trás dos vídeos |
| `pull.blood` | busca os vídeos pelo motor, porque esses processos não têm rede |
| `frames.blood` | os `<iframe>` de uma página, e a página em tela cheia |
| `voice.c` | o som dos vídeos, no compasso da imagem |
| `cage.blood`, `cage.c` | o isolamento desses processos, do motor e de cada página |
| `sites.blood` | a troca de processo quando a aba vai para outro site |
| `news.blood` | o aviso de versão nova: uma consulta por dia ao GitHub, que se desliga em Ajustes |
| `disk.blood` | as páginas do seu disco, que a janela lê para o motor |
| `terminal.blood` | as abas de terminal: a tela de cada shell e o que se faz nela |
| `shell.blood` | os shells por trás dos terminais |
| `engine.blood` | o protocolo DevTools |
| `store.blood` | a sessão em disco |
| `seiva_tests.blood` | os testes |

## Como as partes conversam

- O motor roda como `blood-browser --remote-debugging-pipe`: comandos entram por um pipe, respostas voltam por um FIFO na pasta de dados. Nenhuma porta é aberta.
- No Linux o motor e os processos das páginas rodam isolados (`cage.blood`, com Landlock e seccomp). Leem o sistema e as fontes; gravam só no perfil do motor, em Downloads e na pasta das imagens. Não veem o resto da sua pasta pessoal, `/tmp`, os discos externos, os outros navegadores, nem as abas e o histórico do Seiva; não falam com o D-Bus, o cofre, o X11 ou o som; não recebem suas variáveis de ambiente, fora uma lista curta. A rede é livre, como um navegador precisa. O que há em `/etc` e em Downloads continua ao alcance da leitura. Um arquivo que você escolhe enviar é copiado para o perfil até a janela fechar. Sem Landlock (Linux anterior ao 5.13), o motor roda assim mesmo, e um aviso sai no terminal.
- Cada processo de página serve a um só site e recebe só os cookies e o armazenamento dele (`--isolate-sites`, em `docs/CDP.md`). Quem invadir uma página não acha ali a sua conta nos outros sites. Quando a aba vai para outro site ela troca de processo (`sites.blood`): a página antiga fica à vista até a nova ter o que mostrar, e a lista de voltar e avançar é da janela. No Linux cada processo ainda roda em uma jaula dentro da do motor: não lê o perfil, Downloads, nem a memória dos outros. Nos outros sistemas, ou sem Landlock, falta essa segunda parte, e um processo invadido ainda chega aos cookies pelo disco ou pela memória dos vizinhos.
- O que muda nos sites, por isso: um quadro de outro site dentro da página (um botão de comentários, por exemplo) não recebe a sua conta de lá; uma janela de entrada aberta por um site ("Entrar com…") pede a conta de novo quando fica ligada à página que a abriu, e nela o Seiva não preenche senhas; `history.back()` de um script não volta para outro site, mas o botão da janela volta.
- Páginas do seu disco (`file://`) são lidas pela janela, e não pelo motor (`disk.blood`): a que você abriu e o que está na pasta dela e abaixo, fora o que é escondido. Se ela está solta na sua pasta pessoal, em `/tmp` ou acima, só o que começa com o nome dela, como `Receita_files`. Um link para outra pasta não abre: digite o endereço. Cada arquivo até 64 MB; vídeo não tem esse limite. `window.open` nelas abre uma aba vazia.
- As páginas chegam como imagens (`Page.startScreencast`) e viram texturas. No Linux são pixels sem compressão (`format: "raw"`): os pedaços pequenos vêm na mensagem, e os grandes em arquivos de `seiva-pages-<pid>`, uma pasta só nossa na memória (`XDG_RUNTIME_DIR` ou `/dev/shm`), apagados ao ler. Nos outros sistemas, ou com um motor antigo, são JPEG. No Linux o motor manda só a parte que mudou (`changesOnly`, que o Chrome não tem) e a janela a põe por cima da anterior; páginas com vídeo e um motor sem essa opção mandam a imagem inteira.
- `model`, `view` e `engine` não fazem E/S: mensagens para o motor se juntam em `App.out`, pedidos ao sistema em `App.errands`, e `main` os executa. Por isso os testes rodam sem janela.
- Um segundo `seiva` sobre os mesmos dados entrega seus links ao primeiro, pelo FIFO `links`, e sai.
- O motor obedece às permissões, mas nunca pergunta. `permits.blood` põe em cada página um script que segura o pedido até a janela responder; o script não decide nada, quem decide é a regra dada ao motor (`Browser.setPermission`). Quadros de outros sites não podem pedir.
- Um terminal é uma aba com `Tab.term`. Só `App.add_terminal`, chamada por um gesto na janela, e `session.json` ligam essa marca: não há endereço que leve a um terminal. O motor não sabe que essas abas existem, e `App.tell` não lhe repassa nada do que se faz nelas.
- O que um programa imprime no terminal não toca a área de transferência nem abre nada. Um link só abre com Ctrl e clique, e só se for `http` ou `https`. Colar várias linhas pede confirmação.
- As imagens do terminal (Kitty e Sixel) só chegam pelo que o programa imprime: o pedido do Kitty para ler um arquivo é ignorado. Só as dos terminais à vista ocupam a placa de vídeo.
- Ao fechar um terminal, o shell recebe `SIGHUP`, para guardar o histórico, e tem 1,5 s para sair. Se outro programa está na frente dele, a janela pergunta antes. Isso e a pasta atual vêm de `/proc`, só no Linux.
- A localização vem do GeoClue, pelo programa `where-am-i` (no Ubuntu, pacote `geoclue-2-demo`), e só depois do sim. As notificações saem por `notify-send`.
- Com o navegador fechado, `session.json` pode ser editado à mão.

O ícone é `assets/seiva.svg`; `assets/seiva.png` é o mesmo em 256 px. Depois de mudar um, exporte o outro.
