(function (root, factory) {
  if (typeof exports === 'object' && typeof module !== 'undefined') {
    module.exports = factory();
  } else {
    root.UVIM_Pan = factory();
  }
})(typeof self !== 'undefined' ? self : this, function () {
  function normalizedPointer(x, y, width, height) {
    const halfW = width / 2;
    const halfH = height / 2;
    const nx = (x - halfW) / halfW;
    const ny = (y - halfH) / halfH;
    return {
      x: Math.max(-1, Math.min(1, nx)),
      y: Math.max(-1, Math.min(1, ny))
    };
  }

  function axisVelocity(value, deadzone = 0.15, maxSpeed = 420) {
    const magnitude = Math.abs(value);
    if (magnitude <= deadzone) return 0;

    const t = (magnitude - deadzone) / (1 - deadzone);
    return Math.sign(value) * Math.pow(t, 1.6) * maxSpeed;
  }

  function velocityFromPointer(nx, ny, deadzone = 0.15, maxSpeed = 420) {
    return {
      vx: axisVelocity(nx, deadzone, maxSpeed),
      vy: axisVelocity(ny, deadzone, maxSpeed)
    };
  }

  function clampPan(pan, bounds) {
    return {
      x: Math.max(bounds.minX, Math.min(bounds.maxX, pan.x)),
      y: Math.max(bounds.minY, Math.min(bounds.maxY, pan.y))
    };
  }

  function nextZoom(current, wheelDirection, levels = [1.0, 1.5, 2.0]) {
    const currentIndex = levels.findIndex(lvl => Math.abs(lvl - current) < 0.05);
    if (currentIndex === -1) return levels[0];

    if (wheelDirection < 0) {
      // Zooming in
      const nextIdx = Math.min(levels.length - 1, currentIndex + 1);
      return levels[nextIdx];
    } else if (wheelDirection > 0) {
      // Zooming out
      const nextIdx = Math.max(0, currentIndex - 1);
      return levels[nextIdx];
    }

    return current;
  }

  function calculateBounds(stageWidth, stageHeight, viewportWidth, viewportHeight, zoom = 1.0) {
    const scaledW = stageWidth * zoom;
    const scaledH = stageHeight * zoom;

    const minX = Math.min(0, viewportWidth - scaledW);
    const maxX = 0;
    const minY = Math.min(0, viewportHeight - scaledH);
    const maxY = 0;

    return { minX, maxX, minY, maxY, scaledW, scaledH };
  }

  return {
    normalizedPointer,
    axisVelocity,
    velocityFromPointer,
    clampPan,
    nextZoom,
    calculateBounds
  };
});
