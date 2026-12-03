import { mkdtemp, copyFile, writeFile, readFile, rm } from 'node:fs/promises';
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
  await copyFile(join(workspace, 'packages/elements/src/main/ets/ElementP1Models.ets'), join(directory, 'ElementP1Models.ts'));
  await copyFile(join(workspace, 'packages/elements/src/main/ets/ElementPopoverGeometry.ets'), join(directory, 'ElementPopoverGeometry.ts'));
  // Exercise the actual private draft methods outside ArkUI. The empty theme stand-in
  // only satisfies its unused default field; this does not validate @Observed or Popup rendering.
  const calendar = await readFile(join(workspace, 'packages/elements/src/main/ets/ElementCalendar.ets'), 'utf8');
  const draft = calendar.match(/class SxxwCalendarDraft \{[\s\S]*?\n\}\n\n@Component\nstruct SxxwCalendarPanel/);
  if (!draft) throw new Error('Cannot find the production calendar draft class');
  await writeFile(join(directory, 'CalendarDraft.ts'), `import { SxxwPresentationSession } from './ElementModels.ts';\nimport { SxxwCivilDate, SxxwCivilDateRange, SxxwDateRangeDraft, SxxwDateConstraints } from './ElementP1Models.ts';\nclass SxxwTheme {}\n${draft[0].replace(/\n\n@Component\nstruct SxxwCalendarPanel$/, '').replace('class SxxwCalendarDraft', 'export class SxxwCalendarDraft')}\n`);
  await copyFile(join(workspace, 'tests/elements-models.test.mjs'), join(directory, 'elements-models.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-motion-math.test.mjs'), join(directory, 'elements-motion-math.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-p1-models.test.mjs'), join(directory, 'elements-p1-models.test.mjs'));
  const result = spawnSync(process.execPath, ['--experimental-transform-types', '--no-warnings', '--test', join(directory, 'elements-models.test.mjs'), join(directory, 'elements-motion-math.test.mjs'), join(directory, 'elements-p1-models.test.mjs'), join(workspace, 'tests/elements-glass-math.test.mjs')], { stdio: 'inherit' });
  if (result.error) { throw result.error; }
  process.exitCode = result.status ?? 1;
} finally { await rm(directory, { recursive: true, force: true }); }
