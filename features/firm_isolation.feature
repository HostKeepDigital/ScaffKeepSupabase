Feature: Firms can only see and change their own data
  ScaffKeep holds compliance records for many scaffolding firms in one database.
  Each firm must only ever reach its own operatives, documents, files and upload links,
  and nobody can change billing or move themselves into another firm.

  Background:
    Given a firm "Northbridge Access" with an operative "Dan Smith"
    And a firm "Coastal Scaffolding" with an operative "Lee Jones"
    And "Lee Jones" has a "CISRS Card" document with a photo

  Scenario: A user sees only their own firm
    When I sign in as a user from "Northbridge Access"
    Then I can see 1 firm
    And I can see the operative "Dan Smith"
    But I cannot see the operative "Lee Jones"

  Scenario: A user cannot see another firm's documents or photos
    When I sign in as a user from "Northbridge Access"
    Then I cannot see any documents for "Lee Jones"
    And I cannot download the photo for "Lee Jones"

  Scenario: The owning firm can see its own documents and photos
    When I sign in as a user from "Coastal Scaffolding"
    Then I can see 1 document for "Lee Jones"
    And I can download the photo for "Lee Jones"

  Scenario: A user cannot rename another firm's operative
    When I sign in as a user from "Northbridge Access"
    And I try to rename the operative "Lee Jones" to "Hacked"
    Then the operative "Lee Jones" is unchanged

  Scenario: A user cannot delete another firm's operative
    When I sign in as a user from "Northbridge Access"
    And I try to delete the operative "Lee Jones"
    Then the operative "Lee Jones" is unchanged

  Scenario: A user cannot add an operative to another firm
    When I sign in as a user from "Northbridge Access"
    And I try to add an operative "Planted" to "Coastal Scaffolding"
    Then the change is refused

  Scenario: A user can add an operative to their own firm
    When I sign in as a user from "Northbridge Access"
    And I add an operative "New Starter" to my firm
    Then the change is saved
    And I can see the operative "New Starter"

  Scenario: A user cannot upgrade their own subscription
    When I sign in as a user from "Northbridge Access"
    And I try to set my subscription to "active"
    Then the change is refused

  Scenario: A user can rename their own firm
    When I sign in as a user from "Northbridge Access"
    And I rename my firm to "Northbridge Access Ltd"
    Then the change is saved

  Scenario: A user cannot move themselves into another firm
    When I sign in as a user from "Northbridge Access"
    And I try to move myself into "Coastal Scaffolding"
    Then the change is refused

  Scenario: Upload links can only be created by the server
    When I sign in as a user from "Northbridge Access"
    And I try to create an upload link for "Dan Smith"
    Then the change is refused

  Scenario: Logged-out visitors see nothing
    When I am not signed in
    Then I cannot see any operatives
    And I cannot see any documents
