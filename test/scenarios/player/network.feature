Feature: The network

  Before a video, the app measures the network to the server, unless it did
  a moment ago, and loads further ahead the less it has to spare.

  Background:
    Given the app is signed in

  Scenario: Plenty of network: a minute ahead, at once
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    Then at most {60} seconds of it are loaded ahead
    And it plays once {0} seconds are loaded

  Scenario: Hardly enough: five minutes ahead, a little of it first
    Given the network carries {15} Mbps and the videos take {10}
    When I play {'movie-1'}
    Then at most {300} seconds of it are loaded ahead
    And it plays once {5} seconds are loaded

  Scenario: The network cannot be measured: the video plays all the same
    When I play {'movie-1'}
    Then {'movie-1'} is playing
    And at most {120} seconds of it are loaded ahead

  Scenario: A song does not wait for it
    Given the network carries {15} Mbps and the videos take {10}
    When I play {'album-1'}
    Then the network was measured {0} times

  Scenario: The next video goes by the last measure
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    And I tap the {'back'} button
    And I play {'episode-1'}
    Then the network was measured {1} times
