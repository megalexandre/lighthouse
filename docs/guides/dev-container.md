# Dev container, run options and tasks

The project is developed inside a dev container: the Flutter SDK, libmpv,
the Android SDK and two Jellyfin servers come with it, so nothing but a
container engine and VS Code is installed on your machine.

This page is the overview. The details (host requirements, Android, common
problems) are in
[.devcontainer/README.md](../../.devcontainer/README.md).

## What comes up

| Container | What it is for | Address inside the containers |
| --- | --- | --- |
| `app` | Where you edit, build and run. The workspace is at `/workspace`. | |
| `jellyfin` | Development server (12.4), to try the app by hand. It keeps its settings and users. From the host: <http://localhost:8096>. | `$JELLYFIN_URL` |
| `jellyfin-test` | Server for the automated tests only. It starts empty on every restart. | `$JELLYFIN_TEST_URL` |

The `app` container borrows the host's display, GPU and audio, so the Linux
app opens as a window on your desktop.

It also has Chrome (web tests), the .NET SDK (the Jellyfin plugin), Node.js
(this site), ffmpeg (test media) and Xvfb (integration tests without a
screen).

## Getting started

You need a Linux host, a container engine with Compose, and VS Code with the
Dev Containers extension. The compose file is set up for rootless Podman:
with plain Docker, remove the `userns_mode: keep-id` line from
[docker-compose.yml](../../.devcontainer/docker-compose.yml).

1. Open the repository root in VS Code and choose **Reopen in Container**.
   The first build takes a while.
2. Open **Run and Debug**, pick **Linux · dev server** and press F5. It sets
   up the development server and opens the app. Sign in with user `dev`,
   password `dev`.

What the container does by itself:

| When | What |
| --- | --- |
| Before the build (on the host) | Writes `.devcontainer/.env` with your user, group and GPU ids, and whether there is KVM. |
| Once, after it is created | Turns on the git hooks, runs `flutter doctor` and `flutter pub get`. |
| On every start | Starts a keyring for the app's login, and clones or updates the reference repositories in `.related-repos/`. |

The git hooks run `flutter analyze` on the staged files before a commit, and
on the whole project before a push.

API keys for development tools go in `.devcontainer/secrets.env` (ignored by
git; copy `secrets.env.example`). Rebuild the container after changing it.

## Run options

These are the entries of **Run and Debug**, defined in
[.vscode/launch.json](../../.vscode/launch.json). The ones named
**dev server** get the server ready first and fill its address in on the
connect screen; the others open the app as a user would find it.

| Option | Runs on | Mode |
| --- | --- | --- |
| Linux · dev server | Linux window | debug |
| Linux | Linux window | debug |
| Linux · profile | Linux window | profile, to measure performance |
| Linux · release | Linux window | release |
| Web · dev server | The host's browser, at <http://localhost:8090> | debug |
| Web | The host's browser, at <http://localhost:8090> | debug |
| Android emulator · dev server | Phone emulator (`emulator-5554`) | debug |
| Android emulator | Phone emulator | debug |
| Android TV emulator · dev server | TV emulator (`emulator-5556`) | debug |
| Android TV emulator | TV emulator | debug |
| Chosen device | The device picked in the status bar (a phone over USB, say) | debug |
| Integration tests (Linux) | Linux, the tests in `integration_test/` | debug |

