import { mkdtemp, mkdir, copyFile, writeFile, readFile, rm } from 'node:fs/promises';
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
  const themeSources = 'packages/theme/src/main/ets';
  await mkdir(join(directory, 'generated'));
  for (const name of ['Theme', 'ThemeColor', 'ThemeConfig', 'ThemeFoundations', 'generated/TokenData']) {
    const source = await readFile(join(workspace, themeSources, name + '.ets'), 'utf8');
    await writeFile(join(directory, name + '.ts'), source.replace(/from '(\.\.?\/[^']+)'/g, "from '$1.ts'"));
  }
  await writeFile(join(directory, 'ElementTheme.ts'), [
    "export { SxxwAppearance } from './ThemeConfig.ts';",
    "export { SxxwColorToken, SxxwComponentColorToken } from './generated/TokenData.ts';",
    "export { SxxwTheme } from './Theme.ts';",
    "export { SxxwTypography, SxxwTypographyRole } from './ThemeFoundations.ts';",
  ].join('\n'));
  const style = await readFile(join(workspace, 'packages/elements/src/main/ets/ElementStyle.ets'), 'utf8');
  await writeFile(join(directory, 'ElementStyle.ts'), style.replace("'@sxxw/theme'", "'./ElementTheme.ts'").replace("'./ElementModels'", "'./ElementModels.ts'"));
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
  // Exercise production slider callbacks with native sequences and local touch samples.
  const selection = await readFile(join(workspace, 'packages/elements/src/main/ets/ElementP1Selection.ets'), 'utf8');
  const slider = selection.split('export struct SxxwSlider {')[1];
  const state = slider?.match(/  private dragging: boolean[\s\S]*?(?=  private ownerWindow:)/);
  const lifecycle = slider?.match(/  private allowed\([\s\S]*?(?=  private snap\()/);
  const methods = slider?.match(/  private move\([\s\S]*?(?=  private visualHeight\()/);
  const options = slider?.match(/Slider\(\{ value: this\.nativePosition, min: 0, max: ([^,]+), step: ([^,]+),/);
  if (!state || !lifecycle || !methods || !options) throw new Error('Cannot find production slider state, callbacks or native options');
  const constants = selection.match(/^const slider\w+: number = .*;$/gm) ?? [];
  await writeFile(join(directory, 'SliderInteraction.ts'), `
import { SxxwSliderConfiguration } from './ElementP1Models.ts';
${constants.join('\n')}
export const nativeSliderMaximum = ${options[1]};
export const nativeSliderStep = ${options[2]};
export enum SliderChangeMode { Begin, Moving, End, Click }
export enum TouchType { Down, Up, Move, Cancel }
export enum KeyType { Down, Up }
export enum KeyCode { KEYCODE_MOVE_HOME, KEYCODE_MOVE_END, KEYCODE_DPAD_LEFT, KEYCODE_DPAD_RIGHT,
  KEYCODE_DPAD_DOWN, KEYCODE_DPAD_UP, KEYCODE_PAGE_DOWN, KEYCODE_PAGE_UP }
const queued: Array<() => void> = [];
function motionAfterFrame(_context: unknown, action: () => void): void { queued.push(action); }
export function flushSliderFrames(): void { while (queued.length) { queued.shift()?.(); } }
export class ProductionSliderInteraction {
  configuration = new SxxwSliderConfiguration();
  value = 0; fraction = 0; nativePosition = 0; reduceMotion = true; rtl = false; trackWidth = 0;
  onStart: (value: number) => void = () => {};
  onValueChange: (value: number) => void = () => {};
  onEnd: (value: number) => void = () => {};
  onCancel: (value: number) => void = () => {};
  motion = undefined;
  hovered = false; isDisabled = false; isActive = true;
  snap(): void { this.preview = this.configuration.normalize(this.value); this.move(this.preview, true); }
  feedbackChanged(): void {}
  getUIContext() { return { getFocusController: () => ({ requestFocus: (_id: string) => {} }) }; }
${(state[0] + lifecycle[0] + methods[0]).replaceAll('  private ', '  ')}
}
`);
  await copyFile(join(workspace, 'tests/elements-models.test.mjs'), join(directory, 'elements-models.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-motion-math.test.mjs'), join(directory, 'elements-motion-math.test.mjs'));
  await copyFile(join(workspace, 'tests/elements-p1-models.test.mjs'), join(directory, 'elements-p1-models.test.mjs'));
  const result = spawnSync(process.execPath, ['--experimental-transform-types', '--no-warnings', '--test', join(directory, 'elements-models.test.mjs'), join(directory, 'elements-motion-math.test.mjs'), join(directory, 'elements-p1-models.test.mjs'), join(workspace, 'tests/elements-glass-math.test.mjs')], { stdio: 'inherit' });
  if (result.error) { throw result.error; }
  process.exitCode = result.status ?? 1;
} finally { await rm(directory, { recursive: true, force: true }); }
