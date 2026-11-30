import assert from 'node:assert/strict';
import test from 'node:test';
import { stepSmoothScroll } from '../../src/lib/motion/smoothScroll';

test('stepSmoothScroll advances smoothly with frame-rate-independent damping and snaps near target', () => {
  const step60Hz = stepSmoothScroll(0, 100, 1 / 60, 10.5);
  assert.ok(step60Hz > 12 && step60Hz < 22, `Expected ~16px step at 60Hz, got ${step60Hz}`);

  // Two 120Hz steps should closely match one 60Hz step
  const half1 = stepSmoothScroll(0, 100, 1 / 120, 10.5);
  const half2 = stepSmoothScroll(half1, 100, 1 / 120, 10.5);
  assert.ok(Math.abs(half2 - step60Hz) < 0.05, `Expected frame-rate independence (${half2} vs ${step60Hz})`);

  // Snaps cleanly within 0.4px threshold
  assert.equal(stepSmoothScroll(99.7, 100, 1 / 60, 10.5), 100);
});
