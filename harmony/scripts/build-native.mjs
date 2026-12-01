import { existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const target = process.argv[2] ?? 'har';
if (!['har', 'catalog', 'local-test'].includes(target)) {
  throw new Error('Expected har, catalog, or local-test');
}
const studio = process.env.DEVECO_STUDIO_HOME ?? '/Applications/DevEco-Studio.app';
const contents = studio.endsWith('/Contents') ? studio : join(studio, 'Contents');
function onPath(name) {
  return (process.env.PATH ?? '').split(':').map(directory => join(directory, name)).find(existsSync);
}
const sdk = process.env.DEVECO_SDK_HOME ?? process.env.OHOS_SDK_HOME ?? join(contents, 'sdk');
const hvigor = process.env.HVIGORW_BIN ??
  [join(contents, 'tools/hvigor/bin/hvigorw.js'), join(contents, 'tools/hvigor/bin/hvigorw'), onPath('hvigorw')]
    .find(path => path && existsSync(path));
const ohpm = process.env.OHPM_BIN ??
  [join(contents, 'tools/ohpm/bin/ohpm'), onPath('ohpm')].find(path => path && existsSync(path));
const issues = [];
if (!existsSync(sdk)) issues.push('HarmonyOS SDK not found; set DEVECO_SDK_HOME');
if (!hvigor || !existsSync(hvigor)) issues.push('Hvigor wrapper not found; set HVIGORW_BIN or DEVECO_STUDIO_HOME');
if (!ohpm || !existsSync(ohpm)) issues.push('OHPM not found; set OHPM_BIN or DEVECO_STUDIO_HOME');
if (issues.length) {
  console.error(JSON.stringify({ status: 'blocked', target, issues,
    nativeCompilation: 'not-run', deviceVerification: 'not-run',
    declaredBaseline: 'HarmonyOS API 12; installed SDK compatibility has not been verified' }, null, 2));
  process.exitCode = 2;
} else {
  const environment = { ...process.env, DEVECO_SDK_HOME: sdk };
  const install = spawnSync(ohpm, ['install', '--all'], { cwd: root, env: environment, stdio: 'inherit' });
  if (install.error) throw install.error;
  if (install.status !== 0) {
    process.exitCode = install.status ?? 1;
  } else {
    const argumentsForTarget = target === 'local-test' ? ['test', '-p', 'module=theme', '-p', 'coverage=false'] :
      [target === 'har' ? 'assembleHar' : 'assembleHap', '--mode', 'module', '-p', 'product=default',
        '-p', `module=${target === 'har' ? 'theme' : 'catalog'}@default`, '-p', 'buildMode=debug', '--no-daemon'];
    const command = hvigor.endsWith('.js') ? process.execPath : hvigor;
    const args = hvigor.endsWith('.js') ? [hvigor, ...argumentsForTarget] : argumentsForTarget;
    const built = spawnSync(command, args, { cwd: root, env: environment, stdio: 'inherit' });
    if (built.error) throw built.error;
    process.exitCode = built.status ?? 1;
  }
}
