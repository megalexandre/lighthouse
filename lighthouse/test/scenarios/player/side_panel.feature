Feature: The player's side panel

  As Stremio's, on the right: on an episode, the series' episodes on a
  wheel through every season, the one playing in the slot in the middle,
  where an episode shows its details and what a tap does (play, resume
  from where it was left, watch again, back to the video).
  Anything that moves the wheel rolls it by whole episodes, so one is
  always in the slot; a tap rolls an episode there, and a tap on the one
  in the slot plays it (where it was left off is saved first, as with
  Next). On a movie with chapters, its chapters on the same wheel: a tap
  on the one in the slot goes there, and the wheel stays where it was put
  while the movie plays on (only the "Playing" mark follows it). It opens from its button, the
  tab on the right edge (while the controls show) or C, over the picture, and closes with its X, a click beside it, Esc or
  the phone's Back, before they leave the player.

  Background:
    Given the app is signed in

  Scenario: An episode's panel is a wheel with the one playing in its slot
    Given {'episode-1'} has been watched
    When I play {'episode-2'}
    And I tap the {'episodes'} button
    Then the panel lists {'1. Episode 1, 2. Episode 2, 3. Episode 3'}
    And {'2. Episode 2'} is in the panel's slot
    And the panel marks {'2. Episode 2'} as playing
    And the panel marks {'episode-1'} as watched

  Scenario: The episode in the slot tells more, and plays on from where it was left
    Given {'episode-3'} was stopped at {600} seconds
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    Then I see {'Back to the video'}
    When I press {'Down'}
    Then {'2. Episode 2'} is in the panel's slot
    And I see {'Play'}
    When I press {'Down'}
    Then {'3. Episode 3'} is in the panel's slot
    And I see {'35m left'}
    And I see {'Resume'}
    When I press {'Enter'}
    Then the stream of {'episode-3'} is open
    And it started at {600} seconds

  Scenario: A tap rolls an episode into the slot, a second tap plays it
    When I play {'episode-2'}
    And I tap the {'episodes'} button
    And I pick {'3. Episode 3'} in the panel
    Then {'3. Episode 3'} is in the panel's slot
    And the stream of {'episode-2'} is open
    When I pick {'3. Episode 3'} in the panel
    Then the stream of {'episode-3'} is open
    And the server is told {'episode-2'} stopped at {0} seconds

  Scenario: One turn of the mouse wheel rolls one episode
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    And I turn the wheel {'down'} over the episodes
    Then {'2. Episode 2'} is in the panel's slot
    When I turn the wheel {'down'} over the episodes
    Then {'3. Episode 3'} is in the panel's slot
    When I turn the wheel {'up'} over the episodes
    Then {'2. Episode 2'} is in the panel's slot
    And the volume is {100}

  Scenario: A drag always comes to rest on a whole episode
    Given the series has {3} seasons
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    And I drag the episodes up by {1.6} rows
    Then {'3. Episode 3'} is in the panel's slot
    When I drag the episodes down by {0.3} rows
    Then {'2. Episode 2'} is in the panel's slot

  Scenario: On a phone a finger rolls it, and it has no arrows
    Given the app runs on a {'phone'}
    And the series has {3} seasons
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    Then there is no {'next episode in the panel'} button
    When I drag the episodes up by {1} rows
    Then {'2. Episode 2'} is in the panel's slot
    When I pick {'2. Episode 2'} in the panel
    Then the stream of {'episode-2'} is open

  Scenario: The keys roll it and Enter plays the one in the slot
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    And I press {'Down'}
    And I press {'Down'}
    Then {'3. Episode 3'} is in the panel's slot
    When I press {'Up'}
    And I press {'Enter'}
    Then the stream of {'episode-2'} is open

  Scenario: The wheel runs on through the seasons, and jumps between them
    Given the series has {12} seasons
    When I play {'episode-3'}
    And I tap the {'episodes'} button
    And I press {'Down'}
    Then {'1. Episode of season 2'} is in the panel's slot
    And I see {'Season 2'}
    When I tap the {'next season'} button
    Then {'1. Episode of season 3'} is in the panel's slot
    When I tap the {'previous season'} button
    And I tap the {'previous season'} button
    Then {'1. Episode 1'} is in the panel's slot
    And I see {'Season 1'}

  Scenario: The playing one's season opens with it in the slot
    Given the series has {12} seasons
    When I play {'episode-s12'}
    And I tap the {'episodes'} button
    Then {'1. Episode of season 12'} is in the panel's slot
    And I see {'Season 12'}
    And I see {'Episode 1 of 1'}

  Scenario: A movie's chapters are a wheel, and a tap on the slot's goes there
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And I tap the {'chapters'} button
    Then the panel lists {'Opening, Storm'}
    And {'Opening'} is in the panel's slot
    And the panel marks {'Opening'} as playing
    And I see {'Chapter 1 of 2'}
    When I pick {'Storm'} in the panel
    Then {'Storm'} is in the panel's slot
    And it is at {0} seconds
    When I pick {'Storm'} in the panel
    Then it is at {300} seconds
    And the panel marks {'Storm'} as playing

  Scenario: The chapters' wheel stays put while the movie plays on
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And I tap the {'chapters'} button
    And {300} seconds have played
    Then {'Opening'} is in the panel's slot
    And the panel marks {'Storm'} as playing

  Scenario: The keys roll the chapters and Enter goes to the slot's
    Given {'movie-1'} has a chapter {'Storm'} from minute {5}
    When I play {'movie-1'}
    And I tap the {'chapters'} button
    And I press {'Down'}
    Then {'Storm'} is in the panel's slot
    When I press {'Enter'}
    Then it is at {300} seconds

  Scenario: A movie without chapters has no panel
    When I play {'movie-1'}
    Then there is no {'chapters'} button
    And there is no {'panel tab'} button

  Scenario: The tab on the right edge opens it
    Given the app runs on a {'phone'}
    When I play {'episode-1'}
    And I tap the {'panel tab'} button
    Then the side panel is open
    When I tap the {'close panel'} button
    Then the side panel is closed

  Scenario: C opens it, Esc closes it and not the player
    When I play {'episode-1'}
    And I press {'C'}
    Then the side panel is open
    When I press {'Esc'}
    Then the side panel is closed
    And the player is still open
    When I press {'Space'}
    Then it is paused

  Scenario: On a phone, Back closes the panel, then the player
    Given the app runs on a {'phone'}
    When I play {'episode-1'}
    And I tap the {'episodes'} button
    And I use the phone's Back
    Then the side panel is closed
    And the player is still open
    When I use the phone's Back
    Then the player is closed
