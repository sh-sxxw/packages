import { mkdtemp, mkdir, readFile, readdir, writeFile, rm, copyFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

// Executes the actual platform-independent .ets sources through Node's TS transform.
// This does not run the ArkTS checker, ArkUI compiler, SDK, or native theme scope.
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
