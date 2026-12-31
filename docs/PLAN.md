# Plano: Lighthouse, cliente desktop Jellyfin em Flutter (`/workspace`)

## Contexto

Hoje o `jellyfin-desktop` é um shell Qt WebEngine: ele carrega o jellyfin-web e intercepta o playback via
`native/nativeshell.js` + `mpvVideoPlayer.js`, que mandam o vídeo para o libmpv (`src/player/PlayerComponent.cpp`).
Por cima disso há MPRIS, input maps (`resources/inputmaps/*.json`), controle de energia e troca de refresh rate.

O objetivo é um cliente **com UI nativa Flutter** que fala direto com a API REST do servidor (12.4, já rodando no
dev container em `http://jellyfin:8096`) e toca mídia com **media_kit (libmpv)**. Linux primeiro.
**Requisitos obrigatórios: testes de integração e planejamento por fases**, com cada fase fechada por testes.

Decisões já tomadas com o usuário:
- UI nativa Flutter + API REST (sem WebView).
- Linux é o alvo do MVP; Windows/macOS depois (código sem dependência de plataforma fora de `platform/`).
- MVP = núcleo de playback; paridade completa (MPRIS, gamepads, refresh rate...) vem depois.
- O projeto Flutter é a raiz do repositório (`/workspace`); até a 0.14.0 ficava em `lighthouse/`.
- `.related-repos/jellyfin/` e `.related-repos/jellyfin-desktop/` ficam só como referência (clonados e atualizados a cada início do container por `.devcontainer/related_repos.sh`).

## Stack

| Área | Escolha | Por quê |
|---|---|---|
| Estado / DI | `flutter_riverpod` | overrides de provider tornam fácil trocar API real por fake nos testes |
| Rotas | `go_router` | rotas declarativas, redirect por estado de login |
| HTTP | `dio` | interceptors (header de auth, log, retry) |
| Modelos | `freezed` + `json_serializable` | DTOs imutáveis, só dos campos que usamos |
| Player | `media_kit`, `media_kit_video`, `media_kit_libs_linux` | libmpv, mesmo motor do desktop atual |
| Token | `flutter_secure_storage` (libsecret já está no Dockerfile) | |
| Janela | `window_manager` | fullscreen, título |
| Testes | `flutter_test`, `integration_test`, `bdd_widget_test` (cenários), fakes à mão (`test/support/fakes.dart`) | |
| Lint | `flutter_lints` + regras estritas no `analysis_options.yaml` | |

Cliente da API **escrito à mão** (só os endpoints usados), não gerado do OpenAPI: o gerador precisa de Java e gera
milhares de arquivos. Para não perder a garantia de contrato, um **teste de contrato** (abaixo) compara cada endpoint e
campo usado contra o `/api-docs/openapi.json` do servidor de teste (já confirmado que responde 200).

## Estrutura

```
./
  lib/
    main.dart  app.dart  router.dart
    core/         config, logging, device id, erros (Failure), formatação de ticks
    api/          JellyfinApi (dio), AuthInterceptor, endpoints por área:
                  system.dart users.dart items.dart playback.dart sessions.dart
      models/     DTOs freezed (BaseItemDto, MediaSourceInfo, UserDto, PlaybackInfoResponse...)
    features/
      server/     conectar a um servidor (URL, valida /System/Info/Public)
      auth/       login, sessão persistida, logout
      home/       Continuar assistindo, Próximos, Recentes
      library/    bibliotecas, grade paginada, filtros/ordenação básicos
      item/       detalhes de filme / série / temporada / episódio / álbum
      player/     PlayerController (media_kit), OSD, faixas, PlaybackReporter
      search/  settings/
      streaming/  quanto carregar adiante; medir a rede e escolher a qualidade (fases R)
      (cada feature: data/ repositório, application/ providers, presentation/ widgets)
  test/                    unitários + widget (sem rede, API fake)
  test/server/             testes do cliente da API contra o servidor real (tag `server`)
  integration_test/        fluxos do app real em Linux sob Xvfb, contra o servidor real
  packages/jellyfin_test_server/   bootstrap/limpeza do servidor de teste (dev_dependency por path)
  fixtures/media/          mídia de teste gerada (pequena, commitada)
  tool/                    gen_fixtures.sh, check.sh (gate local completo)
  dart_test.yaml           tags: server, slow
```

## Estratégia de testes (o centro do plano)

Quatro camadas; toda fase só termina com as quatro verdes no `tool/check.sh`.

1. **Unitários** (`test/`): parsing de DTOs com JSON real capturado do 12.4, header `Authorization: MediaBrowser ...`,
   conversão de ticks, montagem de URL de stream, escolha de direct play vs transcode, lógica do `PlaybackReporter`
   (start/progress a cada 10 s/pause/stop) com relógio fake.
2. **Widget** (`test/`): cada tela com repositórios fake via override do Riverpod: estados loading/erro/vazio/dados,
   navegação, atalhos de teclado do player.
3. **Cliente da API x servidor real** (`test/server/`, `flutter test --tags server`): login, views, `/Items` paginado,
   `PlaybackInfo`, reportar progresso e conferir `UserData.PlaybackPositionTicks`, marcar assistido.
   Inclui o **teste de contrato**: baixa o `openapi.json` e valida a lista de (método, rota, campos) que o cliente usa;
   quebra se um upgrade de servidor mudar algo.
4. **Integração do app** (`integration_test/`, `xvfb-run flutter test integration_test -d linux`):
   app real, servidor real, mpv com `vo=libmpv`, decodificação por software e `ao=null` (sem som no CI).
   Fluxos: conectar+login; navegar até um filme; tocar, esperar posição > 2 s, pausar, sair, conferir pela API que o
   progresso foi salvo; reabrir e "Retomar" começa no ponto salvo; trocar faixa de áudio/legenda; próximo episódio.

### Cenários de comportamento (Gherkin)

Comportamentos de usuário descritos em `.feature`, em inglês e em Gherkin padrão, com o pacote `bdd_widget_test`
(fixado na 3.0.4). A etapa de geração de código do `check.sh` (`build_runner`, que no `build.yaml` também lê
`integration_test/`) transforma cada `x.feature` num `x_test.dart` ao lado, um `testWidgets` por cenário. Esse arquivo
é gerado: não se edita, é commitado e fica fora da checagem de formatação. Os passos ficam na pasta `step/` da feature,
um arquivo por frase, e o gerador só cria o esqueleto de um passo novo, sem sobrescrever os existentes. O estado que os
passos compartilham fica em `step/world.dart`; o que roda em volta de cada cenário fica em `hook/hooks.dart` (`addHooks`
no `build.yaml`; um por pasta). O `After:` não é usado: outras ferramentas o leem como descrição.

Dois lugares:
- **`test/scenarios/<área>/`**, com fakes (`TestApp`): rápido, sem rede. Os fluxos de usuário de todas as telas:
  - `auth/`: `connect`, `login` (sair, trocar de servidor, reabrir já logado).
  - `browse/`: `home`, `library`, `item`, `cards` (assistido, progresso, hover, painel do Prime) e `prime` (barra de
    abas, carrossel, busca, menu de perfil, setas das fileiras), `phone_navigation` (barra embaixo, rail, folha do
    perfil, voltar do sistema) e `touch` (toque longo no card, carrossel deslizado). Uma pasta só, porque navegam
    pelas mesmas telas e dividem os passos.
  - `player/`: `playing` (play, retomar, pausa, setas, OSD, fim, erro), `playing_on` (próximo episódio, Next e
    Previous, álbum, tela cheia e volume entre episódios, autoplay desligado), `controls` (menus e teclas de áudio e
    legenda, volume, tela cheia, transcode), `on_screen_controls` (capítulos, ±10 s, velocidade, Esc), `up_next`,
    `keyboard_tracks`, `connection_lost` (playback interrompido, reporte enviado na volta do servidor) e `touch` (toque,
    duplo toque, prévia da barra, voltar do sistema).
  - `reader/`: `reading` (quadrinho: virar página, salvar o lugar, lido, biblioteca e home), `epub` (diagramação,
    sumário, marcadores, temas, fonte, links), `reading_offline` e `phone` (voltar do sistema).
  - `search/`, `server/connection` (o banner) e `settings/` (`settings`, `language`).

  Os testes Dart ficam em `test/features/<área>/`: só o que nenhum usuário vê (quantas vezes e com que páginas o
  servidor é chamado, o formato de um arquivo guardado, funções puras, a mecânica e os goldens da virada de página).
- **`integration_test/features/`**, com o app real sob Xvfb contra o servidor de teste. Uma pasta só, para os passos
  ("I am signed in as a new user", "I play {..} from {..}"...) servirem a todas as features. O `Hooks.beforeAll` carrega
  o libmpv e prepara o servidor; cada cenário cria o seu usuário no primeiro passo; o `Hooks.afterEach` sai do player ou
  do leitor como o usuário sairia (para o último reporte chegar ao servidor) e desmonta o app. Features: `login`
  (senha certa, errada, sair, sessão encerrada fora do app), `browse` (home → biblioteca → item; série → temporada →
  episódio), `search`, `connection` (o servidor some atrás de um proxy e volta), `watching` (retomar, assistido no
  fim), `play_on` (próximo episódio, próxima faixa), `audio_and_subtitles` (idioma em Settings, troca de faixa e
  legenda no player), `portuguese` e `reading` (página do quadrinho, fração do EPUB). Ficaram em Dart só o PDF
  desenhado pelo PDFium (`books_flow_test`, confere os pixels) e o keyring.

Para rodar: `tool/scenarios.sh` (todas), `tool/scenarios.sh <arquivo> ["parte do nome"]` (uma feature; de um arquivo
de `step/` ou `hook/`, as features da pasta), ou as tasks do VS Code "Test: scenarios (all)", "Test: scenarios (this
feature)" (a feature aberta no editor) e "Test: scenarios (regenerate on save)". Todas regeneram os testes antes de rodar; as
de `integration_test/` pedem o servidor de teste e usam o build lock. Os testes de unidade e de tela continuam em Dart
puro; o Gherkin fica para os fluxos de usuário.

### Servidor de teste isolado

- Novo serviço `jellyfin-test` no `docker-compose.yml` (mesma imagem `jellyfin/jellyfin:12.4`), `/config` em **tmpfs**
  (zera a cada `up`), sem porta publicada, mídia de `../fixtures/media`. Env no app:
  `JELLYFIN_TEST_URL=http://jellyfin-test:8096`. O servidor `jellyfin` de desenvolvimento continua intocado.
- `packages/jellyfin_test_server` faz o bootstrap **idempotente** pela API:
  espera `/System/Info/Public`; se `StartupWizardCompleted=false` → `POST /Startup/Configuration`, `POST /Startup/User`,
  `POST /Startup/Complete`; cria bibliotecas (`POST /Library/VirtualFolders` para Filmes, Séries, Música); espera o scan
  terminar (polling de `/Items` até a contagem esperada).
- **Isolamento entre testes**: cada teste que altera estado cria um usuário novo (`POST /Users/New`); assim
  progresso/assistido nunca vaza entre testes, sem precisar reiniciar o container. Os usuários **não são apagados**:
  o 12.4 reaproveita o id interno do último usuário apagado, e o estado de assistido dele vai junto para o próximo
  (visto no F2). Como o servidor de teste é tmpfs, eles somem no restart.

### Fixtures de mídia

A mídia atual (`resources/testmedia/*.h264`) é vídeo cru, sem áudio, legenda nem metadados: insuficiente.
`tool/gen_fixtures.sh` (ffmpeg, determinístico, ~2 MB no total, commitado) gera:
- `movies/Test Movie (2020)/` — MKV 10 s, H.264 + 2 faixas de áudio (eng/por) + legenda SRT embutida + `.srt` externa.
- `shows/Test Show/Season 01/` — 3 episódios `S01E01..03` (próximo episódio / Next Up).
- `music/Test Artist/Test Album/` — 2 faixas com tags.
- um HEVC 10-bit curto (força o caminho de transcode/compatibilidade).

## Mudanças no dev container (por cima das alterações não commitadas que já existem em `.devcontainer/`)

- `Dockerfile`: adicionar `ffmpeg` à lista do apt.
- `docker-compose.yml`: serviço `jellyfin-test` + `JELLYFIN_TEST_URL` no `app` (+ `depends_on`).
- `postCreate.sh`: caminho do projeto `jellyfin-desktop/flutter` → `jellyfin-flutter` (depois renomeado para `lighthouse`).
- `docs/guides/testing.md`: camadas, como rodar, servidor de teste.

## Fases

Cada fase = um ou mais commits no repo raiz; "pronto" = critérios de teste abaixo verdes no `tool/check.sh`
(`dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`, `--tags server`, `integration_test` sob Xvfb).

**F0 — Fundação**
`flutter create --platforms=linux jellyfin-flutter`, lint, estrutura de pastas, dev container, fixtures,
`jellyfin_test_server`, `tool/check.sh`, workflow de CI em `.github/workflows/flutter.yml` (fica pronto para quando o
repo tiver remote; hoje não há).
Pronto: smoke `integration_test` abre o app sob Xvfb; teste `server` faz o bootstrap e encontra as fixtures.

**F1 — API, servidor e login**
`JellyfinApi`, `AuthInterceptor` (Client/Device/DeviceId/Version/Token), DeviceId estável salvo localmente;
telas Conectar servidor e Login; sessão em secure storage; redirect do router; logout.
Pronto: testes de contrato + login (certo/senha errada/servidor fora); integração "conectar, logar, reabrir o app já logado".
- Endereço alternativo: a tela Conectar aceita um segundo endereço (opcional) do mesmo servidor, por exemplo
  `fedora.local` e um domínio que funciona de fora. `ServerInfo.addresses` guarda os dois como digitados, o
  preferido primeiro; `url` é o que está em uso. Ao conectar, todos são testados ao mesmo tempo, e um que leve a
  outro servidor (outro Id) é recusado. Um que não responde é aceito sem checagem, porque de casa o domínio
  externo muitas vezes não responde (sem hairpin NAT). Ao abrir o app e quando a conexão cai, `locateServer`
  testa todos e fica com o primeiro, na ordem, que responder com o mesmo Id: em casa volta para o local. O
  token vale em qualquer endereço, porque é o mesmo servidor.
- Rede instável: o banner de "servidor fora" aparecia numa rede em que o Jellyfin web funcionava, porque uma
  única chamada sem resposta já punha o app offline. Agora são três defesas, em todas as plataformas:
  - `RetryInterceptor` repete uma requisição que não chegou ao servidor: conexão recusada ou derrubada (socket
    velho do pool, reset, DNS), até 2 vezes (300 ms, 1 s); timeout de conexão, 1 vez (no web, nenhuma).
    Só GET/HEAD e POSTs marcados `retryable` (`PlaybackInfo`, progresso de reprodução); login, início e fim
    de reprodução e marcar visto nunca. As sondas (`probe`) não repetem.
  - `ConnectionController` só mostra o banner depois que uma sonda (`locateServer`) também não acha o
    servidor; se ela acha, ou outra chamada responde nesse meio tempo, nada muda na tela.
    Uma falha isolada entre respostas boas nem pede a sonda (uma conexão presa); a segunda sem nenhuma resposta
    boa no meio pede. Sem isso, se todas as chamadas em andamento tinham saído antes da última resposta quando o
    servidor caía, eram todas ignoradas e o banner não aparecia até a próxima chamada.
  - No web, `connectTimeout` é de 30 s: no `dio_web_adapter` ele conta até chegarem os headers (inclui o
    tempo do servidor e a fila do navegador), então 10 s transformava resposta lenta em "servidor fora".
  - Linux e Android (dart:io): um só pool de conexões para o app (`httpAdapterProvider`; antes, um por
    repositório), com conexão ociosa mantida por 60 s (o padrão do dio é 3 s) e cache de DNS próprio
    (`DnsCache`, via `HttpClient.connectionFactory`): a resposta vale 5 min; depois disso, se o DNS falha
    ou demora mais de 3 s, usa a última. Os logs mostravam chamadas de 5 s e timeouts de 10 s, que são o
    timeout do resolvedor. No web não há equivalente, nem precisa: o navegador já tem pool, HTTP/2 e cache
    de DNS (limite de plataforma).

**F2 — Navegação**
`/UserViews`, `/Items` paginado (rolagem infinita), `/Items/{id}`, séries → temporadas → episódios,
home (`/UserItems/Resume`, `/Shows/NextUp`, `/Items/Latest`), imagens (`/Items/{id}/Images/...` com tamanho pedido).
Pronto: widget tests de cada tela; integração "home → biblioteca Filmes → detalhes do Test Movie".

**F3 — Playback (núcleo do MVP)**
`PlaybackInfo` com DeviceProfile (portar `getDeviceProfile()` de `jellyfin-desktop/native/nativeshell.js`: mpv toca
quase tudo → direct play amplo, transcode só quando o servidor exigir); stream com header de auth no `Media` do
media_kit; seleção de faixa de áudio/legenda (embutida e externa); OSD (seek, volume, faixas, fullscreen);
atalhos de teclado portados de `resources/inputmaps/keyboard.json`; `PlaybackReporter`
(`/Sessions/Playing`, `/Progress`, `/Stopped`); retomar; marcar assistido; próximo episódio; player de áudio para música.
Pronto: todos os fluxos de playback da camada 4 acima.
Nitidez: no desktop o mpv desenha no tamanho que o vídeo ocupa na tela, em pixels físicos (`setSize` do
`VideoController`), como o jellyfin-desktop; antes desenhava no tamanho do vídeo e o Flutter esticava a textura
(bilinear, sem mipmaps), o que serrilhava ao reduzir. No Android não: o media_kit não tem tamanho a definir lá (o
`mediacodec` desenha direto na surface), limite da plataforma.

**F4 — Fechamento do MVP**
Busca (`/Items?searchTerm=`), configurações (qualidade máxima/bitrate, idioma preferido de áudio/legenda),
tratamento de erros e reconexão, logs em arquivo, build release `flutter build linux` + empacotamento (AppImage).
Pronto: integração de busca e preferência de idioma aplicada no playback; build release roda os testes de integração.
Ajuste feito no F4c: um build release não pode ser conduzido por teste (não tem VM service), então os testes de
integração rodam em **profile** (`tool/profile_test.sh`: AOT, compilado como o release), e o AppImage release
(`tool/build_appimage.sh`) passa por um teste de fumaça (abre sob Xvfb e grava o log).
Ícone próprio, um farol à noite (torre listrada, dois fachos de luz, mar), no lugar do logo do Jellyfin que
vinha antes: desenhado em SVG por `tool/gen_icons.py` (Python puro; o librsvg do ffmpeg rasteriza) e gerado de uma
vez para Linux, Android e web (no web também a versão maskable, de fundo inteiro, com o farol no círculo seguro).

**Livros (pedido depois do MVP, em fases L)**
Estilo Google Play Livros: biblioteca de capas, "Continue reading", leitor página a página (deslizar, tocar nas
bordas, teclado), progresso no servidor.
- **L1 (feito):** navegação de livros (tipo `Book`, biblioteca `books`, busca, home) e leitor de **PDF**
  (pdfrx/PDFium) e **quadrinhos CBZ** (zip de imagens). Arquivo baixado uma vez para o cache local
  (`/Items/{id}/Download`). Posição em `POST /UserItems/{id}/UserData`: o 12.4 dá a PDF/CBZ uma "duração" de
  10000 ticks por página e calcula a % lida com ela; a posição segue essa escala (`reading_position.dart`), então
  a % do servidor e outros clientes concordam. Chegar à última página marca como lido. Fixtures: um PDF, um CBZ e
  um EPUB pequenos e determinísticos (`tool/gen_books.py`).
  Depois: a biblioteca de livros lista as pastas, como o web client do servidor ("Pastas"), e não todos os livros
  de uma vez (`childrenQuery`): um autor ou uma série de mangás é uma pasta com capa, o visto de lido e quantos
  faltam; aberta, a grade dos livros dela. Achatada, os 30 volumes de uma série enterravam o resto. No 12.4 a pasta
  própria de cada livro (`Autor/Livro/livro.pdf`) some: a biblioteca mostra o autor, e o autor os livros.
  Card de série (como no Play Livros): uma pasta com livros mostra as capas empilhadas, a da pasta na frente (o
  servidor a faz do primeiro livro; sem ela, a do primeiro livro) e a do segundo aparecendo atrás, mais escura, com
  a marca de série e os marcadores de lido na capa da frente; embaixo, "31 volumes". Um pedido pequeno por pasta
  (`folderBooks`: os dois primeiros livros dela e o total), feito quando o card aparece e guardado enquanto durar a
  sessão (`bookSeriesProvider`); falhando, o card é o de pasta comum. Uma pasta sem livros (só pastas, ou vídeos)
  continua como era. Fica para depois: na tela da série, "Continuar: Vol. 13".
- **L2 (feita):** EPUB paginado, com paginador próprio (no Linux o Flutter não tem WebView confiável).
  `reader/data/epub/`: `epub_book.dart` lê o pacote (container → OPF → spine) e converte cada capítulo
  (XHTML lido com tolerância, pelo pacote `html`) em blocos: parágrafos, títulos, citações, listas, `pre`,
  imagens, linhas; negrito/itálico/monoespaçado. O CSS da editora é ignorado (exceto centralizar): o leitor
  define a tipografia. `epub_layout.dart` diagrama cada parágrafo uma vez na largura da folha e corta entre
  linhas para as páginas (cada capítulo abre uma página; imagens cabem na página); as páginas são desenhadas
  pelo próprio paginador, então a virada de página funciona igual. O lugar é contado em caracteres, que não
  mudam com o tamanho: redimensionar a janela repagina e mantém o trecho. Posição no servidor: o 12.4 dá ao
  EPUB "duração" de 10^7 ticks e guarda a **fração lida** nessa escala (a mesma do jellyfin-web).
  Abrir, descompactar e ler o EPUB acontece num isolate. Imagens que o leitor não desenha (SVG) não são
  descompactadas: o bloco fica, em branco, para as posições contarem igual (as ilustrações SVG de um livro
  somam dezenas de MB). A paginação roda na thread da tela, em fatias de ~8 ms entre quadros
  (`EpubBookDocument.layoutGradually`): as páginas antigas ficam até as novas estarem prontas.
  No Android, WebView + epub.js continua sendo alternativa, se o paginador não bastar.
