Feature: Downloads
  The real app downloads from the test server, keeps the files on this
  device and plays them from there, with what goes beside them.

  Background:
    Given I am signed in as a new user

  Scenario: A downloaded movie plays from this device, subtitles too
    When I open {'Test Movie (2020)'} from {'Movies'}
    And I download it
    And I play what I downloaded
    Then mpv shows the external subtitle line {'Português subtitle one'}
    And mpv plays the file on this device

  Scenario: A downloaded song plays from this device
    When I search for {'track 1'}
    And I open the result {'Track 1'}
    And I download it
    And I play what I downloaded
    Then mpv plays the file on this device

  Scenario: A downloaded book opens from this device
    When I open {'Test Comic'} from {'Books'}
    And I download it
    Then the book is on this device
    When I read it again
    Then the reader shows {'Page 1 of 5'}

  Scenario: Downloads are there when the app opens again
    When I open {'Test Movie (2020)'} from {'Movies'}
    And I download it
    And I restart the app
    And I open Downloads
    Then I see {'Test Movie (2020)'}
    When I remove all downloads
    Then nothing is left on this device
