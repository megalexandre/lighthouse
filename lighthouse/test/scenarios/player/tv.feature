Feature: Playing on a TV

  The remote's media keys work as a keyboard's do, and its Back leaves the
  player as a phone's Back does.

  Background:
    Given the app is signed in
    And the app runs on a {'TV'}

  Scenario: Play/Pause pauses and plays
    When I play {'movie-1'}
    And I press {'Play/Pause'} on the remote
    Then it is paused
    When I press {'Play/Pause'} on the remote
    Then it is playing

  Scenario: Fast forward and rewind seek a minute
    When I play {'movie-1'}
    And I press {'Fast forward'} on the remote
    Then it is at {60} seconds
    When I press {'Rewind'} on the remote
    Then it is at {0} seconds

  Scenario: Back saves the place and leaves the player
    When I play {'movie-1'}
    And {42} seconds have played
    And I press {'Back'} on the remote
    Then I am back on the page of {'Test Movie'}
    And the server is told {'movie-1'} stopped at {42} seconds
