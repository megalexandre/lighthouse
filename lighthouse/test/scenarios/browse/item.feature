Feature: Item page

  An item's page shows its title, facts and overview, its rating, genres,
  studio, director and cast, and more like it. A series plays its next
  episode and lists its episodes season by season, opening on the next
  one's; a season plays its next episode too, counts and lists its
  episodes, and is marked watched as a whole; an album lists its tracks; an episode
  links back to its series. A tap on an episode plays it; its page is a
  button away. What fails to load can be tried again.

  Background:
    Given the app is signed in

  Scenario: A movie: title, facts and overview
    When I open the page of {'Test Movie'}
    Then I see the page of {'Test Movie'}
    And I see {'2020 · 1h 32m · PG'}
    And I see {'A movie made for tests.'}
    And there is no link to a series

  Scenario: A movie's rating, genres, studio, director and cast
    Given {'Test Movie'} is rated {8.6} in {'Drama'} and {'Comedy'}
    And {'Test Movie'} comes from {'Test Studio'} and is directed by {'Ann Lee'}
    And {'Bob Stone'} plays {'The Hero'} in {'Test Movie'}
    When I open the page of {'Test Movie'}
    Then I see {'8.6'}
    And I see {'Drama · Comedy'}
    And I see {'Studio  Test Studio'}
    And I see {'Directed by  Ann Lee'}
    And I see {'Cast'}
    And I see {'Bob Stone'}
    And I see {'The Hero'}

  Scenario: More like this
    Given {'HEVC Movie'} is like {'Test Movie'}
    When I open the page of {'Test Movie'}
    Then I see {'HEVC Movie'} in the {'More like this'} row

  Scenario: More like this that fails to load can be tried again
    Given {'HEVC Movie'} is like {'Test Movie'}
    And the {'similar'} cannot be loaded
    When I open the page of {'Test Movie'}
    Then I see the page of {'Test Movie'}
    When the server answers again
    And I tap Retry
    Then I see {'HEVC Movie'} in the {'More like this'} row

  Scenario: A series lists its episodes, and an episode links back to it
    When I open the page of {'Test Show'}
    Then I see {'Season 1'}
    And I see {'1. Episode 1'}
    And I see {'2. Episode 2'}
    And I see {'3. Episode 3'}
    When I open the details of episode {'Episode 2'}
    Then I see the page of {'Episode 2'}
    And I see {'S1:E2 · 45m'}
    When I open the series
    Then I see the page of {'Test Show'}

  Scenario: A season lists its episodes
    When I open the page of {'Season 1'}
    Then I see {'Episodes'}
    And I see {'1. Episode 1'}
    And I see {'3. Episode 3'}

  Scenario: A season counts its episodes, and its number is no episode's
    When I open the page of {'Season 1'}
    # Its facts are this line alone: no "E1" before it.
    Then I see {'3 episodes'}

  Scenario: A season plays its next episode, from where it was left
    Given {'Episode 2'} was left at {30} seconds
    When I open the page of {'Season 1'}
    And I open {'Play S1:E2'}
    Then {'Episode 2'} is playing from {30} seconds

  Scenario: A season plays its own episodes when the series goes on in another
    Given {'Test Show'} has a second season with {'Episode 4'}
    And {'Episode 4'} is next up
    When I open the page of {'Season 1'}
    And I open {'Play S1:E1'}
    Then {'Episode 1'} is playing from {0} seconds

  Scenario: A series plays its next episode, from where it was left
    Given {'Episode 2'} was left at {30} seconds
    When I open the page of {'Test Show'}
    Then the episode {'Episode 2'} is marked as next
    When I open {'Play S1:E2'}
    Then {'Episode 2'} is playing from {30} seconds

  Scenario: A series opens on its next episode's season, and the others are a chip away
    Given {'Test Show'} has a second season with {'Episode 4'}
    And {'Episode 4'} is next up
    When I open the page of {'Test Show'}
    Then I see {'1. Episode 4'}
    And I do not see {'1. Episode 1'}
    When I pick the season {'Season 1'}
    Then I see {'1. Episode 1'}
    And I do not see {'1. Episode 4'}

  Scenario: A tap on an episode plays it, from where it was left
    Given {'Episode 2'} was left at {30} seconds
    When I open the page of {'Season 1'}
    And I open {'2. Episode 2'}
    Then {'Episode 2'} is playing from {30} seconds

  Scenario: A tap on an episode watched to the end plays it again
    Given {'Episode 1'} was watched
    When I open the page of {'Season 1'}
    And I open {'1. Episode 1'}
    Then {'Episode 1'} is playing from {0} seconds

  Scenario: An album lists its tracks
    When I open the page of {'Test Album'}
    Then I see the page of {'Test Album'}
    And I see {'Test Artist'}
    And I see {'Track 1'}
    And I see {'Track 2'}
    And each track shows {'3m'}

  Scenario: The picture and the sound show as badges
    Given {'Test Movie'} is in 1080p, with 5.1 sound and subtitles
    When I open the page of {'Test Movie'}
    Then I see the badges {'1080P'}, {'5.1'} and {'CC'}

  Scenario Outline: The <section> that fail to load can be tried again, the page still shows
    Given the {<section>} cannot be loaded
    When I open the page of {<page>}
    Then I see the page of {<page>}
    When the server answers again
    And I tap Retry
    Then I see {<item>}

    Examples:
      | section    | page         | item           |
      | 'seasons'  | 'Test Show'  | 'Season 1'     |
      | 'episodes' | 'Season 1'   | '1. Episode 1' |
      | 'tracks'   | 'Test Album' | 'Track 1'      |

  Scenario: A season without episodes says so
    Given {'Season 1'} has no episodes
    When I open the page of {'Season 1'}
    Then I see {'Nothing here yet.'}

  Scenario: A season's episodes show which were watched, and what each is about
    Given {'Episode 1'} was watched
    And {'Episode 2'} is about {'The second one.'}
    When I open the page of {'Season 1'}
    Then the episode {'Episode 1'} shows it was watched
    And the episode {'Episode 2'} does not show it was watched
    And I see {'The second one.'}

  Scenario: An episode without a number goes by its name alone
    Given {'Episode 3'} has no number
    When I open the page of {'Season 1'}
    Then I see {'Episode 3'}
    And I see {'1. Episode 1'}

  Scenario Outline: Marking a <kind> <what> when the server cannot save it says so
    Given the server cannot save what was watched or read
    When I open the page of {<page>}
    And I tap the button {<button>}
    Then I see a message {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}

    Examples:
      | kind  | what    | page         | button            |
      | movie | watched | 'Test Movie' | 'Mark as watched' |
      | book  | read    | 'Test Comic' | 'Mark as read'    |

  Scenario: A page that fails to load can be tried again
    Given the item cannot be loaded
    When I open the page of {'Test Movie'}
    Then I see {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}
    When the server answers again
    And I tap Retry
    Then I see the page of {'Test Movie'}
