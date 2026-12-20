Write and run the webship-js scenarios of one area of a listmonk site (lists, subscribers, campaigns, templates, the public form and its mails, the settings, users and roles), from the step pack's own phrases.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write and run the scenarios of <area> for the listmonk site <site> of this sites folder
# ~/workspace/<dev|test|sandboxes|demos> · https://<site>.ddev.site · container-based (DDEV by default)
# the area: <mailing lists|subscribers|campaigns|templates|the public form and its mails|the settings|users and roles>
# every phrase from the step packs or webship-js (the listmonk-scenarios skill lists them by area): never invent a step, never name the platform in a step phrase
# accounts come from the build: never create or delete one; what a scenario makes ("Webship test …", webship-…@example.com) it deletes at its end; mail only to the mail catcher
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-testing.sh <site>
   (once: webship-js, the step packs, the accounts, the mail catcher, the address)
2. Open the pages of the area in the Playwright MCP browser, in a tab of your own, logged in as the account the scenarios use; note the names, the labels of the fields, the messages the site gives and what the page shows while it loads or saves.
3. Write tests/features/<area>.feature from those notes: one scenario per behaviour.
4. bash cmd-tools-listmonk-cli.sh <site> --counts
5. bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<area>.feature
6. bash cmd-tools-testing.sh <site> --run --path tests/features/<area>.feature
7. Run it a second time, then bash cmd-tools-listmonk-cli.sh <site> --counts again: it must pass again, and the counts must match step 4.

If a scenario fails, read its message and its screenshot, look at the page again in the browser, then fix the scenario, not the step pack.
When the feature is green twice: the scenarios, the steps, and anything the site did that surprised you.
"""
```
