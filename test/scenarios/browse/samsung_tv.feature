Feature: Samsung TV

  On a Samsung TV the app is the web build inside a Tizen app, and a TV as
  an Android one is (tv.feature): the same remote, the same focus. Its keys
  come through the TV's browser, under the names web/tizen.js gives them,
  and Back is one of them, not Android's route pop. It leaves the page, and
  on the first screen, with nothing to leave, it closes the app.

  Background:
    Given the app is signed in
    And the app runs on a {'Samsung TV'}

  Scenario: The remote's Back leaves a page for the one before
    When I open the page of {'Test Movie'}
    And I press {'Back'} on the remote
    Then I see home
    And the app is still open

  Scenario: Back on home closes the app
    When I go home
    And I press {'Back'} on the remote
    Then the TV closes the app

  Scenario: Back leaves Settings
    When I go home
    And I pick {'Settings'} in the profile menu
    And I press {'Back'} on the remote
    Then I see home
    And the app is still open

  Scenario: Home opens on the carousel's Play, which the center presses
    When I go home
    Then the focus is on {'Play'}
    When I press {'Center'} on the remote
    Then the player is open

  Scenario: The arrows move the focus, not the page
    When I go home
    And I press {'Down'} on the remote
    Then the focus is on {'Test Movie'}
    When I press {'Right'} on the remote
    Then the focus is on {'HEVC Movie'}
    When I press {'Left'} on the remote
    And I press {'Up'} on the remote
    Then the focus is on {'Play'}

  Scenario: A library opens on its first card; the center opens it
    When I open the {'Movies'} library
    Then the focus is on {'Test Movie'}
    When I press {'Center'} on the remote
    Then I see the page of {'Test Movie'}
    And the focus is on {'Play'}
