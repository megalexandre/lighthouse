# Home and browsing

## Home

The top of the page shows what was added lately to your libraries. Use the
arrows to move between them, and the button to play or open one.

![The home screen](../images/browse/home.png)

The bar at the top has your libraries, search and your profile (theme
mode, Settings, Sign out).

Below come rows of what you are in the middle of:

- **Continue watching:** videos you started. A card plays on from where
  you stopped.
- **Next up:** the next episode of the series you are watching.
- **Continue reading:** books you started.
- **Latest in** each library: what was added to it.

A row with nothing in it is left out.

![The rows on the home screen](../images/browse/home-rows.png)

## Libraries and cards

Pick a library at the top to see everything in it, as a grid. More items
load as you scroll.

- A **check** on a card means you have watched or read it. A **bar** along
  the bottom shows how far you got.
- Under the mouse, a card opens a panel with **Play** (or **Resume**),
  **Watched** and **Details**, and what the item is about.
- On touch, press and hold a card for the same options.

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
- [An item's page](../../test/scenarios/browse/item.feature)
- [Browsing, in the real app against a Jellyfin server](../../integration_test/features/browse.feature)

## Thanks

The screenshots show [Big Buck Bunny](https://peach.blender.org/), (CC) Blender
Foundation, under CC BY 3.0, and [Caminandes](https://studio.blender.org/films/),
by Pablo Vazquez and the Blender Foundation. Thank you for sharing your films
with everyone. See [credits](credits.md).
