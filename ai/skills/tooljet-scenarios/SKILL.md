---
name: tooljet-scenarios
description: Write webship-js scenarios for a ToolJet site of the Webship Workspace from phrases that exist — the ToolJet step pack's steps by area (the sign-in and its refusal, the account menu and the workspace settings, the dashboard and what each role may do with its apps, the workspaces, the users and their roles, the app builder with its components, properties, events, pages, versions and release, and a released app with its fields, buttons, messages, texts, selects, table, dialogs and pages), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test app. Use when writing or fixing a scenario for a ToolJet site, choosing a step for the app builder or an app, or turning a manual check of a role, a page or an app into a feature.
---

# tooljet-scenarios

Scenarios for a site built with the ToolJet plugin (`bash cmd-tooljet-project.sh <site> --install --add-users`,
the Community Edition with the workspace Webship and its test app Webship Orders) in a container-based workspace
(DDEV by default), tested with webship-js and `@webship-js/tooljet-steps` once `bash cmd-tools-testing.sh <site>`
set the project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "builder" user`: `administrator` (the first account, Admin of Webship),
  `builder` (Builder of Webship: builds and releases its apps) and `enduser` (End-user of Webship: uses its released
  apps). `Given I am not logged in` for a visitor.
- The accounts are made through the site's own invitation API (`cmd-tools-tooljet-cli.sh <site> --add-users`); a
  suite never creates or deletes one, and never writes a password: it logs in by the handle. An invitation is tested
  through its refusals only.

## Steps by area

| Area | Phrases |
| --- | --- |
| Session | `I log in with the "builder" user`, `I log in as "…" with the password "…"`, `the login should be refused with "Invalid credentials"`, `I should be logged in as "builder"`, `I should not be logged in`, `I sign out`, `I should see the sign-in form` |
| Menu and settings | `the account menu should offer "Workspace settings"`, `I open the workspace settings`, `the workspace settings should be open` / `refused`, `I open the app at "webship-orders"`, `the app "Webship Orders" should ask to sign in` |
| Dashboard | `I go to the dashboard`, `the dashboard should list the app "…"`, `I should be able to create apps`, `I should be able to edit the app "…"`, `I create the app "Webship test app"`, `I rename the app "…" to "…"`, `I delete the app "…"`, `I search the apps for "…"`, `the search should show the app "…"`, `I launch the app "…"`, `I edit the app "…"` |
| Workspaces | `the workspaces should include "Webship"`, `I try to create the workspace "Webship"`, `the workspace should be refused with "Workspace name already exists"` |
| Users | `I open the users of the workspace`, `the user "builder" should have the role "Builder"`, `the user "builder" should be "Active"`, `I search the users for "…"`, `the users should include "…"`, `I invite "not-an-email" to the workspace`, `the invitation should be refused with "Email is not valid"` |
| App builder | `I add the "Input" component to the page`, `I name the component "NameInput"`, `I select the component "…"`, `I set the "Label" property to "…"`, `the "Label" property should be "…"`, `I make the "On click" event show the success message "…"`, `the page should have the component "…"`, `the canvas should show "…"`, `I delete the component "…"`, `I add the page "Help" to the app`, `the app should have the page "Help"`, `I save the version "v1"`, `I release the version "v1"`, `the version "v1" should be released`, `I open the released app` |
| A released app | `I am using the app "Webship Orders"`, `I fill in the app field "Customer name" with "…"`, `the app field "…" should contain "…"`, `I press the app button "Say hello"`, `the app should show the message "…"`, `the app should show the text "…"`, `I choose "Shipped" in the app select "Status"`, `the app select "Status" should show "…"`, `I search the app table for "…"`, `the app table should show 1 row`, `the app table should show a row with "…"`, `I select the app table row with "…"`, `the selected app table row should have "…"`, `I sort the app table by "Total"`, `the app table column "Total" should read "…"`, `the app should show the dialog "…"`, `I go to the app page "About"`, `the app page "About" should be open`, `I open the editor of this app`, `the site should restrict the app` |

The pack's README lists every step with what it does; each step's JSDoc in its `tests/step-definitions/` gives five
ways to write it and what it says when it fails.

## A whole scenario

A builder builds a form, wires a button to it, saves and releases the version, and uses the released app:

```gherkin
Feature: Building and releasing
  Scenario: A builder builds a greeting form and releases it
    Given I am a logged in user with the "builder" user
    When I create the app "Webship test greeting"
    And I add the "Input" component to the page
    And I name the component "NameInput"
    And I set the "Label" property to "Your name"
    And I add the "Button" component to the page
    And I set the "Label" property to "Greet"
    And I make the "On click" event show the success message "Hi {{components.NameInput.value}}"
    And I save the version "v1"
    And I release the version "v1"
    And I open the released app
    And I fill in the app field "Your name" with "Webship"
    And I press the app button "Greet"
    Then the app should show the message "Hi Webship"
```

## Traps found on a real site

- A card offers "Edit" and "Launch" only while the pointer is over it; an End-user's card offers "Launch" only, and
  an End-user who opens an editor by its address gets "Restricted access". The pack's steps hover for you.
- "Launch" opens the released app in a new tab; the pack follows it in the same tab.
- A new app's version is a draft: save it (`I save the version "v1"`) before releasing it. A saved version is locked:
  the editor takes no change until a draft version is made from it.
- A text of a released app shows its value a moment after the page draws, and a message (a toast) stays a few
  seconds: the pack waits for the value and notes every message as it shows.
- The components of a released app are drawn in shadow roots: use the pack's app steps, not webship-js's `I fill in`
  or `I press`, inside a released app.
- A workspace's Admin cannot remove a workspace in this edition: a suite never creates one.
- The session is bound to one workspace at a time; the pack works in the workspace of the test app
  (`worldParameters.workspace`).

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in and out, refusals, the account menu and the workspace settings of each role, a visitor at a released app.
- [`examples/workspaces-and-editor.feature`](examples/workspaces-and-editor.feature): what each role may do with the apps, an app created, renamed and deleted, the search, the workspaces, the users and an invitation's refusals, a page built, saved and released.
- [`examples/app.feature`](examples/app.feature): the test app's field and message, table, select, dialog and pages.

Copy them into `tests/features/` of a project of a site built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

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
- **For ToolJet.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields, selects and buttons of an app).
