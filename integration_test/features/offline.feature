Feature: Without a connection
  The real app downloads from the test server, loses it (a proxy in between
  is taken down), and is closed and opened again: what it downloaded plays
  and reads all the same, and the server hears of it once it is back.

  Background:
    Given I am signed in as a new user through a proxy

  Scenario: A movie watched without the server is known there later
    When I open {'Test Movie (2020)'} from {'Movies'}
    And I download it
    And the server goes away
    And I restart the app
    Then I see the connection banner
    When I open the download {'Test Movie (2020)'}
    And I play what I downloaded
    Then mpv plays the file on this device
    When I pause after {3} seconds and leave the player
    And I restart the app
    Then Continue watching has {'Test Movie (2020)'}
    When the server is back
    Then the connection banner is gone
    And the server comes to have the place where I paused

  Scenario: A song heard without the server counts there later
    When I search for {'track 1'}
    And I open the result {'Track 1'}
    And I download it
    And the server goes away
    And I restart the app
    And I open the download {'Test Album'}
    And I open the download {'Track 1'}
    Then mpv plays the file on this device
    When the server is back
    Then the server has {'Track 1'} as watched

  Scenario: A book read without the server keeps its page there later
    When I open {'Test Comic'} from {'Books'}
    And I download it
    And the server goes away
    And I restart the app
    And I open the download {'Test Author'}
    And I open the download {'Test Comic'}
    And I read it again
    And I turn the page with the right arrow key
    Then the reader shows {'Page 2 of 5'}
    When I close the book
    And the server is back
    Then the server comes to keep page {2} of {'Test Comic'}

  Scenario: A series downloaded whole is there without the server
    When I open {'Test Show'} from {'Shows'}
    And I download all of it, {3} files
    And the server goes away
    And I restart the app
    And I open the download {'Test Show'}
    And I play what I downloaded
    Then mpv plays the file on this device
