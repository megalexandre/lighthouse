Feature: Downloads

  A movie, an episode, a song or a book is downloaded from its page or from
  its card, as the server has it. Downloads shows what is on its way and
  what is here. What is here plays from the device. On a phone, downloads
  wait for Wi-Fi unless Settings says otherwise.

  Background:
    Given the app is signed in
    And the server lets me download {'Test Movie'}, of {2} GB

  Scenario: A movie is downloaded from its page
    When I open the page of {'Test Movie'}
    Then the download button says {'Download · 2.0 GB'}
    When I tap the download button
    Then the download button says {'In queue'}
    When {50} percent of {'Test Movie'} has come
    Then the download button says {'Downloading · 50%'}
    When all of {'Test Movie'} has come
    Then the download button says {'Downloaded'}

  Scenario: Stopped, a download goes on when I say
    Given {'Test Movie'} is on its way
    When I open the page of {'Test Movie'}
    And I tap the download button
    And I tap {'Pause'}
    Then the download button says {'Paused'}
    And nothing is being downloaded
    When I tap the download button
    And I tap {'Resume'}
    Then the download button says {'In queue'}
    And {'Test Movie'} is being downloaded

  Scenario: A download is removed from the device
    Given {'Test Movie'} is downloaded
    When I open the page of {'Test Movie'}
    And I tap the download button
    And I tap {'Remove from this device'}
    Then the download button says {'Download · 2.0 GB'}
    And nothing is kept on the device

  Scenario: What the server does not give has no button
    When I open the page of {'HEVC Movie'}
    Then there is no download button

  Scenario: A user who may not download is told so
    Given the server does not let me download
    When I open Downloads
    Then I see {'The server does not let this user download. Whoever runs it can allow it in the user’s settings.'}

  Scenario: What does not fit is not started
    Given the device has {1} GB free
    When I open the page of {'Test Movie'}
    And I tap the download button
    Then a message says there is no room
    And the download button says {'Download · 2.0 GB'}

  Scenario: A download that fails says why, and is tried again
    Given {'Test Movie'} is on its way
    When I open Downloads
    And the server refuses {'Test Movie'}
    Then I see {'The server does not let you download this.'}
    When I tap the button {'Retry'}
    Then {'Test Movie'} is being downloaded

  Scenario: Closing the app does not lose what was on its way
    Given {'Test Movie'} is on its way
    When I open the app again, with nothing under way
    Then {'Test Movie'} is being downloaded

  Scenario: Downloads shows what is on its way and what is here
    Given the server lets me download {'HEVC Movie'}, of {1} GB
    And {'Test Movie'} is downloaded
    And {'HEVC Movie'} is on its way
    When I open Downloads
    Then I see {'In progress'}
    And I see {'HEVC Movie'}
    And I see {'Movies'}
    And I see {'Test Movie'}
    And I see {'2.0 GB used · 100.0 GB free'}
    When I remove all downloads
    Then nothing is kept on the device

  Scenario: A downloaded movie plays from the device
    Given {'Test Movie'} is downloaded
    When I open the page of {'Test Movie'}
    And I play it
    Then {'Test Movie'} plays from the device
    And the player offers no quality

  Scenario: On a phone, a card's actions download it
    Given the app runs on a {'phone'}
    When I open the {'Movies'} library
    And I long-press {'Test Movie'}
    And I tap {'Download · 2.0 GB'}
    Then {'Test Movie'} is being downloaded

  Scenario: On a phone, downloads wait for Wi-Fi
    Given the app runs on a {'phone'}
    When I open the page of {'Test Movie'}
    And I tap the download button
    And there is no Wi-Fi for {'Test Movie'}
    Then the download button says {'Waiting for Wi-Fi'}
    And downloads use Wi-Fi only
    When I open Settings
    And I tap {'Download only over Wi-Fi'}
    Then downloads use any network

  Scenario Outline: Only a phone asks about Wi-Fi
    Given the app runs on a {<device>}
    When I open Settings
    Then the Wi-Fi switch is there: {<there>}

    Examples:
      | device  | there |
      | 'phone' | true  |
      | 'TV'    | false |

  Scenario: Signing out can keep the downloads
    Given {'Test Movie'} is downloaded
    When I sign out
    And I tap {'Sign out and keep'}
    Then I am signed out
    And {'Test Movie'} is still on the device

  Scenario: Signing out can remove the downloads
    Given {'Test Movie'} is downloaded
    When I sign out
    And I tap {'Sign out and remove'}
    Then I am signed out
    And nothing is kept on the device

  Scenario: Signing out can be called off
    Given {'Test Movie'} is downloaded
    When I sign out
    And I tap {'Cancel'}
    Then I am still signed in
