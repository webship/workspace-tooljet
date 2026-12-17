# @webship.co/workspace-tooljet

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-tooljet) · [GitHub](https://github.com/webship/workspace-tooljet) · [Issues](https://github.com/webship/workspace-tooljet/issues) · [Releases](https://github.com/webship/workspace-tooljet/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

ToolJet for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real site
of the open-source low-code app builder in containers (its Community Edition from the official image
`tooljet/tooljet-ce`, at the current long-term release, as a service of the project, with its data in the project's
PostgreSQL), a tool that runs commands in the site's container, the default accounts in a workspace in their roles
and a test app made through the site's own setup and invitation API, the
[ToolJet step pack](https://github.com/webship/tooljet-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a ToolJet site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.tooljet.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
Keycloak plugin runs its server: a generic project with the platform's official image as a service, behind the
project's web server, with the project's PostgreSQL as its database.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-tooljet --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate tooljet --with-needs                        # plugins.tooljet in settings.yml
bash core/scripts/plugins.sh --install tooljet                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure tooljet                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require tooljet --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove tooljet` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-tooljet-project.sh`, `cmd-tools-tooljet-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `tooljet-site-builder`, `tooljet-tester` | `ai-agents/` |
| The skill `tooljet-scenarios` | `ai-skills/` |
| The command `/tooljet-test` | `ai-commands/` |
| The prompts `tooljet-build-and-test`, `tooljet-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate tooljet --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install tooljet
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its database and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official image is about 6 GB on disk, and a site uses about 0.7 GB of memory (its
container is capped at 3 GB). Start a site only with at least its peak plus 2 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-tooljet-project.sh` | The builder, in the Build list as **ToolJet (the Community Edition, with its test app)**, installed into every sites folder |
| `commands/cmd-tools-tooljet-cli.sh` | The run of a site: what the site is, a command in its container, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-tooljet.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_tooljet_users`, `add_tooljet_users`, `cancel_tooljet_users`, `testing_configure_tooljet`) |
| `scripts/args/arg-tooljet.sh`, `arg-tooljet-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/tooljet-site.py` | The step pack's site script: the first account, the accounts (activated with the invitations the site mails to the project's mail catcher) and the test app, the counts and the tidy of a site through its own API, run in the web container, the password on its standard input |
| `scripts/app/webship-orders.json` | The test app "Webship Orders" (the step pack's own), which the site script imports and releases |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/tooljet-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/tooljet-tester.md` | The agent that writes and runs scenarios with the ToolJet step pack |
| `ai/skills/tooljet-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/tooljet-test.md` | The slash command `/tooljet-test <site>`: set up, match every step, run, report |
| `ai/prompts/tooljet-build-and-test.md`, `tooljet-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about ToolJet here |
| `features/tooljet.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

A ToolJet site is a Node.js server with its editor, which keeps its data in PostgreSQL, and DDEV has no project type
for it. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | ToolJet |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --database=postgres:16`: the web server passes every request on to the site's service (`.ddev/nginx_full/nginx-site.conf`), with the upgrade its live connections need |
| Recognised by | The DDEV project type | The file `.ddev/config.tooljet.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The official image `tooljet/tooljet-ce:<release>` as the service `tooljet` with `postgrest/postgrest` beside it for its built-in database (`.ddev/docker-compose.tooljet.yaml`), capped at 3 GB, the check for updates and the telemetry off, its mail to the project's mail catcher; its keys made once per build in `.ddev/tooljet.env`, readable by its owner only |
| Getting the code | `wp core download` | The image: nothing is built |
| Install | `wp core install` | `--install`: the first account and the workspace Webship through the site's own setup API |
| Database | The container tool's | The container tool's PostgreSQL: the site makes its databases `tooljet` and `tooljet_db` and runs its migrations on the first start |
| Accounts | WP-CLI | The site's invitation API, by a script in the web container (the password on its standard input), which activates each account with the invitation the site mails to the project's mail catcher |
| Removing it | `ddev delete` | The same, and the database goes with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`tooljet`) |

No public domain, no hosted service, no paid edition, licence key or trial, and no account anywhere: the site answers
at `https://<name>.ddev.site` through the container tool's router.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of ToolJet (the build makes them with its own tools).

| User | Role in ToolJet | What they can do |
| --- | --- | --- |
| `administrator` | Admin | Workspace, users, everything |
| `builder` | Builder | Builds and releases apps |
| `enduser` | End-user | Uses released apps |

