import { existsSync, readdirSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const target = process.argv[2] ?? 'har';
if (!['har', 'elements', 'catalog', 'glass-preview', 'local-test'].includes(target)) {
  throw new Error('Expected har, elements, catalog, glass-preview, or local-test');
}
const studio = process.env.DEVECO_STUDIO_HOME ?? '/Applications/DevEco-Studio.app';
const contents = studio.endsWith('/Contents') ? studio : join(studio, 'Contents');
function onPath(name) {
  return (process.env.PATH ?? '').split(':').map(directory => join(directory, name)).find(existsSync);
}
function cliRoot(path) {
  return [path, join(path, 'command-line-tools')]
    .find(candidate => existsSync(join(candidate, 'bin/hvigorw')) && existsSync(join(candidate, 'bin/ohpm')));
}
const userTools = join(homedir(), '.harmony');
const cachedTools = existsSync(userTools) ? readdirSync(userTools)
  .filter(name => name.startsWith('command-line-tools-'))
  .sort((a, b) => b.localeCompare(a, undefined, { numeric: true }))
  .map(name => join(userTools, name)) : [];
const cli = [process.env.HARMONY_COMMAND_LINE_TOOLS_HOME, ...cachedTools]
  .filter(Boolean).map(cliRoot).find(Boolean);
const sdk = process.env.DEVECO_SDK_HOME ?? process.env.OHOS_SDK_HOME ?? process.env.HOS_SDK_HOME ??
  [join(contents, 'sdk'), cli && join(cli, 'sdk')].find(path => path && existsSync(path));
const hvigor = process.env.HVIGORW_BIN ??
  [join(contents, 'tools/hvigor/bin/hvigorw.js'), join(contents, 'tools/hvigor/bin/hvigorw'),
    cli && join(cli, 'bin/hvigorw'), onPath('hvigorw')]
    .find(path => path && existsSync(path));
const ohpm = process.env.OHPM_BIN ??
  [join(contents, 'tools/ohpm/bin/ohpm'), cli && join(cli, 'bin/ohpm'), onPath('ohpm')]
    .find(path => path && existsSync(path));
const issues = [];
if (!sdk || !existsSync(sdk)) issues.push('HarmonyOS SDK not found; set DEVECO_SDK_HOME or HARMONY_COMMAND_LINE_TOOLS_HOME');
if (!hvigor || !existsSync(hvigor)) issues.push('Hvigor wrapper not found; set HVIGORW_BIN or DEVECO_STUDIO_HOME');
if (!ohpm || !existsSync(ohpm)) issues.push('OHPM not found; set OHPM_BIN or DEVECO_STUDIO_HOME');
if (issues.length) {
  console.error(JSON.stringify({ status: 'blocked', target, issues,
    nativeCompilation: 'not-run', deviceVerification: 'not-run',
    declaredBaseline: 'HarmonyOS API 12; installed SDK compatibility has not been verified' }, null, 2));
  process.exitCode = 2;
} else {
  const environment = { ...process.env, DEVECO_SDK_HOME: sdk };
  if (cli) {
    environment.PATH = [join(cli, 'tool/node/bin'), join(cli, 'bin'), environment.PATH ?? ''].join(':');
  }
  if (!environment.JAVA_HOME) {
    const jdks = join(userTools, 'jdks');
    const versions = existsSync(jdks) ? readdirSync(jdks, { withFileTypes: true })
      .filter(entry => entry.isDirectory()).map(entry => entry.name)
      .sort((a, b) => b.localeCompare(a, undefined, { numeric: true })) : [];
    for (const version of versions) {
      const parent = join(jdks, version);
      const home = readdirSync(parent).map(name => join(parent, name, 'Contents/Home'))
        .find(path => existsSync(join(path, 'bin/java')));
      if (home) { environment.JAVA_HOME = home; break; }
    }
  }
  const install = spawnSync(ohpm, ['install', '--all'], { cwd: root, env: environment, stdio: 'inherit' });
  if (install.error) throw install.error;
  if (install.status !== 0) {
    process.exitCode = install.status ?? 1;
  } else {
    const argumentsForTarget = target === 'local-test' ? ['test', '-p', 'module=theme', '-p', 'coverage=false'] :
      [target === 'har' || target === 'elements' ? 'assembleHar' : 'assembleHap', '--mode', 'module', '-p', `product=${target === 'glass-preview' ? 'glassPreview' : 'default'}`,
        '-p', `module=${target === 'har' ? 'theme' : target === 'elements' ? 'elements' : target === 'glass-preview' ? 'glassPreview' : 'catalog'}@default`, '-p', 'buildMode=debug', '--no-daemon'];
    const command = hvigor.endsWith('.js') ? process.execPath : hvigor;
    const args = hvigor.endsWith('.js') ? [hvigor, ...argumentsForTarget] : argumentsForTarget;
    const built = spawnSync(command, args, { cwd: root, env: environment, stdio: 'inherit' });
    if (built.error) throw built.error;
    process.exitCode = built.status ?? 1;
  }
}
