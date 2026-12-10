Feature: Home

  Home lists the libraries, then what is being watched or read, then the
  latest of each library, a row each, but for the libraries the user left
  out of Latest on the server. Next up leaves out what Continue watching
  has, and a book read to the end leaves Continue reading. A video in
  Continue watching says how much is left, and its actions (a right
  click, a long press, the hover panel) can take it off. A card in a
  row of what is being watched or read goes on with it at once; any
  other opens its page. A row with nothing in it is left out; one that
  fails says so, and the others still show. Pulled down, home loads
  again.

  Background:
    Given the app is signed in

  Scenario: The libraries, then the latest of each
    When I go home
    Then I see {'Movies'} in the {'My media'} row
    And I see {'Shows'} in the {'My media'} row
    And I see {'Music'} in the {'My media'} row
    And I see {'Test Movie'} in the {'Latest in Movies'} row
    And I see {'Test Show'} in the {'Latest in Shows'} row
    And I see {'Test Album'} in the {'Latest in Music'} row

  Scenario: Rows with nothing in them are left out
    When I go home
    Then there is no {'Continue watching'} row
    And there is no {'Next up'} row

  Scenario: What is being watched, and what comes next
    Given {'Test Movie'} is {40} percent watched
    And {'Episode 2'} is next up
    When I go home
    Then I see {'Test Movie'} in the {'Continue watching'} row
    And the {'Continue watching'} row shows how much is watched
    And I see {'Test Show · S1:E2'} in the {'Next up'} row

  Scenario: Next up leaves out what Continue watching has
    Given {'Episode 2'} is next up
    And {'Episode 2'} is being watched
    When I go home
    Then I see {'Test Show · S1:E2'} in the {'Continue watching'} row
    And there is no {'Next up'} row

  Scenario: A video watched again shows how far, not the check, and plays on from there
    Given {'Test Movie'} is watched again, up to {30} seconds
    When I go home
    Then the {'Continue watching'} row shows how much is watched
    And the {'Continue watching'} row shows no check
    When I tap {'Test Movie'} in the {'Continue watching'} row
    Then {'Test Movie'} is playing from {30} seconds

  Scenario: A video in Continue watching says how much is left
    Given {'Test Movie'} was left at {30} seconds
    When I go home
    Then I see {'1h 31m left'} in the {'Continue watching'} row

  Scenario: A right click takes a video off Continue watching, and Undo puts it back
    Given {'Test Movie'} was left at {30} seconds
    When I go home
    And I right-click {'Test Movie'} in the {'Continue watching'} row
    And I tap {'remove'} in the card's actions
    Then the server is told to forget where {'Test Movie'} was left
    And there is no {'Continue watching'} row
    When I tap Undo
    Then I see {'Test Movie'} in the {'Continue watching'} row

  Scenario: Taking a video off Continue watching when the server cannot save it says so
    Given {'Test Movie'} was left at {30} seconds
    And the server cannot save what was watched or read
    When I go home
    And I right-click {'Test Movie'} in the {'Continue watching'} row
    And I tap {'remove'} in the card's actions
    Then I see a message {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}
    And I see {'Test Movie'} in the {'Continue watching'} row

  Scenario: Only a card in Continue watching can be taken off it
    Given {'Test Movie'} was left at {30} seconds
    When I go home
    And I right-click {'Test Movie'} in the {'Latest in Movies'} row
    Then the card's actions offer no removing

  Scenario: A card in Continue watching plays on from where it was left
    Given {'Test Movie'} was left at {30} seconds
    When I go home
    And I tap {'Test Movie'} in the {'Continue watching'} row
    Then {'Test Movie'} is playing from {30} seconds

  Scenario: A card in Next up plays the episode
    Given {'Episode 2'} is next up
    When I go home
    And I tap {'Episode 2'} in the {'Next up'} row
    Then {'Episode 2'} is playing from {0} seconds

  Scenario: A book in Continue reading opens in the reader
    Given {'Test Comic'} was left on page {3}
    When I go home
    And I tap {'Test Comic'} in the {'Continue reading'} row
    Then the reader is open

  Scenario: A book read to the end leaves Continue reading
    Given {'Test Comic'} was read to the end
    When I go home
    Then there is no {'Continue reading'} row

  Scenario: Libraries left out of Latest on the server have no Latest row
    Given {'Shows'} is left out of Latest on the server
    When I go home
    Then there is no {'Latest in Shows'} row
    And I see {'Test Movie'} in the {'Latest in Movies'} row
    And I see {'Shows'} in the {'My media'} row

  Scenario: A card in Latest opens its page
    When I go home
    And I tap {'Test Movie'} in the {'Latest in Movies'} row
    Then I see the page of {'Test Movie'}

  Scenario Outline: A row that fails says so, the others still show, and it can be tried again
    Given there is something in every row
    And the {<row>} row cannot be loaded
    When I go home
    Then I see {'Movies'} in the {'My media'} row
    And the {<row>} row says {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}
    When the server answers again
    And I tap Retry in the {<row>} row
    Then I see {<item>} in the {<row>} row

    Examples:
      | row                 | item                |
      | 'Latest in Movies'  | 'Test Movie'        |
      | 'Continue watching' | 'Test Movie'        |
      | 'Next up'           | 'Test Show · S1:E2' |
      | 'Continue reading'  | 'Test Comic'        |

  Scenario Outline: In <theme>, libraries that fail to load can be tried again
    Given the theme is {<theme>}
    And the list of libraries cannot be loaded
    When I go home
    Then I see {'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.'}
    When the server answers again
    And I tap Retry
    Then I see the libraries

    Examples:
      | theme      |
      | 'Lanterna' |
      | 'Prime'    |

  Scenario Outline: In <theme>, no libraries says so
    Given the theme is {<theme>}
    And there are no libraries
    When I go home
    Then I see {'No libraries yet. Add one on the server, or ask its administrator for access.'}

    Examples:
      | theme      |
      | 'Lanterna' |
      | 'Prime'    |

  Scenario Outline: In <theme>, pulling home down loads it again
    Given the theme is {<theme>}
    When I go home
    And {'Episode 2'} is next up
    And I pull home down
    Then I see {'Test Show · S1:E2'} in the {'Next up'} row

    Examples:
      | theme      |
      | 'Lanterna' |
      | 'Prime'    |

  Scenario: A library opens as a grid, and Back returns home
    When I go home
    And I open {'Movies'}
    Then I see the {'Movies'} library
    And I see {'Test Movie'}
    And I see {'HEVC Movie'}
    When I go back
    Then I see home

  Scenario: Lanterna keeps the plain layout
    When I go home
    Then there is no bar of tabs
    And there is no carousel
    And I see {'Movies'} in the {'My media'} row
    And no row has arrows
