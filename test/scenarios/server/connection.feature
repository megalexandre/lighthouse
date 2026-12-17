Feature: Connection

  When the server stops answering, a banner says so and the app tries
  again, slower and slower. When it answers, the banner goes and the
  screen loads again by itself. Retry now does not wait. On a shaky
  network one call can get no answer while the server is there: the
  banner waits until a probe finds nothing either.

  Background:
    Given the app is signed in
    And I am on the home screen

  Scenario: A banner while the server is away; back, home loads by itself
    Then I do not see the connection banner
    When the server goes away
    Then I see the connection banner
    And I do not see the libraries
    When I wait {'1 second'}
    Then I see the connection banner
    When the server is back
    And I wait {'2 seconds'}
    Then I do not see the connection banner
    And I see the libraries

  Scenario: Retry now does not wait for the next try
    When the server goes away
    And the server is back
    And I tap Retry now
    Then I do not see the connection banner

  Scenario: One call gets no answer while the server is there: no banner
    When one call gets no answer while the server is there
    Then I do not see the connection banner
    And I see the libraries
