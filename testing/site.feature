Feature: The newsletter site answers, by role, and sends its mail to the mail catcher
  As the people who run the newsletters
  I want the login, the lists, a test mail and the public form to work
  So that I know the site is ready for the letters

  # It passes on a site built with --install --add-users (the sample data and the default accounts). Everything a
  # scenario makes is named "Webship test …" and removed at its end; mail goes only to the project's mail catcher.

  Scenario: Each account sees what its role allows
    Given I am a logged in user with the "editor" user
    Then the admin menu should offer "All campaigns"
    And the admin menu should not offer "Settings"
    Given I am a logged in user with the "administrator" user
    Then the admin menu should offer "Settings"

  Scenario: A mailing list made and deleted
    Given I am a logged in user with the "editor" user
    When I create the public double opt-in mailing list "Webship test Site news"
    Then the admin should confirm "\"Webship test Site news\" created"
    And the subscription form should offer the list "Webship test Site news"
    When I delete the mailing list "Webship test Site news"
    Then the list of mailing lists should not show "Webship test Site news"

  Scenario: A test mail of a campaign reaches the mail catcher
    Given I am a logged in user with the "editor" user
    When I create the campaign "Webship test Site letter" with the subject "Webship test: site letter" for the list "Default list"
    And I write the campaign content "Hello {{ .Subscriber.FirstName }}."
    And I send a test of the campaign to "john@example.com"
    Then the admin should confirm "Test message sent"
    And an email to "john@example.com" with the subject "Webship test: site letter" should arrive
    When I delete the campaign "Webship test Site letter"
    Then the list of campaigns should not show "Webship test Site letter"

  Scenario: The public subscription form offers the public lists only
    Given I am not logged in
    Then the subscription form should offer the list "Opt-in list"
    And the subscription form should not offer the list "Default list"
