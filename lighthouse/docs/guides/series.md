# Series

## The series page

It shows the series, its seasons and the episodes of the chosen season. It
opens on the season of the episode you are up to, marked **Next**, and the
play button starts it.

![The page of a series, with its episodes](../images/series/series.png)

## Watching an episode

![An episode playing, with the controls](../images/series/player.png)

| Action | Keyboard |
| --- | --- |
| Play or pause | Space |
| Next episode | End · Shift+N |
| Previous episode | Home |
| Episode wheel | C |
| Full screen | F |
| Leave | Esc |

## While you watch

- [Episode wheel](episode-wheel.md): pick any episode without leaving the
  video.
- [Pause screen](pause-screen.md): what you are watching and what comes
  next, 5 seconds after pausing.

## Up next

In the last 10 seconds of an episode, a card shows the next one with a
countdown. Watch it now or hide the card. Whether the next episode starts by
itself is a setting of your user on the server.

![The Up next card](../images/series/up-next.png)

## Behaviour

The behaviour described here is checked by these test scenarios, written
in plain English (Gherkin):

- [Playing on](../../test/scenarios/player/playing_on.feature)
- [Up next](../../test/scenarios/player/up_next.feature)
- [Play on, in the real app against a Jellyfin server](../../integration_test/features/play_on.feature)

## Thanks

The screenshots show [Caminandes](https://studio.blender.org/films/), by
Pablo Vazquez and the Blender Foundation. Thank you for sharing your films
with everyone: episodes 1 and 3 are under CC BY 3.0, episode 2 under
CC BY-SA 3.0. See [credits](credits.md).
