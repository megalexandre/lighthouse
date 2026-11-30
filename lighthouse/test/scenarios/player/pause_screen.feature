Feature: The pause screen

  Paused a while, the picture dims and the player says what is playing:
  its series, name, number, year, length, how much is left and the
  overview, and what comes next, a click away: on an episode the ones
  after it (on into the next season), on a movie with chapter marks its
  next chapters (picking one goes there and plays on). The controls hide over it and come back with the
  mouse; playing again takes it away.

  Background:
    Given the app is signed in

  Scenario: Paused a while, the pause screen shows, and playing takes it away
    When I play {'episode-1'}
    And I press {'Space'}
    Then there is no pause screen
    When I wait {'6 seconds'}
    Then I see the pause screen
    And I see {'Test Show'}
    And I see {'Episode 1'}
    And the controls are hidden
    When I press {'Space'}
    Then there is no pause screen
    And it is playing

  Scenario: It offers the episodes after this one
    When I play {'episode-1'}
    And I press {'Space'}
    And I wait {'6 seconds'}
    Then the pause screen offers {'Episode 2, Episode 3'}
    When I pick {'Episode 3'} on the pause screen
    Then {'episode-3'} is playing

  Scenario: The last episode of a season offers the next season's
    Given the series has a second season with {'Episode 4'}
    When I play {'episode-3'}
    And I press {'Space'}
    And I wait {'6 seconds'}
    Then the pause screen offers {'Episode 4'}

  Scenario: A movie with chapter marks offers its next chapters
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And I press {'Space'}
    And I wait {'6 seconds'}
    Then the pause screen offers {'Storm'}
    When I pick {'Storm'} on the pause screen
    Then it is at {300} seconds
    And it is playing
    And there is no pause screen

  Scenario: Past its last chapter, a movie offers none
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And {360} seconds have played
    And I press {'Space'}
    And I wait {'6 seconds'}
    Then I see the pause screen
    And the pause screen offers {''}

  Scenario: A movie without chapter marks offers nothing, only its overview
    When I play {'movie-1'}
    And I press {'Space'}
    And I wait {'6 seconds'}
    Then I see the pause screen
    And I see {'A movie made for tests.'}
    And the pause screen offers {''}

  Scenario: The mouse brings the controls back over it
    When I play {'episode-1'}
    And I press {'Space'}
    And I wait {'6 seconds'}
    And I move the mouse over the video
    Then the controls are shown
    And I see the pause screen
    When I wait {'4 seconds'}
    Then the controls are hidden
    And I see the pause screen
