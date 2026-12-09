# Books

Lighthouse reads the books in your Jellyfin libraries, with a page that
curls as you turn it.

![The reader with two pages side by side](../images/book/book-alice-adventures-in-wondrland.png)

## Formats

| Format | Search | Highlights and notes |
| --- | --- | --- |
| EPUB | Yes | Yes |
| PDF | Yes | No |
| CBZ (comics) | No | No |

CBR is not supported yet.

## Turning pages

| Action | Keyboard | Mouse and touch |
| --- | --- | --- |
| Next page | → · Page Down · Space | Click or tap the right edge, or drag the page |
| Previous page | ← · Page Up | Click or tap the left edge, or drag the page |
| First or last page | Home · End | The bar at the bottom |
| Go to a page or a percentage | G | |

Click or tap the middle of the screen to show or hide the controls.

## Finding your way

- **Progress bar:** one segment for each chapter. Hover or drag on it to
  preview a page.
- **Contents** (T): chapters, bookmarks and notes.
- **Bookmarks** (B): mark the current page. A ribbon shows on it.
- **Search** (Ctrl+F or /): results are grouped by chapter. Accents and
  capital letters are ignored.

## Highlights and notes (EPUB)

Select some text (on touch, press and hold) to highlight it in yellow, red
or blue, write a note, record a voice note or copy it.

## Appearance

Press A to choose:

- the theme: light, sepia or dark;
- one page, two pages or automatic;
- for EPUB: font, size, line height, letter spacing and alignment.

Press F for full screen. Hold ? to see the keyboard shortcuts.

## Sync and offline

- Your reading position is saved on the server, so other Jellyfin clients
  see the same progress.
- A book is downloaded the first time you open it and kept on the device.
  Progress made while the server is unreachable is sent later.
- Bookmarks and highlights are kept on the device. With the Lighthouse
  plugin on the server, they are also shared between your devices.
- Voice notes stay on the device where they were recorded.

How the reader screen is built is in
[reader overlays](reader-overlays.md).
