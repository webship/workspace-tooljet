/**
 * ToolJet for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in
 * the sites folders, their functions and argparse under core/scripts/plugins/tooljet/ (with the site script that talks
 * to a site's own API, the test app it imports, and the first feature of a site), and its AI items (ai/ in this
 * package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list because it is a
 * cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What register() adds is what
 * the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A ToolJet site is a generic DDEV project: the plugin claims it with .ddev/config.tooljet.yaml,
 * and the core's tools call its functions under tooljet.
 */
export const PLATFORM = 'tooljet';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-tooljet-project.sh', 'cmd-tools-tooljet-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['tooljet-site-builder', 'tooljet-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['tooljet-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['tooljet-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['tooljet-build-and-test', 'tooljet-scenarios-for-an-area'];

/** What the assistant is told about ToolJet in this workspace. */
export function assistantContext(): string {
  return [
    'ToolJet (a plugin, @webship.co/workspace-tooljet): a site is built with',
    '`bash cmd-tooljet-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the low-code app builder\'s Community Edition from the official image tooljet/tooljet-ce (v4.0.13-lts by default, with `--tooljet-version`),',
    'as a service of a generic DDEV project capped at 3 GB (it uses about 0.7 GB; the image is about 6 GB on disk), with its data in the project\'s PostgreSQL, at https://<name>.ddev.site;',
    '`--install` makes its first account administrator@example.com (Admin of the workspace Webship);',
    '`--add-users` invites the accounts builder and enduser, each @example.com, into Webship in their roles (Builder, End-user),',
    'and imports the test app Webship Orders (a form, a select, a table, a dialog, two pages), released at /applications/webship-orders.',
    '`bash cmd-tools-tooljet-cli.sh <name>` says what the site is; `--exec "<command>"` runs a command in the site\'s container (its server\'s npm scripts),',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the ToolJet step pack; `--run` runs the suite.',
    `For ToolJet work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never use a paid edition, a licence key or a cloud account, and never sign in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
