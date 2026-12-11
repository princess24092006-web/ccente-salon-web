(() => {
  'use strict';

  const SALON_WA_E164 = '51952374069';
  const isExpressHosted =
    window.location.port === '3000' ||
    /^\/salon(\/|$)/.test(window.location.pathname) ||
    (window.location.protocol === 'https:' &&
      window.location.hostname !== 'localhost' &&
      window.location.hostname !== '127.0.0.1');
  const API_BASE = isExpressHosted ? '/api' : 'http://localhost:3000/api';

  const FALLBACK_SEDES = [
    {
      id: 1,
      nombre: 'Centro',
      direccion: 'Jr. Arequipa 313 – Huancayo',
      telefono: '952374069',
    },
    {
      id: 2,
      nombre: 'El Tambo',
      direccion: 'Jr. Libertad 330 – El Tambo',
      telefono: '952374069',
    },
  ];

  const FALLBACK_SERVICIOS = [
    {
      id: 1,
      nombre: 'Alisado Keratina Orgánica',
      categoria: 'Alisados',
      descripcion: 'Alisado libre de formol con sellado espejo y control de frizz prolongado.',
      precio_base: 220,
      duracion_base_min: 150,
      tipo_cabello_compatible: 'Cabello con frizz o poroso',
      imagen_url: null,
    },
    {
      id: 2,
      nombre: 'Laceado Japonés de Seda',
      categoria: 'Alisados',
      descripcion: 'Liso uniforme y suave desde la raíz sin resecar medios ni puntas.',
      precio_base: 260,
      duracion_base_min: 180,
      tipo_cabello_compatible: 'Cabello natural u ondulado',
      imagen_url: null,
    },
    {
      id: 3,
      nombre: 'Bio-Cauterización Capilar',
      categoria: 'Tratamientos',
      descripcion: 'Reconstrucción profunda de fibra capilar con aminoácidos y queratina hidrolizada.',
      precio_base: 140,
      duracion_base_min: 75,
      tipo_cabello_compatible: 'Cabello decolorado o dañado',
      imagen_url: null,
    },
    {
      id: 4,
      nombre: 'Botox Capilar Nutritivo',
      categoria: 'Tratamientos',
      descripcion: 'Hidratación intensiva que devuelve cuerpo, docilidad y brillo inmediato.',
      precio_base: 130,
      duracion_base_min: 60,
      tipo_cabello_compatible: 'Todo tipo de cabello',
      imagen_url: null,
    },
    {
      id: 5,
      nombre: 'Balayage Dorado & Matiz',
      categoria: 'Colorimetría',
      descripcion: 'Degradado luminoso personalizado con protección capilar plex.',
      precio_base: 240,
      duracion_base_min: 180,
      tipo_cabello_compatible: 'Todo tipo de cabello',
      imagen_url: null,
    },
    {
      id: 6,
      nombre: 'Corte Diseño & Brushing',
      categoria: 'Cortes',
      descripcion: 'Asesoría de visagismo, corte de puntas o capas y estilizado con cepillo.',
      precio_base: 55,
      duracion_base_min: 45,
      tipo_cabello_compatible: 'Todo tipo de cabello',
      imagen_url: null,
    },
  ];

  const BA_PRESETS = {
    keratina: {
      title: 'Alisado Keratina Orgánica (0% Formol)',
      desc: 'Alinea la fibra capilar, elimina hasta un 95% del frizz y aporta suavidad inmediata desde la raíz hasta las puntas con duración de 4 a 6 meses.',
      dur: '150 min',
      price: 'S/ 220.00',
      before: 'ANTES · Frizz y porosidad alta',
      after: 'DESPUÉS · Brillo espejo y sellado sedoso',
    },
    balayage: {
      title: 'Balayage Dorado & Bio-Cauterización',
      desc: 'Iluminación progresiva sin marcar raíz combinada con terapia reconstructora para proteger el color y sellar puntas.',
      dur: '180 min',
      price: 'S/ 240.00',
      before: 'ANTES · Tono apagado y puntas resecas',
      after: 'DESPUÉS · Dimensión dorada y fibra sana',
    },
  };

  const state = {
    sedes: [...FALLBACK_SEDES],
    servicios: [...FALLBACK_SERVICIOS],
    estilistas: [],
    selectedSedeId: '',
    selectedCat: 'Alisados',
    selectedSlot: '',
  };

  function todayIso() {
    const now = new Date();
    const y = now.getFullYear();
    const m = String(now.getMonth() + 1).padStart(2, '0');
    const d = String(now.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  function esc(val) {
    return String(val ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function toast(msg) {
    const region = document.getElementById('toast-region');
    if (!region) return;
    const el = document.createElement('div');
    el.className = 'toast-item';
    el.textContent = msg;
    region.appendChild(el);
    setTimeout(() => el.remove(), 3500);
  }

  function resolveMediaUrl(rawUrl) {
    if (!rawUrl || !String(rawUrl).trim()) return '';
    const trimmed = String(rawUrl).trim();
    if (/^https?:\/\//i.test(trimmed)) return trimmed;
    const normalized = trimmed.startsWith('/') ? trimmed : `/${trimmed}`;
    if (API_BASE.startsWith('/')) {
      return `${window.location.origin}${normalized}`;
    }
    try {
      const origin = new URL(API_BASE).origin;
      return `${origin}${normalized}`;
    } catch (_) {
      return normalized;
    }
  }

  function setupBrandLogos() {
    let origin = window.location.origin;
    try {
      origin = new URL(API_BASE, window.location.href).origin;
    } catch (_) {}

    const candidates = [
      '../../assets/images/logo_ccente.png',
      '../admin/assets/logo_ccente.png',
      `${origin}/assets/images/logo_ccente.png`,
      `${origin}/brand/logo`,
    ];

    document.querySelectorAll('img[data-ccente-logo]').forEach((img) => {
      const box = img.parentElement;
      const monogram = box?.querySelector('.brand-monogram');
      const fallbackText = box?.parentElement?.querySelector('.brand-fallback-text');
      let idx = 0;

      const next = () => {
        if (idx >= candidates.length) {
          img.classList.add('hidden');
          box?.classList.remove('has-logo-img');
          if (monogram) monogram.classList.remove('hidden');
          if (fallbackText) fallbackText.classList.remove('hidden');
          return;
        }
        img.src = candidates[idx++];
      };

      img.addEventListener('load', () => {
        img.classList.remove('hidden');
        box?.classList.add('has-logo-img');
        if (monogram) monogram.classList.add('hidden');
        if (fallbackText) fallbackText.classList.add('hidden');
      });
      img.addEventListener('error', next);
      next();
    });
  }

  async function fetchJson(path) {
    const base = API_BASE.replace(/\/+$/, '');
    const res = await fetch(`${base}${path}`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return res.json();
  }

  function matchCategory(srvCat, tabCat) {
    if (!tabCat) return true;
    const c = String(srvCat || '').toLowerCase();
    const t = String(tabCat || '').toLowerCase();
    if (t.includes('tratamiento')) return c.includes('tratamiento');
    if (t.includes('botox')) return c.includes('botox');
    if (t.includes('color')) return c === 'color' || c.includes('colorimetr');
    if (t.includes('mecha')) return c.includes('mecha');
    if (t.includes('alisad')) return c.includes('alisad') || c.includes('lacead');
    if (t.includes('corte')) return c.includes('corte');
    if (t.includes('maquillaje')) return c.includes('maquillaje');
    if (t.includes('peinado')) return c.includes('peinado');
    return c === t;
  }

  function isHairService(srv) {
    return !/(facial|uñ|una|manicur|pedicur|masaje corporal|depila)/i.test(
      `${srv.nombre || ''} ${srv.categoria || ''}`
    );
  }

  async function loadCatalogo() {
    try {
      const qs = state.selectedSedeId ? `?sede_id=${state.selectedSedeId}` : '';
      const [sedesRes, srvsRes, estRes] = await Promise.all([
        fetchJson('/catalogo/sedes'),
        fetchJson(`/catalogo/servicios${qs}`),
        fetchJson('/catalogo/estilistas'),
      ]);

      if (Array.isArray(sedesRes.sedes) && sedesRes.sedes.length > 0) {
        state.sedes = sedesRes.sedes;
      }
      if (Array.isArray(srvsRes.servicios) && srvsRes.servicios.length > 0) {
        state.servicios = srvsRes.servicios.filter(isHairService);
      }
      if (Array.isArray(estRes.estilistas)) {
        state.estilistas = estRes.estilistas;
      }
    } catch (_) {
      // Mantiene catálogo editorial capilar de respaldo si el servidor aún no está encendido.
    }

    renderSedeButtons();
    renderServicesGrid();
    renderFeedGrid();
    renderSedesCards();
  }

  function renderSedeButtons() {
    const box = document.getElementById('public-sede-filter');
    if (!box) return;
    box.innerHTML = [
      `<button type="button" class="sede-btn ${state.selectedSedeId === '' ? 'active' : ''}" data-sede="">Todas las sedes</button>`,
      ...state.sedes.map(
        (s) =>
          `<button type="button" class="sede-btn ${String(state.selectedSedeId) === String(s.id) ? 'active' : ''}" data-sede="${s.id}">Sede ${esc(s.nombre)}</button>`
      ),
    ].join('');

    box.querySelectorAll('.sede-btn[data-sede]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        state.selectedSedeId = btn.dataset.sede;
        await loadCatalogo();
      });
    });
  }

  function renderServicesGrid() {
    const grid = document.getElementById('services-grid');
    if (!grid) return;

    const list = state.servicios.filter((s) => matchCategory(s.categoria, state.selectedCat));
    if (list.length === 0) {
      grid.innerHTML =
        '<div class="card muted" style="grid-column:1/-1;">No hay servicios registrados en esta categoría capilar por el momento.</div>';
      return;
    }

    grid.innerHTML = list
      .map((s) => {
        const imgUrl = resolveMediaUrl(s.imagen_url);
        const price = Number(s.precio_final ?? s.precio_base ?? s.precio ?? 0).toFixed(2);
        const dur = Number(s.duracion_final_min ?? s.duracion_base_min ?? 60);
        const mediaHtml = imgUrl
          ? `<img src="${esc(imgUrl)}" alt="${esc(s.nombre)}" />`
          : `<div class="service-media-fallback"><span>${esc(s.categoria || 'Cabello')}</span><small>CCENTE Salon Spa</small></div>`;

        return `
          <article class="service-card">
            <div class="service-media">
              ${mediaHtml}
              <span class="service-cat-tag">${esc(s.categoria)}</span>
            </div>
            <div class="service-body">
              <h3>${esc(s.nombre)}</h3>
              <p class="service-desc">${esc(s.descripcion || 'Protocolo capilar personalizado en Huancayo.')}</p>
              <div class="service-meta">
                <div>
                  <span class="service-price mono">S/ ${price}</span>
                  <div class="service-dur mono">${dur} min</div>
                </div>
                <button type="button" class="btn btn-gold btn-sm" data-reserve-srv="${s.id}">
                  Reservar
                </button>
              </div>
            </div>
          </article>`;
      })
      .join('');

    grid.querySelectorAll('button[data-reserve-srv]').forEach((btn) => {
      btn.addEventListener('click', () => openReserveModal(Number(btn.dataset.reserveSrv)));
    });
  }

  function renderFeedGrid() {
    const grid = document.getElementById('feed-grid');
    if (!grid) return;

    const curated = state.servicios.slice(0, 6).map((s) => ({
      id: s.id,
      title: s.nombre,
      tag: `${s.categoria} · S/ ${Number(s.precio_final ?? s.precio_base ?? 0).toFixed(0)}`,
      img: resolveMediaUrl(s.imagen_url),
    }));

    grid.innerHTML = curated
      .map(
        (item) => `
        <button type="button" class="feed-tile" data-feed-srv="${item.id}">
          ${item.img ? `<img src="${esc(item.img)}" alt="${esc(item.title)}" />` : ''}
          <div class="feed-overlay">
            <span>${esc(item.tag)}</span>
            <h3>${esc(item.title)}</h3>
            <small class="muted">Tocar para reservar fecha y hora →</small>
          </div>
        </button>`
      )
      .join('');

    grid.querySelectorAll('.feed-tile[data-feed-srv]').forEach((btn) => {
      btn.addEventListener('click', () => openReserveModal(Number(btn.dataset.feedSrv)));
    });
  }

  function renderSedesCards() {
    const box = document.getElementById('sedes-cards');
    if (!box) return;

    box.innerHTML = state.sedes
      .map(
        (s) => `
        <article class="card">
          <span class="eyebrow">SEDE HUANCAYO</span>
          <h3 style="margin:0 0 8px;">Sede ${esc(s.nombre)}</h3>
          <p class="muted" style="margin:0 0 12px;">${esc(s.direccion || 'Huancayo')}</p>
          <div style="display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;">
            <span class="mono" style="color:var(--gold-bright);">WhatsApp: ${esc(s.telefono || '952374069')}</span>
            <button type="button" class="btn btn-outline btn-sm" data-sede-reserve="${s.id}">
              Reservar en ${esc(s.nombre)}
            </button>
          </div>
        </article>`
      )
      .join('');

    box.querySelectorAll('button[data-sede-reserve]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.selectedSedeId = btn.dataset.sedeReserve;
        openReserveModal();
      });
    });
  }

  function setupBeforeAfterSlider() {
    const range = document.getElementById('ba-range');
    const beforeLayer = document.getElementById('ba-before-layer');
    const divider = document.getElementById('ba-divider');
    if (!range || !beforeLayer || !divider) return;

    const updateSplit = (val) => {
      const pct = Math.max(8, Math.min(92, Number(val || 50)));
      beforeLayer.style.width = `${pct}%`;
      divider.style.left = `${pct}%`;
    };

    range.addEventListener('input', (e) => updateSplit(e.target.value));
    updateSplit(range.value);

    document.querySelectorAll('#ba-presets .tab-btn[data-preset]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const preset = BA_PRESETS[btn.dataset.preset];
        if (!preset) return;
        document.querySelectorAll('#ba-presets .tab-btn').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        document.getElementById('ba-title').textContent = preset.title;
        document.getElementById('ba-desc').textContent = preset.desc;
        document.getElementById('ba-dur').textContent = preset.dur;
        document.getElementById('ba-price').textContent = preset.price;
        document.getElementById('ba-before-label').textContent = preset.before;
        document.getElementById('ba-after-label').textContent = preset.after;
      });
    });

    const baBtn = document.getElementById('ba-reserve-btn');
    if (baBtn) {
      baBtn.addEventListener('click', () => {
        const firstAlisado = state.servicios.find((s) =>
          matchCategory(s.categoria, 'Alisados')
        );
        openReserveModal(firstAlisado?.id || null);
      });
    }
  }

  // ==================== MODAL RESERVAR ====================
  async function loadModalSlots() {
    const sedeEl = document.getElementById('res-sede');
    const srvEl = document.getElementById('res-servicio');
    const fechaEl = document.getElementById('res-fecha');
    const estEl = document.getElementById('res-estilista');
    const slotsGrid = document.getElementById('res-slots-grid');
    const horaInput = document.getElementById('res-hora');
    if (!sedeEl || !srvEl || !fechaEl || !slotsGrid) return;

    slotsGrid.innerHTML = '<span class="muted">Consultando horarios disponibles...</span>';
    let slots = [];
    try {
      const qs = new URLSearchParams({
        sede_id: sedeEl.value,
        servicio_id: srvEl.value,
        fecha: fechaEl.value,
      });
      if (estEl.value) qs.set('estilista_id', estEl.value);
      const data = await fetchJson(`/citas/disponibilidad?${qs.toString()}`);
      slots = (data.slots || []).filter((s) => s.disponible);
    } catch (_) {
      slots = ['09:30', '11:00', '12:30', '15:00', '16:30', '18:00'].map((h) => ({
        hora_inicio: h,
        disponible: true,
      }));
    }

    if (slots.length === 0) {
      horaInput.value = '';
      slotsGrid.innerHTML =
        '<span class="muted">Sin cupos libres para esa fecha. Prueba otra fecha o sede.</span>';
      updateModalSummary();
      return;
    }

    state.selectedSlot = slots[0].hora_inicio;
    horaInput.value = state.selectedSlot;

    slotsGrid.innerHTML = slots
      .slice(0, 12)
      .map(
        (sl, idx) =>
          `<button type="button" class="slot-chip ${idx === 0 ? 'active' : ''}" data-slot="${esc(sl.hora_inicio)}">${esc(sl.hora_inicio)}</button>`
      )
      .join('');

    slotsGrid.querySelectorAll('.slot-chip[data-slot]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.selectedSlot = btn.dataset.slot;
        horaInput.value = state.selectedSlot;
        slotsGrid.querySelectorAll('.slot-chip').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        updateModalSummary();
      });
    });

    updateModalSummary();
  }

  function updateModalSummary() {
    const box = document.getElementById('res-summary-box');
    const sedeEl = document.getElementById('res-sede');
    const srvEl = document.getElementById('res-servicio');
    const fechaEl = document.getElementById('res-fecha');
    const horaEl = document.getElementById('res-hora');
    if (!box || !sedeEl || !srvEl) return;

    const sede = state.sedes.find((s) => String(s.id) === String(sedeEl.value));
    const srv = state.servicios.find((s) => String(s.id) === String(srvEl.value));
    const price = srv ? Number(srv.precio_final ?? srv.precio_base ?? 0).toFixed(2) : '0.00';

    box.innerHTML = `
      <strong>Resumen de reserva:</strong>
      ${esc(srv?.nombre || 'Servicio capilar')} · Sede ${esc(sede?.nombre || 'Centro')} ·
      <span class="mono">${esc(fechaEl.value)} ${esc(horaEl.value || '--:--')}</span> ·
      <strong class="mono" style="color:var(--gold-bright);">S/ ${price}</strong>`;
  }

  function openReserveModal(preselectedServicioId = null) {
    const modal = document.getElementById('reserve-modal-backdrop');
    const sedeEl = document.getElementById('res-sede');
    const srvEl = document.getElementById('res-servicio');
    const fechaEl = document.getElementById('res-fecha');
    const estEl = document.getElementById('res-estilista');
    if (!modal || !sedeEl || !srvEl) return;

    sedeEl.innerHTML = state.sedes
      .map(
        (s) =>
          `<option value="${s.id}" ${String(state.selectedSedeId) === String(s.id) ? 'selected' : ''}>Sede ${esc(s.nombre)} (${esc(s.direccion || '')})</option>`
      )
      .join('');

    srvEl.innerHTML = state.servicios
      .map(
        (s) =>
          `<option value="${s.id}" ${Number(preselectedServicioId) === Number(s.id) ? 'selected' : ''}>${esc(s.nombre)} · S/ ${Number(s.precio_final ?? s.precio_base ?? 0).toFixed(0)}</option>`
      )
      .join('');

    fechaEl.value = fechaEl.value || todayIso();
    fechaEl.min = todayIso();

    const refreshEstilistas = () => {
      const sId = Number(sedeEl.value);
      const list = state.estilistas.filter((e) => !e.sede_id || Number(e.sede_id) === sId);
      estEl.innerHTML = [
        '<option value="">Cualquiera disponible</option>',
        ...list.map((e) => `<option value="${e.id}">${esc(e.nombre_completo)}</option>`),
      ].join('');
    };

    sedeEl.onchange = () => {
      refreshEstilistas();
      loadModalSlots();
    };
    srvEl.onchange = loadModalSlots;
    fechaEl.onchange = loadModalSlots;
    estEl.onchange = loadModalSlots;

    refreshEstilistas();
    loadModalSlots();
    modal.classList.remove('hidden');
  }

  function closeReserveModal() {
    const modal = document.getElementById('reserve-modal-backdrop');
    if (modal) modal.classList.add('hidden');
  }

  function bindEvents() {
    const menuBtn = document.getElementById('mobile-menu-btn');
    const drawer = document.getElementById('mobile-drawer');
    if (menuBtn && drawer) {
      menuBtn.addEventListener('click', () => {
        const open = drawer.classList.toggle('hidden');
        menuBtn.setAttribute('aria-expanded', open ? 'false' : 'true');
      });
      drawer.querySelectorAll('a').forEach((a) =>
        a.addEventListener('click', () => drawer.classList.add('hidden'))
      );
    }

    document.querySelectorAll('#service-tabs .tab-btn[data-cat]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.selectedCat = btn.dataset.cat;
        document.querySelectorAll('#service-tabs .tab-btn').forEach((b) => {
          const active = b === btn;
          b.classList.toggle('active', active);
          b.setAttribute('aria-selected', active ? 'true' : 'false');
        });
        renderServicesGrid();
      });
    });

    document.getElementById('header-reserve-btn').addEventListener('click', () => openReserveModal());
    document.getElementById('hero-reserve-btn').addEventListener('click', () => openReserveModal());
    document.querySelectorAll('.js-open-reserve').forEach((btn) =>
      btn.addEventListener('click', () => openReserveModal())
    );

    document.getElementById('reserve-close-btn').addEventListener('click', closeReserveModal);
    document.getElementById('reserve-modal-backdrop').addEventListener('click', (e) => {
      if (e.target.id === 'reserve-modal-backdrop') closeReserveModal();
    });
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') closeReserveModal();
    });

    document.getElementById('reserve-form').addEventListener('submit', (e) => {
      e.preventDefault();
      const sedeId = document.getElementById('res-sede').value;
      const srvId = document.getElementById('res-servicio').value;
      const fecha = document.getElementById('res-fecha').value;
      const hora = document.getElementById('res-hora').value;
      const nombre = document.getElementById('res-nombre').value.trim();
      const tel = document.getElementById('res-telefono').value.trim();

      if (!hora) {
        toast('Selecciona un horario disponible para continuar.');
        return;
      }

      const sede = state.sedes.find((s) => String(s.id) === String(sedeId));
      const srv = state.servicios.find((s) => String(s.id) === String(srvId));
      const msg =
        `Hola CCENTE Salon Spa, deseo reservar una cita capilar:\n` +
        `• Clienta: ${nombre}\n` +
        `• Celular: ${tel}\n` +
        `• Sede: ${sede?.nombre || 'Centro'}\n` +
        `• Servicio: ${srv?.nombre || 'Tratamiento capilar'}\n` +
        `• Fecha y hora: ${fecha} a las ${hora}`;

      window.open(`https://wa.me/${SALON_WA_E164}?text=${encodeURIComponent(msg)}`, '_blank', 'noopener');
      closeReserveModal();
      toast('Abriendo WhatsApp del salón (952374069) para confirmar tu cita.');
    });
  }

  function init() {
    setupBrandLogos();
    setupBeforeAfterSlider();
    bindEvents();
    loadCatalogo();
  }

  init();
})();
