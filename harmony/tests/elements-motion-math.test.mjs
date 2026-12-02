import test from 'node:test';
import assert from 'node:assert/strict';
import { motionSpring, motionStandard, motionRect, SxxwMotionRect } from './ElementMotionMath.ts';

test('motion math: bounded standard easing and deliberate spring overshoot', () => {
  assert.equal(motionStandard(0), 0);
  assert.equal(motionStandard(1), 1);
  let previous = 0;
  for (let step = 0; step <= 100; step++) {
    const value = motionStandard(step / 100);
    assert.ok(value >= previous && value >= 0 && value <= 1);
    previous = value;
  }
  assert.ok(motionSpring(0.6) > 1);
  assert.equal(motionSpring(1), 1);
});

test('motion math: retargeting starts at the current rectangle and never yields negative width', () => {
  const origin = new SxxwMotionRect(2, 2, 80, 28);
  const destination = new SxxwMotionRect(180, 2, 40, 28);
  const presented = motionRect(origin, destination, motionSpring(0.2));
  const resumed = motionRect(presented, origin, 0);
  assert.ok(resumed.same(presented));
  assert.ok(motionRect(presented, origin, 1).same(origin));
  assert.ok(motionRect(origin, new SxxwMotionRect(0, 0, 0, 0), 1.2).width >= 0);
});
