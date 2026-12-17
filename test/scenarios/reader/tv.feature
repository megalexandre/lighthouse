Feature: Reading on a TV

  As on a phone, the page is the whole screen (its text inside the TV's
  overscan margin) and the bars come over it. With the focus on the page,
  the remote's left and right turn it; the center, up or down bring the
  bars with the focus on the chapter ruler, where left and right go to
  the chapter before or after. There the arrows move between the tools.
  Back closes the matches, then hides the bars, and only then leaves the
  book. The contents, the search and the display settings are reached
  with the arrows. Text cannot be selected with a remote: highlights are
  made elsewhere, and found here in the notes.

  Background:
    Given the app is signed in
    And the app runs on a {'TV'}

  Scenario: The arrows turn the pages, Back leaves the book
    When I read {'book-comic'}
    And I press {'Right'} on the remote
    Then the reader shows {'Page 2 of 5'}
    When I press {'Left'} on the remote
    Then the reader shows {'Page 1 of 5'}
    When I press {'Back'} on the remote
    Then I am back on the book's page

  Scenario: The center brings the bars, Back hides them, then leaves
    When I read {'book-epub'}
    Then the bars are hidden
    When I press {'Center'} on the remote
    Then the bars are shown
    And the focus is on the ruler
    When I press {'Back'} on the remote
    Then the bars are hidden
    And the book is still open
    When I press {'Back'} on the remote
    Then I am back on the book's page

  Scenario: On the ruler, left and right go from chapter to chapter
    When I read {'book-epub'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote
    Then the reader shows {'Page 2 of 4'}
    And under the ruler I see {'Chapter One · 1 min left'}
    When I press {'Right'} on the remote
    Then the reader shows {'Page 3 of 4'}
    When I press {'Left'} on the remote
    Then the reader shows {'Page 2 of 4'}

  Scenario: A comic's ruler goes a tenth at a time, at least a page
    When I read {'book-comic'}
    And I press {'Center'} on the remote
    And I press {'Right'} on the remote
    Then the reader shows {'Page 2 of 5'}

  Scenario: A chapter picked from the contents, with the arrows
    When I read {'book-epub'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Contents and bookmarks'}
    And I press {'Center'} on the remote
    Then I see {'Chapter Three'}
    When I press {'Down'} on the remote until the focus is on {'Chapter Three'}
    And I press {'Center'} on the remote
    Then the contents are closed
    And the reader shows {'Page 4 of 4'}
    And the bars are hidden

  Scenario: Back from the contents gives the focus back to their button
    When I read {'book-epub'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Contents and bookmarks'}
    And I press {'Center'} on the remote
    And I press {'Back'} on the remote
    Then the contents are closed
    And the focus is on {'Contents and bookmarks'}

  Scenario: The search: the center goes to the match, and walks the next ones
    When I read {'book-epub'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Search in the book'}
    And I press {'Center'} on the remote
    And I type {'chapter'} in the search
    Then I see {'6 in the book'}
    When I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then I see {'2 of 6'}
    And the bars are hidden
    And the focus is on {'Next match (Enter)'}
    When I press {'Center'} on the remote
    Then I see {'3 of 6'}
    When I press {'Back'} on the remote
    Then I do not see {'3 of 6'}
    And the book is still open

  Scenario: The display settings with the arrows, the font from a list
    When I read {'book-epub'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Display'}
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote until the focus is on {'Noto Sans'}
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote
    And I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then the type of {'book-epub'} is {'Atkinson Hyperlegible'}

  Scenario: Highlights made elsewhere are in the notes, and open their page
    When I read {'book-epub'}
    And another device highlights {'first'} {'blue'}
    And I press {'Back'} on the remote
    And I read it again
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Contents and bookmarks'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Notes'}
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote until the focus is on {'first'}
    And I press {'Center'} on the remote
    Then the contents are closed
    And the reader shows {'Page 2 of 4'}
