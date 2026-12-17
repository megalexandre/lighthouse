# Why Flutter

- **One codebase, several screens.** The same Dart code runs on Linux,
  Android and the web, and is the base for the TV versions. Only the input
  changes: keys and mouse, touch, remote.
- **A native UI, with no WebView.** The current Jellyfin desktop client is
  a Qt shell around the web app. Lighthouse draws its own interface and
  talks to the server's REST API directly.
- **Video that plays almost anything.** [media_kit](https://github.com/media-kit/media-kit)
  brings libmpv to Flutter, so most files play directly and the server
  transcodes less.
- **Full control of the drawing.** The page that curls in the book reader
  is a custom shader, and the themes are built from design-system tokens.
- **Testable.** Widget and integration tests come with the SDK, and the
  real app runs in them against a test server.
