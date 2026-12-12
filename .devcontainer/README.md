# Dev container

A reproducible environment for the Flutter rewrite of Jellyfin Desktop.
You need Docker and VS Code with the Dev Containers extension. 
Everything else (Flutter, libmpv, a Jellyfin server) lives in containers.

## How it fits together

```
 HOST (your Linux machine)
 ┌──────────────────────────────────────────────────────────────┐
 │  Display server (Wayland / X11)    GPU (/dev/dri)    Audio   │
 │        ▲  socket                     ▲ device        ▲ socket│
 └────────┼─────────────────────────────┼───────────────┼───────┘
          │                             │               │
 ┌────────┴─────────────────────────────┴───────────────┴──────┐
 │ container "app"  (Flutter SDK, libmpv, user "dev")          │
 │   /workspace/lighthouse         ← the Flutter client        │
 │   /workspace/related-repos/     ← jellyfin, jellyfin-desktop│
 │                                                             │
 │   flutter run -d linux ──── HTTP ────┐                      │
 └──────────────────────────────────────┼──────────────────────┘
                                        ▼
 ┌─────────────────────────────────────────────────────────────┐
 │ container "jellyfin"  (official image 12.4)                 │
 │   http://jellyfin:8096   (host: http://localhost:8096)      │
 │   /media      ← lighthouse/fixtures/media (read-only)       │
 │   /dev-media  ← lighthouse/dev_media (read-only)            │
 └─────────────────────────────────────────────────────────────┘
 ┌─────────────────────────────────────────────────────────────┐
 │ container "jellyfin-test"  (same image, settings in memory) │
 │   http://jellyfin-test:8096   (not reachable from the host) │
 │   /media  ← lighthouse/fixtures/media (read-only)     │
 └─────────────────────────────────────────────────────────────┘
```

- **Host**: lends three things to the app container. The display socket,
  so the app window opens on your screen. The GPU device, for hardware
  video decoding. The audio socket.
- **app**: where you edit, build and run the Flutter code. The whole
  workspace is mounted at `/workspace` with the same layout as on the host;
  the server source is mounted read-only on top of it.
- **jellyfin**: a real server for the app to talk to. Inside the compose
  network its hostname is `jellyfin`; from the host it is `localhost:8096`.
  Its library is the generated fixtures in `lighthouse/fixtures/media`
  (two movies, a three-episode show, an album), the same as the test server,
  plus real books of its own in `lighthouse/dev_media` (public domain, kept
  out of git; see its README), which `tool/dev_server.sh` adds to Books.
