// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Lighthouse';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageHelp =>
      'Dos textos do app. Títulos e sinopses vêm do servidor, no idioma dele.';

  @override
  String failureUnreachable(String url) {
    return 'Não foi possível acessar $url. Confira o endereço e se o servidor está ligado.';
  }

  @override
  String failureNotJellyfin(String url) {
    return '$url não parece ser um servidor Jellyfin.';
  }

  @override
  String failureDifferentServer(String url) {
    return '$url leva a outro servidor Jellyfin, diferente do primeiro endereço.';
  }

  @override
  String failureNotSetUp(String url) {
    return 'O servidor em $url ainda não foi configurado. Abra-o no navegador e conclua o assistente de configuração.';
  }

  @override
  String get failureUnauthorized => 'Usuário ou senha incorretos.';

  @override
  String get failureServerBadCertificate =>
      'O certificado de segurança do servidor não é válido.';

  @override
  String get failureServerUnexpected => 'Resposta inesperada do servidor.';

  @override
  String failureServerStatus(int status) {
    return 'O servidor respondeu com o erro $status.';
  }

  @override
  String get failureStorageKeyring =>
      'Não foi possível guardar o login no chaveiro do sistema.';

  @override
  String get failureStorageDisk => 'Não foi possível salvar no disco.';

  @override
  String failureNotPlayable(String reason) {
    return 'Este item não pode ser reproduzido ($reason).';
  }

  @override
  String get failurePlayer =>
      'A reprodução falhou: não foi possível abrir o vídeo.';

  @override
  String get failureNotReadable =>
      'O formato deste livro ainda não é suportado.';

  @override
  String get errorUnknown => 'Algo deu errado.';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get back => 'Voltar';

  @override
  String get more => 'Mais';

  @override
  String get moreLibraries => 'Mais';

  @override
  String runtimeHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}min';
  }

  @override
  String runtimeHours(int hours) {
    return '${hours}h';
  }

  @override
  String runtimeMinutes(int minutes) {
    return '${minutes}min';
  }

  @override
  String runtimeSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String episodeNumber(int season, int episode) {
    return 'T$season:E$episode';
  }

  @override
  String episodeOnly(int episode) {
    return 'E$episode';
  }

  @override
  String get bookRead => 'Lido';

  @override
  String bookPercentRead(int percent) {
    return '$percent% lido';
  }

  @override
  String bookVolumes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count volumes',
      one: '1 volume',
    );
    return '$_temp0';
  }

  @override
  String get seriesOfBooks => 'Série';

  @override
  String get signIn => 'Entrar';

  @override
  String serverNameAndUrl(String name, String url) {
    return '$name · $url';
  }

  @override
  String get username => 'Usuário';

  @override
  String get usernameMissing => 'Digite seu usuário.';

  @override
  String get password => 'Senha';

  @override
  String get showPassword => 'Mostrar senha';

  @override
  String get hidePassword => 'Ocultar senha';

  @override
  String get changeServer => 'Trocar de servidor';

  @override
  String get connectTitle => 'Conectar a um servidor';

  @override
  String get connectSubtitle => 'Digite o endereço do seu servidor Jellyfin.';

  @override
  String get serverAddress => 'Endereço do servidor';

  @override
  String get fallbackAddress => 'Endereço alternativo (opcional)';

  @override
  String get fallbackAddressHint =>
      'Usado quando o primeiro não responde, por exemplo fora de casa.';

  @override
  String get serverAddressMissing => 'Digite o endereço do servidor.';

  @override
  String get connect => 'Conectar';

  @override
  String offlineBanner(String server) {
    return 'Sem conexão com $server. Tentando de novo…';
  }

  @override
  String get theServer => 'o servidor';

  @override
  String get retryNow => 'Tentar agora';

  @override
  String get home => 'Início';

  @override
  String get searchTooltip => 'Buscar (Ctrl+F)';

  @override
  String get searchHintShort => 'Títulos, pessoas, gêneros';

  @override
  String get darkTheme => 'Tema escuro';

  @override
  String get lightTheme => 'Tema claro';

  @override
  String get settings => 'Configurações';

  @override
  String get signOut => 'Sair';

  @override
  String get signedOutNotice => 'Você saiu da sua conta.';

  @override
  String get sessionExpiredNotice => 'Sua sessão terminou. Entre novamente.';

  @override
  String get profile => 'Perfil';

  @override
  String get heroMovie => 'FILME';

  @override
  String get heroSeries => 'SÉRIE';

  @override
  String get heroGoingOn => 'CONTINUAR ASSISTINDO';

  @override
  String get play => 'Reproduzir';

  @override
  String playEpisode(String episode) {
    return 'Reproduzir $episode';
  }

  @override
  String get episodes => 'Episódios';

  @override
  String get moreInfo => 'Mais informações';

  @override
  String get next => 'Próximo';

  @override
  String get previous => 'Anterior';

  @override
  String get slide => 'Slide';

  @override
  String get noLibraries =>
      'Ainda não há bibliotecas. Crie uma no servidor ou peça acesso ao administrador.';

  @override
  String get continueWatching => 'Continuar assistindo';

  @override
  String get nextUp => 'A seguir';

  @override
  String get continueReading => 'Continuar lendo';

  @override
  String latestIn(String library) {
    return 'Novidades em $library';
  }

  @override
  String get myMedia => 'Minhas mídias';

  @override
  String get read => 'Ler';

  @override
  String get resume => 'Continuar';

  @override
  String episodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios',
      one: '1 episódio',
    );
    return '$_temp0';
  }

  @override
  String seasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temporadas',
      one: '1 temporada',
    );
    return '$_temp0';
  }

  @override
  String get markUnwatched => 'Marcar como não assistido';

  @override
  String get markWatched => 'Marcar como assistido';

  @override
  String get removeFromResume => 'Remover de Continuar assistindo';

  @override
  String get removedFromResume => 'Removido de Continuar assistindo';

  @override
  String get undo => 'Desfazer';

  @override
  String get details => 'Detalhes';

  @override
  String get loading => 'Carregando';

  @override
  String get nothingHere => 'Nada por aqui ainda.';

  @override
  String get searchHint => 'Buscar filmes, séries, músicas';

  @override
  String nothingFound(String term) {
    return 'Nada encontrado para \"$term\".';
  }

  @override
  String get movies => 'Filmes';

  @override
  String get shows => 'Séries';

  @override
  String get albums => 'Álbuns';

  @override
  String get songs => 'Músicas';

  @override
  String get books => 'Livros';

  @override
  String resumeFrom(String position) {
    return 'Continuar de $position';
  }

  @override
  String get startOver => 'Do começo';

  @override
  String continueReadingPercent(int percent) {
    return 'Continuar lendo · $percent%';
  }

  @override
  String get markUnread => 'Marcar como não lido';

  @override
  String get markRead => 'Marcar como lido';

  @override
  String get watched => 'Assistido';

  @override
  String get seasons => 'Temporadas';

  @override
  String get tracks => 'Faixas';

  @override
  String get playback => 'Reprodução';

  @override
  String get maxQuality => 'Qualidade máxima';

  @override
  String get maxQualityHelp =>
      'Neste aparelho. Na automática, o servidor converte para baixo o que não cabe na rede.';

  @override
  String get qualityAutomatic => 'Automática';

  @override
  String get qualityMaximum => 'Máxima';

  @override
  String get appearance => 'Aparência';

  @override
  String get account => 'Conta';

  @override
  String get about => 'Sobre';

  @override
  String get appLicense =>
      'Software livre sob a GNU GPL, versão 3 ou posterior.';

  @override
  String get openSourceLicenses => 'Licenças de código aberto';

  @override
  String get privacyPolicy => 'Política de privacidade';

  @override
  String get audioLanguage => 'Idioma do áudio';

  @override
  String get audioLanguageHelp =>
      'Tocado quando o arquivo tem. Fica salvo na sua conta no servidor.';

  @override
  String get fileDefault => 'O padrão do arquivo';

  @override
  String get subtitleLanguage => 'Idioma da legenda';

  @override
  String get anyLanguage => 'Qualquer um';

  @override
  String get showSubtitles => 'Mostrar legendas';

  @override
  String get subtitlesDefault => 'Quando o arquivo indicar';

  @override
  String get subtitlesSmart => 'Quando o áudio estiver em outro idioma';

  @override
  String get subtitlesAlways => 'Sempre';

  @override
  String get subtitlesForced => 'Só legendas forçadas';

  @override
  String get subtitlesNever => 'Nunca';

  @override
  String get lockControls => 'Bloquear controles';

  @override
  String get holdToUnlock => 'Segure para desbloquear';

  @override
  String get chapters => 'Capítulos';

  @override
  String chapterNumber(int number) {
    return 'Capítulo $number';
  }

  @override
  String seasonNumber(int number) {
    return 'Temporada $number';
  }

  @override
  String get previousSeason => 'Temporada anterior';

  @override
  String get nextSeason => 'Próxima temporada';

  @override
  String get panelPreviousEpisode => 'Episódio anterior';

  @override
  String get panelNextEpisode => 'Próximo episódio';

  @override
  String get panelPreviousChapter => 'Capítulo anterior';

  @override
  String get panelNextChapter => 'Próximo capítulo';

  @override
  String chapterOfTotal(int number, int total) {
    return 'Capítulo $number de $total';
  }

  @override
  String episodeOfTotal(int number, int total) {
    return 'Episódio $number de $total';
  }

  @override
  String get playingNow => 'Reproduzindo';

  @override
  String get panelBackToVideo => 'Voltar ao vídeo';

  @override
  String get watchAgain => 'Assistir de novo';

  @override
  String get close => 'Fechar';

  @override
  String get autoplayNext => 'Reproduzir o próximo episódio automaticamente';

  @override
  String get swipeLevels => 'Deslizar para brilho e volume';

  @override
  String get swipeLevelsHelp =>
      'Para cima ou para baixo no vídeo: a metade esquerda muda o brilho, a direita o volume.';

  @override
  String get swipeSeek => 'Deslizar para avançar e voltar';

  @override
  String get swipeSeekHelp =>
      'Para os lados no vídeo: volta ou avança, mais longe quanto maior o gesto.';

  @override
  String themeNotUsed(String file, String error) {
    return '$file: não usado ($error)';
  }

  @override
  String get theme => 'Tema';

  @override
  String get themeHelp => 'Cores, tipografia e formas, de um design system.';

  @override
  String themeFromFolder(String name) {
    return '$name (sua pasta)';
  }

  @override
  String get mode => 'Modo';

  @override
  String get singleMode => 'Este tema tem um modo só.';

  @override
  String get modeDark => 'Escuro';

  @override
  String get modeLight => 'Claro';

  @override
  String get modeSystem => 'Sistema';

  @override
  String get yourThemes => 'Seus temas';

  @override
  String yourThemesHelp(String folder) {
    return 'Coloque o tokens.json de um design system em $folder: ele aparece aqui na hora, e as mudanças valem assim que você salva.';
  }

  @override
  String get openFolder => 'Abrir pasta';

  @override
  String themeIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemas de tema',
      one: '1 problema de tema',
    );
    return '$_temp0';
  }

  @override
  String playbackStopped(String position) {
    return 'A reprodução parou em $position: a conexão com o servidor caiu.';
  }

  @override
  String get quality => 'Qualidade';

  @override
  String get qualityChangeFailed => 'Não foi possível trocar a qualidade.';

  @override
  String get trackChangeFailed => 'Não foi possível trocar a faixa.';

  @override
  String get subtitlesOff => 'Desligadas';

  @override
  String withShortcut(String label, String shortcut) {
    return '$label ($shortcut)';
  }

  @override
  String get keySpace => 'Espaço';

  @override
  String get back10 => 'Voltar 10 segundos';

  @override
  String get pause => 'Pausar';

  @override
  String get forward10 => 'Avançar 10 segundos';

  @override
  String get subtitles => 'Legendas';

  @override
  String get fullScreen => 'Tela cheia';

  @override
  String get turnUpright => 'Girar para retrato';

  @override
  String get turnSideways => 'Girar para paisagem';

  @override
  String get exitFullScreen => 'Sair da tela cheia';

  @override
  String get zoomIn => 'Ampliar';

  @override
  String get zoomOut => 'Página inteira';

  @override
  String get floatingWindow => 'Janela flutuante';

  @override
  String get backToWindow => 'Voltar à janela';

  @override
  String get volume => 'Volume';

  @override
  String get mute => 'Silenciar';

  @override
  String get unmute => 'Ativar som';

  @override
  String get transcoding => 'Convertendo';

  @override
  String get directPlay => 'Reprodução direta';

  @override
  String get directStream => 'Transmissão direta';

  @override
  String get playMethod => 'Reprodução';

  @override
  String get pausedLabel => 'Pausado';

  @override
  String timeLeft(String time) {
    return 'Restam $time';
  }

  @override
  String get comingUp => 'A seguir';

  @override
  String get allEpisodes => 'Todos os episódios';

  @override
  String get allChapters => 'Todos os capítulos';

  @override
  String nextEpisodeNumber(String number) {
    return 'Próximo · $number';
  }

  @override
  String get seekPosition => 'Posição';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String seconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String positionOf(String position, String length) {
    return '$position de $length';
  }

  @override
  String get speedNormal => 'Normal';

  @override
  String get audio => 'Áudio';

  @override
  String get speed => 'Velocidade';

  @override
  String endsAt(String time) {
    return 'Termina às $time';
  }

  @override
  String get watchNow => 'Assistir agora';

  @override
  String get hide => 'Ocultar';

  @override
  String get bookEndNext => 'PRÓXIMO DA SÉRIE';

  @override
  String get bookEnd => 'FIM';

  @override
  String get readNow => 'Ler agora';

  @override
  String get closeBook => 'Fechar livro';

  @override
  String upNextIn(int seconds) {
    return 'A SEGUIR · EM $seconds S';
  }

  @override
  String trackNumber(int number) {
    return 'Faixa $number';
  }

  @override
  String backToPage(int page) {
    return 'Voltar à página $page';
  }

  @override
  String get contentsAndBookmarks => 'Sumário e marcadores';

  @override
  String get removeBookmark => 'Remover marcador';

  @override
  String get bookmarkPage => 'Marcar esta página';

  @override
  String get display => 'Exibição';

  @override
  String pageOf(int page, int count) {
    return 'Página $page de $count';
  }

  @override
  String pagesOf(int first, int last, int count) {
    return 'Páginas $first–$last de $count';
  }

  @override
  String get contents => 'Sumário';

  @override
  String get bookmarks => 'Marcadores';

  @override
  String get noContents => 'Este livro não tem sumário.';

  @override
  String get noBookmarks =>
      'Ainda não há marcadores. O botão de marcador no alto marca a página em que você está.';

  @override
  String page(int page) {
    return 'Página $page';
  }

  @override
  String get smallerText => 'Texto menor';

  @override
  String percent(int value) {
    return '$value%';
  }

  @override
  String get largerText => 'Texto maior';

  @override
  String get readerTheme => 'Tema';

  @override
  String get readerFont => 'Fonte';

  @override
  String get fontSizeLabel => 'Tamanho da fonte';

  @override
  String get lineHeight => 'Altura da linha';

  @override
  String get lessLineHeight => 'Menos espaço entre as linhas';

  @override
  String get moreLineHeight => 'Mais espaço entre as linhas';

  @override
  String get letterSpacing => 'Espaçamento entre caracteres';

  @override
  String get lessLetterSpacing => 'Menos espaço entre as letras';

  @override
  String get moreLetterSpacing => 'Mais espaço entre as letras';

  @override
  String get justify => 'Justificar';

  @override
  String get alignLeft => 'Alinhar à esquerda';

  @override
  String get alignJustified => 'Justificado';

  @override
  String get pageLayout => 'Layout da página';

  @override
  String get layoutAuto => 'Automático';

  @override
  String get layoutSingle => 'Uma página';

  @override
  String get layoutDouble => 'Duas páginas';

  @override
  String get readingDirection => 'Sentido de leitura';

  @override
  String get directionWestern => 'Ocidental';

  @override
  String get directionManga => 'Mangá';

  @override
  String get directionLeftToRight => 'Da esquerda para a direita';

  @override
  String get directionRightToLeft => 'Da direita para a esquerda';

  @override
  String get readerLight => 'Claro';

  @override
  String get readerSepia => 'Sépia';

  @override
  String get readerDark => 'Escuro';

  @override
  String trackTitled(String language, String title) {
    return '$language · $title';
  }

  @override
  String get trackForced => 'Forçada';

  @override
  String get libraries => 'Bibliotecas';

  @override
  String get navSearch => 'Buscar';

  @override
  String get mediaNotificationChannel => 'Reprodução';

  @override
  String get notes => 'Anotações';

  @override
  String get noNotes =>
      'Nenhum destaque ainda. Selecione um trecho numa página (arraste sobre ele, ou toque e segure numa tela de toque) para destacá-lo ou fazer uma anotação.';

  @override
  String get addNote => 'Adicionar observação';

  @override
  String get editNote => 'Editar observação';

  @override
  String get copyText => 'Copiar';

  @override
  String get textCopied => 'Texto copiado';

  @override
  String get removeHighlight => 'Remover destaque';

  @override
  String get highlightYellow => 'Amarelo';

  @override
  String get highlightRed => 'Vermelho';

  @override
  String get highlightBlue => 'Azul';

  @override
  String get note => 'Observação';

  @override
  String get noteHint => 'Escreva o que achou deste trecho';

  @override
  String get save => 'Salvar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get recordVoice => 'Gravar áudio';

  @override
  String voiceNote(String length) {
    return 'Nota de voz · $length';
  }

  @override
  String get playVoice => 'Ouvir nota de voz';

  @override
  String get stopVoice => 'Parar nota de voz';

  @override
  String get deleteVoice => 'Apagar nota de voz';

  @override
  String get recording => 'Gravando…';

  @override
  String get recordingFailed =>
      'Não foi possível gravar. Verifique se há um microfone conectado e se o app tem permissão para usá-lo.';

  @override
  String get pageSoundSection => 'Som';

  @override
  String get pageSound => 'Som de papel ao virar a página';

  @override
  String yearsOngoing(String start) {
    return '$start–presente';
  }

  @override
  String communityRating(String rating) {
    return 'Nota $rating de 10';
  }

  @override
  String get genres => 'Gêneros';

  @override
  String get studios => 'Estúdio';

  @override
  String get directors => 'Direção';

  @override
  String get writers => 'Roteiro';

  @override
  String get cast => 'Elenco';

  @override
  String get moreLikeThis => 'Mais como este';

  @override
  String get nextEpisode => 'Próximo';

  @override
  String get previousPage => 'Página anterior';

  @override
  String get nextPage => 'Próxima página';

  @override
  String get searchInBook => 'Pesquisar no livro';

  @override
  String get showShortcuts => 'Atalhos do teclado (segure ?)';

  @override
  String chapterMinutesLeft(int minutes) {
    return 'faltam $minutes min';
  }

  @override
  String chapterPagesLeft(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'faltam $pages páginas',
      one: 'falta 1 página',
      zero: 'última página do capítulo',
    );
    return '$_temp0';
  }

  @override
  String percentRead(int percent) {
    return '$percent%';
  }

  @override
  String get placeInBook => 'Posição no livro';

  @override
  String get coverStart => 'Começar a ler';

  @override
  String coverPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String coverChapters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capítulos',
      one: '1 capítulo',
    );
    return '$_temp0';
  }

  @override
  String coverReadingHours(int hours) {
    return 'cerca de $hours h de leitura';
  }

  @override
  String coverReadingMinutes(int minutes) {
    return 'cerca de $minutes min de leitura';
  }

  @override
  String coverTurnHint(String key) {
    return 'ou $key para virar a página';
  }

  @override
  String searchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no livro',
      one: '1 no livro',
      zero: 'Nada encontrado',
    );
    return '$_temp0';
  }

  @override
  String searchFoundMany(int count) {
    return '$count+ no livro';
  }

  @override
  String get searchChoose => 'escolher';

  @override
  String get searchGoTo => 'ir para a página';

  @override
  String get searchClose => 'fechar';

  @override
  String get searchBeforeChapters => 'Antes do primeiro capítulo';

  @override
  String matchOf(int index, int count) {
    return '$index de $count';
  }

  @override
  String get previousMatch => 'Ocorrência anterior (Shift+Enter)';

  @override
  String get nextMatch => 'Próxima ocorrência (Enter)';

  @override
  String get closeMatches => 'Fechar a pesquisa (Esc)';

  @override
  String get goToPage => 'Ir para a página';

  @override
  String goToPageHint(int count) {
    return 'Uma página de 1 a $count, ou uma porcentagem (50%)';
  }

  @override
  String get goToPageInvalid => 'Não é uma página deste livro';

  @override
  String get go => 'Ir';

  @override
  String get hintsHide => 'Solte ? ou aperte Esc para esconder';

  @override
  String get hintBack => 'voltar';

  @override
  String get hintNext => 'avançar';

  @override
  String get keyHome => 'Home';

  @override
  String get keyEnd => 'End';

  @override
  String get keyPageUp => 'PgUp';

  @override
  String get keyPageDown => 'PgDn';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyEnter => 'Enter';

  @override
  String pageShort(int page) {
    return 'p. $page';
  }

  @override
  String searchQuoted(String query) {
    return '“$query”';
  }

  @override
  String get shareQuote => 'Compartilhar…';

  @override
  String get shareQuoteTitle => 'Compartilhar trecho';

  @override
  String get quoteFormat => 'Formato';

  @override
  String get quoteSquare => 'Quadrado';

  @override
  String get quoteStory => 'Story';

  @override
  String get quoteStyle => 'Estilo';

  @override
  String get quoteStylePaper => 'Papel';

  @override
  String get quoteStyleNight => 'Noite';

  @override
  String get quoteStyleMarker => 'Marca-texto';

  @override
  String get quoteStyleCover => 'Capa';

  @override
  String get quoteIncludeNote => 'Incluir minha nota';

  @override
  String get quoteShowBrand => 'Mostrar “Lighthouse”';

  @override
  String get quoteNoteLabel => 'MINHA NOTA';

  @override
  String get quoteCopyText => 'Copiar texto';

  @override
  String get quoteShare => 'Compartilhar';

  @override
  String get quoteSave => 'Salvar imagem';

  @override
  String quoteSaved(String folder) {
    return 'Imagem salva em $folder';
  }

  @override
  String get quoteOpenFolder => 'Abrir pasta';

  @override
  String get quoteFailed => 'Não foi possível gerar a imagem';

  @override
  String quoteImageSize(String size) {
    return 'PNG $size';
  }

  @override
  String gigabytes(String amount) {
    return '$amount GB';
  }

  @override
  String megabytes(String amount) {
    return '$amount MB';
  }

  @override
  String failureNoSpace(String needed, String free) {
    return 'Espaço insuficiente: são necessários $needed livres, e há $free.';
  }

  @override
  String get downloads => 'Downloads';

  @override
  String get download => 'Baixar';

  @override
  String downloadSized(String size) {
    return 'Baixar · $size';
  }

  @override
  String get downloaded => 'Baixado';

  @override
  String get downloadWaiting => 'Na fila';

  @override
  String get downloadWaitingWifi => 'Esperando Wi-Fi';

  @override
  String downloadPercent(int percent) {
    return 'Baixando · $percent%';
  }

  @override
  String get downloadRunning => 'Baixando';

  @override
  String get downloadPaused => 'Pausado';

  @override
  String get downloadFailed => 'O download falhou';

  @override
  String get downloadFailedNoSpace =>
      'O aparelho está cheio. Libere espaço e tente de novo.';

  @override
  String get downloadFailedRefused =>
      'O servidor não permite que você baixe isto.';

  @override
  String get downloadFailedGone => 'Isto não está mais no servidor.';

  @override
  String get downloadFailedIncomplete =>
      'O arquivo não está completo. Tente de novo.';

  @override
  String get downloadFailedOther => 'Algo deu errado. Tente de novo.';

  @override
  String get downloadPause => 'Pausar';

  @override
  String get downloadResume => 'Continuar';

  @override
  String get downloadCancel => 'Cancelar download';

  @override
  String get downloadRemove => 'Apagar deste aparelho';

  @override
  String get downloadsRemoveAll => 'Apagar tudo';

  @override
  String get downloadsRemoveAllQuestion =>
      'Apagar todos os downloads deste aparelho? Eles continuam no servidor.';

  @override
  String get downloadsInProgress => 'Em andamento';

  @override
  String get downloadsEmpty =>
      'Nada baixado ainda. Abra um filme, série, álbum ou livro e escolha Baixar.';

  @override
  String get downloadsNotAllowed =>
      'O servidor não permite que este usuário baixe. Quem administra o servidor pode liberar nas configurações do usuário.';

  @override
  String downloadsSpace(String used, String free) {
    return '$used usados · $free livres';
  }

  @override
  String downloadsUsed(String used) {
    return '$used usados';
  }

  @override
  String get downloadsMovies => 'Filmes';

  @override
  String get downloadsEpisodes => 'Episódios';

  @override
  String get downloadsMusic => 'Músicas';

  @override
  String get downloadsBooks => 'Livros';

  @override
  String get downloadsOpen => 'Ver downloads';

  @override
  String get downloadsWifiOnly => 'Baixar só no Wi-Fi';

  @override
  String get downloadsWifiOnlyHelp =>
      'Desligado, os downloads usam também os dados móveis';

  @override
  String signOutDownloads(String size) {
    return 'Você tem $size de downloads neste aparelho. Se ficarem, voltam a aparecer quando você entrar de novo.';
  }

  @override
  String get signOutKeep => 'Sair e manter';

  @override
  String get signOutRemove => 'Sair e apagar';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
    );
    return '$_temp0';
  }

  @override
  String get downloadGroupAll => 'Baixar tudo';

  @override
  String get downloadGroupMissing => 'Baixar o que falta';

  @override
  String get downloadGroupUnwatched => 'Baixar só os não assistidos';

  @override
  String get downloadGroupUnread => 'Baixar só os não lidos';

  @override
  String get downloadGroupNone =>
      'Não há nada aqui que o servidor permita baixar.';

  @override
  String downloadGroupHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count baixados',
      one: '1 baixado',
    );
    return '$_temp0';
  }

  @override
  String downloadGroupProgress(int here, int wanted) {
    return '$here de $wanted';
  }

  @override
  String get downloadGroupCancel => 'Cancelar o que ainda não chegou';

  @override
  String downloadGroupRemoveQuestion(String what) {
    return '$what. Continuam no servidor.';
  }

  @override
  String get downloadGroupOptions => 'Opções do download';

  @override
  String get downloadsRemove => 'Apagar';

  @override
  String get offlineStrip => 'Sem conexão';

  @override
  String get failureNotOnDevice =>
      'Você está sem conexão, e isto não foi baixado neste aparelho.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');
}
