# Lighthouse

Jellyfin desktop client with a native Flutter UI. It talks to the server's
REST API directly and plays media with [media_kit](https://github.com/media-kit/media-kit)
(libmpv, the same engine as `../related-repos/jellyfin-desktop`). Linux first.

The plan (phases, test strategy) is in [docs/PLAN.md](docs/PLAN.md).

## Run

Inside the dev container (see [../.devcontainer/README.md](../.devcontainer/README.md)):

```sh
flutter run -d linux
```

The development server is `$JELLYFIN_URL` (http://jellyfin:8096). In VS Code,
**Run and Debug → "Lighthouse (dev server)"** gets it ready and opens
the app with its address already on the connect screen. It runs
`tool/dev_server.sh` first, which waits for the server and, if its setup was
never finished, finishes it (user `dev` / `dev`, change with
`JELLYFIN_DEV_USER` / `JELLYFIN_DEV_PASSWORD`) and creates libraries over
`/media`. A server that is already set up is left alone.

Outside VS Code:

```sh
tool/dev_server.sh
flutter run -d linux --dart-define=JELLYFIN_SERVER=$JELLYFIN_URL
```

## Logs

The app logs to `~/.local/share/lighthouse/logs/app.log` (under
`$XDG_DATA_HOME` when set); the last three runs are kept as `app.1.log`...
Every request (status, time), playback decisions, mpv warnings, lost and
regained connections and uncaught errors. Tokens, `ApiKey` values in URLs
and passwords are replaced by `***` before anything is written, so a log
can be shared.

On Android the log is in the app's private folder
(`files/logs/app.log`); read it over adb:
`adb shell run-as io.github.megalexandre.lighthouse cat files/logs/app.log`
(debug builds only; `adb logcat` shows the console lines of any build).

## Release

```sh
tool/profile_test.sh     # integration tests on an AOT build
tool/build_appimage.sh   # release build → build/Lighthouse-<version>-x86_64.AppImage
```

- **AppImage**: one file that runs on most x86_64 Linux desktops. It
  carries the release bundle and the libraries a desktop may lack (libmpv
  and its ffmpeg...); glibc and the GPU drivers come from the host.
  [linuxdeploy](https://github.com/linuxdeploy/linuxdeploy) does the
  packing; the script downloads a pinned version once, checks its SHA-256
  and caches it in `~/.cache/lighthouse/tools`. It ends with a smoke
  test: the AppImage must start (under Xvfb) far enough to write its log.
- **The libraries' source**: the AppImage carries Ubuntu's libmpv, FFmpeg
  and what they link, some GPL: their source must go with it.
  `tool/build_appimage.sh` also writes
  `build/Lighthouse-<version>-x86_64-libraries.tsv` (each library, its
  Ubuntu package, the source package and version) and puts each source
  package's copyright file in the AppImage, shown on the app's license page.
  `tool/appimage_sources.sh check <tsv>` checks that every source package
  can be downloaded; `tool/appimage_sources.sh fetch <tsv> <out.tar>`
  downloads them (~500 MB; a version the archive has replaced comes from
  Launchpad). A library that no Ubuntu package installed stops the build.
- **Why profile for the integration tests**: a release build cannot be
  driven by a test (it has no VM service). Profile is compiled the same
  way (AOT, no asserts, tree-shaken) and still can, so it catches what only
  breaks in a compiled build. `tool/profile_test.sh` runs every
  `integration_test/` test with `flutter drive --profile`, all in one app
  (one AOT build; `tool/all_in_one.sh` makes the entry file).
- Run an AppImage without FUSE (containers): `APPIMAGE_EXTRACT_AND_RUN=1`.

After the integration tests, `build/linux/x64/debug/bundle` holds the
*test* app; `flutter build linux` before running the bundle by hand.

### Publishing a release (GitHub)

A tag `vX.Y.Z` publishes one, through CI (`.github/workflows/flutter.yml`,
job `release`), once every check has passed:

1. Set the version in `pubspec.yaml` and `appVersion` in
   `lib/core/config.dart` (a test checks they match); commit, push.
2. `git tag -a v0.1.0 -m "What changed"` and `git push origin v0.1.0`.
   The tag's message becomes the plugin's changelog in Jellyfin; a tag
   that is not the pubspec version stops the release.

The Release holds the AppImage and `Lighthouse-<version>-x86_64-sources.tar`
(the source of the libraries it carries, fetched by the release job), the
web zip, the Jellyfin plugin, and `manifest.json`, the plugin repository
(`tool/release_manifest.py`: every version so far, newest first, each with
its zip's MD5). Jellyfin admins
add, once, in Dashboard → Plugins → Repositories:

```
https://github.com/megalexandre/lighthouse/releases/latest/download/manifest.json
```

"latest" follows each new release, so new versions show up as updates.
The repository must be public: the server downloads without signing in.

### Android

```sh
flutter build apk --release --target-platform android-arm64   # → build/app/outputs/flutter-apk/app-release.apk
```

For phones (arm64). Signed with Flutter's debug key for now, so a later
build signed with the release key won't install over it: uninstall first.
The first build takes ~20 min (Gradle and the libmpv download). The
emulator is `tool/emulator.sh`: see `.devcontainer/README.md`, "Android".

### Web

```sh
tool/web_test.sh --profile           # the web tests on a build compiled as the release one
tool/build_web.sh                    # → build/Lighthouse-<version>-web.zip, for the site's root
tool/build_web.sh --base-href /lh/   # the same, to be served under /lh/
tool/build_web.sh --no-build --base-href /lh/   # reuse build/web: only index.html's base href changes
```

Static files: unzip them where any web server serves them (at the site's
root, or under the `--base-href` path), and open that address. The app
talks to the Jellyfin server the user types in, which answers CORS from
any origin, so the two need not share a host. Everything the page loads
is in the zip (CanvasKit too, not Google's CDN): it works on a network
with no internet.

- **HTTPS**: a page served over HTTPS can only reach a Jellyfin server
  on HTTPS (browsers block `http://` calls from a secure page). And the
  microphone (voice notes) works only on HTTPS or `localhost`: on plain
  `http://` to a network address, all but recording a voice note works.
- **Types**: `.wasm` files as `application/wasm` (PDFium, CanvasKit);
  most servers already do.
- **Caching**: file names stay the same from one version to the next, so
  have the server revalidate them (`Cache-Control: no-cache`), or a new
  version shows only after the browser's cache lets the old one go.
- **Beside Jellyfin**, under its own address, behind a reverse proxy
  (nginx; build with `--base-href /lighthouse/`):

  ```nginx
  location /lighthouse/ {
      alias /srv/lighthouse/;   # the zip, unzipped
      add_header Cache-Control no-cache;
  }
  ```

### Jellyfin plugin

```sh
tool/build_plugin.sh   # → build/Lighthouse-<version>-jellyfin-plugin.zip (needs dotnet)
tool/build_plugin.sh --no-web-build   # the same from the web build already in build/web
tool/plugin_test.sh    # installs it on the test server from a repository, and checks it
```

A server plugin (`plugin/`, C#) that serves the web app from Jellyfin
itself, at `<server>/Lighthouse/` (under the server's base URL, if it has
one): no web server of its own, and the page shares the server's address.
The zip is what Jellyfin installs: the DLL, `meta.json`, `LICENSE` and
`web/`. By hand, unzip it into `<config>/plugins/Lighthouse_<version>/`
and restart the server. Built for 12.4 (`targetAbi`); the script prints
the MD5 a plugin repository's manifest lists.

`tool/plugin_test.sh` (the last step of `tool/check.sh`) installs it the
way an admin does: from a plugin repository it serves from here, then a
restart. It checks the plugin list, what `/Lighthouse/` serves, that the
server's own web client and API still answer, and all of it again under
a base URL. Each run installs the next version, so the second run on a
server checks an update too.

What a browser does not have, the web app leaves out: a floating window,
themes in a folder, a log file (it logs to the browser's console). See
"W — Web" in `docs/PLAN.md`.

## License

GPL-3.0-or-later (`../LICENSE`). It has to be the GPL: the Linux and
Android builds bundle libmpv and ffmpeg built as GPL (v3 on Android), and
the server plugin links against Jellyfin's GPL libraries. Code from
jellyfin-desktop (GPLv2 only) cannot come in: port its logic, not its code.

## Code generation

Models (`lib/api/models`, sessions) use freezed + json_serializable. After
changing one:

```sh
dart run build_runner build
```

The generated `*.freezed.dart` / `*.g.dart` files are committed;
`tool/check.sh` regenerates them first, so a stale one cannot slip through.

## Tests

Every phase is done only when `tool/check.sh` passes. It runs four layers:

| Layer | Where | Needs | Command |
| --- | --- | --- | --- |
| Unit | `test/` | nothing | `flutter test --exclude-tags server` |
| Widget | `test/` | nothing (fake API through Riverpod overrides) | same |
| API client vs real server | `test/server/` (tag `server`) | test server | `flutter test --tags server test/server` |
| App integration | `integration_test/` | test server, Xvfb | `xvfb-run -a flutter test integration_test -d linux` |

`tool/check.sh --fast` skips the last two. `tool/check.sh --only g1,g2` runs
some groups only (`static`, `server`, `linux`, `web`, `plugin`): CI runs
them in parallel jobs, the release checks (profile, web `--profile`, the
AppImage and zips) only on pull requests, `main` and tags. Integration
tests run all in one app per mode (`tool/all_in_one.sh`): one build
instead of one per file.

### The test server

`jellyfin-test` (http://jellyfin-test:8096, in `$JELLYFIN_TEST_URL`) is a
second Jellyfin 12.4 that only the tests use. Its settings live in memory,
so each restart starts from an empty server. The tests set it up
themselves through `packages/jellyfin_test_server`:

- `TestServer.start()` runs the setup wizard (admin / admin-password),
  creates the Movies, Shows and Music libraries over `fixtures/media`
  (no internet metadata), and waits for the scan. It is idempotent.
- `server.createUser()` gives a test its own user, so watch progress and
  played state never leak between tests. Delete it in `addTearDown`.

### API contract

The API client is hand-written (only the endpoints the app uses). Every
endpoint and the JSON fields it sends and reads are listed in
`lib/api/contract.dart`; the field lists come from the models themselves
(json_serializable's field maps). `test/server/contract_test.dart` checks
the list against the test server's `/api-docs/openapi.json`. **When you add
an API call, add it to `apiContract`.**

### Test media

`fixtures/media` (~800 KB, committed) comes from `tool/gen_fixtures.sh`
(ffmpeg, byte-for-byte reproducible): a movie with two audio tracks
(eng, por) and embedded + external subtitles, a HEVC 10-bit movie, a show
with three episodes, a two-track album, and three small books (a 5-page
PDF, a 5-page comic, a 3-chapter EPUB; `tool/gen_books.py`, Python
standard library only). If you change it, update `Fixtures` in
`packages/jellyfin_test_server`. The script empties the folder in place:
the servers bind-mount it, so it must never be deleted and recreated.

## Layout

```
lib/            app (api/, core/, features/<feature>/{data,application,presentation})
test/           unit + widget tests; test/server/ talks to the test server;
                test/scenarios/ the .feature scenarios, against fakes
integration_test/   real app on Linux against the test server
packages/jellyfin_test_server/   test server setup, used by the tests only
plugin/         the Jellyfin server plugin that serves the web app (C#)
fixtures/media/ generated test library
tool/           check.sh, gen_fixtures.sh, build_web.sh, build_plugin.sh
```
