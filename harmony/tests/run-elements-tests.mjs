import { mkdtemp, copyFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const workspace = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const directory = await mkdtemp(join(tmpdir(), 'sxxw-harmony-elements-'));
try {
  await writeFile(join(directory, 'package.json'), '{"type":"module"}\n');
  await copyFile(join(workspace, 'packages/elements/src/main/ets/ElementModels.ets'), join(directory, 'ElementModels.ts'));
  await copyFile(join(workspace, 'packages/elements/src/main/ets/ElementMotionMath.ets'), join(directory, 'ElementMotionMath.ts'));
  await copyFile(join(workspace, 'tests/elements-models.test.mjs'), join(directory, 'elements-models.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-motion-math.test.mjs'), join(directory, 'elements-motion-math.test.mjs'));
  const result = spawnSync(process.execPath, ['--experimental-transform-types', '--no-warnings', '--test', join(directory, 'elements-models.test.mjs'), join(directory, 'elements-motion-math.test.mjs'), join(workspace, 'tests/elements-glass-math.test.mjs')], { stdio: 'inherit' });
  if (result.error) { throw result.error; }
  process.exitCode = result.status ?? 1;
} finally { await rm(directory, { recursive: true, force: true }); }
