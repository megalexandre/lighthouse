# Video player

Move the mouse, or tap, to show the controls. They hide after a few seconds
of playing.

![The player with its controls](../images/player/player.png)

## The controls

- **Bottom left:** play or pause, previous and next episode, 10 seconds
  back and on, the volume, and when the video ends.
- **Bottom right:** the video's resolution, subtitles, settings, the
  floating window (where there is one), full screen and the lock.
- **The bar:** the time played and the time left. Hover over it to see the
  time there, the chapter and, when the server made them, a picture of
  that moment. Click to go there.

![The time under the mouse on the bar](../images/player/seek-preview.png)

## Settings

The settings button opens **Audio**, **Subtitles** and **Speed**. It also
says whether the server sends the file as it is (direct play) or converts
it.

![The settings panel](../images/player/settings.png)

Your preferred audio and subtitle languages are set in **Settings**, and the
server picks the tracks from them.

## On a slow network

When you open the page of a video, the app measures the network to your server,
which takes two seconds at most. A video that does not fit in it is converted
down by the server. The less the network has to spare, the more of the video is
loaded ahead, and when it is hardly enough, a few seconds load before the video
starts.

That is **Maximum quality** on **Automatic**, in **Settings**. Choose
**Maximum** to always get the files as they are, or a limit of your own if a
video still stops to load. The same choice is in the player's settings, under
**Quality**.

On **Automatic**, the quality also goes down during a video when the network
gets worse. It goes up again at the next video, or after a pause of a minute. A quality you had already chosen stays as it was.

How it decides is in [Buffering and the network](streaming.md).

## Paused

A big play button shows in the middle. After 5 seconds, an episode or a
movie with chapters shows the [pause screen](pause-screen.md).

![A paused video](../images/player/paused.png)

## Keyboard

| Action | Keys |
| --- | --- |
| Play or pause | Space · K · P |
| 10 seconds back or on | ← · → |
| 1 minute back or on | Page Up · Page Down |
| Volume up or down | ↑ · ↓ |
| Mute | M |
| Next audio track (previous: Ctrl+A) | A |
| Next subtitle (previous: Ctrl+L) | L |
| Show or hide subtitles | S |
| Full screen | F · F11 · Alt+Enter, or double click |
| Episodes or chapters | C |
| Floating window | I |
| Next or previous episode | End · Home |
| Leave | Esc · Backspace |

Hover over a button to see its key.

## Floating window

Press **I** or the floating window button to shrink the video to a small
window that stays over the others. Drag it to move it, click it to pause,
and double click it to give the video its window back. On Android, going to
the home screen while a video plays does the same (picture in picture).

## On phones and tablets

- Swipe up or down on the left for brightness, on the right for volume.
  Swipe sideways to move in the video. The swipes can be turned off in
  **Settings**.
- Double tap the right side to go 10 seconds on, the left side to go back.
- The lock button blocks every touch, for watching in bed. Hold the
  padlock to unlock.
- Videos turn sideways and fill the screen.

## Behaviour

The behaviour described here is checked by these test scenarios, written
in plain English (Gherkin):

- [On-screen controls](../../test/scenarios/player/on_screen_controls.feature)
- [Audio and subtitles](../../test/scenarios/player/controls.feature)
- [Audio track keys](../../test/scenarios/player/keyboard_tracks.feature)
- [Floating window](../../test/scenarios/player/floating.feature)
- [Swipes](../../test/scenarios/player/swipes.feature)
- [Touch](../../test/scenarios/player/touch.feature)
- [Lock](../../test/scenarios/player/lock.feature)
- [The connection drops](../../test/scenarios/player/connection_lost.feature)
- [The network](../../test/scenarios/player/network.feature)
- [Player controls, in the real app against a Jellyfin server](../../integration_test/features/player_controls.feature)
- [Audio and subtitles, in the real app](../../integration_test/features/audio_and_subtitles.feature)

## Thanks

The screenshots show [Big Buck Bunny](https://peach.blender.org/), (CC) Blender
Foundation, under CC BY 3.0, and [Caminandes](https://studio.blender.org/films/),
by Pablo Vazquez and the Blender Foundation. Thank you for sharing your films
with everyone. See [credits](credits.md).
