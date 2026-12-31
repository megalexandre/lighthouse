# Tech stack

What Lighthouse is built with, and why each piece is there. Each one names
its version and the file that pins it: that file is the source of truth.
When you bump a version, update this page too.

## The app

**Flutter** 3.50.0 draws the whole interface itself, the same on Linux,
Android, the browser and TVs. That is what lets one codebase cover every
screen, with only the input changing: keys and mouse, touch, a remote. It
is pinned in `.devcontainer/Dockerfile` (`FLUTTER_VERSION`) and
`.github/actions/setup/action.yml`. See [why Flutter](why-flutter.md).

**Dart** 3.14.0 is the language Flutter apps are written in, and comes with
Flutter. `pubspec.yaml` asks for it (`sdk: ^3.14.0`).

**material_ui** 1.11.0 holds the Material widgets (buttons, sliders,
menus). Since Flutter 3.47 they ship as this package instead of inside the
SDK.

## Talking to Jellyfin

Lighthouse calls the server's REST API directly, with no web page in
between, so it needs its own client for it.

**dio** 5.11.1 makes the HTTP calls. Its interceptors add the sign-in token
to every request and log each one. The calls themselves are written by hand
in `lib/api/`.

**freezed** 3.2.5 and **json_serializable** 6.15.2 turn the server's JSON
into Dart objects that cannot be changed by accident. Only the fields the
app uses are declared. Both generate code with **build_runner** 2.15.1, so
the models stay short to write.

**flutter_secure_storage** 11.2.0 keeps the sign-in session in the system's
keyring (libsecret on Linux), not in a plain file.

## Structure

**flutter_riverpod** 3.5.0 holds the app's state and hands each screen the
services it needs. It is there mostly for the tests: any service can be
swapped for a fake one, so a screen is tested without a server.

**go_router** 18.1.4 maps each screen to an address, and sends you to the
sign-in screen until you are signed in.

**intl** 0.20.3 and **flutter_localizations** give the app its texts in
English and Brazilian Portuguese. See [translations](i18n.md).

## Playing video and music

**media_kit** 1.2.6 and **media_kit_video** 2.0.1 bring
[mpv](https://mpv.io/) into Flutter. mpv plays almost any file as it is, so
the server rarely has to convert one, and it is the same engine the current
Jellyfin desktop client uses. Both are copied into `third_party/` with a
patch, because their browser version broke subtitles and switching audio
tracks (see `third_party/README.md`).

The app decides how much of a video is loaded ahead. Before one plays, it
measures the network to the server (two seconds at most, and only if it did not
in the last ten minutes): the less there is to spare, the more is loaded, from
one minute to as much as fits in the memory set aside for it (300 MB on a
desktop, 100 MB on a phone or in a browser, 64 MB on a TV). See
[Buffering and the network](streaming.md). In a browser that holds for
converted video; a file played as it is, the browser loads as it sees fit.

mpv itself is a native library, so each platform needs its own copy:

- **media_kit_libs_linux** 1.2.1 uses the system's libmpv: Ubuntu 24.04's
  mpv 0.37. The AppImage carries it, with its source
  (`tool/build_appimage.sh`).
- **media_kit_libs_android_video** 1.3.8 brings libmpv and FFmpeg built for
  Android. It is pinned exactly: a new version is a new mpv.

On Android, three more pieces make it behave like a media app:

- **audio_service** 0.18.19 keeps music playing with the screen off. Without
  it, Android freezes the app in the background. It also gives the
  notification and the lock screen's and headphones' buttons.
- **audio_session** 0.2.4 pauses for a call, for another app that plays,
  and when the headphones are unplugged. mpv does none of that by itself.
- **wakelock_plus** 1.8.2 keeps the screen on while a book is open, since
  reading gives no input for minutes.

All three are pinned exactly, because they carry native code.

## Reading books

- **pdfrx** 2.11.0 draws PDF pages with PDFium, the engine Chrome uses. It
  downloads a prebuilt PDFium (`chromium/8125`, from bblanchon's
  pdfium-binaries) at build time.
- **archive** 4.6.0 opens CBZ comics, which are zip files of images, and
  EPUB books, which are zip files too.
- **xml** 7.1.0 reads an EPUB's package files, which must be strict XML.
- **html** 0.15.7 reads an EPUB's chapters leniently, as browsers do,
  because real books are often sloppy.
- **record** 7.1.2 records voice notes from the microphone.
- **url_launcher** 6.3.3 opens the privacy policy in the system's browser.
- **share_plus** 13.3.1 hands a passage's quote card to Android's share
  sheet, and to the browser's (Web Share API, or a download where the
  browser takes no files). Linux has no share sheet: the app saves the
  image itself. Pinned exactly: native code.
