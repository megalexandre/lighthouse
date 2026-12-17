Feature: Reading direction

  A manga is read from right to left. In the display options a book of
  pages (a comic, a PDF) can turn that way: the page lifts from its left
  edge, and the left arrow, a tap on the left edge and the bar's left
  button go to the next page. With two pages the cover is alone on the
  left, and each spread's first page is on the right. The choice is kept
  for that book only. A manga whose file says so opens that way (a
  comic's ComicInfo.xml, an EPUB's spine). An EPUB of text has no such
  choice: its lines run left to right; one of pictures, a manga made into
  an EPUB, reads as a comic.

  Background:
    Given the app is signed in

  Scenario: Left to right unless chosen otherwise
    Given the window is {800} by {600}
    When I read {'book-comic'}
    And I press {'Right'}
    Then the reader shows {'Page 2 of 5'}

  Scenario: A manga goes on to the left
    Given the window is {800} by {600}
    When I read {'book-comic'}
    And I pick the {'manga'} reading direction
    And I press {'Left'}
    Then the reader shows {'Page 2 of 5'}
    When I tap the {'left'} edge
    Then the reader shows {'Page 3 of 5'}
    When I tap the {'right'} edge
    Then the reader shows {'Page 2 of 5'}
    When I press {'Right'}
    Then the reader shows {'Page 1 of 5'}

  Scenario: A manga's page lifts from its left edge
    Given the window is {800} by {600}
    When I read {'book-comic'}
    And I pick the {'manga'} reading direction
    And I swipe the page to the {'right'}
    Then the reader shows {'Page 2 of 5'}

  Scenario: A manga's next page button is on the left
    Given the window is {800} by {600}
    When I read {'book-comic'}
    And I pick the {'manga'} reading direction
    Then the {'next'} page button is on the {'left'}
    When I tap the button {'Next page'}
    Then the reader shows {'Page 2 of 5'}

  Scenario: Two pages of a manga: the cover alone on the left, the first page on the right
    Given the window is {1600} by {1000}
    When I read {'book-comic'}
    And I pick the {'manga'} reading direction
    And I press {'Left'}
    Then the reader shows {'Pages 2–3 of 5'}
    And the spread's first page is on the {'right'}
    When I press {'Right'}
    And I press {'Right'}
    Then the reader shows {'Page 1 of 5'}

  Scenario: Kept for that book only
    Given the window is {800} by {600}
    When I read {'book-comic'}
    And I pick the {'manga'} reading direction
    And I close the book
    And I read it again
    And I press {'Left'}
    Then the reader shows {'Page 2 of 5'}
    When I read {'book-pdf'}
    And I press {'Right'}
    Then the reader shows {'Page 2 of 5'}

  Scenario: No reading direction for an EPUB of text
    When I read {'book-epub'}
    And I open the display settings
    Then I do not see {'Reading direction'}

  Scenario Outline: A manga that says so opens right to left, in <format>
    Given a manga {'book-manga'} as {<format>} read from right to left
    When I read {'book-manga'}
    And I pick the {'single'} page layout
    And I press {'Left'}
    Then the reader shows {'Page 2 of 3'}

    Examples:
      | format |
      | 'cbz'  |
      | 'epub' |
