import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, copyFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// Same pure ArkTS source is executed by Node's existing TS transform facility;
// this is not an ArkUI compilation or a substitute for device interaction.
const directory = await mkdtemp(join(tmpdir(), 'sxxw-glass-math-'));
const source = process.env.SXXW_GLASS_MATH_SOURCE ?? new URL('../packages/elements/src/main/ets/ElementGlassMath.ets', import.meta.url);
await copyFile(source, join(directory, 'ElementGlassMath.ts'));
const glass = await import(pathToFileURL(join(directory, 'ElementGlassMath.ts')).href);
after(async () => rm(directory, { recursive: true, force: true }));

test('glass rejects empty/duplicate/unknown destinations without mutating host arrays', () => {
  assert.throws(() => glass.validateGlassTabs([], [], ''));
  assert.throws(() => glass.validateGlassTabs(['a', 'a'], ['首页', '发现'], 'a'));
  assert.throws(() => glass.validateGlassTabs(['a'], [' '], 'a'));
  assert.throws(() => glass.validateGlassTabs(['a'], ['首页'], 'missing'));
  const ids = ['a', 'b'], labels = ['首页', '发现'];
  glass.validateGlassTabs(ids, labels, 'b');
  assert.deepEqual(ids, ['a', 'b']); assert.deepEqual(labels, ['首页', '发现']);
});

test('glass physical tap slices, RTL, single destination and resisted overdrag remain coherent', () => {
  assert.equal(glass.SXXW_GLASS_BAR_HEIGHT, 64); assert.equal(glass.SXXW_GLASS_PADDING, 20);
  assert.equal(glass.SXXW_GLASS_BOTTOM_PADDING, 4); assert.equal(glass.SXXW_GLASS_EXTENT, 88);
  for (let index = 0; index < 4; index++) {
    const center = (index + 0.5) * 350 / 4;
    assert.equal(glass.glassIndexAt(center, 350, 4), index);
    assert.equal(glass.glassIndexAt(center, 350, 4, true), 3 - index);
    assert.ok(Math.abs(glass.glassAlignment(index, 4) + glass.glassAlignment(index, 4, true)) < 1e-12);
  }
  assert.equal(glass.glassAlignment(0, 1), 0); assert.equal(glass.glassAlignmentAt(-1000, 350, 1), 0);
  assert.equal(glass.glassAlignmentAt(-100000, 350, 4), -1.6); assert.equal(glass.glassAlignmentAt(100000, 350, 4), 1.6);
  assert.equal(glass.glassReleaseIndex(-1 / 3, 175, 350, 4), 1); // exactly .5 is not a fling
  assert.equal(glass.glassReleaseIndex(-1 / 3, 176, 350, 4), 2);
  assert.equal(glass.glassReleaseIndex(-1 / 3, 176, 350, 4, true), 1);
  assert.equal(glass.glassReleaseIndex(1.6, 10000, 350, 4), 3);
});

test('glass release uses the lift coordinate after a pause, and a cancelled drag uses the last move', () => {
  const drag = new glass.SxxwGlassDragSample(50, 100e6);
  drag.move(140, 110e6);
  const last = glass.glassAlignmentAt(140, 300, 3);
  assert.equal(drag.release(251, 160e6, last, 300, 3, false), 2);
  assert.equal(drag.release(251, 160e6, last, 300, 3, true), 0);
  assert.equal(drag.release(151, 151e6, last, 300, 3, false), 1);
  assert.equal(drag.release(undefined, 115e6, last, 300, 3, false), 1);
  assert.equal(drag.release(Number.NaN, 115e6, last, 300, 3, false), 1);
});

