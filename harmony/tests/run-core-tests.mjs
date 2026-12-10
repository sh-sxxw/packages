import { mkdtemp, mkdir, readFile, readdir, writeFile, rm, copyFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

// Executes actual .ets logic through Node's TS transform. The scope adapter
// models synchronous @Watch callbacks without ArkUI rendering or the SDK.
const workspace = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const source = join(workspace, 'packages/theme/src/main/ets');
const temporary = await mkdtemp(join(tmpdir(), 'sxxw-harmony-theme-'));
const excluded = new Set(['ThemeScope.ets']);

async function prepare(directory, target) {
  await mkdir(target, { recursive: true });
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    if (entry.isDirectory()) {
      await prepare(join(directory, entry.name), join(target, entry.name));
    } else if (entry.name.endsWith('.ets') && !excluded.has(entry.name)) {
      const text = await readFile(join(directory, entry.name), 'utf8');
      const imports = text.replace(/from '(\.\.?\/[^']+)'/g, "from '$1.ts'");
      await writeFile(join(target, entry.name.replace(/\.ets$/, '.ts')), imports);
    }
  }
}

try {
  await prepare(source, temporary);
  const scope = await readFile(join(source, 'ThemeScope.ets'), 'utf8');
  const buildStart = scope.indexOf('\n  build() {');
  const watchedProp = /^  @Prop @Watch\('(\w+)'\) (\w+): (.+) = undefined;$/gm;
  if (buildStart < 0 || [...scope.matchAll(watchedProp)].length !== 2) {
    throw new Error('Cannot find native theme scope builder or watched properties');
  }
  const scopeHarness = scope.slice(0, buildStart)
    .replace(/^import .* from '@kit\.[^']+';\n/gm, '')
    .replace(/from '(\.\.?\/[^']+)'/g, "from '$1.ts'")
    .replace('@Component\nexport struct', 'export class')
    .replace(/^  @BuilderParam .*\n|^  @Builder\n  private emptyContent.*\n/gm, '')
    .replace('@State ', '')
    .replace(watchedProp, (_, watch, name, type) => `  private _${name}: ${type} = undefined;
  get ${name}(): ${type} { return this._${name}; }
  set ${name}(value: ${type}) {
    if (value === this._${name}) { return; }
    this._${name} = value;
    this.${watch}();
  }`);
  await writeFile(join(temporary, 'ThemeScope.ts'), scopeHarness + '\n}\n');
  await writeFile(join(temporary, 'package.json'), '{"type":"module"}\n');
  await copyFile(join(workspace, 'tests/theme-core.test.mjs'), join(temporary, 'theme-core.test.mjs'));
  const result = spawnSync(process.execPath,
    ['--experimental-transform-types', '--no-warnings', '--test', join(temporary, 'theme-core.test.mjs')],
    { stdio: 'inherit' });
  if (result.error) throw result.error;
  process.exitCode = result.status ?? 1;
} finally {
  await rm(temporary, { recursive: true, force: true });
}
