Feature: The network

  Before a video, the app measures the network to the server, unless it did
  a moment ago, and loads further ahead the less it has to spare. In the
  automatic quality, a video that does not fit in it is converted down, also
  when that shows only as it plays.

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

  Scenario: The page of a movie measures it, so Play does not wait
    Given the network carries {100} Mbps and the videos take {10}
    When I open the page of {'movie-1'}
    Then the network was measured {1} times
    When I play {'movie-1'}
    Then the network was measured {1} times

  Scenario: The page of a song does not
    Given the network carries {15} Mbps and the videos take {10}
    When I open the page of {'track-1'}
    Then the network was measured {0} times

  Scenario: Automatic: a video that fits plays as it is
    Given the network carries {20} Mbps and the videos take {10}
    When I play {'movie-1'}
    Then the server may send up to {15} Mbps
    And the video plays as {'it is'}

  Scenario: Automatic: one that does not is converted to what fits
    Given the network carries {8} Mbps and the videos take {10}
    When I play {'movie-1'}
    Then the server may send up to {6} Mbps
    And the video plays as {'a transcode'}
    And at most {300} seconds of it are loaded ahead

  Scenario: Maximum: never converted for the network
    Given the network carries {8} Mbps and the videos take {10}
    And my quality is {'Maximum'}
    When I play {'movie-1'}
    Then the server may send any bitrate
    And the video plays as {'it is'}

  Scenario: A limit of mine holds, however fast the network
    Given the network carries {100} Mbps and the videos take {10}
    And my quality is {'4 Mbps'}
    When I play {'movie-1'}
    Then the server may send up to {4} Mbps
    And the video plays as {'a transcode'}

  Scenario: The network gets worse: down before the video stops
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    And it plays for {30} seconds, {1} loading in each
    Then only one stream was opened
    When it plays for {12} seconds, {0.5} loading in each
    Then the server may send up to {3.75} Mbps
    And the video plays as {'a transcode'}
    And it went on from where it was

  Scenario: A server that cannot convert: the video plays on
    Given the network carries {100} Mbps and the videos take {10}
    And the server cannot convert
    When I play {'movie-1'}
    And it plays for {40} seconds, {0.4} loading in each
    Then only one stream was opened

  Scenario: The network gets worse, but I chose the quality: it stays
    Given the network carries {100} Mbps and the videos take {10}
    And my quality is {'Maximum'}
    When I play {'movie-1'}
    And it plays for {40} seconds, {0.4} loading in each
    Then only one stream was opened

  Scenario: Up again after a long pause
    Given the network carries {8} Mbps and the videos take {10}
    When I play {'movie-1'}
    Then the server may send up to {6} Mbps
    When the network carries {100} Mbps after {2} minutes paused
    Then the video plays as {'it is'}
    And it went on from where it was

  Scenario: Converted for its format: nothing to gain from a better network
    Given the network carries {100} Mbps and the videos take {10}
    And the movie plays as a transcode
    When I play {'movie-1'}
    And the network carries {400} Mbps after {2} minutes paused
    Then only one stream was opened

  Scenario: The speed stays when the quality changes
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    And I tap the {'settings'} button
    And I pick the speed {1.5}
    And I pick the quality {'4 Mbps'} in the settings panel
    Then the video plays as {'a transcode'}
    And it plays at {1.5} times

  Scenario: The quality, from the settings panel
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    And I pick the quality {'4 Mbps'} in the settings panel
    Then the server may send up to {4} Mbps
    And the video plays as {'a transcode'}
    And it went on from where it was
    When I pick the quality {'Maximum'} in the settings panel
    Then the server may send any bitrate
    And the video plays as {'it is'}

  Scenario: A quality that changes nothing does not open the video again
    Given the network carries {100} Mbps and the videos take {10}
    When I play {'movie-1'}
    And I pick the quality {'20 Mbps'} in the settings panel
    Then only one stream was opened

  Scenario: The settings panel tells what Automatic came to
    Given the network carries {8} Mbps and the videos take {10}
    When I play {'movie-1'}
    And I tap the {'settings'} button
    Then I see {'Automatic · 6 Mbps'}

  Scenario: All the qualities, on a phone on its side
    Given the app runs on a {'phone on its side'}
    When I play {'movie-1'}
    And I pick the quality {'420 kbps'} in the settings panel
    Then the server may send up to {0.42} Mbps
