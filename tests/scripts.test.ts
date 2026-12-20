import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-listmonk.sh');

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
 * of this plugin has the builder's .ddev/config.listmonk.yaml and its serve script; `installed` says whether it was
 * built with --install (the site script, and the flag in the claim file).
 */
function project(kind: 'listmonk' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'listmonk-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'listmonk') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.listmonk.yaml'), `web_environment:\n  - LISTMONK_RELEASE=6.2.0\n  - LISTMONK_INSTALLED=${installed ? 'yes' : 'no'}\n`);
    fs.writeFileSync(path.join(dir, '.ddev', 'listmonk-serve.sh'), '#!/usr/bin/env bash\n');
    if (installed) {
      fs.mkdirSync(path.join(dir, 'bin'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'bin', 'site.mjs'), '');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'listmonk');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: administrator, editor and viewer, by role, with the shared test password', () => {
  const p = project('listmonk');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const r = bash('set_listmonk_users ; echo "${users[*]}" ; echo "$user_editor_mail $user_editor_role" ; echo "$user_viewer_role" ; echo "$user_administrator_password"', env);
  assert.strictEqual(r.status, 0, r.stderr);
  const [list, editor, viewer, password] = r.stdout.trim().split('\n');
  assert.strictEqual(list, 'administrator editor viewer');
  assert.strictEqual(editor, 'editor@example.com Webship editor');
  assert.strictEqual(viewer, 'Webship viewer');
  assert.strictEqual(password, 'dD.123123ddd', 'the workspace\'s shared test password');
});

test('the core\'s tools add and remove the accounts through the site script, and never print the password', () => {
  const p = project('listmonk');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  const add = bash('listmonk_wait() { return 0 ; } ; set_listmonk_users ; add_listmonk_users', env);
  assert.strictEqual(add.status, 0, add.stderr + add.stdout);
  assert.match(add.stdout, /User name: editor/);
  assert.doesNotMatch(add.stdout, /dD\.123123ddd/, 'the password is not printed');
  assert.match(fs.readFileSync(log, 'utf8'), /node --no-warnings bin\/site\.mjs accounts/);
  const mode = fs.statSync(path.join(p.dir, '.site-password')).mode & 0o777;
  assert.strictEqual(mode, 0o600, 'the password file is its owner\'s only');
  const cancel = bash('set_listmonk_users ; distribution_name=listmonk ; declare -f cancel_${distribution_name}_users > /dev/null && cancel_${distribution_name}_users', env);
  assert.strictEqual(cancel.status, 0, cancel.stderr);
  assert.doesNotMatch(cancel.stdout, /User name: administrator/, 'the first account stays');
  assert.match(fs.readFileSync(log, 'utf8'), /bin\/site\.mjs cancel/);
});

test('a site built without --install has no first account: the tools say so', () => {
  const p = project('listmonk', false);
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const add = bash('set_listmonk_users ; add_listmonk_users', env);
  assert.notStrictEqual(add.status, 0);
  assert.match(add.stdout, /built without --install/);
});

test('the builder refuses a release that is not one, a bad name, and --add-users alone, before it changes anything', () => {
  const p = project('listmonk');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} listmonk_build`, { ...env, PROJECT_NAME: 'site2', SERVER_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release of the server such as 6\.2\.0/);
  const name = bash(`${fn} listmonk_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  const users = bash(`${fn} listmonk_build`, { ...env, PROJECT_NAME: 'site3', ADD_USERS: 'yes', INSTALL: 'no' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  for (const r of [tag, name, users]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the container overlay serves the server with the project\'s database, and says whether it was installed', () => {
  for (const installed of ['yes', 'no']) {
    const p = project('listmonk', false);
    const r = bash(`listmonk_write_ddev_config "${p.dir}" 6.2.0 ${installed}`);
    assert.strictEqual(r.status, 0, r.stderr);
    const config = fs.readFileSync(path.join(p.dir, '.ddev', 'config.listmonk.yaml'), 'utf8');
    assert.match(config, /- name: listmonk\n    command: "bash \/var\/www\/html\/\.ddev\/listmonk-serve\.sh"/);
    assert.match(config, /LISTMONK_RELEASE=6\.2\.0/);
    assert.match(config, new RegExp(`LISTMONK_INSTALLED=${installed}`));
    assert.match(config, /LISTMONK_db__database=db/);
    const serve = fs.readFileSync(path.join(p.dir, '.ddev', 'listmonk-serve.sh'), 'utf8');
    assert.match(serve, /exec bin\/listmonk --config ''/);
    const r2 = spawnSync('bash', ['-n', path.join(p.dir, '.ddev', 'listmonk-serve.sh')], { encoding: 'utf8' });
    assert.strictEqual(r2.status, 0, r2.stderr);
  }
});

test('the testing hook adds the packs, the tags, the users registry, the mail catcher, the ignored line and the address, once', () => {
  const p = project('listmonk');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_listmonk "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/listmonk-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/mailpit-steps\/tests\/step-definitions\/\*\*\/\*\.js',\n\s+'node_modules\/@webship-js\/listmonk-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the email pack, then the pack, after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/, 'the must-fail assertions are out of a normal run');
  assert.match(cucumber, /editor: \{ username: 'editor', password: process\.env\.SITE_PASSWORD \|\| 'dD\.123123ddd', email: 'editor@example\.com' \},/, 'the users registry');
  assert.match(cucumber, /administrator: \{ username: 'administrator', .*isAdmin: true \},/);
  assert.match(cucumber, /mail: \{ url: process\.env\.MAIL_URL \|\| 'https:\/\/site1\.ddev\.site:8026'/, 'the mail catcher');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  assert.match(cucumber, /javascript: \{ mode: 'warn', levels: \['error'\], ignore: '403 /, 'the console line to ignore, in a javascript block of its own');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I am a logged in user with the "editor" user/, 'a first feature');
  const again = bash(`testing_configure_listmonk "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook adds the console line to ignore to a javascript block, as a regular expression that matches it', () => {
  const p = project('listmonk');
  const src = SCAFFOLD.replace("launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',", "launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',\n      javascript: { mode: 'warn', levels: ['error'] },");
  fs.writeFileSync(path.join(p.dir, 'cucumber.js'), src);
  const r = bash(`testing_configure_listmonk "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  const m = cucumber.match(/javascript: \{ ignore: '([^']+)',/);
  assert.ok(m, 'the ignore is in the javascript block');
  const re = new RegExp(eval(`'${m![1]}'`));
  assert.ok(re.test('Failed to load resource: the server responded with a status of 403 (Forbidden) @ https://site1.ddev.site/api/events?type=error'));
  assert.ok(!re.test('Failed to load resource: the server responded with a status of 409 (Conflict) @ https://site1.ddev.site/api/subscribers'));
});

test('a site built without --install: the hook says its first feature needs the accounts', () => {
  const p = project('listmonk', false);
  const r = bash(`testing_configure_listmonk "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.stdout, /built without --install/);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_listmonk "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});

test('cancel_listmonk_users is found by the core\'s name (workspace#1154: the plugin\'s name has no dash)', () => {
  const r = bash('fn="listmonk" ; declare -f "cancel_${fn//-/_}_users" > /dev/null && declare -f "cancel_listmonk_users" > /dev/null && echo both');
  assert.strictEqual(r.stdout.trim(), 'both');
});
