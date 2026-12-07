# DRAFT for review. Scenarios tagged @pending are agreed but not built yet; CI skips them.

Feature: Old compliance records are deleted automatically
  ScaffKeep holds personal data (card photos, names, insurance details).
  Under UK GDPR it must not keep it longer than needed, so a daily clean-up
  deletes old documents and their photos. Each rule uses a 12 month period.
  Nothing is deleted from a document that is still current.

  Background:
    Given today is "2027-06-01"
    And a firm "Northbridge Access" with an operative "Dan Smith"

  # ---------- Rule 1: operatives who have left ----------

  @pending
  Scenario: Documents of an operative who left more than 12 months ago are deleted
    Given "Dan Smith" left the firm on "2026-05-31"
    And "Dan Smith" has a "CISRS Card" document with a photo
    When the daily clean-up runs
    Then the document and its photo are deleted

  @pending
  Scenario: Documents of an operative who left less than 12 months ago are kept
    Given "Dan Smith" left the firm on "2026-06-02"
    And "Dan Smith" has a "CISRS Card" document with a photo
    When the daily clean-up runs
    Then the document and its photo are kept

  # ---------- Rule 2: replaced documents ----------

  @pending
  Scenario: A document replaced more than 12 months ago is deleted
    Given "Dan Smith" has a "CISRS Card" document uploaded on "2025-01-10"
    And it was replaced by a newer "CISRS Card" document on "2026-05-31"
    When the daily clean-up runs
    Then the old document and its photo are deleted
    And the newer document is kept

  @pending
  Scenario: A document replaced less than 12 months ago is kept
    Given "Dan Smith" has a "CISRS Card" document uploaded on "2025-01-10"
    And it was replaced by a newer "CISRS Card" document on "2026-06-02"
    When the daily clean-up runs
    Then both documents are kept

  # ---------- Rule 3: long-expired documents ----------

  @pending
  Scenario: A document more than 12 months past its expiry date is deleted
    Given "Dan Smith" has a "CISRS Card" document that expired on "2026-05-31"
    When the daily clean-up runs
    Then the document and its photo are deleted

  @pending
  Scenario: A document less than 12 months past its expiry date is kept
    Given "Dan Smith" has a "CISRS Card" document that expired on "2026-06-02"
    When the daily clean-up runs
    Then the document and its photo are kept

  @pending
  Scenario: A document with no expiry date is not deleted by the expiry rule
    Given "Dan Smith" has a "RAMS" document with no expiry date
    When the daily clean-up runs
    Then the document and its photo are kept

  # ---------- Safety ----------

  @pending
  Scenario: The clean-up only touches documents that meet a rule
    Given "Dan Smith" has a current "CISRS Card" document expiring on "2028-01-01"
    And another firm has a document more than 12 months past its expiry date
    When the daily clean-up runs
    Then "Dan Smith"'s current document is kept
    And only the other firm's expired document is deleted

  @pending
  Scenario: Every deletion is logged without personal details
    Given "Dan Smith" has a "CISRS Card" document that expired on "2026-05-31"
    When the daily clean-up runs
    Then the clean-up log records 1 document deleted under "expired more than 12 months"
    And the log does not contain "Dan Smith"
