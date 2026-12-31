# Releasing

The AppImage, the Android APK, the web build and the Jellyfin plugin, how
a GitHub Release is published, and the documentation site that goes out
with it.

## Linux (AppImage)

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
  `tool/appimage_sources.sh download <tsv>` downloads every source package
  (~500 MB; a version the archive has replaced comes from Launchpad) into
  `~/.cache/lighthouse/sources`, once: one already there is only checked
  against its `.dsc`. `tool/appimage_sources.sh fetch <tsv> <out.tar>`
  does the same and puts them all in one tar. CI keeps that folder in its
  cache: the `appimage` job fills it (on `main` and in releases), the `release`
  job reads it. A library that no Ubuntu package installed stops the build.
- **Why profile for the integration tests**: a release build cannot be
  driven by a test (it has no VM service). Profile is compiled the same
  way (AOT, no asserts, tree-shaken) and still can, so it catches what only
  breaks in a compiled build. `tool/profile_test.sh` runs every
  `integration_test/` test with `flutter drive --profile`, all in one app
  (one AOT build; `tool/all_in_one.sh` makes the entry file).
- Run an AppImage without FUSE (containers): `APPIMAGE_EXTRACT_AND_RUN=1`.

After the integration tests, `build/linux/x64/debug/bundle` holds the
*test* app; `flutter build linux` before running the bundle by hand.

## Publishing a release (GitHub)

Started by hand on a tag, saying what it carries; CI
(`.github/workflows/flutter.yml`, job `release`) publishes it once every
check has passed:

1. Set the version in `pubspec.yaml` and `appVersion` in
   `lib/core/config.dart` (a test checks they match); commit, push. Raise
   the number after the `+` too: Google Play takes each one once. Write
   what is new for the testers, in Portuguese and up to 500 characters, in
   `store/google-play/novidades/<version>/whatsnew-pt-BR`.
2. `git tag -a v0.1.0 -m "What changed"` and `git push origin v0.1.0`.
   The tag's message becomes the plugin's changelog in Jellyfin. Pushing
   the tag runs nothing by itself.
3. Actions → lighthouse → Run workflow, "Use workflow from" the tag, and
   tick what the release carries and whether the Android app also goes to
   Google Play's closed test (everything by default):

   ```sh
   gh workflow run lighthouse --ref v0.1.0 -f appimage=true -f android=true -f google_play=true -f web=false -f plugin=true
   ```

   A ref that is not a tag, a tag that is not the pubspec version, or
   nothing ticked stops the release. What is left out is not built for it
   (the AppImage, the Android app) or not published (the web zip and the plugin, still
   built as checks: the plugin serves the web build).