- **jellyfin-test**: a second server, only for the automated tests. It
  keeps nothing between restarts; the tests run its setup wizard and
  create its libraries. Don't use it by hand: see
  [../lighthouse/README.md](../lighthouse/README.md#tests).

## What each file does

| File | Runs | Purpose |
| --- | --- | --- |
| `devcontainer.json` | read by VS Code | Entry point: which compose service to attach to, which hooks to run, which extensions to install. |
| `initialize.sh` | on the host, before build | Writes `.env` with your user/group ids, the GPU group id and whether there is KVM. |
| `.env` | read by Compose | Generated, git-ignored. Fills the `${...}` values in the compose file. |
| `docker-compose.yml` | on `up` | Defines the two containers, their mounts and the network between them. |
| `Dockerfile` | on image build | Builds the app image: system packages, Flutter SDK, Android SDK and emulator, Chrome for the web tests, Tizen Studio for the Samsung TV, user `dev`. |
| `tizen_studio.sh` | on image build | Installs Tizen Studio (stage 6 of the `Dockerfile`): the Samsung TV emulator and tools. |
| `postCreate.sh` | in the container, once | `flutter doctor`, `flutter pub get` in `lighthouse/`, first-run hints. |
| `keyring.sh` | in the container, every start | D-Bus session and keyring for the app's secure storage. |
| `related_repos.sh` | in the container, every start | Clones `related-repos/jellyfin` and `related-repos/jellyfin-desktop` over HTTPS, or fetches and fast-forwards them (a clean branch with an upstream only; local work is left alone). Offline, it warns and goes on. |

## First run

1. Open the workspace root (the folder holding `lighthouse/`) in VS Code
   and choose **Reopen in Container**. The first build downloads Flutter
   and takes a few minutes; the first start clones the reference
   repositories into `related-repos/`.
2. In the container terminal, set up the dev server:
   `bash lighthouse/tool/dev_server.sh`. It finishes the setup wizard
   (user `dev`, password `dev`) and creates the Movies, Shows and Music
   libraries. The launch config "Linux · dev server" runs it too.
   You can also do it by hand at <http://localhost:8096>.
3. To start the dev server from scratch (new libraries, no users), on the
   host: `docker compose -p jellyfin-dev down`, then
   `docker volume rm jellyfin-dev_jellyfin-config jellyfin-dev_jellyfin-cache`,
   then **Rebuild Container**.

## Building from the command line

VS Code builds the image for you. To build it yourself (to read the
full log, or to check a Dockerfile change quickly), run from the
workspace root:

```sh
bash .devcontainer/initialize.sh
docker compose -f .devcontainer/docker-compose.yml build --progress plain app
```

`--progress plain` prints every line each step writes. Without it, the
output folds into a progress bar, and a long step (downloading Flutter,
exporting the image) looks the same as a stuck one.

Rebuilds are fast when only late steps change: Docker reuses every
cached step before the first one you changed. See the comment at the
top of the `Dockerfile` for the order of the steps.

## Claude Code

The Claude Code extension is installed in the container. Sign in once;
the login, settings and session history are kept in the `claude-config`
volume (mounted at `/home/dev/.claude`, with `CLAUDE_CONFIG_DIR` pointing
there), so they survive **Rebuild Container**. To log out everywhere and
start fresh: `docker volume rm jellyfin-dev_claude-config`.

Skills installed for every project in the container live in the same
volume, under `~/.claude/skills/`:

- `security-audit` (Cloudflare,
  [security-audit-skill](https://github.com/cloudflare/security-audit-skill),
  MIT): security reviews and, when asked explicitly, a full multi-phase
  audit. Its validators run with Node.js, installed by the Dockerfile (an LTS
  pinned there; the documentation site in `lighthouse/website` needs it too).
  The pinned commit is in `~/.claude/skills/security-audit/SOURCE.txt`;
  to update, download a newer commit, read it, and replace the folder.
  It executes audited code only inside an OS-enforced sandbox, which this
  container does not provide: here its audits are source-only, and what
  would need running is reported as `needs_validation`.
- `open-code-review` and `open-code-review-delegate` (Alibaba,
  [open-code-review](https://github.com/alibaba/open-code-review),
  Apache-2.0): code review of Git changes (workspace, a commit, a branch
  range) with line-level comments. Both drive the `ocr` CLI, which the
  Dockerfile installs as a native binary at a pinned version (not through
  npm, whose launcher auto-updates itself).
  - *delegate* needs nothing else: `ocr` only picks the files and rules,
    and Claude does the review.
  - *open-code-review* has `ocr` call an LLM itself: configure a provider
    and API key first (`ocr config provider`, kept in
    `~/.opencodereview/config.json`; your code goes to that provider).
  Fixes are applied only when asked ("review and fix"). Commits are in
  each skill's `SOURCE.txt`.

## GitHub CLI

`gh` comes with the image (CI runs, releases, pull requests). Git itself
goes over ssh with the host's forwarded agent; `gh` talks to GitHub's API,
which takes a token, not an ssh key, so it needs a login of its own:

```sh
gh auth login --hostname github.com --git-protocol ssh --web --insecure-storage
```

`--insecure-storage` keeps the token in `~/.config/gh/hosts.yml` (readable
by dev only), in the `gh-config` volume, so it survives **Rebuild
Container**. Without it the token goes to the container's keyring, which a
rebuild empties (see "Keyring"). To sign out for good: `gh auth logout`, or
`docker volume rm jellyfin-dev_gh-config`; revoke it on GitHub under
Settings → Applications.

## Android

The image has what `flutter build apk` needs: Java 17, the Android SDK in
`/opt/android-sdk` (`ANDROID_HOME`) with the platform, build-tools, NDK and
CMake that Flutter 3.50 asks for, and `adb`. The versions are pinned in the
`Dockerfile`, in the `android` stage. Gradle's cache lives in the
`gradle-cache` volume, so the ~1 GB of the first build is downloaded once.

### The emulator in the container

```sh
tool/emulator.sh              # from lighthouse/; --headless for no window
flutter run -d emulator-5554
tool/emulator.sh stop

tool/emulator.sh --tv         # an Android TV, beside the phone if you like
flutter run -d emulator-5556  # the PC's arrows, Enter and Esc are the remote
tool/emulator.sh stop --tv
```

The first start makes a Pixel 7 with Android 16 (with `--tv`, a 1080p
Android TV 16). It lives in the
`android-home` volume (`~/.android`), with the debug signing key, so both
survive **Rebuild Container**. It needs, from the host:

- **KVM.** `initialize.sh` passes `/dev/kvm` to the container when your user
  can read and write it (`test -w /dev/kvm && echo ok`). Without it the
  container still starts, and only the emulator does not. After fixing the
  access, **Rebuild Container**. Rootless Podman keeps your user but not your
  groups: if the script says `/dev/kvm` is closed, being in the `kvm` group
  is not enough; run `sudo setfacl -m "u:$USER:rw" /dev/kvm`.
- **X11 access**, for the window, once per session:
  `xhost +SI:localuser:$USER`. `--headless` does not need it.

The script prints the addresses of the two servers. In this emulator
`10.0.2.2` is the app container, not the host: use those addresses instead.

### The emulator on the host

Where the container gets no KVM, run the emulator on the host (Android
Studio's Device Manager), and let the container's `adb` use the host's adb
server, which sees it:

```sh
# on the host, once per session (after starting the emulator)
adb kill-server && adb -a nodaemon server start
```

Then, in the container terminal where you use the emulator:

```sh
export ADB_SERVER_SOCKET=tcp:host.docker.internal:5037
```

Now `adb devices` and `flutter devices` list the emulator, and
`flutter run -d emulator-5554` installs the app with hot reload. Keep the
host's adb close to the container's version (the latest platform-tools):
very different versions refuse to talk.

The variable is not set for the whole container on purpose: while the
host's adb server is down, adb fails, and Flutter's device discovery fails
with it, Linux included (`flutter run -d linux`, the integration tests).

- **`-a` listens on every interface**, so anyone on your network could use
  adb on your emulator. Block port 5037 from outside on the host's firewall,
  or stop the server (`adb kill-server`) when you are done.
- **From the emulator**, the host is `10.0.2.2`: the dev server is
  `http://10.0.2.2:8096`. The test server has no port on the host, so the
  emulator cannot reach it.
- **To use adb on its own** (a phone over Wi-Fi, say), don't set the
  variable: adb starts its own server in the container.

## Web

The web build (`flutter build web`) runs in the host's browser: Run and Debug
"Web · dev server" serves it at <http://localhost:8090> (port
forwarded by VS Code, see `forwardPorts` in `devcontainer.json`), with the
dev server filled in as `http://localhost:8096`, the address the host sees.

For the tests, the image has Chrome for Testing in `/opt/chrome`
(`CHROME_EXECUTABLE`) and its chromedriver on the `PATH`, the same pinned
version (stage 4 of the `Dockerfile`; bump both together, with the zips'
SHA-256). Flutter starts it headless with `--no-sandbox`: a container has no
user namespaces for Chrome's own sandbox. It only opens the app under test.

## Samsung TV

The Samsung TV app is the web build in a Tizen package (`.wgt`). The image
has Tizen Studio in `~/tizen-studio` (`tizen`, `sdb` and `em-cli` on the
`PATH`): its command line, the Samsung TV 7.0 emulator and the Certificate
Manager (stage 6 of the `Dockerfile`, installed by `tizen_studio.sh`, which
says what is pinned). It is ~4.5 GB. The emulator uses the same KVM as the
Android one.

### Your Samsung certificate (once)

Samsung TVs, and their emulator, install only a package signed with a Samsung
certificate. It is yours (a Samsung account), so it stays out of git:

1. Start the emulator (below), so its DUID is in the list of devices, and
   allow the X11 display (`xhost +SI:localuser:$USER` on the host).
2. `tool/tizen_certificate.sh` (from `lighthouse/`) opens the Certificate
   Manager: **+**, **Samsung**, **TV**; a new author certificate; sign in to
   Samsung (it opens in a Chrome window); distributor with privilege
   **Public**, and the DUIDs of the emulator and your TV.
3. Copy `author.p12` and `distributor.p12` from `~/SamsungCertificate/<name>/`
   into `.devcontainer/tizen-certs/` (ignored by git), and the password into
   `.devcontainer/secrets.env` (`TIZEN_AUTHOR_PASSWORD`,
   `TIZEN_DISTRIBUTOR_PASSWORD`; see `secrets.env.example`).
4. Keep a copy of both files and the password outside the project too:
   every version of the app must be signed with the same author certificate,
   or a TV will not update it in place.

Both survive **Rebuild Container**: the folder is the project's, on the host.
A new device (another TV) means a new distributor certificate with its DUID
added.

### The emulator

```sh
tool/tizen_emulator.sh            # from lighthouse/; --headless for no window
tool/build_tizen.sh               # build/Lighthouse-<version>.wgt, signed
tool/tizen_emulator.sh install    # installs it and opens it
tool/tizen_emulator.sh debug      # again, with the web inspector at localhost:9222
tool/tizen_emulator.sh stop
```

The window needs the same X11 access as the Android emulator's. Its remote
is the TV's. From the emulator, the servers of this container answer by
name: `http://jellyfin:8096`. `--headless` draws on an Xvfb display of its
own (`:77`): `ffmpeg -f x11grab -i :77 -frames:v 1 shot.png`.

## Limits and common problems

- **Hardware decoding, audio passthrough and refresh rate switching** depend
  on your GPU, sound card and compositor. The container is good for building,
  testing and UI work. If one of these misbehaves, compare with running the
  app directly on the host before blaming the code.
- **The window does not open (X11-only session)**: allow local containers to
  use your display with `xhost +local:` on the host.
- **No GPU / no `/dev/dri`**: remove the `devices` and `group_add` blocks
  from `docker-compose.yml`. Video will decode in software.
- **"port 8096 is already allocated"**: something else on the host uses it,
  often an older copy of these containers. Check with `docker ps`, then stop
  it, or change the left side of `"8096:8096"` (e.g. `"8097:8096"`).
- **Files owned by the wrong user**: delete `.env`, then
  **Rebuild Container** so `initialize.sh` writes your ids again.
- **`flutter devices` or `flutter run -d linux` fails with "Unable to run
  adb"**: `ADB_SERVER_SOCKET` is set but the host's adb server is down.
  `unset ADB_SERVER_SOCKET`, or start the server on the host.
- **`adb devices` says "cannot connect to daemon"**: the host's adb server
  is not running with `-a` (see [Android](#android)). With Podman, if
  `host.docker.internal` does not resolve, use `host.containers.internal`
  in `ADB_SERVER_SOCKET`, which Podman always defines.

## Keyring (app login storage)

The app keeps its login in the system keyring (libsecret). The host's
session bus is mounted in, but Docker's AppArmor profile blocks containers
from using it, so the container runs its own: `keyring.sh` starts a D-Bus
session bus and an unlocked gnome-keyring on every container start
(`postStartCommand`), and `DBUS_SESSION_BUS_ADDRESS` in docker-compose.yml
points everything in the container at it.

- The keyring lives in the container, so a rebuild empties it: sign in to
  the app again. Its password is `dev`.
- `secret-tool` is installed to inspect it; `gdb` too, for backtraces of
  native crashes (a `core` file in lighthouse/).
- If the app says it could not save the login, run `bash .devcontainer/keyring.sh`.