- **Virada de página (feita, página única):** guiada pelo dedo como no Play Livros. A folha (no formato da página,
  sobre um fundo neutro) enrola num cilindro (`page_curl/curl_geometry.dart`, Dart puro e testado) desenhado por um
  shader de fragmento (`shaders/page_curl.frag`): verso com a tinta da própria página vista pelo papel (espelhada,
  fraca), sombra na curva, brilho na crista, sombra projetada que some ao assentar; presa na lombada; soltar antes do
  meio volta, depois (ou com flick) vira, com ease-out; metade esquerda traz a anterior; teclado e toques nas bordas
  fazem a mesma animação; "reduzir animações" troca sem animar. Quadros de referência em
  `test/features/reader/goldens/` (conferidos a olho ao mudar o shader: `flutter test --update-goldens`).
- **Página dupla (feita):** duas páginas lado a lado, como um livro aberto, para todos os formatos. A capa fica
  sozinha à direita, então as páginas ímpares ficam sempre à esquerda (`presentation/spreads.dart`, Dart puro e
  testado). A página da direita é a folha que vira, presa na lombada, e assenta sobre a da esquerda como num livro:
  o verso dela é a próxima página da esquerda, e por baixo aparece a próxima da direita; arrastar na página da
  esquerda traz a anterior de volta por cima. O `PageCurlView` cobre a abertura inteira, e o shader desenha a folha
  na metade direita (`uSpine`) com mais duas imagens: o verso (`uBack`) e a página da esquerda por baixo
  (`uUnderLeft`; ao lado da capa, a mesa). A geometria continua em coordenadas da folha; numa página só o desenho
  é o mesmo de antes (os goldens não mudaram). Soltar antes da lombada volta; depois dela (ou com flick) vira.
  Goldens `spread_*`. Correção depois: perto dos cantos da lombada, 1 px de mouse chegava a mover a folha ~500 px
  (`constrainToSpine` projetava também no círculo em que o dedo já estava dentro, perto do centro dele); agora só
  projeta no círculo de onde o dedo saiu, e um teste varre a página e exige que a folha nunca ande mais que o
  dedo. Arrastar na página da esquerda (trazer a anterior) segue o dedo 1:1 com duas páginas (antes, 2:1). Correção de suavidade: a folha não salta mais a cada evento do ponteiro (o mouse informa em degraus);
  desliza atrás dele, uma aproximação exponencial por quadro de ~50 ms (`followTime`; desligada com "reduzir
  animações"), e quem decide se vira ao soltar é a posição do ponteiro. O sobe-e-desce do dedo entra só 40%
  (`verticalFollow`): a mão que puxa a folha para o lado deriva, e perto da borda poucos px inclinavam a dobra
  dezenas de graus; puxar um canto para cima e para dentro ainda dobra o canto. Pré-carregamento: as imagens da virada vêm numa fila, no máximo duas por
  vez, na ordem em que serão precisas (a página, a próxima, a anterior, mais uma adiante); a próxima janela começa a
  carregar assim que a virada é decidida, não quando a folha assenta. A página viva também é preparada antes
  (`BookDocument.warmPage`: o quadrinho decodifica o scan no cache de imagens; o EPUB, as imagens da página), e a
  página de EPUB com imagens já decodificadas as desenha no primeiro quadro (antes, um quadro em branco). O EPUB é
  diagramado para a metade da largura. Layout nas opções de exibição: **Automático** (o padrão: duas páginas quando
  a janela é mais larga que alta e cada página fica com pelo menos 420 px), **Uma página** ou **Duas páginas**.
  Chegar à última abertura marca o livro como lido. Cenários em `test/scenarios/reader/layout.feature`; os outros
  cenários do leitor e os de integração fixam uma página, porque as janelas de teste são largas.
- **Sentido de leitura, mangá (feito):** nas opções de exibição de um livro de páginas (quadrinho, PDF), **Ocidental**
  (esquerda → direita) ou **Mangá** (direita → esquerda). A escolha é **por livro**, não preferência geral: uma
  biblioteca mistura mangás e quadrinhos ocidentais (`application/reading_direction.dart`, um mapa id → sentido numa
  só entrada do `readerStore`; fica neste aparelho, não vai ao servidor). Sem escolha, vale o que o livro diz: um CBZ
  com `<Manga>YesAndRightToLeft</Manga>` no `ComicInfo.xml` abre como mangá (`Yes` sozinho não diz a ordem das
  páginas). O EPUB não tem a opção: o texto é diagramado da esquerda para a direita. Implementação: o
  `PageCurlView` inteiro num espelho (`Transform.flip`, que espelha também os toques: arrastar da borda esquerda
  levanta a folha), cada página viva e cada imagem da curva espelhada de volta; com isso a capa fica sozinha à
  esquerda e a primeira página de cada abertura à direita sem mexer em `Spreads` nem no shader. Seleção, links e
  marcações acham a página pelo `RenderBox` dela e seguem o espelho sozinhos. Fora da folha: ← e → vão para onde
  apontam (Page Down e espaço sempre para a próxima), os toques nas bordas idem, o swipe lateral do touchpad também;
  a régua começa na direita e o botão da esquerda é o de próxima página; a fita do marcador fica no canto de fora.
  Vale igual em todas as plataformas (teclado, toque, controle remoto, que usa as mesmas setas). Cenários em
  `test/scenarios/reader/direction.feature`; golden `view_manga_lift`.
- **Próximo volume da série (feito):** acabou um volume, segue o próximo. A série é a pasta do livro, como os cards da
  biblioteca já a mostram: o primeiro ancestral do livro (`GET /Items/{id}/Ancestors`) quando é uma `Folder`; um livro
  solto na biblioteca (o primeiro ancestral é a `CollectionFolder`) não tem série. Cuidado do 12.4: a pasta de um autor
  com um livro só some, e o livro aparece na raiz da biblioteca, que também é `Folder` para o servidor; por isso
  "a pasta-mãe" (`ParentId`) não serve, e os ancestrais sim. O próximo é o livro seguinte da pasta, na ordem da grade
  (por nome: o servidor completa os números, Vol. 9 antes do Vol. 10); quando o livro diz a série (`SeriesName`),
  só os dessa série, porque a pasta de um autor pode ter várias. Não pula volumes já lidos: numa releitura, o
  seguinte é o seguinte (`LibraryRepository.nextInSeries`, `nextBookIn`). Perto do fim (4 páginas antes) o leitor
  pergunta (`nextBookProvider`); na última página (ou abertura) aparece o cartão `EndCard`, no canto de baixo à
  direita, acima da barra: "Próximo da série", a capa e o nome do próximo, **Ler agora** e **Ocultar**; sem próximo,
  "Fim", o nome do livro, **Fechar livro** e **Ocultar** (oculto, fica oculto naquele livro). Virar a página mais uma
  vez também abre o próximo, pelo mesmo gesto, tecla, toque na borda, roda ou botão de sempre
  (`PageCurlView.onPastEnd`; um arrasto conta como uma virada contaria: passar do meio ou um peteleco). A troca é na
  mesma tela (`context.replace`: a rota mantém a página, só o livro muda, `didUpdateWidget` zera o que era do livro
  anterior, inclusive o tamanho em que o EPUB foi cortado): sem transição, a janela como estava (tela cheia, barras),
  e o Voltar vai para onde iria do primeiro volume. O lugar do volume anterior é salvo antes, e ele já foi marcado
  como lido ao chegar à última página; o próximo abre onde parou, ou na capa. O sentido de leitura escolhido para o
  volume passa para o próximo quando este não tem escolha própria (os volumes de um mangá se leem do mesmo jeito).
  Igual em todas as plataformas. Cenários em `test/scenarios/reader/series.feature`; no servidor de teste a pasta
  "Test Author" faz de série (`test/server/books_test.dart`, e "The last page goes on to the next book of its
  folder" em `integration_test/features/reading.feature`).
- **Zoom na página (feito):** para ler os balões pequenos de um mangá, num livro de páginas fixas (CBZ, PDF, e o
  mangá em EPUB, lido como quadrinho); o EPUB de texto não tem (o tamanho da letra é dele, em Exibição). Em todas as plataformas, cada uma com a sua entrada: toque duplo
  (ou clique duplo) no meio amplia 2,5× ali, ou volta à página inteira; pinça no toque e no touchpad; Ctrl + roda,
  no ponteiro, e Ctrl + dois dedos no touchpad (no Linux, macOS e Windows o touchpad chega como pan, não como
  roda: `_onSwipe` vê o Ctrl e amplia com o passo da roda); **+** e **-** (o caractere digitado, e os do teclado numérico), **0** volta; o botão de zoom na ilha
  de ferramentas (no toque e na TV, esconde as barras). De 1× a 4× (`PageZoom`, `presentation/page_zoom.dart`, Dart
  puro e testado: o ponto sob os dedos fica sob eles, e a página nunca sai de cima da folha). Ampliada, arrastar
  (dedo ou mouse; o cursor é a mão aberta, fechada enquanto arrasta) move a página em vez de virar (`PageCurlView.dragTurns`), a roda também, e as setas andam 1/4 da
  vista; ← e → na borda da página viram. A página vira sempre em repouso: as teclas, os toques nas bordas e a régua
  soltam o zoom antes, e uma pinça que começa com um dedo já levantando a folha a deixa cair de volta
  (`PageCurlView.cancelDrag`). Esc e o Voltar soltam o zoom antes de sair do livro; na TV, ampliada, as quatro
  setas movem a página. O toque simples no meio espera o tempo do toque duplo para mostrar as barras (só nos livros
  que ampliam). Nitidez: o `ZoomedView` desenha a página na escala na hora e, quando o zoom para por 200 ms, a
  diagrama de novo naquele tamanho, porque o `PdfPageView` renderiza no tamanho em que é diagramado (só desenhada
  maior, ficaria borrada); o quadrinho já é decodificado no tamanho do scan. O zoom fica fora do espelho do mangá,
  então vale onde o leitor vê. Com duas páginas, a abertura inteira amplia junto. Cenários em
  `test/scenarios/reader/zoom.feature`. Conferir: Ctrl + roda no navegador (não pode ampliar a página do site) e a
  pinça do touchpad no Linux (se o GTK a entrega ao Flutter).
- **L3 (feita):** sumário, links internos, fonte, temas e marcadores.
  - Sumário: no EPUB vem do nav (EPUB 3) ou do NCX (EPUB 2); sem nenhum dos dois, são os capítulos que começam
    com título. No PDF vem do outline do PDFium; quadrinhos não têm. Os itens e os marcadores são frações do livro
    (`EpubBook.offsetOf`: caracteres até a âncora), então continuam certos depois de repaginar.
  - Links internos (EPUB): tocar no link vai até a âncora, e um botão "Back to page N" volta. Links externos são
    ignorados.
  - Opções de exibição (EPUB), no painel "Exibição", cada uma numa seção como no Play Livros: fonte (Noto Sans, o
    padrão e a livre mais parecida com a Amazon Ember; Literata; Atkinson Hyperlegible; todas OFL, embutidas, ver
    `assets/fonts/README.md`), tamanho (80 a 175%), altura da linha (80 a 150%), espaçamento entre caracteres (0 a 5
    passos de 0,025 em) e justificar ou alinhar à esquerda. Até o usuário escolher, justifica no computador e
    alinha à esquerda no Android: sem hifenização, a coluna estreita do celular justificada abre buracos entre as
    palavras (o leitor Android do Jellyfin também não justifica). Mudar repagina e mantém o trecho. Preferências antigas
    em px viram o degrau mais próximo; a escolha antiga serifa/sem serifa (fontes genéricas do sistema) é descartada.
  - Temas claro, sépia e escuro, para todos os formatos:
    - EPUB: o texto é diagramado uma vez e pintado direto na tinta do tema (só a cor muda, o Flutter não refaz as
      linhas), então trocar de tema não repagina. Antes era pintado em preto e recolorido numa camada
      (`saveLayer` com filtro de cor), que no Impeller com Vulkan (celulares Android) deixava uma cópia cinza de
      cada letra alguns pixels abaixo.
    - PDF: recolorido por matriz (branco vira papel, preto vira tinta); no tema claro fica intacto.
    - Quadrinhos e imagens mantêm as cores.
    - Na virada de página, o brilho da crista diminui no papel escuro.
  - Preferências ficam só neste aparelho, num arquivo JSON em `~/.local/share/<app>/reader/`
    (`FileKeyValueStore`). Os marcadores também ficam ali, por servidor, usuário e livro, e vão para o servidor
    quando ele tem o plugin Lighthouse (ver "Marcadores no servidor", abaixo): o Jellyfin sozinho não tem onde
    guardá-los.
- **Roda do mouse (feita):** no computador, rolar para baixo avança a página e para cima volta, em todos os
  formatos. Cada entalhe (~40 px de rolagem) vira uma página, e depois de virar a rolagem é ignorada por 250 ms:
  um giro rápido da roda manda vários entalhes para uma única virada.
  Touchpad: dois dedos chegam ao Flutter como um "pan" (não como roda), que a virada por arraste aceitava como um
  dedo: a folha seguia os dedos e ficava torta no meio da virada. Agora a virada por arraste e a seleção de texto
  não aceitam o touchpad; um deslize de dois dedos (60 px) vira uma página por gesto, com a animação normal:
  para a esquerda ou para cima avança, para a direita ou para baixo volta.
  No toque não há roda (limite da entrada, não da plataforma: um mouse no Android funciona igual).
- **Som de página (desligada por enquanto):** os sons ainda não lembram papel (nem o ruído filtrado da primeira
  versão, nem os "grãos" da segunda). O código e os testes ficam; `pageSoundsAvailableProvider` (falso) esconde a
  chave em Exibição e o leitor não toca nem carrega nada, seja qual for a preferência. Os cenários ligam a flag para
  manter a função testada; para voltar, basta sons melhores (talvez gravados, com licença livre) e a flag em true.
  Como funciona quando ligada: a página soa como papel, em todos os formatos e plataformas. Arrastada, ela raspa,
  mais alto quanto mais rápido a folha anda (parada, fica muda; presa na lombada também); cada página que vira faz um
  "fwip", por arraste, tecla, toque na borda, roda ou touchpad. Liga e desliga em Exibição → Som (ligado por padrão,
  guardado nas preferências). Os sons são gerados por `tool/gen_page_sounds.py` (Python puro; o ffmpeg só codifica em
  OGG; sementes fixas, sem licença de terceiros). A primeira versão era ruído filtrado e soava como chiado: papel
  estala. Agora são "grãos": milhares de estalinhos de 1–6 ms de ruído em banda (1,5–7,5 kHz), de intensidade
  irregular e em rajadas; a virada junta estalos ao levantar, o ar (um "vuush" grave discreto, com tremulação),
  estalos ao dobrar e uma batidinha ao assentar. Ficam em `assets/sounds/` e o mpv os toca em players próprios:
  o raspar em laço, com o volume seguindo a velocidade (sobe na hora, desce suave em ~0,1 s); o fwip é aberto de
  novo a cada virada, porque o mpv deixa o arquivo terminado como "completed" e voltar ao início com play fica mudo (abrir leva
  ~30 ms; o som começa em ~85 ms, dentro dos 420 ms da animação). Os testes de integração usam `SilentPageSounds`.
- **Destaques e anotações (feita, EPUB):** selecionar um trecho (com o mouse, arrastando sobre o texto; no toque,
  segurando uma palavra e arrastando) abre um menu sobre ele: destacar em amarelo, vermelho ou azul, adicionar uma
  observação (o trecho vira destaque amarelo) ou copiar. Tocar num destaque traz o menu de volta para trocar a cor,
  editar a observação ou removê-lo. Esc fecha o menu; Ctrl+C copia. No mouse, arrastar sobre o texto seleciona em
  vez de virar a página (arrastar na margem ainda vira); no toque, arrastar continua virando. Os destaques são
  listados na aba "Anotações" do sumário. Guardados em caracteres do livro (`EpubBook.offsetOf`), então continuam
  nas mesmas palavras depois de repaginar. PDF e quadrinhos ficam de fora: o texto do PDF é desenhado pelo
  PDFium (seleção exigiria o texto do pdfrx) e quadrinhos são imagens.
  - **No servidor (feita):** os destaques e as observações vão para o servidor pelo plugin Lighthouse, e os outros
    aparelhos do mesmo usuário os veem.
    - **Só com o plugin:** sem ele, o leitor não oferece destaques nem observações (nem notas de voz, que dependem
      do destaque): o menu da seleção só copia, a aba "Anotações" some e os destaques guardados não aparecem.
      Se o servidor tem o plugin fica lembrado no aparelho, por servidor (`annotations-server-*`): um `200` do
      plugin marca sim, um `404` marca não, e sem resposta (servidor fora) vale o último. O leitor abre com o
      que está lembrado e confirma com o servidor depois de abrir: o plugin recém-instalado traz os destaques
      nessa hora; o que sumiu os leva. Nunca perguntado ainda: não oferece até a primeira resposta.
    - Cada aparelho guarda a sua cópia (`annotations-*` no `FileKeyValueStore`, por servidor, **usuário** e
      livro; o arquivo antigo, `highlights-*`, sem usuário, passa para o primeiro usuário que abrir o livro).
    - Cada destaque tem um `id` (aleatório), `updated` (a última mudança) e `deleted`: removido, ele fica
      marcado, sem o texto e a observação, para a remoção chegar aos outros aparelhos (sumido da lista, outro
      aparelho o traria de volta). As marcas ficam para sempre por enquanto: são pequenas.
    - Juntar (`mergedHighlights`): por `id`; das duas versões de um, vale a de `updated` mais recente (no
      empate, a remoção). Uma mudança sempre fica depois da versão que ela muda, mesmo se o relógio do outro
      aparelho estiver adiantado.
    - O leitor abre com os do aparelho, sem esperar o servidor; depois pede os do servidor, junta e mostra.
      Cada criação, edição ou remoção grava no aparelho e então sincroniza: `GET` (a lista e o ETag), junta,
      `PUT` com `If-Match` se mudou algo; `412` (outro aparelho gravou no meio) lê, junta e tenta de novo
      (até 3 vezes). O repositório mexe nos destaques de um livro um de cada vez.
    - O controller passa só o que mudou (`updateHighlights(changed:, removed:)`), nunca a lista inteira:
      assim um destaque que chegou de outro aparelho e a tela ainda não mostrou não é apagado sem querer. E
      procura cada destaque pelo `id`, porque a cópia que a tela guarda pode ser mais velha.
    - Sem rede, fica no aparelho e vai na próxima sincronização: ao abrir o livro de novo ou na próxima
      mudança nele. Limite: uma mudança feita sem rede num livro que não é aberto de novo não sobe.
    - Servidor sem o plugin: o primeiro `GET` dá 404, e o app não pergunta mais naquela sessão.
    - Testes: `annotation_sync_test.dart` (a junção, e o repositório contra um plugin falso: dois aparelhos,
      conflito `412`, sem rede, sem plugin, o que fica lembrado) e os cenários em `highlights.feature` (sem
      plugin só copia; plugin achado ao abrir; plugin que sumiu; servidor fora com plugin lembrado; destaque
      vindo de outro aparelho). O plugin em si não tem teste.
    - Notas de voz ficam fora do servidor: o destaque vai sem o arquivo, e cada aparelho mantém as suas na
      junção. Um destaque com áudio removido em outro aparelho some aqui, mas o arquivo de áudio fica na pasta.
  - **Marcadores no servidor (feita):** vão no mesmo documento do plugin que os destaques
    (`{"bookmarks": [...], "highlights": [...]}`), com a mesma junção por `id` (`mergedBookmarks`), a mesma
    sincronização e o mesmo bloqueio por livro: uma sincronização leva os dois, e salvar um não apaga o outro no
    servidor. O que um app mais novo guardar no documento além disso fica (o `PUT` parte do que leu).
    - Diferente dos destaques, os marcadores existem com ou sem o plugin: sem ele ficam só no aparelho, como
      antes, e sobem quando o servidor passar a ter o plugin. Valem em todos os formatos (PDF, quadrinhos, EPUB),
      então o leitor sincroniza ao abrir qualquer livro.
    - Cada marcador tem `id`, `at` (a fração do livro, como antes), `updated` e `deleted`. Dois aparelhos que
      marcam a mesma página criam dois marcadores: a aba "Marcadores" mostra uma linha por página, e remover
      (pela linha ou pelo botão da página) tira todos os daquela página.
    - O arquivo antigo (`bookmarks-*`, frações soltas, por servidor e livro) passa para o arquivo do usuário
      (`annotations-*`) na primeira leitura, com ids novos, e sobe na próxima sincronização.
    - Testes: `annotation_sync_test.dart` (junção, dois aparelhos, um tipo não apaga o outro, sem plugin,
      migração) e cenários em `epub.feature` (de outro aparelho; a mesma página nos dois; sem plugin) e
      `reading.feature` (quadrinhos).
  - **Notas de voz:** no menu do trecho (ou do destaque), "Gravar áudio" abre um diálogo com o tempo gravado,
    Cancelar e Salvar (no máximo 10 minutos; aí salva sozinho). Num trecho ainda sem destaque, salvar o cria em
    amarelo. O destaque com áudio mostra no menu e na aba "Anotações" um botão de ouvir/parar e a duração; no
    menu, "Apagar nota de voz" apaga o arquivo e mantém o destaque. Remover o destaque apaga o áudio também, e
    fechar o livro para o que estiver tocando. Os arquivos ficam em `~/.local/share/<app>/reader/voice-notes/`,
    só neste aparelho; o destaque guarda só o nome do arquivo (um nome com caminho é descartado ao ler).
    Gravação pelo pacote `record`: no Android, AAC (.m4a) pelo MediaRecorder, com a permissão `RECORD_AUDIO`
    pedida na primeira gravação; no Linux, o som cru do `parecord` (PulseAudio/PipeWire), gravado como WAV
    mono de 16 kHz pelo próprio app, porque o modo arquivo do pacote no Linux exige o ffmpeg instalado. Sem
    microfone ou sem permissão, um aviso diz que não deu para gravar. Tocar é pelo mpv (media_kit), num player
    só das notas, separado do vídeo e da música.
    Na página, um destaque com nota de voz tem um botãozinho de play (um disco na cor do destaque, triângulo
    branco, aro branco) no fim do trecho, um pouco acima da linha, como uma chamada de nota, sem cobrir letras.
    É desenhado com a página (`PageMark.badge`, `EpubLayout.badgeOf`), então vira junto com a folha. Tocar nele
    toca a nota, ou para (o botão mostra um quadrado enquanto toca), sem abrir o menu; a área de toque é um
    pouco maior que o desenho.
  - **Compartilhar um trecho (feita):** "Compartilhar…", no menu do trecho e do destaque (logo abaixo de Copiar),
    abre um diálogo que faz um cartão de citação: uma imagem com o trecho, o título e os autores do livro e,
    se o usuário quiser, a observação do destaque ("Incluir minha nota", ligado quando há uma). Protótipo aprovado
    no canvas "Cartão de citação — Lighthouse" (Lanterna).
    - Como Copiar, existe sem o plugin (o texto é do livro); sem ele não há observação para incluir.
    - Formatos: quadrado (1080 × 1080, para o feed) e story (1080 × 1920). Estilos: Papel (sépia), Noite
      (escuro, itálico), Marca-texto (papel branco, o trecho com a faixa da cor do destaque, como na página) e
      Capa (um tom escuro da cor média da capa, que pesa mais as cores vivas que os cinzas, com a miniatura no
      canto; sem capa, verde-escuro). As aspas grandes usam a cor do destaque. "Mostrar 'Lighthouse'" põe o
      nome do app no rodapé (ligado por padrão). As escolhas não ficam guardadas.
    - O cartão (`QuoteCard`) é desenhado sempre em 540 pontos de largura, sem a escala de texto do sistema, e
      vira PNG a 2× pelo `RepaintBoundary.toImage`: a imagem é a mesma em qualquer tela. Literata e Noto Sans,
      as fontes do app. A letra começa pelo tamanho do trecho (curto, maior) e diminui até caber; acima de
      480 caracteres o trecho é cortado numa palavra, com reticências.
    - Onde vai (`QuoteSharer`): no Android, a folha de compartilhar do sistema (`share_plus`), com a imagem e
      o texto. No Linux não há folha de compartilhar: "Salvar imagem" grava em `<Imagens>/Lighthouse/`
      (a pasta de imagens do `xdg-user-dir`, senão `~/Pictures`), com o nome do livro e a hora, e o aviso
      traz "Abrir pasta". No navegador, a Web Share API com o arquivo onde ela aceita arquivos; onde não
      aceita, a imagem é baixada. "Copiar texto" copia `“trecho”` e, na linha de baixo, `— Título, Autores`.
    - Na TV não há (limite da plataforma): lá não se seleciona texto, e fazer e postar uma imagem não é coisa
      de controle remoto. O item some do menu quando `televisionProvider` é verdadeiro.
    - Testes: os goldens `quote_*.png` (cada estilo, com as fontes reais), `quote_sharer_test.dart` (nome do
      arquivo, texto) e cenários em `highlights.feature` (salvar no Linux e abrir a pasta; a nota no cartão e
      fora dele; copiar o texto; sem plugin ainda compartilha) e `phone.feature` (folha de compartilhar do
      Android). O PNG é conferido pelo cabeçalho: 1080 de largura, 1080 ou 1920 de altura.
- **L4 — Capa, ilhas, pesquisa e atalhos (feita):** inspirada no Play Livros, com a identidade do Lanterna
  (protótipo aprovado e camadas desenhadas em ASCII em [guides/reader-overlays.md](guides/reader-overlays.md)).
  - **Capa:** a primeira página do EPUB vinha em branco. A capa costuma ser um SVG com
    `<image xlink:href>`, e o pacote `html` guarda esse atributo como `AttributeName` (com namespace), não como
    texto; agora é lido pelo nome local. Quando o livro não abre na capa, a imagem que o manifesto indica
    (`properties="cover-image"` no EPUB 3, `<meta name="cover">` no EPUB 2) vira a primeira página. Destaques
    guardados antes disso andariam um caractere: ao abrir, cada um volta para as palavras que guardou
    (`realigned`, até 8 caracteres de distância) e a lista é salva de novo.
  - **Cartão da capa:** com duas páginas, ao lado da capa (onde ficaria a página da esquerda): autores,
    título, páginas, capítulos, tempo de leitura (1200 caracteres por minuto, `chapters.dart`), "Começar a
    ler" e "Sumário".
  - **Ilhas** no lugar das barras: título e capítulo atual (alto, à esquerda), ferramentas (alto, à direita:
    pesquisar, sumário, marcador, exibição, tela cheia, atalhos) e a **régua de capítulos** embaixo: um segmento
    por capítulo do nível de cima do sumário, da largura do capítulo; lido preenchido, o atual mais grosso;
    marcas das ocorrências da pesquisa e dos marcadores. Embaixo dela, capítulo e tempo restante nele (páginas,
    num PDF com sumário) e "Page x of y" com a porcentagem. Passar o mouse ou arrastar mostra a página naquele
    ponto (miniatura, capítulo, número). Em tela cheia com mouse, as ilhas somem depois de 3 s sem mexer o
    mouse e voltam ao mexer.
  - **Fita do marcador** pendurada no alto da página marcada, desenhada com a página (vira junto).
  - **Pesquisa** (Ctrl+F, `/` ou o botão): ignora maiúsculas e acentos latinos, dobrando o texto caractere por
    caractere (o lugar no texto dobrado é o mesmo no livro); até 500 resultados, agrupados por capítulo, com o
    trecho em volta. Escolher um vai à página e abre o navegador de ocorrências (Enter/F3, Shift volta, Esc
    fecha); no EPUB as ocorrências são marcadas na página. EPUB e PDF (o texto do PDF vem do PDFium, que não
    roda em testes de widget: coberto no teste de integração). Quadrinhos não têm.
  - **Atalhos:** G (ir para a página: número ou porcentagem), T (sumário), B (marcador), A (exibição); segurar
    `?` mostra a tecla de cada controle e das bordas.
  - **Toque:** as ilhas de cima viram uma faixa, a régua ocupa a largura, a pesquisa ocupa a tela; não há dicas
    de atalho nem o botão delas (sem teclado não há o que mostrar: limite da entrada).
  - O EPUB de teste agora abre na capa (4 páginas); os cenários que leem o texto usam
    "I read {'book-epub'} past its cover". Cenários novos em `test/scenarios/reader/tools.feature`.
- PDFium vem de `bblanchon/pdfium-binaries` (versão fixa `chromium/8125`), baixado no build pelo hook do
  `pdfium_dart`, sem conferência de hash.

**T1 — Temas por design system (feita).** O visual vem do `tokens.json` do Claude Design: o Lanterna vem
embutido, e outros temas podem ser colocados numa pasta do usuário, recarregados sem recompilar. A escolha de tema e
modo fica em Settings, e o player é sempre escuro. Detalhes, fluxo de modificação e a tabela de tokens estão em
[THEMES.md](THEMES.md). 
**T2 — Componentes do Lanterna (feita).** Button, foco, Badge, MediaCard e o player completo (ControlButton,
SeekBar com buffer, capítulos e prévia por trickplay, SettingsMenu com velocidade, UpNext, ±10 s). O vídeo de teste
ganhou capítulos, e o servidor de teste gera trickplay. Os detalhes estão em [THEMES.md](THEMES.md).

**I — Internacionalização.** Textos do app em português do Brasil (o padrão) e inglês, com o
`flutter gen-l10n` oficial: um arquivo ARB por idioma em `lib/l10n/` (`app_en.arb` é o modelo, com as chaves, as
descrições e os parâmetros; `app_pt.arb` tem as traduções, e `app_pt_BR.arb` só declara o locale, porque o
gen-l10n exige o idioma base). O código usa `context.l10n.<chave>`; a classe gerada fica em `lib/l10n/generated/`
(commitada, fora da análise). As traduções do próprio Material vêm do `material_ui`.
- **I1 (feita):** a base. O idioma fica no `Appearance` (Settings → Appearance → Language), guardado só depois de
  escolhido; até lá vale `defaultLanguageProvider` (pt_BR). Os testes sobrescrevem esse padrão com inglês, então os
  `find.text` e os `.feature` seguem em inglês. O `check.sh` roda o gen-l10n e falha se alguma chave do inglês não
  tiver tradução. Cenário `test/scenarios/settings/language.feature`.
- **I2 (feita):** os textos de todas as telas nos ARBs (~165 chaves). Os `Failure` não têm mais texto de tela: a
  tela os descreve pelo tipo (`describe(l10n)` em `lib/l10n/failure_text.dart`, um `switch` sobre a sealed class, então
  um tipo novo sem tradução não compila); o `detail` segue só no log. `formatRuntime`, `cardSubtitle`,
  `episodeNumber`, `trackLabel`, `qualityBadges` e `rateLabel` recebem o `AppLocalizations`. Plurais no ICU
  (temporadas, horas/minutos/segundos do leitor de tela, problemas de tema); "S1:E2" vira "T1:E2", "1.5×" vira "1,5×".
  Nos testes, `en` (test/support/fakes.dart) é o inglês para comparar com a tela: `find.text(failure.describe(en))`.
  Ficam fora: nomes de teclas (Esc, Shift+P), textos de protocolo e de log.
- **I3 (feita):**
  - `integration_test/features/portuguese.feature` roda o app real como instalado (pt_BR) e confere a home e as
    faixas de áudio em português.
  - Nomes de idioma: o servidor manda o rótulo da faixa em inglês ("Portuguese - AAC - Mono"). O app monta o seu a
    partir do código ISO 639 da faixa: o nome do idioma no idioma do app, e o título da faixa só quando não é só o nome
    do idioma ("Inglês · Comentário do diretor"). O formato ("AAC", "SRT") e "Forçada" vão no detalhe. Sem idioma
    conhecido, fica o rótulo do servidor. As listas de idioma de Configurações usam os mesmos nomes, em ordem
    alfabética sem acentos.
  - A tabela (`lib/l10n/language_names.dart`) é gerada por `tool/gen_language_names.py`: nomes do Unicode CLDR
    (versão fixa no script) para os códigos do `iso6392.txt` do servidor (B, T e de duas letras). Um idioma novo no
    app entra em `APP_LANGUAGES` do script.
Títulos, sinopses e gêneros vêm do servidor, no idioma dos metadados do Jellyfin: não são do app.

**A — Android (A1 e A2a feitas; A2b e A2c com o código feito, falta o aparelho; A2d planejada)**
Primeiro o layout de celular (A1), só depois a infraestrutura (A2). Por enquanto o celular só tem o tema **Prime**
(o padrão): o Lanterna continua como está no desktop, sem layout de celular, e os testes de celular usam o Prime.
Toda a A1 roda e se testa no Linux: as telas
dependem do tamanho da janela e do tipo de entrada, não do sistema operacional. Por isso não precisa de SDK do
Android, nem de emulador ou build de APK.

Ponto de partida: `WindowSize` (`lib/core/window_size.dart`, classes de largura do Material 3, mais `isShort`) já
existe e é usado em parte (barra do Prime, carrossel, cabeçalho do item, OSD, linhas de Configurações). Capturas a
360×800 e a 800×360 (Prime e Lanterna) mostraram o seguinte:
- Barra do Prime: as abas das bibliotecas não cabem e aparecem cortadas ("Sh") entre a busca e o perfil.
- Detalhes do item: o pôster ocupa a largura toda e enche a primeira tela, então o título e o Play ficam abaixo da
  dobra.
- Biblioteca: grade de 2 colunas com cards de largura fixa e muito espaço vazio. Deitado (800 de largura) também
  ficam só 2 colunas.
- Home deitada (360 de altura): o carrossel toma a tela inteira.
- Linhas da home: cards de 240 px e o espaço reservado para o hover (`ItemCard.hoverRoom`) desperdiçam espaço no
  celular.
- Mouse e teclado presumidos: o painel do card abre no hover, o card sobe no hover, um toque no vídeo pausa, o
  duplo toque alterna tela cheia, o volume aparece na OSD e o Esc volta.

Dois eixos, decididos em lugares diferentes:
- **Tamanho** (`WindowSize`): quantas colunas, onde fica a navegação, quanto a capa ocupa. Vale também no desktop
  com a janela estreita.
- **Entrada** (toque ou mouse): hover, gestos, alvos de toque, atalhos. Vem de `Theme.of(context).platform`
  (Android/iOS = toque). Os testes trocam com `debugDefaultTargetPlatformOverride` ou a variante
  `TargetPlatformVariant`, sem provider novo.

- **A1a, fundação e testes (feita):**
  - Testes: `usePhone` / `TestApp.openOnPhone` (`test/support/fakes.dart`) abrem o app como num Android: janela de
    celular (em pé ou deitado), barra de status, barra de gestos e o recorte da câmera (`PhoneInsets`), plataforma
    Android e escala de fonte. O `flutter test` usa Android por padrão; por isso o `TestApp` passou a rodar como
    Linux, e só o `usePhone` escolhe Android.
  - Toque ou mouse: `isTouch(context)` (`lib/core/touch.dart`, hoje `input_kind.dart`) segue a plataforma
    (`Theme.of(context).platform`). Botões do Material já ganham alvo de 48 px no Android
    (`materialTapTargetSize.padded`).
  - `test/features/phone/phone_layout_test.dart` passa em todas as telas, em pé e deitado:
    - nenhum texto ou ícone fica sob a barra de status, o recorte ou a barra de gestos (o que rola pode passar sob a
      barra de gestos);
    - os alvos de toque seguem a diretriz do Android (`androidTapTargetGuideline`);
    - nada transborda com fonte 1,3×.
  - Áreas seguras:
    - Biblioteca, item, busca, Configurações e login ficam fora do recorte lateral e rolam por baixo da barra de
      gestos.
    - Na home do Prime, o carrossel vai de ponta a ponta, mas a legenda e as linhas começam depois do recorte.
    - A barra flutuante soma a barra de status à sua altura (`FloatingTopBar.extentOf`): antes ela espremia o
      conteúdo em 40 px.
  - Fonte grande: a legenda dos cards mede a altura com a fonte do usuário (`ItemCard.textHeightOf`), com 48 px de
    mínimo, então o desktop não muda.
  - Alvos de toque no modo toque:
    - A barra de progresso do player tem 48 px de altura para pegar, com a mesma aparência.
    - A marca, a busca e o perfil da barra do topo têm 48 px.
    - O carrossel se desliza; os pontos viram só indicadores e o leitor de tela o rola como lista.
  - No celular, o campo de busca inline não cabia e transbordava; a A1b tirou a busca da barra do topo abaixo do
    desktop.
  - Voltar do sistema (cenários `browse/phone_navigation`, `player/touch`, `reader/phone`) faz o que o Esc faz:
    - no player, sobe um nível no menu, fecha o menu e só então sai, salvando o ponto de retomada;
    - no leitor, fecha o sumário antes de sair;
    - com o campo de busca da barra do topo aberto (tablet deitado), fecha o campo antes de sair da home.
    - Antes, o `PopScope(canPop: false)` da tela passava na frente da gaveta e do menu e fechava a tela inteira.
  - Pendente para a A1d: no toque, a prévia da barra de progresso continua na tela depois de soltar o dedo (no mouse
    ela some quando o ponteiro sai).
- **A1b, navegação (feita):** `BrowseFrame` (`home/presentation/browse_navigation.dart`) envolve a home e as
  páginas de biblioteca do Prime.
  - Celular (compact): `NavigationBar` embaixo com Início, Bibliotecas, Buscar e Perfil.
  - Tablet e celular deitado (medium): `NavigationRail` à esquerda, com os mesmos destinos. O trilho fica fora do
    recorte da câmera.
  - Desktop (expanded ou mais): nada muda, as abas continuam na barra do topo.
  - Abaixo do desktop, a barra do topo mostra só a marca e o título da página (o nome da biblioteca, ou
    "Bibliotecas"); as abas, a busca e o perfil saíram dela.
  - Bibliotecas: página nova (`/libraries`, `LibrariesScreen`) com as bibliotecas em grade. Abrir uma deixa
    Bibliotecas marcado na navegação.
  - Buscar abre a página de busca. Perfil abre uma folha (`ProfileSheet`) com quem está conectado, o modo do tema,
    Configurações e Sair, os mesmos itens (e chaves) do menu do desktop.
  - Cenários em `test/scenarios/browse/phone_navigation.feature`.
- **A1c, telas de navegação (feita):** testes em `test/features/phone/browse_layout_test.dart`; o toque longo e o
  carrossel em `test/scenarios/browse/touch.feature`.
  - Margens: `WindowSize.margin` (16 px no celular, 24 acima, como no Material 3).
  - Home:
    - No celular, os cards das linhas têm 75% da largura (cerca de 3 pôsteres à vista).
    - No toque, as linhas não reservam a folga do hover (`ItemCard.hoverRoom`).
    - Em janela baixa (celular deitado), o carrossel tem 80% da altura e a legenda fica enxuta (título numa linha,
      sem sinopse), então a primeira linha aparece embaixo.
  - Biblioteca: no celular, cards de até 120 px, o que dá 3 colunas.
  - Item: no celular e em janela baixa, o pôster fica pequeno ao lado do nome e dos dados, e os selos e a sinopse vão
    para baixo, de largura total. O Play fica na primeira tela, em pé e deitado.
  - Busca: as linhas por tipo continuam (rolagem horizontal, comum no celular), com os cards menores das linhas.
  - Configurações: o "Abrir pasta" já só aparecia no Linux. Linhas sem texto de ajuda não ficam mais centralizadas no
    celular.
  - Cards no toque: o toque longo abre `CardActions`, uma folha com a ação principal, "marcar como visto" e
    Detalhes, com as regras do painel do hover (`cardMainAction`, `setWatched`). Com o mouse, nada muda.
- **A1d, player e leitor no toque (feita):** cenários em `test/scenarios/player/touch.feature`.
  - Player no toque (vídeo):
    - Um toque mostra ou esconde os controles e não pausa. O play/pausa é o botão da fileira de transporte, e o botão
      central aparece com o vídeo pausado.
    - Duplo toque na metade esquerda volta 10 s; na direita, avança 10 s.
    - Sem botão de volume, que fica com as teclas do aparelho.
    - A prévia da barra de progresso some ao soltar o dedo.
    - A legenda e o card "A seguir" sobem o que os controles cresceram: 32 px da barra de progresso no toque, e a
      segunda fileira no celular. O card não considerava essa fileira.
    - Com o mouse e na música, nada muda (um toque pausa; duplo toque, tela cheia).
  - O botão de tela cheia continua; no Android ele vira modo imersivo na A2.
  - Leitor: já era guiado pelo toque. As barras de cima e de baixo respeitam as áreas seguras e os alvos de toque
    (`phone_layout_test`). O modo de duas páginas na paisagem continua com a L.
- **Pronto (A1 feita):**
  - No celular em pé e deitado e em modo toque:
    - `test/features/phone/` (widget tests) cobre o layout, que é medida: áreas seguras, alvos de toque, fonte
      grande e o que cabe na primeira tela;
    - os cenários cobrem o comportamento: a navegação e o voltar do sistema, o toque longo, o carrossel e o player.
      `Given the app runs on a {'phone'}` (`TestApp.runOn`, `TestDevice`) faz o `When` seguinte abrir o app no
      celular, em Prime.
  - Nada mudou no desktop: os cenários e os testes de integração seguem verdes. A única mudança neles é o passo
    `i_press`, que envia as teclas como Android.

**A2, infraestrutura (planejada):** o app de verdade no Android. Quatro etapas, como na A1; cada uma termina num
aparelho, não só nos testes.

Decisões:
- Distribuição: APK assinado no GitHub Releases, ao lado do AppImage, e a Play Store (decidido em 2026-12-29; antes
  era "sem Play Store por enquanto"). A mesma chave assina os dois, para um atualizar o outro.
- `applicationId`: `io.github.megalexandre.lighthouse`. Não muda depois da primeira instalação publicada.
- minSdk 24 (o padrão do Flutter 3.50). ABIs: arm64-v8a para os aparelhos e x86_64 para o emulador. Um APK por ABI,
  porque o libmpv pesa dezenas de MB em cada uma.
- Teste à mão: emulador no dev container (`tool/emulator.sh`), com o `/dev/kvm` do host. Onde não há KVM, emulador no
  host (Android Studio):
  - O adb do container fala com o servidor adb do host: `adb -a nodaemon server start` no host e
    `ADB_SERVER_SOCKET=tcp:host.docker.internal:5037` no container.
  - O emulador do host alcança o servidor de dev em `http://10.0.2.2:8096`, que é a porta publicada no host.
- Áudio em segundo plano entra na A2 (A2c): sem ele, a música para quando a tela apaga.

Achados no código, que no Android quebram sem erro visível:
- `ClientInfo.device` usa `Platform.localHostname`, que no Android é `localhost`. Esse é o nome na lista de
  dispositivos do servidor; tem que vir do modelo do aparelho.
- `defaultLogDirectory` lê `XDG_DATA_HOME`/`HOME`, que não existem no Android, e o app abriria sem arquivo de log.
- `NativeAppWindow` usa o `window_manager` 0.7, que é FFI sem implementação Android.
- O Android 9+ bloqueia HTTP sem TLS, e o `dart:io` (dio) respeita esse bloqueio: um servidor `http://` na rede
  local não conectaria.
- O backup automático do Android restauraria o `device_id` em outro aparelho, e dois aparelhos com o mesmo
  DeviceId fazem o Jellyfin revogar tokens.
- O mpv roda com `tls-verify=yes`, e no Android o ffmpeg pode não achar as CAs do sistema: o vídeo por HTTPS
  falharia com a API funcionando.
- "Abrir pasta" dos temas (`xdg-open`) já é só do Linux, mas no Android a pasta é privada do app.

- **A2a, o app abre no Android (feita):** conferido num celular com o APK de release arm64: entra no servidor de
  dev por `http://`, reabrir o app mantém a sessão, abre PDF, CBZ e EPUB (com a virada de página), e um vídeo toca
  com troca de áudio e legenda (media_kit, `media_kit_libs_android_video` 1.3.8).
  - O que saiu:
    - `android/` com `applicationId` `io.github.megalexandre.lighthouse`; no manifest, `INTERNET` (o template só
      pedia no debug e no profile, e o release não falaria com o servidor), HTTP sem TLS, o domínio `sharedpref`
      inteiro fora do backup e da transferência entre aparelhos (só o `flutter_secure_storage` mora lá), o nome
      "Lighthouse" e o ícone do Linux.
    - `ImmersiveAppWindow` (`core/window.dart`); `appLogDirectory()` (`core/log.dart`); o nome do aparelho vem do
      canal `lighthouse/device` (`MainActivity.kt`): o nome dado ao celular nas configurações, senão `Build.MODEL`.
    - O "Abrir pasta" dos temas já era só do Linux; temas, leitor e aparência já usavam o `path_provider`.
  - Achados:
    - O lint do release (`lintVital`) quebra dentro do próprio lint (AGP 9.3.1) ao ler o Javadoc do
      `url_launcher_android`. Desligado só nos plugins (`android/build.gradle.kts`); o do app continua.
    - Um plugin compila contra a platform 35, que o Gradle instalaria no SDK da imagem e se perderia no rebuild:
      está no Dockerfile.
    - O primeiro build leva ~20 min (Gradle ~2,6 GB em `~/.gradle`, volume próprio). O media_kit baixa o libmpv
      do GitHub durante o build.
    - Tamanho: debug x86_64 147 MB; release arm64 75,6 MB, dos quais ~28 MB são as bibliotecas x86_64 e armv7 que
      o media_kit embute mesmo com `--target-platform`. O APK por ABI da A2d resolve.
  - O plano original, para referência:
    - Prova primeiro, antes do resto: `flutter create --platforms=android`, `media_kit_libs_android_video` e um vídeo
      tocando no emulador. Ela mede o media_kit com o Flutter 3.50 e o Impeller, e o tamanho do APK. Se o media_kit
      não funcionar, o resto do plano muda.
    - Android SDK no dev container: cmdline-tools, platform, build-tools e o NDK que o Flutter pedir, fixados no
      Dockerfile como o Flutter.
    - `AndroidManifest`/recursos:
      - `network_security_config` que permite HTTP sem TLS, para servidores na rede local;
      - `dataExtractionRules`/`fullBackupContent` que deixam o armazenamento seguro fora do backup;
      - nome, ícone e `applicationId`.
    - Código:
      - `AppWindow` do Android: tela cheia = modo imersivo (`SystemChrome`); o `window_manager` só no desktop.
      - Log em `getApplicationSupportDirectory()/logs` fora do Linux.
      - Nome do aparelho pelo modelo (`Build.MODEL`).
      - Settings: sem "Abrir pasta" dos temas no Android; importar um tema fica para depois.
    - Conferir no aparelho: `flutter_secure_storage` (Keystore; sessão e DeviceId sobrevivem a reabrir),
      `path_provider`, o `FileKeyValueStore` do leitor, o pdfrx/PDFium e o shader da virada de página.
    - Pronto quando: o APK de debug instala no emulador, entra no servidor de dev por `http://`, navega e abre PDF,
      CBZ e EPUB. Reabrir o app mantém a sessão.
- **Leitor no celular (feito, entre a A2a e a A2b):** pedido depois de usar o APK da A2a.
  - Duas páginas nunca numa tela pequena (`WindowSize.compact` ou baixa, o celular em pé ou deitado), nem com
    "Duas páginas" escolhido: ficariam pequenas demais para ler. A escolha fica salva e volta a valer num tablet ou
    no desktop.
  - Tela cheia no toque: a folha é a tela inteira, de borda a borda, sem mesa em volta (com duas páginas, num tablet,
    continua o livro aberto sobre a mesa). Num EPUB o texto desvia da câmera e das barras do sistema (`keepClear`) e a
    linha tem no máximo 640 px; um PDF ou quadrinho aparece o maior que couber, sem corte, com o papel em volta. Isso só quando a página, do maior
    tamanho que couber, tem pelo menos 75% da largura da tela (`SheetShape.spansScreen`: o celular em pé); numa tela larga (o
    desktop em tela cheia, o celular deitado) a folha seria muito mais larga que a página, e a virada nascia na borda
    da tela, fora do desenho: a página fica na forma dela, sobre a mesa, a maior que couber. O EPUB também (a forma
    de livro, 0,55 a 0,72, como na janela): um mangá em EPUB, com uma imagem por página, virava da borda da tela.
    Exceção: o EPUB numa tela pequena (o celular deitado) continua na tela inteira, porque uma página em forma de
    livro ali ficaria estreita demais para as linhas.
  - A regra é uma só para todos os formatos (`SheetShape`, em `presentation/sheet_shape.dart`, função pura com
    testes): cada página tem uma forma, a própria (a de um PDF ou quadrinho, a imagem que é uma página inteira num
    EPUB, uma página dupla) ou, no texto de um EPUB, a da folha diagramada. Uma página da forma da tela vira a tela
    inteira; uma bem mais estreita fica sobre a mesa. Assim uma página dupla (duas páginas escaneadas como uma) numa
    tela larga ocupa a tela inteira, num CBZ, PDF ou EPUB, e a página simples seguinte volta à mesa. Só o que é
    estritamente do EPUB fica nele: reconhecer a página-imagem (uma imagem sozinha no capítulo, ou do tamanho da
    página: `EpubPage.picture`) e desenhá-la na forma dela, inteira (`pageHasOwnShape`, `pageAspectRatio`). O texto
    continua diagramado na mesma folha de livro de página a página, seja qual for a página mostrada (`textFills`).
  - **Forma do livro, não de cada página:** scans quase nunca têm o mesmo recorte, e a folha na forma de cada página
    mudava de tamanho a cada virada. Ao abrir o livro (no EPUB, quando ele é diagramado, antes da primeira página
    aparecer) as páginas de forma própria se dividem em simples (mais altas que largas) e duplas, e cada grupo ganha
    uma forma só, a mediana das suas (`BookShapes`, em `sheet_shape.dart`): uma capa de outro recorte não a desloca.
    A folha só muda entre uma página simples e uma dupla. A posição de cada página na folha também é decidida antes
    de ela ser desenhada (`placePage`), a mesma para a página parada e para a imagem da virada: uma página de recorte
    próximo ao do livro (até 6% de diferença, `maxPageTrim`) preenche a folha inteira, aparando esse pouco da
    margem, como a gráfica apara a sangria; uma bem diferente (a dupla na metade de um livro aberto) fica inteira, no
    meio. Antes, cada uma cabia inteira do seu jeito: a de recorte um pouco mais largo ficava um pouco mais baixa, e o
    desenho subia e descia a cada virada. Com duas páginas lado a lado, o livro aberto é
    sempre de páginas simples (a dupla cabe na sua metade), e o `auto` decide entre uma e duas pela página simples
    do livro, não pela mostrada: uma página dupla no caminho não troca o layout. Vale para CBZ, PDF e as
    páginas-imagem de um EPUB (mangá em EPUB). Cenários em `full_screen.feature` e `layout.feature`.
  - **Mangá em EPUB, lido como quadrinho:** um EPUB que só tem imagens desenháveis, e nada mais
    (`EpubBook.isPictureBook`), abre como quadrinho, cada imagem uma página: tanto o de layout fixo, um capítulo
    por imagem (a imagem dentro de um `<svg>` conta), quanto o que o Calibre faz de um PDF, todas as imagens num
    capítulo só, cada uma depois de uma âncora (p1, p2...; o sumário aponta para elas). Abre como
    quadrinho (`EpubComicDocument`, escolhido em `zipBookDocument`, o mesmo nos testes): páginas e formas
    conhecidas ao abrir, sem diagramar nem repaginar quando a janela muda, zoom, imagem decodificada no tamanho
    mostrado, opções de quadrinho em Exibição (layout, direção). O que decide é o conteúdo, não
    `rendition:layout`: um livro de layout fixo com texto próprio perderia o texto como imagem, e segue EPUB. O
    arquivo não é convertido: o servidor e os outros clientes continuam vendo um EPUB, e as posições ficam na
    escala dele (a fração dos caracteres, uma imagem conta um; `fractionOf`/`pageAt` como o EPUB diagramado), assim
    como o sumário (o nav ou o NCX). A direção vem do próprio arquivo, como o `ComicInfo.xml` de um CBZ: o
    `page-progression-direction="rtl"` do spine. Cenários em `zoom.feature` e `direction.feature`.
    Cenário com CBZ e EPUB em `full_screen.feature`. As barras do
    leitor vêm por cima dela. O livro já abre sem barras (enquanto carrega, ou se falhar, as do Android ficam); o toque
    no meio mostra e esconde as do leitor e as do Android juntas (`AppWindow`, modo imersivo); sair do livro devolve
    as barras. A faixa da câmera faz parte da tela (`windowLayoutInDisplayCutoutMode`; antes do Android 15 ela ficaria
    preta sem as barras). As margens das barras do sistema guardam o maior valor visto
    em cada orientação, então esconder as barras não move a página: num EPUB, mover a página repaginaria o livro.
  - No desktop, a mesma tela cheia: F11, F ou o botão da barra do topo (Esc sai dela antes de sair do livro). A
    página vira a tela inteira como no celular, e as barras somem ao entrar e voltam por cima com um clique no meio.
    Fora da tela cheia, a margem fixa para as barras, como antes. O botão também existe no toque (esconde as barras,
    como o toque no meio). Cenários em `test/scenarios/reader/full_screen.feature`.
  - Cenários em `test/scenarios/reader/phone.feature`.
- **A2b, reprodução (código feito; falta conferir no aparelho):**
  - O que saiu:
    - Decodificação: `hwdec=mediacodec,mediacodec-copy` no Android (o mpv do APK aceita lista). No emulador continua
      `no`, a escolha do media_kit.
    - HTTPS: o ffmpeg do libmpv do Android usa mbedTLS, que não conhece as CAs do sistema. A `MainActivity` escreve
      as do `AndroidCAStore` num PEM no cache, uma vez por execução, e o mpv o recebe em `tls-ca-file`
      (`core/system_certificates.dart`). Só as do sistema, como o `dart:io`. `tls-verify` segue ligado: sem o arquivo,
      o vídeo por HTTPS não toca, mas o token não vaza.
    - Vídeo no toque: em paisagem e tela cheia até a última tela do player fechar (`AppWindow.hold`,
      `PlayerFullscreenNotifier.enterVideo`); o próximo episódio continua como o usuário deixou. O botão de girar
      (`PlayerScreen.turnButton`, só no toque) alterna paisagem e retrato durante o vídeo. Ao soltar, volta primeiro à
      orientação de antes e só depois libera: com a rotação automática desligada, o Android mantinha a tela deitada.
      Música não mexe na orientação. A tela acesa no vídeo já vinha do media_kit_video; no leitor é `AppWindow.staysOn` (wakelock_plus).
    - DeviceProfile: igual, por enquanto.
  - Conferir no aparelho:
    - um HEVC 1080p com `hwdec-current=mediacodec` (ou `-copy`) no log, com troca de áudio e legenda;
    - o ponto de retomada no servidor;
    - um vídeo por HTTPS com certificado público. O ffmpeg desiste se um só certificado do PEM não puder ser lido
      pelo mbedTLS; se for o caso, filtrar o que falhar;
    - a superfície volta depois de o app ir para segundo plano.
- **A2c, áudio em segundo plano (código feito; falta conferir no aparelho):** cenários em
  `test/scenarios/player/background.feature`.
  - Pacotes: `audio_service` (serviço, notificação, botões) e `audio_session` (foco), em vez de um canal próprio. A
    `MainActivity` estende `AudioServiceActivity`, senão o plugin subiria um segundo motor do Flutter.
  - O que saiu:
    - Troca de faixa no `PlayerController` (`playInstead`), na mesma tela e no mesmo mpv. Antes a tela trocava de
      rota, e com a tela do celular apagada o Flutter não desenha frames: o álbum pararia na primeira faixa. Vale
      também no desktop. Episódios continuam trocando de rota.
    - Música abre sem vídeo (`PlayerEngine.open(video: false)`): a capa embutida ganharia uma superfície, e o
      media_kit faz um seek quando o Android a toma de volta.
    - `MediaControls` (notificação e tela de bloqueio; a interface serve ao MPRIS na F5+) e `AudioFocus`, com
      implementações vazias no Linux; `SystemMedia` liga os dois a uma reprodução.
    - Foco: uma ligação pausa e, no fim, a música volta (o vídeo só se o app estiver na frente); outro app tocando
      ou o fone desconectado pausam de vez; a pausa à mão durante a ligação vale.
    - O serviço fica em primeiro plano também em pausa: do Android 12 em diante não dá para voltar a ele do segundo
      plano, e é o que retomar depois de uma ligação faria.
    - Dispensar a notificação, ou tirar o app dos recentes, pausa e guarda o ponto.
    - Vídeo pausa em segundo plano (o `Video` do media_kit já fazia) e não tem notificação.
  - Conferir no aparelho: um álbum até o fim com a tela apagada, a notificação troca de faixa (com a capa e o ícone
    no build de release), uma ligação pausa e retoma, o fone desconectado pausa, e os reportes chegam ao servidor
    com a tela apagada.
- **Gestos no player (código feito; falta conferir no aparelho):** pedido depois de usar o APK, no modelo do app
  Android do Jellyfin (`PlayerGestureHelper.kt` do jellyfin-android, lido como referência). Cenários em
  `test/scenarios/player/swipes.feature`.
  - No toque, deslizar para cima ou para baixo: na metade esquerda o brilho, na direita o volume. Deslizar 60% da
    altura vai de zero ao máximo. Para os lados, avançar ou voltar: um minuto para meia largura, três para a largura
    inteira, passos finos nos gestos curtos (`swipeSeekOffset`). O salto acontece quando o dedo solta (um só pedido
    ao servidor), e enquanto isso a tela mostra "+1:00" e "1:30 / 45:00". O gesto é de um tipo ou outro, decidido
    pelos primeiros movimentos (um eixo com o dobro do outro).
  - Gestos que começam a menos de 48 px de uma borda, ou dentro das áreas de gesto do sistema, são do Android
    (voltar, notificações).
  - Volume: o do sistema (`STREAM_MUSIC`, o das teclas do celular), sem o controle do Android na tela. Brilho: só o
    da janela do app (`screenBrightness`), nunca a configuração do sistema; volta ao do aparelho quando o player
    fecha. Pelo canal `lighthouse/device` (`core/device_levels.dart`, `MainActivity.kt`).
  - Configurações, no toque: "Deslizar para brilho e volume" e "Deslizar para avançar e voltar", ligados por padrão,
    guardados neste aparelho.
  - Desktop: avançar e voltar já são as setas; a roda do mouse sobre o vídeo muda o volume (o do mpv), como as setas
    para cima e para baixo. O brilho fica de fora: a janela de um app no Linux não controla o brilho da tela.
  - Fica para depois: segurar o dedo para acelerar e a pinça para preencher a tela.
  - Conferir no aparelho: o volume acompanha as teclas, o brilho volta ao sair do player, e o gesto de voltar do
    Android e a cortina de notificações continuam funcionando sobre o vídeo.
- **Painel lateral do player (código feito; falta conferir no aparelho):** como o do Stremio. Cenários em
  `test/scenarios/player/side_panel.feature`.
  - Num episódio, os episódios da série numa roleta vertical (`osd/episode_wheel.dart`; protótipo aprovado antes,
    "Lighthouse — roleta de episódios"): uma faixa fixa no meio, em `osd-accent`, e o episódio dentro dela em
    destaque (miniatura maior, opaco, botão de play); os vizinhos menores, mais apagados e inclinados como num
    tambor. Corre por todas as temporadas em ordem; em cima, o nome da temporada da faixa, "Episódio N de M" e ‹ ›
    para o começo da temporada anterior ou seguinte. Tudo que move a roleta anda episódios inteiros e para sempre
    com um na faixa: cada volta da roda do mouse é um (a roda não chega ao volume), as setas ↑ ↓ (e PageUp/PageDown,
    cinco), os botões ↑ ↓ embaixo (só com mouse), e arrastar (dedo ou mouse) acompanha e, ao soltar, encaixa no
    mais perto, levado um pouco pelo impulso; um arrasto de verdade anda ao menos um. Tocar num vizinho o traz à
    faixa; tocar no da faixa (ou Enter/Espaço) o reproduz pelo mesmo caminho do Próximo (guarda o ponto antes), e
    o que já toca só fecha o painel. Abre com o que toca na faixa. Cada episódio fora da faixa é uma linha
    pequena: miniatura com o progresso, número e nome numa linha, duração, marca de assistido; o que toca diz
    "Reproduzindo".
  - O episódio na faixa vira um cartão mais alto (protótipo "Roleta de episódios — protótipo"): miniatura maior,
    "T3:E5", duração e ano, nota e classificação, o estado ("Reproduzindo", "Restam 12min" ou "Assistido"), o
    nome em duas linhas, três linhas da sinopse e um botão com o que o toque faz: Reproduzir, Continuar, Assistir
    de novo ou Voltar ao vídeo. Continuar começa de onde parou (`resumePosition`, como o Play da página do
    item); antes o painel sempre tocava do começo. O cartão tem altura fixa, medida no tamanho de texto do
    usuário (`PanelWheel.extents`), e os vizinhos se afastam para caber; ao girar, a linha cresce até o tamanho
    do cartão. Painel baixo (celular deitado): cartão sem sinopse nem botão (o toque no cartão reproduz). A
    roleta de capítulos continua com as linhas do mesmo tamanho. A lista vem do mesmo `seriesEpisodesProvider`
    do Próximo/Anterior (que já pede a sinopse): um pedido só.
  - O protótipo também tem o celular em pé (vídeo em cima, roleta sempre embaixo). Fica para depois: hoje o vídeo
    no celular sempre roda deitado e em tela cheia, e isso pede um modo em pé do player.
  - Num filme com dois capítulos ou mais, os capítulos na mesma roleta (`osd/panel_wheel.dart` é a roleta; a de
    episódios e a de capítulos, `osd/chapter_wheel.dart`, só dizem o que vai nela): nome (ou "Capítulo N") e
    início, em cima "Capítulo N de M". Abre com o capítulo atual na faixa e depois fica parada onde foi deixada: a
    marca "Reproduzindo" acompanha a posição, a roleta não (girar sozinha tiraria do lugar o que a pessoa estava
    olhando). Tocar num vizinho o traz à faixa; tocar no da faixa (ou Enter) pula para ele, e no que toca volta ao
    começo dele; o painel fica aberto. A miniatura é o quadro do trickplay no início do capítulo
    (`TrickplayThumbnails.still`, uma imagem própria: a barra de tempo guarda só três tiles), carregadas da faixa
    para fora. Sem trickplay, um ícone. As imagens de capítulo do próprio Jellyfin (extraídas pelo servidor, se
    configurado) ficam para depois.
  - Sem painel: filme com menos de dois capítulos, e música (as faixas do álbum ficam para depois).
  - Abre pelo botão da barra (Episódios ou Capítulos) ou C; fica à direita, por cima do vídeo, com cerca de 42% da
    largura entre 300 e 400 px. Fecha no X, num clique fora, com Esc ou o voltar do Android, antes de sair do
    player. Os controles ficam visíveis enquanto ele está aberto, e os gestos de deslizar param (o clique fora
    cobre o vídeo). No teclado, as setas giram a roleta e Enter escolhe; ao fechar,
    as teclas voltam ao player.
  - Igual no desktop e no Android (no celular, sempre em paisagem); só muda a entrada.
- **Bloqueio dos controles (código feito; falta conferir no aparelho):** no modelo do app Android do Jellyfin,
  contra toques sem querer (bolso, palma da mão, criança). Cenários em `test/scenarios/player/lock.feature`; no
  app de verdade, `integration_test/features/player_controls.feature` (uma tecla não chega ao mpv, segurar o
  cadeado com o mouse desbloqueia).
  - Um cadeado aberto na barra de baixo: no toque, o primeiro botão à esquerda (como no app Android do Jellyfin);
    com mouse, o último à direita (lá a esquerda é do play). No vídeo e na música; no celular de pé, onde a última linha está cheia, abre a linha do play (centralizado no que sobra). Bloquear fecha o menu e o painel lateral e esconde os controles; na música ficam a capa, o
    título e o tempo, só de olhar. O Próximo continua sozinho, e o item seguinte abre bloqueado; o cartão do
    Próximo fica escondido.
  - Bloqueado, um toque no vídeo (ou mover o mouse, ou qualquer tecla) mostra só um cadeado fechado por uns 3 s,
    no canto de cima à direita, 48 px abaixo do topo, como no app Android do Jellyfin: do outro lado da tela do
    botão que bloqueou, para um toque duplo não bloquear e desbloquear.
  - Desbloquear é segurar o cadeado: um anel em volta (`accent` sobre `osdSurface`) se completa em 1 s;
    soltar antes faz o anel voltar e nada acontece; completo, desbloqueia (com uma vibração curta no Android) e os
    controles voltam. No desktop, segurar o botão do mouse sobre o cadeado, ou Enter ou Espaço com ele focado
    (qualquer tecla o mostra já focado).
  - Bloqueado, nada responde:
    - na tela: toques, toque duplo, deslizar (brilho, volume, avançar), clique e roda do mouse, e todas as teclas
      do `PlayerKeys` (as de mídia do desktop incluídas);
    - o voltar do Android e o Esc só mostram o cadeado, não saem do player;
    - a sessão de mídia (`SystemMedia`) ignora os comandos: fone Bluetooth, teclas de mídia, notificação;
    - a notificação da música mostra só o título e a capa, sem botões, e os devolve ao desbloquear;
    - as teclas de volume do celular: o `MainActivity.kt` as segura enquanto estiver bloqueado
      (`setLocked` no canal `lighthouse/device`), só com o app na frente.
  - Limite da plataforma: a cortina de notificações, o botão liga/desliga e o gesto de início são do Android; com a
    tela apagada, só a notificação e o fone agem, e por isso ela também bloqueia.
  - O bloqueio vale para as telas do player (`playerLockProvider`, que as conta como o `playerFullscreenProvider`):
    o próximo episódio abre bloqueado, mostrando o cadeado; fechar o player (o fim da fila) desbloqueia. Não é
    guardado.
  - Bloqueado, não há janela flutuante: o player retira a oferta, e ir para o início do Android pausa o vídeo,
    como sem ela; os botões de um PiP já aberto são ignorados. O aviso de conexão perdida continua na tela, com
    os botões esperando o desbloqueio.
  - Código: `playerLockProvider` (`player_carry_over.dart`) segura as teclas de volume
    (`DeviceLevels.holdVolumeKeys`, `dispatchKeyEvent` no `MainActivity.kt`) e é seguido pelo `SystemMedia`
    (`locked`: ignora os comandos; `PlayingState.locked`: a notificação sem botões nem barra de tempo). Na tela,
    `_PlayerViewState` esconde os controles e mostra o cadeado por 3 s a cada toque, tecla, movimento do mouse ou
    voltar; `PlayerSwipes(enabled:)` desliga os gestos sem reconstruir o vídeo. O botão e o cadeado com o anel
    ficam em `osd/lock.dart` (`PlayerScreen.lockButton`, `PlayerScreen.unlockButton`).
  - Fica para depois: abrir a música já bloqueada (opção em Configurações).
  - Conferir no aparelho: o voltar por gesto, a palma da mão sobre o vídeo, as teclas de volume, a notificação da
    música com a tela apagada e o fone Bluetooth.
- **Pausado, o centro pula e retoma (feito):** pedido depois de usar o app. Pausado, o meio da tela mostra
  o play grande (80 px, `osd-surface` translúcido, `osd-accent` sob o mouse); no toque, −10 s e +10 s ao lado
  (`CenterSeekButton`: discos de 56 px em `osd-surface`), embaixo do dedo. Com mouse eles já estão na barra, e
  repetir no meio só cobria a imagem. Tocando, somem. Cenários em
  `test/scenarios/player/on_screen_controls.feature`.
- **Player redesenhado (feito):** protótipo aprovado antes. Ícones próprios (`lib/widgets/player_glyph.dart`:
  grade de 24, traço de 1,75 com pontas redondas, cheios só os de reprodução), desenhados em código, sem
  dependência nova. O tempo nas pontas da barra de progresso (o que passou à esquerda, o que falta à direita, com
  "−"). Com mouse o play vem primeiro e maior, depois anterior, −10, +10, próximo e o volume; no toque a ordem
  simétrica fica, o play no meio. Só o selo da resolução na barra: como o stream vem (reprodução direta,
  transmissão direta, convertendo) foi para o painel de configurações, onde não assusta. O botão de legendas
  aparece também com só faixas de áudio para escolher (abre o áudio). Na barra de cima o nome do episódio vem
  primeiro, maior; "Série · T1:E3" embaixo.
- **Barra de progresso no rodapé (feito):** pedido depois de comparar com o player web do Jellyfin; protótipo
  aprovado antes. Os botões sobem e a barra de progresso fica embaixo deles, na borda, com o tempo nas pontas; com
  mouse ela tem 24 px de altura para pegar (antes 16), e a margem de baixo diminuiu o mesmo tanto, então a legenda e
  o "A seguir" ficam onde estavam. No celular em pé a barra continua acima dos botões: na borda de baixo, arrastar
  nela esbarraria nos gestos de início e voltar do Android; deitado, ela segue o desktop. O volume deixou o slider
  do Material por uma barra no estilo da de progresso (`osd/volume_bar.dart`): 140 px (antes 100), a altura da
  fileira para pegar, a porcentagem por cima ao passar o mouse, e a roda do mouse sobre ele ou o botão de mudo muda
  5%. Ao lado, "Termina às 21:52" (na velocidade atual; some em janela estreita). Cenários em
  `test/scenarios/player/on_screen_controls.feature` e `touch.feature`.
- **Tela de pausa (feito):** pausado por 5 s (`PauseScreen.after`), a imagem escurece e aparece o que está
  tocando: série, nome, número, ano, duração, quanto falta e a sinopse; num episódio, os 3 seguintes da série
  (passando para a temporada seguinte; no último, nada) e "Todos os episódios", que abre o painel lateral. Num
  filme com marcas de capítulo (duas ou mais), os 3 capítulos seguintes, com a imagem do trickplay do começo de
  cada um, e "Todos os capítulos"; escolher um vai até ele e volta a tocar. Sem capítulos (ou depois do último),
  só o texto. Os controles somem por cima dela e voltam com o mouse (ou um toque), sem tirá-la; tocar de
  novo tira. Não aparece com menu ou painel abertos, bloqueado ou flutuando. Janela baixa (celular deitado):
  sem a sinopse e sem a fileira. Igual no desktop e no Android. Cenários em
  `test/scenarios/player/pause_screen.feature`.
- **Janela flutuante do player (código feito; falta conferir à mão):** o vídeo encolhe para uma janela pequena por
  cima das outras, só com a imagem ("picture in picture"), e volta. Cenários em
  `test/scenarios/player/floating.feature`.
  - Entra pelo botão na barra de baixo (ao lado da tela cheia) ou pela tecla I (a do miniplayer do YouTube; não
    existe no `keyboard.json`). Só vídeo: a música não tem. Continua no episódio seguinte, como a tela cheia
    (`playerFloatingProvider`, que conta as telas do player como o `playerFullscreenProvider`); fechar o player
    devolve a janela.
  - `FloatingWindow` (`lib/core/floating_window.dart`), uma por plataforma; a janela diz quando flutua e quando
    para (eventos), porque no Android o sistema decide também. Formato: largura / altura do stream de vídeo que o
    servidor descreve (16:9 se não diz).
  - Desktop: a própria janela, sem barra de título, sempre no topo, 480 px de largura, no canto de baixo à
    direita de onde estava (`window_manager`). Sai da tela cheia para flutuar e volta a ela depois. Por cima da
    imagem, ao passar o mouse (ou pausado): voltar à janela e fechar em cima, −10 s, play/pausa e +10 s no meio.
    Arrastar move a janela, um clique pausa, um clique duplo, I ou Esc devolvem a janela; o resto das teclas
    continua (espaço, setas).
  - Android: o PiP do sistema (`supportsPictureInPicture` no manifesto; `MainActivity.kt`, canal
    `lighthouse/floating`). Flutua sozinho ao ir para o início enquanto o vídeo toca (`setAutoEnterEnabled` no
    Android 12+, `onUserLeaveHint` antes). Os botões são do sistema (`RemoteAction`: −10 s, play/pausa, +10 s),
    com os textos do app. Expandir volta aos controles; o X do PiP sai do player (salva onde parou). Aparelho sem
    PiP: sem botão.
  - Limites da plataforma:
    - Wayland: o compositor decide onde a janela fica e se fica por cima. O GNOME ignora as duas coisas (o KDE tem
      "Manter acima" no menu da janela); lá ela só fica menor. Arrastar funciona. No X11 funciona tudo.
    - Android: o app não consegue aumentar o PiP sozinho. Se o player fecha com ele flutuando (fim da fila), o app
      vai para o fundo (`moveTaskToBack`). No PiP não chega toque ao app, por isso nada além da imagem é
      desenhado nele.
  - Os testes de integração não flutuam (`TestFloatingWindow`): o Xvfb não tem gerenciador de janelas.
  - Conferir à mão: X11 e Wayland (GNOME e KDE), a volta da tela cheia e da janela maximizada; no Android 8, 11 e
    12+, o início com o vídeo tocando e pausado, os botões do PiP, o X e o expandir.
- **Caminho mais curto até o play (feito):** pedido depois de mapear as telas entre a home e o player (a série
  chegava a passar por série → temporada → episódio → Play). A página de detalhes fica para quando se quer escolher;
  continuar vai direto. Igual no desktop e no celular; o toque longo e o painel do hover continuam levando aos
  detalhes.
  - Fileiras "Continuar assistindo", "Próximos" e "Continuar lendo": o toque no card toca (ou abre o leitor) de onde
    parou (`ItemRow.goesOn` → `ItemCard.goesOn`, `goOnRoute`). As outras fileiras e a grade abrem os detalhes.
  - Série: a ação principal do painel, da folha do toque longo e do carrossel é "Reproduzir T1:E2", o próximo
    episódio (`continueSeriesProvider`); não começada, "Reproduzir T1:E1" (o 12.4 dá o primeiro como próximo).
    Vista até o fim, sem próximo, continua em "Episódios".
  - Lista de episódios da temporada: o toque toca o episódio de onde parou (do começo se foi visto até o fim); a
    página do episódio fica no botão de informação da linha (`ItemScreen.episodeInfoKey`).
  - Cenários em `test/scenarios/browse/` (`home`, `cards`, `touch`, `item`); nos de integração, `browse` abre a
    página do episódio pelo botão e `play_on` toca o episódio direto da temporada.
- **Página de detalhes mais rica (feito):** a da série era só pôster, sinopse e cards de temporada. Igual no desktop
  e no celular (no celular o pôster fica pequeno ao lado do título e o resto desce em largura total).
  - Backdrop do item (temporada e episódio usam o da série: `ParentBackdropItemId`) atrás do cabeçalho, apagado e
    se desfazendo na superfície, para o texto do tema continuar legível no claro e no escuro (`ItemBackdrop`).
  - Cabeçalho: título, nota da comunidade (★ 8.6), anos ("2020–presente" para série em exibição), classificação,
    gêneros; logo abaixo as ações, para ficarem à vista sem rolar; depois tagline, sinopse, estúdio, direção e
    roteiro. O texto tem largura máxima (880) para a sinopse não virar uma linha só numa tela larga.
  - Série: "Reproduzir T1:E2" (`continueSeriesProvider`) e marcar como vista. Os episódios ficam na própria página,
    com as temporadas em chips; abre na temporada do próximo episódio, que leva o selo "Próximo" na miniatura. A
    página da temporada continua existindo (busca, biblioteca).
  - Temporada: as mesmas ações da série (`PlayButtons`). "Reproduzir T2:E4" toca o próximo episódio da série quando
    ele é desta temporada, senão o primeiro episódio dela não visto até o fim (`continueSeasonProvider`); vista até
    o fim, só o botão de assistida, que no 12.4 marca e desmarca cada episódio (`/UserPlayedItems/{temporada}`,
    `test/server/playback_test.dart`). Na TV a página abre com o foco no Reproduzir, como a da série. Os fatos
    contam os episódios ("23 episódios", `ChildCount`); o número da temporada não vira mais "E2"
    (`episodeNumber` só numera episódios: faixas de música também ganhavam "E1").
  - Lista de episódios (série e temporada): em duas colunas quando a lista tem 1200 px ou mais (`WindowSize.large`),
    lendo de lado (1 2, depois 3 4), para a janela larga não ficar com a metade direita vazia; abaixo disso, uma
    coluna de até 1152 px. As setas seguem a grade sem regra própria (↓ a de baixo, → o botão de informação, depois
    o episódio ao lado). No celular a miniatura encolhe (144 px) com o nome ao lado e a sinopse embaixo
    (`_EpisodeGrid`, `_EpisodeTile.compact`; `test/features/item/episode_layout_test.dart`).
  - Elenco (`People` do tipo Actor/GuestStar, foto redonda ou iniciais) e "Mais como este" (`/Items/{id}/Similar`,
    filmes e séries).
  - Cenários em `test/scenarios/browse/item.feature`.
- **Home mais limpa (feito):** pedido depois de olhar a home num servidor real (12 bibliotecas, muita repetição).
  - Repetição e itens terminados: "Próximos" tira o que já está em "Continuar assistindo" (`homeNextUpProvider`);
    "Continuar lendo" tira o livro lido (o servidor guarda a posição de um livro lido, então ele continuava
    listado); um vídeo visto de novo mostra a barra, não o ✓, e retoma de onde parou (o servidor zera a posição de
    um vídeo visto até o fim, então visto com posição é reprise). Livros repetidos (dois arquivos do mesmo título)
    continuam separados: cada um tem o seu progresso.
  - Configurações de Home do usuário no servidor: a ordem e as ocultas já vinham do `/UserViews`; "Excluir de
    Últimos" (`LatestItemsExcludes`) o servidor só aplica no Latest sem `parentId`, e a home pede uma biblioteca por
    vez, então o app tira essas linhas (`latestExcludedProvider`).
  - Barra do topo (desktop e TV): as abas que cabem, na ordem do servidor; o resto sob "Mais", com playlists,
    coleções e pastas (`splitTabs`). Com uma delas aberta, "Mais" mostra o nome dela. Aberto pelo teclado ou
    controle, o foco entra no menu. No celular e no tablet a navegação já leva a Bibliotecas, que lista todas:
    sem "Mais" ali.
  - Cartões: o nome tem duas linhas sob um pôster (`ItemCard.titleLinesFor`); em "Continuar assistindo" o
    subtítulo diz quanto falta ("Restam 12m"); "Remover de Continuar assistindo" no painel do mouse, na folha
    (toque longo, controle remoto) e no clique direito, que agora abre a folha também no desktop. Zera a posição
    (`POST /UserItems/{id}/UserData`); "Desfazer" devolve a posição antiga.
  - Carrossel: abre com até dois itens em andamento (`featuredGoingOn`: filme começado, a série de um episódio
    começado ou em "Próximos"), com o rótulo "CONTINUAR ASSISTINDO", e depois as novidades. O filme começado retoma
    ("Retomar"). O logo do item (`ImageType.logo`) entra no lugar do título quando existe; o título fica enquanto
    carrega ou se falhar. As setas ganharam um fundo escuro (sumiam sobre arte clara). Enquanto o servidor diz qual
    é o próximo episódio, o botão é "Reproduzir" e espera a resposta: antes mostrava "Episódios" nesse intervalo
    (e para sempre, se a resposta falhasse).
  - Cenários em `test/scenarios/browse/` (`home`, `cards`, `prime`, `touch`, `tv`).
- **A2d, build, testes e release:**
  - Feito: `tool/android_key.sh` cria a chave de release (`android/release.jks` e `android/key.properties`, fora do
    git); o `build.gradle.kts` assina com ela quando existe, senão com a de debug; `tool/build_aab.sh` gera e
    confere o AAB; `tool/build_apk.sh`, o APK arm64, com o mesmo código de versão do AAB (um atualiza o outro).
  - Release: a opção `android` do workflow (job `android`) publica o APK e o fonte das bibliotecas nativas
    (`tool/android_sources.sh`), e deixa o AAB no artefato `google-play`. A chave vem dos secrets
    `ANDROID_RELEASE_KEYSTORE` e `ANDROID_KEY_PROPERTIES`, só num release; PRs e a `main` usam uma chave
    descartável. Os avisos das bibliotecas estão em `assets/licenses/android/`. O libmpv do media_kit é o
    "default": sem x264/x265 e sem as partes GPL (LGPL v3).
  - Envio à Play: a opção `google_play` (job `google-play`) manda o AAB ao teste fechado depois do Release, com as
    novidades de `store/google-play/novidades/<versão>/`. Usa uma conta de serviço que só lança em faixas de teste,
    pela chave no secret `PLAY_SERVICE_ACCOUNT`; a produção continua à mão. Falta o primeiro envio de verdade.
    Depois: trocar a chave por federação de identidade, sem segredo guardado.
  - Política de privacidade: `docs/guides/privacy.md` e `privacy.pt-BR.md`, publicada com o site. Quem mudar o que o
    app envia ou guarda atualiza as duas. O app abre a do seu idioma em Configurações → Sobre
    (`lib/core/links.dart`, com o `url_launcher`); na TV, ou sem navegador, mostra o endereço. Os logs ficam fora do
    backup do Android; as notas de voz entram nele.
  - Falta para a Play Store: ficha e declarações (segurança dos dados, serviço em primeiro plano), um servidor de
    demonstração para a revisão e o teste fechado (12 testadores por 14 dias, em conta pessoal nova).
  - Falta: smoke test do APK no emulador, como o AppImage.
  - CI: um job com emulador x86_64 (os runners Ubuntu têm KVM) e o servidor de teste em `10.0.2.2:8096`.
  - Testes de integração no Android: os que não dependem do Linux. O keyring e os pixels do PDFium ficam no Linux;
    o mpv sem áudio (`ao=null`) vale nos dois. À mão, o servidor de teste precisa de uma porta publicada no host
    (por exemplo 8097), porque o emulador não resolve `jellyfin-test`.
  - O `tool/check.sh` continua só Linux: o build Android vai para a CI e para um `tool/check_android.sh`.

**TV — Android TV (TV1a a TV2 feitas; TV3 e TV4 planejadas)**
O mesmo app Android, numa TV e com controle remoto. Como na A, primeiro o que roda e se testa no Linux (TV1), depois
a infraestrutura (TV2). O login sem digitar (TV3) vale para todas as plataformas e não depende das outras etapas.
Por último, o que só uma TV de verdade confere (TV4).

Decisões:
- **Mesmo APK** do celular: um `applicationId`, um build e um release. O app entra no launcher da TV
  (`LEANBACK_LAUNCHER`, com banner) e, ao abrir, descobre que está numa TV.
- **Terceiro tipo de entrada.** Hoje `isTouch` segue a plataforma, e uma TV é Android, então o app se acharia em modo
  toque. Proposta: `InputKind { pointer, touch, remote }` em `core/`, com `isTouch` derivado dele. Na TV a
  `MainActivity` avisa pelo canal que já existe (`UiModeManager`, `UI_MODE_TYPE_TELEVISION`). O tamanho continua com
  `WindowSize`: uma TV 1080p tem 960×540 dp, a classe expanded do desktop.
- **Só o Prime**, como no celular.
- **O controle remoto mínimo:** setas, centro (select/Enter), voltar e, em alguns modelos, play/pausa, avançar e
  voltar. Nada pode depender de um botão que nem todo controle tem: o menu é só um atalho.
- **Teste à mão: só o emulador de TV por enquanto.** Ainda não há aparelho. O que o emulador não mostra fica para
  quando houver um: desempenho, decodificação por hardware, troca de modo de tela, HDMI.

- **TV1, controle remoto e layout de TV (no Linux, como a A1):** em quatro etapas, como a A1. Pronta quando desktop e
  celular seguem sem mudança nos cenários e testes existentes, e os cenários de TV (navegar até um filme, tocar,
  buscar, abrir um livro) passam só com as teclas do controle. Os cenários de TV ficam em cada área
  (`browse/tv.feature`, `player/tv.feature`, `reader/tv.feature`), como `touch.feature` e `phone.feature`, e não numa
  pasta `test/scenarios/tv/`, que copiaria os passos de todas.
  - **TV1a, fundação e testes (feita):**
    - `InputKind { pointer, touch, remote }` (`lib/core/input_kind.dart`, antes `touch.dart`); `isTouch` é
      `inputKind == touch`, e os usos não mudaram. Na TV ele é falso: a TV herda o comportamento do mouse e teclado
      (folga do hover nos cards, card que sobe com o foco, cadeado com foco, sem os gestos de deslizar). O que o
      controle pede de diferente fica para a TV1b a TV1d.
    - É TV: `televisionProvider`, lido uma vez antes do primeiro quadro (`main.dart`, como os temas) pelo método
      `television` do canal `lighthouse/device` (`UiModeManager`, `UI_MODE_TYPE_TELEVISION`, no `MainActivity.kt`).
      `inputKind(context)` o recebe do `InputKindScope`, no `builder` do `MaterialApp` (cobre rotas, folhas e menus).
      O método só é conferido de verdade na TV2.
    - Margem de overscan: na TV o app soma 48 dp dos lados e 27 dp em cima e embaixo ao `MediaQuery.padding`
      (`TvSafeArea`, `tvOverscan`). As telas já desviavam da barra de status e do recorte do celular (A1a), então o
      texto e os controles ficam dentro e os fundos (carrossel, vídeo, backdrop) vão até a borda. Só as setas do
      carrossel estavam a 8 px da borda sem olhar o padding: agora desviam (também do recorte do celular deitado).
    - Testes: `TestDevice.tv` (960×540, Android, entrada `remote`), `useTv`, `TestApp.openOnTv` e
      `TestApp.television`; `Given the app runs on a {'TV'}`; `When I press {'Center'} on the remote` (setas, centro,
      voltar, play/pausa, avançar, voltar rápido; `test/support/remote.dart`). `test/features/tv/tv_layout_test.dart`:
      em todas as telas, nada fora da margem de overscan e nada transborda; a TV é `remote`, o celular `touch` e o
      desktop `pointer`. O `expectClearOfSystem` do celular passou para `test/support/layout.dart` e aceita a margem.
    - Cenários: o voltar do controle sai da página, do player (guarda o ponto) e do livro; play/pausa, avançar e
      voltar rápido (um minuto) no player; as setas viram as páginas; Configurações sem os gestos de deslizar.
  - **TV1b, foco nas telas de navegação (feita):** home, bibliotecas, biblioteca, item (filme, série, temporada,
    álbum) e busca. Configurações ficam para a TV1d: os idiomas são campos de texto (`DropdownMenu` com filtro), que
    prendem as setas.
    - Política de foco do app (`AppTraversalPolicy`, `lib/widgets/focus_traversal.dart`, em todas as rotas): o
      foco direcional do Flutter é geométrico e ignora `FocusTraversalGroup`, então a política refaz a busca:
      - `FocusLane`: as setas ao longo dela ficam nela (← → no fim de uma linha de cards param, em vez de pular para
        outra linha ou para a barra do topo). Linhas de cards, barra do topo, botões do item, temporadas e os
        botões do carrossel são faixas.
      - ← → nunca saem da área que rola onde começaram (a página, ou a barra por cima dela).
      - Voltar pelo mesmo caminho volta ao mesmo lugar: ↓ e depois ↑ dá no card de onde saiu.
      - Na TV as setas passam pelo botão de voltar da tela: o controle tem o seu.
      - O que ganha o foco rola só o necessário para aparecer inteiro, longe da barra flutuante (`CoveredTop`), das
        inserções do sistema e da margem de overscan, e de lado longe da margem da página (`revealFocus`). Uma
        linha aparece com o título; o carrossel aparece inteiro (`RevealWhole`).
    - Foco ao abrir, só na TV (`focusOnOpen`) e só na tela da frente: o Play do carrossel (ou o primeiro card), o
      primeiro card de uma biblioteca, o botão principal do item (ou "visto", numa série vista até o fim), o Play
      de um álbum, o primeiro episódio de uma temporada. No desktop nada ganha foco sozinho: só ganharia um anel.
      Achado: a home continua montada embaixo de outra tela, e o carrossel troca de slide lá; o `autofocus` do
      slide novo tirava o foco da tela da frente. Por isso a regra da tela da frente.
    - Carrossel: parado enquanto o foco está nele; ← no Play e → em "Mais informações" trocam de slide, e o foco
      fica no mesmo botão do slide novo (`TakeFocus`: cada slide tem os seus nós de foco, porque o que sai ainda
      aparece no fade). As setas do carrossel e das linhas são só do mouse.
    - Card: segurar o centro (o tempo de um toque longo) ou a tecla de menu abre o `CardActions`, já com o foco na
      ação principal; o voltar fecha e o foco volta ao card. A folha cresce até o que tem (o limite do Material, 9/16
      da janela, cortava na TV).
    - Episódios: o botão de detalhes saiu de dentro da linha (↓ vai de episódio em episódio, → vai ao botão), e a
      linha ganhou o anel de foco. Anel também nas abas, na busca e no perfil da barra do topo.
    - Busca: ↑ e ↓ saem do campo de texto (`ArrowsLeaveField`, também no campo da barra do topo); ← → continuam
      com o cursor.
    - Testes: `tv_layout_test` percorre cada tela como o controle (`test/support/focus_walk.dart`): de cada
      controle alcançado, cada seta; todos os focáveis precisam ser alcançados e o foco nunca some. Cenários em
      `test/scenarios/browse/tv.feature` (carrossel, linhas, cards, busca).
    - O desktop ganha a mesma navegação pelas setas do teclado.
  - **TV1c, player no controle (feita):** antes o `_onKey` do player via as setas antes de tudo (← → buscavam, ↑ ↓
    mudavam o volume), então elas não andavam entre os botões. Agora, com o controle, quem tem o foco decide:
    - Foco no vídeo (o nó do player, fora do percurso das setas): ← → voltam e avançam 10 s, mesmo com os controles
      à vista; centro, ↑ ou ↓ mostram os controles com o foco no play/pausa.
    - Foco num controle: as setas andam entre eles e o centro aperta; cada tecla segura os controles na tela. Na
      barra de progresso focada, ← → buscam 10 s (também no teclado). Quando os controles somem, o foco volta ao
      vídeo, e controles escondidos não recebem foco (`ExcludeFocus`, em todas as plataformas).
    - ↑ ↓ nunca mexem no volume, e a TV não mostra o volume nem o mudo: são da TV e do receiver.
    - Voltar: fecha o menu (um nível por vez) ou o painel, depois esconde os controles, depois tira o foco de um
      cartão sobre o vídeo (tela de pausa, "A seguir") e só então sai. Música sai direto (os controles não somem).
      Esc num teclado da TV faz o mesmo.
    - Menu de configurações: um `FocusScope` próprio; abre com o foco na primeira linha (também no desktop, que já
      tinha o `autofocus`), as setas ficam nas linhas (também no teclado, em vez de buscar), e ao voltar de uma
      página o foco fica na linha de onde saiu. Ao fechar o menu ou o painel, o foco volta ao botão que abriu.
    - Painel lateral: ↑ ↓ rolam a roda, o centro escolhe, o voltar fecha. Os botões de setas da roda são só do
      mouse; as temporadas ficam como atalho do mouse (a roda passa por todas).
    - Tela de pausa: os próximos episódios ou capítulos aparecem também na altura de uma TV (540 dp), sem a
      sinopse e mais perto do topo; do play, ↑ chega neles. Antes só apareciam a partir de 556 dp livres.
    - O botão de voltar do topo fica fora das setas na TV, como o das outras telas.
    - "A seguir" e o aviso de reprodução interrompida tomam o foco na TV (`TakeFocus`): o centro assiste já ou
      retoma.
    - Cadeado: qualquer tecla mostra o cadeado com o foco; o centro segurado desbloqueia, mesmo apertado antes de
      o cadeado aparecer (a repetição da tecla segura conta).
    - Em todo o app, o centro segurado não aperta de novo a cada repetição que o Android manda (o atalho do Flutter
      aceita repetições: segurar no +10 s avançava 5 minutos). Segurar é um toque longo, que o card e o cadeado
      leem.
    - Testes: o `tv_layout_test` percorre os controles do player (todos alcançados) e confere a tela de pausa na TV;
      `holdOnTheRemote` repete a tecla como o Android. Cenários em `test/scenarios/player/tv.feature`.
    - Tela cheia sempre e a janela flutuante só onde há PiP saíram na TV2.
  - **TV1d, leitor, campos de texto e Configurações (feita):**
    - Leitor: na TV ele se comporta como no toque (página inteira, barras escondidas, sem o botão de tela cheia) e,
      como no player, quem tem o foco decide:
      - Foco na página (o nó do leitor, fora do percurso das setas): ← → viram a página; centro, ↑ ou ↓ mostram as
        barras com o foco na régua.
      - Na régua focada, ← → pulam de capítulo em capítulo (sem capítulos, um décimo do livro; num quadrinho, que
        não tem capítulos, uma página). Os botões ‹ › e o voltar do topo ficam fora das setas na TV.
      - Barras escondidas não recebem foco (`ExcludeFocus`); quando somem, o foco volta à página.
      - Voltar: fecha o sumário, depois os resultados da busca, depois esconde as barras, depois sai.
      - Sumário, busca e ajustes de exibição devolvem o foco ao botão que os abriu. O sumário abre com o foco no
        capítulo atual (na capa, no primeiro); escolher um capítulo ou um resultado da busca fecha tudo e esconde
        as barras. Na busca, o centro num resultado escolhe; com os resultados à vista, o foco fica em "próximo"
        e o centro anda entre eles.
    - Destaques: na TV não se cria um destaque (escolher palavras pede toque ou mouse, limite da plataforma). Os
      feitos em outro aparelho aparecem no texto e nas Notas, e o centro numa nota vai até ela.
    - Compartilhar um trecho (cartão de citação): não há na TV, pelo mesmo motivo (ver "Compartilhar um trecho").
    - Notas de voz: o botão de gravar só aparece onde há microfone (`FEATURE_MICROPHONE` pelo canal
      `lighthouse/device`, lido uma vez em `main.dart`; fora do Android, sempre). A maioria das TVs não tem. As
      notas de voz ficam no aparelho que gravou, então a TV não ouve as gravadas no celular.
    - Campos de texto: ↑ ↓ saem do campo (`ArrowsLeaveField`) em conectar e no login. O centro abre o teclado do
      sistema; o app não desenha um teclado (conferido na TV2).
    - Configurações: abrem com o foco na primeira linha, e todas as linhas são alcançadas pelas setas (entram no
      percurso do `tv_layout_test`).
    - `DropdownMenu` prende as setas mesmo fechado (a ação dele sempre consome a tecla). Com o controle, os idiomas
      de Configurações e a fonte do leitor viram um `PickerButton` (`lib/widgets/picker_button.dart`): um botão que
      abre uma lista num diálogo, com o foco na opção atual. Mouse e toque continuam com o `DropdownMenu` e o
      filtro.
    - Testes: o `tv_layout_test` percorre Configurações, conectar, login, as barras do leitor e os ajustes de
      exibição; cenários em `test/scenarios/reader/tv.feature` e, para o celular sem microfone, em
      `highlights.feature`.
- **TV2, o app no emulador de TV (feita):**
  - Manifest: a categoria `LEANBACK_LAUNCHER`, `android:banner` (`drawable-xhdpi/banner.png`, 640×360 para os
    320×180 dp, feito pelo `tool/gen_icons.py`: o farol e "Lighthouse" em Inter, das fontes do app) e `uses-feature`
    com `required="false"` para `android.software.leanback`, `android.hardware.touchscreen` e
    `android.hardware.microphone`. Sem isso, o `RECORD_AUDIO` passaria a exigir um microfone.
  - `tool/emulator.sh --tv` (e `stop --tv`): o aparelho `tv_1080p` com `android-36;android-tv;x86_64` (Android TV
    16), também no Dockerfile. Fica em `emulator-5556`, ao lado do celular (`emulator-5554`); tarefas do VS Code e
    uma configuração de launch para ele.
  - Player: na TV não há botão de tela cheia (não há barras do sistema a esconder; `onFullscreen` nulo). A janela
    flutuante só aparece onde o sistema tem PiP (`FEATURE_PICTURE_IN_PICTURE`); o emulador de TV não tem, e o botão
    some (limite da plataforma).
  - Conferido no emulador, só com as teclas do controle (`adb shell input keyevent`): o app abre pelo launcher, é
    detectado como TV, sem microfone e sem PiP; conecta e entra pelo teclado do sistema; navega home, bibliotecas e
    item; toca um vídeo, troca áudio e legenda pelo menu; o Home pausa o vídeo (o `Video` do media_kit pausa ao ir
    para o fundo) e a música continua; abre EPUB, PDF e CBZ, vira páginas e mostra as barras com o foco na régua.
  - Achados no emulador (corrigidos):
    - O foco não aparecia: o Flutter decide o modo de destaque (toque ou teclado) pelo aparelho que mandou a tecla,
      e as teclas do adb (e talvez as do HDMI-CEC) vêm do aparelho virtual -1, que ele ignora. Com o controle, o
      destaque é sempre o do teclado (`FocusHighlightStrategy.alwaysTraditional`).
    - O teclado do sistema abria assim que um campo ganhava o foco e tomava as setas. Agora só o centro o abre
      (`RemoteInput`, em `lib/widgets/remote_input.dart`): com o controle, o app troca o controle de texto por um
      que não mostra nada (`TextInput.setInputControl`), e o centro num campo volta ao do sistema e reconecta o
      campo (o Android não tem `TextInput.updateConfig`, então só reconectar muda o tipo de teclado). Sair do campo
      (↓, `revealFocus`) guarda o teclado antes de o foco andar.
    - Botões do Material (`FilledButton`, `OutlinedButton`, `TextButton`) não mostravam o anel: o
      `backgroundBuilder` força o recorte, e um anel do tema não sai do botão. Cada um ganhou o seu
      (`withFocusRing`); o `tv_layout_test` confere que todo nó do percurso em conectar e no login tem anel ou é um
      campo.
    - No player, → no play ia para a barra de progresso: "na mesma linha" aceitava retângulos que só se tocavam.
      Agora pede sobreposição (`_overlaps` no `AppTraversalPolicy`, com teste em
      `test/widgets/focus_traversal_test.dart`).
    - A legenda não subia acima dos controles quando o player abria com eles à vista (o `Video` ainda não existia
      ao pedir); o motor guarda a altura e a aplica ao montar.
    - Abrir os ajustes com a tela de pausa à vista recriava os controles (a tela de pausa sai da lista do `Stack`
      e o menu entra no fim), e o foco não voltava ao botão que abriu. A camada dos controles tem chave agora;
      cenário em `player/tv.feature`.
  - Não dá para ver no emulador sem janela: a imagem do vídeo (o mpv não cria contexto GL no SwiftShader; o som,
    as legendas e os controles funcionam). Precisa de janela com X11 e a GPU do host (`-gpu host`), o que o
    contêiner não tem hoje.
- **TV3, entrar sem digitar (todas as plataformas):**
  - Quick Connect (o servidor deixa ligado por padrão, `QuickConnectAvailable`). Na tela de login, se
    `GET /QuickConnect/Enabled` disser que sim, um botão mostra o código de `POST /QuickConnect/Initiate`. O app
    consulta `GET /QuickConnect/Connect?secret=` a cada poucos segundos e, quando o código for aprovado, entra com
    `POST /Users/AuthenticateWithQuickConnect`. A senha continua como o outro jeito de entrar.
  - O outro lado: em Configurações (no celular, na folha do perfil), "Autorizar um dispositivo" pede o código e chama
    `POST /QuickConnect/Authorize?code=`.
  - Tudo no `apiContract`. Teste `server` com o fluxo inteiro (dois clientes: um pede, o outro aprova), cenários com
    fakes e um teste de integração.
  - Descoberta de servidores na tela Conectar: broadcast UDP na porta 7359 ("who is JellyfinServer?"), com os
    servidores que respondem numa lista. No web não há UDP (limite real). Conferir se o broadcast chega ao
    `jellyfin-test` pela rede do compose; se não chegar, testar contra um servidor UDP falso.
- **TV4, troca de modo de tela e passthrough (precisa de aparelho):** saem do F5+ no Android. No desktop continuam
  no F5+.
  - Taxa de atualização: ao abrir um vídeo, escolher o modo de tela com a mesma resolução e uma taxa múltipla do fps
    do vídeo (23,976 → 23,976/24 Hz; 25 → 50; 29,97 → 59,94) por `preferredDisplayModeId`. O fps vem do mpv
    (`container-fps`). Trocar antes do primeiro quadro, já que a TV apaga por alguns segundos, e voltar ao modo de
    antes ao sair. Uma opção em Configurações, desligada por padrão.
  - Passthrough de áudio: `audio-spdif` do mpv com o `ao=audiotrack`, só nos codecs que a saída HDMI aceita
    (`AudioManager`), escolhidos em Configurações. O perfil de dispositivo (`device_profile.dart`) já aceita todos
    os codecs em reprodução direta, porque o mpv decodifica todos. O passthrough muda só quem decodifica: o
    receiver, em vez do app. Os outros codecs continuam decodificados pelo mpv.
  - Fora: HDR. O media_kit desenha o vídeo numa textura do Flutter, então HDR vira SDR. Um caminho HDR seria outra
    saída de vídeo (uma superfície própria), uma fase à parte.
  - Pronto: numa TV de verdade, um filme 24p troca a tela para 24 Hz e volta ao sair; AC3/E-AC3 chegam ao receiver.
  - O emulador não confere nada disso: só tem um modo de tela e não tem HDMI.

**W — Web (W1 a W4 feitas no Chrome, na branch `feat/web`; W5, o plugin, começada; faltam Firefox e Safari)**

O mesmo app, compilado para o navegador (`flutter build web`): arquivos estáticos que falam com o servidor pela
API REST, como no desktop. O servidor 12.4 responde CORS aberto (`Access-Control-Allow-Origin: *`, e o preflight
aceita `authorization`), então o app pode ser servido de qualquer origem, sem proxy.

- **Decisões:**
  - `dart:io` compila no web, mas `Platform.isX`, arquivos e processos lançam erro no navegador. O app pergunta
    em `core/platform.dart` (`onWeb`, `onAndroid`, `onLinux`), que olha `kIsWeb` antes de tocar no `dart:io`.
    Não é `defaultTargetPlatform`: no `flutter test` ele diz Android numa máquina Linux.
  - O que só existe no navegador fica em `core/browser_web.dart`, atrás de um import condicional
    (`core/browser.dart`, com `browser_stub.dart` fora do navegador). As APIs do navegador vêm do pacote `web`.
  - Guardar: `localStorage`, uma área por store (`lighthouse/`, `lighthouse/settings/`, `lighthouse/reader/`).
    A sessão também fica lá, como no jellyfin-web: no navegador a fronteira é a origem da página, como no desktop
    é a conta do usuário. `flutter_secure_storage` no web precisa de WebCrypto, que só existe em HTTPS ou
    localhost, e um servidor de casa costuma ser `http://` num IP da rede.
  - O dispositivo aparece no servidor com o nome do navegador ("Firefox", "Chrome"...), como no jellyfin-web.
  - Log: só o console do navegador (não há arquivo).
  - Janela: tela cheia pela Fullscreen API. Janela flutuante: não há (`NoFloatingWindow`); uma página não sai da
    aba. Temas do usuário: não há pasta (`NoUserThemes`).
  - Player: o media_kit no web toca num `<video>` do navegador. As propriedades do mpv ficam atrás de
    `player/data/mpv.dart` (sem efeito no web). O mute no web baixa o volume a 0 e volta depois.
- **W1, o app abre no navegador (em andamento):** compila (`flutter build web`), e o resto do app continua
  igual (`tool/check.sh --fast` verde). Conferido à mão num navegador fora do dev container (launch.json
  "Web · dev server", servidor `http://localhost:8096`): entra no servidor. Falta: um
  teste que rode no navegador (precisa de um Chrome no dev container); `tool/check.sh` compilar o web.
- **W2, reprodução (feita no Chrome; faltam outros navegadores):**
  - Perfil de navegador (`browserDeviceProfile`, de `browserDeviceProfile.js` do jellyfin-web, só com o que todo
    navegador atual tem): direct play de MP4/WebM (H.264, VP9, AV1; AAC, MP3, Opus, FLAC) e de MP3, AAC, FLAC,
    Ogg e WAV. O resto vira HLS com H.264 e AAC estéreo em segmentos TS. O media_kit web já traz o hls.js
    (1.4.10, um asset do pacote), que converte o TS para o Media Source Extensions do navegador.
  - O `<video src>` não manda cabeçalhos: no web o token vai na URL do arquivo (`api_key`). O hls.js manda o
    cabeçalho, e o servidor já põe o `ApiKey` nas URLs da transcodificação.
  - Legendas: as de texto vão como WebVTT ao lado do vídeo (o servidor converte SRT, ASS...), e as de imagem
    (PGS, VobSub) são queimadas na imagem (`Encode`).
  - Faixas: o navegador não escolhe faixa dentro do arquivo (`PlaybackPlan.embeddedTracks` falso). Trocar o
    áudio ou pôr uma legenda de dentro do arquivo pede um stream novo ao servidor (`RestartStream`). Quando a
    faixa que o servidor escolheu (o idioma do usuário) não é a que o navegador tocaria do arquivo, o
    repositório pede de novo sem direct play.
  - O servidor 12.4 só respeita `AudioStreamIndex` e `SubtitleStreamIndex` com o `MediaSourceId` junto
    (`MediaInfoHelper`): sem ele, o stream vinha com o áudio padrão. Isso valia também para o desktop na troca
    de áudio de uma transcodificação. Agora o controller passa a fonte ao reiniciar o stream, e o repositório
    pergunta de novo com ela quando o servidor devolve outras faixas.
  - Fim: a playlist HLS do servidor pode listar um último segmento menor que um quadro (os episódios de 6,023 s
    viram 3 + 3 + 0,023 s), que o ffmpeg juntou ao anterior. Pedido, o servidor trata como seek, reinicia a
    transcodificação e manda vídeo de antes, e o hls.js fica esperando antes do fim, sem nunca dizer que acabou.
    No web, ficar esperando dados a menos de 1 s do fim por 1,5 s conta como fim (`endedOrStalled`).
  - Início: o media_kit abre o arquivo com `#t=` e o hls.js com `startPosition` (o hls.js ignora o `#t=`). Não
    é um seek depois: o hls.js pediria ao servidor segmentos fora de ordem, e a transcodificação recomeçaria. Ao
    abrir, o engine espera a posição andar e chama `play()` de novo se preciso: quando um stream substitui
    outro (troca de áudio), o navegador descarta o `play()` que veio com a fonte nova.
  - media_kit 1.2.6 com patch (`third_party/media_kit`, `media_kit-web.patch`; ver `third_party/README.md`).
    O `oncuechange` da legenda era uma closure Dart sem `.toJS` (TypeError: o player nem abria com legenda
    ligada), e o `<track>` antigo nunca saía. O hls.js nunca era destruído (cada stream novo somava um, todos no
    mesmo `<video>`). Faltava o `crossorigin` no `<video>` (a legenda vem de outra origem, o servidor) e o
    `startPosition` do hls.js.
  - No web o `setSize` do vídeo não existe (o navegador escala o `<video>`): o `VideoSize` não o chama.
  - Testes: `test/features/player/browser_playback_test.dart` (contra um servidor falso) e o grupo
    "in a browser" de `test/server/playback_test.dart`. Este pega o HLS do Test Movie até o primeiro segmento
    TS, a legenda em WebVTT, o áudio português no stream e o MP3 com o token na URL.
  - Testes no navegador: `integration_test/web_playback_test.dart`, o app de verdade no Chrome do dev container
    (Chrome for Testing, `.devcontainer/README.md`, "Web"), contra o servidor de teste, por `tool/web_test.sh`
    (`flutter drive` + chromedriver). O `tool/check.sh` roda esses testes depois dos do desktop, que deixam os
    `web_*_test.dart` de fora. Cobrem o filme transcodificado tocando pelo hls.js, o MP3, a legenda na tela, a
    troca de áudio continuando do ponto e a retomada. O `jellyfin_test_server` lê a URL de um `--dart-define`
    no navegador (que não tem ambiente nem `pid`).
  - Media Session (feita): a música aparece nos controles de mídia do navegador e do sistema (teclas de mídia,
    tela de bloqueio do celular), com nome, álbum, capa, posição, play/pausa, próxima e anterior, e sem botões
    com o player travado. É o mesmo `AudioServiceMediaControls` do Android: o `audio_service` tem implementação
    web (`audio_service_web`) por cima da Media Session. Iniciado uma vez por processo (um segundo `init`
    dispara um assert), porque os testes reabrem o app na mesma página. Só para música, como no Android: o
    vídeo usa a Media Session que o próprio `<video>` já dá. O teste no Chrome confere título, álbum e estado.
  - Falta: Firefox e Safari (o Safari toca HLS sozinho; desde a R1 usa o hls.js, se ele funcionar lá).
- **W3, leitor (feita, no Chrome):**
  - O repositório entrega um `BookSource` (`reader/data/book_source.dart`) em vez de um `File`: o caminho no
    disco (desktop, Android) ou os bytes (navegador). O `openBook` abre os dois: PDF por `openFile` ou
    `openData` (o pdfrx no web é o PDFium em WebAssembly), zip por `compute` num isolate fora do navegador; no
    navegador, que não tem isolates, na própria thread, um passo por vez (um capítulo, uma página, uma imagem)
    com quadros entre eles (`readZipBookGradually`), para o loading não congelar. Um web worker tiraria até
    isso da thread, mas pede um segundo programa Dart compilado à parte e o livro serializado de volta.
  - Cache no navegador: `BrowserBookRepository` baixa o livro para a memória e o guarda no IndexedDB
    (`BlobStore`, `core/browser_web.dart`), com o mesmo limite e a mesma ordem do cache em disco (os abertos há
    mais tempo saem primeiro). A lista do que está guardado fica no `localStorage`. IndexedDB, não a Cache API:
    ela só existe em HTTPS ou localhost, e um servidor de casa costuma ser `http://` num IP da rede. Navegador
    cheio: o livro abre assim mesmo e é baixado de novo na próxima vez.
  - Notas de voz por nome, não por arquivo (`NoteRecorder.start()`, `NotePlayer.play(name)`,
    `voiceNoteRemoverProvider`). No navegador o `record` grava pelo MediaRecorder: Opus em WebM onde há
    (Chrome, Firefox), senão AAC em MP4 (Safari). A nota vai para o IndexedDB (`voice-notes`) e toca de lá
    por uma URL de blob. No desktop e no Android nada muda: os arquivos na mesma pasta.
  - Testes no Chrome: `web_reader_test.dart` (quadrinho com a página virando pelo shader, PDF, EPUB, o livro
    guardado no IndexedDB) e `web_voice_notes_test.dart` (gravar com o microfone falso do Chrome, guardar,
    tocar até o fim, apagar, cancelar). Os menus em volta são os mesmos do desktop
    (`test/scenarios/reader/highlights.feature`).
- **W4, entrega (feita):**
  - `tool/build_web.sh [--base-href /caminho/]`: o build de release num zip
    (`build/Lighthouse-<versão>-web.zip`, ~21 MB). Confere que estão no build o que só carrega em execução
    (hls.js, o WebAssembly do PDFium, o CanvasKit) e a base href pedida. `--no-web-resources-cdn`: o CanvasKit
    vem do próprio servidor, não do CDN do Google. Funciona numa rede sem internet e não conta a terceiros quem
    abre o app.
  - `tool/web_test.sh --profile`: os testes no Chrome num build compilado como o de release (dart2js), onde o JS
    interop pode quebrar de um jeito que o debug (DDC) esconde, como o `tool/profile_test.sh` faz no desktop.
  - CI (`.github/workflows/flutter.yml`): instala o mesmo Chrome for Testing do dev container (versão e SHA-256
    iguais aos do `Dockerfile`), roda o `tool/check.sh` (que já roda os testes web), os testes web em profile e
    o `build_web.sh`, e publica o zip como artefato, ao lado do AppImage.
  - Tempo de build (CI e local): o CI roda em jobs paralelos, cada um com seu servidor de teste e uma
    fatia do `check.sh --only` (`checks`: geração, formato, análise, unitários e testes de servidor; `linux`;
    `web` + plugin). Os checks de release do Linux têm jobs próprios (`linux-profile`: integração em profile;
    `appimage`: o AppImage e as fontes, sem servidor de teste): em fila no `linux`, eles o faziam levar ~15 min,
    o dobro de qualquer outro. Só o `checks` roda os geradores e confere que o que está commitado está em dia; os outros
    usam o commitado. Os checks de release (profile, web `--profile`, AppImage, zips) rodam em PR, `main` e
    tags, não em todo push de branch. Os testes de integração rodam num app só por modo (`tool/all_in_one.sh`):
    um build AOT e um dart2js em vez de um por arquivo. O dart2js de release é feito uma vez: a base href só
    muda o `index.html` (`build_web.sh --no-build`, `build_plugin.sh --no-web-build`). Chrome, NuGet e
    linuxdeploy ficam em cache no CI. No `check.sh` local, depois de geração, formato e análise, unitários,
    testes de servidor e integração rodam lado a lado (só dividem o servidor de teste, e cada teste cria seu
    usuário), cada um no seu log em `build/check/`. As integrações Linux e web vão uma depois da outra: as duas
    montam em `build/flutter_assets`, e juntas a web servia o shader do build Linux (formato do Impeller); o plugin vem por último, sozinho, porque reinicia o
    servidor. `LIGHTHOUSE_CHECK_SERIAL=1` volta a rodar um por vez.
  - Hospedagem (README, "Web"): qualquer servidor de arquivos estáticos, na raiz ou sob a base href (por
    exemplo, ao lado do Jellyfin atrás de um proxy reverso). Página em HTTPS só alcança um Jellyfin em HTTPS
    (conteúdo misto), e o microfone só funciona em HTTPS ou localhost: em `http://` num IP da rede, só a
    gravação de notas de voz não funciona (o app diz "Não foi possível gravar"). Os nomes dos arquivos não
    mudam entre versões: o servidor deve revalidar (`Cache-Control: no-cache`).
  - Falta: Firefox e Safari (os testes só rodam no Chrome).
- **W5, plugin do Jellyfin (começada):** o app web servido pelo próprio servidor, em `<servidor>/Lighthouse/`.
  - Licença: GPL-3.0-or-later (`LICENSE` na raiz). Tem que ser a v3: o libmpv do APK traz o ffmpeg compilado
    como versão 3 (LGPL), e o plugin usa o `Jellyfin.Controller`, declarado `GPL-3.0-only`. O "or later"
    é o mais aberto dentro da GPL. Código do `jellyfin-desktop` (GPLv2 only) continua fora: portar a lógica.
  - `plugin/` (C#, .NET 10, `Jellyfin.Controller` 12.4.0): um `BasePlugin` sem configurações e um controller
    aberto (`[AllowAnonymous]`, como o web client do servidor) que serve a pasta `web/` ao lado da DLL.
    `/Lighthouse` redireciona para `/Lighthouse/` (os arquivos são relativos à página); caminho fora da pasta é
    404. Tudo com `Cache-Control: no-cache` e ETag. O `index.html` sai com a base URL do servidor
    (Networking → Base URL, por exemplo `/jellyfin`) na base href e numa `<meta name="jellyfin-server">`, para o
    app saber de que servidor veio.
  - **Anotações dos livros** (`AnnotationsController`, `AnnotationStore`): `GET` e `PUT` em
    `/Lighthouse/Api/Books/{itemId}/Annotations`, com `[Authorize]`. O usuário vem do token, nunca da URL:
    ninguém lê as de outro. O plugin guarda o JSON como o app mandou (o formato é do app) em
    `<data do servidor>/lighthouse/annotations/<usuário>/<livro>.json`, com uma versão que sobe a cada escrita;
    não na pasta do plugin, que leva a versão no nome e ficaria para trás numa atualização. O ETag é a versão
    (`"0"` sem nada ainda); o `PUT` exige `If-Match` (sem ele, `428`) e só grava se a versão ainda for aquela
    (senão `412`). Corpo até 1 MB; grava num arquivo ao lado e renomeia. Quando um usuário é apagado, as dele
    vão junto (`UserDeletedConsumer`): o 12.4 reaproveita o id, e o próximo usuário as herdaria. A rota é literal
    e ganha do `{**path}` do app web. Essas rotas não estão no OpenAPI do servidor de teste (sem o plugin), então
    ficam em `pluginContract`, fora do `contract_test.dart`; sem teste próprio do plugin, por decisão.
  - `tool/build_plugin.sh`: o build web com base href `/Lighthouse/`, `dotnet publish`, e o zip no formato que o
    Jellyfin instala (`build/Lighthouse-<versão>-jellyfin-plugin.zip`: a DLL, `meta.json` com `targetAbi`
    12.4.0.0, `LICENSE`, `web/`). Imprime o MD5, o checksum do manifesto de um repositório de plugins.
  - SDK: estágio `dotnet` do `Dockerfile` (tarball oficial, versão e SHA-512 fixos) e `actions/setup-dotnet` no
    CI, na mesma versão. O `tool/check.sh` compila o plugin; o CI gera o zip e publica como artefato.
  - O app servido pelo plugin começa no login daquele servidor: sem servidor guardado, o `AuthController` lê a
    `<meta name="jellyfin-server">` (`pageServerProvider`, `browserPageMeta`), resolve o caminho contra o
    endereço da página e conecta como se o endereço tivesse sido digitado. Um servidor já escolhido vem antes;
    se o da página não responde, a tela de conexão abre com o endereço dele preenchido. "Trocar servidor" volta
    à tela de conexão; ao recarregar a página, o app volta ao servidor dela. Só existe no web: no desktop e no
    Android nenhuma página serve o app (limite real da plataforma).
  - `tool/plugin_test.sh` (último passo do `tool/check.sh`, sozinho): instala o plugin no servidor de teste como
    um administrador, de um repositório de plugins servido daqui (`manifest.json` + zip), e reinicia. Confere a
    lista de plugins (Active), o que `/Lighthouse/` serve (redirecionamento, base href, a `<meta>`, `no-cache`,
    `application/wasm`, 304, 206, HEAD, 404, `../`), e que o web client e a API do servidor seguem respondendo. Depois
    o mesmo sob a base URL `/System`, e volta à raiz (também se falhar). Base URL vale no reinício, mas redireciona
    na hora tudo o que está fora dela: só `/System` deixa o `POST /System/Restart` dentro dela. Cada execução instala
    a versão seguinte à instalada (a DLL leva a mesma versão: é a que o servidor mostra), então a segunda já
    testa a atualização. No CI o servidor baixa de `host.docker.internal`.
  - O teste achou: com `BasePlugin` sem configuração, o 12.4 não grava o caminho da DLL, e a lista de plugins do
    painel, desinstalar e atualizar davam 500 (`CanUninstall`). O plugin é `BasePlugin<BasePluginConfiguration>`.
  - Release (job `release` do CI, numa tag `vX.Y.Z` igual à versão do `pubspec.yaml`, depois de todo o `check`):
    um GitHub Release com o AppImage e o fonte das bibliotecas que ele leva, o zip web, o zip do plugin e o
    `manifest.json` do repositório de plugins. Disparado à mão (Actions → Run workflow na tag, ou
    `gh workflow run --ref vX.Y.Z`), com caixas para o AppImage, o zip web e o plugin: o push da tag sozinho não
    roda nada. Sem o plugin, o release leva o `manifest.json` anterior igual, porque o link "latest" aponta
    para ele.
    `tool/release_manifest.py` lê os campos do plugin do `meta.json` dentro do zip, calcula o MD5 e mantém as
    versões do manifesto do release anterior (refazer um release troca a própria entrada). O link que o
    administrador adiciona é `…/releases/latest/download/manifest.json`, que segue o último release. A mensagem
    da tag anotada vira o changelog. O `tool/plugin_test.sh` usa o mesmo gerador: o servidor de teste aceita o
    manifesto que um release publica. O repositório precisa ser público.
  - Licenças no app: Configurações → Sobre (versão, "software livre sob a GNU GPL") → "Licenças de código
    aberto", a página do próprio Flutter (`showLicensePage`), em todas as plataformas. Ela lista sozinha os pacotes
    Dart e o motor (CanvasKit incluído); `lib/core/licenses.dart` acrescenta o que ela não acha, de
    `assets/licenses/` (o `LICENSE` do Lighthouse, hls.js, PDFium e o que vai dentro dele) e das fontes (OFL).
    `test/core/licenses_test.dart` confere que cada texto carrega como UTF-8 (o do FreeType veio em Latin-1 e
    quebrava a página) e que nenhum arquivo fica de fora. Isso cobre tudo o que o web e o plugin levam. No
    AppImage a página lista também as bibliotecas do Ubuntu que ele leva (abaixo). Os das bibliotecas nativas do
    Android (mpv, FFmpeg...) estão em `assets/licenses/android/`.
  - Fonte das bibliotecas do AppImage: ele leva o libmpv e o FFmpeg do Ubuntu e o que eles ligam (~140
    bibliotecas de ~110 pacotes-fonte), parte GPL, então o fonte exato vai junto, no mesmo release.
    `tool/appimage_sources.sh list`, chamado pelo `build_appimage.sh` entre o deploy do linuxdeploy e o
    empacotamento, descobre o pacote de cada biblioteca do `usr/lib` (o caminho pelo `ldd` do bundle,
    `readlink -f` por causa das alternatives, `dpkg-query -S`) e grava
    `build/Lighthouse-<versão>-x86_64-libraries.tsv` (biblioteca, pacote, versão, pacote-fonte, versão). Uma
    biblioteca que nenhum pacote do Ubuntu instalou para o build: o fonte dela não teria como ir junto. O
    `copyright` de cada pacote-fonte vai para `usr/share/lighthouse/licenses/<fonte>/` (o `usr/share/doc` do
    linuxdeploy tem um por pacote binário: libavcodec60, libavformat60... todos o do FFmpeg), e a página de
    licenças lê dali quando o app roda num AppImage (`$APPDIR`). `download` (job `appimage` do CI) baixa os
    pacotes-fonte Debian (~500 MB) para `~/.cache/lighthouse/sources`, uma vez: um que já está lá só é conferido
    pelo `.dsc`, e os que o tsv não cita mais saem; `fetch` (job `release`) faz o mesmo e junta tudo num tar
    com README e o tsv. O CI guarda essa pasta no cache do GitHub: quem enche é o job `appimage`, em `main` e nas
    tags, porque um cache salvo numa tag só é visto por ela, e o de `main` por todas; o `release` só lê. Antes
    o `release` baixava tudo a cada versão (2 a 15 min). Um apt próprio, sem root, numa pasta temporária, só com o índice de fontes da versão do
    Ubuntu do tsv: roda em qualquer Ubuntu. Uma versão que o arquivo já trocou vem do Launchpad, que guarda
    todas (cada arquivo conferido pelo SHA-256 do `.dsc`). O fonte do próprio Lighthouse é o "Source code"
    do release; os pacotes Dart estão no `pubspec.lock`.
  - O `libdartjni.so` (pacote `jni`, que o `path_provider_android` puxa) sai do AppImage: é compilado no Linux
    também, ligado ao JVM da máquina do build, e o linuxdeploy levava o `libjvm.so` junto. Só código Android
    abre essa biblioteca.
- **Plataforma:** o que o web não faz, por limite real: janela flutuante, temas numa pasta, log em arquivo.

**S — Samsung TV (Tizen) (S1 feita; S2 em andamento; S3 e S4 planejadas)**
O app web (W) embarcado num app Tizen (`.wgt`), para as TVs Samsung. Não é o Flutter para Tizen (`flutter-tizen`,
outro embedder e outra toolchain): é o mesmo build web, com o que a TV pede por cima, como a TV fez com o Android.

Decisões:
- **Embarcado, não hospedado.** O `.wgt` leva o build web inteiro (`index.html` aberto de
  `file:///opt/usr/apps/<pacote>/res/wgt/`); o app abre sem servidor e escolhe o servidor na tela Conectar, como
  no desktop. O plano B, se o build não abrir de `file://`, é um `.wgt` que só abre `<servidor>/Lighthouse/` (W5).
- **TVs de 2022 em diante: Tizen 6.5+.** O app roda no motor web da TV, não num navegador que se atualiza: Tizen
  6.5 tem Chromium 85, 7.0 o 94 (conferido: `Tizen 7.0 ... 94.0.4606.31`), 8.0 o 108. A Samsung não publica mais
  emulador de TV do 6.5 (o mais antigo é o 7.0), então o 6.5 só se confere numa TV de 2022; se não der, o mínimo
  sobe para o 7.0 e fica escrito aqui. `required_version` do `config.xml` segue o mínimo.
- **Vídeo pelo `<video>` do motor web**, o caminho da W2 (media_kit web + hls.js), com um perfil de dispositivo
  próprio do Tizen: o motor da Samsung decodifica mais do que um navegador de computador (HEVC, AC3/E-AC3, MKV e
  TS, a conferir na TV). O AVPlay (o player nativo da Samsung: 4K/HDR, faixas de dentro do arquivo) fica para
  depois, como um segundo engine atrás do `player_engine`.
- **É uma TV:** `televisionProvider` verdadeiro no Tizen (`window.tizen`), então tudo da TV1 vale: `remote`,
  margem de overscan, foco ao abrir, o player e o leitor no controle. O que muda é de onde vêm as teclas.
- **Instalação em modo desenvolvedor.** `sdb` (Smart Development Bridge) e um certificado Samsung (autor +
  distribuidor, ligado aos DUIDs dos aparelhos, feito no Certificate Manager do Tizen Studio com uma conta Samsung).
  Vale também para o emulador: ele recusa um `.wgt` assinado com o certificado Tizen genérico ("Invalid
  certificate chain"). A loja (Seller Office) fica fora desta fase.
- **O certificado fica fora do git:** os `.p12` em `.devcontainer/tizen-certs/` (ignorada; é a pasta do projeto no
  host, sobrevive à reconstrução do container) e as senhas no `.devcontainer/secrets.env`
  (`TIZEN_AUTHOR_PASSWORD`, `TIZEN_DISTRIBUTOR_PASSWORD`). Com eles o `build_tizen.sh` refaz o perfil de assinatura
  do Tizen Studio, que vive na home do container. O autor assina todas as versões: sem ele, uma TV não aceita a
  atualização por cima (é desinstalar e instalar).
- **Tizen Studio só como ferramenta** (CLI: `tizen`, `sdb`, emulador), no dev container com versão e SHA fixos,
  como o SDK do Android. Não vai no app nem no repositório.

Etapas (como na A e na TV, primeiro o maior risco):
- **S1, o build web abre no emulador (feita; o Dockerfile falta conferir numa reconstrução):**
  - Tizen Studio no dev container: estágio `tizen` do `Dockerfile`, que roda `.devcontainer/tizen_studio.sh` (o
    instalador 6.1 e o snapshot da extensão de TV 7.0 fixos por SHA-256; o repositório principal e a extensão de
    certificados, não). Instala em `~/tizen-studio`: o instalador só aceita pastas dentro da home (o `user.home`
    do Java), então o estágio usa `/home/dev` como home. ~4,5 GB. O emulador usa o KVM, como o do Android.
  - `tool/build_tizen.sh [--no-build]`: copia o `build/web` (base `/`) para `build/tizen/wgt`, troca a base por
    `./` (o app abre de `file://`), liga o rasterizador multi-superfície, põe o `tizen/config.xml` (perfil
    `tv-samsung`, privilégios `internet` e `tv.inputdevice`, `<access origin="*">`, pacote `Lighthouse`, a versão do
    `pubspec.yaml`) e o ícone, e assina com o certificado Samsung em `build/Lighthouse-<versão>.wgt`. O perfil de
    assinatura do Tizen é refeito a cada vez a partir de `.devcontainer/tizen-certs/` e das senhas (do ambiente ou
    do `secrets.env`, que só entra no ambiente ao criar o container).
  - `tool/tizen_emulator.sh [--headless]`, `install`, `debug` (o inspetor web em `localhost:9222`) e `stop`;
    `tool/tizen_certificate.sh` abre o Certificate Manager (`.devcontainer/README.md`, "Samsung TV").
  - O teste à mão (Tizen Studio 6.1 e a extensão de TV 7.0 na home do container) passou: o app abre de
    `file:///index.html`, o CanvasKit (a variante `chromium`) carrega o `.wasm` de `file://`, conecta em
    `http://jellyfin:8096` (o DNS do emulador resolve os nomes do dev container; CORS ok), entra, toca o Test Movie
    por HLS (hls.js) e, reaberto, continua logado (o `localStorage` persiste). O aviso do service worker no console
    é inofensivo. A conferir: o PDFium e o IndexedDB (livros).
  - **Rasterizador:** o padrão do CanvasKit no Chromium desenha num `OffscreenCanvas` e mostra o quadro num canvas
    `bitmaprenderer`, que o emulador exibe preto (o app roda e desenha; só não aparece: um canvas `bitmaprenderer`
    sozinho também fica preto). Com `canvasKitForceMultiSurfaceRasterizer: true` (o caminho do Safari e do
    Firefox: WebGL direto nos canvas da página) aparece. O build do Tizen leva essa opção no
    `flutter_bootstrap.js`; se a TV de verdade mostrar o padrão, ela pode sair (S4).
  - Achados da instalação (resolvidos no `tizen_studio.sh`): o Ubuntu 24.04 renomeou `libglib2.0-0` e
    `libcurl3-gnutls` (`t64`), e o package manager confere os nomes antigos (pacotes vazios com o nome antigo); ele
    quer também `libkf5itemmodels5`, `libkf5kiowidgets5` e `libkchart2`, só por nome (quem as usa é o profiler de
    memória: ficam no estágio, não na imagem). A extensão de TV 7.0 só existe como snapshot, cuja lista aponta para
    `binary/` dentro dele, mas os arquivos estão no `binary/` da raiz do repositório: um espelho local, servido em
    `localhost` com `Range` (o package manager baixa em pedaços). A VM de TV precisa da GL ligada (`em-cli modify -g
    yes`); sem ela não liga. O Certificate Manager abre o login da Samsung com `xdg-open`, que o container não tem
    (o `tizen_certificate.sh` põe um que abre o Chrome dos testes web).
  - O `tool/check.sh` não monta o `.wgt`: pede o certificado de quem roda (S4 decide o do CI).
  - Na TV o campo com `autofocus` abre o teclado da TV na hora, cobrindo meia tela: a S2 resolve (é uma TV).
- **S2, controle remoto da Samsung (em andamento, em `feat/samsung-tv`; falta o emulador):** é TV no Tizen; o
  voltar da Samsung faz o mesmo que o voltar do Android, e na tela inicial fecha o app; teclas de mídia registradas e
  lidas como as do Android; nome do dispositivo no servidor ("Samsung TV"); sem Fullscreen API. Testes no Chrome com
  um `window.tizen` falso e as teclas da Samsung; cenários de TV que já existem rodando "num Tizen".
  - **Feito (conferido no emulador):**
    - É TV: `lib/core/tizen.dart` (`TizenTv`, `tizenTv`, `onTizen`, `tizenTvProvider`; `tizen_web.dart` vê
      `window.tizen`, `tizen_stub.dart` fora do navegador). `isTelevision()` no navegador é `onTizen`, então vale
      tudo da TV1 (`remote`, overscan, foco ao abrir, destaque do foco). O log mostra "on a TV: driven by its remote".
    - Nome "Samsung TV" (`client_info.dart`); sem microfone (`hasMicrophone`: a TV não dá o dela aos apps); janela
      `TvAppWindow` (`window.dart`): sem Fullscreen API, só guarda o pedido.
    - Atalhos: no navegador o Flutter usa os da web, em que as setas rolam e só o Enter aperta (só botões). Numa
      Samsung TV (`tizenTvProvider`), o app usa os do Android (`remoteShortcuts` em `lib/widgets/tizen_remote.dart`,
      no `MaterialApp.shortcuts`): setas movem o foco, Select aperta.
    - **Teclas (achado):** o motor da TV manda nomes que o Flutter não conhece (medido no emulador com
      `ecp-cli keycode`, os códigos do controle em `emulator-resources/skins/.../controller/*/layout.xml`: voltar 1,
      OK 28, play 200, pausa 201, play/pausa 244, avançar 208, voltar rápido 168, parar 166):
      voltar `XF86Back`/10009 (com `code` Escape), play `XF86AudioPlay`/415, pausa `XF86AudioPause`/19, play/pausa
      `XF86PlayBack`/10252, avançar `XF86AudioNext`/417, voltar rápido `XF86AudioRewind`/412, parar
      `XF86AudioStop`/413; o centro é `Enter`/13; o "Go" do teclado da TV é `Select`/65376. As teclas de mídia só
      chegam depois do `tizen.tvinputdevice.registerKey`. Com o teclado da TV aberto, o centro e as setas ficam com
      ele (a página recebe só `229` e `input`), e o voltar fecha o teclado (a página recebe `Cancel`/65385, não o
      10009). O evento `softkeyboardchange` não vem no 7.0.
    - **Tradução antes do Flutter (achado):** o motor web do Flutter escuta as teclas no `window` (captura) desde
      antes do `main()`, então traduzir em Dart chega tarde: ele já reagiu à tecla crua (o "Go" como Select reabria
      o teclado). A tradução é o `web/tizen.js`, que o `build_tizen.sh` carrega antes do `flutter_bootstrap.js`
      (o arquivo vai em todo build web, mas só o da TV o carrega): pede as teclas de mídia, reenvia cada uma com o
      nome padrão (MediaPlay...), o voltar como `BrowserBack`, e troca centro e "Go": Enter vira Select (o centro do
      app: aperta e, num campo, abre o teclado) e o Select do teclado vira Enter com `keyCode` 13 (o que faz o
      campo se enviar). Um teclado USB na TV conta como o controle (Enter vira centro).
    - Voltar: `TizenRemote` (`lib/widgets/tizen_remote.dart`, no `builder` do app) lê `BrowserBack` no
      `HardwareKeyboard` e chama `routerDelegate.popRoute()` (o mesmo que o voltar do Android alcança, com os
      `PopScope`); se nada sai, `tizen.application.getCurrentApplication().exit()`. Não usa `handlePopRoute`: na
      web, sem nada a sair, ele chama `SystemNavigator.pop`, que volta o histórico do navegador e deixa o router
      sem entradas.
    - No emulador: o campo com foco ao abrir não abre mais o teclado da TV (`inputmode="none"` do `RemoteInput`
      é respeitado, depois de uma instalação limpa); o centro no campo abre; o "Go" envia o formulário (o
      endereço foi enviado ao servidor); o voltar com o teclado aberto só fecha o teclado; o voltar na tela
      Conectar fecha o app (volta ao Smart Hub).
  - **Em investigação:** reaberto pelo `tizen_emulator.sh debug` (depois de o app ter fechado com o teclado
    usado), o teclado da TV aparecia já aberto na tela Conectar. Pode ser o teclado do sistema que ficou de antes
    ou o foco automático: conferir com um log desde o carregamento (`Page.addScriptToEvaluateOnNewDocument` com
    `focusin`/`resize`) numa abertura limpa.
  - **Feito (nos testes):**
    - Play e pausa separados: o controle da Samsung tem play, pausa e parar. Num controle (`remote`) o play só toca
      (`PlayerAction.play`); no teclado ele segue alternando, porque no Linux a tecla única de play/pausa de um
      teclado chega como play (`playerActionFor`).
    - Dispositivo "Samsung TV" nos testes (`TestDevice.samsungTv`: o tamanho da TV, `remote`, Linux, e um
      `FakeTizenTv` no `tizenTvProvider` que conta os `exit`); nele o `pressOnTheRemote` manda as teclas como o
      navegador da TV, o voltar como `browserBack` (o `TizenRemote`, não o `handlePopRoute`). Cenários
      `samsung_tv.feature` em `browse/` (o voltar sai da página e de Configurações e, na home, fecha o app; setas,
      centro), `player/` (play e pausa separados, parar e voltar guardam o ponto, voltar fecha as configurações) e
      `reader/`.
    - No Chrome, `integration_test/web_tizen_test.dart`: o `tizen.js` numa página própria (um iframe, com um
      `window.tizen` falso, para os ouvintes que ele deixa não pegarem os outros testes da mesma execução) dá os
      nomes padrão às teclas com os `keyCode` da Samsung e pede as de mídia; e o motor web do Flutter lê esses nomes
      como as teclas que o app espera (`browserBack`, `mediaPlay`..., `select`).
    - `tool/tizen_emulator.sh debug` tenta de novo por 30 s: logo depois de ligar o emulador, o `sdb` responde antes
      do gerenciador de apps.
  - **Falta (pede o Tizen Studio: "Rebuild Container" nesta branch, o estágio `tizen` do `Dockerfile`):**
    - **Primeiro, a escala:** o app web de uma TV Samsung tem 1920×1080 px CSS com `devicePixelRatio` 1 (a
      conferir no inspetor: `innerWidth`, `devicePixelRatio`), o dobro dos 960×540 dp da Android TV, para os quais
      o layout de TV e a margem de overscan (`tvOverscan`, 5 % de 540) foram feitos: tudo sairia com metade do
      tamanho. Se for assim, na Samsung o app desenha numa tela lógica de 960×540, ampliada 2× (na raiz, um
      `MediaQuery` com o tamanho dividido e a imagem ampliada; não um `devicePixelRatio` falso, que faria o
      CanvasKit desenhar em 4K).
    - `navigator.platform` começa com "Linux" (o Flutter web toma a plataforma dele; os testes supõem Linux).
    - No emulador: entrar (usuário e senha pelo teclado da TV), navegar com as setas, abrir e tocar um filme,
      play, pausa, avançar e voltar rápido, parar, voltar até a home e fechar; o centro segurado (o `ecp-cli
      keycode 28 press`/`release`) como toque longo no card (o Tizen repete a tecla?). Os cenários de segurar o
      centro e da tecla de menu ficam só na Android TV até lá.
    - Descanso de tela: na TV o leitor parado por minutos pode cair no descanso (`staysOn` não faz nada no
      `TvAppWindow`); `webapis.appcommon.setScreenSaver` pede o `webapis.js` da Samsung. Conferir na S4.
    - Atualizar este plano, `docs/guides/tech-stack.md` se preciso, e `tool/check.sh` verde.
- **S3, reprodução no Tizen:** o perfil de dispositivo do Tizen (direct play do que o motor toca), conferido no
  emulador e depois na TV; legendas e troca de faixa como na W2.
- **S4, na TV de verdade e entrega:** instalar pelo `sdb` com o certificado Samsung (`tool/build_tizen.sh --sign
  <perfil>`), conferir desempenho, foco, teclas e codecs na TV; guia em `docs/guides/` (modo desenvolvedor,
  certificado, instalar); o `.wgt` no CI e no release. O certificado Tizen genérico não serve (nem o emulador o
  aceita): a decidir entre o CI entregar o `.wgt` sem assinar (cada um assina com o seu certificado Samsung) ou o
  certificado do projeto nos secrets do GitHub.

**R — Rede: buffer e qualidade automáticos (feita: R1 a R4)**
O app mede a rede até o servidor, escolhe a transmissão que cabe nela e decide quanto deixar carregado. Os números
abaixo saíram da libmpv 0.37 do container contra um servidor HTTP de velocidade controlada (2026-12-26).

Decisões:
- **Módulo próprio, `lib/features/streaming/`.** Quem decide não acessa rede nem player: `domain/` (pasta nova no
  padrão das features) é Dart puro, `data/` mede e guarda, `application/` coordena. O player usa o módulo pelo
  `StreamingAdvisor`, a única porta de entrada; o módulo não conhece o player. Só `player/data/mpv_*.dart` sabe das
  opções do mpv e do hls.js.
- **Buffer em segundos, com teto em bytes por aparelho** (`BufferBudget`: 300 MB no desktop, 100 MB no celular e no
  navegador, 64 MB na TV, já com o que fica para trás). Só segundos não bastam: 60 s de um vídeo de 80 Mbps são
  600 MB. São valores iniciais, a calibrar nos aparelhos.
- **Só em memória (decidido com o usuário).** O media_kit liga `cache-on-disk`, e nesse modo o `demuxer-max-bytes` só
  conta metadados: num link de 400 Mbps o mpv baixou 1 GB em 20 s para `~/.cache/mpv`, o filme inteiro. O custo:
  uma queda longa da rede não é mais coberta por um filme já baixado.
- **"Automática" é a qualidade padrão (decidido com o usuário)**, sem mexer em quem já escolheu uma. O custo é o
  servidor converter mais em redes lentas.
- **Sem o HLS adaptativo do servidor:** no 12.4 ele não atua na rede local e só oferece variações pequenas de bitrate
  (`DynamicHlsHelper`).

| Rede ÷ bitrate do vídeo | Buffer alvo | Carrega antes de tocar |
|---|---|---|
| 4× ou mais | 60 s | nada |
| 2 a 4× | 120 s | nada |
| 1,3 a 2× | 300 s | 5 s |
| menos de 1,3× | o que couber no teto | 10 s |
| não se sabe | 120 s | nada |

- **R1, buffer (feita):**
  - `Bitrate` (bits/s, para não confundir com os bytes/s do mpv), `NetworkEstimate`, `BufferBudget`, `BufferPlan`,
    `BufferPolicy` (a tabela) e `StreamingAdvisor`.
  - `PlayerEngine.open` pede um `BufferPlan`. No mpv vira `cache-secs`, `demuxer-max-bytes` e
    `demuxer-max-back-bytes`, sem cache em disco; no hls.js, `maxBufferSize` e `maxMaxBufferLength` (patch do
    media_kit). `MediaSourceInfo.bitrate` é o do arquivo; o de uma transcodificação era desconhecido até a R3.
  - O Chrome (visto no 158) toca HLS sozinho, e o media_kit preferia isso ao hls.js: o limite não valia. O patch agora
    usa o hls.js onde ele funciona, e o HLS do navegador só onde não. Vale também para o Safari, ainda não testado.
  - Pausa longa: com o buffer cheio a conexão fica parada, e um proxy pode fechá-la. Conferido com um servidor que
    derruba quem não lê por 5 s: o mpv reconecta de onde estava, sem falha na posição nem no buffer.
  - Limite do navegador: um arquivo tocado direto no `<video>` é ele quem carrega.
  - Falta: conferir num aparelho Android que nada mais vai para o disco e o consumo de memória, e o mesmo na TV.
- **R2, medição (feita):**
  - `NetworkProbe` baixa bytes do `/Playback/BitrateTest` (500 kB, 2 MB, 10 MB, até um download durar 400 ms), em no
    máximo 2 s; o que veio até ali também conta. Falhar não impede de tocar: vale o plano de rede
    desconhecida.
  - `NetworkEstimateStore` guarda a última estimativa por endereço do servidor (o mesmo servidor em casa e de fora são
    duas redes), nos arquivos do app. Vale por 10 minutos: o celular troca de rede sem o app saber.
  - `NetworkMeter` aprende com o próprio vídeo: a velocidade que o mpv informa (`demuxer-cache-state`, uma vez por
    segundo), só com o buffer claramente abaixo dos limites; média das últimas 10. Assim o próximo vídeo muitas vezes
    não mede nada.
  - Uma transcodificação não ensina nada: chega na velocidade em que o servidor a faz. Música não espera medição.
  - O log mostra a estimativa, o buffer de cada vídeo e, nos diagnósticos, `cache-speed` e `demuxer-cache-duration`.
  - Limites do navegador: o `<video>` não diz a velocidade do que carrega, então na web só há o teste antes de tocar.
    E o `startAfter` não vale lá: tocar segundos depois do clique, com som, alguns navegadores bloqueiam.
- **R3, qualidade "Automática" (feita):**
  - `QualityChoice` (`AutomaticQuality`, `MaximumQuality`, `LimitedQuality`) é o que o usuário escolheu;
    `QualityPolicy` faz dela um `QualityLimit`, que o `prepare` recebe. Automática: 75 % do medido, no mínimo
    420 kbps, e sem limite com rede desconhecida ou acima de 1 Gbps (o servidor conta em 32 bits). Se o arquivo
    couber, vem o original. Um limite escolhido vale como está, seja qual for a rede.
  - Guardada na mesma chave de antes: ausente é Automática, `null` é Máxima, número é o limite. Quem já tinha
    escolhido fica como estava; quem nunca mexeu passa para a Automática.
  - A medição começa na página do filme, da série, da temporada ou do episódio. Tocar direto da home sem estimativa
    recente pode esperar até 2 s, porque o pedido ao servidor agora depende da medida. Música nunca espera nem é
    limitada pela Automática.
  - Servidor que não converte: o 12.4 oferece a conversão mesmo a quem não tem permissão
    (`EnableVideoPlaybackTranscoding`) e falha ao tocar; só não oferece quando áudio e remux também estão proibidos.
    A Automática confere a permissão no `/Users/Me` quando o plano é converter, e sem ela toca o original com o maior
    buffer possível. Um limite escolhido não cede.
  - O bitrate de uma conversão por limite é o próprio limite, e o buffer sai dele. Uma conversão por outro motivo
    (formato, faixa) continua desconhecida: o servidor escolhe o bitrate.
  - Limite conhecido: uma conversão não ensina a velocidade da rede, então uma medida baixa demais vale até vencer
    (10 minutos). A R4 trata disso.
- **R4, adaptação durante o vídeo (feita):**
  - `StreamMonitor` olha o player uma vez por segundo (`StreamLook`: posição, até onde carregou, pausa, velocidade) e
    diz como o vídeo vai (`StreamHealth`): quanto há à frente e quantos segundos de vídeo chegam por segundo. Só usa
    o que todo player informa, então vale também na web. Uma busca, uma pausa ou outra velocidade recomeçam a conta.
  - `AdaptationPolicy` manda baixar com menos de 15 s à frente, acabando em até 10 s no ritmo dos últimos 10. Antes
    disso a média ainda conta os segundos bons, e o limite sairia alto demais (duas trocas em vez de uma). Não baixa
    se nada chega, nem se a rede medida pelo mpv dá conta do vídeo (só uma cena pesada).
  - O que a rede carrega nessa hora é a taxa de chegada vezes o bitrate do vídeo, e vale como estimativa só para esse
    vídeo: não é gravada, e o próximo mede de novo. A `QualityPolicy` faz dela o limite, como na R3.
  - Sobe só onde o vídeo para de qualquer jeito: no próximo item, ao retomar depois de uma queda, e ao voltar de uma
    pausa de 1 minuto ou mais, se o novo limite for ao menos 1,25 vez o de antes.
  - A troca reabre o stream de onde o vídeo está naquele instante (antes, de onde estava ao pedir). Uma reabertura
    por vez. Servidor que não converte é consultado uma vez, e o vídeo segue.
  - "Qualidade" no menu do player: a mesma escolha de Configurações, com o que a Automática decidiu ("Automática ·
    6 Mbps"). O menu rola quando não cabe (celular deitado). Não aparece para música.
  - Falta: conferir numa rede ruim de verdade, no celular e na TV.

**O — Offline: baixar e tocar sem conexão (O1 a O3 feitas; falta a O4)**
Baixar conteúdo e reproduzir tudo sem o servidor.

Decisões (com o usuário):
- Todas as plataformas têm a opção. Onde não der para guardar dentro do app, ele oferece o download do arquivo.
- Só o arquivo original, sem conversão.
- Sem conexão, o app mostra só o que foi baixado.
- "Baixar só no Wi-Fi", ligado por padrão no celular e no tablet. Ficam de fora: apagar depois de assistir, baixar os
  próximos episódios sozinho e escolher a pasta.

- **O1, baixar e tocar no Linux e no Android (feita):**
  - Módulo `lib/features/downloads/`. O `DownloadStore` guarda uma pasta por servidor e usuário e uma por item: o
    arquivo, o `item.json` (a resposta crua do servidor), imagens, legendas externas e miniaturas da barra. O que o
    usuário quer está no disco; o `DownloadEngine` só executa. Por isso um download esquecido pelo sistema continua
    quando o app abre: `LighthouseApp` mantém o `downloadsProvider` vivo em qualquer tela.
  - Motores: no Android, `background_downloader`; no Linux, dio com `Range`/`If-Range` sobre um `.part`. Dois por vez.
    O download só vale como pronto se o tamanho bater com o que o servidor informou.
  - O token nunca é gravado com o download. A pasta de downloads e os arquivos de fila do pacote, que guardam o
    token, ficam fora do backup do Android.
  - Player e leitor perguntam primeiro ao `localMediaProvider`. O plano local é tocado do arquivo, sem medir a rede e
    sem oferecer qualidade.
  - Botão na página do item e no menu do cartão, só quando o servidor diz `CanDownload`. Tela Downloads. Ao sair da
    conta, o app pergunta se apaga os baixados.
  - Conferido no emulador (Android 16): app em segundo plano, modo avião, troca de Wi-Fi por dados móveis e retomada
    no byte certo, com o mesmo MD5 no fim.
  - Limites de plataforma: no Android, o processo morto à força recomeça o arquivo do zero. No Linux, nada baixa com
    o app fechado. "Só no Wi-Fi" não aparece na TV: a opção do pacote bloquearia a rede a cabo. Web e Samsung TV: O4.
  - Falta: um filme de vários GB num celular de verdade; se o Android baixa num Wi-Fi sem internet, só com o servidor
    local (a documentação do pacote diz que pode não funcionar); se o Google Play pede alguma declaração. A página dele sobre
    serviços em primeiro plano recomenda a transferência iniciada pelo usuário, mas não diz se ela precisa ser
    declarada: o Play Console mostra no envio.
- **O2, sem conexão (feita):**
  - Módulo `lib/features/offline/`. `OfflineLibrary` implementa `LibraryRepository` com o que está nos downloads, e
    `libraryRepositoryProvider` escolhe entre ela e a do servidor (`offlineProvider`: servidor fora e algo baixado).
    As telas são as mesmas: home, bibliotecas, busca, próximo episódio e próxima faixa. Sem nada baixado, as telas
    ficam como estavam e a faixa avisa que o app continua tentando.
  - O app abre sem o servidor: espera 5 s pela resposta da sessão guardada e segue com o que tem. Com ele aberto, um
    pedido parado há 4 s já faz o app conferir se o servidor caiu.
  - Imagens: `LibraryPicture` lê da rede ou da pasta do download, no lugar dos `Image.network`. Fotos do elenco não
    são guardadas: aparecem as iniciais.
  - `WatchLog` substitui `PendingReports` e `PendingReading`: uma entrada por item (posição, assistido, quando), em
    disco, por servidor e usuário. Ao voltar a conexão, o app lê o estado no servidor e envia por
    `POST /UserItems/{id}/UserData` com `LastPlayedDate`. Se lá houver algo mais recente, a posição local é
    descartada; "assistido" sempre vale. O leitor passou a mandar a data também com conexão, senão a comparação não
    valeria para livros.
  - Essa rota grava o valor como veio. Por isso o app aplica as regras do servidor (posição mínima e máxima, duração
    mínima), lidas de `GET /System/Configuration` enquanto há conexão; sem elas, os padrões (5 %, 90 %, 300 s).
  - Quem recarrega as telas na volta é `reloadAfterOutageProvider`, ouvido pelo app: a biblioteca agora depende da
    conexão, e a conexão não pode invalidar quem depende dela.
  - Conferido com o app real: no Linux, filme, música e livro com a conexão cortada, o app reaberto e o servidor
    recebendo tudo na volta (`integration_test/features/offline.feature`); no emulador Android, um filme em modo
    avião.
  - Limites: a comparação usa o relógio do aparelho, e um relógio errado muda quem ganha. Web e Samsung TV ainda não
    baixam nada (O4), então nelas nada muda sem conexão.
- **O3, grupos (feita):**
  - Série, temporada, álbum e pasta de livros (`DownloadGroup`) têm o botão Baixar na página e no menu do cartão; a
    pasta de livros, na barra do topo. Ele sempre abre uma folha com quantos arquivos são e o tamanho: baixar tudo,
    o que falta, ou só os não assistidos. A lista com os tamanhos só é pedida nessa hora, porque a de uma série longa
    é grande. O servidor não informa o tamanho dos livros.
  - O grupo não é gravado: é o conjunto dos downloads que têm a mesma série, álbum ou pasta. "3 de 10" conta o que foi
    pedido, não o que existe no servidor. Por isso, com tudo aqui, o botão diz "10 baixados", e não "Baixado".
  - Os arquivos do grupo entram na fila de uma vez, com o que a lista informa, e são gravados logo: fechar o app no meio
    não perde nenhum. A descrição completa, as imagens e as legendas de cada um são pedidas uma por vez, em ordem.
    Com o servidor fora, a fila para e tenta de novo a cada 30 s.
  - O espaço é conferido para a soma: ou cabe tudo, ou nada começa.
  - Tela Downloads: dois ou mais do mesmo grupo viram uma linha, que abre e fecha, com pausar, continuar e opções.
  - Conferido no emulador (Android 16): uma série com um episódio já baixado, o app em segundo plano enquanto o
    terceiro arquivo começa, e a série pausada e retomada do mesmo ponto pela tela Downloads.
  - Limite: cada download guarda a própria cópia das imagens da série ou do álbum, para poder ser apagado sozinho.
- **O4, web e Samsung TV:** medir quanto cabe, guardar em partes no IndexedDB ou oferecer o arquivo, e service worker
  em HTTPS.

**F5+ — Pós-MVP (planejar em detalhe ao chegar)**
MPRIS (D-Bus), gamepads (demais inputmaps; o controle remoto da TV entra na TV1), WebSocket de sessão (controle
remoto a partir de outro cliente), múltiplos servidores/perfis, troca de refresh rate e passthrough de áudio no
desktop (no Android TV, na TV4), Windows e macOS.

## Arquivos de referência a reaproveitar (lógica, não código)

- `jellyfin-desktop/native/nativeshell.js` — `getDeviceProfile()` e lista de features.
- `jellyfin-desktop/native/mpvVideoPlayer.js` — como o web client conduz o mpv (faixas, seek, eventos).
- `jellyfin-desktop/src/player/PlayerComponent.cpp` — opções de mpv usadas (hwdec, cache, áudio).
- `jellyfin-desktop/resources/inputmaps/keyboard.json` — atalhos.
- `jellyfin/Jellyfin.Api/Controllers/` — fonte da verdade dos endpoints (atenção: fonte é 13.x, servidor é 12.4;
  o teste de contrato roda contra o 12.4).

## Verificação

1. Reconstruir o dev container; `curl $JELLYFIN_TEST_URL/System/Info/Public` responde.
2. `tool/check.sh` → formato, análise, unitários/widget, `--tags server`, `integration_test` sob Xvfb, tudo verde.
3. Manual: `flutter run -d linux` contra o servidor de dev (`$JELLYFIN_URL`), logar, tocar o Test Movie com som e
   legenda, sair no meio e conferir "Continuar assistindo".
