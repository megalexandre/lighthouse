# The reader screen and its overlays

The book reader (`lib/features/reader/presentation/`) is one screen made of
layers: the desk, the pages on it, and what floats over them. This guide
shows each layer, when it appears, what dismisses it, and how it adapts to
touch. The approved prototype is the reference for the look:
<https://claude.ai/artifact/FjQaMsCbToNgoxzUphWLoY>.

The look comes from the Lanterna tokens (`docs/THEMES.md`): the controls
are dark islands (`osd-*` colours), like the video player's, whatever the
reading theme. Only the paper and the desk follow the theme (light,
sepia, dark).

| File | What it holds |
| --- | --- |
| `reader_screen.dart` | the screen: layers, keys, gestures, the ribbon |
| `reader_chrome.dart` | the islands, the chapter ruler and its preview, `KeyCap` |
| `reader_overlays.dart` | the cover card, the shortcut hints, the match navigator, Go to page |
| `search_palette.dart` | the search |
| `../application/chapters.dart` | the book cut into chapters, reading time |
| `../data/search.dart` | folding (case, accents), matches, snippets |

## The whole screen

Two pages side by side (layout "Automatic" in a wide window, or "Two
pages"). With one page, the same layers sit around a single sheet.

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ (← Dom Casmurro    )                              ( S  T  B  A  F │ ? )  ①   │
│ (  II · Do livro   )                                                         │
│           ┌─────────────────────────┬─────────────────────────┐              │
│           │                         │                    ▐█▌  │ ④            │
│           │   CHAPTER I             │  No dia seguinte    ▀    │              │
│  ◀ back   │   Do título             │  entrou a dizer de mim   │  next ▶      │
│  zone     │                         │  nomes feios...          │  zone        │
│  (25 %)   │   Uma noite destas,     │                          │  (25 %)      │
│           │   vindo da cidade...  ③ │                          │              │
│           │                         │                          │              │
│           └─────────────────────────┴─────────────────────────┘  ②          │
│                                                                              │
│                ( ‹  ▬▬▬▬▬▬ ▬▬ ▬▬▬▬ ▬▬ ▬▬▬ ▬▬▬▬ ▬▬ ▬▬▬▬▬  › )  ⑤             │
│                (  II · Do livro · 3 min left   Pages 4–5 of 248 · 2% )       │
└──────────────────────────────────────────────────────────────────────────────┘

 ① top islands      ② desk and sheets     ③ marks drawn with the page
 ④ bookmark ribbon  ⑤ chapter ruler
 S search · T contents · B bookmark · A display · + zoom · F full screen · ? shortcuts
```

A tap in the middle half shows or hides the islands; a tap in either
outer quarter (`ReaderScreen.edge`, 25 %) turns the page. The page keeps
clear of the islands with a mouse (`ReaderScreen.margin`); on touch, and
in full screen, the page fills the screen and the islands come over it.

## The layers, bottom to top

```
  top    ┌──────────────────────────────────────┐
         │ 11 dialogs: note, voice note,        │  modal, dim the screen
         │    go to page                        │
         │ 10 search palette                    │  modal, dims the screen
         │  9 contents drawer · display sheet   │  modal, from the side / bottom
         │  8 selection and highlight menu      │  next to the selected text
         │  7 "Back to page N" chip             │  after following a link
         │  6 end card: the next volume         │  on the last page
         │  5 match navigator                   │  after a search
         │  4 islands: title, tools, ruler      │  the chrome
         │  3 shortcut hints                    │  while ? is held
         │  2 marks drawn with the page         │  turn with the sheet
         │  1 desk, sheets, cover card          │  always
 bottom  └──────────────────────────────────────┘
```

Layers 1 to 8 are children of one `Stack` in `ReaderScreen`; 9 to 11 are
Flutter routes (`Scaffold.drawer`, `showModalBottomSheet`,
`showGeneralDialog`, `showDialog`), so the system back gesture and Esc
close them first. The hints sit under the islands: their scrim dims the
pages, not the controls whose keys they show.

### 1 · Desk, sheets and the cover card

```
┌──────────────────────────────────────────────────────────────┐
│ desk                                                         │
│                                                              │
│     MACHADO DE ASSIS        ┌───────────────────┐            │
│     Dom Casmurro            │                   │            │
│     248 pages · 148         │    cover, alone   │            │
│     chapters · about 6 h    │    on the right   │            │
│     of reading              │    (page 1)       │            │
│     [Start reading] [Contents]                  │            │
│     or → to turn the page   │                   │            │
│                             └───────────────────┘            │
└──────────────────────────────────────────────────────────────┘
```

- The sheets are drawn by `PageCurlView`: a page curls under the finger or
  the mouse, with the shader in `shaders/page_curl.frag`.
- With two pages, the cover sits alone on the right (`spreads.dart`), as
  in a printed book. A manga (right to left, chosen per book in
  `reading_direction.dart`, or by its `ComicInfo.xml`) is the same view in
  a mirror (`PageCurlView.rightToLeft`), each page and picture mirrored
  back: its cover is alone on the left. Overlays placed through the pages'
  `RenderBox`es (`globalToLocal`) follow the mirror without knowing it. An EPUB's cover is its first page: the image its
  manifest names (`properties="cover-image"`, or EPUB 2's
  `<meta name="cover">`) when the book does not open on it already. The
  cover page is often an SVG wrapper
  (`<svg><image xlink:href="cover.jpg"/></svg>`); the parser reads that
  attribute through its namespaced name, because the HTML parser keys it
  as an `AttributeName`, not a string.
- **Cover card** (`CoverCard`): only on the cover spread with two pages.
  It sits on the desk where the left page would be: the authors (people
  of type Author), the title, the pages, the chapters, the reading time
  (an EPUB's characters at 1200 a minute, `chapters.dart`) and two
  buttons. "Start reading" turns the page; "Contents" opens the drawer.
  The "or → to turn the page" line is left out on touch. With one page
  there is no card: the cover fills the sheet.

### 2 · Marks drawn with the page

What belongs to the text is painted into the page image, so it turns with
the sheet and is never out of place during a curl:

- highlights in yellow, red or blue (`PageMark`);
- the voice-note button at the end of a highlight (`PageMark.badge`);
- an EPUB's search matches, while the match navigator (5) is open: the
  one shown stronger. A PDF's matches are not marked on the page (PDFium
  lays out its text, not the reader), only on the ruler;
- the **bookmark ribbon**, hanging from the top edge of a bookmarked page
  near its outer corner (on the left of a left page), in `accent-2`.

### 3 · Shortcut hints

Holding `?` (or pressing the keyboard button in the tools island) shows
each control's key next to it, and the two edge zones with their keys.
Releasing `?` (the same physical key, so letting go of Shift first does
not leave them on), Esc, a click on the pages or the button again hides
them.

```
┌──────────────────────────────────────────────────────────────────────┐
│ (← Dom Casmurro)                         ( S   T   B   A   F │ ? )   │
│  [Esc]       ( Release ? or press Esc )   [/] [T] [B] [A] [F]  [?]   │
│ ┌╌╌╌╌╌╌╌╌╌╌╌┐                                     ┌╌╌╌╌╌╌╌╌╌╌╌┐      │
│ ┆   [←]     ┆                                     ┆    [→]    ┆      │
│ ┆  [PgUp]   ┆         pages, dimmed               ┆   [PgDn]  ┆      │
│ ┆  [Home]   ┆                                     ┆  [Space]  ┆      │
│ ┆   back    ┆                                     ┆   [End]   ┆      │
│ ┆           ┆                                     ┆   next    ┆      │
│ └╌╌╌╌╌╌╌╌╌╌╌┘                                     └╌╌╌╌╌╌╌╌╌╌╌┘      │
│                [←]             [G]                  [→]              │
│             ( ‹  ▬▬▬▬▬ ▬▬ ▬▬▬▬ ▬▬ ▬▬▬ ▬▬▬▬▬  › )                     │
└──────────────────────────────────────────────────────────────────────┘
```

The search button's hint is `/`, which is as narrow as the button (Ctrl+F
works too). There are no hints and no keyboard button on touch screens.

### 4 · The islands (chrome)

`ReaderChrome`. Three floating, rounded, dark islands over the desk:

```
(← Title          )                            ( S  T  B  A  F │ ? )
(  Chapter title  )

                ( ‹  ▬▬▬▬▬ ▬▬ ▬▬▬▬ ▬▬ ▬▬▬ ▬▬▬▬▬  › )
                (  II · 3 min left    Page 4 of 248 · 2% )
```

- **Title island** (top left): back to the book's page, the book's title,
  and the current chapter under it in a muted colour.
- **Tools island** (top right): search (not for comics), contents (with
  the bookmarks and notes tabs), bookmark (filled in `accent-2` when the
  page is marked), display, zoom (a comic or a PDF: in on the middle of
  the page, or back to the whole page), full screen and, after a divider,
  the keyboard button for the hints.
- **Chapter ruler** (bottom centre, at most 760 px wide): ‹ and › turn
  the page; between them, one segment per top-level chapter of the
  contents, as wide as the chapter is long. What is read is filled; the
  current chapter is thicker. Ticks above it mark the search's matches,
  ticks below it the bookmarks. Below the ruler: the chapter and the time
  left in it on the left (pages left for a PDF with an outline; nothing
  for a comic); "Page x of y" (or "Pages a–b of y") and the percentage on
  the right. A book without contents is one plain segment.
- **Ruler preview**: hovering or dragging on the ruler shows a small card
  above that point: a picture of the page (drawn after the pointer rests
  60 ms, kept for the next pass), the chapter and the page number. A tap
  goes there; so does letting go of a drag.

```
                 ┌──────────────┐
                 │ ┌──────────┐ │
                 │ │ ▀▀▀▀     │ │  picture of the page
                 │ │ ──────── │ │
                 │ │ ──────── │ │
                 │ └──────────┘ │
                 │ O agregado   │
                 │ Page 12 of 248│
                 └──────────────┘
     ( ‹  ▬▬▬▬▬ ▬▬ ▬▬▬▬ ▬▬│▬▬ ▬▬▬▬▬  › )
```

The islands are shown when the book opens with a mouse, and a tap in the
middle hides or shows them. In **full screen with a mouse** they go with
the page as it fills the screen; moving the mouse (or a tap in the middle)
brings them back, and they fade out again (400 ms) once the mouse rests
for 3 s, except while the pointer is over one of them, the ruler is
dragged, the hints are shown, or a menu or dialog is open. They fade in
in 200 ms; with the system's "reduce animations" they appear and go at
once.

In a window narrower than 640 px, and on touch, the title and the tools
are one island across the width, and the ruler spans the width too.

### 5 · Match navigator

After a search result is chosen, a small island at the top centre walks
through the matches, round the book; the matches are marked on the pages
(2, EPUB) and as ticks on the ruler.

```
                ( ⌕ “Engenho Novo”  1 of 9   ˄  ˅   ✕ )
```

Enter or F3 goes to the next match, Shift+Enter or Shift+F3 to the
previous one; Esc or ✕ ends the search and clears the marks. A tap on the
query opens the search again with it.

### 6 · End card

On the last page (with two pages, the last spread), bottom right above the
ruler (`EndCard`, drawn as the player's Up next card): "NEXT IN THE
SERIES", the next volume's cover and name, **Read now** and **Hide**. The
series is the book's folder, as the library's cards show it; the next
volume is the book after it there, by name. Without one (the last volume,
a book loose in its library), "THE END", the book's name, **Close book**
and **Hide**. Turning the page on (any key, tap, drag or wheel that would
turn a page) opens the next volume too, in the same screen: the window
stays as it was, and Back goes where it would have from the first volume.
Hidden, the card stays hidden for that book.

```
                                  ┌───────────────────────────────┐
                                  │ ┌────┐ NEXT IN THE SERIES      │
                                  │ │    │ Jujutsu Kaisen Vol. 01  │
                                  │ └────┘                         │
                                  │ [ 📖 Read now        ]  Hide   │
                                  └───────────────────────────────┘
  ┌───────────────────── ruler ──────────────────────────────────┐
```

### 7 · "Back to page N"

After following an internal link (EPUB), a chip above the ruler takes the
reader back to where the link was. It goes when tapped, or when that page
is reached again; another link followed takes its place.

### 8 · Selection and highlight menu

`HighlightMenu`, placed above the selected text (below it when there is
no room): highlight colours, note, voice note, copy and, on an existing
highlight, remove. Esc closes it; Ctrl+C copies.

### 9 · Contents drawer and display sheet

- **Contents** (`ContentsDrawer`, key `T`): from the left, with three
  tabs: contents, bookmarks, notes (highlights and voice notes).
- **Display** (`DisplaySheet`, key `A`): from the bottom, over a
  transparent barrier so each choice shows on the page at once: theme,
  layout, font, size, line height, letter spacing, alignment.

Both look like the video player's episode panel: an `OsdPanel`
(`lib/widgets/osd_panel.dart`), dark blurred glass inset from the
window's edges, its controls in the `osd-*` colours whatever the app's
mode. The drawer and the sheet only slide it in, both transparent. In
the contents, the chapter being read is framed like the wheel's slot.

### 10 · Search palette

`Ctrl+F`, `/` or the search button. A panel at the top centre over the
dimmed desk:

```
        ┌────────────────────────────────────────────────────┐
        │ ⌕  Engenho Novo                       9 in the book │
        ├────────────────────────────────────────────────────┤
        │ CHAPTER I · DO TÍTULO                            2 │
        │ ▌…da cidade para o Engenho Novo, encontrei…  p. 4  │  ← chosen
        │  …essa caverna do Engenho Novo, e vai lá…    p. 5  │
        │ CHAPTER II · DO LIVRO                            1 │
        │  …reproduzir no Engenho Novo a casa em que…  p. 6  │
        ├────────────────────────────────────────────────────┤
        │ [↑ ↓] choose   [Enter] go to the page   [Esc] close │
        └────────────────────────────────────────────────────┘
```

- It searches 250 ms after the reader stops typing, on the UI thread (an
  EPUB's text is already in memory; a PDF's is read page by page through
  PDFium and kept). Case and Latin accents are ignored ("acao" finds
  "ação"): the text is folded one character for one, so a place in the
  folded text is the same place in the book.
- At most 500 matches ("500+ in the book"). Results are grouped under
  the chapter each is in, with words around the match (cut at a space)
  and its page. Choosing one goes to its page and opens the match
  navigator (5). Opened while the navigator is, it starts from its
  query, selected.
- EPUB and PDF. Comics have no text: the search button is hidden for
  them, and the keys do nothing.

### 11 · Dialogs

Modal, centred, over a dimmed screen: the highlight's note, recording a
voice note, and **Go to page** (key `G`): a field that takes a page
number, or a percentage (`50%`); anything else says it is not a page of
the book.

## Keys

| Key | What it does |
| --- | --- |
| → · PgDn · Space | next page |
| ← · PgUp | previous page |
| Home · End | first page · last page |
| G | go to page |
| Ctrl+F · / | search |
| Enter · F3 (Shift: back) | next match, while the match navigator is open |
| T | contents, bookmarks and notes |
| B | bookmark this page, or remove the bookmark |
| A | display |
| + · - · 0 | zoom in · out · back to the whole page (a comic, a PDF) |
| arrows, zoomed in | move the page; ← → at its edge turn it |
| F · F11 | full screen |
| ? (hold) | shortcut hints |
| Ctrl+C | copy the selected text |
| Esc | close the top overlay (hints, search, selection); then the zoom, then leave full screen, then the book |
| Backspace | leave the book |

## On touch (Android)

The same layers, adapted to the input:

- The book opens full screen, without the islands; a tap in the middle
  brings them and the system's bars together. The full-screen button
  hides both again.
- The title and the tools are one island across the top, and the ruler
  spans the bottom.
- The ruler preview follows the finger while dragging the ruler.
- The search palette fills the screen, with a back arrow.
- No shortcut hints and no keyboard button.
- A long press selects text; dragging turns the page. On a comic or a
  PDF, a pinch or a double tap in the middle zooms in; zoomed in, a drag
  moves the page, and Back goes back to the whole page.
