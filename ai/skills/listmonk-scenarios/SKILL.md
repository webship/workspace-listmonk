---
name: listmonk-scenarios
description: Write webship-js scenarios for a listmonk site in the Webship Workspace from phrases that exist — the newsletter step pack's steps by area (the login and what each role may see, the first-run form; mailing lists public or private, single or double opt-in; subscribers with attributes, blocklist and a CSV import; campaigns with content, template, preview, test mail, schedule, send, state and numbers; templates; the public subscription form and its opt-in mail read in the mail catcher; the settings and the mail servers; users and user roles), the traps found on a real site, and three features that pass on a site built with the default accounts. Use when writing or fixing a scenario for a newsletter site, choosing a step for a list, a subscriber or a campaign, or turning a manual check into a feature.
---

# listmonk-scenarios

Scenarios for a site built with the listmonk plugin (`bash cmd-listmonk-project.sh <site> --install --add-users`) in
a container-based workspace (DDEV by default), tested with webship-js and `@webship-js/listmonk-steps` (which brings
the email pack `@webship-js/mailpit-steps`) once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase
below exists in the packs or in webship-js; a scenario names no platform.

## Accounts and what a scenario leaves

The accounts come from the build: `administrator` (Super Admin), `editor` (lists, subscribers, campaigns, templates)
and `viewer` (reads only). Never create or delete an account in a suite. Name what a scenario makes "Webship test …"
(subscribers `webship-…@example.com`) and delete it at its end. Mail goes only to the project's mail catcher.

## The session and the roles

```gherkin
Given I am a logged in user with the "editor" user
Given I am not logged in
When I log in as "editor" with the password "not-the-right-one"
Then the login should be refused with "Invalid login or password"
Then I should be logged in as "editor"
When I log out through the account menu
Then I should not be logged in
Then the admin menu should offer "All campaigns"
Then the admin menu should not offer "Settings"
When I go to the "Settings" page of the admin
Then the admin should deny access with "permission denied: settings:get"
```

## Pages and messages

```gherkin
When I go to the "All lists" page of the admin
Then the admin page should be titled "Lists"
Then the admin page should count 2 items
Then the admin should confirm "\"Webship test News\" created"
Then the admin should refuse with "E-mail already exists."
```

## Mailing lists

```gherkin
When I create the public double opt-in mailing list "Webship test News" tagged "webship, news"
When I create the private single opt-in mailing list "Webship test Staff"
When I make the mailing list "Webship test News" private
When I search the mailing lists for "Webship test"
Then the list of mailing lists should show "Webship test News"
Then the mailing list "Webship test News" should be double opt-in
Then the mailing list "Default list" should have 1 subscriber
When I delete the mailing list "Webship test News"
```

## Subscribers

```gherkin
When I search the subscribers for "webship-test"
Then the list of subscribers should show "webship-test-1@example.com"
Then the subscriber "webship-test-1@example.com" should be unconfirmed on the list "Default list"
Then the subscriber "webship-test-1@example.com" should have the attribute "city" set to "Amman"
When I blocklist the subscriber "webship-test-1@example.com"
Then the subscriber "webship-test-1@example.com" should be blocklisted
When I delete the subscriber "webship-test-1@example.com"
When I import the subscribers of "subscribers.csv" into the list "Default list"
Then the import should have read "3 / 3" records
When I delete the subscribers found for "webship-import"
```

A subscriber is added with a table (`When I add the subscriber "…" with:` and the rows Name, Lists, Attributes,
Status, Preconfirm); after a refusal, `When I close the form without saving`.

## Campaigns and templates

```gherkin
When I create the campaign "Webship test Digest" with the subject "Webship test: digest" for the list "Default list"
When I write the campaign content "A made-up digest for {{ .Subscriber.FirstName }}."
When I choose the template "Default campaign template" for the campaign
When I preview the campaign
Then the mail preview should show "Unsubscribe"
When I close the mail preview
When I send a test of the campaign to "john@example.com"
When I schedule the campaign for "2030-12-25 10:00"
When I unschedule the campaign "Webship test Digest"
When I start the campaign "Webship test Digest"
Then the campaign "Webship test Digest" should be finished
Then the "Sent" count of the campaign "Webship test Digest" should be "1 / 1"
When I delete the campaign "Webship test Digest"
Then the list of templates should show "Default campaign template"
Then the template "Default campaign template" should be the default
```

A template is made with its HTML as a doc string: `When I create the campaign template "…" with the HTML:`.

## The public pages and the mails

```gherkin
When I go to the public subscription form
Then the subscription form should offer the list "Opt-in list"
When I subscribe "webship-optin-1@example.com" named "Webship Optin One" to the list "Opt-in list"
Then an email to "webship-optin-1@example.com" with the subject "Confirm subscription" should arrive
When I open the newest email to "webship-optin-1@example.com" with the subject "Confirm subscription"
When I follow the link "Confirm subscription" in the email
When I confirm the subscription
Then the public page "Confirmed" should say "Subscribed successfully."
When I unsubscribe from all mail on the preferences page
```

## Settings, users and roles

```gherkin
When I open the "SMTP" tab of the settings
Then the mail server 1 should be enabled
When I test the mail server 1 by sending to "webship-smtp@example.com"
When I open the "General" tab of the settings
Then the settings field "Site name" should hold "Mailing list"
Then the list of users should show "editor" with the role "Webship editor"
Then the user role "Webship editor" should allow "campaigns:send"
When I create the user role "Webship test Reader" allowing "lists:get_all, campaigns:get"
When I delete the user role "Webship test Reader"
```

## Traps found on a real site

- A settings save restarts the server for a few seconds: the step waits; the scenario carries `@js-off`.
- A refused action answers 4xx, which the browser logs: `@js-off` on that scenario.
- A test mail goes only to subscribers (`john@example.com` of the sample data).
- Open a mail before reading its text: `When I open the newest email to "…"`.
- Blocklisting unsubscribes from every list.

## Whole features

- [`examples/lists.feature`](examples/lists.feature): public and private lists, the public form, a search.
- [`examples/campaigns.feature`](examples/campaigns.feature): write, preview, test, schedule, send.
- [`examples/double-opt-in.feature`](examples/double-opt-in.feature): the public form, the opt-in mail, unsubscribe.

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For listmonk.** Start with `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock),
  `ch27-testing-spa.md` (a single-page app) and `ch10-authentication-authorization.md` (logging in by role, and what each role may see).
