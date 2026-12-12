import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-tooljet.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A site
 * of this plugin has the builder's .ddev/config.tooljet.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'tooljet' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'tooljet-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'tooljet') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.tooljet.yaml'), `web_environment:\n  - TOOLJET_SERVICE=http://tooljet\n  - TOOLJET_VERSION=v4.0.13-lts\n  - TOOLJET_URL=https://site1.ddev.site\n  - TOOLJET_INSTALLED=${installed}\n`);
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'tooljet');
  fs.mkdirSync(plugin, { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/app/tooljet-site.py', 'scripts/app/webship-orders.json']) {
    fs.copyFileSync(path.join(PKG, f), path.join(plugin, path.basename(f)));
  }
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines; what a command
 * gets on its standard input is recorded apart (DDEV_STDIN), the health check answers.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *tooljet-site.py*) cat >> "${DDEV_STDIN:-/dev/null}" ; echo "  builder@example.com: builder of Webship" ;;',
    '    *api/health*) echo \'{"status":"healthy","version":"4.0.13-ce-lts"}\' ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator, a builder and an end-user, each with its role, at example addresses', () => {
  const r = bash('set_tooljet_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'builder', 'enduser']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['Admin', 'Builder', 'End-user']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts are made by the site script in the web container, the password on its standard input and never on a command line', () => {
  const p = project('tooljet');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_tooljet_users ; add_tooljet_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.ok(fs.existsSync(path.join(p.dir, '.ddev', 'tooljet-site.py')), 'the site script is in the project, where the web container reads it');
  assert.ok(fs.existsSync(path.join(p.dir, '.ddev', 'webship-orders.json')), 'with the test app it imports');
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec MAILPIT_URL=http:\/\/localhost:8025 python3 \/var\/www\/html\/\.ddev\/tooljet-site\.py accounts https:\/\/site1\.ddev\.site/, 'the site script talks to the site at its own address, and reads the invitations from the mail catcher');
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.strictEqual(fs.readFileSync(stdin, 'utf8'), 'dD.123123ddd\n', 'the password on the standard input of the site script');
});

test('cancelling the default accounts runs the site script with cancel, and keeps the administrator', () => {
  const p = project('tooljet');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_tooljet_users ; cancel_tooljet_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /tooljet-site\.py cancel https:\/\/site1\.ddev\.site/);
  assert.doesNotMatch(r.stdout, /User name: administrator/, 'the first account stays');
});

test('a site built without --install has no default accounts: the tools say so and change nothing', () => {
  const p = project('tooljet', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_tooljet_users ; add_tooljet_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log) || !/tooljet-site\.py/.test(fs.readFileSync(log, 'utf8')));
});

test('the claim file, the service and the web server: where the site answers, its image, its cap, its address, the pass-on', () => {
  const p = project('tooljet');
  const r = bash(`tooljet_write_ddev_config "${p.dir}" v4.0.13-lts https://mysite.ddev.site true`);
  assert.strictEqual(r.status, 0, r.stderr);
  const claim = fs.readFileSync(path.join(p.dir, '.ddev', 'config.tooljet.yaml'), 'utf8');
  assert.match(claim, /^  - TOOLJET_SERVICE=http:\/\/tooljet$/m);
  assert.match(claim, /^  - TOOLJET_URL=https:\/\/mysite\.ddev\.site$/m);
  assert.match(claim, /^  - TOOLJET_INSTALLED=true$/m);
  const compose = fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.tooljet.yaml'), 'utf8');
  assert.match(compose, /image: tooljet\/tooljet-ce:v4\.0\.13-lts/);
  assert.match(compose, /mem_limit: 3g/);
  assert.match(compose, /TOOLJET_HOST=https:\/\/mysite\.ddev\.site/);
  assert.match(compose, /container_name: ddev-\$\{DDEV_SITENAME\}-tooljet/, 'a service of the project, removed with it');
  const keys = fs.readFileSync(path.join(p.dir, '.ddev', 'tooljet.env'), 'utf8');
  assert.match(keys, /^LOCKBOX_MASTER_KEY=[0-9a-f]{64}$/m, 'the keys made for this site');
  assert.strictEqual(fs.statSync(path.join(p.dir, '.ddev', 'tooljet.env')).mode & 0o077, 0, 'readable by its owner only');
  const nginx = fs.readFileSync(path.join(p.dir, '.ddev', 'nginx_full', 'nginx-site.conf'), 'utf8');
  assert.match(nginx, /proxy_pass http:\/\/tooljet:80;/);
  const base = bash(`cd "${p.dir}" && tooljet_base_url .`);
  assert.strictEqual(base.stdout.trim(), 'https://mysite.ddev.site');
});

test('the builder refuses a release that is not a tag, a bad name, and --add-users without --install, before it changes anything', () => {
  const p = project('tooljet');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} tooljet_build`, { ...env, PROJECT_NAME: 'site2', TOOLJET_VERSION: '4.0.13' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release tag of the official image such as v4\.0\.13-lts/);
  const users = bash(`${fn} tooljet_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} tooljet_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the testing hook adds the pack, the manager, the workspace and the users registry, once', () => {
  const p = project('tooljet');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_tooljet "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/tooljet-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/tooljet-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /manager: process\.env\.MANAGER \|\| 'administrator',/);
  assert.match(cucumber, /workspace: process\.env\.WORKSPACE \|\| 'Webship',/);
  assert.match(cucumber, /ignore: 'Failed to load resource: the server responded with a status of \(401\|403\|404\|451\)'/, 'the browser messages that are not the app\'s fault');
  assert.match(cucumber, /administrator: \{ email: process\.env\.CMS_ADMINISTRATOR_EMAIL \|\| 'administrator@example\.com', password: process\.env\.CMS_ADMINISTRATOR_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /enduser: \{ email: process\.env\.CMS_ENDUSER_EMAIL \|\| 'enduser@example\.com'/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /When I log in with the "builder" user/, 'a first feature');
  assert.match(first.stdout, /the default accounts are in the site \(administrator builder enduser\), with the test app Webship Orders/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_tooljet "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_tooljet "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
