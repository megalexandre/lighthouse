// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Lighthouse';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageHelp =>
      'Of the app\'s texts. Titles and descriptions come from the server, in its language.';

  @override
  String failureUnreachable(String url) {
    return 'Cannot reach $url. Check the address and that the server is running.';
  }

  @override
  String failureNotJellyfin(String url) {
    return '$url does not look like a Jellyfin server.';
  }

  @override
  String failureDifferentServer(String url) {
    return '$url reaches a different Jellyfin server than the first address.';
  }

  @override
  String failureNotSetUp(String url) {
    return 'The server at $url is not set up yet. Open it in a browser and finish the setup wizard first.';
  }

  @override
  String get failureUnauthorized => 'Wrong username or password.';

  @override
  String get failureServerBadCertificate =>
      'The server\'s security certificate is not valid.';

  @override
  String get failureServerUnexpected => 'Unexpected response from the server.';

  @override
  String failureServerStatus(int status) {
    return 'The server answered with error $status.';
  }

  @override
  String get failureStorageKeyring =>
      'Could not save the login in the system keyring.';

  @override
  String get failureStorageDisk => 'Could not save to disk.';

  @override
  String failureNotPlayable(String reason) {
    return 'This item cannot be played ($reason).';
  }

  @override
  String get failurePlayer =>
      'Playback failed: the stream could not be opened.';

  @override
  String get failureNotReadable => 'This book\'s format is not supported yet.';

  @override
  String get errorUnknown => 'Something went wrong.';

  @override
  String get retry => 'Retry';

  @override
  String get back => 'Back';

  @override
  String get more => 'More';

  @override
  String get moreLibraries => 'More';

  @override
  String runtimeHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String runtimeHours(int hours) {
    return '${hours}h';
  }

  @override
  String runtimeMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String runtimeSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String episodeNumber(int season, int episode) {
    return 'S$season:E$episode';
  }

  @override
  String episodeOnly(int episode) {
    return 'E$episode';
  }

  @override
  String get bookRead => 'Read';

  @override
  String bookPercentRead(int percent) {
    return '$percent% read';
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
  String get seriesOfBooks => 'Series';

  @override
  String get signIn => 'Sign in';

  @override
  String serverNameAndUrl(String name, String url) {
    return '$name · $url';
  }

  @override
  String get username => 'Username';

  @override
  String get usernameMissing => 'Enter your username.';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get changeServer => 'Change server';

  @override
  String get connectTitle => 'Connect to a server';

  @override
  String get connectSubtitle => 'Enter the address of your Jellyfin server.';

  @override
  String get serverAddress => 'Server address';

  @override
  String get fallbackAddress => 'Fallback address (optional)';

  @override
  String get fallbackAddressHint =>
      'Used when the first one does not answer, e.g. away from home.';

  @override
  String get serverAddressMissing => 'Enter the server address.';

  @override
  String get connect => 'Connect';

  @override
  String offlineBanner(String server) {
    return 'Can\'t reach $server. Trying again…';
  }

  @override
  String get theServer => 'the server';

  @override
  String get retryNow => 'Retry now';

  @override
  String get home => 'Home';

  @override
  String get searchTooltip => 'Search (Ctrl+F)';

  @override
  String get searchHintShort => 'Titles, people, genres';

  @override
  String get darkTheme => 'Dark theme';

  @override
  String get lightTheme => 'Light theme';

  @override
  String get settings => 'Settings';

  @override
  String get signOut => 'Sign out';

  @override
  String get signedOutNotice => 'You signed out.';

  @override
  String get sessionExpiredNotice => 'Your session ended. Sign in again.';

  @override
  String get profile => 'Profile';

  @override
  String get heroMovie => 'MOVIE';

  @override
  String get heroSeries => 'SERIES';

  @override
  String get heroGoingOn => 'CONTINUE WATCHING';

  @override
  String get play => 'Play';

  @override
  String playEpisode(String episode) {
    return 'Play $episode';
  }

  @override
  String get episodes => 'Episodes';

  @override
  String get moreInfo => 'More info';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get slide => 'Slide';

  @override
  String get noLibraries =>
      'No libraries yet. Add one on the server, or ask its administrator for access.';

  @override
  String get continueWatching => 'Continue watching';

  @override
  String get nextUp => 'Next up';

  @override
  String get continueReading => 'Continue reading';

  @override
  String latestIn(String library) {
    return 'Latest in $library';
  }

  @override
  String get myMedia => 'My media';

  @override
  String get read => 'Read';

  @override
  String get resume => 'Resume';

  @override
  String episodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String seasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String get markUnwatched => 'Mark as unwatched';

  @override
  String get markWatched => 'Mark as watched';

  @override
  String get removeFromResume => 'Remove from Continue watching';

  @override
  String get removedFromResume => 'Removed from Continue watching';

  @override
  String get undo => 'Undo';

  @override
  String get details => 'Details';

  @override
  String get loading => 'Loading';

  @override
  String get nothingHere => 'Nothing here yet.';

  @override
  String get searchHint => 'Search movies, shows, music';

  @override
  String nothingFound(String term) {
    return 'Nothing found for \"$term\".';
  }

  @override
  String get movies => 'Movies';

  @override
  String get shows => 'Shows';

  @override
  String get albums => 'Albums';

  @override
  String get songs => 'Songs';

  @override
  String get books => 'Books';

  @override
  String resumeFrom(String position) {
    return 'Resume from $position';
  }

  @override
  String get startOver => 'Start over';

  @override
  String continueReadingPercent(int percent) {
    return 'Continue reading · $percent%';
  }

  @override
  String get markUnread => 'Mark as unread';

  @override
  String get markRead => 'Mark as read';

  @override
  String get watched => 'Watched';

  @override
  String get seasons => 'Seasons';

  @override
  String get tracks => 'Tracks';

  @override
  String get playback => 'Playback';

  @override
  String get maxQuality => 'Maximum quality';

  @override
  String get maxQualityHelp =>
      'On this device. On Automatic, the server converts down what the network cannot carry.';

  @override
  String get qualityAutomatic => 'Automatic';

  @override
  String get qualityMaximum => 'Maximum';

  @override
  String get appearance => 'Appearance';

  @override
  String get account => 'Account';

  @override
  String get about => 'About';

  @override
  String get appLicense =>
      'Free software under the GNU GPL, version 3 or later.';

  @override
  String get openSourceLicenses => 'Open source licenses';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get audioLanguage => 'Audio language';

  @override
  String get audioLanguageHelp =>
      'Played when a file has it. Saved for your account on the server.';

  @override
  String get fileDefault => 'The file\'s default';

  @override
  String get subtitleLanguage => 'Subtitle language';

  @override
  String get anyLanguage => 'Any';

  @override
  String get showSubtitles => 'Show subtitles';

  @override
  String get subtitlesDefault => 'When the file says so';

  @override
  String get subtitlesSmart => 'When the audio is in another language';

  @override
  String get subtitlesAlways => 'Always';

  @override
  String get subtitlesForced => 'Only forced subtitles';

  @override
  String get subtitlesNever => 'Never';

  @override
  String get lockControls => 'Lock controls';

  @override
  String get holdToUnlock => 'Hold to unlock';

  @override
  String get chapters => 'Chapters';

  @override
  String chapterNumber(int number) {
    return 'Chapter $number';
  }

  @override
  String seasonNumber(int number) {
    return 'Season $number';
  }

  @override
  String get previousSeason => 'Previous season';

  @override
  String get nextSeason => 'Next season';

  @override
  String get panelPreviousEpisode => 'Previous episode';

  @override
  String get panelNextEpisode => 'Next episode';

  @override
  String get panelPreviousChapter => 'Previous chapter';

  @override
  String get panelNextChapter => 'Next chapter';

  @override
  String chapterOfTotal(int number, int total) {
    return 'Chapter $number of $total';
  }

  @override
  String episodeOfTotal(int number, int total) {
    return 'Episode $number of $total';
  }

  @override
  String get playingNow => 'Playing';

  @override
  String get panelBackToVideo => 'Back to the video';

  @override
  String get watchAgain => 'Watch again';

  @override
  String get close => 'Close';

  @override
  String get autoplayNext => 'Play the next episode automatically';

  @override
  String get swipeLevels => 'Swipe for brightness and volume';

  @override
  String get swipeLevelsHelp =>
      'Up or down on the video: the left half for brightness, the right half for volume.';

  @override
  String get swipeSeek => 'Swipe to seek';

  @override
  String get swipeSeekHelp =>
      'Sideways on the video: back or forward, longer swipes go further.';

  @override
  String themeNotUsed(String file, String error) {
    return '$file: not used ($error)';
  }

  @override
  String get theme => 'Theme';

  @override
  String get themeHelp => 'Colours, type and shapes, from a design system.';

  @override
  String themeFromFolder(String name) {
    return '$name (your folder)';
  }

  @override
  String get mode => 'Mode';

  @override
  String get singleMode => 'This theme has a single mode.';

  @override
  String get modeDark => 'Dark';

  @override
  String get modeLight => 'Light';

  @override
  String get modeSystem => 'System';

  @override
  String get yourThemes => 'Your themes';

  @override
  String yourThemesHelp(String folder) {
    return 'Put a design system\'s tokens.json in $folder: it shows up here at once, and changes to it apply as you save.';
  }

  @override
  String get openFolder => 'Open folder';

  @override
  String themeIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count theme issues',
      one: '1 theme issue',
    );
    return '$_temp0';
  }

  @override
  String playbackStopped(String position) {
    return 'Playback stopped at $position: the connection to the server was lost.';
  }

  @override
  String get quality => 'Quality';

  @override
  String get qualityChangeFailed => 'Could not change the quality.';

  @override
  String get trackChangeFailed => 'Could not change the track.';

  @override
  String get subtitlesOff => 'Off';

  @override
  String withShortcut(String label, String shortcut) {
    return '$label ($shortcut)';
  }

  @override
  String get keySpace => 'Space';

  @override
  String get back10 => 'Back 10 seconds';

  @override
  String get pause => 'Pause';

  @override
  String get forward10 => 'Forward 10 seconds';

  @override
  String get subtitles => 'Subtitles';

  @override
  String get fullScreen => 'Full screen';

  @override
  String get turnUpright => 'Turn to portrait';

  @override
  String get turnSideways => 'Turn to landscape';

  @override
  String get exitFullScreen => 'Exit full screen';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Whole page';

  @override
  String get floatingWindow => 'Floating window';

  @override
  String get backToWindow => 'Back to the window';

  @override
  String get volume => 'Volume';

  @override
  String get mute => 'Mute';

  @override
  String get unmute => 'Unmute';

  @override
  String get transcoding => 'Transcoding';

  @override
  String get directPlay => 'Direct play';

  @override
  String get directStream => 'Direct stream';

  @override
  String get playMethod => 'Playback';

  @override
  String get pausedLabel => 'Paused';

  @override
  String timeLeft(String time) {
    return '$time left';
  }

  @override
  String get comingUp => 'Up next';

  @override
  String get allEpisodes => 'All episodes';

  @override
  String get allChapters => 'All chapters';

  @override
  String nextEpisodeNumber(String number) {
    return 'Next · $number';
  }

  @override
  String get seekPosition => 'Position';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String seconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String positionOf(String position, String length) {
    return '$position of $length';
  }

  @override
  String get speedNormal => 'Normal';

  @override
  String get audio => 'Audio';

  @override
  String get speed => 'Speed';

  @override
  String endsAt(String time) {
    return 'Ends at $time';
  }

  @override
  String get watchNow => 'Watch now';

  @override
  String get hide => 'Hide';

  @override
  String get bookEndNext => 'NEXT IN THE SERIES';

  @override
  String get bookEnd => 'THE END';

  @override
  String get readNow => 'Read now';

  @override
  String get closeBook => 'Close book';

  @override
  String upNextIn(int seconds) {
    return 'UP NEXT · IN $seconds S';
  }

  @override
  String trackNumber(int number) {
    return 'Track $number';
  }

  @override
  String backToPage(int page) {
    return 'Back to page $page';
  }

  @override
  String get contentsAndBookmarks => 'Contents and bookmarks';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get bookmarkPage => 'Bookmark this page';

  @override
  String get display => 'Display';

  @override
  String pageOf(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String pagesOf(int first, int last, int count) {
    return 'Pages $first–$last of $count';
  }

  @override
  String get contents => 'Contents';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get noContents => 'This book has no table of contents.';

  @override
  String get noBookmarks =>
      'No bookmarks yet. The bookmark button at the top marks the page you are on.';

  @override
  String page(int page) {
    return 'Page $page';
  }

  @override
  String get smallerText => 'Smaller text';

  @override
  String percent(int value) {
    return '$value%';
  }

  @override
  String get largerText => 'Larger text';

  @override
  String get readerTheme => 'Theme';

  @override
  String get readerFont => 'Font';

  @override
  String get fontSizeLabel => 'Font size';

  @override
  String get lineHeight => 'Line height';

  @override
  String get lessLineHeight => 'Less space between lines';

  @override
  String get moreLineHeight => 'More space between lines';

  @override
  String get letterSpacing => 'Letter spacing';

  @override
  String get lessLetterSpacing => 'Less space between letters';

  @override
  String get moreLetterSpacing => 'More space between letters';

  @override
  String get justify => 'Justify';

  @override
  String get alignLeft => 'Align left';

  @override
  String get alignJustified => 'Justified';

  @override
  String get pageLayout => 'Page layout';

  @override
  String get layoutAuto => 'Automatic';

  @override
  String get layoutSingle => 'One page';

  @override
  String get layoutDouble => 'Two pages';

  @override
  String get readingDirection => 'Reading direction';

  @override
  String get directionWestern => 'Western';

  @override
  String get directionManga => 'Manga';

  @override
  String get directionLeftToRight => 'Left to right';

  @override
  String get directionRightToLeft => 'Right to left';

  @override
  String get readerLight => 'Light';

  @override
  String get readerSepia => 'Sepia';

  @override
  String get readerDark => 'Dark';

  @override
  String trackTitled(String language, String title) {
    return '$language · $title';
  }

  @override
  String get trackForced => 'Forced';

  @override
  String get libraries => 'Libraries';

  @override
  String get navSearch => 'Search';

  @override
  String get mediaNotificationChannel => 'Playback';

  @override
  String get notes => 'Notes';

  @override
  String get noNotes =>
      'No highlights yet. Select some text on a page (drag over it, or hold it on a touch screen) to highlight it or add a note.';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get copyText => 'Copy';

  @override
  String get textCopied => 'Text copied';

  @override
  String get removeHighlight => 'Remove highlight';

  @override
  String get highlightYellow => 'Yellow';

  @override
  String get highlightRed => 'Red';

  @override
  String get highlightBlue => 'Blue';

  @override
  String get note => 'Note';

  @override
  String get noteHint => 'Write what you think of this passage';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get recordVoice => 'Record voice note';

  @override
  String voiceNote(String length) {
    return 'Voice note · $length';
  }

  @override
  String get playVoice => 'Play voice note';

  @override
  String get stopVoice => 'Stop voice note';

  @override
  String get deleteVoice => 'Delete voice note';

  @override
  String get recording => 'Recording…';

  @override
  String get recordingFailed =>
      'Could not record. Check that a microphone is connected and that the app may use it.';

  @override
  String get pageSoundSection => 'Sound';

  @override
  String get pageSound => 'Paper sound as pages turn';

  @override
  String yearsOngoing(String start) {
    return '$start–present';
  }

  @override
  String communityRating(String rating) {
    return 'Rating $rating out of 10';
  }

  @override
  String get genres => 'Genres';

  @override
  String get studios => 'Studio';

  @override
  String get directors => 'Directed by';

  @override
  String get writers => 'Written by';

  @override
  String get cast => 'Cast';

  @override
  String get moreLikeThis => 'More like this';

  @override
  String get nextEpisode => 'Next';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get searchInBook => 'Search in the book';

  @override
  String get showShortcuts => 'Keyboard shortcuts (hold ?)';

  @override
  String chapterMinutesLeft(int minutes) {
    return '$minutes min left';
  }

  @override
  String chapterPagesLeft(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages left',
      one: '1 page left',
      zero: 'last page of the chapter',
    );
    return '$_temp0';
  }

  @override
  String percentRead(int percent) {
    return '$percent%';
  }

  @override
  String get placeInBook => 'Place in the book';

  @override
  String get coverStart => 'Start reading';

  @override
  String coverPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String coverChapters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters',
      one: '1 chapter',
    );
    return '$_temp0';
  }

  @override
  String coverReadingHours(int hours) {
    return 'about $hours h of reading';
  }

  @override
  String coverReadingMinutes(int minutes) {
    return 'about $minutes min of reading';
  }

  @override
  String coverTurnHint(String key) {
    return 'or $key to turn the page';
  }

  @override
  String searchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in the book',
      one: '1 in the book',
      zero: 'Nothing found',
    );
    return '$_temp0';
  }

  @override
  String searchFoundMany(int count) {
    return '$count+ in the book';
  }

  @override
  String get searchChoose => 'choose';

  @override
  String get searchGoTo => 'go to the page';

  @override
  String get searchClose => 'close';

  @override
  String get searchBeforeChapters => 'Before the first chapter';

  @override
  String matchOf(int index, int count) {
    return '$index of $count';
  }

  @override
  String get previousMatch => 'Previous match (Shift+Enter)';

  @override
  String get nextMatch => 'Next match (Enter)';

  @override
  String get closeMatches => 'Close the search (Esc)';

  @override
  String get goToPage => 'Go to page';

  @override
  String goToPageHint(int count) {
    return 'A page from 1 to $count, or a percentage (50%)';
  }

  @override
  String get goToPageInvalid => 'Not a page of this book';

  @override
  String get go => 'Go';

  @override
  String get hintsHide => 'Release ? or press Esc to hide them';

  @override
  String get hintBack => 'back';

  @override
  String get hintNext => 'next';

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
  String get shareQuote => 'Share…';

  @override
  String get shareQuoteTitle => 'Share passage';

  @override
  String get quoteFormat => 'Format';

  @override
  String get quoteSquare => 'Square';

  @override
  String get quoteStory => 'Story';

  @override
  String get quoteStyle => 'Style';

  @override
  String get quoteStylePaper => 'Paper';

  @override
  String get quoteStyleNight => 'Night';

  @override
  String get quoteStyleMarker => 'Highlighter';

  @override
  String get quoteStyleCover => 'Cover';

  @override
  String get quoteIncludeNote => 'Include my note';

  @override
  String get quoteShowBrand => 'Show “Lighthouse”';

  @override
  String get quoteNoteLabel => 'MY NOTE';

  @override
  String get quoteCopyText => 'Copy text';

  @override
  String get quoteShare => 'Share';

  @override
  String get quoteSave => 'Save image';

  @override
  String quoteSaved(String folder) {
    return 'Image saved in $folder';
  }

  @override
  String get quoteOpenFolder => 'Open folder';

  @override
  String get quoteFailed => 'Could not make the image';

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
    return 'Not enough space: this needs $needed free, and there are $free.';
  }

  @override
  String get downloads => 'Downloads';

  @override
  String get download => 'Download';

  @override
  String downloadSized(String size) {
    return 'Download · $size';
  }

  @override
  String get downloaded => 'Downloaded';

  @override
  String get downloadWaiting => 'In queue';

  @override
  String get downloadWaitingWifi => 'Waiting for Wi-Fi';

  @override
  String downloadPercent(int percent) {
    return 'Downloading · $percent%';
  }

  @override
  String get downloadRunning => 'Downloading';

  @override
  String get downloadPaused => 'Paused';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get downloadFailedNoSpace =>
      'The device is full. Free some space and try again.';

  @override
  String get downloadFailedRefused =>
      'The server does not let you download this.';

  @override
  String get downloadFailedGone => 'This is no longer on the server.';

  @override
  String get downloadFailedIncomplete => 'The file is not complete. Try again.';

  @override
  String get downloadFailedOther => 'Something went wrong. Try again.';

  @override
  String get downloadPause => 'Pause';

  @override
  String get downloadResume => 'Resume';

  @override
  String get downloadCancel => 'Cancel download';

  @override
  String get downloadRemove => 'Remove from this device';

  @override
  String get downloadsRemoveAll => 'Remove all';

  @override
  String get downloadsRemoveAllQuestion =>
      'Remove every download from this device? They stay on the server.';

  @override
  String get downloadsInProgress => 'In progress';

  @override
  String get downloadsEmpty =>
      'Nothing downloaded yet. Open a movie, a series, an album or a book and choose Download.';

  @override
  String get downloadsNotAllowed =>
      'The server does not let this user download. Whoever runs it can allow it in the user’s settings.';

  @override
  String downloadsSpace(String used, String free) {
    return '$used used · $free free';
  }

  @override
  String downloadsUsed(String used) {
    return '$used used';
  }

  @override
  String get downloadsMovies => 'Movies';

  @override
  String get downloadsEpisodes => 'Episodes';

  @override
  String get downloadsMusic => 'Music';

  @override
  String get downloadsBooks => 'Books';

  @override
  String get downloadsOpen => 'See downloads';

  @override
  String get downloadsWifiOnly => 'Download only over Wi-Fi';

  @override
  String get downloadsWifiOnlyHelp => 'Off, downloads use mobile data too';

  @override
  String signOutDownloads(String size) {
    return 'You have $size of downloads on this device. Kept, they are back when you sign in again.';
  }

  @override
  String get signOutKeep => 'Sign out and keep';

  @override
  String get signOutRemove => 'Sign out and remove';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get downloadGroupAll => 'Download all';

  @override
  String get downloadGroupMissing => 'Download what is missing';

  @override
  String get downloadGroupUnwatched => 'Download only the unwatched';

  @override
  String get downloadGroupUnread => 'Download only the unread';

  @override
  String get downloadGroupNone =>
      'There is nothing here the server lets you download.';

  @override
  String downloadGroupHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloaded',
      one: '1 downloaded',
    );
    return '$_temp0';
  }

  @override
  String downloadGroupProgress(int here, int wanted) {
    return '$here of $wanted';
  }

  @override
  String get downloadGroupCancel => 'Cancel what is on its way';

  @override
  String downloadGroupRemoveQuestion(String what) {
    return '$what. They stay on the server.';
  }

  @override
  String get downloadGroupOptions => 'Download options';

  @override
  String get downloadsRemove => 'Remove';

  @override
  String get offlineStrip => 'No connection';

  @override
  String get failureNotOnDevice =>
      'You are offline, and this was not downloaded to this device.';
}
