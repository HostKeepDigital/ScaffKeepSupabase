# DRAFT for review. Scenarios tagged @pending are agreed behaviour that is not built yet;
# CI skips them until their steps exist. Remove the tag as each one is built.

Feature: Sign up, log in and reset a password
  A firm's office user creates a ScaffKeep login with their email address,
  proves they own that address, and can always get back in.
  Error messages never reveal whether an email address has an account.

  # ---------- Sign up ----------

  @pending
  Scenario: Sign up with an email address and a strong password
    Given no account exists for "office@northbridge.test"
    When I sign up with "office@northbridge.test" and a strong password
    Then I am asked for the 6-digit code sent to "office@northbridge.test"
    And I am not logged in yet

  @pending
  Scenario: Confirm my email address with the code
    Given I have signed up with "office@northbridge.test"
    When I enter the code from the email
    Then I am logged in
    And I am taken to choose a plan, because I have no firm yet

  @pending
  Scenario: A wrong code is refused
    Given I have signed up with "office@northbridge.test"
    When I enter the code "000000"
    Then I see "That code is not right or has expired"
    And I am not logged in

  @pending
  Scenario: I can ask for a new code
    Given I have signed up with "office@northbridge.test"
    When I ask for a new code
    Then a new code is emailed to "office@northbridge.test"
    And the old code no longer works

  @pending
  Scenario Outline: Weak passwords are refused
    When I sign up with "office@northbridge.test" and the password "<password>"
    Then I see "<message>"
    And no account is created

    Examples:
      | password  | message                                     |
      | short1!   | Use at least 10 characters                  |
      | Password1 | Use at least 10 characters                  |

  @pending
  Scenario: Passwords that don't match are refused before anything is sent
    When I sign up with two different passwords
    Then I see "Passwords do not match"
    And no account is created

  @pending
  Scenario: Signing up with an email that already has an account does not reveal it
    Given an account exists for "office@northbridge.test"
    When I sign up with "office@northbridge.test" and a strong password
    Then I see the same "check your email" message as a new sign-up
    And no second account is created

  # ---------- Log in ----------

  @pending
  Scenario: Log in with the right email and password
    Given a confirmed account for "office@northbridge.test"
    When I log in with the right password
    Then I am logged in
    And I am taken to my dashboard

  @pending
  Scenario: A wrong password gets a general error
    Given a confirmed account for "office@northbridge.test"
    When I log in with the wrong password
    Then I see "Email or password is not right"
    And I am not logged in

  @pending
  Scenario: An unknown email gets the same general error
    When I log in as "nobody@northbridge.test"
    Then I see "Email or password is not right"

  @pending
  Scenario: An unconfirmed account cannot log in
    Given I have signed up with "office@northbridge.test" but not entered the code
    When I log in with the right password
    Then I am asked for the 6-digit code
    And I am not logged in

  @pending
  Scenario: Repeated wrong passwords are slowed down
    Given a confirmed account for "office@northbridge.test"
    When I log in with the wrong password 10 times in a row
    Then further attempts are temporarily blocked

  # ---------- Forgotten password ----------

  @pending
  Scenario: Reset a forgotten password
    Given a confirmed account for "office@northbridge.test"
    When I ask to reset the password for "office@northbridge.test"
    And I open the reset link from the email
    And I set a new strong password
    Then I can log in with the new password
    And I cannot log in with the old password

  @pending
  Scenario: Asking to reset an unknown email does not reveal it
    When I ask to reset the password for "nobody@northbridge.test"
    Then I see the same "check your email" message
    And no email is sent

  @pending
  Scenario: A reset link only works once
    Given I have reset my password using a reset link
    When I open the same reset link again
    Then I am told the link has expired

  # ---------- Log out and protected pages ----------

  @pending
  Scenario: Log out
    Given I am logged in
    When I log out
    Then I am taken to the login page
    And opening my dashboard takes me back to the login page

  @pending
  Scenario: Protected pages need a login
    Given I am not logged in
    When I open my dashboard
    Then I am taken to the login page

  # ---------- Not in this release ----------
  # Google sign-in: needs a Google Cloud OAuth app set up first. Planned after launch.
  # Two-step login (authenticator app): code exists from Base44 but was never switched on.
