# @webship.co/workspace-listmonk

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-listmonk) · [GitHub](https://github.com/webship/workspace-listmonk) · [Issues](https://github.com/webship/workspace-listmonk/issues) · [Releases](https://github.com/webship/workspace-listmonk/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

listmonk for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
listmonk site in containers (the open-source newsletter and mailing list manager from its official release, checked
against the release's checksums, with a PostgreSQL database and the project's mail catcher; with `--install` its sample
data, the first account and the settings the step pack needs, with `--add-users` the accounts `editor` and `viewer` in
their roles), a tool that runs the server's binary, a restart, the log and the counts on a site, the
[newsletter step pack](https://github.com/webship/listmonk-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

<p align="center"><img src="https://raw.githubusercontent.com/webship/listmonk-steps/2.0.x/assets/logo.svg" alt="listmonk logo" width="96"></p>

The workspace is container-based (DDEV by default): a site is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of its own
(`.ddev/config.listmonk.yaml`), so the Tests menu of the row asks the plugin for its test users (see
[Accounts](#accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its server the way the
workspace's other single-binary plugins run their apps: a generic project whose web container serves the release as a
daemon, here with the project's PostgreSQL database.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-listmonk --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate listmonk --with-needs                        # plugins.listmonk in settings.yml
bash core/scripts/plugins.sh --install listmonk                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure listmonk                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require listmonk --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove listmonk` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-listmonk-project.sh`, `cmd-tools-listmonk-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `listmonk-site-builder`, `listmonk-tester` | `ai-agents/` |
| The skill `listmonk-scenarios` | `ai-skills/` |
| The command `/listmonk-test` | `ai-commands/` |
| The prompts `listmonk-build-and-test`, `listmonk-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate listmonk --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install listmonk
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the download of the release (checked against its checksums), npm (which fetches the site script from the step pack's
package), the installer and the server run in the web container, the database in the project's PostgreSQL container.
The plugin asks for no command of its own on the machine. Its sites run on DDEV, the workspace's default runtime; the
builder does not offer the other runtimes of the workspace yet.

A site is a web container with Node.js 24 (for the site script), capped at 1 GB (the server takes about 50 MB), and a
PostgreSQL 16 container capped at 512 MB. Its mail goes to the mail catcher every DDEV web container has, whose inbox
answers at port 8026 of the site's address: mail never leaves the project.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-listmonk-project.sh` | The builder, in the Build list as **listmonk (newsletters and mailing lists, with its sample data)**, installed into every sites folder |
| `commands/cmd-tools-listmonk-cli.sh` | The run of a site: what it is, its binary, a restart, its log, what it holds |
| `scripts/functions/fun-listmonk.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_listmonk_users`, `add_listmonk_users`, `cancel_listmonk_users`, `testing_configure_listmonk`) |
| `scripts/args/arg-listmonk.sh`, `arg-listmonk-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/listmonk-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/listmonk-tester.md` | The agent that writes and runs scenarios with the newsletter step pack |
| `ai/skills/listmonk-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/listmonk-test.md` | The slash command `/listmonk-test <site>`: set up, match every step, run, report |
| `ai/prompts/listmonk-build-and-test.md`, `listmonk-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about listmonk here |
| `features/listmonk.feature` | Scenarios for the dashboard's own browser suite |

The site script (`site/bin/site.mjs` of `@webship-js/listmonk-steps`: the settings, the roles and accounts, the
counts) is not copied here: the builder takes it from the step pack's package at the release line it pins (`^2.0.0`),
so the site the workspace builds is the one the pack's CI proves. `LISTMONK_STEPS_SOURCE=<a package tarball or a
checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

DDEV has no project type for listmonk. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | listmonk |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, with `--database=postgres:16` |
| Recognised by | The DDEV project type | The file `.ddev/config.listmonk.yaml`: the server as a daemon of the web container, the router's port, its settings from the environment (the project's database), the release, and the plugin's claim on the project |
| Getting the code | `wp core download` | The official release for the container's architecture, checked against its checksums (only `listmonk` is kept) |
| Install | `wp core install` | `listmonk --install` (tables, sample data, the first account), then the site script: the site's address and the mail catcher in its settings |
| Database | MariaDB | PostgreSQL 16 |
| Accounts | WP-CLI | The site's own API, through the site script (the password through a file only its owner reads) |
| Mail | The mail catcher | The same: the first mail server of the settings points at it, every other one is off |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core asks the plugin's list (`listmonk`) |

No public domain and no account anywhere: the site answers at `https://<name>.ddev.site` through the container tool's
router. listmonk is under the AGPL-3.0 licence; the plugin runs its release unchanged and ships none of its code.

## Accounts

`set_listmonk_users` lists the default accounts, with the workspace's shared test password:

| Handle | Role |
| --- | --- |
| `administrator` | Super Admin: the first account, made by the installer (`--install`) |
| `editor` | `Webship editor`: lists, subscribers (with the import), campaigns (with sending), templates, media; no settings, no users |
| `viewer` | `Webship viewer`: reads lists, subscribers, campaigns and templates |

**Add the test users** of the row's Tests menu (and `bash cmd-tools-add-users.sh listmonksite listmonk`) makes the two
roles and the accounts `editor` and `viewer` (an account that is there stays); **Cancel the test users** (and
`bash cmd-tools-cancel-users.sh listmonksite listmonk`) deletes `editor` and `viewer`; the first account and the roles
stay. `--add-users` of the builder does the same as Add, right after the install. The password is never printed and
never on a command line.

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-listmonk-project.sh listmonksite --install --add-users     # the current release, 6.2.0, set up for the step pack
bash cmd-listmonk-project.sh listmonksite --install                 # the first account only
bash cmd-listmonk-project.sh listmonkbare                           # no account: the first page asks for the first administrator
```

| Flag | What it does |
| --- | --- |
| `--install` | `listmonk --install`: the tables, the sample data (two lists, two made-up subscribers at example.com, a campaign, the templates) and the first account `administrator`; then the site's address, a made-up sender and the project's mail catcher in the settings |
| `--add-users` | With `--install`: the user roles `Webship editor` and `Webship viewer`, and the accounts `editor` and `viewer` |
| `--server-version <X.Y.Z>` | The release of the server, `6.2.0` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://listmonksite.ddev.site/admin`, its mail at `https://listmonksite.ddev.site:8026`. A
project of the same name is deleted first. A build takes a few minutes (the containers, the release of about 10 MB,
the site script from npm).

### Work on a site

```bash
bash cmd-tools-listmonk-cli.sh listmonksite                          # release, address, mail, served, what it holds
bash cmd-tools-listmonk-cli.sh listmonksite --listmonk="--version"   # flags of the server's binary, in the web container
bash cmd-tools-listmonk-cli.sh listmonksite --restart                # the server started again
bash cmd-tools-listmonk-cli.sh listmonksite --logs                   # the end of the web container's log
bash cmd-tools-listmonk-cli.sh listmonksite --counts                 # lists, subscribers, campaigns, templates, users, roles
```

A value of `--listmonk` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of
its own.

### Test a site

```bash
bash cmd-tools-testing.sh listmonksite                  # webship-js, the step packs, the accounts, the mail catcher, a first feature
bash cmd-tools-testing.sh listmonksite --run            # run the suite in the container
bash cmd-tools-testing.sh listmonksite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a site it also adds `@webship-js/listmonk-steps` to
`package.json`, lists the email pack's (`@webship-js/mailpit-steps`, which the pack brings) and its step definitions in
`cucumber.js` after webship-js's own, writes the users registry of the default accounts, the mail catcher's address,
the tags that keep the pack's assertions that must fail out of a normal run, the one console line to ignore (the admin
asks for the server's error events, which an editor or a viewer is refused) and the site's address in place of the
starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has none. Run it again and
it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `listmonk-scenarios` lists them by
area):

```gherkin
Feature: The double opt-in
  Scenario: A reader subscribes and confirms by mail
    Given I am not logged in
    When I subscribe "webship-reader-1@example.com" named "Webship Reader" to the list "Opt-in list"
    Then an email to "webship-reader-1@example.com" with the subject "Confirm subscription" should arrive
    When I open the newest email to "webship-reader-1@example.com" with the subject "Confirm subscription"
    And I follow the link "Confirm subscription" in the email
    And I confirm the subscription
    Then the public page "Confirmed" should say "Subscribed successfully."
    Given I am a logged in user with the "editor" user
    When I delete the subscriber "webship-reader-1@example.com"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `listmonk-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `listmonk-tester` | Set the testing stack up, look at the site in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never writes a platform name into a step phrase |
| Skill | `listmonk-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found on a real site, and three features that pass on a site with the default accounts |
| Command | `/listmonk-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `listmonk-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `listmonk-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh listmonk-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh listmonk-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh listmonk-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step packs and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/listmonk.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
