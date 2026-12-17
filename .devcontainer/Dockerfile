# Image for the "app" container: everything needed to build and run
# the Flutter rewrite of Jellyfin Desktop on Linux, and to build it for
# Android, emulator included (it needs the host's /dev/kvm: see README.md).
#
# Seven stages. "flutter", "android", "emulator", "chrome", "dotnet" and "tizen" download the SDKs
# on their own, with only the few packages they need, so they never depend on
# the apt list below: adding a system package later reuses the cached SDKs
# (local copies) instead of downloading ~3 GB and ~4 GB again.

# --- Stage 1: Flutter SDK ---------------------------------------------------
FROM ubuntu:24.04 AS flutter

# Pinned on purpose. Bump it deliberately, never implicitly.
# Declared here, in this stage only: a build arg in scope is part of the cache
# key of every RUN after it, so bumping it must not re-run the apt step below.
ARG FLUTTER_VERSION=3.50.0

ENV PATH=/opt/flutter/bin:${PATH}

# What the flutter tool itself needs to unpack and precache.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
        | tar -xJ -C /opt

# Pre-download the Linux and Android artifacts so the first `flutter run` does
# not have to. They land in /opt/flutter/bin/cache and travel with the COPY
# below. (Run as root here, hence its super-user warning; harmless.)
RUN git config --global --add safe.directory /opt/flutter \
    && flutter precache --linux --android

# --- Stage 2: Android SDK ---------------------------------------------------
FROM ubuntu:24.04 AS android

# The command-line tools (sdkmanager), pinned and checked like the Flutter SDK.
# Google's repository (repository2-3.xml) lists each version's SHA-1; this is
# the SHA-256 of that same zip. 15859902 is version 22.0.
ARG ANDROID_CMDLINE_TOOLS=15859902
ARG ANDROID_CMDLINE_TOOLS_SHA256=4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583

# sdkmanager is Java. 17: what the Android Gradle Plugin runs on.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip openjdk-17-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/tools.zip \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS}_latest.zip" \
    && echo "${ANDROID_CMDLINE_TOOLS_SHA256}  /tmp/tools.zip" | sha256sum --check --quiet \
    && unzip -q /tmp/tools.zip -d /tmp/tools \
    && mkdir -p /opt/android-sdk/cmdline-tools \
    && mv /tmp/tools/cmdline-tools /opt/android-sdk/cmdline-tools/latest \
    && rm -rf /tmp/tools /tmp/tools.zip

# What Flutter 3.50 builds with (FlutterExtension.kt): compileSdk and
# targetSdk 36, that exact NDK (native plugins: media_kit, pdfrx). CMake 3.22.1
# is the Android Gradle Plugin's default, for pdfrx's native part. Platform 35:
# a plugin still compiles against it, and Gradle would otherwise install it
# into the image's SDK, lost on the next rebuild. Bump these with Flutter.
# platform-tools (adb) has no pinned versions: the latest.
RUN yes | /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/opt/android-sdk --licenses > /dev/null \
    && /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/opt/android-sdk \
        "platform-tools" \
        "platforms;android-36" \
        "platforms;android-35" \
        "build-tools;36.0.0" \
        "ndk;28.2.13676358" \
        "cmake;3.22.1"

# --- Stage 3: Android emulator ----------------------------------------------
# On its own, so a new emulator or system image does not download the SDK
# again. x86_64, the host's own architecture: KVM runs it at full speed.
# The emulator has no pinned versions: the latest. The system images (a
# phone, a TV) are named in lighthouse/tool/emulator.sh too.
FROM android AS emulator

RUN /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/opt/android-sdk \
        "emulator" \
        "system-images;android-36;google_apis;x86_64" \
        "system-images;android-36;android-tv;x86_64"

# --- Stage 4: Chrome for the web build's tests ------------------------------
# Chrome for Testing (Google's builds for automation; Ubuntu's chromium is a
# snap, which does not run in a container) and its chromedriver, the same
# version, pinned and checked: `flutter test --platform chrome` and the
# integration tests of the web build (`flutter drive -d web-server`). Flutter
# starts it headless with --no-sandbox (flutter_tools chrome.dart), as a
# container has no user namespaces for Chrome's sandbox; it only ever opens
# the app under test. The hashes are of the zips at
# storage.googleapis.com/chrome-for-testing-public/<version>/linux64/.
# CI installs the same (.github/workflows/flutter.yml): bump both.
FROM ubuntu:24.04 AS chrome

