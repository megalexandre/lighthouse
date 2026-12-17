Feature: Playing on a TV

  The remote's media keys work as a keyboard's do. Its arrows do not: with
  the controls hidden, left and right go back and on 10 seconds, and the
  center, up or down bring the controls up with the focus on play / pause.
  There the arrows move between the controls, and on the seek bar left and
  right seek. Up and down are never the volume: that is the TV's. Back
  closes the settings or the side panel, then hides the controls, and
  only then leaves the player. The settings, the side panel, the pause
  screen and the "Up next" card are reached with the arrows; held, the
  center unlocks the padlock.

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
    And I wait {'4 seconds'}
    And {42} seconds have played
    And I press {'Back'} on the remote
    Then I am back on the page of {'Test Movie'}
    And the server is told {'movie-1'} stopped at {42} seconds

  Scenario: With the controls hidden, left and right seek and the center shows them
    When I play {'movie-1'}
    And I wait {'4 seconds'}
    Then the controls are hidden
    When I press {'Right'} on the remote
    And I press {'Right'} on the remote
    Then it is at {20} seconds
    When I press {'Left'} on the remote
    Then it is at {10} seconds
    When I wait {'4 seconds'}
    And I press {'Center'} on the remote
    Then the controls are shown
    And the focus is on the {'play/pause'}
    And it is playing
    When I press {'Center'} on the remote
    Then it is paused

  Scenario: Down shows the controls; the arrows go between them, and the seek bar seeks
    When I play {'movie-1'}
    And I wait {'4 seconds'}
    And I press {'Down'} on the remote
    Then the controls are shown
    And the focus is on the {'play/pause'}
    When I press {'Down'} on the remote
    Then the focus is on the {'seek bar'}
    When I press {'Right'} on the remote
    Then it is at {10} seconds
    When I press {'Up'} on the remote
    Then the focus is on the {'play/pause'}
    When I press {'Right'} on the remote
    Then the focus is on the {'previous'}

  Scenario: Up and down are not the volume, and there is no volume to set
    When I play {'movie-1'}
    And I press {'Up'} on the remote
    And I press {'Down'} on the remote
    Then the volume is {100}
    And there is no {'mute'} button

  Scenario: A TV is always full screen: no button for it
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    Then I see the {'play/pause'} button
    And there is no {'full screen'} button

  Scenario: Back hides the controls, then leaves
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Back'} on the remote
    Then the controls are hidden
    And the player is still open
    When I press {'Back'} on the remote
    Then I am back on the page of {'Test Movie'}

  Scenario: Holding the center presses a control once
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'+10 s'}
    And I hold {'Center'} on the remote for {2} seconds
    Then it is at {10} seconds

  Scenario: The settings with the arrows, and Back out of them
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'settings'}
    And I press {'Center'} on the remote
    Then the settings panel shows its list
    And the focus is on {'Audio'}
    When I press {'Down'} on the remote
    Then the focus is on {'Subtitles'}
    When I press {'Center'} on the remote
    And I press {'Back'} on the remote
    Then the focus is on {'Subtitles'}
    When I press {'Back'} on the remote
    Then the settings panel is closed
    And the focus is on the {'settings'}
    And the controls are shown

  Scenario: A subtitle picked with the arrows
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'settings'}
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then the focus is on {'Off'}
    When I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then the server is told the {'Portuguese'} subtitle
    And the settings panel is closed
    And the focus is on the {'settings'}

  Scenario: The settings opened over the pause screen give the focus back
    When I play {'movie-1'}
    And I press {'Play/Pause'} on the remote
    And I wait {'6 seconds'}
    Then I see the pause screen
    When I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'settings'}
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote
    And I press {'Center'} on the remote
    And I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then the settings panel is closed
    And the focus is on the {'settings'}

  Scenario: The episodes panel: up and down roll it, the center plays, Back closes it
    When I play {'episode-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'episodes'}
    And I press {'Center'} on the remote
    Then the side panel is open
    When I press {'Down'} on the remote
    Then {'2. Episode 2'} is in the panel's slot
    When I press {'Back'} on the remote
    Then the side panel is closed
    And the focus is on the {'episodes'}
    When I press {'Center'} on the remote
    And I press {'Down'} on the remote
    And I press {'Center'} on the remote
    Then the stream of {'episode-2'} is open

  Scenario: The pause screen's next episode, with the arrows
    When I play {'episode-1'}
    And I press {'Play/Pause'} on the remote
    And I wait {'6 seconds'}
    Then I see the pause screen
    When I press {'Down'} on the remote
    Then the focus is on the {'play/pause'}
    When I press {'Up'} on the remote
    Then the focus is on {'Episode 2'}
    When I press {'Center'} on the remote
    Then the stream of {'episode-2'} is open

  Scenario: The Up next card takes the focus: the center watches now
    When I play {'episode-1'}
    And the episode reaches its last {6} seconds
    Then the focus is on {'Watch now'}
    When I press {'Center'} on the remote
    Then the stream of {'episode-2'} is open

  Scenario: Back takes the focus off the Up next card, then leaves
    When I play {'episode-1'}
    And I wait {'4 seconds'}
    And the episode reaches its last {6} seconds
    Then the focus is on {'Watch now'}
    When I press {'Back'} on the remote
    Then the player is still open
    When I press {'Down'} on the remote
    Then the focus is on the {'play/pause'}
    When I press {'Back'} on the remote
    And I press {'Back'} on the remote
    Then the player is closed

  Scenario: Playback that breaks off: Resume has the focus
    When I play {'movie-1'}
    And {30} seconds have played
    And the playback breaks off
    Then the focus is on the {'resume after break'}
    When I press {'Center'} on the remote
    Then it started at {30} seconds

  Scenario: Locked, any key shows the padlock, and the center held unlocks
    When I play {'movie-1'}
    And I press {'Down'} on the remote
    And I press {'Right'} on the remote until the focus is on the {'lock'}
    And I press {'Center'} on the remote
    Then the controls are hidden
    And the focus is on {'Hold to unlock'}
    When I wait {'4 seconds'}
    Then there is no {'unlock'} button
    When I press {'Back'} on the remote
    Then the player is still open
    And I see the {'unlock'} button
    When I wait {'4 seconds'}
    And I hold {'Center'} on the remote for {2} seconds
    Then the controls are shown
    And there is no {'unlock'} button
