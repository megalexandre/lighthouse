Feature: Full screen with a mouse

  The same as on a phone: in full screen the page is the whole screen, and
  the bars come over it. A page much narrower than a wide screen (a comic's,
  a PDF's, an EPUB's) keeps its shape, on the desk: the sheet would turn
  from the edge of the screen, far from the page. F11 or F, or the button in the top bar, go in and
  out; Esc leaves full screen before it leaves the book. Going in hides the
  bars; a click in the middle brings them back over the page. Leaving the
  book leaves full screen too. Every format follows the same rule: a page
  of its own shape (a comic's, a PDF's, an EPUB's picture of a page) as
  wide as the screen, such as a double page, is the whole screen. Scans are
  seldom cut alike: the sheet has the book's shape for a single page (the
  median of its single pages) or for a double page, worked out before the
  book shows, and stays still while pages a few pixels apart turn in it.
  Each fills it, a hair of its margin trimmed, so none sits higher or lower
  than the one before.

  Background:
    Given the app is signed in
    And the window is {1000} by {1200}

  Scenario: F11 makes the page the whole screen
    When I read {'book-epub'}
    And I press {'F11'}
    Then the window is full screen
    And the bars are hidden
    And the page fills the screen
    And the lines of {'book-epub'} are at most {640} wide
    When I press {'F11'}
    Then the window is not full screen
    And the bars are shown

  Scenario: Esc leaves full screen, then the book
    When I read {'book-comic'}
    And I press {'F'}
    Then the window is full screen
    When I press {'Esc'}
    Then the window is not full screen
    And the book is still open
    When I press {'Esc'}
    Then I am back on the book's page

  Scenario: The button goes full screen, a click brings the bars back
    When I read {'book-comic'}
    And I tap the full screen button
    Then the window is full screen
    And the bars are hidden
    And the page fills the screen
    When I tap the middle
    Then the bars are shown
    And the window is full screen
    When I tap the full screen button
    Then the window is not full screen

  Scenario: Full screen left outside the app brings the bars back
    When I read {'book-comic'}
    And I tap the full screen button
    Then the bars are hidden
    When the window leaves full screen by itself
    Then the bars are shown
    When I tap the full screen button
    Then the window is full screen
    And the bars are hidden

  Scenario: Leaving the book leaves full screen
    When I read {'book-epub'}
    And I press {'F'}
    And I tap the middle
    And I close the book
    Then the window is not full screen

  Scenario: On a wide screen a comic's page keeps its shape
    Given the window is {1600} by {900}
    When I read {'book-comic'}
    And I pick the {'single'} page layout
    And I press {'F'}
    Then the window is full screen
    And the page has the shape of its picture

  Scenario: On a wide screen an EPUB's page keeps a book's shape
    Given the window is {1600} by {900}
    When I read {'book-epub'}
    And I pick the {'single'} page layout
    And I press {'F11'}
    Then the window is full screen
    And the page has a book's shape

  Scenario Outline: On a wide screen a double page is the whole screen, in <format>
    Given the window is {1600} by {900}
    And a manga {'book-manga'} as {<format>} with a page, then a double page
    When I read {'book-manga'}
    And I pick the {'single'} page layout
    And I press {'F'}
    Then the window is full screen
    And the page is on the desk, {200} by {300}
    When I turn the page with the right arrow key
    Then the page fills the screen

    Examples:
      | format |
      | 'cbz'  |
      | 'epub' |

  Scenario Outline: Pages cut a little apart turn in the same sheet, in <format>
    Given the window is {1600} by {900}
    And a manga {'book-manga'} as {<format>} cut a little apart, then a double page
    When I read {'book-manga'}
    And I pick the {'single'} page layout
    And I press {'F'}
    Then the page is on the desk, {200} by {300}
    And the picture covers the page, cut {200} by {300}
    When I turn the page with the right arrow key
    Then the page is on the desk, {200} by {300}
    And the picture covers the page, cut {190} by {300}
    When I turn the page with the right arrow key
    Then the page is on the desk, {200} by {300}
    And the picture covers the page, cut {210} by {300}
    When I turn the page with the right arrow key
    And I turn the page with the right arrow key
    Then the page fills the screen

    Examples:
      | format |
      | 'cbz'  |
      | 'epub' |
