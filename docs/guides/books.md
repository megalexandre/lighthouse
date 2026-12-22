# Books

Lighthouse reads the books in your Jellyfin libraries, with a page that
curls as you turn it.

## Opening a book

Pick a book in your library and press **Read**.

![A book's details, with the Read button](../images/book/details.png)

With two pages side by side, the book opens on its cover, with the number
of pages and chapters and the estimated reading time.

![The cover, with Start reading and Contents](../images/book/cover.png)

## Formats

| Format | Search | Highlights and notes |
| --- | --- | --- |
| EPUB | Yes | Yes, with the Lighthouse plugin |
| PDF | Yes | No |
| CBZ (comics) | No | No |

CBR is not supported yet.

## Reading

![Two pages of a book, with the controls](../images/book/pages.png)

- **Top left:** back, the book and the current chapter.
- **Top right:** search, contents, bookmark, appearance, zoom (comics and
  PDFs), full screen and keyboard shortcuts.
- **Bottom:** the progress bar, with one segment for each chapter, the time
  left in the chapter and the page number.

Click or tap the middle of the screen to show or hide the controls.

## Turning pages

![A page curling as it turns](../images/book/page-curl.png)

| Action | Keyboard | Mouse and touch |
| --- | --- | --- |
| Next page | → · Page Down · Space | Click or tap the right edge, or drag the page |
| Previous page | ← · Page Up | Click or tap the left edge, or drag the page |
| First or last page | Home · End | The progress bar |
| Go to a page or a percentage | G | |

### Manga: right to left

For a comic or a PDF, the appearance panel (**A**) has a **Reading
direction**: **Western** (left to right) or **Manga** (right to left). In a
manga the page lifts from its left edge, and ← (or the left edge, or the
bar's left button) goes to the next page. The progress bar starts on the
right, and with two pages the cover is alone on the left. Each book keeps
its own choice on this device. A CBZ whose `ComicInfo.xml` says
`<Manga>YesAndRightToLeft</Manga>` opens as a manga by itself.

### Zoom

A comic's or a PDF's page zooms in, to read a manga's small balloons:

| Action | Keyboard | Mouse and touch |
| --- | --- | --- |
| Zoom in or out | + · - | Ctrl and the wheel (or two fingers on a touchpad), a pinch, or the zoom button |
| In on a spot, or back to the whole page | 0 (whole page) | Double click or double tap the middle |
| Move the zoomed page | Arrows | Drag it, or the wheel |

Zoomed in, a drag moves the page instead of turning it (the mouse shows
an open hand over it, closed while it drags). ← and → turn it
once the page's edge shows, and so do the screen's edges and Page Down;
the next page shows whole. Esc, or Back, goes back to the whole page
before it leaves the book. With a TV's remote, the zoom button is in the
top bar; the arrows then move the page. An EPUB does not zoom: its
**Appearance** sets the size of its type.

### The next volume

A series is a folder of books, as the library shows it. On the last page
of a volume, a card in the bottom right shows the next one, the book after
it in the folder, with its cover: **Read now** opens it, and so does
turning the page once more. The next volume opens where you left it, or on
its cover, in the same reader: full screen stays on, and Back goes where it
would have from the first volume. A manga's reading direction carries over
to the next volume, unless that volume has its own. After the last volume,
or for a book on its own in the library, the card says the book has ended.
**Hide** puts the card away for that book.

## Contents and bookmarks

Press **T** to see the chapters and jump to one.

![The contents, with chapters and page numbers](../images/book/contents.png)

Press **B** to bookmark the current page. A ribbon shows on it, and the
bookmark is listed beside the contents.

![A bookmarked page, with its ribbon](../images/book/bookmark.png)

## Search

Press **Ctrl+F** or **/**. Results are grouped by chapter, and accents and
capital letters are ignored.

![Search results for "rabbit"](../images/book/search.png)

Pick a result to go to its page. The matches are marked on the page and on
the progress bar, and the arrows at the top move between them.

![Matches marked on the page and on the progress bar](../images/book/search-matches.png)

## Highlights and notes

For EPUB books, when the server has the Lighthouse plugin. Select some text
(on touch, press and hold) to highlight it in yellow, red or blue, write a
note, record a voice note, copy it or share it as an image.

![The menu over a selected word](../images/book/highlight-menu.png)

![A word highlighted in yellow](../images/book/highlight.png)

Your highlights are listed in the **Notes** tab, beside the contents.

![The Notes tab](../images/book/notes.png)

Without the plugin, selected text can only be copied or shared.

### Sharing a passage

**Share…**, in the same menu, makes a quote card of the passage: an image
with the quote, the book's title and authors and, if you like, your note on
it. Pick a square (1080 × 1080, for a feed) or a story (1080 × 1920), and a
look: **Paper** (sepia), **Night**, **Highlighter** (the passage marked as on
the page) or **Cover** (the book cover's colour, with the cover in the
corner).

![A quote card, on Paper, with a note](../images/book/quote-card.png)

On Android, **Share** opens the system's share sheet, to send the image to
any app. On Linux, **Save image** puts it in your pictures folder, under
`Lighthouse`; **Open folder** shows it there. In the browser, **Share** uses
the browser's own sharing where it can send files, and downloads the image
where it cannot. **Copy text** copies the quote with its book. TVs don't
offer it.

## Appearance

Press **A** to choose the theme, one or two pages, for a comic or a PDF
the reading direction, and for EPUB the font, size, line height, letter
spacing and alignment.

![The appearance panel](../images/book/display.png)

| Sepia | Dark |
| --- | --- |
| ![The sepia theme](../images/book/theme-sepia.png) | ![The dark theme](../images/book/theme-dark.png) |

Press **F** for full screen.

## Keyboard shortcuts

Hold **?** to see each shortcut next to its button.

![The shortcuts shown over the reader](../images/book/shortcuts.png)

## Sync and offline

- Your reading position is saved on the server, so other Jellyfin clients
  see the same progress.
- A book is downloaded the first time you open it and kept on the device.
  Progress made while the server is unreachable is sent later.
- Bookmarks are kept on the device. With the Lighthouse plugin, bookmarks
  and highlights are also shared between your devices.
- Voice notes stay on the device where they were recorded.

How the reader screen is built is in
[reader overlays](reader-overlays.md).

## Behaviour

The behaviour described here is checked by these test scenarios, written
in plain English (Gherkin):

- [Reading](../../test/scenarios/reader/reading.feature)
- [EPUB](../../test/scenarios/reader/epub.feature)
- [Page layout](../../test/scenarios/reader/layout.feature)
- [Reader tools](../../test/scenarios/reader/tools.feature)
- [Highlights and notes](../../test/scenarios/reader/highlights.feature)
- [Full screen with a mouse](../../test/scenarios/reader/full_screen.feature)
- [Reading while the server is away](../../test/scenarios/reader/reading_offline.feature)
- [Reading on a phone](../../test/scenarios/reader/phone.feature)
- [Zooming in on a page](../../test/scenarios/reader/zoom.feature)
- [Reading, in the real app against a Jellyfin server](../../integration_test/features/reading.feature)

## Thanks

The screenshots show *Alice's Adventures in Wonderland*, by Lewis Carroll,
with John Tenniel's illustrations, in the edition of the
[Public Domain Library](https://publicdomainlibrary.org/en/books/alice-s-adventures-in-wonderland).
Thank you for making such a beautiful edition free for everyone. See
[credits](credits.md).
