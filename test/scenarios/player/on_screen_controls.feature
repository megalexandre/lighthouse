Feature: On-screen controls

  The seek bar runs along the bottom, under the buttons. It names the
  chapter under the mouse, shows the picture of that moment, and seeks
  where it is clicked or let go; the time played is at its left end, the
  time left at its right. The wheel over the volume steps it by 5, and the
  bar says when the video ends. Buttons skip 10 seconds; the
  settings panel sets the speed, tells how the stream comes, and Esc closes
  it a level at a time before it leaves the player. Paused, the middle
  shows a big play button, and on touch −10 s and +10 s beside it. The title
  bar leads with an episode's own name. Subtitles rise above the controls.

  Background:
    Given the app is signed in

  Scenario: The seek bar names the chapter under the mouse, and a click seeks there
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And I hover three quarters along the seek bar
    Then I see {'7:30'}
    And I see {'Storm'}
    When I click there
    Then it is at {450} seconds

  Scenario: Dragging the seek bar seeks once, where it is let go
    When I play {'movie-1'}
    And I drag the seek bar from a quarter to halfway
    Then it seeks once, to {300} seconds

  Scenario: The seek bar shows the picture of the moment under the mouse
    Given {'movie-1'} has trickplay pictures
    When I play {'movie-1'}
    And I hover three quarters along the seek bar
    Then I see the picture of that moment

  Scenario: Dragging the volume all the way down
    When I play {'movie-1'}
    And I drag the volume all the way down
    Then the volume is {0}

  Scenario: The wheel over the volume steps it by 5
    When I play {'movie-1'}
    And I turn the wheel {'down'} over the volume
    And I turn the wheel {'down'} over the volume
    Then the volume is {90}
    When I turn the wheel {'up'} over the volume
    Then the volume is {95}

  Scenario: The seek bar runs along the bottom, under the buttons
    When I play {'movie-1'}
    Then the seek bar is {'under'} the buttons

  Scenario: The buttons on the right end at the right edge, over the time left
    When I play {'movie-1'}
    Then the last button ends where the seek bar's row does

  Scenario: The bar says when the video ends
    When I play {'movie-1'}
    Then the bar says it ends {10} minutes from now

  Scenario Outline: The player shows the resolution, <badge>
    Given the video is {<height>} pixels high
    When I play {'movie-1'}
    Then the player shows the badge {<badge>}

    Examples:
      | height | badge   |
      | 2160   | '4K'    |
      | 1080   | '1080P' |
      | 720    | '720P'  |

  Scenario: The buttons skip 10 seconds back and forth
    When I play {'movie-1'}
    And {30} seconds have played
    And I tap the {'+10 s'} button
    Then it is at {40} seconds
    When I tap the {'-10 s'} button
    Then it is at {30} seconds

  Scenario: The speed, from the settings panel
    When I play {'movie-1'}
    And I tap the {'settings'} button
    Then I see {'Normal'}
    When I pick the speed {1.5}
    Then it plays at {1.5} times
    And the settings panel is closed

  Scenario: The subtitles in the settings panel, and back to its list
    When I play {'movie-1'}
    And I open the subtitles in the settings panel
    Then I see {'Off'}
    When I go back in the settings panel
    Then the settings panel shows its list

  Scenario: Esc closes the settings panel a level at a time, then leaves
    When I play {'movie-1'}
    And I tap the {'settings'} button
    And I open the speed list
    And I press {'Esc'}
    Then the settings panel shows its list
    When I press {'Esc'}
    Then the settings panel is closed
    And {'movie-1'} is playing
    When I press {'Esc'}
    Then the player is closed

  Scenario: Paused, a big play button plays
    When I play {'movie-1'}
    Then I do not see the big play button
    When I press {'Space'}
    And I tap the {'big play'} button
    Then it is playing
    And I do not see the big play button

  Scenario: With a mouse, paused, the middle has only the big play button
    When I play {'movie-1'}
    And I press {'Space'}
    Then I see the big play button
    And there is no {'middle -10 s'} button
    And there is no {'middle +10 s'} button

  Scenario: On touch, paused, the middle skips 10 seconds back and on
    Given the app runs on a {'phone on its side'}
    When I play {'movie-1'}
    And {30} seconds have played
    Then there is no {'middle +10 s'} button
    When I press {'Space'}
    Then I see the {'middle -10 s'} button
    And I see the {'middle +10 s'} button
    When I tap the {'middle -10 s'} button
    Then it is at {20} seconds
    And it is paused
    When I tap the {'middle +10 s'} button
    Then it is at {30} seconds
    When I tap the {'big play'} button
    Then there is no {'middle -10 s'} button

  Scenario: The time played and the time left, at the seek bar's ends
    When I play {'movie-1'}
    And {30} seconds have played
    Then the position reads {'0:30'}
    And the time left reads {'−9:30'}

  Scenario: The settings panel tells a transcode
    Given the movie plays as a transcode
    When I play {'movie-1'}
    And I tap the {'settings'} button
    Then I see {'Transcoding'}

  Scenario: The title bar leads with the episode's name, the series under it
    When I play {'episode-1'}
    Then I see {'Episode 1'}
    And I see {'Test Show · S1:E1'}

  Scenario: Subtitles rise while the controls are up
    When I play {'movie-1'}
    Then the subtitles are lifted above the controls
    When I wait {'4 seconds'}
    Then the subtitles are at the bottom

  Scenario: A double click goes full screen
    When I play {'movie-1'}
    And I double-click the video
    Then the player is full screen