test('glass fling handles reused and coalesced samples, a final reversal, and missing timestamps', () => {
  const drag = new glass.SxxwGlassDragSample(105, 100e6);
  drag.move(145, 110e6);
  const last = glass.glassAlignmentAt(145, 300, 3);
  assert.equal(drag.release(145, 150e6, last, 300, 3, false), 2);
  assert.equal(drag.release(145, 150e6 + 1, last, 300, 3, false), 1);
  assert.equal(drag.release(151, 110e6, last, 300, 3, false), 2);
  assert.equal(drag.release(143, 110e6, last, 300, 3, false), 1);
  assert.equal(drag.release(143, 111e6, last, 300, 3, false), 0);
  assert.equal(drag.release(251, Number.NaN, last, 300, 3, false), 2);
});

test('glass delivery can follow capsule travel or an icon fade, but never motion away from the target', () => {
  const cue = new glass.SxxwGlassSelectionCue(1, 1, [0, 1], -1, [1, 0]);
  assert.equal(cue.index, 1);
  assert.equal(cue.isVisible(-1, [1, 0], 300), false);
  assert.equal(cue.isVisible(-1.1, [1, 0], 300), false);
  assert.equal(cue.isVisible(-0.999, [0.98, 0.02], 300), false);
  assert.equal(cue.isVisible(-0.8, [1, 0], 300), true);
  assert.equal(cue.isVisible(-1, [0.95, 0.05], 300), true);
  assert.equal(cue.isVisible(1, [0, 1], 300), true);
});

test('glass response-based springs preserve initial velocity and a reversal samples the current trajectory', () => {
  for (const [response, bounce] of [[150, .14], [250, 0], [300, .15], [350, .15]]) {
    const spring = new glass.SxxwGlassSpring(-1, 1, -2, response, bounce);
    assert.equal(spring.sample(0).value, -1); assert.ok(Math.abs(spring.sample(0).velocity + 2) < 1e-10);
    assert.ok(spring.lifetime >= response * 3);
    for (let elapsed = 0; elapsed <= spring.lifetime; elapsed += 5) {
      const sample = spring.sample(elapsed); assert.ok(Number.isFinite(sample.value)); assert.ok(Number.isFinite(sample.velocity));
    }
    const current = spring.sample(40), reverse = new glass.SxxwGlassSpring(current.value, -1, current.velocity, response, bounce);
    assert.equal(reverse.sample(0).value, current.value); assert.ok(Math.abs(reverse.sample(0).velocity - current.velocity) < 1e-10);
    assert.ok(Math.abs(spring.sample(spring.lifetime - 1).value - 1) < .001);
    assert.equal(spring.sample(spring.lifetime).value, 1); assert.equal(spring.sample(spring.lifetime).velocity, 0);
  }
});

test('glass selection follows a stable ID through renamed/reordered destinations', () => {
  const ids = ['home', 'discover'], labels = ['首页', '发现'];
  glass.validateGlassTabs(ids, labels, 'discover');
  assert.equal(glass.glassSelectedIndex(ids, 'discover'), 1);
  glass.validateGlassTabs(['discover', 'home'], ['发现已更新', '首页'], 'discover');
  assert.equal(glass.glassSelectedIndex(['discover', 'home'], 'discover'), 0);
  assert.throws(() => glass.glassSelectedIndex(['home'], 'discover'));
  const fast = new glass.SxxwGlassSpring(0, 1, 1000000, 150, .15);
  const beforeEnd = fast.sample(fast.lifetime - .0001);
  assert.ok(Math.abs(beforeEnd.value - 1) < .0001); assert.ok(Math.abs(beforeEnd.velocity) < .001);
});

