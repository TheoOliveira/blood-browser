# Vídeo: o que o protótipo mostrou

O Seiva toca `<video>` e `<audio>` com arquivo direto (MP4, WebM), HLS e o vídeo que a página monta por JavaScript (MSE, o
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

O `ffmpeg` não tem rede. Ele pensa falar com um *proxy*, que é a janela, em uma porta deste computador que só abre com
uma senha sorteada a cada execução. A janela faz a página pedir o vídeo ao motor, em pedaços de até 2 MB, e recolhe a
resposta antes que a página a veja. Assim os cookies, o bloqueio de anúncios e os certificados são os do motor, em cada
segmento e em cada redirecionamento. Ela guarda até 96 MB dos pedaços mais recentes, enquanto o vídeo existir, para que um
salto não os busque de novo. (`app/pull.blood`)

No MSE, a página busca o vídeo e o entrega em partes. O script as corta em trechos com começo e fim conhecidos, a
janela os guarda, e dois `ffmpeg` os decodificam, um para a imagem e outro para o som. (`app/mse.blood`)

A janela mostra cada quadro na sua hora. O tocador pergunta ao PulseAudio quanto falta para uma amostra ser ouvida e
entra no ponto em que a imagem está, por isso os dois seguem o mesmo relógio.

Dentro de um `<iframe>`, o script diz onde o vídeo está no quadro, e a janela pergunta ao motor onde o quadro está na
página. O motor deixa um elemento ocupar a própria página; em tela cheia, a janela dá a ela a tela inteira, e estica o
`<iframe>` quando o pedido vem de dentro dele. (`app/frames.blood`)

Um `<audio>` anda pelo mesmo caminho: o `ffmpeg` desenha imagens de 2×2 a partir do som, que ninguém vê, só para marcar
o tempo.

O motor não precisou mudar porque só pinta a página parada: com o vídeo tocando, ele fica quase ocioso.

## O que funciona

Visto na tela, no Linux com X11 e placa de vídeo emulada, com vídeos de teste servidos na própria máquina:

- MP4 (H.264 e AAC), WebM (VP9), MP4 (AV1) e HLS (`.m3u8`); três ao mesmo tempo
- MSE, em MP4 e WebM, com [hls.js](https://github.com/video-dev/hls.js), dash.js, Shaka Player e video.js, inclusive a troca de qualidade
- `<audio>`, inclusive `new Audio()` e MSE só com som
- Vídeo dentro de `<iframe>`, de outro site e aninhado, cortado e rolado junto com a página
- Tela cheia, pelo site ou pelos controles, inclusive de dentro de um `<iframe>`; Esc sai
- Velocidade de 0,0625 a 16 vezes, sem mudar o tom do som
- Tocar, pausar, saltar, repetir, mudo, `autoplay` sem som, `object-fit`, rolagem
- Elementos da página por cima do vídeo, inclusive meio transparentes
- Controles próprios em `<video controls>`, que o motor não desenha
- Som só depois de um gesto na página, como nos outros navegadores
- Os processos terminam ao pausar, navegar, fechar a aba e até se a janela for morta
- Uma página da web não consegue ler arquivos do disco, nem buscar vídeo nos hosts bloqueados
- Vídeo que redireciona para outro endereço
- Na internet: o vídeo de exemplo do [W3Schools](https://www.w3schools.com/html/html5_video.asp) e um HLS público da Mux, pelo FFmpeg e pelo hls.js
- Sem FFmpeg instalado, ou sem como isolá-lo, um aviso; o vídeo falha como antes

| Medida, 1280×720 a 30 quadros por segundo, exibido em 800×450 | |
| --- | ---: |
| Quadros mostrados | cerca de 27 por segundo |
| Som em relação à imagem | até 70 ms de diferença; em geral menos de 35 em arquivo direto e menos de 60 no MSE |
| Salto, até a imagem nova | 0,11 a 0,16 s em arquivo direto, 0,09 a 0,35 s em HLS |
| `ffmpeg` | cerca de 17% de um núcleo, 95 MB; no MSE são dois, 155 MB |
| Tocador do som | cerca de 1% de um núcleo, 11 MB |
| Motor | cerca de 3% de um núcleo |
| Janela, sem contar a placa emulada | cerca de 10% de um núcleo |

A placa emulada ocupa quase três núcleos para desenhar a janela. Com uma placa de verdade ainda não foi medido.

## O que não funciona

- **DRM** (Netflix e outros serviços pagos)
- MSE dentro de um *worker*
- No MSE, a troca de qualidade para o vídeo por 0,2 a 0,4 s
- Som gerado por JavaScript (Web Audio), como em jogos
- Mais de 32 vídeos e sons ao mesmo tempo
- Legendas `<track>`, `requestVideoFrameCallback`, vídeo em `<canvas>`
- Vídeo de outro endereço, quando a regra `connect-src` do site (CSP) não permite que a página o busque
- Ao abrir o primeiro vídeo, o som pode começar até 0,8 s depois da imagem, já no ponto certo
- Escolha de qualidade no HLS: fica a primeira da lista
- Mudar a velocidade ou o tamanho de um vídeo tocando, ou repeti-lo, reinicia o `ffmpeg`, com 0,1 a 0,3 s de pausa
- Um salto para um trecho que ainda não veio espera a rede
- Ao rolar, a faixa do vídeo pode piscar em verde por um quadro
- Sombras meio transparentes sobre o vídeo saem um pouco mais claras que no Chrome
- Decodificação pela placa de vídeo. Wayland, macOS e Windows não foram testados
- Poucos vídeos da internet foram testados. O YouTube trata a máquina de teste como robô, e o Wikimedia recusou os pedidos (erro 429)

## Limites de segurança

Como o FFmpeg lê dados que vêm da internet, roda isolado pelo próprio Linux (Landlock e seccomp), sem permissão especial nem
outro programa. Se o sistema não consegue isolar, o vídeo não toca: precisa do Linux 5.13, com Landlock ligado.

| O `ffmpeg` e o `ffprobe` isolados | |
| --- | --- |
| Podem | ler `/usr` e as bibliotecas; ler o vídeo local que a página citou; falar com a porta da janela, quando o vídeo vem da internet |
| Não podem | alcançar a internet, a rede local ou outro serviço desta máquina; ler a pasta pessoal ou os dados do Seiva; criar, mudar ou apagar arquivos; ver a memória ou o ambiente de outros programas, ou mandar sinais a eles; falar com som, D-Bus e X11; usar mais de 2 GB de memória |

Cada linha de "não podem" foi tentada de dentro do isolamento e recusada. O que ele **não** cobre:

- **Linux anterior ao 6.7** não sabe limitar as portas. Ali, um `ffmpeg` invadido ainda poderia abrir conexões TCP
  enquanto toca um arquivo direto ou HLS. No MSE e nos arquivos locais ele não tem rede em nenhuma versão.
- Pela porta da janela, um `ffmpeg` invadido pode pedir outros endereços em nome da página que está tocando, com os
  cookies dela, como a própria página poderia. O bloqueio de anúncios e as regras do site continuam valendo.
- Um defeito no próprio núcleo do Linux.

## O tamanho do que falta

O vídeo ocupa cerca de 2600 linhas, 780 delas de JavaScript. As estimativas abaixo são palpites a partir dele.

| Parte | Linhas | Risco | Muda o motor? |
| --- | ---: | --- | --- |
| 1. Preparar o próximo trecho com antecedência, para trocar de qualidade e repetir sem pausa | 200 a 400 | médio | não |
| 2. Decodificação pela placa (VA-API, VideoToolbox) sem copiar cada quadro | 600 a 1000 | alto | não, mas muda o pacote `ui` |
| 3. macOS, Windows e Wayland | 300 a 600 | médio | não |
| 4. DRM (Widevine) | — | licença do Google | fora do alcance |

A dúvida que resta no MSE é se o JavaScript interpretado aguenta o player do YouTube. Se não aguentar, o caminho é o JIT
que já está no `ROADMAP.md`, e não o vídeo.

Um decodificador que fica vivo (libav) não é mais necessário para os saltos: guardar os pedaços já resolveu a maior parte
da demora, e o volume passou a ser do tocador do som.
