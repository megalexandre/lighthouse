import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
    Locale('pt', 'BR'),
  ];

  /// The window's title.
  ///
  /// In en, this message translates to:
  /// **'Lighthouse'**
  String get appTitle;

  /// Settings → Appearance: the language of the app's texts.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Under Settings → Appearance → Language.
  ///
  /// In en, this message translates to:
  /// **'Of the app\'s texts. Titles and descriptions come from the server, in its language.'**
  String get settingsLanguageHelp;

  /// A server did not answer.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach {url}. Check the address and that the server is running.'**
  String failureUnreachable(String url);

  /// Something answered at the address, but not Jellyfin.
  ///
  /// In en, this message translates to:
  /// **'{url} does not look like a Jellyfin server.'**
  String failureNotJellyfin(String url);

  /// The fallback address reaches another server than the main one.
  ///
  /// In en, this message translates to:
  /// **'{url} reaches a different Jellyfin server than the first address.'**
  String failureDifferentServer(String url);

  /// The server's setup wizard was never finished.
  ///
  /// In en, this message translates to:
  /// **'The server at {url} is not set up yet. Open it in a browser and finish the setup wizard first.'**
  String failureNotSetUp(String url);

  /// Sign-in refused (also shown when a session ends).
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password.'**
  String get failureUnauthorized;

  /// HTTPS certificate rejected.
  ///
  /// In en, this message translates to:
  /// **'The server\'s security certificate is not valid.'**
  String get failureServerBadCertificate;

  /// The server sent something the app cannot read.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response from the server.'**
  String get failureServerUnexpected;

  /// An HTTP error status, e.g. 500.
  ///
  /// In en, this message translates to:
  /// **'The server answered with error {status}.'**
  String failureServerStatus(int status);

  /// The system keyring refused the session.
  ///
  /// In en, this message translates to:
  /// **'Could not save the login in the system keyring.'**
  String get failureStorageKeyring;

  /// A file of the app could not be written.
  ///
  /// In en, this message translates to:
  /// **'Could not save to disk.'**
  String get failureStorageDisk;

  /// reason: the server's code, e.g. NotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This item cannot be played ({reason}).'**
  String failureNotPlayable(String reason);

  /// mpv could not open the stream.
  ///
  /// In en, this message translates to:
  /// **'Playback failed: the stream could not be opened.'**
  String get failurePlayer;

  /// A book the reader cannot open.
  ///
  /// In en, this message translates to:
  /// **'This book\'s format is not supported yet.'**
  String get failureNotReadable;

  /// An error with no better description.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorUnknown;

  /// Button after an error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Back button / tooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Tooltip of a row's forward arrow.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// Top bar (desktop, TV): the tab whose menu has the libraries without a tab of their own (no room for them, or playlists, collections and folders).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreLibraries;

  /// A length, e.g. 1h 52m.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String runtimeHoursMinutes(int hours, int minutes);

  /// A length in whole hours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String runtimeHours(int hours);

  /// A length under an hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String runtimeMinutes(int minutes);

  /// A length under a minute.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String runtimeSeconds(int seconds);

  /// Season and episode, e.g. S1:E2.
  ///
  /// In en, this message translates to:
  /// **'S{season}:E{episode}'**
  String episodeNumber(int season, int episode);

  /// An episode number without a season.
  ///
  /// In en, this message translates to:
  /// **'E{episode}'**
  String episodeOnly(int episode);

  /// Under a book's cover: finished.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get bookRead;

  /// Under a book's cover: how far along.
  ///
  /// In en, this message translates to:
  /// **'{percent}% read'**
  String bookPercentRead(int percent);

  /// Under a series of books' cover (a folder of books, a manga's volumes): how many books it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 volume} other{{count} volumes}}'**
  String bookVolumes(int count);

  /// For screen readers: the mark on the card of a series of books (stacked covers).
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get seriesOfBooks;

  /// Title of the login screen and its button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// Under the login title: the server.
  ///
  /// In en, this message translates to:
  /// **'{name} · {url}'**
  String serverNameAndUrl(String name, String url);

  /// Login field.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// Login without a username.
  ///
  /// In en, this message translates to:
  /// **'Enter your username.'**
  String get usernameMissing;

  /// Login field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Tooltip of the eye in the password field, while it shows dots.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Tooltip of the eye in the password field, while the password can be read.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Login screen: back to the server choice.
  ///
  /// In en, this message translates to:
  /// **'Change server'**
  String get changeServer;

  /// Title of the first screen.
  ///
  /// In en, this message translates to:
  /// **'Connect to a server'**
  String get connectTitle;

  /// Under the connect title.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of your Jellyfin server.'**
  String get connectSubtitle;

  /// Connect screen field.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// Connect screen field: a second address for the same server.
  ///
  /// In en, this message translates to:
  /// **'Fallback address (optional)'**
  String get fallbackAddress;

  /// Help under the fallback address field.
  ///
  /// In en, this message translates to:
  /// **'Used when the first one does not answer, e.g. away from home.'**
  String get fallbackAddressHint;

  /// Connect without an address.
  ///
  /// In en, this message translates to:
  /// **'Enter the server address.'**
  String get serverAddressMissing;

  /// Connect screen button.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// Banner while the server is down.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach {server}. Trying again…'**
  String offlineBanner(String server);

  /// In the offline banner when the server has no name.
  ///
  /// In en, this message translates to:
  /// **'the server'**
  String get theServer;

  /// Offline banner button.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get retryNow;

  /// Top bar tab and the app mark's label.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Search button tooltip, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Search (Ctrl+F)'**
  String get searchTooltip;

  /// Hint in the top bar's search field.
  ///
  /// In en, this message translates to:
  /// **'Titles, people, genres'**
  String get searchHintShort;

  /// Profile menu: switch to the dark mode.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get darkTheme;

  /// Profile menu: switch to the light mode.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get lightTheme;

  /// Settings screen title, menu item and tooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Sign-out button and menu item.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Login screen, right after the user signed out.
  ///
  /// In en, this message translates to:
  /// **'You signed out.'**
  String get signedOutNotice;

  /// Login screen, when the server no longer accepted the session (revoked, or signed out from another device).
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again.'**
  String get sessionExpiredNotice;

  /// Tooltip of the profile disc when the user has no name.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Carousel label over a movie (capitals).
  ///
  /// In en, this message translates to:
  /// **'MOVIE'**
  String get heroMovie;

  /// Carousel label over a series (capitals).
  ///
  /// In en, this message translates to:
  /// **'SERIES'**
  String get heroSeries;

  /// Carousel label over a movie or series the user is in the middle of (capitals).
  ///
  /// In en, this message translates to:
  /// **'CONTINUE WATCHING'**
  String get heroGoingOn;

  /// Play button.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// The home carousel's button on a series already started: plays its next episode.
  ///
  /// In en, this message translates to:
  /// **'Play {episode}'**
  String playEpisode(String episode);

  /// Episodes: a series' button, a section, a search group.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get episodes;

  /// Carousel button to the item's page.
  ///
  /// In en, this message translates to:
  /// **'More info'**
  String get moreInfo;

  /// Next item / slide.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Previous item / slide.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// A carousel dot, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get slide;

  /// Home with no library.
  ///
  /// In en, this message translates to:
  /// **'No libraries yet. Add one on the server, or ask its administrator for access.'**
  String get noLibraries;

  /// Home row.
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get continueWatching;

  /// Home row: next episodes of shows in progress.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get nextUp;

  /// Home row; a book's button once started.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// Home row per library.
  ///
  /// In en, this message translates to:
  /// **'Latest in {library}'**
  String latestIn(String library);

  /// Home row with the libraries.
  ///
  /// In en, this message translates to:
  /// **'My media'**
  String get myMedia;

  /// Button that opens a book.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// Card panel: play from where it stopped.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// How many episodes a season has, among its facts on its page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String episodeCount(int count);

  /// How many seasons a series has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 season} other{{count} seasons}}'**
  String seasonCount(int count);

  /// Watched toggle, on.
  ///
  /// In en, this message translates to:
  /// **'Mark as unwatched'**
  String get markUnwatched;

  /// Watched toggle, off.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched'**
  String get markWatched;

  /// A card's actions in the Continue watching row on home: takes the video off the row (the server forgets where it was left).
  ///
  /// In en, this message translates to:
  /// **'Remove from Continue watching'**
  String get removeFromResume;

  /// Snack bar after a video was taken off the Continue watching row.
  ///
  /// In en, this message translates to:
  /// **'Removed from Continue watching'**
  String get removedFromResume;

  /// Snack bar action: puts back what was just undone (a video taken off Continue watching).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Card panel: open the item's page.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// Read by a screen reader over the grey shapes shown while a page loads.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// An empty library or section.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get nothingHere;

  /// Hint in the search screen's field.
  ///
  /// In en, this message translates to:
  /// **'Search movies, shows, music'**
  String get searchHint;

  /// Search without results.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for \"{term}\".'**
  String nothingFound(String term);

  /// Search results group.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get movies;

  /// Search results group.
  ///
  /// In en, this message translates to:
  /// **'Shows'**
  String get shows;

  /// Search results group.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get albums;

  /// Search results group.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get songs;

  /// Search results group.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get books;

  /// Item page: play from the saved place, e.g. 12:34.
  ///
  /// In en, this message translates to:
  /// **'Resume from {position}'**
  String resumeFrom(String position);

  /// Item page: play from the start.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get startOver;

  /// A started book's button.
  ///
  /// In en, this message translates to:
  /// **'Continue reading · {percent}%'**
  String continueReadingPercent(int percent);

  /// Read toggle on a book, on.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get markUnread;

  /// Read toggle on a book, off.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markRead;

  /// Item page: already watched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get watched;

  /// Series page section.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get seasons;

  /// Album page section.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get tracks;

  /// Settings heading.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playback;

  /// Settings: streaming bitrate limit.
  ///
  /// In en, this message translates to:
  /// **'Maximum quality'**
  String get maxQuality;

  /// Under Maximum quality.
  ///
  /// In en, this message translates to:
  /// **'On this device. On Automatic, the server converts down what the network cannot carry.'**
  String get maxQualityHelp;

  /// Maximum quality: what the network carries.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get qualityAutomatic;

  /// Maximum quality: no limit.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get qualityMaximum;

  /// Settings heading.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Settings heading.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// Settings heading: the app's version, licenses and privacy policy.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// Settings, About: under the app's name and version; also on the licenses page.
  ///
  /// In en, this message translates to:
  /// **'Free software under the GNU GPL, version 3 or later.'**
  String get appLicense;

  /// Settings, About: opens the list of the licenses of everything the app is built with.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get openSourceLicenses;

  /// Settings, About: opens the privacy policy in the browser; also the title over its address where there is no browser.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// Settings: preferred audio language.
  ///
  /// In en, this message translates to:
  /// **'Audio language'**
  String get audioLanguage;

  /// Under Audio language.
  ///
  /// In en, this message translates to:
  /// **'Played when a file has it. Saved for your account on the server.'**
  String get audioLanguageHelp;

  /// Audio language: none preferred.
  ///
  /// In en, this message translates to:
  /// **'The file\'s default'**
  String get fileDefault;

  /// Settings: preferred subtitle language.
  ///
  /// In en, this message translates to:
  /// **'Subtitle language'**
  String get subtitleLanguage;

  /// Subtitle language: none preferred.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get anyLanguage;

  /// Settings: when subtitles show.
  ///
  /// In en, this message translates to:
  /// **'Show subtitles'**
  String get showSubtitles;

  /// Show subtitles: the file's default.
  ///
  /// In en, this message translates to:
  /// **'When the file says so'**
  String get subtitlesDefault;

  /// Show subtitles: smart.
  ///
  /// In en, this message translates to:
  /// **'When the audio is in another language'**
  String get subtitlesSmart;

  /// Show subtitles.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get subtitlesAlways;

  /// Show subtitles.
  ///
  /// In en, this message translates to:
  /// **'Only forced subtitles'**
  String get subtitlesForced;

  /// Show subtitles.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get subtitlesNever;

  /// Player button: hides the controls and ignores taps, keys and the headset until unlocked.
  ///
  /// In en, this message translates to:
  /// **'Lock controls'**
  String get lockControls;

  /// Player, while locked: the padlock, held for a moment to bring the controls back.
  ///
  /// In en, this message translates to:
  /// **'Hold to unlock'**
  String get holdToUnlock;

  /// Player side panel title, and its button on a video with chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chapters;

  /// A chapter with no name, in the player's side panel.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterNumber(int number);

  /// A season with no name, in the player's side panel.
  ///
  /// In en, this message translates to:
  /// **'Season {number}'**
  String seasonNumber(int number);

  /// Player side panel: goes to the first episode of the season before.
  ///
  /// In en, this message translates to:
  /// **'Previous season'**
  String get previousSeason;

  /// Player side panel: goes to the first episode of the season after.
  ///
  /// In en, this message translates to:
  /// **'Next season'**
  String get nextSeason;

  /// Player side panel: rolls the episodes' wheel up by one.
  ///
  /// In en, this message translates to:
  /// **'Previous episode'**
  String get panelPreviousEpisode;

  /// Player side panel: rolls the episodes' wheel down by one.
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get panelNextEpisode;

  /// Player side panel: rolls the chapters' wheel up by one.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get panelPreviousChapter;

  /// Player side panel: rolls the chapters' wheel down by one.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get panelNextChapter;

  /// Player side panel, above the chapters' wheel: where the chapter in the wheel's slot is among the video's chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number} of {total}'**
  String chapterOfTotal(int number, int total);

  /// Player side panel, under the season's name: where the episode in the wheel's slot is in its season.
  ///
  /// In en, this message translates to:
  /// **'Episode {number} of {total}'**
  String episodeOfTotal(int number, int total);

  /// Under the episode or chapter playing now, in the player's side panel.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get playingNow;

  /// Player side panel: the button on the card of the episode already playing, which closes the panel.
  ///
  /// In en, this message translates to:
  /// **'Back to the video'**
  String get panelBackToVideo;

  /// Player side panel: the button on the card of an episode already watched, which plays it from the start.
  ///
  /// In en, this message translates to:
  /// **'Watch again'**
  String get watchAgain;

  /// Button that closes a panel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Settings switch.
  ///
  /// In en, this message translates to:
  /// **'Play the next episode automatically'**
  String get autoplayNext;

  /// Settings switch (touch): swiping up or down on the video changes the brightness (left half) and the volume (right half).
  ///
  /// In en, this message translates to:
  /// **'Swipe for brightness and volume'**
  String get swipeLevels;

  /// Under the swipeLevels switch.
  ///
  /// In en, this message translates to:
  /// **'Up or down on the video: the left half for brightness, the right half for volume.'**
  String get swipeLevelsHelp;

  /// Settings switch (touch): swiping sideways on the video moves through it.
  ///
  /// In en, this message translates to:
  /// **'Swipe to seek'**
  String get swipeSeek;

  /// Under the swipeSeek switch.
  ///
  /// In en, this message translates to:
  /// **'Sideways on the video: back or forward, longer swipes go further.'**
  String get swipeSeekHelp;

  /// A theme file that could not be read; error is technical.
  ///
  /// In en, this message translates to:
  /// **'{file}: not used ({error})'**
  String themeNotUsed(String file, String error);

  /// Settings: the theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// Under Theme.
  ///
  /// In en, this message translates to:
  /// **'Colours, type and shapes, from a design system.'**
  String get themeHelp;

  /// A theme from the user's themes folder.
  ///
  /// In en, this message translates to:
  /// **'{name} (your folder)'**
  String themeFromFolder(String name);

  /// Settings: light, dark or system.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mode;

  /// Under Mode when the theme has one.
  ///
  /// In en, this message translates to:
  /// **'This theme has a single mode.'**
  String get singleMode;

  /// Mode choice.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get modeDark;

  /// Mode choice.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get modeLight;

  /// Mode choice: follow the system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get modeSystem;

  /// Settings: the user's themes folder.
  ///
  /// In en, this message translates to:
  /// **'Your themes'**
  String get yourThemes;

  /// Under Your themes.
  ///
  /// In en, this message translates to:
  /// **'Put a design system\'s tokens.json in {folder}: it shows up here at once, and changes to it apply as you save.'**
  String yourThemesHelp(String folder);

  /// Opens the themes folder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openFolder;

  /// Theme files with problems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 theme issue} other{{count} theme issues}}'**
  String themeIssues(int count);

  /// The stream broke off; position e.g. 12:34.
  ///
  /// In en, this message translates to:
  /// **'Playback stopped at {position}: the connection to the server was lost.'**
  String playbackStopped(String position);

  /// Player menu: the streaming quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// Snack bar when a change of quality in the player fails.
  ///
  /// In en, this message translates to:
  /// **'Could not change the quality.'**
  String get qualityChangeFailed;

  /// Snack bar when an audio or subtitle change fails.
  ///
  /// In en, this message translates to:
  /// **'Could not change the track.'**
  String get trackChangeFailed;

  /// Subtitle menu: no subtitles.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get subtitlesOff;

  /// A button's tooltip with its key, e.g. Pause (Space).
  ///
  /// In en, this message translates to:
  /// **'{label} ({shortcut})'**
  String withShortcut(String label, String shortcut);

  /// The space bar, in tooltips.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keySpace;

  /// Player button.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get back10;

  /// Player button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Player button.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get forward10;

  /// Player button and menu.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// Player and reader button.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// Player button on a phone: the video, held in landscape, turns to portrait.
  ///
  /// In en, this message translates to:
  /// **'Turn to portrait'**
  String get turnUpright;

  /// Player button on a phone: the video, held in portrait, turns to landscape.
  ///
  /// In en, this message translates to:
  /// **'Turn to landscape'**
  String get turnSideways;

  /// Player and reader button.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get exitFullScreen;

  /// Reader: the button that zooms in on a comic's or a PDF's page (also + and -, a pinch, a double tap).
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// Reader: the zoom button on a zoomed page, which shows the whole page again.
  ///
  /// In en, this message translates to:
  /// **'Whole page'**
  String get zoomOut;

  /// Player button: shrinks the player to a small window kept over the others (picture in picture).
  ///
  /// In en, this message translates to:
  /// **'Floating window'**
  String get floatingWindow;

  /// Floating player button: gives the player its window back.
  ///
  /// In en, this message translates to:
  /// **'Back to the window'**
  String get backToWindow;

  /// Player: the volume bar, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// Player button.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// Player button.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// Player settings panel, how the stream comes: the server converts it.
  ///
  /// In en, this message translates to:
  /// **'Transcoding'**
  String get transcoding;

  /// Player settings panel, how the stream comes: the file as it is.
  ///
  /// In en, this message translates to:
  /// **'Direct play'**
  String get directPlay;

  /// Player settings panel, how the stream comes: repackaged by the server, not converted.
  ///
  /// In en, this message translates to:
  /// **'Direct stream'**
  String get directStream;

  /// Player settings panel: the row that says how the stream comes (direct play, transcoding).
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playMethod;

  /// Player pause screen (a while after pausing): the label above the title.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pausedLabel;

  /// Player pause screen: how much of the video is left, e.g. '14m left'.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft(String time);

  /// Player pause screen: heading of the row of the episodes after this one.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get comingUp;

  /// Player pause screen: opens the side panel with every episode.
  ///
  /// In en, this message translates to:
  /// **'All episodes'**
  String get allEpisodes;

  /// Player pause screen, on a movie: opens the side panel with every chapter.
  ///
  /// In en, this message translates to:
  /// **'All chapters'**
  String get allChapters;

  /// Player pause screen: over the first of what comes next, an episode ('Next · S1:E2') or a chapter ('Next · 12:30').
  ///
  /// In en, this message translates to:
  /// **'Next · {number}'**
  String nextEpisodeNumber(String number);

  /// Seek bar, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get seekPosition;

  /// For screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String hours(int count);

  /// For screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutes(int count);

  /// For screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second} other{{count} seconds}}'**
  String seconds(int count);

  /// Seek bar for screen readers: 3 minutes of 1 hour.
  ///
  /// In en, this message translates to:
  /// **'{position} of {length}'**
  String positionOf(String position, String length);

  /// Playback speed 1×.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get speedNormal;

  /// Player menu.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// Player menu.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// Player bar and up next card: the time of day the video (or the next episode) would end.
  ///
  /// In en, this message translates to:
  /// **'Ends at {time}'**
  String endsAt(String time);

  /// Up next card button.
  ///
  /// In en, this message translates to:
  /// **'Watch now'**
  String get watchNow;

  /// Up next card button.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// Over the next volume's name, on the card a book's last page shows (capitals).
  ///
  /// In en, this message translates to:
  /// **'NEXT IN THE SERIES'**
  String get bookEndNext;

  /// Over the book's name, on the card its last page shows when no volume follows it (capitals).
  ///
  /// In en, this message translates to:
  /// **'THE END'**
  String get bookEnd;

  /// Button of the card on a book's last page: opens the next volume of the series.
  ///
  /// In en, this message translates to:
  /// **'Read now'**
  String get readNow;

  /// Button of the card on a book's last page, when no volume follows it: leaves the reader.
  ///
  /// In en, this message translates to:
  /// **'Close book'**
  String get closeBook;

  /// Up next card countdown (capitals).
  ///
  /// In en, this message translates to:
  /// **'UP NEXT · IN {seconds} S'**
  String upNextIn(int seconds);

  /// A track with no title or language.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String trackNumber(int number);

  /// After following a link in a book.
  ///
  /// In en, this message translates to:
  /// **'Back to page {page}'**
  String backToPage(int page);

  /// Reader button.
  ///
  /// In en, this message translates to:
  /// **'Contents and bookmarks'**
  String get contentsAndBookmarks;

  /// Reader: bookmark on this page.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// Reader: no bookmark here.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get bookmarkPage;

  /// Reader button: type size, typeface, theme.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// Reader page counter.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String pageOf(int page, int count);

  /// Reader page counter with two pages side by side.
  ///
  /// In en, this message translates to:
  /// **'Pages {first}–{last} of {count}'**
  String pagesOf(int first, int last, int count);

  /// Reader tab.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get contents;

  /// Reader tab.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// Contents tab, empty.
  ///
  /// In en, this message translates to:
  /// **'This book has no table of contents.'**
  String get noContents;

  /// Bookmarks tab, empty.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. The bookmark button at the top marks the page you are on.'**
  String get noBookmarks;

  /// A bookmark's page.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String page(int page);

  /// Reader display.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get smallerText;

  /// A reader display setting in percent of its default, e.g. 100%.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percent(int value);

  /// Reader display.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get largerText;

  /// Reader display: heading of the light / sepia / dark choice.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get readerTheme;

  /// Reader display: heading of the typeface menu.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get readerFont;

  /// Reader display: heading.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get fontSizeLabel;

  /// Reader display: heading of the space between lines.
  ///
  /// In en, this message translates to:
  /// **'Line height'**
  String get lineHeight;

  /// Reader display: button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Less space between lines'**
  String get lessLineHeight;

  /// Reader display: button tooltip.
  ///
  /// In en, this message translates to:
  /// **'More space between lines'**
  String get moreLineHeight;

  /// Reader display: heading of the space between letters.
  ///
  /// In en, this message translates to:
  /// **'Letter spacing'**
  String get letterSpacing;

  /// Reader display: button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Less space between letters'**
  String get lessLetterSpacing;

  /// Reader display: button tooltip.
  ///
  /// In en, this message translates to:
  /// **'More space between letters'**
  String get moreLetterSpacing;

  /// Reader display: heading of the text alignment choice.
  ///
  /// In en, this message translates to:
  /// **'Justify'**
  String get justify;

  /// Reader display: text flush left, ragged right (tooltip).
  ///
  /// In en, this message translates to:
  /// **'Align left'**
  String get alignLeft;

  /// Reader display: text justified (tooltip).
  ///
  /// In en, this message translates to:
  /// **'Justified'**
  String get alignJustified;

  /// Reader display: heading of the one / two pages choice.
  ///
  /// In en, this message translates to:
  /// **'Page layout'**
  String get pageLayout;

  /// Reader page layout: two pages when the window is wide enough.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get layoutAuto;

  /// Reader page layout.
  ///
  /// In en, this message translates to:
  /// **'One page'**
  String get layoutSingle;

  /// Reader page layout: side by side, as an open book.
  ///
  /// In en, this message translates to:
  /// **'Two pages'**
  String get layoutDouble;

  /// Reader display options: title of the choice between pages that turn as in a western comic or as in a manga; kept for each book.
  ///
  /// In en, this message translates to:
  /// **'Reading direction'**
  String get readingDirection;

  /// Reading direction: pages read from left to right, as in western books and comics.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get directionWestern;

  /// Reading direction: pages read from right to left, as in a Japanese manga.
  ///
  /// In en, this message translates to:
  /// **'Manga'**
  String get directionManga;

  /// Tooltip of the western reading direction.
  ///
  /// In en, this message translates to:
  /// **'Left to right'**
  String get directionLeftToRight;

  /// Tooltip of the manga reading direction.
  ///
  /// In en, this message translates to:
  /// **'Right to left'**
  String get directionRightToLeft;

  /// Reader theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get readerLight;

  /// Reader theme.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get readerSepia;

  /// Reader theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get readerDark;

  /// An audio or subtitle track: its language, then its own title ("Director's commentary").
  ///
  /// In en, this message translates to:
  /// **'{language} · {title}'**
  String trackTitled(String language, String title);

  /// Detail of a forced subtitle (one shown only for foreign speech or signs).
  ///
  /// In en, this message translates to:
  /// **'Forced'**
  String get trackForced;

  /// The page listing the user's libraries, and its place in the phone's navigation bar.
  ///
  /// In en, this message translates to:
  /// **'Libraries'**
  String get libraries;

  /// Search in the phone's navigation bar (a short label under its icon).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// Android: the name of the music notification, in the system's notification settings.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get mediaNotificationChannel;

  /// Reader tab: the highlights and their notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// Notes tab, empty.
  ///
  /// In en, this message translates to:
  /// **'No highlights yet. Select some text on a page (drag over it, or hold it on a touch screen) to highlight it or add a note.'**
  String get noNotes;

  /// Highlight menu.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// Highlight menu: the highlight has a note.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// Highlight menu: copy the selected text.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyText;

  /// Snackbar after copying text from a book.
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get textCopied;

  /// Highlight menu, and the notes list.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get removeHighlight;

  /// Highlight colour.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get highlightYellow;

  /// Highlight colour.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get highlightRed;

  /// Highlight colour.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get highlightBlue;

  /// Title of the dialog that writes a highlight's note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// Hint in the note field.
  ///
  /// In en, this message translates to:
  /// **'Write what you think of this passage'**
  String get noteHint;

  /// Dialog button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Dialog button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Highlight menu: record a voice note on the passage.
  ///
  /// In en, this message translates to:
  /// **'Record voice note'**
  String get recordVoice;

  /// A highlight's voice note, with how long it is (m:ss).
  ///
  /// In en, this message translates to:
  /// **'Voice note · {length}'**
  String voiceNote(String length);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Play voice note'**
  String get playVoice;

  /// Button: the voice note is playing.
  ///
  /// In en, this message translates to:
  /// **'Stop voice note'**
  String get stopVoice;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete voice note'**
  String get deleteVoice;

  /// Title of the dialog while a voice note is recorded.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get recording;

  /// Snackbar: the microphone could not be used.
  ///
  /// In en, this message translates to:
  /// **'Could not record. Check that a microphone is connected and that the app may use it.'**
  String get recordingFailed;

  /// Reader display: the section with the page sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get pageSoundSection;

  /// Reader display: a switch.
  ///
  /// In en, this message translates to:
  /// **'Paper sound as pages turn'**
  String get pageSound;

  /// Years of a series still airing.
  ///
  /// In en, this message translates to:
  /// **'{start}–present'**
  String yearsOngoing(String start);

  /// Tooltip and screen-reader label of the star rating on an item's page.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating} out of 10'**
  String communityRating(String rating);

  /// Label of an item's genres on its page.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get genres;

  /// Label of an item's studios or networks on its page.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get studios;

  /// Label of an item's directors on its page.
  ///
  /// In en, this message translates to:
  /// **'Directed by'**
  String get directors;

  /// Label of an item's writers on its page.
  ///
  /// In en, this message translates to:
  /// **'Written by'**
  String get writers;

  /// Section of an item's page: the actors.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get cast;

  /// Section of an item's page: similar movies or series.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get moreLikeThis;

  /// Badge on the episode a series goes on with, in its list of episodes.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextEpisode;

  /// Reader: the ruler's button to the previous page.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// Reader: the ruler's button to the next page.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// Reader: the search button's tooltip, and the search field's label.
  ///
  /// In en, this message translates to:
  /// **'Search in the book'**
  String get searchInBook;

  /// Reader: the button that shows each control's key.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts (hold ?)'**
  String get showShortcuts;

  /// Reader: under the ruler, the time left in the chapter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String chapterMinutesLeft(int minutes);

  /// Reader: under the ruler, the pages left in the chapter (a PDF).
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =0{last page of the chapter} =1{1 page left} other{{pages} pages left}}'**
  String chapterPagesLeft(int pages);

  /// Reader: under the ruler, how far into the book.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentRead(int percent);

  /// Reader: the screen-reader label of the chapter ruler.
  ///
  /// In en, this message translates to:
  /// **'Place in the book'**
  String get placeInBook;

  /// Reader: the cover card's button that turns to the first page.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get coverStart;

  /// Reader: the cover card, the book's length.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String coverPages(int count);

  /// Reader: the cover card, how many chapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String coverChapters(int count);

  /// Reader: the cover card, the time the book takes to read.
  ///
  /// In en, this message translates to:
  /// **'about {hours} h of reading'**
  String coverReadingHours(int hours);

  /// Reader: the cover card, the time a short book takes to read.
  ///
  /// In en, this message translates to:
  /// **'about {minutes} min of reading'**
  String coverReadingMinutes(int minutes);

  /// Reader: the cover card, under its buttons; key is an arrow key.
  ///
  /// In en, this message translates to:
  /// **'or {key} to turn the page'**
  String coverTurnHint(String key);

  /// Reader search: how many places were found.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing found} =1{1 in the book} other{{count} in the book}}'**
  String searchFound(int count);

  /// Reader search: more places than the list keeps.
  ///
  /// In en, this message translates to:
  /// **'{count}+ in the book'**
  String searchFoundMany(int count);

  /// Reader search: the hint next to the up and down keys.
  ///
  /// In en, this message translates to:
  /// **'choose'**
  String get searchChoose;

  /// Reader search: the hint next to the Enter key.
  ///
  /// In en, this message translates to:
  /// **'go to the page'**
  String get searchGoTo;

  /// Reader search: the hint next to the Esc key.
  ///
  /// In en, this message translates to:
  /// **'close'**
  String get searchClose;

  /// Reader search: the group of places before the first chapter.
  ///
  /// In en, this message translates to:
  /// **'Before the first chapter'**
  String get searchBeforeChapters;

  /// Reader: which search match is shown, of how many.
  ///
  /// In en, this message translates to:
  /// **'{index} of {count}'**
  String matchOf(int index, int count);

  /// Reader: the match navigator's button.
  ///
  /// In en, this message translates to:
  /// **'Previous match (Shift+Enter)'**
  String get previousMatch;

  /// Reader: the match navigator's button.
  ///
  /// In en, this message translates to:
  /// **'Next match (Enter)'**
  String get nextMatch;

  /// Reader: the match navigator's close button.
  ///
  /// In en, this message translates to:
  /// **'Close the search (Esc)'**
  String get closeMatches;

  /// Reader: the dialog (key G) and the shortcut hint.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get goToPage;

  /// Reader: help under the go-to-page field.
  ///
  /// In en, this message translates to:
  /// **'A page from 1 to {count}, or a percentage (50%)'**
  String goToPageHint(int count);

  /// Reader: the go-to-page field's error.
  ///
  /// In en, this message translates to:
  /// **'Not a page of this book'**
  String get goToPageInvalid;

  /// Reader: the go-to-page dialog's button.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// Reader: shown while the shortcut hints are on.
  ///
  /// In en, this message translates to:
  /// **'Release ? or press Esc to hide them'**
  String get hintsHide;

  /// Reader shortcut hints: the left edge turns back.
  ///
  /// In en, this message translates to:
  /// **'back'**
  String get hintBack;

  /// Reader shortcut hints: the right edge turns on.
  ///
  /// In en, this message translates to:
  /// **'next'**
  String get hintNext;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get keyHome;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get keyEnd;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'PgUp'**
  String get keyPageUp;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'PgDn'**
  String get keyPageDown;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get keyEsc;

  /// A key's name, as on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get keyCtrl;

  /// The Enter key, on a key hint.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get keyEnter;

  /// A page number in a short list (search results).
  ///
  /// In en, this message translates to:
  /// **'p. {page}'**
  String pageShort(int page);

  /// What was searched for, in quotes, over the pages while its matches are walked through.
  ///
  /// In en, this message translates to:
  /// **'“{query}”'**
  String searchQuoted(String query);

  /// Highlight menu: opens the quote card of the selected text, to share it.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get shareQuote;

  /// Title of the dialog that makes a quote card of a passage.
  ///
  /// In en, this message translates to:
  /// **'Share passage'**
  String get shareQuoteTitle;

  /// Quote card dialog: the heading over the card's shapes.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get quoteFormat;

  /// Quote card dialog: a square card (1080 × 1080), for a feed.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get quoteSquare;

  /// Quote card dialog: a tall card (1080 × 1920), for stories.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get quoteStory;

  /// Quote card dialog: the heading over the card's looks.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get quoteStyle;

  /// Quote card look: sepia paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get quoteStylePaper;

  /// Quote card look: a dark card.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get quoteStyleNight;

  /// Quote card look: white paper, the passage highlighted as on the page.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get quoteStyleMarker;

  /// Quote card look: the book cover's colour, with the cover in the corner.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get quoteStyleCover;

  /// Quote card dialog: switch that puts the highlight's note on the card.
  ///
  /// In en, this message translates to:
  /// **'Include my note'**
  String get quoteIncludeNote;

  /// Quote card dialog: switch that puts the app's name in the card's corner.
  ///
  /// In en, this message translates to:
  /// **'Show “Lighthouse”'**
  String get quoteShowBrand;

  /// On the quote card image, over the reader's note. In capitals.
  ///
  /// In en, this message translates to:
  /// **'MY NOTE'**
  String get quoteNoteLabel;

  /// Quote card dialog: copies the quote, with the book's title and authors.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get quoteCopyText;

  /// Quote card dialog: opens the system's share sheet with the card's image.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get quoteShare;

  /// Quote card dialog (Linux): saves the card's image in the pictures folder.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get quoteSave;

  /// Snackbar after saving a quote card's image.
  ///
  /// In en, this message translates to:
  /// **'Image saved in {folder}'**
  String quoteSaved(String folder);

  /// Snackbar action: opens the folder the quote card was saved in.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get quoteOpenFolder;

  /// Snackbar when a quote card could not be saved or shared.
  ///
  /// In en, this message translates to:
  /// **'Could not make the image'**
  String get quoteFailed;

  /// Quote card dialog: the image's format and size, e.g. PNG 1080 × 1080.
  ///
  /// In en, this message translates to:
  /// **'PNG {size}'**
  String quoteImageSize(String size);

  /// A file size, already formatted, e.g. 1.4 GB.
  ///
  /// In en, this message translates to:
  /// **'{amount} GB'**
  String gigabytes(String amount);

  /// A file size, already formatted, e.g. 730 MB.
  ///
  /// In en, this message translates to:
  /// **'{amount} MB'**
  String megabytes(String amount);

  /// A download does not fit on the device. Both are sizes, e.g. 1.4 GB.
  ///
  /// In en, this message translates to:
  /// **'Not enough space: this needs {needed} free, and there are {free}.'**
  String failureNoSpace(String needed, String free);

  /// The screen of what is kept on the device, and its entry in the profile menu.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// Button: keeps the item on this device.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// Button: keeps the item on this device, with the size of its file.
  ///
  /// In en, this message translates to:
  /// **'Download · {size}'**
  String downloadSized(String size);

  /// The item is on this device.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// A download waiting for its turn.
  ///
  /// In en, this message translates to:
  /// **'In queue'**
  String get downloadWaiting;

  /// A download held until the phone is on Wi-Fi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get downloadWaitingWifi;

  /// A download under way, with how much of it is here.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {percent}%'**
  String downloadPercent(int percent);

  /// A download under way whose size is not known.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloadRunning;

  /// A download the user stopped for now.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get downloadPaused;

  /// A download that cannot go on by itself.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailed;

  /// Why a download failed.
  ///
  /// In en, this message translates to:
  /// **'The device is full. Free some space and try again.'**
  String get downloadFailedNoSpace;

  /// Why a download failed.
  ///
  /// In en, this message translates to:
  /// **'The server does not let you download this.'**
  String get downloadFailedRefused;

  /// Why a download failed.
  ///
  /// In en, this message translates to:
  /// **'This is no longer on the server.'**
  String get downloadFailedGone;

  /// Why a download failed.
  ///
  /// In en, this message translates to:
  /// **'The file is not complete. Try again.'**
  String get downloadFailedIncomplete;

  /// Why a download failed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get downloadFailedOther;

  /// Stops a download for now, keeping what came.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get downloadPause;

  /// Goes on with a paused download.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get downloadResume;

  /// Stops a download and drops what came of it.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get downloadCancel;

  /// Removes a finished download; the server keeps its file.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get downloadRemove;

  /// Downloads screen: removes every download.
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get downloadsRemoveAll;

  /// Asked before every download is removed.
  ///
  /// In en, this message translates to:
  /// **'Remove every download from this device? They stay on the server.'**
  String get downloadsRemoveAllQuestion;

  /// Downloads screen: heading of what is not here yet.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get downloadsInProgress;

  /// Downloads screen with no downloads.
  ///
  /// In en, this message translates to:
  /// **'Nothing downloaded yet. Open a movie, a series, an album or a book and choose Download.'**
  String get downloadsEmpty;

  /// Downloads screen when the user has no permission.
  ///
  /// In en, this message translates to:
  /// **'The server does not let this user download. Whoever runs it can allow it in the user’s settings.'**
  String get downloadsNotAllowed;

  /// Downloads screen: what the downloads take and what is left on the device. Both are sizes, e.g. 1.4 GB.
  ///
  /// In en, this message translates to:
  /// **'{used} used · {free} free'**
  String downloadsSpace(String used, String free);

  /// Downloads screen: what the downloads take, when the free space is not known.
  ///
  /// In en, this message translates to:
  /// **'{used} used'**
  String downloadsUsed(String used);

  /// Downloads screen: heading.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get downloadsMovies;

  /// Downloads screen: heading.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get downloadsEpisodes;

  /// Downloads screen: heading.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get downloadsMusic;

  /// Downloads screen: heading.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get downloadsBooks;

  /// In Settings, opens the Downloads screen
  ///
  /// In en, this message translates to:
  /// **'See downloads'**
  String get downloadsOpen;

  /// Settings, a phone: a switch.
  ///
  /// In en, this message translates to:
  /// **'Download only over Wi-Fi'**
  String get downloadsWifiOnly;

  /// Settings: under the Wi-Fi switch.
  ///
  /// In en, this message translates to:
  /// **'Off, downloads use mobile data too'**
  String get downloadsWifiOnlyHelp;

  /// Asked on signing out with downloads on the device.
  ///
  /// In en, this message translates to:
  /// **'You have {size} of downloads on this device. Kept, they are back when you sign in again.'**
  String signOutDownloads(String size);

  /// Signs out; the downloads stay on the device.
  ///
  /// In en, this message translates to:
  /// **'Sign out and keep'**
  String get signOutKeep;

  /// Signs out and removes the downloads from the device.
  ///
  /// In en, this message translates to:
  /// **'Sign out and remove'**
  String get signOutRemove;

  /// How many songs of an album.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String songCount(int count);

  /// Keeps a whole series, season, album or folder of books on this device. How many files and their size follow below.
  ///
  /// In en, this message translates to:
  /// **'Download all'**
  String get downloadGroupAll;

  /// Keeps what is not on this device yet of a series, season, album or folder of books. How many files and their size follow below.
  ///
  /// In en, this message translates to:
  /// **'Download what is missing'**
  String get downloadGroupMissing;

  /// Keeps the episodes not watched yet of a series or season. How many and their size follow below.
  ///
  /// In en, this message translates to:
  /// **'Download only the unwatched'**
  String get downloadGroupUnwatched;

  /// Keeps the books not read yet of a folder. How many follow below.
  ///
  /// In en, this message translates to:
  /// **'Download only the unread'**
  String get downloadGroupUnread;

  /// In place of the choices above, when the server gives none of the files.
  ///
  /// In en, this message translates to:
  /// **'There is nothing here the server lets you download.'**
  String get downloadGroupNone;

  /// How many episodes, songs or books of a group are on this device; the server may have more.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 downloaded} other{{count} downloaded}}'**
  String downloadGroupHere(int count);

  /// How many of the files being downloaded are here. After what they are doing: Downloading · 3 of 10.
  ///
  /// In en, this message translates to:
  /// **'{here} of {wanted}'**
  String downloadGroupProgress(int here, int wanted);

  /// Stops the downloads of a group that are not here yet; those that are stay.
  ///
  /// In en, this message translates to:
  /// **'Cancel what is on its way'**
  String get downloadGroupCancel;

  /// Under the title Remove from this device, before several downloads are removed. what: how many and their size, e.g. 3 episodes · 4.2 GB.
  ///
  /// In en, this message translates to:
  /// **'{what}. They stay on the server.'**
  String downloadGroupRemoveQuestion(String what);

  /// Tooltip of the button that opens what can be done about the downloads of a series, an album or a folder of books.
  ///
  /// In en, this message translates to:
  /// **'Download options'**
  String get downloadGroupOptions;

  /// Button that confirms removing downloads from this device.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get downloadsRemove;

  /// Strip above the screens while the server is away and the app shows only what was downloaded. A button to try again follows.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get offlineStrip;

  /// Shown in place of an item opened without a connection that is not among the downloads.
  ///
  /// In en, this message translates to:
  /// **'You are offline, and this was not downloaded to this device.'**
  String get failureNotOnDevice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
