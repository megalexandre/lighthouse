Feature: Cards

  A card shows on its picture whether the item was watched, or how far it
  got. Under the mouse a Lanterna card lifts and shows a play button, which
  plays at once; a Prime card opens, after a moment, a panel with the
  whole item, whose main button plays it, or plays a series from its next
  episode (the first, when not started). Reduced motion keeps cards still.
  A series of books (a folder of them, a manga's volumes) shows its first
  two covers stacked, the series mark, and how many books it holds.

  Background:
    Given the app is signed in

  Scenario: A watched item shows a check; a started one, how far it got
    Given {'Test Movie'} was watched
    And {'HEVC Movie'} is {30} percent watched
    When I open the {'Movies'} library
    Then the card of {'Test Movie'} shows a check
    And the card of {'HEVC Movie'} shows how far it got

  Scenario: Under the mouse a card lifts and shows Play, which plays at once
    When I open the {'Movies'} library
    Then the card of {'Test Movie'} has no play button
    When I rest the mouse on {'Test Movie'}
    Then the card of {'Test Movie'} is lifted
    And after a moment no panel opens
    When I tap the play button of {'Test Movie'}
    Then the player is open

  Scenario: With reduced motion the card does not grow
    Given animations are reduced
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    Then the card of {'Test Movie'} has a play button
    And the card of {'Test Movie'} is not lifted

  Scenario: A series has no play button; it opens
    When I open the {'Shows'} library
    And I rest the mouse on {'Test Show'}
    Then the card of {'Test Show'} has no play button
    When I open {'Test Show'}
    Then I see the page of {'Test Show'}

  Scenario: In Prime, a card under the mouse opens a panel after a moment
    Given the theme is {'Prime'}
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    Then after half a moment no panel is open
    And after a moment the panel opens
    And the panel shows {'A movie made for tests.'}
    And the card of {'Test Movie'} is not lifted
    When I move the mouse away
    Then the panel is closed

  Scenario: In Prime, the panel marks watched, opens the page, and plays
    Given the theme is {'Prime'}
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    And I tap {'watched'} in the panel
    Then the server is told {'Test Movie'} was watched
    When I tap {'details'} in the panel
    Then I see the page of {'Test Movie'}
    And the panel is closed
    When I go back
    And I move the mouse away
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    And I tap {'play'} in the panel
    Then the player is open

  Scenario Outline: In Prime, the panel's <part> opens the item's page
    Given the theme is {'Prime'}
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    And I tap {<part>} in the panel
    Then I see the page of {'Test Movie'}

    Examples:
      | part      |
      | 'picture' |
      | 'title'   |
      | 'details' |

  Scenario: In Prime, a series not started yet: its panel plays its first episode
    Given the theme is {'Prime'}
    And {'Test Show'} has {2} seasons
    When I open the {'Shows'} library
    And I rest the mouse on {'Test Show'}
    And after a moment the panel opens
    Then the panel shows {'2 seasons'}
    And the panel shows {'Play S1:E1'}
    When I tap {'play'} in the panel
    Then {'Episode 1'} is playing from {0} seconds

  Scenario: In Prime, a series watched to the end: its panel opens its episodes
    Given the theme is {'Prime'}
    And {'Test Show'} was watched to the end
    When I open the {'Shows'} library
    And I rest the mouse on {'Test Show'}
    And after a moment the panel opens
    Then the panel shows {'Episodes'}
    When I tap {'play'} in the panel
    Then I see the page of {'Test Show'}

  Scenario: In Prime, a started series' panel plays on its next episode
    Given the theme is {'Prime'}
    And {'Test Show'} was started, with {'Episode 2'} next
    When I open the {'Shows'} library
    And I rest the mouse on {'Test Show'}
    And after a moment the panel opens
    Then the panel shows {'Play S1:E2'}
    When I tap {'play'} in the panel
    Then {'Episode 2'} is playing from {0} seconds

  Scenario: In Prime, an episode's panel names its series
    Given the theme is {'Prime'}
    And {'Episode 2'} is next up
    When I go home
    And I scroll to the {'Next up'} row
    And I rest the mouse on {'Episode 2'}
    And after a moment the panel opens
    Then the panel shows {'Test Show · S1:E2'}

  Scenario: In Prime, a watched movie can be marked unwatched from its panel
    Given the theme is {'Prime'}
    And {'Test Movie'} was watched
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    Then I see a button {'Mark as unwatched'}
    When I tap {'watched'} in the panel
    Then the server is told {'Test Movie'} was not watched

  Scenario: In Prime, marking watched when the server cannot save it says so
    Given the theme is {'Prime'}
    And the server cannot save what was watched or read
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    And I tap {'watched'} in the panel
    Then I see a message {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}

  Scenario: In Prime, the panel of a card in Continue watching takes it off
    Given the theme is {'Prime'}
    And {'Test Movie'} was left at {30} seconds
    When I go home
    And I rest the mouse on {'Test Movie'} in the {'Continue watching'} row
    And after a moment the panel opens
    And I tap {'remove'} in the panel
    Then the server is told to forget where {'Test Movie'} was left
    And there is no {'Continue watching'} row
    When I tap Undo
    Then I see {'Test Movie'} in the {'Continue watching'} row

  Scenario: In Prime, a started movie's panel shows how much is watched
    Given the theme is {'Prime'}
    And {'Test Movie'} is {40} percent watched
    When I open the {'Movies'} library
    And I rest the mouse on {'Test Movie'}
    And after a moment the panel opens
    Then the panel shows how much is watched

  Scenario: In Prime, a book's panel reads it
    Given the theme is {'Prime'}
    When I open the {'Books'} library
    And I rest the mouse on {'Test Comic'}
    And after a moment the panel opens
    Then the panel shows {'Read'}
    When I tap {'play'} in the panel
    Then the reader is open

  Scenario: In Prime, a started book's panel goes on reading
    Given the theme is {'Prime'}
    And {'Test Comic'} was left on page {3}
    When I open the {'Books'} library
    And I rest the mouse on {'Test Comic'}
    And after a moment the panel opens
    Then the panel shows {'Continue reading'}

  Scenario: A series of books shows its covers stacked, and how many
    When I open the {'Books'} library
    Then {'Test Series'} is a series of {3} books
    And {'Test Comic'} is not a series
    When I open {'Test Series'}
    Then I see {'Test Series Vol. 1'}
    And I see {'Test Series Vol. 3'}