- **path_provider** 2.1.6 finds where books and downloads are kept.

The page curl is a shader of our own, `shaders/page_curl.frag`.

## Downloads

- **background_downloader** 9.7.1 brings the files on Android, also with the
  app closed: a transfer started by the user on Android 14 and later, a
  WorkManager job before that. Pinned exactly: native code. It does not
  compile for the web, so only Android's engine imports it.
- **connectivity_plus** 7.3.2 tells whether an Android download is waiting
  for Wi-Fi.

On Linux the app downloads by itself, with dio, the package its API client
uses. It asks the server for the rest of a file that stopped halfway
(`Range`), as Android's does.

## The desktop window

**window_manager** 0.7.0 controls the window on Linux: full screen, and the
small floating window that stays over the others.

## The web version and the server plugin

The browser version is the same Flutter app, built for the web. To serve it
from the Jellyfin server at `<server>/Lighthouse/`, there is a Jellyfin
plugin, written in C# because that is what Jellyfin plugins are written in:

- **.NET SDK** 10.0.404 builds it. Pinned in `.devcontainer/Dockerfile`
  (`DOTNET_SDK_VERSION`) and `.github/actions/setup/action.yml`.
- **Jellyfin.Controller** 12.4.0 is the server's API the plugin builds
  against, targeting `net10.0`. Both are in
  `plugin/Jellyfin.Plugin.Lighthouse.csproj`.

## Android builds

Flutter needs the Android toolchain to build the APK. All of it is
installed by `.devcontainer/Dockerfile`:

- the **NDK** 28.2.13676358, for the native libraries (mpv, PDFium);
- **build tools** 36.0.0, and Flutter's default `compileSdk` and
  `targetSdk` (36) and `minSdk` (`android/app/build.gradle.kts`);
- **Java** 17, which Gradle runs on.

## Samsung TV builds

The Samsung TV app is the web build in a Tizen package (`.wgt`), not
Flutter's own Tizen port. The Tizen tools are only for building, signing
and the emulator; none of it goes into the app:

- **Tizen Studio** 6.1 (its command line: `tizen`, `sdb`), pinned in
  `.devcontainer/tizen_studio.sh` (`TIZEN_STUDIO_VERSION`);
- the **TV emulator**, Samsung's TV extension 7.0.1 (Tizen 7.0, Chromium
  94), pinned in the same script (`TV_SNAPSHOT`);
- the oldest Tizen the app is for, **6.5** (TVs from 2022), in
  `tizen/config.xml` (`required_version`).

## Testing

- **Jellyfin** 12.4 runs twice next to the app, in
  `.devcontainer/docker-compose.yml`: one server to try the app by hand,
  and one that the tests set up from scratch on every run.
  `.related-repos/jellyfin` holds the server's 13.x source, for reference
  only: where it differs from 12.4, 12.4 wins.
- **bdd_widget_test** 3.0.4 turns the `.feature` files, scenarios written
  in plain English, into tests.
- **Chrome** 158.0.8127.88 runs the tests of the web version. Pinned in
  `.devcontainer/Dockerfile` (`CHROME_VERSION`) and
  `.github/actions/setup/action.yml`.
- **Codecov** shows the unit and widget tests' coverage, sent by
  `codecov/codecov-action` v5 in `.github/workflows/flutter.yml` (job
  `checks`). Free for public repositories.

## This documentation

- **Docusaurus** 3.10.2 turns these guides into the site, reading them
  where they are (`website/package.json`).
- **Node.js** 24.23.0 runs Docusaurus. Pinned in `.devcontainer/Dockerfile`
  (`NODE_VERSION`) and `.github/workflows/flutter.yml` (job `docs`).

## The container

Everything is built and tested in the dev container, on **Ubuntu 24.04**
(`.devcontainer/Dockerfile`). See [dev container](dev-container.md).

Packages without an exact pin may move to a newer minor version:
`pubspec.lock` has the versions in use, and `pubspec.yaml` has a comment on
why each package is there.
