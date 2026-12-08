Feature: TV

  On a TV a remote drives the app: the arrows, the center and Back, and on
  some remotes play/pause, fast forward and rewind. A TV is Android, but not
  touch: no long press, no swipes, and it keeps the cards' room to lift, as
  with a mouse. Text and controls stay inside the edges a TV may hide
  (test/features/tv/tv_layout_test.dart).

  Background:
    Given the app is signed in
    And the app runs on a {'TV'}

  Scenario: The remote's Back leaves a page for the one before
    When I open the page of {'Test Movie'}
    And I press {'Back'} on the remote
    Then I see home

  Scenario: Settings offer no swipes, which are for touch
    When I go home
    And I pick {'Settings'} in the profile menu
    Then I see Settings
    And I do not see {'Swipe for brightness and volume'}
