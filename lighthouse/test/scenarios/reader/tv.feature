Feature: Reading on a TV

  The remote's arrows turn the pages, and its Back leaves the book.

  Background:
    Given the app is signed in
    And the app runs on a {'TV'}

  Scenario: The arrows turn the pages, Back leaves the book
    When I read {'book-comic'}
    And I press {'Right'} on the remote
    Then the reader shows {'Page 2 of 5'}
    When I press {'Left'} on the remote
    Then the reader shows {'Page 1 of 5'}
    When I press {'Back'} on the remote
    Then I am back on the book's page