The Android options start the emulator for you. It needs KVM on the host,
and access to the display for its window: see
[Android](../../.devcontainer/README.md#android).

From a terminal, at the repository's root:

```sh
tool/dev_server.sh
flutter run -d linux --dart-define=JELLYFIN_SERVER=$JELLYFIN_URL
```

## Tasks

Run them with **Tasks: Run Task** from the command palette. They are defined
in [.vscode/tasks.json](../../.vscode/tasks.json) and run at the
repository's root, each in a terminal of its own. The picker sorts them by name,
so the prefix groups them: Build, Test, Dev server, Android, Samsung TV, Docs
site.

### Build

`Ctrl+Shift+B` lists these.

| Task | What it does |
| --- | --- |
| Build: Linux release | The release app, in `build/linux/x64/release/bundle/`. |
| Build: AppImage | `build/Lighthouse-<version>-x86_64.AppImage`. |
| Build: APK release | The Android app (arm64), signed with the release key: `build/Lighthouse-<version>-android-arm64.apk`. |
| Build: Android app bundle (.aab) | The bundle for Google Play, signed with the release key: `build/Lighthouse-<version>.aab`. |
| Build: web zip | `build/Lighthouse-<version>-web.zip`. |
| Build: Jellyfin plugin zip | The server plugin that serves the web app: `build/Lighthouse-<version>-jellyfin-plugin.zip`. |
| Build: Samsung TV (.wgt) | The Samsung TV app, signed with your Samsung certificate: `build/Lighthouse-<version>.wgt`. |
| Build: generate code | Regenerates the model files and the tests made from `.feature` files. |

### Test

**Tasks: Run Test Task** runs these; the full check is the default.

| Task | What it does | Command |
| --- | --- | --- |
| Test: check (all) | Everything a change must pass, the same as CI. | `tool/check.sh` |
| Test: check (fast) | Format, analysis and the tests that need no server. | `tool/check.sh --fast` |
| Test: check (some groups) | Some of the check's groups, as CI's parallel jobs; asks which (`static`, `server`, `linux`, `web`, `plugin`, `docs`). | `tool/check.sh --only <groups>` |
| Test: unit and widget | Unit and widget tests only. | `flutter test --exclude-tags server` |
| Test: server (API client) | The API client against the test server. | `flutter test --tags server test/server` |
| Test: integration (profile) | Integration tests on a profile (AOT) build, without a window. | `tool/profile_test.sh` |
| Test: integration (web) | The web integration tests, in Chrome. | `tool/web_test.sh` |
| Test: Jellyfin plugin (end to end) | Installs the plugin on the test server and restarts it. | `tool/plugin_test.sh` |
| Test: web load time | How long the web app takes to load with the cache off. | `tool/web_load_time.sh` |
| Test: scenarios (all) | Every behaviour scenario (`.feature`). | `tool/scenarios.sh` |
| Test: scenarios (this feature) | The feature open in the editor; asks for part of a scenario's name. | `tool/scenarios.sh <file> [name]` |
| Test: scenarios (regenerate on save) | Regenerates the tests while you write `.feature` files. Stays running. | `dart run build_runner watch` |

### Dev server and Android

| Task | What it does |
| --- | --- |
| Dev server: prepare | Waits for the server and finishes its setup if it was never done. |
| Android: start emulator | Starts the phone emulator and waits for it to boot. |
| Android: start TV emulator | The same for the TV emulator. |
| Android: start emulator and dev server | Phone emulator and server preparation together. |
| Android: start TV emulator and dev server | TV emulator and server preparation together. |
| Android: stop emulator | Turns the phone emulator off. |
| Android: stop TV emulator | Turns the TV emulator off. |

### Samsung TV and the docs site

| Task | What it does |
| --- | --- |
| Samsung TV: start emulator | Starts the Tizen 7.0 emulator and waits until it is up. |
| Samsung TV: build, install and open | Builds the `.wgt`, starts the emulator if needed, installs the app and opens it. |
| Samsung TV: install and open | Installs the `.wgt` already built and opens it. |
| Samsung TV: open with web inspector | Opens the app again with Chrome's inspector at `localhost:9222`. |
| Samsung TV: certificate manager | Tizen Studio's Certificate Manager, to make the Samsung certificate (once, and for each new TV). |
| Samsung TV: stop emulator | Turns the emulator off. |
| Docs site: start | The documentation site at `http://localhost:3000`, with live reload. Stays running. |

## More

- [Development](development.md): logs, code generation, project layout.
- [Tests](testing.md): what each kind of test covers.
- [Releasing](releasing.md): how a version is published.
