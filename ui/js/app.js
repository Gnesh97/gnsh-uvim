(function() {
  const rootEl = document.getElementById('uvim-root');
  const feedEl = document.getElementById('feed');
  const stageEl = document.getElementById('underbody-stage');
  const btnDismountRemove = document.getElementById('btn-dismount-remove');
  const btnCloseExam = document.getElementById('btn-close-exam');

  const Pan = () => window.UVIM_Pan || {};
  const Discovery = () => window.UVIM_Discovery || {};
  const Render = () => window.UVIM_Render || {};

  let isOpen = false;
  let rafId = null;
  let lastTimestamp = 0;

  let zoom = 1.0;
  const zoomLevels = [1.0, 1.5, 2.0];

  let pan = { x: 0, y: 0 };
  let velocity = { vx: 0, vy: 0 };
  let mouseScreen = { x: 500, y: 350 };

  let currentObjects = [];
  let discoveryStates = {};
  let candidateInstanceId = null;
  let activeExaminedId = null;
  let activeExaminedRemovable = false;

  function getParentResourceNameSafe() {
    if (typeof GetParentResourceName === 'function') {
      return GetParentResourceName();
    }
    return 'gnsh-uvim';
  }

  function postNui(event, data = {}) {
    return fetch(`https://${getParentResourceNameSafe()}/${event}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data)
    }).then(res => res.json()).catch(err => {
      console.warn(`[UVIM NUI] Fetch failed for ${event}:`, err);
      return { ok: false };
    });
  }

  function getStageBounds() {
    const stageW = 1000;
    const stageH = 1800;
    const feedRect = feedEl ? feedEl.getBoundingClientRect() : { width: 1080, height: 740, left: 0, top: 0 };
    const vpW = feedRect.width || 1080;
    const vpH = feedRect.height || 740;

    const scaledW = stageW * zoom;
    const scaledH = stageH * zoom;

    // Centered or clamped boundary inside feed viewport
    const minX = Math.min(0, vpW - scaledW);
    const maxX = 0;
    const minY = Math.min(0, vpH - scaledH);
    const maxY = 0;

    return { minX, maxX, minY, maxY, scaledW, scaledH, vpW, vpH, rect: feedRect };
  }

  function startInspection(payload) {
    isOpen = true;
    zoom = 1.0;
    velocity = { vx: 0, vy: 0 };
    discoveryStates = {};
    candidateInstanceId = null;
    activeExaminedId = null;
    activeExaminedRemovable = false;
    currentObjects = payload.objects || [];

    currentObjects.forEach(obj => {
      discoveryStates[obj.instanceId] = {
        elapsedMs: 0,
        discovered: false
      };
    });

    Render().mountInspection(payload);
    Render().setZoomLabel(zoom);

    // Accurately center stage initially inside monitor viewport
    const bounds = getStageBounds();
    pan.x = (bounds.vpW - bounds.scaledW) / 2;
    pan.y = (bounds.vpH - bounds.scaledH) / 2;

    mouseScreen.x = bounds.vpW / 2;
    mouseScreen.y = bounds.vpH / 2;
    updateLensPosition(mouseScreen.x, mouseScreen.y);

    if (stageEl) {
      stageEl.style.transform = `translate3d(${pan.x}px, ${pan.y}px, 0) scale(${zoom})`;
    }

    lastTimestamp = performance.now();
    cancelAnimationFrame(rafId);
    rafId = requestAnimationFrame(loop);
  }

  function stopInspection() {
    isOpen = false;
    cancelAnimationFrame(rafId);
    Render().unmountInspection();
  }

  function triggerDismountAndRemoval() {
    if (!isOpen || !Render().isExaminationOpen()) return;
    if (activeExaminedRemovable === false) return;

    const instanceId = activeExaminedId;
    stopInspection();
    postNui('startRemovalFromNui', { instanceId: instanceId });
  }

  function updateLensPosition(x, y) {
    if (rootEl) {
      rootEl.style.setProperty('--mouse-x', `${x}px`);
      rootEl.style.setProperty('--mouse-y', `${y}px`);
    }
    if (feedEl) {
      feedEl.style.setProperty('--mouse-x', `${x}px`);
      feedEl.style.setProperty('--mouse-y', `${y}px`);
    }
  }

  function loop(timestamp) {
    if (!isOpen) return;

    const deltaMs = Math.min(100, timestamp - lastTimestamp);
    lastTimestamp = timestamp;
    const deltaSec = deltaMs / 1000;

    // Update pan based on velocity (if not examining card)
    if (!Render().isExaminationOpen()) {
      pan.x += velocity.vx * deltaSec;
      pan.y += velocity.vy * deltaSec;

      const bounds = getStageBounds();
      // If stage is smaller than feed viewport, lock horizontally centered; otherwise clamp
      if (bounds.scaledW <= bounds.vpW) {
        pan.x = (bounds.vpW - bounds.scaledW) / 2;
      } else {
        pan.x = Math.max(bounds.minX, Math.min(bounds.maxX, pan.x));
      }

      if (bounds.scaledH <= bounds.vpH) {
        pan.y = (bounds.vpH - bounds.scaledH) / 2;
      } else {
        pan.y = Math.max(bounds.minY, Math.min(bounds.maxY, pan.y));
      }

      // Apply transform to stage
      if (stageEl) {
        stageEl.style.transform = `translate3d(${pan.x}px, ${pan.y}px, 0) scale(${zoom})`;
      }

      // Perform discovery checks on rendered objects
      checkDiscovery(deltaMs);
    }

    rafId = requestAnimationFrame(loop);
  }

  function checkDiscovery(deltaMs) {
    const bounds = getStageBounds();
    const viewport = { width: bounds.vpW, height: bounds.vpH };
    const lens = { x: mouseScreen.x, y: mouseScreen.y, radius: 260 };

    let nearestDiscoveredCandidate = null;
    let shortestDist = Infinity;

    const objectEls = document.querySelectorAll('.underbody-object');
    objectEls.forEach(el => {
      const id = el.dataset.instanceId;
      if (!id) return;

      const state = discoveryStates[id] || { elapsedMs: 0, discovered: false };
      const elRect = el.getBoundingClientRect();
      const rect = {
        left: elRect.left - bounds.rect.left,
        right: elRect.right - bounds.rect.left,
        top: elRect.top - bounds.rect.top,
        bottom: elRect.bottom - bounds.rect.top,
        width: elRect.width,
        height: elRect.height
      };

      const isClear = Discovery().isDiscoverable ? Discovery().isDiscoverable(rect, lens, viewport) : false;
      const nextState = Discovery().advanceDiscovery ? Discovery().advanceDiscovery(state, isClear, deltaMs, 1200) : state;
      discoveryStates[id] = nextState;

      if (nextState.discovered && isClear) {
        const center = { x: (rect.left + rect.right) / 2, y: (rect.top + rect.bottom) / 2 };
        const d = Discovery().distance ? Discovery().distance(center, lens) : 0;
        if (d < shortestDist) {
          shortestDist = d;
          nearestDiscoveredCandidate = id;
        }
      }
    });

    candidateInstanceId = nearestDiscoveredCandidate;

    if (candidateInstanceId && !Render().isExaminationOpen()) {
      Render().showExaminePrompt();
    } else {
      Render().hideExaminePrompt();
    }
  }

  // Pointer Movement
  window.addEventListener('mousemove', e => {
    if (!isOpen) return;

    const bounds = getStageBounds();
    const rect = bounds.rect;

    // Constrain relative mouse coords to feed monitor boundaries
    const relX = Math.max(0, Math.min(rect.width, e.clientX - rect.left));
    const relY = Math.max(0, Math.min(rect.height, e.clientY - rect.top));

    mouseScreen.x = relX;
    mouseScreen.y = relY;
    updateLensPosition(relX, relY);

    if (Pan().normalizedPointer && Pan().velocityFromPointer) {
      const norm = Pan().normalizedPointer(relX, relY, rect.width, rect.height);
      // Invert pan: moving pointer right pans stage left to inspect right area
      velocity = Pan().velocityFromPointer(-norm.x, -norm.y, 0.15, 420 * zoom);
    }
  });

  // Mouse Wheel Zoom
  window.addEventListener('wheel', e => {
    if (!isOpen) return;
    e.preventDefault();

    if (Pan().nextZoom && Pan().clampPan) {
      const nextZ = Pan().nextZoom(zoom, e.deltaY, zoomLevels);
      if (nextZ !== zoom) {
        zoom = nextZ;
        Render().setZoomLabel(zoom);

        // Re-normalize pan into new bounds
        const bounds = getStageBounds();
        pan = Pan().clampPan(pan, bounds);
      }
    }
  }, { passive: false });

  // Backdrop click to close
  if (rootEl) {
    rootEl.addEventListener('click', e => {
      if (e.target === rootEl && isOpen) {
        if (Render().isExaminationOpen()) {
          Render().hideExamination();
        } else {
          stopInspection();
          postNui('closeInspection', {});
        }
      }
    });
  }

  // Action Buttons in Examination Card
  if (btnDismountRemove) {
    btnDismountRemove.addEventListener('click', () => {
      triggerDismountAndRemoval();
    });
  }

  if (btnCloseExam) {
    btnCloseExam.addEventListener('click', () => {
      Render().hideExamination();
    });
  }

  // Keyboard Shortcuts
  window.addEventListener('keydown', e => {
    if (!isOpen) return;

    if (e.key === ' ' || e.key === 'Spacebar' || e.key === 'Enter') {
      if (Render().isExaminationOpen()) {
        e.preventDefault();
        triggerDismountAndRemoval();
        return;
      }
    }

    if (e.key === 'Escape') {
      if (Render().isExaminationOpen()) {
        Render().hideExamination();
      } else {
        stopInspection();
        postNui('closeInspection', {});
      }
    } else if (e.key === 'e' || e.key === 'E') {
      if (Render().isExaminationOpen()) {
        Render().hideExamination();
      } else if (candidateInstanceId) {
        postNui('examineObject', { instanceId: candidateInstanceId }).then(res => {
          if (res && res.ok && res.examination) {
            activeExaminedId = candidateInstanceId;
            activeExaminedRemovable = (res.removable !== false);
            Render().showExamination(res.examination, candidateInstanceId, {
              category: res.category,
              slot: res.slot,
              removable: activeExaminedRemovable
            });
          }
        });
      }
    }
  });

  // NUI Message Bridge from FiveM
  window.addEventListener('message', e => {
    const item = e.data;
    if (!item) return;

    if (item.action === 'openInspection') {
      startInspection(item);
    } else if (item.action === 'closeInspection') {
      stopInspection();
    } else if (item.action === 'removeObject' && item.instanceId) {
      Render().removeObjectFromFeed(item.instanceId);
      currentObjects = currentObjects.filter(obj => obj.instanceId !== item.instanceId);
      delete discoveryStates[item.instanceId];
      if (candidateInstanceId === item.instanceId) {
        candidateInstanceId = null;
        Render().hideExaminePrompt();
      }
      if (activeExaminedId === item.instanceId) {
        activeExaminedId = null;
        activeExaminedRemovable = false;
        Render().hideExamination();
      }
    }
  });

  // Zoom Button Clicks
  document.querySelectorAll('.zoom-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      const targetZoom = parseFloat(btn.dataset.zoom);
      if (targetZoom && targetZoom !== zoom && Pan().clampPan) {
        zoom = targetZoom;
        Render().setZoomLabel(zoom);
        const bounds = getStageBounds();
        pan = Pan().clampPan(pan, bounds);
      }
    });
  });
})();
