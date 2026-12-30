# Rumo a um navegador completo

O Seiva é um fork independente do [Blood Browser](https://github.com/context-dot-dev/blood-browser):
o que se faz aqui fica aqui. Do original ainda trazemos melhorias do motor, por isso a janela mora em
`apps/desktop` e o motor muda o mínimo possível.

A lista junta duas fontes: o que falta na **janela** e o que o próprio motor declara não fazer, em
[docs/SUPPORT.md](docs/SUPPORT.md), a mesma lista da página oficial do Blood Browser. Não há datas. Um item só é marcado
quando foi visto funcionando.

## Resumo

Em 30/12/2026: **37 de 54 itens prontos.**

| Parte | Prontos | O que falta |
| --- | --- | --- |
| [Uso diário](#1-uso-diário) | 29 de 31 | Câmera e microfone; senhas no Keychain do macOS |
| [O motor](#2-o-motor) | 4 de 11 | Áudio e vídeo completos (MP4, WebM e HLS já tocam); auditoria de segurança e atualização automática; isolar uma página da outra; JavaScript mais rápido; compatibilidade com os sites mais usados no Brasil; notificações, WebRTC e outras APIs; WebGL na placa de vídeo |
| [Janela mais leve](#3-janela-mais-leve) | 2 de 3 | Medir memória e bateria com placa de vídeo real |
| [Chegar às pessoas](#4-chegar-às-pessoas) | 2 de 9 | Testar em Wayland, macOS e Windows; `.deb` e Flatpak; assinatura da Apple; versão para Windows; integração contínua própria; leitor de tela dentro das páginas; mais idiomas |

Em andamento:

- Proteger os cookies contra uma página que invada o motor
- Versão 0.2.0: testar em um computador comum com Linux, o YouTube inclusive, antes de lançar

Quem marcar um item na lista abaixo atualiza também este resumo.

## 1. Uso diário

- [x] Barra lateral, espaços, favoritos, abas fixadas, tela dividida, sessão restaurada
- [x] Barra de comando com abas, histórico e comandos (`>`)
- [x] Menu do botão direito em páginas e abas; botão do meio e `Ctrl`+clique abrem atrás
- [x] Busca na página, zoom por site, salvar em PDF
- [x] Abas privadas
- [x] Ícones dos sites, escolha do buscador
- [x] Links de outros programas abrem na janela que já existe
- [x] O motor reinicia sem perder as abas
- [x] Lista de downloads com progresso, cancelar e abrir
- [x] Permissões por site (localização e notificações) com pergunta na tela, e o menu do endereço para mudar de ideia
- [ ] Câmera e microfone: o motor ainda não tem nenhum dos dois, então não há o que permitir
- [x] Aviso de site sem HTTPS
- [x] Detalhes do certificado, no menu do endereço
- [x] Escolher arquivos para enviar em formulários (com `zenity` ou `kdialog`)
- [x] Arrastar abas: reordenar, fixar, favoritar e levar para outro espaço
- [x] Pastas de abas; largura da barra ajustável
- [x] Pastas: arrastar a pasta inteira, para outra posição ou outro espaço
- [x] Abas de terminal, com o shell do computador
- [x] Terminal: perguntar antes de sair do Seiva com algo rodando
- [x] Emojis em cores e escritas como a chinesa e a árabe, na janela e no terminal, com as fontes do sistema (Linux)
- [x] Terminal: imagens, nos formatos Kitty e Sixel
- [x] Importar favoritos do Chrome (e parentes), do Firefox e de um arquivo HTML
- [x] Importar o histórico do Chrome (e parentes) e do Firefox
- [x] Bloqueio de anúncios e rastreadores conhecidos, com exceção por site
- [x] Listas de bloqueio atualizáveis (EasyList e EasyPrivacy)
- [x] Esconder os espaços que os anúncios deixam (as regras `##` das listas, menos as de texto, `#?#`, e as de links soltos)
- [x] Senhas: guardar e preencher pelo cofre do sistema, no Linux (Secret Service)
- [x] Senhas: oferecer para guardar ao entrar em um site
- [x] Senhas: importar do arquivo CSV que o Chrome, o Firefox e outros exportam
- [ ] Senhas: o Keychain do macOS
- [x] Tela de ajustes, atalhos configuráveis e tela cheia da janela

## 2. O motor

O que mais separa o Seiva de um navegador comum, do maior para o menor:

- [ ] **Áudio e vídeo.** Hoje a mídia nem é baixada. Precisa de demultiplexação (MP4, WebM), decodificação (Opus,
      AAC, VP9, AV1, H.264), saída de som, sincronia e MSE, sem o qual o YouTube não toca. É a maior obra da lista.
      O Seiva já toca MP4, WebM, HLS e MSE pelo FFmpeg do sistema, sem mudar o motor:
      [o que funciona e o que falta](apps/desktop/docs/video.md)
- [ ] **Segurança.** Auditoria do TLS e das bibliotecas de imagem e fonte; instalar a versão nova sozinho. Sem isso, não serve para banco
- [x] Aviso de versão nova, com um botão que abre a página dela
- [x] No Linux, o motor isolado do resto do computador (Landlock e seccomp): não alcança chaves, senhas nem outros programas
- [x] No Linux, os documentos da pasta pessoal também fora do alcance do motor: ele recebe só o arquivo que a pessoa abre ou envia
- [ ] Isolar uma página da outra. Hoje o motor entrega a cada processo de página os cookies e o armazenamento de todos os sites, então uma jaula por
      processo protegeria pouco. Antes, cada processo precisa receber só o que é do seu site, com a rede em um processo à parte
- [ ] **JavaScript mais rápido.** Hoje é interpretado: aplicativos pesados ficam lentos. Um JIT básico é o próximo degrau
- [ ] **Compatibilidade.** Medir os sites mais usados no Brasil contra o Chrome e corrigir o que diverge
- [x] **Seleção de texto.** O motor não a pinta; a janela o faz por cima, também em campos de formulário, com o
      cursor de digitação e a rolagem do campo até onde se escreve
- [ ] **CSS Highlight, notificações, WebRTC** e demais APIs que faltam
- [ ] WebGL na placa de vídeo, hoje por software e com limite de tempo

## 3. Janela mais leve

- [x] Receber só a parte da página que mudou, em vez de uma imagem JPEG inteira por quadro
- [x] Memória compartilhada entre motor e janela, sem JPEG no caminho (Linux)
- [ ] Medir memória e bateria com placa de vídeo real

## 4. Chegar às pessoas

- [ ] Testar em Wayland, macOS e Windows (botões direito e do meio só existem no Linux por enquanto)
- [x] Pacotes prontos para Linux: AppImage e `.tar.gz`, x64 e arm64 ([como se fazem](apps/desktop/README.md#pacotes))
- [ ] `.deb` e Flatpak
- [ ] macOS: assinatura da Apple, para abrir sem confirmação, e links de outros programas
- [ ] Windows: a janela conversa com o motor e com os ajudantes por FIFOs e pelo `/bin/sh`, que lá não existem. Falta refazer essa
      parte com os pipes do Windows; o motor e o pacote `ui` já têm versão para ele
- [ ] Integração contínua própria, no lugar dos fluxos herdados que publicam o projeto original
- [ ] Acessibilidade: leitor de tela dentro das páginas
- [x] Interface em inglês e em espanhol, conforme o idioma do sistema ou a escolha nos ajustes. As traduções estão em `app/lang.blood`
- [ ] Interface em mais idiomas
