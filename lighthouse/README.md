# Lighthouse

A Jellyfin client with a native Flutter UI, for Linux, Android and the
browser. It talks to the server's REST API directly, plays video and music
with [media_kit](https://github.com/media-kit/media-kit) (libmpv), and
reads books (PDF, CBZ comics, EPUB) with a page that curls as it turns.

```sh
tool/dev_server.sh && flutter run -d linux --dart-define=JELLYFIN_SERVER=$JELLYFIN_URL
```

Each section below is a guide in its own file.

## Reader screen overlays

[docs/guides/reader-overlays.md](docs/guides/reader-overlays.md)

The book reader's layers, drawn in ASCII: the desk and the pages, the
marks that turn with them, the floating islands (title, tools, chapter
ruler), the search palette, the shortcut hints, and the drawers and
dialogs on top, with the keys and the touch version of each.

## Development

[docs/guides/development.md](docs/guides/development.md)

Running the app against the development server, where the logs are,
code generation, and the project's layout.

## Tech stack

[docs/guides/tech-stack.md](docs/guides/tech-stack.md)

The versions the app is built and tested with: Flutter, Dart, .NET,
Android SDK and NDK, the Jellyfin server, and the main libraries, with
where each one is pinned.

## Tests

[docs/guides/testing.md](docs/guides/testing.md)

The four test layers and `tool/check.sh`, the throwaway test server, the
API contract check and the generated test media.

## Releasing

[docs/guides/releasing.md](docs/guides/releasing.md)

The AppImage (and the source of the libraries it carries), the Android
APK, the web build, the Jellyfin plugin, publishing a GitHub Release from
a tag, the documentation site published with it, and the license.

## Plan and themes

- [docs/PLAN.md](docs/PLAN.md) (Portuguese): the phases, the decisions
  behind them, what is done and what is next.
- [docs/THEMES.md](docs/THEMES.md) (Portuguese): how themes are built
  from design-system tokens.

## License

GPL-3.0-or-later ([LICENSE](../LICENSE)). Why it has to be the GPL:
[docs/guides/releasing.md](docs/guides/releasing.md#license).
