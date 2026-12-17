# Home and browsing

## Home

The top of the page shows first what you are in the middle of (up to two:
a movie you started, a series you are watching), then what was added
lately to your libraries. Use the arrows to move between them, and the
button to play or open one: a movie plays on from where you stopped, a
series from its next episode. When the server has an item's logo, it
stands in for the title.

![The home screen](../images/browse/home.png)

The bar at the top has your libraries, search and your profile (theme
mode, Settings, Sign out). The libraries that do not fit, and your
playlists, collections and folders, are under **More**; with one of them
open, More shows its name. On a phone or a tablet, Libraries in the
navigation lists them all.

Below come rows of what you are in the middle of:

- **Continue watching:** videos you started. A card plays on from where
  you stopped, and says how much is left. A video you are watching again
  shows how far you are, not the watched check. To take a video off the
  row, use **Remove from Continue watching** in its options (below);
  **Undo** puts it back.
- **Next up:** the next episode of the series you are watching, unless it
  is already in Continue watching.
- **Continue reading:** books you started. A book read to the end leaves
  it.
- **Latest in** each library: what was added to it.

A row with nothing in it is left out. Home follows your settings on the
server (in the Jellyfin web app, Settings → Home): the order of the
libraries, the hidden ones, and the libraries left out of Latest.

![The rows on the home screen](../images/browse/home-rows.png)

## Libraries and cards

Pick a library at the top to see everything in it, as a grid. More items
load as you scroll.

- A **check** on a card means you have watched or read it. A **bar** along
  the bottom shows how far you got.
- Under a poster (movies, series, books) a name takes up to two lines.
- Under the mouse, a card opens a panel with **Play** (or **Resume**),
  **Watched** and **Details**, and what the item is about.
- A right click opens the same options; on touch, press and hold a card;
  on a TV, hold the center button or press Menu.

![The panel of a card under the mouse](../images/browse/card-popover.png)

## An item's page

Click a card to open its page: the picture and sound quality, the
overview, the cast and, at the bottom, more like it.

![The page of a movie](../images/browse/item.png)

- **Play** starts it; **Resume** goes on from where you stopped.
- The check marks it as watched, or not.
- A series lists its seasons and episodes: see [Series](series.md).

## Behaviour

The behaviour described here is checked by these test scenarios, written
in plain English (Gherkin):

- [Home](../../test/scenarios/browse/home.feature)
- [Libraries](../../test/scenarios/browse/library.feature)
- [Cards](../../test/scenarios/browse/cards.feature)
- [The Prime layout: the bar, More and the carousel](../../test/scenarios/browse/prime.feature)
- [Touch](../../test/scenarios/browse/touch.feature)
- [TV](../../test/scenarios/browse/tv.feature)
- [An item's page](../../test/scenarios/browse/item.feature)
- [Browsing, in the real app against a Jellyfin server](../../integration_test/features/browse.feature)

## Thanks

The screenshots show [Big Buck Bunny](https://peach.blender.org/), (CC) Blender
Foundation, under CC BY 3.0, and [Caminandes](https://studio.blender.org/films/),
by Pablo Vazquez and the Blender Foundation. Thank you for sharing your films
with everyone. See [credits](credits.md).