ARG CHROME_VERSION=158.0.8127.88
ARG CHROME_SHA256=59e3b43f8b3aaa292238fbdcfb36a93127debd53e212510dcdc2cc8812b4b57e
ARG CHROMEDRIVER_SHA256=afabc2d0f866af4d9e209389f930ce34b5f2d365fb1b6c83874845cc123b0e2e

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*

RUN base="https://storage.googleapis.com/chrome-for-testing-public/${CHROME_VERSION}/linux64" \
    && curl -fsSL -o /tmp/chrome.zip "${base}/chrome-linux64.zip" \
    && curl -fsSL -o /tmp/chromedriver.zip "${base}/chromedriver-linux64.zip" \
    && echo "${CHROME_SHA256}  /tmp/chrome.zip" | sha256sum --check --quiet \
    && echo "${CHROMEDRIVER_SHA256}  /tmp/chromedriver.zip" | sha256sum --check --quiet \
    && mkdir -p /opt/chrome \
    && unzip -q /tmp/chrome.zip -d /opt/chrome \
    && unzip -q /tmp/chromedriver.zip -d /opt/chrome \
    && rm /tmp/chrome.zip /tmp/chromedriver.zip

# --- Stage 5: .NET SDK ----------------------------------------------------
# Builds the Jellyfin server plugin that serves the web app
# (lighthouse/plugin, tool/build_plugin.sh). .NET 10, what Jellyfin 12.4
# runs on. The official tarball, pinned and checked against the SHA-512 in
# builds.dotnet.microsoft.com/dotnet/release-metadata/10.0/releases.json.
# CI installs the same version (.github/workflows/flutter.yml): bump both.
FROM ubuntu:24.04 AS dotnet

ARG DOTNET_SDK_VERSION=10.0.404
ARG DOTNET_SDK_SHA512=577d0eb17fec33d029104c5c63a1ab0accc3e28776274abef2218dbac5af18d2109b5406d26b31d76f5c245215e3ba0926a94c20246c672c41847c9e1eb1dc50

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/dotnet.tgz \
        "https://builds.dotnet.microsoft.com/dotnet/Sdk/${DOTNET_SDK_VERSION}/dotnet-sdk-${DOTNET_SDK_VERSION}-linux-x64.tar.gz" \
    && echo "${DOTNET_SDK_SHA512}  /tmp/dotnet.tgz" | sha512sum --check --quiet \
    && mkdir -p /opt/dotnet \
    && tar -xzf /tmp/dotnet.tgz -C /opt/dotnet \
    && rm /tmp/dotnet.tgz

