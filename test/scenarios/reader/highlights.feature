Feature: Highlights and notes

  An EPUB's text can be selected: held (then dragged) on touch, dragged
  over with a mouse. A menu over the selection highlights it in yellow,
  red or blue, writes a note on it, records a voice note, or copies it. A tap on a highlight
  brings the menu back, to change its colour or note, play or delete its
  voice note, or remove it. Share makes a quote card of the passage: an image
  of it, with the book's title and authors (and its note, if asked), to share
  or, on Linux, to save in the pictures folder.
  Highlights are listed under Notes, beside the contents. They are kept on
  the server by the Lighthouse plugin, where the user's other devices find
  them, and on this device (voice notes stay on the device that recorded
  them). Without the plugin there are no highlights or notes: selected
  text can only be copied. Whether the server has it is remembered, so
  they stay while the server is away.

  Background:
    Given the app is signed in
    And the reader shows one page at a time

  Scenario: A word held is selected; a colour highlights it, kept for next time
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    Then I see {'Add note'}
    When I highlight it {'red'}
    Then I do not see {'Add note'}
    And {'first'} is highlighted {'red'}
    When I close the book
    And I read it again
    And I open the notes
    Then I see {'first'}
    And I see {'Page 2'}

  Scenario: A mouse dragged over text selects it, without turning the page
    When I read {'book-epub'} past its cover
    And I drag the mouse from {'first'} to {'novel'}
    Then I see {'Copy'}
    And the reader shows {'Page 2 of 4'}
    When I copy it
    Then the clipboard holds {'first chapter of the test novel'}
    And I see {'Text copied'}
    And {'book-epub'} has no highlights

  Scenario: A note highlights the passage in yellow
    When I read {'book-epub'} past its cover
    And I hold the word {'test'}
    And I tap {'Add note'}
    And I write the note {'A good start'}
    Then {'test'} is highlighted {'yellow'}
    And {'test'} has the note {'A good start'}
    When I open the notes
    Then I see {'A good start'}

  Scenario: A tap on a highlight changes its colour, or removes it
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I highlight it {'yellow'}
    And I tap the word {'first'}
    Then I see {'Remove highlight'}
    When I highlight it {'blue'}
    Then {'first'} is highlighted {'blue'}
    When I tap the word {'first'}
    And I tap {'Remove highlight'}
    Then {'book-epub'} has no highlights

  Scenario: Esc closes the menu, and the selection goes with it
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I press {'Esc'}
    Then I do not see {'Add note'}
    And the book is still open

  Scenario: A highlight removed from the notes is gone from the page
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I highlight it {'red'}
    And I open the notes
    And I tap the button {'Remove highlight'}
    Then I see a line {'No highlights yet'}
    And {'book-epub'} has no highlights

  Scenario: A highlight made on another device shows when the book opens
    When I read {'book-epub'} past its cover
    And another device highlights {'first'} {'blue'}
    And I close the book
    And I read it again
    And I open the notes
    Then I see {'first'}
    And {'first'} is highlighted {'blue'}

  Scenario: Without the Lighthouse plugin, selected text can only be copied
    Given the server has no Lighthouse plugin
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    Then I see {'Copy'}
    And I see {'Share…'}
    And I do not see {'Add note'}
    And I do not see {'Remove highlight'}
    When I press {'Esc'}
    And I open the contents
    Then I do not see {'Notes'}

  Scenario: A plugin found when the book opens brings the highlights
    Given the server just got the Lighthouse plugin
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I highlight it {'red'}
    Then {'first'} is highlighted {'red'}

  Scenario: A plugin no longer there takes the highlights away
    Given the server has lost the Lighthouse plugin
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    Then I see {'Copy'}
    And I do not see {'Add note'}

  Scenario: With the server away, a plugin found before still keeps the notes
    Given the server is away, after the Lighthouse plugin was found
    When I read {'book-epub'} past its cover
    And I hold the word {'test'}
    And I tap {'Add note'}
    And I write the note {'Read offline'}
    Then {'test'} has the note {'Read offline'}

  Scenario: A comic's pages have no text to select, so no notes
    When I read {'book-comic'}
    And I open the contents
    Then I do not see {'Notes'}

  Scenario: Without a microphone, no voice note is offered
    Given the app runs on a {'phone'}
    And the device has no microphone
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    Then I see {'Add note'}
    And I do not see {'Record voice note'}

  Scenario: A voice note is recorded on a selection, and played
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    Then I see {'Recording…'}
    When I wait {3} seconds
    Then I see {'0:03'}
    When I save the recording
    Then {'first'} is highlighted {'yellow'}
    And {'first'} has a voice note of {7} seconds
    And the file of {'voice-1.wav'} is kept
    When I tap the word {'first'}
    Then I see {'Voice note · 0:07'}
    When I tap the button {'Play voice note'}
    Then the voice note {'voice-1.wav'} plays
    When I tap the button {'Stop voice note'}
    Then no voice note plays

  Scenario: A voice note deleted is gone, file and all; the highlight stays
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I highlight it {'red'}
    And I tap the word {'first'}
    And I tap {'Record voice note'}
    And I save the recording
    And I tap the word {'first'}
    And I tap the button {'Delete voice note'}
    Then {'first'} has no voice note
    And {'first'} is highlighted {'red'}
    And the file of {'voice-1.wav'} is deleted
    And I see {'Record voice note'}

  Scenario: A recording cancelled leaves nothing
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    And I tap {'Cancel'}
    Then {'book-epub'} has no highlights

  Scenario: Without a microphone, the reader says so
    Given the microphone cannot be used
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    Then I see a line {'Could not record'}
    And {'book-epub'} has no highlights

  Scenario: The notes play their voice notes; a highlight removed takes its voice note along
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    And I save the recording
    And I open the notes
    Then I see {'Voice note · 0:07'}
    When I tap the button {'Play voice note'}
    Then the voice note {'voice-1.wav'} plays
    When I tap the button {'Remove highlight'}
    Then {'book-epub'} has no highlights
    And no voice note plays
    And the file of {'voice-1.wav'} is deleted

  Scenario: A voice note has a play button on the page, which plays and stops it
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    And I save the recording
    And I tap the voice button of {'first'}
    Then the voice note {'voice-1.wav'} plays
    And I do not see {'Copy'}
    When I tap the voice button of {'first'}
    Then no voice note plays
    And I do not see {'Copy'}

  Scenario: A highlight without a voice note has no play button
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I highlight it {'red'}
    And I tap the voice button of {'first'}
    Then no voice note plays
    And I do not see {'Remove highlight'}

  Scenario: A voice note deleted takes its play button with it
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Record voice note'}
    And I save the recording
    And I tap the word {'first'}
    And I tap the button {'Delete voice note'}
    And I press {'Esc'}
    And I tap the voice button of {'first'}
    Then no voice note plays

  Scenario: A passage becomes a quote card, saved in the pictures folder on Linux
    When I read {'book-epub'} past its cover
    And I hold the word {'first'}
    And I tap {'Share…'}
    Then I see {'Share passage'}
    When I tap {'Night'}
    And I tap {'Story'}
    And I send the quote card
    Then a {'story'} quote card of {'first'} was sent
    And I see {'Image saved in /home/reader/Pictures/Lighthouse'}
    When I tap {'Open folder'}
    Then the file manager opens {'/home/reader/Pictures/Lighthouse'}

  Scenario: A highlight's note goes on its quote card, unless left out
    When I read {'book-epub'} past its cover
    And I hold the word {'test'}
    And I tap {'Add note'}
    And I write the note {'A good start'}
    And I tap the word {'test'}
    And I tap {'Share…'}
    Then I see {'A good start'}
    When I tap {'Include my note'}
    Then I do not see {'A good start'}
    When I copy the quote's text
    Then the clipboard holds {'“test”\n— Test Novel'}
    And I see {'Text copied'}
