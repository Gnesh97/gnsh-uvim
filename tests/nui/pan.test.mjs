import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const {
  normalizedPointer,
  axisVelocity,
  velocityFromPointer,
  clampPan,
  nextZoom
} = require('../../ui/js/pan.js');

test('normalizedPointer converts screen coords to [-1, 1] relative to center', () => {
  // Center
  const center = normalizedPointer(400, 300, 800, 600);
  assert.equal(center.x, 0);
  assert.equal(center.y, 0);

  // Top-left
  const topLeft = normalizedPointer(0, 0, 800, 600);
  assert.equal(topLeft.x, -1);
  assert.equal(topLeft.y, -1);

  // Bottom-right
  const bottomRight = normalizedPointer(800, 600, 800, 600);
  assert.equal(bottomRight.x, 1);
  assert.equal(bottomRight.y, 1);
});

test('axisVelocity returns 0 within deadzone', () => {
  const deadzone = 0.15;
  const maxSpeed = 420;

  assert.equal(axisVelocity(0, deadzone, maxSpeed), 0);
  assert.equal(axisVelocity(0.1, deadzone, maxSpeed), 0);
  assert.equal(axisVelocity(-0.15, deadzone, maxSpeed), 0);
});

test('axisVelocity scales smoothly outside deadzone with correct sign', () => {
  const deadzone = 0.15;
  const maxSpeed = 420;

  // At boundary (1.0), should be maxSpeed
  const atMaxPositive = axisVelocity(1.0, deadzone, maxSpeed);
  assert.equal(Math.round(atMaxPositive), maxSpeed);

  const atMaxNegative = axisVelocity(-1.0, deadzone, maxSpeed);
  assert.equal(Math.round(atMaxNegative), -maxSpeed);

  // Intermediate value
  const intermediate = axisVelocity(0.5, deadzone, maxSpeed);
  assert.ok(intermediate > 0 && intermediate < maxSpeed);
});

test('velocityFromPointer applies deadzone and returns 2D velocity vector', () => {
  const vCenter = velocityFromPointer(0, 0, 0.15, 400);
  assert.equal(vCenter.vx, 0);
  assert.equal(vCenter.vy, 0);

  const vEdge = velocityFromPointer(1.0, -1.0, 0.15, 400);
  assert.equal(Math.round(vEdge.vx), 400);
  assert.equal(Math.round(vEdge.vy), -400);
});

test('clampPan constrains pan offsets to stage bounds', () => {
  const bounds = { minX: -500, maxX: 0, minY: -800, maxY: 0 };

  const inBounds = clampPan({ x: -200, y: -300 }, bounds);
  assert.equal(inBounds.x, -200);
  assert.equal(inBounds.y, -300);

  const outOfBoundsMin = clampPan({ x: -600, y: -900 }, bounds);
  assert.equal(outOfBoundsMin.x, -500);
  assert.equal(outOfBoundsMin.y, -800);

  const outOfBoundsMax = clampPan({ x: 100, y: 50 }, bounds);
  assert.equal(outOfBoundsMax.x, 0);
  assert.equal(outOfBoundsMax.y, 0);
});

test('nextZoom cycles between configured zoom levels via wheel direction', () => {
  const levels = [1.0, 1.5, 2.0];

  // Zooming in (wheelDirection < 0)
  assert.equal(nextZoom(1.0, -1, levels), 1.5);
  assert.equal(nextZoom(1.5, -1, levels), 2.0);
  assert.equal(nextZoom(2.0, -1, levels), 2.0, 'should clamp to max zoom');

  // Zooming out (wheelDirection > 0)
  assert.equal(nextZoom(2.0, 1, levels), 1.5);
  assert.equal(nextZoom(1.5, 1, levels), 1.0);
  assert.equal(nextZoom(1.0, 1, levels), 1.0, 'should clamp to min zoom');
});
