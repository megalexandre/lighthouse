Feature: TV

  On a TV a remote drives the app: the arrows, the center and Back, and on
  some remotes play/pause, fast forward and rewind. A TV is Android, but not
  touch: no long press, no swipes, and it keeps the cards' room to lift, as
  with a mouse. Text and controls stay inside the edges a TV may hide
  (test/features/tv/tv_layout_test.dart).

  Background:
    Given the app is signed in
    And the app runs on a {'TV'}

  Scenario: The remote's Back leaves a page for the one before
    When I open the page of {'Test Movie'}
    And I press {'Back'} on the remote
    Then I see home

  Scenario: In Prime, the remote goes into More and opens a library from it
    Given the theme is {'Prime'}
    And there are {12} more libraries
    When I go home
    And I put the focus on More
    And I press {'Center'} on the remote
    Then the focus is on the first library under More
    When I press {'Center'} on the remote
    Then the first library under More is open

  Scenario: Settings offer no swipes, which are for touch
    When I go home
    And I pick {'Settings'} in the profile menu
    Then I see Settings
    And I do not see {'Swipe for brightness and volume'}

  Scenario: Home opens on the carousel's Play, which the center presses
    When I go home
    Then the focus is on {'Play'}
    When I press {'Center'} on the remote
    Then the player is open

  Scenario: Left and right at the carousel's ends turn it; the focus stays
    When I go home
    And I press {'Right'} on the remote
    Then the focus is on {'More info'}
    When I press {'Right'} on the remote
    Then the carousel shows {'HEVC Movie'}
    And the focus is on {'More info'}
    When I press {'Left'} on the remote
    And I press {'Left'} on the remote
    Then the carousel shows {'Test Movie'}
    And the focus is on {'Play'}

  Scenario: The carousel holds still while the focus is on it
    When I go home
    And I wait for the carousel to move on
    Then the carousel shows {'Test Movie'}

  Scenario: Down to a row, along it and no further, and back the same way
    When I go home
    And I press {'Down'} on the remote
    Then the focus is on {'Test Movie'}
    When I press {'Right'} on the remote
    Then the focus is on {'HEVC Movie'}
    When I press {'Right'} on the remote
    Then the focus is on {'HEVC Movie'}
    When I press {'Down'} on the remote
    Then the focus is on {'Test Show'}
    When I press {'Up'} on the remote
    Then the focus is on {'HEVC Movie'}
    When I press {'Left'} on the remote
    And I press {'Up'} on the remote
    Then the focus is on {'Play'}
    When I press {'Up'} on the remote
    Then the focus is on {'Home'}

  Scenario: A library opens on its first card; the center opens it on Play
    When I open the {'Movies'} library
    Then the focus is on {'Test Movie'}
    When I press {'Center'} on the remote
    Then I see the page of {'Test Movie'}
    And the focus is on {'Play'}

  Scenario: A season's page opens on its Play
    When I open the page of {'Season 1'}
    Then the focus is on {'Play S1:E1'}

  Scenario: Holding the center on a card opens its actions; Back returns
    When I open the {'Movies'} library
    And I hold {'Center'} on the remote
    Then the card's actions are open
    And the focus is on {'Play'}
    When I press {'Back'} on the remote
    Then the card's actions are closed
    And the focus is on {'Test Movie'}

  Scenario: The menu key opens a card's actions too
    When I open the {'Movies'} library
    And I press {'Menu'} on the remote
    Then the card's actions are open

  Scenario: Down from the search field to the results, and back up
    When I open the search for {'test'}
    Then the focus is in the search field
    When I press {'Down'} on the remote
    Then the focus is on {'Test Movie'}
    When I press {'Up'} on the remote
    Then the focus is in the search field
