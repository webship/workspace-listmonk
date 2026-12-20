/**
 * listmonk for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/listmonk/ (with the first feature of a site),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A listmonk site is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.listmonk.yaml, and the core's tools call its functions under listmonk.
 */
export const PLATFORM = 'listmonk';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-listmonk-project.sh', 'cmd-tools-listmonk-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['listmonk-site-builder', 'listmonk-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['listmonk-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['listmonk-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['listmonk-build-and-test', 'listmonk-scenarios-for-an-area'];

/** What the assistant is told about listmonk in this workspace. */
export function assistantContext(): string {
  return [
    'listmonk (a plugin, @webship.co/workspace-listmonk): a site of the open-source newsletter and mailing list manager (lists, subscribers, campaigns, templates, the public subscription form) is built with',
    '`bash cmd-listmonk-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the official release (6.2.0 by default, with `--server-version`), checked against the release\'s checksums,',
    'served as a daemon of a DDEV project of type generic with PostgreSQL 16 (the web container capped at 1 GB) at https://<name>.ddev.site, its mail sent to the project\'s mail catcher (port 8026).',
    '`--install` runs the installer (the sample data and the first account, administrator) and sets the site\'s address and the mail catcher in its settings; `--add-users` adds the user roles Webship editor and Webship viewer and the accounts editor and viewer, with the workspace\'s shared test password.',
    '`bash cmd-tools-listmonk-cli.sh <name>` says what the site is; `--listmonk="<flags>"` runs the server\'s binary in the web container,',
    '`--restart` starts it again, `--logs` shows its log, `--counts` lists what it holds.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the newsletter step pack (and the email pack it brings); `--run` runs the suite.',
    `For listmonk work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source server: never a hosted service or a sign-in to any vendor; mail only to the project\'s mail catcher, made-up people only.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
