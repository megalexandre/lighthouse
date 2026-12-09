# Technical overview

What Lighthouse is made of.

| Technology | What it is used for |
| --- | --- |
| Flutter | The user interface, on every platform |
| Dart | The app's language |
| media_kit (libmpv) | Video and music playback |
| Riverpod | State and dependency injection |
| dio | Calls to the Jellyfin REST API |
| Jellyfin | The media server the app connects to |
| C# / .NET | The server plugin that serves the web version |

The versions, and where each one is pinned, are in the
[tech stack](tech-stack.md).
