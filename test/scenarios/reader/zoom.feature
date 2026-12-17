Feature: Zooming in on a page

  A comic's or a PDF's page zooms in, to read a manga's small balloons: a
  double tap in the middle, a pinch, Ctrl and the wheel (or two fingers on
  a touchpad), + and - (0 back to the whole page), or the zoom button in
  the bar. Zoomed in, a drag moves the page instead of turning it (the
  mouse a hand), and so do the wheel and the arrows; left and right, at
  the page's edge, turn it. A page turns at rest: the next one shows
  whole. Esc, or Back, lets go of the zoom before it leaves the book. An
  EPUB of text does not zoom: its type has a size of its own; a manga made
  into an EPUB, all pictures, reads as a comic and zooms as one.

  Background:
    Given the app is signed in
    And the reader shows one page at a time

  Scenario: A double tap in the middle zooms in, another goes back
    When I read {'book-comic'}
    And I double tap the middle
    Then the page is zoomed in
    And the bars are shown
    When I double tap the middle
    Then the page is at rest

  Scenario: A pinch zooms in; a drag then moves the page, not to the next
    When I read {'book-comic'}
    And I pinch the page {'apart'}
    Then the page is zoomed in
    When I drag the zoomed page {2000} px to the left
    Then the reader shows {'Page 1 of 5'}
    And the zoomed page shows its {'right'} edge
    When I pinch the page {'together'}
    Then the page is at rest

  Scenario: The keys zoom, the arrows move the page, then turn it
    When I read {'book-comic'}
    And I press {'+'}
    Then the page is zoomed in
    When I press {'Right'}
    Then the reader shows {'Page 1 of 5'}
    And the zoomed page shows its {'right'} edge
    When I press {'Right'}
    Then the reader shows {'Page 2 of 5'}
    And the page is at rest
    When I press {'+'}
    And I press {'-'}
    Then the page is at rest
    When I press {'+'}
    And I press {'0'}
    Then the page is at rest

  Scenario: Esc lets go of the zoom before it leaves the book
    When I read {'book-comic'}
    And I press {'+'}
    And I press {'Esc'}
    Then the page is at rest
    And the book is still open

  Scenario: Ctrl and the wheel zoom; the wheel alone moves the zoomed page
    When I read {'book-pdf'}
    And I scroll the mouse wheel {'up'} with Ctrl
    Then the page is zoomed in
    When I scroll the mouse wheel {'down'}
    Then the reader shows {'Page 1 of 5'}
    When I scroll the mouse wheel {'down'} with Ctrl
    Then the page is at rest

  Scenario: Ctrl and two fingers on a touchpad zoom, as Ctrl and the wheel
    When I read {'book-comic'}
    And I swipe two fingers {'down'} on the touchpad with Ctrl
    Then the page is zoomed in
    And the reader shows {'Page 1 of 5'}
    When I swipe two fingers {'up'} on the touchpad with Ctrl
    Then the page is at rest
    And the reader shows {'Page 1 of 5'}

  Scenario: Over a zoomed page the mouse is a hand, closed while it drags
    When I read {'book-comic'}
    And I point the mouse at the page
    Then the mouse cursor is {'basic'}
    When I press {'+'}
    Then the mouse cursor is {'grab'}
    When I start dragging the page with the mouse
    Then the mouse cursor is {'grabbing'}
    When I let go of the mouse button
    Then the mouse cursor is {'grab'}
    When I press {'0'}
    Then the mouse cursor is {'basic'}

  Scenario: Another page shows whole
    When I read {'book-comic'}
    And I press {'+'}
    And I press {'End'}
    Then the reader shows {'Page 5 of 5'}
    And the page is at rest

  Scenario: An EPUB of text does not zoom
    When I read {'book-epub'}
    Then I do not see a button {'Zoom in'}
    When I press {'+'}
    Then the page is at rest

  Scenario: On a phone, the button zooms in and Back lets go
    Given the app runs on a {'phone'}
    When I read {'book-comic'}
    And I tap the middle
    And I tap the button {'Zoom in'}
    Then the page is zoomed in
    And the bars are hidden
    When I use the phone's Back
    Then the page is at rest
    And the book is still open

  Scenario: On a TV, the zoom button, the arrows move the page, Back lets go
    Given the app runs on a {'TV'}
    When I read {'book-comic'}
    And I press {'Center'} on the remote
    And I press {'Up'} on the remote
    And I press {'Right'} on the remote until the focus is on {'Zoom in'}
    And I press {'Center'} on the remote
    Then the page is zoomed in
    And the bars are hidden
    When I press {'Down'} on the remote
    Then the bars are hidden
    When I press {'Right'} on the remote
    Then the reader shows {'Page 1 of 5'}
    When I press {'Back'} on the remote
    Then the page is at rest
    And the book is still open

  Scenario: A manga made into an EPUB zooms, as a comic
    Given a manga {'book-manga'} as {'epub'} with a page, then a double page
    When I read {'book-manga'}
    And I double tap the middle
    Then the page is zoomed in
    When I double tap the middle
    Then the page is at rest
