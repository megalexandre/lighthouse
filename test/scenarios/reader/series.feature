Feature: On to the next volume

  A series is a folder of books, as the library's cards show it. The last
  page of a volume shows a card with the next one (the book after it in
  the folder, by name): its cover and name, to read it now. Turning the
  page on opens it too, in the same reader, where it was left or on its
  cover. Without a next one (the last volume, a book loose in its
  library) the card says the book has ended. A manga's reading direction
  goes on to the next volume, unless that has its own.

  Background:
    Given the app is signed in
    And the reader shows one page at a time

  Scenario: The last page offers the next volume
    When I read {'series-vol-1'}
    Then I do not see {'NEXT IN THE SERIES'}
    When I press {'End'}
    Then I see {'NEXT IN THE SERIES'}
    And I see {'Test Series Vol. 2'}
    When I stop a moment
    Then the server has {'series-vol-1'} as read
    When I tap {'Read now'}
    Then the reader shows {'Page 1 of 5'}
    And I see {'Test Series Vol. 2'}
    And I do not see {'NEXT IN THE SERIES'}

  Scenario: Turning past the last page opens the next volume, and Back leaves the series
    When I read {'series-vol-1'}
    And I press {'End'}
    And I press {'Right'}
    Then the reader shows {'Page 1 of 5'}
    And I see {'Test Series Vol. 2'}
    When I close the book
    Then I am back on the page of {'series-vol-1'}

  Scenario: A swipe on the last page opens the next volume
    When I read {'series-vol-2'}
    And I press {'End'}
    And I swipe to the next page
    Then the reader shows {'Page 1 of 5'}
    And I see {'Test Series Vol. 3'}

  Scenario: The next volume opens where it was left
    Given {'series-vol-2'} was left on page {3} at {40} percent
    When I read {'series-vol-1'}
    And I press {'End'}
    And I press {'Right'}
    Then the reader shows {'Page 3 of 5'}

  Scenario: The last volume has ended
    When I read {'series-vol-3'}
    And I press {'End'}
    Then I see {'THE END'}
    When I press {'Right'}
    Then the reader shows {'Page 5 of 5'}
    When I tap {'Close book'}
    Then I am back on the book's page

  Scenario: A book loose in its library has ended
    When I read {'book-comic'}
    And I press {'End'}
    Then I see {'THE END'}
    And I do not see {'NEXT IN THE SERIES'}

  Scenario: Hidden, the card stays hidden for that book
    When I read {'series-vol-1'}
    And I press {'End'}
    And I tap {'Hide'}
    Then I do not see {'NEXT IN THE SERIES'}
    When I press {'Left'}
    And I press {'Right'}
    Then the reader shows {'Page 5 of 5'}
    And I do not see {'NEXT IN THE SERIES'}
    When I press {'Right'}
    Then I see {'Test Series Vol. 2'}

  Scenario: Two pages: the last spread offers the next volume
    Given the window is {1600} by {1000}
    When I read {'series-vol-1'}
    And I pick the {'double'} page layout
    And I press {'End'}
    Then the reader shows {'Pages 4–5 of 5'}
    And I see {'NEXT IN THE SERIES'}
    When I press {'Right'}
    Then the reader shows {'Page 1 of 5'}

  Scenario: A manga's reading direction goes on to the next volume
    Given the window is {800} by {600}
    When I read {'series-vol-1'}
    And I pick the {'manga'} reading direction
    And I press {'End'}
    And I press {'Left'}
    Then I see {'Test Series Vol. 2'}
    When I press {'Left'}
    Then the reader shows {'Page 2 of 5'}

  Scenario: The next volume of EPUBs is laid out too
    Given the series' volumes are EPUBs
    When I read {'series-vol-1'}
    And I press {'End'}
    And I press {'Right'}
    Then I see {'Test Series Vol. 2'}
    And the reader shows {'Page 1 of 4'}

  Scenario: The next volume opens as the last one was read: in full screen
    When I read {'series-vol-1'}
    And I tap the full screen button
    And I press {'End'}
    And I press {'Right'}
    Then I see {'Test Series Vol. 2'}
    And the window is full screen
