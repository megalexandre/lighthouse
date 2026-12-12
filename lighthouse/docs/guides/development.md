# Development

Running the app, its logs, code generation and the project's layout.
Everything runs inside the dev container
([.devcontainer/README.md](../../../.devcontainer/README.md)), from `lighthouse/`.

## Run

Inside the dev container (see [../.devcontainer/README.md](../../../.devcontainer/README.md)):

```sh
flutter run -d linux
```

The development server is `$JELLYFIN_URL` (http://jellyfin:8096). In VS Code,
**Run and Debug → "Linux · dev server"** gets it ready and opens
the app with its address already on the connect screen. It runs
`tool/dev_server.sh` first, which waits for the server and, if its setup was
never finished, finishes it (user `dev` / `dev`, change with
`JELLYFIN_DEV_USER` / `JELLYFIN_DEV_PASSWORD`) and creates libraries over
`/media`. A server that is already set up is left alone, except for one
thing done either way: the books in `dev_media/` (this server's own,
mounted at `/dev-media`; see [its README](../../dev_media/README.md)) join
the Books library. A new folder there needs the dev container restarted.

Outside VS Code:

```sh
tool/dev_server.sh
flutter run -d linux --dart-define=JELLYFIN_SERVER=$JELLYFIN_URL
```

### Web load time

The "Web" launch configs run a debug build: thousands of separate JS
files (~200 MB), slow to load and nothing like what users get. To measure a
load with the cache off (Ctrl+F5) in headless Chrome:

```sh
tool/web_load_time.sh                               # release build, served locally
tool/web_load_time.sh --no-build                    # the build/web already there
tool/web_load_time.sh --url http://localhost:8090   # a server that is up (debug)
tool/web_load_time.sh --no-build --mbps 20          # over a 20 Mbit/s link
```

It prints first byte, DOMContentLoaded, load and Flutter's first frame per
run, then the slowest requests, the bytes by kind, other hosts and the app's
log lines with their times. The local server costs nothing and sends no gzip:
`--mbps` shows what the bytes cost on a real link.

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

## Code generation

Models (`lib/api/models`, sessions) use freezed + json_serializable. After
changing one:

```sh
dart run build_runner build
```

The generated `*.freezed.dart` / `*.g.dart` files are committed;
`tool/check.sh` regenerates them first, so a stale one cannot slip through.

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
