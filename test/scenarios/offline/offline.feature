Feature: Without a connection

  When the server cannot be reached, the app shows what was downloaded, and
  only that: home, the libraries, search and what plays next. What is
  watched and read meanwhile is kept on the device, and the server hears of
  it when it is back.

  Background:
    Given the app is signed in

  Scenario: Home turns to the downloads, and back
    Given {'Test Movie'} is on this device
    And {'Test Comic'} is on this device
    When I open the app
    And the server goes away
    Then I see the strip {'No connection'}
    And home shows only {'Test Movie, Test Comic'}
    When the server is back
    Then there is no strip
    And home shows {'HEVC Movie'}

  Scenario: The app opens without the server
    Given {'Test Movie'} is on this device
    And the server does not answer
    When I open the app
    Then I see the strip {'No connection'}
    And home shows only {'Test Movie'}

  Scenario: With nothing downloaded, the screen stays and the app keeps trying
    When I open the app
    And the server goes away
    Then home shows {'HEVC Movie'}
    And I see the strip {'Can\'t reach Test Server. Trying again…'}

  Scenario: Search looks among the downloads
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I search for {'movie'}
    Then I see {'Test Movie'}
    And I do not see {'HEVC Movie'}

  Scenario: What was not downloaded says so
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I go to the page of {'HEVC Movie'}
    Then I see {'You are offline, and this was not downloaded to this device.'}

  Scenario: The next episode is the next one downloaded
    Given {'Episode 1'} is on this device
    And {'Episode 3'} is on this device
    When I open the app
    And the server goes away
    And I play {'Episode 1'}
    And it plays to its end
    Then {'Episode 3'} plays from this device
    And there is no strip

  Scenario: The place of a video outlives the app, and reaches the server
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I play {'Test Movie'}
    And {600} seconds play
    And I leave the player
    And I open the app
    And I go to the page of {'Test Movie'}
    Then I see {'Resume from 10:00'}
    When the server is back
    Then the server hears {'Test Movie'} was left at {600} seconds

  Scenario: A video watched to the end is watched on the server too
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I play {'Test Movie'}
    And it plays to its end
    And the server is back
    Then the server hears {'Test Movie'} was watched

  Scenario: Watched further somewhere else, that place stays
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I play {'Test Movie'}
    And {600} seconds play
    And I leave the player
    And {'Test Movie'} is watched on another device
    And the server is back
    Then the server hears nothing

  Scenario: Marked watched without a connection
    Given {'Test Movie'} is on this device
    When I open the app
    And the server goes away
    And I go to the page of {'Test Movie'}
    And I mark it watched
    Then it is marked watched
    When the server is back
    Then the server hears {'Test Movie'} was watched

  Scenario: The place the server had is there without it
    Given {'Test Movie'} is on this device
    And the server has {'Test Movie'} left at {1200} seconds
    When I open the app
    And the server goes away
    And I go to the page of {'Test Movie'}
    Then I see {'Resume from 20:00'}

  Scenario: A library open when the connection goes gives way to home
    Given {'Test Movie'} is on this device
    When I open the app
    And I go to the {'Movies'} library
    And the server goes away
    Then home shows only {'Test Movie'}
    When I tap {'Movies'} among my media
    Then I see {'Test Movie'}
    When the server is back
    Then home shows {'HEVC Movie'}