test('glass magnifies selected rendered content only during intensity and near the pill', () => {
  for (let index = 0; index < 4; index++) assert.equal(glass.glassContentScale(-1, index, 4, 0), 1);
  assert.equal(glass.glassContentScale(-1, 0, 4, 1), 1.15);
  assert.equal(glass.glassContentScale(-1, 3, 4, 1), 1);
  assert.equal(glass.glassContentScale(1, 0, 4, 1, true), 1.15);
  assert.equal(glass.glassContentScale(0, 1, 4, 1), glass.glassContentScale(0, 2, 4, 1));
  const rest = glass.glassPill(350, 4, -1, 0, 0, 0, true), pressed = glass.glassPill(350, 4, -1, 1, 0, 0, true);
  assert.deepEqual([rest.x, rest.y, rest.width, rest.height], [4, 24, 85.5, 56]);
  assert.deepEqual([pressed.x, pressed.y, pressed.width, pressed.height], [-8, 16, 109.5, 72]);
});

test('glass paint height covers a fully pressed capsule during a rapid drag', () => {
  const spring = new glass.SxxwGlassSpring(-1, 1, 0, 150, 0.14);
  let bottom = 0;
  for (let elapsed = 0; elapsed <= 150; elapsed += 4) {
    const { value, velocity } = spring.sample(elapsed);
    const pill = glass.glassPill(350, 3, value, 1, velocity, 0, true);
    bottom = Math.max(bottom, pill.y + pill.height);
  }
  assert.ok(bottom > glass.SXXW_GLASS_EXTENT);
  assert.equal(glass.SXXW_GLASS_PILL_PAINT_HEIGHT, Math.ceil(bottom));
});

// Flatten only the M/L/C/Z commands the actual renderer consumes. The winding
// test checks real forward/inverse path strings, not a second pill formula.
function contours(path) {
  const tokens = path.match(/[MLCZ]|-?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?/gi);
  const result = []; let points = [], cursor = [0, 0], index = 0;
  while (index < tokens.length) {
    const command = tokens[index++];
    if (command === 'M' || command === 'L') {
      cursor = [Number(tokens[index++]), Number(tokens[index++])]; points.push(cursor);
    } else if (command === 'C') {
      const start = cursor, a = [Number(tokens[index++]), Number(tokens[index++])];
      const b = [Number(tokens[index++]), Number(tokens[index++])], end = [Number(tokens[index++]), Number(tokens[index++])];
      for (let step = 1; step <= 24; step++) {
        const t = step / 24, q = 1 - t;
        points.push([q ** 3 * start[0] + 3 * q ** 2 * t * a[0] + 3 * q * t ** 2 * b[0] + t ** 3 * end[0],
          q ** 3 * start[1] + 3 * q ** 2 * t * a[1] + 3 * q * t ** 2 * b[1] + t ** 3 * end[1]]);
      }
      cursor = end;
    } else if (command === 'Z') { result.push(points); points = []; }
    else throw new Error(`Unsupported path command ${command}`);
  }
  return result;
}
function winding(paths, x, y) {
  let count = 0;
  for (const points of paths) {
    for (let index = 0; index < points.length; index++) {
      const a = points[index], b = points[(index + 1) % points.length];
      const side = (b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1]);
      if (a[1] <= y && b[1] > y && side > 0) count++;
      if (a[1] > y && b[1] <= y && side < 0) count--;
    }
  }
  return count;
}
test('glass actual clip contours are complementary through press, sway, travel and physical density', () => {
  for (const [alignment, intensity, velocity, sway] of [[-1, 0, 0, 0], [0, .8, 7, .75], [1.3, 1, -3, -.75], [1, 0, 0, 0]]) {
    const pill = glass.glassPill(350, 4, alignment, intensity, velocity, sway, true);
    for (const density of [1, 2.5]) {
      const forward = contours(glass.glassPillPath(pill, density)), inverse = contours(glass.glassInversePath(350, pill, density));
      for (let x = 5; x < 350; x += 11) {
        for (let y = 5; y < glass.SXXW_GLASS_EXTENT; y += 9) {
          assert.notEqual(winding(forward, x * density, y * density) !== 0, winding(inverse, x * density, y * density) !== 0,
            `overlap/gap at ${x},${y}; alignment ${alignment}, density ${density}`);
        }
      }
    }
  }
});
