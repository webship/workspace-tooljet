Feature: The site answers, its accounts sign in, and the test app works
  As the owner of the site
  I want the sign-in, each default account and the test app to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-tooljet-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the workspace Webship and its test app Webship Orders).

  @critical
  Scenario: The sign-in form answers
    Given I am not logged in
    When I go to "/login"
    Then I should see the sign-in form

  Scenario: A builder signs in through the form and out again
    Given I am not logged in
    When I log in with the "builder" user
    Then I should be logged in as "builder"
    When I sign out
    Then I should not be logged in

  Scenario Outline: The <account> account signs in
    Given I am a logged in user with the "<account>" user
    Then I should be logged in as "<account>"

    Examples:
      | account       |
      | administrator |
      | builder       |
      | enduser       |

  Scenario: A wrong password is refused
    Given I am not logged in
    When I log in as "builder@example.com" with the password "not-the-right-one"
    Then the login should be refused with "Invalid credentials"

  Scenario: An end-user uses the test app
    Given I am a logged in user with the "enduser" user
    And I am using the app "Webship Orders"
    When I fill in the app field "Customer name" with "Webship"
    And I press the app button "Say hello"
    Then the app should show the message "Hello Webship"
