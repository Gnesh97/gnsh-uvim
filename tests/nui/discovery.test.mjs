import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const {
  distance,
  isDiscoverable,
  advanceDiscovery
} = require('../../ui/js/discovery.js');

test('distance calculates euclidean distance between two points', () => {
  assert.equal(distance({ x: 0, y: 0 }, { x: 3, y: 4 }), 5);
  assert.equal(distance({ x: 10, y: 10 }, { x: 10, y: 10 }), 0);
});

test('isDiscoverable requires object center inside lens radius and inside viewport', () => {
  const viewport = { width: 1920, height: 1080 };
  const lens = { x: 960, y: 540, radius: 240 };

  // Center of object inside lens and viewport
  const centerObj = { left: 950, top: 530, right: 970, bottom: 550, width: 20, height: 20 };
  assert.equal(isDiscoverable(centerObj, lens, viewport), true);

  // Object far outside lens
  const farObj = { left: 100, top: 100, right: 120, bottom: 120, width: 20, height: 20 };
  assert.equal(isDiscoverable(farObj, lens, viewport), false);

  // Object mostly outside viewport
  const offscreenObj = { left: -50, top: 530, right: -30, bottom: 550, width: 20, height: 20 };
  assert.equal(isDiscoverable(offscreenObj, lens, viewport), false);
});

test('advanceDiscovery accumulates elapsed time and marks discovered at hold threshold', () => {
  const state = { elapsedMs: 0, discovered: false };
  const holdMs = 1200;

  // Frame 1: clear view for 400ms
  const s1 = advanceDiscovery(state, true, 400, holdMs);
  assert.equal(s1.elapsedMs, 400);
  assert.equal(s1.discovered, false);

  // Frame 2: clear view for 800ms more (total 1200ms)
  const s2 = advanceDiscovery(s1, true, 800, holdMs);
  assert.equal(s2.elapsedMs, 1200);
  assert.equal(s2.discovered, true);
});

test('advanceDiscovery resets elapsed to 0 when clear view is lost before discovery', () => {
  const state = { elapsedMs: 800, discovered: false };
  const holdMs = 1200;

  // View lost
  const reset = advanceDiscovery(state, false, 50, holdMs);
  assert.equal(reset.elapsedMs, 0);
  assert.equal(reset.discovered, false);
});

test('discovered state remains true once discovered, even if lens moves away', () => {
  const state = { elapsedMs: 1200, discovered: true };
  const holdMs = 1200;

  // Lens moves away
  const preserved = advanceDiscovery(state, false, 200, holdMs);
  assert.equal(preserved.discovered, true);
});