The Release holds what was ticked: the AppImage and
`Lighthouse-<version>-x86_64-sources.tar` (the source of the libraries it
carries, fetched by the release job), the Android APK and
`Lighthouse-<version>-android-sources.tar` (the same for its libraries), the
web zip, the Jellyfin plugin.
It always holds `manifest.json`, the plugin repository
(`tool/release_manifest.py`: every version so far, newest first, each with
its zip's MD5); a release without the plugin carries the last one
unchanged, or the repository URL below would stop answering. Jellyfin admins
add, once, in Dashboard → Plugins → Repositories:

```
https://github.com/megalexandre/lighthouse/releases/latest/download/manifest.json
```

"latest" follows each new release, so new versions show up as updates.
The repository must be public: the server downloads without signing in.

The app bundle for Google Play is not in the Release. Once the Release is
out, job `google-play` sends it to the closed test (Alpha), where Google
reviews it as usual. Production is by hand: in Play Console, promote the
version from the closed test. To send a bundle by hand, download the artifact
`google-play` from the run's page (Actions), unzip it and upload the `.aab`.

The job signs in as a Google Cloud service account (project `lighthouse`,
with the Google Play Android Developer API on), invited in Play Console →
Users and permissions to release this app to test tracks only. Its JSON key
is a repository secret. For a new key, make one in Google Cloud, set it, and
delete the old key there and the downloaded file:

```sh
gh secret set PLAY_SERVICE_ACCOUNT < key.json
```

If only this job fails, fix the cause and use "Re-run failed jobs": the
Release stays as it is.

Job `android` signs with the release key, from two repository secrets.
Pull requests and `main` build the same with a key made for that run. The
job stops if the key is not the one Google Play has. To set the secrets
again:

```sh
base64 -w0 android/release.jks | gh secret set ANDROID_RELEASE_KEYSTORE
gh secret set ANDROID_KEY_PROPERTIES < android/key.properties
```

Once the Release is out, job `docs-deploy` publishes the
[documentation site](#documentation-site) of the same tag to GitHub Pages.

## Android

```sh
tool/android_key.sh   # once: the release key
tool/build_aab.sh     # → build/Lighthouse-<version>.aab, for Google Play
tool/build_apk.sh     # → build/Lighthouse-<version>-android-arm64.apk, to install by hand
tool/android_sources.sh   # → build/Lighthouse-<version>-android-sources.tar, published with it
```

- **The release key** is `android/release.jks`, and its password is in
  `android/key.properties`. Git ignores both: back them up together, and
  copy them to any other machine that makes releases. Android installs an
  update only when the same key signed it.
- **The bundle** (`.aab`) is what Google Play takes: it carries every ABI,
  and the store makes each device's APK from it. The script stops when
  there is no release key, and checks that the bundle is signed with it.
  Google Play takes each version code once: raise the number after the
  `+` of `version` in `pubspec.yaml` before each upload.
- **The APK** is for installing by hand on arm64 devices. It has the
  bundle's version code (Flutter would add 2000 to an APK of one ABI), so
  the store can update it. `flutter build apk` without a release key signs
  with Flutter's debug key. A build signed with one key won't install over
  a build signed with the other: uninstall first, which erases the app's
  data on the device.
- **The libraries' source**: the app carries media_kit's libmpv and what is
  built into it (FFmpeg, libass...), LGPL. `tool/android_sources.sh`
  downloads the exact commits they were built from, with the build scripts
  and patches. It fails when `media_kit_libs_android_video` moves to other
  binaries, until its list and `assets/licenses/android/` follow.
- **Not beside the tests**: `flutter test` writes the test plugins into a
  file the Android build reads.
- **Play App Signing**: when you create the app in Play Console, choose to
  use your own key and give it this one, instead of letting Google make
  one. The store's app and the APK then have the same signature, and one
  updates the other.

The first build takes ~20 min (Gradle and the libmpv download). The
emulator is `tool/emulator.sh`: see `.devcontainer/README.md`, "Android".

## Web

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

## Jellyfin plugin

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
"W — Web" in [docs/PLAN.md](../PLAN.md).

## Documentation site

```sh
cd website && npm install && npm start   # the site at http://localhost:3000/lighthouse/, reloads on save
tool/check.sh --only docs           # the build CI runs: fails on a broken link
```

A [Docusaurus](https://docusaurus.io) site (`website/`) made of `README.md`
and `docs/guides/*.md`, read where they are: there is no copy to
keep in step. A new guide needs only a line in `website/sidebars.mjs`.
`docs/PLAN.md` and `docs/THEMES.md` stay out (they are in Portuguese and
are working notes): a guide's link to them, or to any other file the site
does not carry, leads to that file on GitHub, at the release's tag
(`website/plugins/outside-links.mjs`).

The published site counts its visits with Google Analytics 4, and only
for visitors who allow it: a notice asks on the first visit, and "Cookie
settings" in the footer asks again. Until the visitor says yes, Google
gets no cookies (consent mode, `analytics_storage: denied`); saying no
later also clears the `_ga` cookies already set. The measurement id
(`G-...`) is the repository's Actions variable `GA_MEASUREMENT_ID`
(Settings → Secrets and variables → Actions → Variables), which the
`docs` job hands to the build. A build without it (forks, `npm start`)
loads no analytics and shows no notice. See
`website/plugins/analytics.mjs` and `website/src/theme/Root.js`. Page
views on the site's own navigation come from GA4's enhanced measurement
("page changes based on browser history events"), which must stay on.

It is published with each release, so it always describes the newest
one, at:

```
https://megalexandre.github.io/lighthouse/
```

CI builds it on every run (job `docs`), so a broken link or anchor fails
there and not on release day; a release waits for it, like for any other
check, and job `docs-deploy` publishes it after the Release. Once, in the
repository's settings: **Pages → Source: GitHub Actions**, and in
**Environments → github-pages** a deployment rule for the tags `v*`
(by default it takes only the default branch, and a release runs on a
tag).

## License

GPL-3.0-or-later ([LICENSE](../../LICENSE)). It has to be the GPL: the Linux and
Android builds bundle libmpv and ffmpeg (GPL on Linux, LGPL v3 on Android), and
the server plugin links against Jellyfin's GPL libraries. Code from
jellyfin-desktop (GPLv2 only) cannot come in: port its logic, not its code.
