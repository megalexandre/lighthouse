Feature: Downloads of a whole series

  A series, a season, an album or a folder of books is downloaded as one.
  Its button first says how much it takes; then all of it, what is missing or
  only the unwatched comes, a few files at a time. Downloads shows each as one
  line, which opens.

  Background:
    Given the app is signed in
    And the server lets me download the episodes, of {1} GB each

  Scenario: A series is downloaded whole
    When I open the page of {'Test Show'}
    And I tap the download button
    Then I see {'3 episodes · 3.0 GB'}
    And {'Episode 1'} is not being downloaded
    When I tap {'Download all'}
    Then the download button says {'In queue · 0 of 3'}
    When all of {'Episode 1'} has come
    And {50} percent of {'Episode 2'} has come
    Then the download button says {'Downloading · 1 of 3'}
    When all of {'Episode 2'} has come
    And all of {'Episode 3'} has come
    Then the download button says {'3 downloaded'}

  Scenario: A season is, too
    When I open the page of {'Season 1'}
    And I tap the download button
    And I tap {'Download all'}
    Then {'Episode 3'} is being downloaded

  Scenario: Only what is missing
    Given {'Episode 1'} is downloaded
    When I open the page of {'Test Show'}
    Then the download button says {'1 downloaded'}
    When I tap the download button
    Then I see {'2 episodes · 2.0 GB'}
    When I tap {'Download what is missing'}
    Then {'Episode 2'} is being downloaded
    And the download button says {'In queue · 1 of 3'}

  Scenario: Only the unwatched
    Given {'Episode 1'} is watched
    When I open the page of {'Test Show'}
    And I tap the download button
    And I tap {'Download only the unwatched'}
    Then {'Episode 2'} is being downloaded
    And {'Episode 3'} is being downloaded
    And {'Episode 1'} is not being downloaded

  Scenario: What does not fit is not started
    Given the device has {2} GB free
    When I open the page of {'Test Show'}
    And I tap the download button
    And I tap {'Download all'}
    Then a message says there is no room
    And the download button says {'Download'}

  Scenario: Cancelled, what is here stays
    Given {'Episode 1'} is downloaded
    And {'Episode 2'} is on its way
    When I open the page of {'Test Show'}
    And I tap the download button
    And I tap {'Cancel what is on its way'}
    Then the download button says {'1 downloaded'}
    And {'Episode 1'} is still on the device

  Scenario: Removed from the device, once I am sure
    Given {'Episode 1'} is downloaded
    And {'Episode 2'} is downloaded
    When I open the page of {'Test Show'}
    And I tap the download button
    And I tap {'Remove from this device'}
    Then I see {'2 episodes · 2.0 GB. They stay on the server.'}
    When I confirm the removal
    Then nothing is kept on the device
    And the download button says {'Download'}

  Scenario: Without a connection, only what is here can be removed
    Given {'Episode 1'} is downloaded
    When I open the page of {'Test Show'}
    And the server is away
    And I tap the download button
    Then I see {'Remove from this device'}
    And I do not see {'Download what is missing'}

  Scenario: An album is downloaded
    Given the server lets me download the songs
    When I open the page of {'Test Album'}
    And I tap the download button
    Then I see {'2 songs · 8 MB'}
    When I tap {'Download all'}
    Then {'Track 1'} is being downloaded
    And {'Track 2'} is being downloaded

  Scenario: A series of books is downloaded from its folder
    Given the server lets me download the books of the series
    When I open the series of books
    And I tap the download button
    Then I see {'3 volumes'}
    When I tap {'Download all'}
    Then {'Test Series Vol. 2'} is being downloaded
    When I open Downloads
    Then I see {'Test Series'}

  Scenario: On a phone, an album is downloaded from its card
    Given the app runs on a {'phone'}
    And the server lets me download the songs
    When I open the {'Music'} library
    And I long-press {'Test Album'}
    And I tap {'Download'}
    And I tap {'Download all'}
    Then {'Track 1'} is being downloaded

  Scenario: Downloads shows a series as one line, which opens
    Given {'Episode 1'} is downloaded
    And {'Episode 2'} is downloaded
    When I open Downloads
    Then I see {'Test Show'}
    And I see {'2 episodes · 2.0 GB'}
    And I do not see {'Episode 2'}
    When I tap {'Test Show'}
    Then I see {'Episode 2'}

  Scenario: A whole series is paused, and goes on
    Given {'Episode 1'} is on its way
    And {'Episode 2'} is on its way
    When I open Downloads
    Then I see {'In queue · 0 of 2 · 2.0 GB'}
    When I tap the button {'Pause'}
    Then nothing is being downloaded
    And I see {'Paused · 0 of 2 · 2.0 GB'}
    When I tap the button {'Resume'}
    Then {'Episode 1'} is being downloaded
    And {'Episode 2'} is being downloaded

  Scenario: A user who may not download has no button
    Given the server does not let me download
    When I open the page of {'Test Show'}
    Then there is no download button
