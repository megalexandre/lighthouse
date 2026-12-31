# Third-party code

## media_kit 1.2.6 (patched)

[media_kit](https://github.com/media-kit/media-kit) 1.2.6 from pub.dev (MIT,
see `media_kit/LICENSE`), without its `example/`, `screenshots/` and `test/`,
with one patch: `media_kit-web.patch` (`lib/src/player/web/player/real.dart`
and `stub.dart`, `lib/src/player/web/utils/hls.dart`). `pubspec.yaml` points at this copy
through `dependency_overrides`.

**Why.** In a browser (the web build) a subtitle file is a `<track>` on the
`<video>`, and its lines reach `Player.stream.subtitle` (which the video's
subtitle view draws) through the track's `oncuechange`. 1.2.6 set that to a
bare Dart closure: a `TypeError` ("not a subtype of type
'JavaScriptFunction?'"), and the player could not start a video with a
subtitle on. Upstream marks that code "UNTESTED!". It also always read the
element's first track and never removed a `<track>`, so switching or
turning subtitles off kept the first one on screen.

And it never destroyed an hls.js instance: each `open` (a new stream for
another audio track) added one more loading into the same `<video>`, which
then stood still, and the last kept loading after the player was gone.

Nor is there a way to say how much hls.js loads ahead: its own limits are
60 MB or, for a low bitrate, 10 minutes.

**What the patch does.** Removes the last subtitle's `<track>` before
setting another (or none); listens on the new `<track>`'s own `TextTrack`
with a handler made a JS function (`.toJS`); reads the active cues' text as
`VTTCue`s. Keeps the one hls.js instance and destroys it before another
source, on `stop` and on `dispose` (`Hls.destroy`, added to the bindings).
Plays HLS with hls.js wherever it runs: upstream leaves it to a browser that
can by itself (Chrome 158 does), which takes no limit on what it loads.
Adds `WebPlayer.hlsBuffer`, the bytes and seconds given to hls.js as
`maxBufferSize` and `maxMaxBufferLength` for the next source.
Native players (mpv) are unchanged.

**Updating media_kit.** Copy the new version here (no `example/`,
`screenshots/`, `test/`), reapply the patch
(`patch -p1 -d media_kit < media_kit-web.patch`), and run
`tool/web_test.sh` (subtitles, another audio track, leaving the player). Drop the copy once
upstream handles it.

## media_kit_video 2.0.1 (patched)

[media_kit_video](https://github.com/media-kit/media-kit) 2.0.1 from pub.dev
(MIT, see `media_kit_video/LICENSE`), without its `example/`, with three patches:
`media_kit_video-wayland-egl.patch` (`linux/video_output.cc`),
`media_kit_video-fixed-size.patch`
(`lib/src/video_controller/native_video_controller/real.dart`) and
`media_kit_video-web-stays-on-page.patch` (`lib/src/video/video_web.dart`).
`pubspec.yaml` points at this copy through `dependency_overrides`.

### Wayland EGL

**Why.** On Linux, media_kit draws video on the GPU by sharing the EGL
display that is *current* when the player is created
(`eglGetCurrentDisplay`). GTK only keeps its EGL context current while it
draws a frame, so there often is none at that moment: media_kit printed
`VideoOutput: EGL display or context is invalid`, fell back to software
rendering (`S/W rendering`), and every frame went through the CPU. 1080p
was visibly choppy (Ubuntu 24.04, GNOME on Wayland, Intel + NVIDIA).

**What the patch does.** When no EGL context is current and GDK is on
Wayland, it takes the EGLDisplay of GDK's Wayland connection, the way GTK
gets it (`eglGetPlatformDisplayEXT(EGL_PLATFORM_WAYLAND_EXT, wl_display)`,
else `eglGetDisplay(wl_display)`; EGL returns the same display for the
same native display), and chooses an RGBA8 GLES 2 config itself. Not
`eglGetPlatformDisplay`: it is EGL 1.5, and with no display in use yet
libepoxy cannot tell it exists and aborts the app ("No provider of
eglGetPlatformDisplay found"). Frames reach Flutter as EGLImages, which only need that
shared display, not Flutter's context. It prints
`VideoOutput: Using the Wayland EGL display (no current context).` X11 and
the case where a context is current are unchanged.

### Fixed size

**Why.** The app sets the size mpv draws at to the size the video takes
on screen (`setSize`), so mpv scales the picture, not Flutter. But
`NativeVideoController` also sets the size to the video's own when its
first frame's parameters arrive, even after a `setSize`: when the app's
came first (often), it was undone, and the video stayed at its own size,
stretched (a 320x180 test video in a 1280x720 window, now and then).

**What the patch does.** Still notes the video's size (what `setSize`
with no size goes back to), but leaves a size set by `setSize` alone.

### On the page across streams (web)

**Why.** In a browser `Video` shows the `<video>` only while its size is
known. A new stream in the same player (another audio track, another
quality) has none at first, so the `<video>` left the page and came back,
and a browser pauses one that leaves. When that came after the new stream
had started to play, the video stood still.

**What the patch does.** Once shown, the `<video>` stays on the page, at the
last size it had, until the new stream has one.

### Updating media_kit_video

Copy the new version here (no `example/`), reapply the patches
(`patch -p1 -d media_kit_video < media_kit_video-wayland-egl.patch`, the
same with `media_kit_video-fixed-size.patch` and
`media_kit_video-web-stays-on-page.patch`), run `tool/web_test.sh`, and check video is
hardware rendered on Wayland (the line above, no `S/W rendering`) and
`integration_test/features/player_controls.feature` ("mpv draws the
picture at its size on screen"). Drop a patch once upstream handles it.
