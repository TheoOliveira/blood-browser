# Vídeo: o que o protótipo mostrou

O Seiva toca `<video>` com arquivo direto (MP4, WebM), HLS e o vídeo que a página monta por JavaScript (MSE, o
formato do YouTube e da maioria dos players grandes), com som, sem mudar uma linha do motor.
O YouTube em si ainda não foi testado: ele recusa a máquina de teste, que fica em um datacenter.

![Um vídeo de teste, com um rótulo da página por cima](video.png)

## Como funciona

1. Um script, posto em cada página pelo DevTools, faz as vezes do player: `play()`, `currentTime`, eventos e os demais.
   Ele avisa a janela por um *binding*. (`app/video.blood`)
2. A janela roda `ffprobe` e `ffmpeg`, do sistema. As imagens chegam por um FIFO e viram textura; o som vai a um
   pequeno tocador, que só recebe amostras cruas e as entrega ao PulseAudio ou PipeWire. (`app/player.blood`, `app/voice.c`)
   Quem lê o vídeo roda isolado. (`app/cage.blood` e `app/cage.c`)
3. O motor pinta o lugar do vídeo de verde puro. A janela torna esse verde transparente e põe o vídeo **por baixo**
   da página. Assim os botões e legendas do site ficam por cima, e rolagem e cortes valem para o vídeo.

No MSE, a página busca o vídeo e o entrega em pedaços. O script os corta em trechos com começo e fim conhecidos, a
janela os guarda, e dois `ffmpeg` sem rede nenhuma os decodificam, um para a imagem e outro para o som. (`app/mse.blood`)

A janela mostra cada quadro na sua hora. O tocador pergunta ao PulseAudio quanto falta para uma amostra ser ouvida e
entra no ponto em que a imagem está, por isso os dois seguem o mesmo relógio.

O motor não precisou mudar porque só pinta a página parada: com o vídeo tocando, ele fica quase ocioso.

## O que funciona

Visto na tela, no Linux com X11 e placa de vídeo emulada, com vídeos de teste servidos na própria máquina:

- MP4 (H.264 e AAC), WebM (VP9), MP4 (AV1) e HLS (`.m3u8`); três ao mesmo tempo
- MSE, em MP4 e WebM, com [hls.js](https://github.com/video-dev/hls.js), dash.js, Shaka Player e video.js, inclusive a troca de qualidade
- Tocar, pausar, saltar, repetir, mudo, `autoplay` sem som, `object-fit`, rolagem
- Elementos da página por cima do vídeo, inclusive meio transparentes
- Controles próprios em `<video controls>`, que o motor não desenha
- Som só depois de um gesto na página, como nos outros navegadores
- Os processos terminam ao pausar, navegar, fechar a aba e até se a janela for morta
- Uma página da web não consegue ler arquivos do disco, nem buscar vídeo nos hosts bloqueados
- Na internet: o vídeo da página [HTML Video](https://www.w3schools.com/html/html5_video.asp) do W3Schools e um HLS público da Mux, pelo FFmpeg e pelo hls.js
- Sem FFmpeg instalado, ou sem como isolá-lo, um aviso; o vídeo falha como antes

| Medida, 1280×720 a 30 quadros por segundo, exibido em 800×450 | |
| --- | ---: |
| Quadros mostrados | cerca de 27 por segundo |
| Som em relação à imagem | até 36 ms de diferença |
| `ffmpeg` | cerca de 17% de um núcleo, 95 MB; no MSE são dois, 155 MB |
| Tocador do som | cerca de 1% de um núcleo, 11 MB |
| Motor | cerca de 3% de um núcleo |
| Janela, sem contar a placa emulada | cerca de 10% de um núcleo |

A placa emulada ocupa quase três núcleos para desenhar a janela. Com uma placa de verdade ainda não foi medido.

## O que não funciona

- **DRM** (Netflix e outros serviços pagos)
- MSE dentro de um *worker*, e em `<audio>`
- No MSE, a troca de qualidade para o vídeo por 0,2 a 0,4 s
- `<audio>`, e `<video>` dentro de `<iframe>`
- Tela cheia, velocidade, legendas `<track>`, `requestVideoFrameCallback`, vídeo em `<canvas>`
- Vídeo que exige cookies: o FFmpeg faz o pedido sem eles
- Escolha de qualidade no HLS: fica a primeira da lista
- Mudar o volume ou saltar reinicia o `ffmpeg`, com 0,1 a 0,2 s de pausa
- Ao rolar, a faixa do vídeo pode piscar em verde por um quadro
- Sombras meio transparentes sobre o vídeo saem um pouco mais claras que no Chrome
- Decodificação pela placa de vídeo. Wayland, macOS e Windows não foram testados
- Poucos vídeos da internet foram testados. O YouTube trata a máquina de teste como robô, e o Wikimedia recusou os pedidos (erro 429)

## Limites de segurança

O FFmpeg busca o vídeo por fora do motor. O certificado HTTPS é verificado no endereço inicial, mas não nos
segmentos de um HLS, e um redirecionamento escapa do bloqueio de anúncios.

Como ele recebe dados da internet, roda isolado pelo próprio Linux (Landlock e seccomp), sem permissão especial nem
outro programa. Se o sistema não consegue isolar, o vídeo não toca: precisa do Linux 5.13, com Landlock ligado.

| O `ffmpeg` e o `ffprobe` isolados | |
| --- | --- |
| Podem | ler `/usr`, as bibliotecas, os certificados e a configuração de DNS; ler o vídeo local que a página citou; abrir conexões de rede |
| Não podem | ler a pasta pessoal ou os dados do Seiva; criar, mudar ou apagar arquivos; ver a memória ou o ambiente de outros programas, ou mandar sinais a eles; falar com som, D-Bus e X11; usar mais de 2 GB de memória |

Cada linha de "não podem" foi tentada de dentro do isolamento e recusada. O que ele **não** cobre:

- **A rede**, nos arquivos diretos e no HLS sem MSE. Um `ffmpeg` invadido ainda alcança a internet, a rede local e os serviços desta máquina. Fechar isso pede
  que o motor busque os dados, o que também resolve cookies, bloqueio e certificados.
- Em Linux anterior ao 6.7, ele poderia esperar conexões em uma porta, mas não aceitá-las.
- Um defeito no próprio núcleo do Linux.

## O tamanho do que falta

O vídeo ocupa cerca de 1700 linhas, 780 delas de JavaScript. As estimativas abaixo são palpites a partir dele.

| Parte | Linhas | Risco | Muda o motor? |
| --- | ---: | --- | --- |
| 1. Buscar pelo motor, com cookies, bloqueio e certificado, e tirar a rede do FFmpeg | 300 a 500 | médio | não |
| 2. `<audio>`, `<iframe>`, velocidade, tela cheia | 400 a 600 | baixo | não |
| 3. Um decodificador que fica vivo (libav ou processo próprio), para saltos e volume sem pausa | 800 a 1200 | médio | não |
| 4. Decodificação pela placa (VA-API, VideoToolbox) sem copiar cada quadro | 600 a 1000 | alto | não, mas muda o pacote `ui` |
| 5. macOS, Windows e Wayland | 300 a 600 | médio | não |
| 6. DRM (Widevine) | — | licença do Google | fora do alcance |

A dúvida que resta no MSE é se o JavaScript interpretado aguenta o player do YouTube. Se não aguentar, o caminho é o JIT
que já está no `ROADMAP.md`, e não o vídeo.

**Ordem:** 1, 2 e 3, depois o resto.
