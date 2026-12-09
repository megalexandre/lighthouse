# Tech stack

The versions Lighthouse is built and tested with. Each table says where the
version is pinned: that file is the source of truth, and this page follows
it. When you bump one, update both.

## Toolchain

| What | Version | Pinned in |
| --- | --- | --- |
| Flutter (stable) | 3.50.0 | `.devcontainer/Dockerfile` (`FLUTTER_VERSION`), `.github/actions/setup/action.yml` |
| Dart | 3.14.0 (comes with Flutter) | `pubspec.yaml` (`sdk: ^3.14.0`) |
| .NET SDK (the server plugin) | 10.0.404 | `.devcontainer/Dockerfile` (`DOTNET_SDK_VERSION`), `.github/actions/setup/action.yml` |
| Chrome (web tests) | 158.0.8127.88 | `.devcontainer/Dockerfile` (`CHROME_VERSION`), `.github/actions/setup/action.yml` |
| Node.js (the documentation site) | 24.23.0 (LTS) | `.devcontainer/Dockerfile` (`NODE_VERSION`), `.github/workflows/flutter.yml` (job `docs`) |
| Docusaurus (the documentation site) | 3.10.2 | `website/package.json` |
| Base image | Ubuntu 24.04 | `.devcontainer/Dockerfile` |

### Android

| What | Version | Pinned in |
| --- | --- | --- |
| compileSdk / targetSdk | 36 (Flutter's defaults) | `android/app/build.gradle.kts` (`flutter.*`) |
| minSdk | Flutter's default | `android/app/build.gradle.kts` |
| NDK | 28.2.13676358 | `.devcontainer/Dockerfile` |
| Build tools | 36.0.0 | `.devcontainer/Dockerfile` |
| Java (Gradle) | 17 | `.devcontainer/Dockerfile` |

## Server

| What | Version | Pinned in |
| --- | --- | --- |
| Jellyfin (dev and test servers) | 12.4 | `.devcontainer/docker-compose.yml` |
| `Jellyfin.Controller` (the plugin's server API) | 12.4.0 | `plugin/Jellyfin.Plugin.Lighthouse.csproj` |
| Plugin target framework | net10.0 | `plugin/Jellyfin.Plugin.Lighthouse.csproj` |

`related-repos/jellyfin` is the server's 13.x source, kept for reference
only: where it differs from 12.4, 12.4 wins.

## Main libraries

Versions as resolved in `pubspec.lock`. Why each is there, and why some are
pinned exactly, is in the comments in `pubspec.yaml`.

| Area | Package | Version |
| --- | --- | --- |
| UI | `material_ui` (Material widgets, outside the SDK since Flutter 3.47) | 1.11.0 |
| State and DI | `flutter_riverpod` | 3.5.0 |
| Navigation | `go_router` | 18.1.4 |
| HTTP (Jellyfin API) | `dio` | 5.11.1 |
| Models | `freezed` / `freezed_annotation` | 3.2.5 / 3.1.0 |
| JSON | `json_serializable` / `json_annotation` | 6.15.2 / 4.12.0 |
| Texts (i18n) | `intl`, `flutter_localizations` | 0.20.3 |
| Playback (libmpv) | `media_kit` (vendored, patched: `third_party/`) | 1.2.6 |
| | `media_kit_video` (vendored, patched: `third_party/`) | 2.0.1 |
| | `media_kit_libs_linux` | 1.2.1 |
| | `media_kit_libs_android_video` (bundles libmpv and FFmpeg) | 1.3.8 |
| Android audio | `audio_service` | 0.18.19 |
| | `audio_session` | 0.2.4 |
| Books | `pdfrx` (PDF, PDFium) | 2.11.0 |
| | `archive` (CBZ) | 4.6.0 |
| | `xml` (EPUB package files) | 7.1.0 |
| | `html` (EPUB chapters) | 0.15.7 |
| Voice notes | `record` | 7.1.2 |
| Storage | `flutter_secure_storage` | 11.2.0 |
| | `path_provider` | 2.1.6 |
| Desktop window | `window_manager` | 0.7.0 |
| Screen on (Android) | `wakelock_plus` | 1.8.2 |
| Tests | `bdd_widget_test` (Gherkin scenarios) | 3.0.4 |
| Code generation | `build_runner` | 2.15.1 |

## Native libraries

| What | Where it comes from |
| --- | --- |
| libmpv (Linux) | The system's `libmpv-dev`: Ubuntu 24.04's mpv 0.37. The AppImage carries it, with its source (`tool/build_appimage.sh`). |
| libmpv and FFmpeg (Android) | Built into `media_kit_libs_android_video`. |
| PDFium | Prebuilt `chromium/8125` from bblanchon/pdfium-binaries, downloaded at build time by `pdfium_dart` (a dependency of `pdfrx`). |
