Feature: Reading on a Samsung TV

  As on an Android TV (tv.feature), with Back as a key of the TV's browser.

  Background:
    Given the app is signed in
    And the app runs on a {'Samsung TV'}

  Scenario: The arrows turn the pages, Back leaves the book
    When I read {'book-comic'}
    And I press {'Right'} on the remote
    Then the reader shows {'Page 2 of 5'}
    When I press {'Back'} on the remote
    Then I am back on the book's page

  Scenario: The center brings the bars, Back hides them, then leaves
    When I read {'book-epub'}
    And I press {'Center'} on the remote
    Then the bars are shown
    When I press {'Back'} on the remote
    Then the bars are hidden
    And the book is still open
    When I press {'Back'} on the remote
    Then I am back on the book's page