# --- Stage 6: Tizen Studio (Samsung TV) -------------------------------------
# Builds, signs and runs the Samsung TV app (lighthouse/tool/build_tizen.sh,
# tool/tizen_emulator.sh): the command line (tizen, sdb), the TV 7.0 emulator
# and the Certificate Manager. tizen_studio.sh says what is pinned and how;
# it installs into dev's home, the only place Tizen's installer accepts, so
# this stage makes /home/dev its home. The KDE libraries are only there
# because the package manager checks for them by name (its memory profiler
# links them); the dev image does not need them. The cache mount keeps the
# ~1.2 GB of downloads between builds.
FROM ubuntu:24.04 AS tizen

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl python3 zip unzip \
        libglib2.0-0t64 libcurl3t64-gnutls libkf5itemmodels5 libkf5kiowidgets5 libkchart2 \
        # What the TV emulator's packages ask for: as root the package
        # manager would apt-get them itself, as dev it only fails.
        libxi6 libpixman-1-0 acl libsdl1.2debian bridge-utils openvpn libv4l-0t64 \
        # ...and the web app tools, to unpack their RPMs.
        rpm2cpio cpio \
    && rm -rf /var/lib/apt/lists/*

COPY tizen_studio.sh /usr/local/bin/tizen_studio.sh
RUN tizen_studio.sh shims
# The installer refuses to run as root (it checks whoami), so a "dev" user
# installs it. Its uid is fixed only so the cache mount can belong to it: the
# dev image copies the files with its own dev's ids (--chown).
RUN useradd --uid 2000 --create-home --home-dir /home/dev dev
USER dev
ENV HOME=/home/dev
RUN --mount=type=cache,target=/var/cache/tizen,uid=2000,gid=2000 \
    TIZEN_DOWNLOADS=/var/cache/tizen tizen_studio.sh install /home/dev/tizen-studio /home/dev/tizen-studio-data

# --- Stage 7: the dev image -------------------------------------------------
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV ANDROID_HOME=/opt/android-sdk
ENV PATH=/opt/flutter/bin:${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/emulator:/opt/chrome/chromedriver-linux64:${PATH}
# The browser Flutter's web tooling starts (stage 4).
ENV CHROME_EXECUTABLE=/opt/chrome/chrome-linux64/chrome
# The .NET SDK (stage 5): no telemetry, no first-run banner.
ENV DOTNET_ROOT=/opt/dotnet
ENV PATH=${PATH}:/opt/dotnet
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1
ENV DOTNET_NOLOGO=1

# --- System packages --------------------------------------------------------
# Layers are ordered from "changes least" to "changes most":
# apt packages -> user -> Flutter SDK -> Flutter config. Changing a step
# rebuilds it and every step after it, but reuses the cached steps before it.

# Ubuntu's Docker image deletes downloaded .deb files after each install.
# Turn that off so the apt cache below can keep them between builds.
RUN rm -f /etc/apt/apt.conf.d/docker-clean \
    && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache

# The two cache mounts keep the package lists and the .deb files outside
# the image, on the build machine. Adding one package to this list later
# downloads only that package, not all of them again.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
        # Basic tools (Flutter itself is managed by git)
        bash ca-certificates curl git unzip xz-utils zip sudo \
        # Android builds: Gradle and the Android Gradle Plugin run on Java 17
        openjdk-17-jdk-headless \
        # ssh client for git over ssh. No keys in the image: VS Code forwards
        # the host's ssh-agent (SSH_AUTH_SOCK).
        openssh-client \
        # Toolchain required by `flutter build linux`
        clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev \
        # media_kit_libs_linux builds mimalloc with a nested "Unix Makefiles" CMake
        make \
        # Video playback: libmpv is what media_kit uses under the hood;
        # mpv (the command-line player) lets you compare playback with the app;
        # the VAAPI libraries and vainfo are for hardware decoding
        libmpv-dev mpv libva-drm2 libva-x11-2 vainfo \
        # eglinfo/glxinfo: which GPU driver the app renders with; `flutter
        # doctor` reads eglinfo for its Linux toolchain line. mesa-utils, not
        # mesa-utils-bin alone: -bin names its binaries eglinfo.<arch>, and
        # the plain `eglinfo` doctor looks for is mesa-utils' wrapper
        mesa-utils \
        # Desktop integration: secure token storage, D-Bus, MPRIS checks
        libsecret-1-dev libdbus-1-dev dbus-x11 playerctl pulseaudio-utils \
        # A keyring inside the container (keyring.sh); secret-tool to inspect it
        gnome-keyring libsecret-tools \
        # Backtraces of native crashes (core dumps)
        gdb \
        # Headless testing: run integration tests without a real screen
        xvfb xauth x11-utils \
        # Chrome (stage 4) for the web build's tests: what its deb.deps lists
        # that nothing above brings (the rest comes with GTK and mpv)
        libnss3 libgbm1 libasound2t64 fonts-liberation \
        # The .NET SDK (stage 5) needs ICU for its globalization
        libicu74 \
        # The Samsung TV emulator (stage 6) is a QEMU that links these; acl
        # for its setfacl. Stage 6 also has bridge-utils and openvpn, which
        # only its bridged networking uses. The libxcb-* are what its Qt's
        # xcb plugin links: without them it aborts as it opens its window.
        libxi6 libpixman-1-0 libsdl1.2debian libv4l-0t64 acl \
        libxcb-render-util0 libxcb-image0 libxcb-icccm4 \
        # Generates the test media in lighthouse/fixtures (tool/gen_fixtures.sh)
        ffmpeg \
        # AppImage packing (lighthouse/tool/build_appimage.sh):
        # appimagetool calls `file`
        file \
        # GitHub from the terminal: CI runs, releases, pull requests (the
        # login is kept in the gh-config volume, see README.md)
        gh

# --- Node.js ----------------------------------------------------------------
# The documentation site (lighthouse/website, Docusaurus: Node 20 or newer;
# Ubuntu's is 18) and the validators of the security-audit Claude Code skill
# (in ~/.claude/skills, see README.md). An LTS, the same version as CI
# (.github/workflows/flutter.yml, job docs).
ARG NODE_VERSION=24.23.0
ARG NODE_SHA256=2fc22187ff0f84142061112bb34fa8e1f5161172f0735b8aa98ba45917fa2369
RUN curl -fsSL -o /tmp/node.tar.xz \
        "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
    && echo "${NODE_SHA256}  /tmp/node.tar.xz" | sha256sum --check --quiet \
    && tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 \
        --exclude=CHANGELOG.md --exclude=LICENSE --exclude=README.md \
    && rm /tmp/node.tar.xz

# --- OpenCodeReview CLI (`ocr`) -----------------------------------------------
# Used by the open-code-review Claude Code skills (in ~/.claude/skills, see
# README.md). Only the native binary, from its npm platform package, at a
# pinned version checked against the tarball's SHA-512. Not through npm:
# the npm launcher (bin/ocr.js) auto-updates itself in the background
# (`npm i -g ...@latest`), which would undo the pin.
ARG OCR_VERSION=1.13.10
ARG OCR_SHA512=5dd864f8a4ed71f2eabff5a998612e7c41ebbc21fadce56d3572cb791132ca357f4eda97e55e7b30c060b73cf975eac82ef7e5838df629bcbed490f6f770730d
RUN curl -fsSL -o /tmp/ocr.tgz \
        "https://registry.npmjs.org/@alibaba-group/ocr-linux-x64/-/ocr-linux-x64-${OCR_VERSION}.tgz" \
    && echo "${OCR_SHA512}  /tmp/ocr.tgz" | sha512sum --check --quiet \
    && tar -xzf /tmp/ocr.tgz -C /tmp package/bin/opencodereview \
    && install -m 0755 /tmp/package/bin/opencodereview /usr/local/bin/ocr \
    && rm -rf /tmp/ocr.tgz /tmp/package

# --- Non-root user "dev" ----------------------------------------------------
# Filled from .devcontainer/.env (see initialize.sh). Declared here, not at
# the top, so they are not part of the cache key of the steps above.
ARG USER_UID=1000
ARG USER_GID=1000

# ubuntu:24.04 ships a user "ubuntu" with uid/gid 1000. Remove it first so
# its ids never clash with yours, then create "dev" with your host ids.
RUN userdel --remove ubuntu \
    && groupadd --gid "${USER_GID}" dev \
    && useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash dev \
    && echo "dev ALL=(root) NOPASSWD:ALL" > /etc/sudoers.d/dev \
    && chmod 0440 /etc/sudoers.d/dev \
    # Mount points for the named volumes in docker-compose.yml. A new volume
    # copies the owner of the folder it mounts over; without these folders
    # it would be owned by root and dev could not write to it.
    && install -d -o dev -g dev /home/dev/.pub-cache /home/dev/.gradle /home/dev/.claude /home/dev/.android \
        /home/dev/.config /home/dev/.config/gh

# --- Flutter SDK ------------------------------------------------------------
# Copied from stage 1, owned by dev in the same step. Why it matters: each
# step is saved as an image layer, and changing the owner later (chown -R)
# would store a second full copy of the SDK (~3 GB).
COPY --from=flutter --chown=dev:dev /opt/flutter /opt/flutter

# --- Android SDK ------------------------------------------------------------
# Owned by dev for the same reason, and so Gradle can add what a plugin asks
# for (another build-tools or CMake) without root.
COPY --from=android --chown=dev:dev /opt/android-sdk /opt/android-sdk
# Two layers of their own, so changing them does not copy the SDK again.
COPY --from=emulator --chown=dev:dev /opt/android-sdk/emulator /opt/android-sdk/emulator
COPY --from=emulator --chown=dev:dev /opt/android-sdk/system-images /opt/android-sdk/system-images

# --- Chrome -----------------------------------------------------------------
COPY --from=chrome /opt/chrome /opt/chrome

# --- .NET SDK -------------------------------------------------------------
COPY --from=dotnet /opt/dotnet /opt/dotnet

# --- Tizen Studio -----------------------------------------------------------
# In dev's home, where it was installed (its files name that path), with the
# package manager's settings and the emulator's data.
COPY --from=tizen --chown=dev:dev /home/dev/tizen-studio /home/dev/tizen-studio
COPY --from=tizen --chown=dev:dev /home/dev/tizen-studio-data /home/dev/tizen-studio-data
COPY --from=tizen --chown=dev:dev /home/dev/.package-manager /home/dev/.package-manager
ENV PATH=${PATH}:/home/dev/tizen-studio/tools:/home/dev/tizen-studio/tools/ide/bin

USER dev
WORKDIR /workspace

# Per-user settings (in ~/.config/flutter), so they are made as dev.
RUN flutter config --no-analytics --enable-linux-desktop --enable-web \
        --android-sdk /opt/android-sdk

CMD ["sleep", "infinity"]
