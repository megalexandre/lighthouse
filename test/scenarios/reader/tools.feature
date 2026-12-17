Feature: Reader tools

  Over the pages float the islands: the title and the chapter, the tools,
  and the chapter ruler with the place in the book. Ctrl+F searches the
  book and Enter walks its matches; G goes to a page; T, B and A open the
  contents, bookmark the page and open the display settings; holding ?
  shows every control's key. A bookmarked page wears a ribbon.

  Background:
    Given the app is signed in
    And the reader shows one page at a time

  Scenario: Under the ruler, the chapter and the time left in it
    When I read {'book-epub'} past its cover
    Then under the ruler I see {'Chapter One · 1 min left'}
    And the reader shows {'Page 2 of 4'}

  Scenario: The ruler shows the page under the mouse before going there
    When I read {'book-epub'}
    And I point at the end of the ruler
    Then I see {'Page 4 of 4'}
    And the reader shows {'Page 1 of 4'}

  Scenario: The search lists the matches; Enter walks them, Esc ends the search
    When I read {'book-epub'}
    And I search the book for {'chapter'}
    Then I see {'6 in the book'}
    When I go to result {3}
    Then the reader shows {'Page 3 of 4'}
    And I see {'3 of 6'}
    When I press {'Enter'}
    Then I see {'4 of 6'}
    When I press {'Esc'}
    Then I do not see {'4 of 6'}
    And the book is still open

  Scenario: Upper case and accents make no difference to the search
    When I read {'book-epub'}
    And I search the book for {'THÉ ÉND'}
    Then I see {'1 in the book'}

  Scenario: A comic has no words to search
    When I read {'book-comic'}
    Then I do not see a button {'Search in the book'}

  Scenario: G goes to a page, by its number or a percentage
    When I read {'book-comic'}
    And I go to page {'4'}
    Then the reader shows {'Page 4 of 5'}
    And I see {'80%'}
    When I go to page {'0%'}
    Then the reader shows {'Page 1 of 5'}
    When I go to page {'9'}
    Then I see {'Not a page of this book'}

  Scenario: B bookmarks the page, which wears a ribbon; T opens the contents
    When I read {'book-epub'} past its cover
    And I press {'B'}
    Then I see a button {'Remove bookmark'}
    And the page wears a bookmark ribbon
    When I press {'B'}
    Then the page wears no bookmark ribbon
    When I press {'T'}
    Then I see {'Chapter Three'}

  Scenario: A opens the display settings
    When I read {'book-epub'}
    And I press {'A'}
    Then the display settings show {'100%'} for {'Font size'}

  Scenario: Holding ? shows every control's key; letting go hides them
    When I read {'book-comic'}
    And I hold {'?'}
    Then the shortcut hints are shown
    And I see {'Release ? or press Esc to hide them'}
    When I let go of {'?'}
    Then the shortcut hints are hidden
