import assert from 'node:assert/strict';
import test from 'node:test';
import { stepSmoothScroll } from '../../src/lib/motion/smoothScroll';

test('stepSmoothScroll eases smoothly toward target and snaps cleanly within threshold', () => {
  const next = stepSmoothScroll(0, 100, 0.1);
  assert.equal(next, 10);

  const snapped = stepSmoothScroll(99.8, 100, 0.08);
  assert.equal(snapped, 100);

  const reverse = stepSmoothScroll(200, 100, 0.1);
  assert.equal(reverse, 190);
});
