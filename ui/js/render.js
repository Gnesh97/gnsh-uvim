(function(global) {
  const rootEl = document.getElementById('uvim-root');
  const underbodyImg = document.getElementById('underbody-image');
  const objectLayer = document.getElementById('object-layer');
  const deviceIdEl = document.getElementById('device-id');
  const hudClock = document.getElementById('hud-clock');
  const examinePrompt = document.getElementById('examine-prompt');
  const examinationCard = document.getElementById('examination-card');
  const examIdEl = document.getElementById('exam-id');
  const examHeadingEl = document.getElementById('exam-heading');
  const examBadgeEl = document.getElementById('exam-badge');
  const examSlotEl = document.getElementById('exam-slot');
  const examBodyEl = document.getElementById('exam-body');
  const examWarningEl = document.getElementById('exam-warning');
  const btnDismountRemove = document.getElementById('btn-dismount-remove');
  const btnCloseExam = document.getElementById('btn-close-exam');
  const zoomBtns = document.querySelectorAll('.zoom-btn');

  let clockInterval = null;

  const slotLabels = {
    'front_left': 'FRONT-LEFT AXLE AREA',
    'front_center': 'FRONT RADIATOR SUBFRAME',
    'front_right': 'FRONT-RIGHT AXLE AREA',
    'mid_left': 'LEFT CHASSIS RAIL / ROCKER',
    'mid_center': 'TRANSMISSION & DRIVESHAFT TUNNEL',
    'mid_right': 'RIGHT CHASSIS RAIL / ROCKER',
    'rear_left': 'REAR-LEFT SUSPENSION',
    'rear_center': 'REAR DIFFERENTIAL & EXHAUST',
    'rear_right': 'REAR-RIGHT SUSPENSION'
  };

  function updateClock() {
    if (!hudClock) return;
    const now = new Date();
    const h = String(now.getUTCHours()).padStart(2, '0');
    const m = String(now.getUTCMinutes()).padStart(2, '0');
    const s = String(now.getUTCSeconds()).padStart(2, '0');
    hudClock.textContent = `${h}:${m}:${s} UTC`;
  }

  function mountInspection(payload) {
    if (!rootEl) return;

    const archetype = payload.archetype || 'sedan';
    underbodyImg.src = `assets/underbodies/${archetype}.svg`;

    if (deviceIdEl) {
      deviceIdEl.textContent = payload.deviceId || 'UVIM-0000';
    }

    renderObjects(payload.objects || []);

    rootEl.style.display = 'flex';
    rootEl.classList.remove('hidden');
    hideExamination();
    hideExaminePrompt();

    updateClock();
    if (!clockInterval) {
      clockInterval = setInterval(updateClock, 1000);
    }
  }

  function unmountInspection() {
    if (!rootEl) return;
    rootEl.classList.add('hidden');
    rootEl.style.display = 'none';
    if (underbodyImg) {
      underbodyImg.src = '';
    }
    hideExamination();
    hideExaminePrompt();
    if (clockInterval) {
      clearInterval(clockInterval);
      clockInterval = null;
    }
  }

  function renderObjects(objects) {
    if (!objectLayer) return;
    objectLayer.innerHTML = '';

    objects.forEach(obj => {
      const el = document.createElement('div');
      el.className = 'underbody-object';
      el.dataset.instanceId = obj.instanceId;
      el.style.left = `${(obj.x * 100).toFixed(2)}%`;
      el.style.top = `${(obj.y * 100).toFixed(2)}%`;
      el.style.transform = `translate(-50%, -50%) rotate(${obj.rotation || 0}deg) scale(${obj.scale || 1.0})`;

      const img = document.createElement('img');
      img.src = `assets/objects/${obj.visualId}.svg`;
      img.alt = 'chassis finding';
      img.draggable = false;

      el.appendChild(img);
      objectLayer.appendChild(el);
    });
  }

  function showExaminePrompt() {
    if (examinePrompt) {
      examinePrompt.classList.remove('hidden');
    }
  }

  function hideExaminePrompt() {
    if (examinePrompt) {
      examinePrompt.classList.add('hidden');
    }
  }

  function showExamination(payload, instanceId, meta = {}) {
    if (!examinationCard) return;

    if (examIdEl && instanceId) {
      examIdEl.textContent = `#${instanceId.slice(-6).toUpperCase()}`;
    }

    if (examHeadingEl) {
      examHeadingEl.textContent = payload.heading || 'EXAMINATION';
    }

    // Category badge
    const cat = (meta.category || 'common').toLowerCase();
    if (examBadgeEl) {
      examBadgeEl.className = `category-badge badge-${cat}`;
      examBadgeEl.textContent = cat;
    }

    // Chassis location slot
    if (examSlotEl) {
      const s = meta.slot || 'mid_center';
      examSlotEl.textContent = slotLabels[s] || s.replace(/_/g, ' ').toUpperCase();
    }

    if (examBodyEl) {
      examBodyEl.innerHTML = '';
      if (Array.isArray(payload.lines)) {
        payload.lines.forEach(line => {
          const p = document.createElement('p');
          p.textContent = line;
          examBodyEl.appendChild(p);
        });
      }
    }

    if (examWarningEl) {
      if (payload.warning) {
        examWarningEl.textContent = `⚠ ${payload.warning}`;
        examWarningEl.classList.remove('hidden');
      } else {
        examWarningEl.classList.add('hidden');
      }
    }

    // Dismount & remove button visibility
    if (btnDismountRemove) {
      if (meta.removable === false || cat === 'critical') {
        btnDismountRemove.style.display = 'none';
      } else {
        btnDismountRemove.style.display = 'inline-flex';
      }
    }

    examinationCard.classList.remove('hidden');
    hideExaminePrompt();
  }

  function hideExamination() {
    if (examinationCard) {
      examinationCard.classList.add('hidden');
    }
  }

  function isExaminationOpen() {
    return examinationCard && !examinationCard.classList.contains('hidden');
  }

  function getExaminedInstanceId() {
    if (!examIdEl || !isExaminationOpen()) return null;
    return examIdEl.textContent.replace('#', '');
  }

  function removeObjectFromFeed(instanceId) {
    if (!objectLayer) return;
    const el = objectLayer.querySelector(`[data-instance-id="${instanceId}"]`);
    if (el) {
      el.remove();
    }
    // If examination card is open for this object, close it
    if (isExaminationOpen() && examIdEl) {
      const currentShortId = examIdEl.textContent.replace('#', '').toLowerCase();
      if (instanceId.toLowerCase().endsWith(currentShortId)) {
        hideExamination();
      }
    }
  }

  function setZoomLabel(value) {
    zoomBtns.forEach(btn => {
      const zoomVal = parseFloat(btn.dataset.zoom);
      if (Math.abs(zoomVal - value) < 0.05) {
        btn.classList.add('active');
      } else {
        btn.classList.remove('active');
      }
    });
  }

  global.UVIM_Render = {
    mountInspection,
    unmountInspection,
    renderObjects,
    showExaminePrompt,
    hideExaminePrompt,
    showExamination,
    hideExamination,
    isExaminationOpen,
    getExaminedInstanceId,
    removeObjectFromFeed,
    setZoomLabel
  };
})(typeof window !== 'undefined' ? window : globalThis);
