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
  const motionPolicy = calendar.match(/class SxxwCalendarMotionPolicy \{[\s\S]*?\n\}/);
  if (!motionPolicy) throw new Error('Cannot find the production calendar motion policy class');
  const draft = calendar.match(/class SxxwCalendarDraft \{[\s\S]*?\n\}\n\n@Component\nstruct SxxwCalendarPanel/);
  if (!draft) throw new Error('Cannot find the production calendar draft class');
  const inlineHooks = (name) => {
    const block = calendar.split(`export struct ${name} {`)[1];
    const from = block?.indexOf('  private confirmInline(): void {');
    const to = block?.indexOf('  @Builder private panel()');
    if (from === undefined || to === undefined || from < 0 || to < from) throw new Error('Cannot find production inline hooks: ' + name);
    return block.slice(from, to).replaceAll('  private ', '  ');
  };
  // Only the ArkUI frame queue is substituted. Confirm/cancel code comes from the
  // actual public picker structs; this does not model V1 @Prop/@Observed refresh.
  const hosts = [['SxxwDatePicker', 'SxxwCivilDate'], ['SxxwDateRangePicker', 'SxxwCivilDateRange']].map(([name, valueType]) => `
export class Production${name}Host {
  draft = new SxxwCalendarDraft();
  value: ${valueType} | undefined = undefined;
  initialMonth = new SxxwCivilDate(2026, 12, 1);
  isDisabled = false; inline = true; mounted = true; inlineConfirmation = 0;
  onConfirm: (value: ${valueType}) => void = (_value) => {};
  onCancel: (reason: SxxwDismissReason) => void = (_reason) => {};
  getUIContext(): number { return 0; }
${inlineHooks(name)}
}`).join('\n');
  await writeFile(join(directory, 'CalendarDraft.ts'), `import { SxxwPresentationSession, SxxwDismissReason } from './ElementModels.ts';\nimport { SxxwCivilDate, SxxwCivilDateRange, SxxwDateRangeDraft, SxxwDateConstraints } from './ElementP1Models.ts';\nclass SxxwTheme {}\nconst queued: Array<() => void> = [];\nfunction motionAfterFrame(_context: number, action: () => void): void { queued.push(action); }\nexport function flushInlineFrames(): void { while (queued.length) { queued.shift()?.(); } }\n${motionPolicy[0]}\n${draft[0].replace(/\n\n@Component\nstruct SxxwCalendarPanel$/, '').replace('class SxxwCalendarDraft', 'export class SxxwCalendarDraft')}\n${hosts}\n`);
  await copyFile(join(workspace, 'tests/elements-models.test.mjs'), join(directory, 'elements-models.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-motion-math.test.mjs'), join(directory, 'elements-motion-math.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-p1-models.test.mjs'), join(directory, 'elements-p1-models.test.mjs'));
  const result = spawnSync(process.execPath, ['--experimental-transform-types', '--no-warnings', '--test', join(directory, 'elements-models.test.mjs'), join(directory, 'elements-motion-math.test.mjs'), join(directory, 'elements-p1-models.test.mjs'), join(workspace, 'tests/elements-glass-math.test.mjs')], { stdio: 'inherit' });
  if (result.error) { throw result.error; }
  process.exitCode = result.status ?? 1;
} finally { await rm(directory, { recursive: true, force: true }); }
