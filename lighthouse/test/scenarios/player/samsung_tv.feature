Feature: Playing on a Samsung TV

  As on an Android TV (tv.feature), with a Samsung remote's keys: play,
  pause and stop are three, so Play only plays and Pause only pauses, and
  Back comes as a key of the TV's browser.

  Background:
    Given the app is signed in
    And the app runs on a {'Samsung TV'}

  Scenario: Play plays and Pause pauses, neither the other way
    When I play {'movie-1'}
    And I press {'Play'} on the remote
    Then it is playing
    When I press {'Pause'} on the remote
    Then it is paused
    When I press {'Pause'} on the remote
    Then it is paused
    When I press {'Play'} on the remote
    Then it is playing

  Scenario: Fast forward and rewind seek a minute
    When I play {'movie-1'}
    And I press {'Fast forward'} on the remote
    Then it is at {60} seconds
    When I press {'Rewind'} on the remote
    Then it is at {0} seconds

  Scenario: Stop saves the place and leaves the player
    When I play {'movie-1'}
    And {42} seconds have played
    And I press {'Stop'} on the remote
    Then I am back on the page of {'Test Movie'}
    And the server is told {'movie-1'} stopped at {42} seconds

  Scenario: Back hides the controls, then saves the place and leaves
    When I play {'movie-1'}
    And {42} seconds have played
    And I press {'Down'} on the remote
    And I press {'Back'} on the remote
    Then the controls are hidden
    And the player is still open
    When I press {'Back'} on the remote
    Then I am back on the page of {'Test Movie'}
    And the server is told {'movie-1'} stopped at {42} seconds

  Scenario: Back closes the settings first
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'settings'}
    And I press {'Center'} on the remote
    Then the settings panel shows its list
    When I press {'Back'} on the remote
    Then the settings panel is closed
    And the focus is on the {'settings'}
    And the controls are shown
