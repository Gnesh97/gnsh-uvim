(function (root, factory) {
  if (typeof exports === 'object' && typeof module !== 'undefined') {
    module.exports = factory();
  } else {
    root.UVIM_Discovery = factory();
  }
})(typeof self !== 'undefined' ? self : this, function () {
  function distance(a, b) {
    const dx = a.x - b.x;
    const dy = a.y - b.y;
    return Math.hypot(dx, dy);
  }

  function isDiscoverable(objectRect, lens, viewport, config = {}) {
    const margin = config.viewportMargin || 20;

    // Verify object is sufficiently inside viewport
    if (
      objectRect.right < margin ||
      objectRect.left > viewport.width - margin ||
      objectRect.bottom < margin ||
      objectRect.top > viewport.height - margin
    ) {
      return false;
    }

    const objCenter = {
      x: (objectRect.left + objectRect.right) / 2,
      y: (objectRect.top + objectRect.bottom) / 2
    };

    const dist = distance(objCenter, { x: lens.x, y: lens.y });
    const radius = lens.radius || 240;

    return dist <= radius;
  }

  function advanceDiscovery(state, isClear, deltaMs, holdMs = 1200) {
    if (state.discovered) {
      return {
        elapsedMs: state.elapsedMs,
        discovered: true
      };
    }

    if (!isClear) {
      // Reset-to-zero rule from spec V1
      return {
        elapsedMs: 0,
        discovered: false
      };
    }

    const newElapsed = state.elapsedMs + deltaMs;
    if (newElapsed >= holdMs) {
      return {
        elapsedMs: newElapsed,
        discovered: true
      };
    }

    return {
      elapsedMs: newElapsed,
      discovered: false
    };
  }

  return {
    distance,
    isDiscoverable,
    advanceDiscovery
  };
});
