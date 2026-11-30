import assert from 'node:assert/strict';
import test from 'node:test';
import { computeStickyCenterTarget, stepSmoothScroll } from '../../src/lib/motion/smoothScroll';

test('stepSmoothScroll advances smoothly with frame-rate-independent damping and snaps near target', () => {
  const step60Hz = stepSmoothScroll(0, 100, 1 / 60, 10.5);
  assert.ok(step60Hz > 12 && step60Hz < 22, `Expected ~16px step at 60Hz, got ${step60Hz}`);

  const half1 = stepSmoothScroll(0, 100, 1 / 120, 10.5);
  const half2 = stepSmoothScroll(half1, 100, 1 / 120, 10.5);
  assert.ok(Math.abs(half2 - step60Hz) < 0.05, `Expected frame-rate independence (${half2} vs ${step60Hz})`);

  assert.equal(stepSmoothScroll(99.7, 100, 1 / 60, 10.5), 100);
});

test('computeStickyCenterTarget gently centers nearby full-viewport sections and skips oversized multi-chapter blocks', () => {
  const sections = [
    { top: 0, height: 900 },
    { top: 900, height: 2400 }, // Tall multi-chapter section (should be skipped)
    { top: 3300, height: 900 },
  ];

  // Near section 2 center (3300..4200 -> center 3750; viewport 900 at scrollY=3420 -> center 3870, diff 120 <= 324)
  assert.equal(computeStickyCenterTarget(sections, 3420, 900, 5000), 3300);

  // Inside tall multi-chapter section -> returns null (never traps scrolling)
  assert.equal(computeStickyCenterTarget(sections, 1500, 900, 5000), null);

  // Already centered -> returns null
  assert.equal(computeStickyCenterTarget(sections, 3300, 900, 5000), null);

  // Near bottom / footer area -> returns null (never pulls user away from footer)
  const footerSections = [{ top: 3800, height: 900 }];
  assert.equal(computeStickyCenterTarget(footerSections, 4020, 900, 4080), null);
});