Roles as ToolJet documents them: https://docs.tooljet.com/docs/user-management/role-based-access/user-roles

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-tooljet-project.sh tooljetsite --install --add-users                                   # the current release, v4.0.13-lts
bash cmd-tooljet-project.sh tooljetsite --tooljet-version v4.0.13-lts --install --add-users    # a release of the official image
bash cmd-tooljet-project.sh tooljetbare                                                         # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site's first account, `administrator@example.com`, Admin of the workspace Webship, made through its setup API. Without it the site comes as it is, and the browser shows its setup page |
| `--add-users` | With `--install`: the accounts builder and enduser in Webship in their roles, and the test app Webship Orders, released at `/applications/webship-orders` |
| `--tooljet-version <vX.Y.Z-lts>` | The release tag of the official image, `v4.0.13-lts` (the current long-term one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://tooljetsite.ddev.site`, its mail catcher at `https://tooljetsite.ddev.site:8026`. A
project of the same name is deleted first, with its database.

A build takes about two minutes once the image is on the machine (pulling it the first time takes longer); the site
then uses about 0.7 GB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site at a
time on a machine others use.

### Work on a site

```bash
bash cmd-tools-tooljet-cli.sh tooljetsite                                    # release, addresses, accounts
bash cmd-tools-tooljet-cli.sh tooljetsite --exec "npm run db:migrate:prod"   # a command in the site's container (/app/server)
bash cmd-tools-tooljet-cli.sh tooljetsite --exec "node --version"           # the Node.js of the site's server
bash cmd-tools-tooljet-cli.sh tooljetsite --restart                          # restart the project and wait for the site
bash cmd-tools-tooljet-cli.sh tooljetsite --logs                             # the end of the site's log
bash cmd-tools-tooljet-cli.sh tooljetsite --counts                           # what the site holds: workspaces, apps, users
bash cmd-tools-tooljet-cli.sh tooljetsite --tidy                             # remove what a stopped test run left
bash cmd-tools-tooljet-cli.sh tooljetsite --add-users                        # the default accounts and the test app
bash cmd-tools-tooljet-cli.sh tooljetsite --cancel-users                     # archive builder and enduser in the workspace
```

`--exec` runs in the site's container, in its server folder (`/app/server`): its npm scripts (the migrations, for
one) and any command of the image. Quote the whole command.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | the first account, Admin of Webship | `administrator` |
| `builder` | `builder@example.com` | Builder of Webship: builds and releases its apps | `builder` |
| `enduser` | `enduser@example.com` | End-user of Webship: uses its released apps | `enduser` |

Each account has the password of the workspace's other default lists and signs in with its email address. They are
made through the site's own invitation API, by the site script run in the web container (the password on its
standard input: never on a command line or in a file): the site mails each invitation to the project's mail catcher,
and the script activates the account with it. An account that is there already keeps its password; an archived one is
brought back. With them comes the test app Webship Orders (a form, a select, a table of orders, a dialog, two pages),
released.

The site has no way to delete an account: **cancel** archives builder and enduser in the workspace Webship; the first
account stays its Admin. They are for local sites and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh tooljetsite tooljet       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh tooljetsite tooljet
```

A site built without `--install` has no first account, and so no place for the default accounts: the tools say so and
change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh tooljetsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh tooljetsite --run            # run the suite in the container
bash cmd-tools-testing.sh tooljetsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a ToolJet site it also adds `@webship-js/tooljet-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the workspace of the test app, the browser messages that are not the app's fault (the
Community Edition's requests for features of the paid editions, which the browser logs as failed loads), the users
registry (the handles above, by their email addresses, overridable with `CMS_<HANDLE>_EMAIL` and
`CMS_<HANDLE>_PASSWORD`), the tags that keep the pack's assertions that must fail out of a normal run, and the site's
address in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has
none, and makes sure the default accounts and the test app are in a site with its first account once it answers again
(installing the webship-js add-on restarts the project, and the site with it). Run it again and it adds what is
missing and keeps what you changed.

Until `@webship-js/tooljet-steps` is on npm, give the testing setup its tarball (`npm pack` of the pack) with
`bash cmd-tools-testing.sh tooljetsite --add-steps <path to the tarball>`, then run the setup again.

A scenario of your own reads like this one, from the step pack's phrases (the skill `tooljet-scenarios` lists them
by area):

```gherkin
Feature: The orders app
  Scenario: A user finds an order and opens its details
    Given I am a logged in user with the "enduser" user
    And I am using the app "Webship Orders"
    When I search the app table for "Delta"
    And I select the app table row with "Delta Wear"
    And I press the app button "Order details"
    Then the app should show the dialog "Customer: Delta Wear"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `tooljet-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `tooljet-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `tooljet-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test app |
| Command | `/tooljet-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `tooljet-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `tooljet-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh tooljet-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh tooljet-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh tooljet-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/tooljet.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## License

ISC, see [LICENSE](LICENSE).
