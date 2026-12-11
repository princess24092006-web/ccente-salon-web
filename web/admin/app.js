(() => {
  'use strict';

  const SALON_WHATSAPP_DEFAULT = '51952374069';
  const HAIR_CATEGORIES = [
    'Alisados',
    'Tratamientos',
    'Botox',
    'Color',
    'Mechas',
    'Corte',
    'Maquillaje',
    'Peinado',
  ];
  const CAT_CARDS_CONFIG = [
    { key: 'Alisados', label: 'Alisados', sub: 'Cacao, brasilero, orgánico, vegano y japonés' },
    { key: 'Tratamientos', label: 'Tratamientos', sub: 'Wella, Alfaparf, Davines, hidroshot y rizos' },
    { key: 'Botox', label: 'Botox', sub: 'Botox orgánico capilar sin formol' },
    { key: 'Color', label: 'Color', sub: 'Tinte raíz, baño de color, tinte completo y decapage' },
    { key: 'Mechas', label: 'Mechas', sub: 'Balayage, ombre, flamboyage, morena iluminada y blonde' },
    { key: 'Corte', label: 'Corte', sub: 'Diseño, puntas y brushing' },
    { key: 'Maquillaje', label: 'Maquillaje', sub: 'Maquillaje social y profesional' },
    { key: 'Peinado', label: 'Peinado', sub: 'Ondas, estilizado y recogido de gala' },
  ];
  const NON_HAIR_REGEX = /(facial|uñ|una|manicur|pedicur|masaje corporal|depila)/i;

  function resolveDefaultApiBase() {
    const isExpressHosted =
      window.location.port === '3000' ||
      /^\/admin(\/|$)/.test(window.location.pathname) ||
      (window.location.protocol === 'https:' &&
        window.location.hostname !== 'localhost' &&
        window.location.hostname !== '127.0.0.1');
    return isExpressHosted ? '/api' : 'http://localhost:3000/api';
  }

  const state = {
    token: localStorage.getItem('ccente_admin_token') || '',
    apiBase: localStorage.getItem('ccente_admin_api_base') || resolveDefaultApiBase(),
    user: null,
    activeTab: 'resumen',
    cmsTab: 'servicios',
    dirTab: 'clientas',
    sedeFiltro: '',
    fechaFiltro: todayIso(),
    searchQuery: '',
    agendaEstadoFiltro: '',
    servicioCatFiltro: '',
    servicioVisFiltro: 'all',
    cmsCatFiltro: '',
    cmsPromoFiltro: 'all',
    promoViewFiltro: 'all',
    personalRolFiltro: '',
    clientesFiltro: 'all',
    selectedFidelidadId: null,
    selectedFidelidadSedeId: '',
    selectedFidelidadDetalle: null,
    agendaCalYear: new Date().getFullYear(),
    agendaCalMonth: new Date().getMonth(),
    citasMes: [],
    realtimeTimer: null,
    resumen: null,
    sedes: [],
    servicios: [],
    promociones: [],
    citas: [],
    usuarios: [],
    clientesAdmin: [],
    clientesResumen: null,
    estilistas: [],
    fidelidadClientes: [],
    contenido: null,
  };

  // ==================== UTILIDADES ====================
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

  function formatHoraAmPm(hhmm) {
    if (!hhmm || !String(hhmm).includes(':')) return hhmm || '--:--';
    const [hStr, mStr] = String(hhmm).split(':');
    const h = Number(hStr);
    const m = Number(mStr);
    if (!Number.isFinite(h) || !Number.isFinite(m)) return String(hhmm);
    const suffix = h >= 12 ? 'PM' : 'AM';
    const h12 = h % 12 === 0 ? 12 : h % 12;
    return `${String(h12).padStart(2, '0')}:${String(m).padStart(2, '0')} ${suffix}`;
  }

  function formatMoney(val) {
    const n = Number(val || 0);
    return `S/ ${n.toFixed(2)}`;
  }

  function matchesSearch(textList) {
    const q = state.searchQuery.trim().toLowerCase();
    if (!q) return true;
    return textList.some((v) => String(v ?? '').toLowerCase().includes(q));
  }

  function matchServicioCategory(catValue, filterKey) {
    if (!filterKey) return true;
    const cat = String(catValue || '').trim().toLowerCase();
    const key = filterKey.trim().toLowerCase();
    if (key.includes('tratamiento')) {
      return cat.includes('tratamiento');
    }
    if (key.includes('botox')) {
      return cat.includes('botox');
    }
    if (key === 'color' || key.includes('colorimetr')) {
      return cat === 'color' || cat.includes('colorimetr');
    }
    if (key.includes('mecha')) {
      return cat.includes('mecha');
    }
    if (key.includes('alisad')) {
      return cat.includes('alisad') || cat.includes('lacead');
    }
    if (key.includes('corte')) {
      return cat.includes('corte');
    }
    if (key.includes('maquillaje')) {
      return cat.includes('maquillaje');
    }
    if (key.includes('peinado')) {
      return cat.includes('peinado');
    }
    return cat === key;
  }

  function getClientTier(c) {
    const sellosTot = Number(c.sellos_totales || 0);
    const canjes = Number(c.canjes_totales || 0);
    const comp = Number(c.citas_completadas || 0);
    if (canjes >= 1 || sellosTot >= 5) {
      return { label: 'VIP', cls: 'tier-vip' };
    }
    if (comp >= 2 || sellosTot >= 2) {
      return { label: 'Frecuente', cls: 'tier-frecuente' };
    }
    return { label: 'Nueva', cls: 'tier-nueva' };
  }

  function evaluatePasswordStrength(rawPassword) {
    const pw = String(rawPassword ?? '');
    const checks = {
      minLength: pw.length >= 8,
      hasUpper: /[A-Z]/.test(pw),
      hasLower: /[a-z]/.test(pw),
      hasNumber: /[0-9]/.test(pw),
      hasSpecial: /[^A-Za-z0-9\s]/.test(pw),
    };
    const score = Object.values(checks).filter(Boolean).length;
    const meetsStandards = score === 5;
    let level = 'BAJA';
    let label = 'Baja';
    if (meetsStandards) {
      level = 'ALTA';
      label = 'Alta';
    } else if (score >= 3) {
      level = 'MEDIA';
      label = 'Media';
    }
    return { level, label, score, total: 5, meetsStandards, checks };
  }

  function buildPasswordStrengthHtml(prefix) {
    return `
      <div class="pw-strength-box" id="${prefix}-pw-box">
        <div class="pw-strength-head">
          <span>Nivel de seguridad de contraseña</span>
          <span class="pw-level-pill pw-level-BAJA" id="${prefix}-pw-pill">Baja</span>
        </div>
        <div class="pw-bar-track">
          <div class="pw-bar-fill" id="${prefix}-pw-bar" style="width:0%;background:#E05260;"></div>
        </div>
        <div class="pw-checks-grid">
          <span class="pw-check-item" id="${prefix}-chk-len">○ Mínimo 8 caracteres</span>
          <span class="pw-check-item" id="${prefix}-chk-up">○ 1 letra mayúscula (A–Z)</span>
          <span class="pw-check-item" id="${prefix}-chk-low">○ 1 letra minúscula (a–z)</span>
          <span class="pw-check-item" id="${prefix}-chk-num">○ 1 número (0–9)</span>
          <span class="pw-check-item" id="${prefix}-chk-sym">○ 1 símbolo especial (!@#$%)</span>
        </div>
      </div>`;
  }

  function bindPasswordStrengthInput(inputEl, prefix) {
    if (!inputEl) return () => evaluatePasswordStrength('');
    const update = () => {
      const res = evaluatePasswordStrength(inputEl.value);
      const pill = document.getElementById(`${prefix}-pw-pill`);
      const bar = document.getElementById(`${prefix}-pw-bar`);
      if (pill) {
        pill.textContent = res.label;
        pill.className = `pw-level-pill pw-level-${res.level}`;
      }
      if (bar) {
        const pct = inputEl.value.length === 0 ? 0 : res.level === 'ALTA' ? 100 : res.level === 'MEDIA' ? 66 : 33;
        const color = res.level === 'ALTA' ? '#22C55E' : res.level === 'MEDIA' ? '#F5A623' : '#E05260';
        bar.style.width = `${pct}%`;
        bar.style.background = color;
      }
      const map = [
        ['len', res.checks.minLength, 'Mínimo 8 caracteres'],
        ['up', res.checks.hasUpper, '1 letra mayúscula (A–Z)'],
        ['low', res.checks.hasLower, '1 letra minúscula (a–z)'],
        ['num', res.checks.hasNumber, '1 número (0–9)'],
        ['sym', res.checks.hasSpecial, '1 símbolo especial (!@#$%)'],
      ];
      map.forEach(([key, ok, txt]) => {
        const el = document.getElementById(`${prefix}-chk-${key}`);
        if (el) {
          el.textContent = `${ok ? '✓' : '○'} ${txt}`;
          el.classList.toggle('ok', ok);
        }
      });
      return res;
    };
    inputEl.addEventListener('input', update);
    update();
    return update;
  }

  function toast(msg, isError = false) {
    const box = document.getElementById('toast-container');
    if (!box) return;
    const el = document.createElement('div');
    el.className = `toast${isError ? ' err' : ''}`;
    el.textContent = msg;
    box.appendChild(el);
    setTimeout(() => el.remove(), 3800);
  }

  function injectFallbackStyles() {
    if (document.getElementById('ccente-dynamic-styles')) return;
    const style = document.createElement('style');
    style.id = 'ccente-dynamic-styles';
    style.textContent = `
      .cc-mono { font-family: 'JetBrains Mono', monospace; font-variant-numeric: tabular-nums; }
      .cc-serif { font-family: 'Cormorant Garamond', Georgia, serif; }
      .cc-thumb { width: 46px; height: 46px; border-radius: 10px; object-fit: cover; border: 1px solid #2B2833; background: #0B0A0D; flex-shrink: 0; }
      .cc-thumb-empty { width: 46px; height: 46px; border-radius: 10px; border: 1px dashed #2B2833; background: #1F1D24; color: #DFBD52; display: inline-flex; align-items: center; justify-content: center; font-size: 0.72rem; font-weight: 700; flex-shrink: 0; }
      .cc-switch { position: relative; display: inline-flex; align-items: center; gap: 8px; cursor: pointer; user-select: none; }
      .cc-switch input { position: absolute; opacity: 0; width: 0; height: 0; }
      .cc-switch-track { width: 42px; height: 22px; border-radius: 999px; background: #1F1D24; border: 1px solid #2B2833; position: relative; transition: 0.2s ease; flex-shrink: 0; }
      .cc-switch-track::after { content: ''; position: absolute; top: 2px; left: 2px; width: 16px; height: 16px; border-radius: 50%; background: #9E98A6; transition: 0.2s ease; }
      .cc-switch input:checked + .cc-switch-track { background: rgba(223, 189, 82, 0.24); border-color: #DFBD52; }
      .cc-switch input:checked + .cc-switch-track::after { transform: translateX(20px); background: #DFBD52; }
      .cc-pill-walkin { display: inline-block; padding: 2px 7px; border-radius: 999px; font-size: 0.68rem; font-weight: 700; letter-spacing: 0.04em; background: rgba(223, 189, 82, 0.16); color: #F1D476; border: 1px solid rgba(223, 189, 82, 0.45); margin-left: 6px; vertical-align: middle; }
      .cc-pill-verified { display: inline-flex; align-items: center; gap: 6px; padding: 6px 11px; border-radius: 999px; font-size: 0.76rem; font-weight: 700; background: #0E2B1E; color: #22C55E; border: 1px solid rgba(34, 197, 94, 0.4); }
      .cc-pill-undo { border: none; background: rgba(224, 82, 96, 0.18); color: #FF7B87; border-radius: 999px; width: 20px; height: 20px; font-size: 0.72rem; font-weight: 800; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; padding: 0; line-height: 1; }
      .cc-pill-undo:hover { background: rgba(224, 82, 96, 0.38); color: #fff; }
      .cc-fid-sede-pills { display: flex; gap: 6px; flex-wrap: wrap; }
      .cc-fid-sede-pill { border: 1px solid #2B2833; background: #0B0A0D; color: #9E98A6; border-radius: 999px; padding: 4px 10px; font-size: 0.74rem; font-weight: 700; cursor: pointer; }
      .cc-fid-sede-pill.active { border-color: #DFBD52; background: rgba(223, 189, 82, 0.16); color: #F1D476; }
      .cc-mov-list { list-style: none; margin: 4px 0 0; padding: 0; display: flex; flex-direction: column; gap: 6px; }
      .cc-mov-item { display: flex; align-items: center; justify-content: space-between; gap: 8px; padding: 6px 8px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid #23202B; font-size: 0.78rem; }
      .cc-mov-del-btn { border: 1px solid rgba(224, 82, 96, 0.4); background: rgba(224, 82, 96, 0.12); color: #FF7B87; border-radius: 6px; padding: 2px 7px; font-size: 0.72rem; font-weight: 700; cursor: pointer; flex-shrink: 0; }
      .cc-mov-del-btn:hover { background: rgba(224, 82, 96, 0.3); color: #fff; }
      .cc-badge-nuevo { display: inline-block; padding: 2px 7px; border-radius: 999px; font-size: 0.68rem; font-weight: 800; letter-spacing: 0.04em; background: rgba(34, 197, 94, 0.16); color: #22C55E; border: 1px solid rgba(34, 197, 94, 0.45); margin-left: 6px; vertical-align: middle; }
      .cc-badge-hoy { display: inline-block; padding: 2px 7px; border-radius: 999px; font-size: 0.68rem; font-weight: 800; letter-spacing: 0.04em; background: rgba(223, 189, 82, 0.2); color: #F1D476; border: 1px solid rgba(223, 189, 82, 0.55); margin-left: 6px; vertical-align: middle; }
      .cc-origen-pill { display: inline-block; padding: 3px 9px; border-radius: 999px; font-size: 0.72rem; font-weight: 700; border: 1px solid #2B2833; background: #17161B; color: #E2DDD2; }
      .cc-origen-pill.google { border-color: rgba(76, 166, 255, 0.45); color: #7CC0FF; background: rgba(76, 166, 255, 0.12); }
      .cc-origen-pill.presencial { border-color: rgba(245, 166, 35, 0.45); color: #F5A623; background: rgba(245, 166, 35, 0.12); }
      .cc-estado-select { background: #17161B; color: #F6F3EB; border: 1px solid #2B2833; border-radius: 999px; padding: 5px 11px; font-size: 0.78rem; font-weight: 700; cursor: pointer; }
      .cc-estado-select.st-COMPLETADA { border-color: rgba(34, 197, 94, 0.55); color: #22C55E; background: #0E2B1E; }
      .cc-estado-select.st-CONFIRMADA { border-color: rgba(223, 189, 82, 0.55); color: #F1D476; background: rgba(223, 189, 82, 0.12); }
      .cc-estado-select.st-EN_PROCESO { border-color: rgba(76, 166, 255, 0.55); color: #4CA6FF; background: rgba(76, 166, 255, 0.14); }
      .cc-estado-select.st-PENDIENTE_WHATSAPP { border-color: rgba(245, 166, 35, 0.55); color: #F5A623; background: rgba(245, 166, 35, 0.14); }
      .cc-estado-select.st-CANCELADA { border-color: rgba(224, 82, 96, 0.55); color: #E05260; background: rgba(224, 82, 96, 0.14); }
      .cc-stamps-grid { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 8px; margin: 12px 0; }
      .cc-stamp-cell { aspect-ratio: 1 / 1; border-radius: 10px; border: 1px dashed #2B2833; background: #0B0A0D; display: flex; flex-direction: column; align-items: center; justify-content: center; font-family: 'Source Code Pro', monospace; font-size: 0.78rem; color: #9E98A6; transition: transform 0.14s ease, border-color 0.14s ease; }
      .cc-stamp-cell.filled { border-style: solid; border-color: #DFBD52; background: linear-gradient(145deg, rgba(223, 189, 82, 0.25), rgba(223, 189, 82, 0.08)); color: #F1D476; font-weight: 700; box-shadow: inset 0 0 12px rgba(223, 189, 82, 0.14); }
      .cc-tier-badge { display: inline-block; padding: 2px 9px; border-radius: 999px; font-size: 0.72rem; font-weight: 700; border: 1px solid #2B2833; }
      .cc-tier-badge.tier-vip { background: rgba(223, 189, 82, 0.2); color: #F1D476; border-color: #DFBD52; }
      .cc-tier-badge.tier-frecuente { background: rgba(76, 166, 255, 0.14); color: #4CA6FF; border-color: rgba(76, 166, 255, 0.4); }
      .cc-tier-badge.tier-nueva { background: rgba(255, 255, 255, 0.05); color: #9E98A6; }
      .cc-sede-chip { display: inline-block; padding: 2px 8px; border-radius: 6px; font-size: 0.74rem; background: #0B0A0D; border: 1px solid #2B2833; color: #F1D476; margin: 2px 4px 2px 0; }
      .cc-sede-chip.inactive { opacity: 0.45; text-decoration: line-through; color: #9E98A6; }
      .cc-sede-card { cursor: pointer; transition: border-color 0.16s ease, transform 0.14s ease; }
      .cc-sede-card:hover { transform: translateY(-2px); border-color: rgba(223, 189, 82, 0.65) !important; }
    `;
    document.head.appendChild(style);
  }

  function setupBrandLogos() {
    let origin = window.location.origin;
    try {
      const parsed = new URL(state.apiBase, window.location.href);
      origin = parsed.origin;
    } catch (_) {
      // ignore
    }

    const candidates = [
      '../../assets/images/logo_ccente.png',
      './assets/logo_ccente.png',
      `${origin}/assets/images/logo_ccente.png`,
      `${origin}/brand/logo`,
    ];

    document.querySelectorAll('img[data-ccente-logo]').forEach((img) => {
      const wrap = img.parentElement;
      const emblem = wrap?.querySelector('.brand-emblem');
      const fallbackText = wrap?.parentElement?.querySelector('.brand-fallback-text');
      let idx = 0;

      const tryNext = () => {
        if (idx >= candidates.length) {
          img.classList.add('hidden');
          wrap?.classList.remove('has-logo-img');
          if (emblem) emblem.classList.remove('hidden');
          if (fallbackText) fallbackText.classList.remove('hidden');
          return;
        }
        img.src = candidates[idx++];
      };

      img.addEventListener('load', () => {
        img.classList.remove('hidden');
        wrap?.classList.add('has-logo-img');
        if (emblem) emblem.classList.add('hidden');
        if (fallbackText) fallbackText.classList.add('hidden');
      });
      img.addEventListener('error', tryNext);
      tryNext();
    });
  }

  // ==================== HTTP CLIENT ====================
  async function api(path, options = {}) {
    const base = state.apiBase.replace(/\/+$/, '');
    const url = `${base}${path.startsWith('/') ? path : `/${path}`}`;
    const headers = {
      Accept: 'application/json',
      'X-Client-Platform': 'web',
      ...(options.body ? { 'Content-Type': 'application/json' } : {}),
      ...(state.token ? { Authorization: `Bearer ${state.token}` } : {}),
    };
    const res = await fetch(url, {
      method: options.method || 'GET',
      headers,
      body: options.body ? JSON.stringify(options.body) : undefined,
    });
    let data = {};
    try {
      data = await res.json();
    } catch (_) {
      data = {};
    }
    if (!res.ok) {
      const err = new Error(data.error || data.message || `Error HTTP ${res.status}`);
      err.status = res.status;
      throw err;
    }
    return data;
  }

  function resolveMediaUrl(rawUrl) {
    if (!rawUrl || !String(rawUrl).trim()) return '';
    const trimmed = String(rawUrl).trim();
    if (/^https?:\/\//i.test(trimmed)) return trimmed;
    const base = state.apiBase.replace(/\/+$/, '');
    const normalizedPath = trimmed.startsWith('/') ? trimmed : `/${trimmed}`;
    if (base.startsWith('/')) {
      return `${window.location.origin}${normalizedPath}`;
    }
    try {
      const parsed = new URL(base);
      return `${parsed.origin}${normalizedPath}`;
    } catch (_) {
      return normalizedPath;
    }
  }

  async function apiMultipart(path, { method = 'POST', formData }) {
    const base = state.apiBase.replace(/\/+$/, '');
    const url = `${base}${path.startsWith('/') ? path : `/${path}`}`;
    const headers = {
      Accept: 'application/json',
      'X-Client-Platform': 'web',
      ...(state.token ? { Authorization: `Bearer ${state.token}` } : {}),
    };
    const res = await fetch(url, {
      method,
      headers,
      body: formData,
    });
    let data = {};
    try {
      data = await res.json();
    } catch (_) {
      data = {};
    }
    if (!res.ok) {
      const err = new Error(data.error || data.message || `Error HTTP ${res.status}`);
      err.status = res.status;
      throw err;
    }
    return data;
  }

  // ==================== AUTH & SHELL ====================
  function showLogin() {
    document.getElementById('login-view').classList.remove('hidden');
    document.getElementById('dashboard-view').classList.add('hidden');
  }

  function showDashboard() {
    document.getElementById('login-view').classList.add('hidden');
    document.getElementById('dashboard-view').classList.remove('hidden');
    updateAdminHeaderBadge();
  }

  function getInitials(fullName) {
    const clean = String(fullName || '').trim();
    const parts = clean.split(/\s+/).filter(Boolean);
    if (parts.length >= 2) {
      return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
    }
    return clean.slice(0, 2).toUpperCase() || 'CC';
  }

  function renderUserAvatarHtml(userLike) {
    const initials = getInitials(userLike?.nombre_completo);
    const url = resolveMediaUrl(userLike?.avatar_url);
    if (url) {
      return `<div class="cc-user-avatar"><img src="${esc(url)}" alt="${esc(userLike?.nombre_completo || 'Usuario')}" /></div>`;
    }
    return `<div class="cc-user-avatar">${esc(initials)}</div>`;
  }

  function updateAdminHeaderBadge() {
    const fullName = state.user?.nombre_completo || 'Administradora';
    const initials = getInitials(fullName);
    const avatarUrl = resolveMediaUrl(state.user?.avatar_url);

    const avatarEl = document.getElementById('admin-avatar-initials');
    const nameEl = document.getElementById('admin-name-label');
    const sedeEl = document.getElementById('admin-sede-indicator');
    if (avatarEl) {
      avatarEl.innerHTML = avatarUrl
        ? `<img src="${esc(avatarUrl)}" alt="${esc(fullName)}" />`
        : esc(initials);
    }
    if (nameEl) nameEl.textContent = fullName;
    if (sedeEl) {
      const activeSede = state.sedes.find((s) => String(s.id) === String(state.sedeFiltro));
      sedeEl.textContent = activeSede ? `Sede ${activeSede.nombre}` : 'Todas las sedes';
    }
  }

  function closeMobileSidebar() {
    const sidebar = document.getElementById('sidebar');
    const backdrop = document.getElementById('sidebar-backdrop');
    if (sidebar) sidebar.classList.remove('mobile-open');
    if (backdrop) backdrop.classList.add('hidden');
  }

  function toggleSidebar() {
    const sidebar = document.getElementById('sidebar');
    const backdrop = document.getElementById('sidebar-backdrop');
    if (!sidebar) return;
    if (window.innerWidth <= 960) {
      const open = sidebar.classList.toggle('mobile-open');
      if (backdrop) backdrop.classList.toggle('hidden', !open);
    } else {
      sidebar.classList.toggle('collapsed');
    }
  }

  function stopRealtimeSync() {
    if (state.realtimeTimer) {
      clearInterval(state.realtimeTimer);
      state.realtimeTimer = null;
    }
  }

  function startRealtimeSync() {
    stopRealtimeSync();
    state.realtimeTimer = setInterval(async () => {
      if (!state.token || document.hidden) return;
      const modal = document.getElementById('modal-backdrop');
      if (modal && !modal.classList.contains('hidden')) return;
      try {
        await Promise.all([loadClientesModulo({ silent: true }), loadFidelidad({ silent: true })]);
      } catch (_) {}
    }, 8000);
  }

  function logout() {
    stopRealtimeSync();
    state.token = '';
    state.user = null;
    localStorage.removeItem('ccente_admin_token');
    showLogin();
  }

  async function init() {
    injectFallbackStyles();
    setupBrandLogos();
    document.getElementById('api-base-input').value = state.apiBase;
    document.getElementById('global-fecha-input').value = state.fechaFiltro;
    bindStaticEvents();

    if (!state.token) {
      showLogin();
      return;
    }

    try {
      const me = await api('/auth/me');
      if (!me.usuario || String(me.usuario.rol).toUpperCase() !== 'ADMIN') {
        throw new Error('Acceso exclusivo para el rol ADMIN.');
      }
      state.user = me.usuario;
      showDashboard();
      startRealtimeSync();
      await loadAllData();
    } catch (_) {
      logout();
    }
  }

  function bindStaticEvents() {
    document.getElementById('login-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const btn = document.getElementById('login-submit-btn');
      const apiInput = document.getElementById('api-base-input').value.trim();
      if (apiInput) {
        state.apiBase = apiInput;
        localStorage.setItem('ccente_admin_api_base', apiInput);
      }

      btn.disabled = true;
      btn.textContent = 'Ingresando...';
      try {
        const dniVal = (document.getElementById('login-dni')?.value || '').replace(/\D/g, '');
        if (!/^\d{8}$/.test(dniVal) || /^0+$/.test(dniVal)) {
          throw new Error('Ingresa tu número de DNI válido (8 dígitos).');
        }
        const res = await api('/auth/login', {
          method: 'POST',
          body: {
            email: document.getElementById('login-identifier').value.trim(),
            dni: dniVal,
            password: document.getElementById('login-password').value,
            client_platform: 'web',
          },
        });
        if (!res.usuario || String(res.usuario.rol).toUpperCase() !== 'ADMIN') {
          throw new Error('Acceso web restringido únicamente al rol ADMIN.');
        }
        state.token = res.token;
        state.user = res.usuario;
        localStorage.setItem('ccente_admin_token', res.token);
        showDashboard();
        startRealtimeSync();
        toast('Bienvenida, Administradora.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      } finally {
        btn.disabled = false;
        btn.textContent = 'Ingresar al Panel de Control';
      }
    });

    document.getElementById('logout-btn').addEventListener('click', logout);
    document.getElementById('admin-profile-btn').addEventListener('click', openOwnProfileModal);
    document.getElementById('sidebar-toggle-btn').addEventListener('click', toggleSidebar);
    document.getElementById('sidebar-mobile-close')?.addEventListener('click', closeMobileSidebar);
    document.getElementById('sidebar-backdrop').addEventListener('click', closeMobileSidebar);

    document.getElementById('refresh-all-btn').addEventListener('click', async () => {
      await loadAllData();
      toast('Datos sincronizados con PostgreSQL.');
    });

    document.getElementById('global-fecha-input').addEventListener('change', async (e) => {
      state.fechaFiltro = e.target.value || '';
      if (state.fechaFiltro) {
        const parts = state.fechaFiltro.split('-').map(Number);
        if (parts.length === 3 && Number.isFinite(parts[0]) && Number.isFinite(parts[1])) {
          state.agendaCalYear = parts[0];
          state.agendaCalMonth = parts[1] - 1;
        }
      }
      await Promise.all([loadResumen(), loadCitas(), loadAgendaCalendarCounts()]);
    });

    const searchInput = document.getElementById('global-search-input');
    const searchClearBtn = document.getElementById('search-clear-btn');

    searchInput.addEventListener('input', (e) => {
      state.searchQuery = e.target.value || '';
      if (searchClearBtn) {
        searchClearBtn.classList.toggle('hidden', !state.searchQuery.trim());
      }
      renderSearchAffectedViews();
    });

    if (searchClearBtn) {
      searchClearBtn.addEventListener('click', () => {
        searchInput.value = '';
        state.searchQuery = '';
        searchClearBtn.classList.add('hidden');
        renderSearchAffectedViews();
        searchInput.focus();
      });
    }

    document.addEventListener('keydown', (e) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        searchInput.focus();
      } else if (e.key === 'Escape') {
        const modal = document.getElementById('modal-backdrop');
        if (modal && !modal.classList.contains('hidden')) {
          closeModal();
        } else if (state.searchQuery) {
          searchInput.value = '';
          state.searchQuery = '';
          if (searchClearBtn) searchClearBtn.classList.add('hidden');
          renderSearchAffectedViews();
        }
      }
    });

    document.querySelectorAll('#nav-list .nav-item[data-tab]').forEach((btn) => {
      btn.addEventListener('click', () => switchTab(btn.dataset.tab));
    });

    document.getElementById('btn-add-srv-promo-top').addEventListener('click', openAddChoiceModal);
    document.getElementById('btn-cms-add').addEventListener('click', () => {
      if (state.cmsTab === 'promociones') {
        openPromoModal(null);
      } else {
        openServicioModal(null);
      }
    });

    document.querySelectorAll('#cms-tabs .seg-btn[data-cms]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.cmsTab = btn.dataset.cms;
        document.querySelectorAll('#cms-tabs .seg-btn').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        const addBtn = document.getElementById('btn-cms-add');
        if (addBtn) {
          addBtn.textContent =
            state.cmsTab === 'promociones' ? '+ Nueva Promoción' : '+ Nuevo Servicio';
        }
        renderCmsContent();
      });
    });

    document.querySelectorAll('#dir-tabs .seg-btn[data-dir]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.dirTab = btn.dataset.dir;
        document.querySelectorAll('#dir-tabs .seg-btn').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderDirectorio();
      });
    });

    document.querySelectorAll('#agenda-estado-pills .filter-pill[data-estado]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.agendaEstadoFiltro = btn.dataset.estado;
        document.querySelectorAll('#agenda-estado-pills .filter-pill').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderAgenda();
      });
    });

    document.querySelectorAll('#servicios-vis-pills .filter-pill[data-vis]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.servicioVisFiltro = btn.dataset.vis;
        document.querySelectorAll('#servicios-vis-pills .filter-pill').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderServicios();
      });
    });

    document.querySelectorAll('#personal-rol-pills .filter-pill[data-rol]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.personalRolFiltro = btn.dataset.rol;
        document.querySelectorAll('#personal-rol-pills .filter-pill').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderPersonal();
      });
    });

    document.querySelectorAll('#promo-filter-pills .filter-pill[data-promo-filter]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.promoViewFiltro = btn.dataset.promoFilter;
        document.querySelectorAll('#promo-filter-pills .filter-pill').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderPromociones();
      });
    });

    document.getElementById('new-cita-btn').addEventListener('click', openNewCitaModal);
    document.getElementById('new-clienta-btn')?.addEventListener('click', () => openUsuarioModal(null, 'CLIENTE'));
    document.getElementById('clientes-add-btn')?.addEventListener('click', () => openUsuarioModal(null, 'CLIENTE'));
    document.getElementById('refresh-clientes-btn')?.addEventListener('click', async () => {
      await loadClientesModulo();
      toast('Listado de clientes actualizado.');
    });
    document.querySelectorAll('#clientes-filter-pills .filter-pill[data-cli-filter]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.clientesFiltro = btn.dataset.cliFilter;
        document.querySelectorAll('#clientes-filter-pills .filter-pill').forEach((b) =>
          b.classList.toggle('active', b === btn)
        );
        renderClientesModulo();
      });
    });
    document.getElementById('new-servicio-btn').addEventListener('click', () => openServicioModal(null));
    document.getElementById('new-promo-btn').addEventListener('click', () => openPromoModal(null));
    document.getElementById('new-personal-btn').addEventListener('click', () => openUsuarioModal(null, 'ESTILISTA'));
    document.getElementById('contenido-form').addEventListener('submit', saveContenido);

    document.getElementById('modal-close-btn').addEventListener('click', closeModal);
    document.getElementById('modal-backdrop').addEventListener('click', (e) => {
      if (e.target.id === 'modal-backdrop') closeModal();
    });
  }

  function switchTab(tab) {
    state.activeTab = tab;
    document.querySelectorAll('#nav-list .nav-item[data-tab]').forEach((b) =>
      b.classList.toggle('active', b.dataset.tab === tab)
    );
    document.querySelectorAll('.tab-panel').forEach((panel) => {
      const match = panel.id === `tab-${tab}`;
      panel.classList.toggle('active', match);
      panel.classList.toggle('hidden', !match);
    });
    closeMobileSidebar();
    if (tab === 'agenda') {
      renderAgendaCalendar();
      loadCitas();
      loadAgendaCalendarCounts();
    } else if (tab === 'clientes') {
      loadClientesModulo();
      loadFidelidad();
    }
  }

  function renderSearchAffectedViews() {
    renderResumenAgenda();
    renderCmsContent();
    renderDirectorio();
    renderAgenda();
    renderFidelidadInspector();
    renderAgendaClientas();
    renderClientesModulo();
    renderServicios();
    renderPromociones();
    renderPersonal();
  }

  // ==================== CARGA DE DATOS ====================
  async function loadAllData() {
    try {
      const [sedesRes, srvsRes, promosRes, estRes, contRes, usrRes] = await Promise.all([
        api('/admin/sedes'),
        api('/admin/servicios'),
        api('/admin/promociones'),
        api('/catalogo/estilistas'),
        api('/admin/contenido'),
        api('/admin/usuarios'),
      ]);

      state.sedes = sedesRes.sedes || [];
      state.servicios = srvsRes.servicios || [];
      state.promociones = promosRes.promociones || [];
      state.estilistas = estRes.estilistas || [];
      state.contenido = contRes.contenido || null;
      state.usuarios = usrRes.usuarios || [];

      renderSedeSidebarList();
      updateAdminHeaderBadge();
      renderContenido();

      await Promise.all([loadResumen(), loadCitas(), loadAgendaCalendarCounts(), loadFidelidad(), loadClientesModulo()]);
      renderCmsContent();
      renderDirectorio();
      renderAgendaClientas();
      renderClientesModulo();
      renderServicios();
      renderPromociones();
      renderPersonal();
    } catch (err) {
      if (err.status === 401 || err.status === 403) {
        logout();
        toast('Sesión expirada. Inicia sesión como ADMIN.', true);
      } else {
        toast(err.message, true);
      }
    }
  }

  async function loadResumen() {
    const qs = new URLSearchParams({ fecha: state.fechaFiltro || todayIso() });
    if (state.sedeFiltro) qs.set('sede_id', state.sedeFiltro);
    const res = await api(`/admin/resumen?${qs.toString()}`);
    state.resumen = res.resumen || {};
    renderKpis(state.resumen);
    renderSedesSummary();
  }

  async function loadAgendaCalendarCounts() {
    try {
      const qs = new URLSearchParams();
      if (state.sedeFiltro) qs.set('sede_id', state.sedeFiltro);
      const data = await api(`/admin/citas?${qs.toString()}`);
      state.citasMes = data.citas || [];
      renderAgendaCalendar();
    } catch (_) {}
  }

  async function loadCitas() {
    const qs = new URLSearchParams();
    if (state.sedeFiltro) qs.set('sede_id', state.sedeFiltro);
    if (state.fechaFiltro) qs.set('fecha', state.fechaFiltro);
    const data = await api(`/admin/citas?${qs.toString()}`);
    state.citas = data.citas || [];
    renderResumenAgenda();
    renderAgenda();
    renderAgendaCalendar();
  }

  async function loadFidelidad({ silent = false } = {}) {
    try {
      const qs = new URLSearchParams();
      if (state.sedeFiltro) qs.set('sede_id', state.sedeFiltro);
      const data = await api(`/fidelidad/clientes?${qs.toString()}`);
      state.fidelidadClientes = data.clientes || [];
      if (state.sedeFiltro) {
        state.selectedFidelidadSedeId = String(state.sedeFiltro);
      }

      if (
        state.selectedFidelidadId &&
        state.fidelidadClientes.some((c) => Number(c.cliente_id) === Number(state.selectedFidelidadId))
      ) {
        await selectFidelidadCliente(state.selectedFidelidadId, state.selectedFidelidadSedeId || null);
      } else if (state.fidelidadClientes.length > 0) {
        await selectFidelidadCliente(
          state.fidelidadClientes[0].cliente_id,
          state.selectedFidelidadSedeId || null
        );
      } else {
        state.selectedFidelidadId = null;
        state.selectedFidelidadDetalle = null;
        renderFidelidadInspector();
      }
      renderDirectorio();
      renderAgendaClientas();
      renderClientesModulo();
    } catch (err) {
      if (!silent) toast(err.message, true);
    }
  }

  async function selectFidelidadCliente(clienteId, sedeIdOverride = null) {
    state.selectedFidelidadId = Number(clienteId);
    const cliRow = state.fidelidadClientes.find(
      (c) => Number(c.cliente_id) === Number(clienteId)
    );
    const resolvedSedeId =
      sedeIdOverride !== null && sedeIdOverride !== undefined && String(sedeIdOverride).trim() !== ''
        ? String(sedeIdOverride)
        : state.sedeFiltro
          ? String(state.sedeFiltro)
          : state.selectedFidelidadSedeId
            ? String(state.selectedFidelidadSedeId)
            : cliRow?.sede_fidelidad_id || cliRow?.sede_id
              ? String(cliRow.sede_fidelidad_id || cliRow.sede_id)
              : state.sedes[0]?.id
                ? String(state.sedes[0].id)
                : '';

    state.selectedFidelidadSedeId = resolvedSedeId;
    try {
      const qs = resolvedSedeId ? `?sede_id=${encodeURIComponent(resolvedSedeId)}` : '';
      const detalle = await api(`/fidelidad/clientes/${clienteId}${qs}`);
      state.selectedFidelidadDetalle = detalle;
      if (detalle?.sede_actual?.id) {
        state.selectedFidelidadSedeId = String(detalle.sede_actual.id);
      }
    } catch (_) {
      state.selectedFidelidadDetalle = null;
    }
    renderFidelidadInspector();
  }

  function renderSedeSidebarList() {
    const box = document.getElementById('sede-filter-list');
    if (!box) return;
    const totalCount = state.resumen?.total_activas;
    const countBadge = Number.isFinite(totalCount) ? `<span class="sede-count">${totalCount}</span>` : '';

    const allBtn = `
      <button type="button" class="sede-filter-btn ${state.sedeFiltro === '' ? 'active' : ''}" data-sede="" title="Todas las sedes">
        <span class="nav-icon"><i class='bx bx-buildings'></i></span>
        <span class="sede-label">Todas las sedes</span>
        ${countBadge}
      </button>`;

    const sedeBtns = state.sedes
      .filter((s) => s.activo !== false)
      .map(
        (s) => `
          <button type="button" class="sede-filter-btn ${String(state.sedeFiltro) === String(s.id) ? 'active' : ''}" data-sede="${s.id}" title="Sede ${esc(s.nombre)}">
            <span class="nav-icon"><i class='bx bx-map-pin'></i></span>
            <span class="sede-label">Sede ${esc(s.nombre)}</span>
          </button>`
      )
      .join('');

    box.innerHTML = allBtn + sedeBtns;
    box.querySelectorAll('.sede-filter-btn[data-sede]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        state.sedeFiltro = btn.dataset.sede;
        renderSedeSidebarList();
        updateAdminHeaderBadge();
        closeMobileSidebar();
        await Promise.all([loadResumen(), loadCitas(), loadAgendaCalendarCounts(), loadFidelidad(), loadClientesModulo()]);
        renderCmsContent();
        renderAgendaClientas();
        renderClientesModulo();
        renderServicios();
        renderPromociones();
        renderPersonal();
      });
    });
  }

  // ==================== VISTA 1: RESUMEN Y KPIS ====================
  function renderKpis(r) {
    const strip = document.getElementById('kpi-strip');
    if (!strip || !r) return;

    const total = Number(r.total_activas || 0);
    const ayer = Number(r.total_ayer || 0);
    const comp = Number(r.completadas || 0);
    const walkIns = Number(r.walk_ins || 0);
    const fidMarked = Number(r.fidelidades_marcadas || 0);

    let deltaLabel = `${ayer} ayer`;
    let deltaTone = '';
    if (ayer > 0) {
      const diffPct = Math.round(((total - ayer) / ayer) * 100);
      deltaLabel = `${diffPct >= 0 ? '+' : ''}${diffPct}% vs ayer`;
      deltaTone = diffPct >= 0 ? 'ok' : 'warn';
    } else if (total > 0) {
      deltaLabel = `+${total} hoy`;
      deltaTone = 'ok';
    }

    const compPct = total > 0 ? Math.round((comp / total) * 100) : 0;

    strip.innerHTML = `
      <button type="button" class="kpi-card" data-kpi-action="agenda">
        <div class="kpi-top">
          <span class="kpi-label">Citas de Hoy</span>
          <span class="kpi-icon-box" aria-hidden="true"><i class='bx bx-calendar'></i></span>
        </div>
        <div class="kpi-bottom">
          <strong class="kpi-value">${total}</strong>
          <span class="kpi-pill ${deltaTone}">${esc(deltaLabel)}</span>
        </div>
        <div class="kpi-hint"><span>Ver agenda completa</span><i class='bx bx-right-arrow-alt'></i></div>
      </button>
      <button type="button" class="kpi-card" data-kpi-action="completadas">
        <div class="kpi-top">
          <span class="kpi-label">Atenciones Completadas</span>
          <span class="kpi-icon-box" aria-hidden="true"><i class='bx bx-check-circle'></i></span>
        </div>
        <div class="kpi-bottom">
          <strong class="kpi-value">${comp}</strong>
          <span class="kpi-pill ok">${compPct}% del día</span>
        </div>
        <div class="kpi-hint"><span>Filtrar completadas</span><i class='bx bx-right-arrow-alt'></i></div>
      </button>
      <button type="button" class="kpi-card" data-kpi-action="walkin">
        <div class="kpi-top">
          <span class="kpi-label">Citas Walk-in</span>
          <span class="kpi-icon-box" aria-hidden="true"><i class='bx bx-user-check'></i></span>
        </div>
        <div class="kpi-bottom">
          <strong class="kpi-value">${walkIns}</strong>
          <span class="kpi-pill warn">Recepción / Walk-in</span>
        </div>
        <div class="kpi-hint"><span>Registrar Walk-in</span><i class='bx bx-plus'></i></div>
      </button>
      <button type="button" class="kpi-card" data-kpi-action="fidelidad">
        <div class="kpi-top">
          <span class="kpi-label">Fidelidades Marcadas</span>
          <span class="kpi-icon-box" aria-hidden="true"><i class='bx bx-star'></i></span>
        </div>
        <div class="kpi-bottom">
          <strong class="kpi-value">${fidMarked}</strong>
          <span class="kpi-pill">Solo Admin</span>
        </div>
        <div class="kpi-hint"><span>Abrir tarjeta de sellos</span><i class='bx bx-right-arrow-alt'></i></div>
      </button>`;

    strip.querySelectorAll('.kpi-card[data-kpi-action]').forEach((card) => {
      card.addEventListener('click', () => {
        const act = card.dataset.kpiAction;
        if (act === 'agenda') {
          state.agendaEstadoFiltro = '';
          document.querySelectorAll('#agenda-estado-pills .filter-pill').forEach((b) =>
            b.classList.toggle('active', b.dataset.estado === '')
          );
          switchTab('agenda');
          renderAgenda();
        } else if (act === 'completadas') {
          state.agendaEstadoFiltro = 'COMPLETADA';
          document.querySelectorAll('#agenda-estado-pills .filter-pill').forEach((b) =>
            b.classList.toggle('active', b.dataset.estado === 'COMPLETADA')
          );
          switchTab('agenda');
          renderAgenda();
        } else if (act === 'walkin') {
          openNewCitaModal();
        } else if (act === 'fidelidad') {
          switchTab('clientes');
          const insp = document.getElementById('fidelidad-inspector-card');
          if (insp) insp.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
        }
      });
    });

    renderSedeSidebarList();
  }

  function buildEstadoSelectHtml(c) {
    const estados = [
      { v: 'PENDIENTE_WHATSAPP', label: 'Pendiente WhatsApp' },
      { v: 'CONFIRMADA', label: 'Confirmada' },
      { v: 'EN_PROCESO', label: 'En atención' },
      { v: 'COMPLETADA', label: 'Completada' },
      { v: 'CANCELADA', label: 'Cancelada' },
    ];
    const opts = estados
      .map((st) => `<option value="${st.v}" ${c.estado === st.v ? 'selected' : ''}>${st.label}</option>`)
      .join('');
    return `<select class="cc-estado-select st-${esc(c.estado)}" data-action="estado-select" data-id="${c.id}" aria-label="Estado de cita">${opts}</select>`;
  }

  function buildFidelidadActionHtml(c) {
    if (c.fidelidad_marcada) {
      return `
        <span class="cc-pill-verified">
          ✓ Sello Verificado (+1)
          <button type="button" class="cc-pill-undo" data-action="desmarcar-fidelidad-cita" data-cita-id="${c.id}" title="Eliminar marcación de esta cita">✕</button>
        </span>`;
    }
    if (!c.cliente_id) {
      return `<span class="muted" style="font-size:0.78rem;">Sin perfil</span>`;
    }
    if (c.estado === 'CANCELADA') {
      return `<span class="muted" style="font-size:0.78rem;">Cancelada</span>`;
    }
    return `
      <button type="button" class="btn btn-sm btn-gold"
        data-action="marcar-fidelidad-cita"
        data-cita-id="${c.id}"
        data-cliente-id="${c.cliente_id}"
        data-sede-id="${c.sede_id || ''}"
        data-servicio="${esc(c.servicio_nombre || '')}">
        Marcar Fidelidad (+1)
      </button>`;
  }

  function bindAgendaRowHandlers(container) {
    container.querySelectorAll('select[data-action="estado-select"]').forEach((sel) => {
      sel.addEventListener('change', async () => {
        const nextEstado = sel.value;
        try {
          await api(`/admin/citas/${sel.dataset.id}/estado`, {
            method: 'PATCH',
            body: { estado: nextEstado },
          });
          toast(`Estado actualizado a ${nextEstado}.`);
          await Promise.all([loadResumen(), loadCitas()]);
        } catch (err) {
          toast(err.message, true);
          await loadCitas();
        }
      });
    });

    container.querySelectorAll('select[data-action="asignar"]').forEach((sel) => {
      sel.addEventListener('change', async () => {
        try {
          await api(`/admin/citas/${sel.dataset.id}/asignar`, {
            method: 'PATCH',
            body: { estilista_id: sel.value ? Number(sel.value) : null },
          });
          toast('Estilista actualizada.');
          await loadCitas();
        } catch (err) {
          toast(err.message, true);
          await loadCitas();
        }
      });
    });

    container.querySelectorAll('button[data-action="marcar-fidelidad-cita"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        btn.disabled = true;
        try {
          await api('/fidelidad/marcar', {
            method: 'POST',
            body: {
              cliente_id: Number(btn.dataset.clienteId),
              cita_id: Number(btn.dataset.citaId),
              sede_id: btn.dataset.sedeId ? Number(btn.dataset.sedeId) : null,
              nota: btn.dataset.servicio ? `Sello verificado · ${btn.dataset.servicio}` : 'Sello verificado por Admin',
            },
          });
          toast('¡Sello Verificado (+1) agregado a la tarjeta de fidelidad!');
          await Promise.all([loadResumen(), loadCitas(), loadFidelidad()]);
        } catch (err) {
          btn.disabled = false;
          toast(err.message, true);
        }
      });
    });

    container.querySelectorAll('button[data-action="desmarcar-fidelidad-cita"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Eliminar la marcación de sello de esta cita?')) return;
        btn.disabled = true;
        try {
          await api(`/fidelidad/citas/${btn.dataset.citaId}/marcacion`, {
            method: 'DELETE',
          });
          toast('Marcación eliminada de la tarjeta de fidelidad.');
          await Promise.all([loadResumen(), loadCitas(), loadFidelidad()]);
        } catch (err) {
          btn.disabled = false;
          toast(err.message, true);
        }
      });
    });

    container.querySelectorAll('button[data-action="ver-tarjeta-cli"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await selectFidelidadCliente(Number(btn.dataset.clienteId));
        switchTab('clientes');
        const insp = document.getElementById('fidelidad-inspector-card');
        if (insp) insp.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      });
    });
  }

  function renderResumenAgenda() {
    const wrap = document.getElementById('resumen-agenda-wrap');
    if (!wrap) return;

    const filtered = state.citas.filter((c) =>
      matchesSearch([
        c.cliente_nombre,
        c.cliente_telefono,
        c.servicio_nombre,
        c.estilista_nombre,
        c.sede_nombre,
        c.estado,
      ])
    );

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:26px;text-align:center;" class="muted">No hay citas registradas para esta fecha o filtro.</div>';
      return;
    }

    const rowsHtml = filtered
      .map((c) => {
        const isWalkIn = String(c.origen || '').toUpperCase() === 'PRESENCIAL';
        const waHref = buildClientWaReminderHref(c);
        const waActionHtml = waHref
          ? `<a class="btn btn-sm btn-outline" href="${waHref}" target="_blank" rel="noopener" title="Enviar recordatorio directo al WhatsApp de la clienta">WhatsApp</a>`
          : `<button type="button" class="btn btn-sm btn-outline" disabled title="La clienta no tiene número celular registrado">Sin celular</button>`;
        return `
          <tr>
            <td class="cc-mono" style="white-space:nowrap;">
              <strong>${esc(formatHoraAmPm(c.hora_inicio))}</strong>
              <div class="muted" style="font-size:0.75rem;">${esc(c.fecha_cita || '-')}</div>
            </td>
            <td>
              <strong>${esc(c.cliente_nombre)}</strong>
              ${isWalkIn ? '<span class="cc-pill-walkin">Walk-in</span>' : ''}
              <div class="muted" style="font-size:0.78rem;">${esc(c.cliente_telefono || 'Sin teléfono')}</div>
            </td>
            <td>${esc(c.servicio_nombre)}</td>
            <td>${esc(c.estilista_nombre || 'Sin asignar')}</td>
            <td>Sede ${esc(c.sede_nombre)}</td>
            <td>${buildEstadoSelectHtml(c)}</td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;">
                ${buildFidelidadActionHtml(c)}
                ${waActionHtml}
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>FECHA Y HORA</th>
              <th>CLIENTA</th>
              <th>SERVICIO CAPILAR</th>
              <th>ESTILISTA</th>
              <th>SEDE</th>
              <th>ESTADO</th>
              <th>FIDELIDAD</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    bindAgendaRowHandlers(wrap);
  }

  function matchesPromoQuickFilter(p, filterKey) {
    if (!filterKey || filterKey === 'all') return true;
    const sedeNom = String(p.sede_nombre || '').toLowerCase();
    if (filterKey === 'global') return !p.sede_id;
    if (filterKey === 'centro') return sedeNom.includes('centro');
    if (filterKey === 'tambo') return sedeNom.includes('tambo');
    if (filterKey === 'active') return p.activo !== false;
    if (filterKey === 'paused') return p.activo === false;
    return true;
  }

  function renderCmsContent() {
    const wrap = document.getElementById('cms-content-wrap');
    if (!wrap) return;

    if (state.cmsTab === 'promociones') {
      const promoPills = [
        { k: 'all', label: 'Todas' },
        { k: 'global', label: 'Todas las sedes' },
        { k: 'centro', label: 'Sede Centro' },
        { k: 'tambo', label: 'Sede El Tambo' },
        { k: 'active', label: 'Activas' },
        { k: 'paused', label: 'Pausadas' },
      ];

      const filtered = state.promociones.filter((p) => {
        const sedeMatch =
          !state.sedeFiltro || !p.sede_id || Number(p.sede_id) === Number(state.sedeFiltro);
        return (
          sedeMatch &&
          matchesPromoQuickFilter(p, state.cmsPromoFiltro) &&
          matchesSearch([p.titulo, p.descripcion, p.sede_nombre, p.servicio_nombre])
        );
      });

      const toolbarHtml = `
        <div class="panel-toolbar" style="margin-bottom:14px;">
          <div class="filter-pills-bar" style="margin-bottom:0;">
            ${promoPills
              .map(
                (pl) =>
                  `<button type="button" class="filter-pill ${state.cmsPromoFiltro === pl.k ? 'active' : ''}" data-cms-promo-pill="${pl.k}">${pl.label}</button>`
              )
              .join('')}
          </div>
          <span class="muted mono">${filtered.length} ${filtered.length === 1 ? 'promoción' : 'promociones'}</span>
        </div>`;

      if (filtered.length === 0) {
        wrap.innerHTML =
          toolbarHtml +
          '<div style="padding:20px;" class="muted">No hay promociones para este filtro.</div>';
      } else {
        const rows = filtered
          .map((p) => {
            const imgUrl = resolveMediaUrl(p.imagen_url);
            const thumb = imgUrl
              ? `<img src="${esc(imgUrl)}" alt="${esc(p.titulo)}" class="cc-thumb" />`
              : '<div class="cc-thumb-empty">Promo</div>';
            return `
            <tr>
              <td>
                <div style="display:flex;align-items:center;gap:10px;">
                  ${thumb}
                  <div>
                    <strong>${esc(p.titulo)}</strong>
                    <div class="muted" style="font-size:0.78rem;">${esc(p.descripcion || '')}</div>
                  </div>
                </div>
              </td>
              <td><span class="cc-cat-pill">${esc(p.sede_nombre || 'Todas las sedes')}</span></td>
              <td class="cc-mono">${esc(p.fecha_inicio || '-')} → ${esc(p.fecha_fin || '-')}</td>
              <td class="cc-mono">${esc(formatMoney(p.precio_oferta))}</td>
              <td>
                <label class="cc-switch" title="Activar/pausar promoción en la APK">
                  <input type="checkbox" data-action="cms-toggle-promo" data-id="${p.id}" ${p.activo !== false ? 'checked' : ''} />
                  <span class="cc-switch-track"></span>
                </label>
              </td>
              <td>
                <div class="cc-action-icons">
                  <button type="button" class="cc-icon-btn" title="Editar promoción" data-action="cms-edit-promo" data-id="${p.id}"><i class='bx bx-edit-alt'></i></button>
                  <button type="button" class="cc-icon-btn danger" title="Desactivar promoción" data-action="cms-del-promo" data-id="${p.id}"><i class='bx bx-trash'></i></button>
                </div>
              </td>
            </tr>`;
          })
          .join('');

        wrap.innerHTML = `
          ${toolbarHtml}
          <div style="overflow-x:auto;">
            <table>
              <thead>
                <tr>
                  <th>PROMOCIÓN</th>
                  <th>SEDE</th>
                  <th>VIGENCIA</th>
                  <th>PRECIO (S/)</th>
                  <th>ESTADO APP</th>
                  <th>ACCIONES</th>
                </tr>
              </thead>
              <tbody>${rows}</tbody>
            </table>
          </div>`;
      }

      wrap.querySelectorAll('button[data-cms-promo-pill]').forEach((btn) => {
        btn.addEventListener('click', () => {
          state.cmsPromoFiltro = btn.dataset.cmsPromoPill;
          renderCmsContent();
        });
      });

      wrap.querySelectorAll('input[data-action="cms-toggle-promo"]').forEach((chk) => {
        chk.addEventListener('change', async () => {
          try {
            await api(`/admin/promociones/${chk.dataset.id}/estado`, {
              method: 'PATCH',
              body: { activo: chk.checked },
            });
            toast(`Promoción ${chk.checked ? 'activada' : 'pausada'}.`);
            await loadAllData();
          } catch (err) {
            chk.checked = !chk.checked;
            toast(err.message, true);
          }
        });
      });

      wrap.querySelectorAll('button[data-action="cms-edit-promo"]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const promo = state.promociones.find((x) => Number(x.id) === Number(btn.dataset.id));
          if (promo) openPromoModal(promo);
        });
      });

      wrap.querySelectorAll('button[data-action="cms-del-promo"]').forEach((btn) => {
        btn.addEventListener('click', async () => {
          if (!window.confirm('¿Desactivar esta promoción?')) return;
          try {
            await api(`/admin/promociones/${btn.dataset.id}`, { method: 'DELETE' });
            toast('Promoción desactivada.');
            await loadAllData();
          } catch (err) {
            toast(err.message, true);
          }
        });
      });
      return;
    }

    // Tab servicios en CMS con filtros por categoría y estilo idéntico a captura
    const catPills = [
      { k: '', label: 'Todas' },
      { k: 'Alisados', label: 'Alisados' },
      { k: 'Tratamientos', label: 'Tratamientos' },
      { k: 'Botox', label: 'Botox' },
      { k: 'Color', label: 'Color' },
      { k: 'Mechas', label: 'Mechas' },
      { k: 'Corte', label: 'Corte' },
      { k: 'Maquillaje', label: 'Maquillaje' },
      { k: 'Peinado', label: 'Peinado' },
    ];

    const filtered = state.servicios.filter((s) => {
      const sedeMatch =
        !state.sedeFiltro ||
        (s.sedes_config || []).some((c) => Number(c.sede_id) === Number(state.sedeFiltro) && c.activo);
      return (
        sedeMatch &&
        matchServicioCategory(s.categoria, state.cmsCatFiltro) &&
        matchesSearch([s.nombre, s.categoria, s.descripcion, s.tipo_cabello_compatible])
      );
    });

    const toolbarHtml = `
      <div class="panel-toolbar" style="margin-bottom:14px;">
        <div class="filter-pills-bar" style="margin-bottom:0;">
          ${catPills
            .map(
              (pl) =>
                `<button type="button" class="filter-pill ${state.cmsCatFiltro === pl.k ? 'active' : ''}" data-cms-cat-pill="${esc(pl.k)}">${esc(pl.label)}</button>`
            )
            .join('')}
        </div>
        <span class="muted mono">${filtered.length} ${filtered.length === 1 ? 'servicio' : 'servicios'}</span>
      </div>`;

    if (filtered.length === 0) {
      wrap.innerHTML =
        toolbarHtml +
        '<div style="padding:20px;" class="muted">No hay servicios capilares para este filtro.</div>';
    } else {
      const rows = filtered
        .slice(0, 12)
        .map((s) => {
          const imgUrl = resolveMediaUrl(s.imagen_url);
          const thumb = imgUrl
            ? `<img src="${esc(imgUrl)}" alt="${esc(s.nombre)}" class="cc-thumb" />`
            : '';
          return `
            <tr>
              <td>
                <div style="display:flex;align-items:center;gap:10px;">
                  ${thumb}
                  <strong>${esc(s.nombre)}</strong>
                </div>
              </td>
              <td><span class="cc-cat-pill">${esc(s.categoria)}</span></td>
              <td class="cc-mono">${s.duracion_base_min} min</td>
              <td class="cc-mono">${esc(formatMoney(s.precio_base))}</td>
              <td>
                <label class="cc-switch" title="Mostrar u ocultar en APK móvil">
                  <input type="checkbox" data-action="cms-toggle-srv" data-id="${s.id}" ${s.estado !== false ? 'checked' : ''} />
                  <span class="cc-switch-track"></span>
                </label>
              </td>
              <td>
                <div class="cc-action-icons">
                  <button type="button" class="cc-icon-btn" title="Editar servicio" data-action="cms-edit-srv" data-id="${s.id}"><i class='bx bx-edit-alt'></i></button>
                  <button type="button" class="cc-icon-btn danger" title="Desactivar servicio" data-action="cms-del-srv" data-id="${s.id}"><i class='bx bx-trash'></i></button>
                </div>
              </td>
            </tr>`;
        })
        .join('');

      wrap.innerHTML = `
        ${toolbarHtml}
        <div style="overflow-x:auto;">
          <table>
            <thead>
              <tr>
                <th>SERVICIO</th>
                <th>CATEGORÍA</th>
                <th>DURACIÓN</th>
                <th>PRECIO (S/)</th>
                <th>ESTADO APP</th>
                <th>ACCIONES</th>
              </tr>
            </thead>
            <tbody>${rows}</tbody>
          </table>
        </div>`;
    }

    wrap.querySelectorAll('button[data-cms-cat-pill]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.cmsCatFiltro = btn.dataset.cmsCatPill;
        renderCmsContent();
      });
    });

    wrap.querySelectorAll('input[data-action="cms-toggle-srv"]').forEach((chk) => {
      chk.addEventListener('change', async () => {
        try {
          await api(`/admin/servicios/${chk.dataset.id}/estado`, {
            method: 'PATCH',
            body: { estado: chk.checked },
          });
          toast(`Servicio ${chk.checked ? 'activado' : 'pausado'} en la app.`);
          await loadAllData();
        } catch (err) {
          chk.checked = !chk.checked;
          toast(err.message, true);
        }
      });
    });

    wrap.querySelectorAll('button[data-action="cms-edit-srv"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const srv = state.servicios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (srv) openServicioModal(srv);
      });
    });

    wrap.querySelectorAll('button[data-action="cms-del-srv"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Desactivar este servicio capilar?')) return;
        try {
          await api(`/admin/servicios/${btn.dataset.id}`, { method: 'DELETE' });
          toast('Servicio desactivado.');
          await loadAllData();
        } catch (err) {
          toast(err.message, true);
        }
      });
    });
  }

  function renderSedesSummary() {
    const grid = document.getElementById('sedes-summary-grid');
    if (!grid) return;
    const porSede = state.resumen?.por_sede || [];
    if (porSede.length === 0) {
      grid.innerHTML = '';
      return;
    }

    grid.innerHTML = porSede
      .map((s) => {
        const isSelected = String(state.sedeFiltro) === String(s.sede_id);
        return `
          <div class="card cc-sede-card" data-sede-card="${s.sede_id}" style="padding:16px;border-color:${isSelected ? '#DFBD52' : '#2B2833'};">
            <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:10px;">
              <div>
                <h4 class="cc-serif" style="margin:0 0 4px;color:#F6F3EB;">Sede ${esc(s.sede_nombre)}</h4>
                <p class="muted" style="margin:0;font-size:0.8rem;">${esc(s.direccion || 'Huancayo')}</p>
              </div>
              <button type="button" class="btn btn-sm btn-outline" data-action="edit-sede-card" data-id="${s.sede_id}">Configurar</button>
            </div>
            <div class="sede-stats-row">
              <div class="sede-stat"><div class="num">${s.clientas_count || 0}</div><div class="lbl">Clientas</div></div>
              <div class="sede-stat"><div class="num">${s.estilistas_count || 0}</div><div class="lbl">Estilistas</div></div>
              <div class="sede-stat"><div class="num">${s.asistentes_count || 0}</div><div class="lbl">Asistentes</div></div>
              <div class="sede-stat"><div class="num" style="color:#22C55E;">${s.total_activas || 0}</div><div class="lbl">Citas hoy</div></div>
            </div>
          </div>`;
      })
      .join('');

    grid.querySelectorAll('button[data-action="edit-sede-card"]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const sede = state.sedes.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (sede) openSedeModal(sede);
      });
    });

    grid.querySelectorAll('.cc-sede-card[data-sede-card]').forEach((card) => {
      card.addEventListener('click', async () => {
        const next = String(state.sedeFiltro) === String(card.dataset.sedeCard) ? '' : card.dataset.sedeCard;
        state.sedeFiltro = next;
        renderSedeSidebarList();
        updateAdminHeaderBadge();
        await Promise.all([loadResumen(), loadCitas(), loadFidelidad(), loadClientesModulo()]);
        renderCmsContent();
        renderAgendaClientas();
        renderClientesModulo();
        renderServicios();
        renderPromociones();
        renderPersonal();
      });
    });
  }

  function renderDirectorio() {
    const wrap = document.getElementById('directorio-table-wrap');
    if (!wrap) return;

    if (state.dirTab === 'personal') {
      const staff = state.usuarios.filter((u) => {
        const rol = String(u.rol || '').toUpperCase();
        const isStaff = rol === 'ESTILISTA' || rol === 'ASISTENTE';
        const sedeMatch = !state.sedeFiltro || Number(u.sede_id) === Number(state.sedeFiltro);
        return isStaff && sedeMatch && matchesSearch([u.nombre_completo, u.email, u.telefono, u.rol, u.sede_nombre]);
      });

      if (staff.length === 0) {
        wrap.innerHTML = '<div style="padding:20px;" class="muted">No hay estilistas ni asistentes para este filtro.</div>';
        return;
      }

      const rows = staff
        .map(
          (u) => `
          <tr>
            <td>
              <div class="cc-user-cell">
                ${renderUserAvatarHtml(u)}
                <div>
                  <strong>${esc(u.nombre_completo)}</strong>
                  <div class="muted" style="font-size:0.78rem;">${esc(u.email)}</div>
                </div>
              </div>
            </td>
            <td><span class="badge">${esc(u.rol)}</span></td>
            <td>${esc(u.sede_nombre ? `Sede ${u.sede_nombre}` : 'Todas / Rotativa')}</td>
            <td class="cc-mono">${esc(u.telefono || '-')}</td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;">
                <button type="button" class="btn btn-sm btn-outline" data-action="dir-edit-usr" data-id="${u.id}">Editar</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="dir-pw-usr" data-id="${u.id}" title="Cambiar contraseña"><i class='bx bx-key'></i></button>
              </div>
            </td>
          </tr>`
        )
        .join('');

      wrap.innerHTML = `
        <div style="overflow-x:auto;">
          <table>
            <thead><tr><th>MIEMBRO</th><th>ROL</th><th>SEDE</th><th>CELULAR</th><th>ACCIÓN</th></tr></thead>
            <tbody>${rows}</tbody>
          </table>
        </div>`;

      wrap.querySelectorAll('button[data-action="dir-edit-usr"]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
          if (u) openUsuarioModal(u);
        });
      });

      wrap.querySelectorAll('button[data-action="dir-pw-usr"]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
          if (u) openChangePasswordModal(u);
        });
      });
      return;
    }

    // Clientas registradas (1-5 sellos y clasificación VIP / Frecuente / Nueva)
    const clientas = state.fidelidadClientes.filter((c) => {
      const sedeMatch = !state.sedeFiltro || !c.sede_id || Number(c.sede_id) === Number(state.sedeFiltro);
      return sedeMatch && matchesSearch([c.nombre_completo, c.email, c.telefono, c.sede_nombre]);
    });

    if (clientas.length === 0) {
      wrap.innerHTML = '<div style="padding:20px;" class="muted">No hay clientas registradas para este filtro.</div>';
      return;
    }

    const rows = clientas
      .slice(0, 20)
      .map((c) => {
        const meta = Math.max(2, Number(c.meta_sellos || 5));
        const sellos = Number(c.sellos_actuales || 0);
        const pct = Math.min(100, Math.round((sellos / meta) * 100));
        const tier = getClientTier(c);
        const sedeFidLabel = c.sede_fidelidad_nombre || c.sede_nombre;
        return `
          <tr>
            <td>
              <div class="cc-user-cell">
                ${renderUserAvatarHtml(c)}
                <div>
                  <strong>${esc(c.nombre_completo)}</strong>
                  <div class="muted" style="font-size:0.78rem;">${esc(c.telefono || c.email)}</div>
                </div>
              </div>
            </td>
            <td><span class="cc-tier-badge ${tier.cls}">${tier.label}</span></td>
            <td>${esc(sedeFidLabel ? `Sede ${sedeFidLabel}` : 'Multi-sede')}</td>
            <td style="min-width:160px;">
              <div style="display:flex;justify-content:space-between;font-size:0.78rem;margin-bottom:4px;">
                <span class="cc-mono" style="color:#DFBD52;">${sellos} / ${meta} sellos</span>
                <span class="muted">${c.citas_completadas || 0} citas</span>
              </div>
              <div class="progress-bar"><div class="progress-fill ${sellos >= meta ? 'ready' : ''}" style="width:${pct}%"></div></div>
            </td>
            <td>
              <button type="button" class="btn btn-sm btn-outline" data-action="dir-ver-tarjeta" data-id="${c.cliente_id}">Tarjeta ${meta} Sellos</button>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead><tr><th>CLIENTA</th><th>PERFIL</th><th>SEDE</th><th>FIDELIDAD (1–5)</th><th>INSPECTOR</th></tr></thead>
          <tbody>${rows}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('button[data-action="dir-ver-tarjeta"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await selectFidelidadCliente(Number(btn.dataset.id));
        switchTab('clientes');
        const insp = document.getElementById('fidelidad-inspector-card');
        if (insp) insp.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      });
    });
  }

  // ==================== VISTA 2: AGENDA Y FIDELIDAD ====================
  function buildClientWaReminderHref(c) {
    const clean = String(c.cliente_telefono || '').replace(/\D/g, '');
    if (!clean || clean === '000000000' || clean.length < 6) return '';
    const digits = clean.startsWith('51') ? clean : `51${clean}`;
    const horaTxt = formatHoraAmPm(c.hora_inicio);
    const msg =
      `Hola ${c.cliente_nombre}, te saludamos de CCENTE Salon Spa (Sede ${c.sede_nombre}). ` +
      `Te enviamos este recordatorio de tu cita capilar de ${c.servicio_nombre} el ${c.fecha_cita} a las ${horaTxt}. ¡Te esperamos!`;
    return `https://wa.me/${digits}?text=${encodeURIComponent(msg)}`;
  }

  function renderAgendaCalendar() {
    const card = document.getElementById('agenda-calendar-card');
    if (!card) return;

    const year = Number(state.agendaCalYear ?? new Date().getFullYear());
    const month = Number(state.agendaCalMonth ?? new Date().getMonth());
    const monthNames = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
    ];
    const countsByDate = new Map();
    (state.citasMes || []).forEach((c) => {
      if (state.agendaEstadoFiltro && String(c.estado) !== String(state.agendaEstadoFiltro)) return;
      if (String(c.estado).toUpperCase() === 'CANCELADA') return;
      const d = String(c.fecha_cita || '').slice(0, 10);
      if (d) countsByDate.set(d, (countsByDate.get(d) || 0) + 1);
    });

    const firstDay = new Date(year, month, 1);
    const startWeekday = (firstDay.getDay() + 6) % 7;
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const prevMonthDays = new Date(year, month, 0).getDate();
    const today = todayIso();

    const cells = [];
    for (let i = startWeekday - 1; i >= 0; i--) {
      const dayNum = prevMonthDays - i;
      const d = new Date(year, month - 1, dayNum);
      const iso = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
      cells.push({ day: dayNum, iso, other: true });
    }
    for (let d = 1; d <= daysInMonth; d++) {
      const iso = `${year}-${String(month + 1).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
      cells.push({ day: d, iso, other: false });
    }
    while (cells.length % 7 !== 0) {
      const idx = cells.length - (startWeekday + daysInMonth) + 1;
      const d = new Date(year, month + 1, idx);
      const iso = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
      cells.push({ day: d.getDate(), iso, other: true });
    }

    const daysHtml = cells
      .map((cell) => {
        const count = countsByDate.get(cell.iso) || 0;
        const isToday = cell.iso === today;
        const isSelected = state.fechaFiltro === cell.iso;
        return `
          <button
            type="button"
            class="cc-cal-day${cell.other ? ' other-month' : ''}${isToday ? ' today' : ''}${isSelected ? ' selected' : ''}"
            data-cal-date="${cell.iso}"
            title="${cell.iso}${count ? ` (${count} citas)` : ''}"
          >
            <span>${cell.day}</span>
            ${count > 0 ? `<span class="cc-cal-count">${count}</span>` : ''}
          </button>`;
      })
      .join('');

    card.innerHTML = `
      <div class="cc-cal-head">
        <button type="button" id="cal-prev-btn" class="btn-icon-box" title="Mes anterior"><i class='bx bx-chevron-left'></i></button>
        <div class="cc-cal-title">${monthNames[month]} ${year}</div>
        <button type="button" id="cal-next-btn" class="btn-icon-box" title="Mes siguiente"><i class='bx bx-chevron-right'></i></button>
      </div>
      <div class="cc-cal-weekdays">
        <span>Lun</span><span>Mar</span><span>Mié</span><span>Jue</span><span>Vie</span><span>Sáb</span><span>Dom</span>
      </div>
      <div class="cc-cal-grid">${daysHtml}</div>
      <div style="display:flex;gap:8px;margin-top:12px;flex-wrap:wrap;">
        <button type="button" id="cal-today-btn" class="btn btn-sm btn-outline" style="flex:1;">Hoy</button>
        <button type="button" id="cal-all-btn" class="btn btn-sm ${!state.fechaFiltro ? 'btn-gold' : 'btn-outline'}" style="flex:1;">Todas las fechas</button>
      </div>
      <div class="muted" style="font-size:0.76rem;margin-top:8px;">
        ${state.fechaFiltro ? `Mostrando citas del <strong class="cc-mono" style="color:#F1D476;">${esc(state.fechaFiltro)}</strong>` : 'Mostrando citas de todas las fechas'}
      </div>`;

    document.getElementById('cal-prev-btn')?.addEventListener('click', () => {
      const nextDate = new Date(year, month - 1, 1);
      state.agendaCalYear = nextDate.getFullYear();
      state.agendaCalMonth = nextDate.getMonth();
      renderAgendaCalendar();
    });
    document.getElementById('cal-next-btn')?.addEventListener('click', () => {
      const nextDate = new Date(year, month + 1, 1);
      state.agendaCalYear = nextDate.getFullYear();
      state.agendaCalMonth = nextDate.getMonth();
      renderAgendaCalendar();
    });
    document.getElementById('cal-today-btn')?.addEventListener('click', async () => {
      const t = todayIso();
      state.fechaFiltro = t;
      const parts = t.split('-').map(Number);
      state.agendaCalYear = parts[0];
      state.agendaCalMonth = parts[1] - 1;
      const inp = document.getElementById('global-fecha-input');
      if (inp) inp.value = t;
      await Promise.all([loadResumen(), loadCitas()]);
    });
    document.getElementById('cal-all-btn')?.addEventListener('click', async () => {
      state.fechaFiltro = '';
      const inp = document.getElementById('global-fecha-input');
      if (inp) inp.value = '';
      await loadCitas();
    });
    card.querySelectorAll('button[data-cal-date]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const iso = btn.dataset.calDate;
        state.fechaFiltro = iso;
        const parts = iso.split('-').map(Number);
        state.agendaCalYear = parts[0];
        state.agendaCalMonth = parts[1] - 1;
        const inp = document.getElementById('global-fecha-input');
        if (inp) inp.value = iso;
        await Promise.all([loadResumen(), loadCitas()]);
      });
    });
  }

  function renderAgenda() {
    const wrap = document.getElementById('agenda-full-wrap');
    if (!wrap) return;

    const filtered = state.citas.filter((c) => {
      const estadoMatch =
        !state.agendaEstadoFiltro || String(c.estado) === String(state.agendaEstadoFiltro);
      return (
        estadoMatch &&
        matchesSearch([
          c.cliente_nombre,
          c.cliente_telefono,
          c.cliente_dni,
          c.servicio_nombre,
          c.estilista_nombre,
          c.sede_nombre,
          c.estado,
        ])
      );
    });

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:26px;text-align:center;" class="muted">No hay citas para el estado o búsqueda seleccionada.</div>';
      return;
    }

    const rowsHtml = filtered
      .map((c) => {
        const esFinal = c.estado === 'COMPLETADA' || c.estado === 'CANCELADA';
        const isWalkIn = String(c.origen || '').toUpperCase() === 'PRESENCIAL';
        const estOptions = state.estilistas
          .filter((e) => !e.sede_id || Number(e.sede_id) === Number(c.sede_id))
          .map(
            (e) =>
              `<option value="${e.id}" ${Number(c.estilista_id) === Number(e.id) ? 'selected' : ''}>${esc(e.nombre_completo)}</option>`
          )
          .join('');
        const waHref = buildClientWaReminderHref(c);
        const waActionHtml = waHref
          ? `<a class="btn btn-sm btn-outline" href="${waHref}" target="_blank" rel="noopener" title="Enviar recordatorio directo al WhatsApp de la clienta">WhatsApp</a>`
          : `<button type="button" class="btn btn-sm btn-outline" disabled title="La clienta no tiene número celular registrado">Sin celular</button>`;

        return `
          <tr>
            <td class="cc-mono">
              <strong>${esc(formatHoraAmPm(c.hora_inicio))}</strong>
              <div class="muted" style="font-size:0.75rem;">${esc(c.fecha_cita)} · ${c.duracion_calculada_min}m</div>
            </td>
            <td>
              <strong>${esc(c.cliente_nombre)}</strong>
              ${isWalkIn ? '<span class="cc-pill-walkin">Walk-in</span>' : ''}
              <div class="muted" style="font-size:0.78rem;">
                ${c.cliente_dni ? `<span class="cc-mono">DNI ${esc(c.cliente_dni)}</span> · ` : ''}${esc(c.cliente_telefono || 'Sin celular')}
              </div>
            </td>
            <td>
              <div>${esc(c.servicio_nombre)}</div>
              <div class="muted" style="font-size:0.78rem;">Sede ${esc(c.sede_nombre)} · <span class="cc-mono">${esc(formatMoney(c.monto_total))}</span></div>
            </td>
            <td>
              <select class="input-compact" style="min-width:150px;" data-action="asignar" data-id="${c.id}" ${esFinal ? 'disabled' : ''}>
                <option value="">Cualquiera disponible</option>
                ${estOptions}
              </select>
            </td>
            <td>${buildEstadoSelectHtml(c)}</td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;">
                ${buildFidelidadActionHtml(c)}
                ${
                  c.cliente_id
                    ? `<button type="button" class="btn btn-sm btn-outline" data-action="ver-tarjeta-cli" data-cliente-id="${c.cliente_id}">Tarjeta</button>`
                    : ''
                }
                ${waActionHtml}
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>HORARIO</th>
              <th>CLIENTA</th>
              <th>SERVICIO / SEDE</th>
              <th>ESTILISTA</th>
              <th>ESTADO</th>
              <th>ACCIONES</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    bindAgendaRowHandlers(wrap);
  }

  function renderAgendaClientas() {
    const wrap = document.getElementById('agenda-clientas-wrap');
    if (!wrap) return;

    const fidById = new Map(
      state.fidelidadClientes.map((f) => [Number(f.cliente_id), f])
    );

    const rawClientes = state.usuarios
      .filter((u) => String(u.rol || '').toUpperCase() === 'CLIENTE')
      .map((u) => {
        const fid = fidById.get(Number(u.id));
        return {
          cliente_id: u.id,
          id: u.id,
          nombre_completo: u.nombre_completo,
          email: u.email,
          telefono: u.telefono,
          avatar_url: u.avatar_url || fid?.avatar_url || null,
          sede_id: u.sede_id || fid?.sede_id || null,
          sede_nombre: u.sede_nombre || fid?.sede_nombre || null,
          sellos_actuales: fid?.sellos_actuales ?? 0,
          sellos_totales: fid?.sellos_totales ?? 0,
          canjes_totales: fid?.canjes_totales ?? 0,
          meta_sellos: fid?.meta_sellos ?? 5,
          citas_completadas: fid?.citas_completadas ?? 0,
        };
      });

    state.fidelidadClientes.forEach((f) => {
      if (!rawClientes.some((x) => Number(x.cliente_id) === Number(f.cliente_id))) {
        rawClientes.push({ ...f, id: f.cliente_id });
      }
    });

    const filtered = rawClientes.filter((c) => {
      if (state.sedeFiltro) {
        return matchesSearch([c.nombre_completo, c.email, c.telefono, c.sede_nombre]);
      }
      return matchesSearch([c.nombre_completo, c.email, c.telefono, c.sede_nombre]);
    });

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:20px;" class="muted">No hay clientas registradas para este filtro.</div>';
      return;
    }

    const activeSedeObj = state.sedeFiltro
      ? state.sedes.find((s) => Number(s.id) === Number(state.sedeFiltro))
      : null;

    const rows = filtered
      .map((c) => {
        const meta = Math.max(2, Number(c.meta_sellos || 5));
        const sellos = Number(c.sellos_actuales || 0);
        const pct = Math.min(100, Math.round((sellos / meta) * 100));
        const tier = getClientTier(c);
        const sedeBadgeLabel = activeSedeObj
          ? `Sede ${activeSedeObj.nombre}`
          : c.sede_nombre
            ? `Sede ${c.sede_nombre}`
            : 'Multi-sede';
        return `
          <tr>
            <td>
              <div class="cc-user-cell">
                ${renderUserAvatarHtml(c)}
                <div>
                  <strong>${esc(c.nombre_completo)}</strong>
                  <div class="muted" style="font-size:0.78rem;">${esc(c.email)}</div>
                </div>
              </div>
            </td>
            <td class="cc-mono">${esc(c.telefono || '-')}</td>
            <td><span class="cc-tier-badge ${tier.cls}">${tier.label}</span></td>
            <td>${esc(sedeBadgeLabel)}</td>
            <td style="min-width:150px;">
              <div style="display:flex;justify-content:space-between;font-size:0.78rem;margin-bottom:4px;">
                <span class="cc-mono" style="color:var(--gold);">${sellos} / ${meta} sellos</span>
                <span class="muted">${c.citas_completadas || 0} citas</span>
              </div>
              <div class="progress-bar"><div class="progress-fill ${sellos >= meta ? 'ready' : ''}" style="width:${pct}%"></div></div>
            </td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;">
                <button type="button" class="btn btn-sm btn-gold" data-action="ag-ver-fid" data-id="${c.cliente_id}">Tarjeta</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="ag-edit-cli" data-id="${c.cliente_id}">Editar</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="ag-pw-cli" data-id="${c.cliente_id}" title="Cambiar contraseña"><i class='bx bx-key'></i></button>
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>CLIENTA</th>
              <th>CELULAR</th>
              <th>PERFIL</th>
              <th>SEDE</th>
              <th>FIDELIDAD (1–10)</th>
              <th>ACCIONES</th>
            </tr>
          </thead>
          <tbody>${rows}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('button[data-action="ag-ver-fid"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await selectFidelidadCliente(Number(btn.dataset.id));
        const insp = document.getElementById('fidelidad-inspector-card');
        if (insp) insp.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      });
    });

    wrap.querySelectorAll('button[data-action="ag-edit-cli"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openUsuarioModal(u, 'CLIENTE');
      });
    });

    wrap.querySelectorAll('button[data-action="ag-pw-cli"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openChangePasswordModal(u);
      });
    });
  }

  function renderFidelidadInspector() {
    const card = document.getElementById('fidelidad-inspector-card');
    if (!card) return;

    const matchingClientes = state.fidelidadClientes.filter((c) =>
      matchesSearch([c.nombre_completo, c.telefono, c.email])
    );
    const listSource = matchingClientes.length > 0 ? matchingClientes : state.fidelidadClientes;

    if (listSource.length === 0) {
      card.innerHTML =
        '<div style="padding:18px;" class="muted">No hay clientas registradas para inspeccionar sellos.</div>';
      return;
    }

    const clienteOpts = listSource
      .map(
        (c) =>
          `<option value="${c.cliente_id}" ${Number(c.cliente_id) === Number(state.selectedFidelidadId) ? 'selected' : ''}>${esc(c.nombre_completo)} (${c.sellos_actuales || 0}/${c.meta_sellos || 5})</option>`
      )
      .join('');

    const detalle = state.selectedFidelidadDetalle;
    const cli = detalle?.cliente || listSource[0];
    const activeSedeId = Number(
      detalle?.sede_actual?.id ||
        detalle?.cuenta?.sede_id ||
        state.selectedFidelidadSedeId ||
        state.sedeFiltro ||
        cli?.sede_id ||
        state.sedes[0]?.id ||
        1
    );
    const activeSedeObj = state.sedes.find((s) => Number(s.id) === activeSedeId);
    const activeSedeNombre =
      detalle?.sede_actual?.nombre ||
      detalle?.cuenta?.sede_nombre ||
      activeSedeObj?.nombre ||
      'Centro';

    const cuenta = detalle?.cuenta || {
      sede_id: activeSedeId,
      sede_nombre: activeSedeNombre,
      sellos_actuales: cli?.sellos_actuales || 0,
      sellos_totales: cli?.sellos_totales || 0,
      canjes_totales: cli?.canjes_totales || 0,
      meta_sellos: cli?.meta_sellos || 5,
    };

    const meta = Math.max(2, Number(cuenta.meta_sellos || 5));
    const sellos = Number(cuenta.sellos_actuales || 0);
    const ready = sellos >= meta;

    const cellsHtml = Array.from({ length: meta }, (_, idx) => {
      const n = idx + 1;
      const filled = n <= sellos;
      return `<div class="cc-stamp-cell ${filled ? 'filled' : ''}">${filled ? '★' : n}<span>${n}</span></div>`;
    }).join('');

    const citasSinMarcar = (detalle?.citas_completadas || []).filter((x) => !x.ya_marcada);
    const citaOpts = [
      '<option value="">Marcación directa (sin cita vinculada)</option>',
      ...citasSinMarcar.map(
        (ct) =>
          `<option value="${ct.id}">${esc(ct.fecha_cita)} ${esc(ct.hora_inicio)} · ${esc(ct.servicio_nombre)}</option>`
      ),
    ].join('');

    const sedeOpts = state.sedes
      .map(
        (s) =>
          `<option value="${s.id}" ${activeSedeId === Number(s.id) ? 'selected' : ''}>Sede ${esc(s.nombre)}</option>`
      )
      .join('');

    const cuentasPorSede = detalle?.cuentas_por_sede || [];
    const sedePillsHtml = cuentasPorSede.length > 1
      ? `<div class="cc-fid-sede-pills">
          ${cuentasPorSede
            .map(
              (cs) =>
                `<button type="button" class="cc-fid-sede-pill ${Number(cs.sede_id) === activeSedeId ? 'active' : ''}" data-fid-sede-pill="${cs.sede_id}">
                  Sede ${esc(cs.sede_nombre)}: <span class="cc-mono">${cs.sellos_actuales}/${cs.meta_sellos}</span>
                </button>`
            )
            .join('')}
        </div>`
      : '';

    const movs = detalle?.movimientos || [];
    const tieneMarcacionEliminable =
      sellos > 0 && movs.some((m) => String(m.tipo).toUpperCase() === 'MARCACION');

    const movHtml = movs
      .slice(0, 8)
      .map((m) => {
        const isMarcacion = String(m.tipo).toUpperCase() === 'MARCACION';
        const canDelete = isMarcacion && sellos >= Number(m.cantidad || 1);
        return `
          <li class="cc-mov-item">
            <span>
              <strong class="cc-mono" style="color:${isMarcacion ? '#DFBD52' : '#22C55E'};">${m.cantidad > 0 ? `+${m.cantidad}` : m.cantidad}</strong>
              · ${esc(m.nota || m.tipo)}
            </span>
            ${
              canDelete
                ? `<button type="button" class="cc-mov-del-btn" data-action="del-fid-mov" data-mov-id="${m.id}" title="Eliminar esta marcación">Eliminar</button>`
                : ''
            }
          </li>`;
      })
      .join('');

    card.innerHTML = `
      <div class="stack" style="gap:12px;">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;">
          <div>
            <h4 class="cc-serif" style="margin:0;color:#F6F3EB;">Tarjeta de Fidelidad</h4>
            <div class="muted" style="font-size:0.76rem;">Independiente · Sede ${esc(activeSedeNombre)}</div>
          </div>
          <span class="badge-admin-only">Solo Admin</span>
        </div>
        ${sedePillsHtml}
        <label class="field">
          <span>Seleccionar clienta</span>
          <select id="insp-cli-select">${clienteOpts}</select>
        </label>
        <div style="display:flex;justify-content:space-between;align-items:baseline;">
          <span class="muted" style="font-size:0.82rem;">Progreso en Sede ${esc(activeSedeNombre)}</span>
          <strong class="cc-mono" style="color:#DFBD52;font-size:1rem;">${sellos} / ${meta} sellos</strong>
        </div>
        <div class="cc-stamps-grid">${cellsHtml}</div>
        <p class="muted" style="margin:0;font-size:0.78rem;">
          Histórico en sede: ${cuenta.sellos_totales || 0} sellos · Canjes: ${cuenta.canjes_totales || 0}
        </p>
        <label class="field"><span>Sede de la tarjeta (independiente)</span><select id="insp-sede">${sedeOpts}</select></label>
        <label class="field"><span>Cita completada en sede (opcional)</span><select id="insp-cita">${citaOpts}</select></label>
        <label class="field"><span>Nota</span><input id="insp-nota" placeholder="Ej. Alisado Keratina verificado" /></label>
        <label class="field">
          <span>Mensaje para bandeja de clienta al canjear</span>
          <textarea id="insp-canje-msg" rows="2" placeholder="TU TARJETA YA FUE CANJEADA">TU TARJETA YA FUE CANJEADA</textarea>
        </label>
        <div class="grid-2">
          <button id="insp-marcar-btn" type="button" class="btn btn-gold">+1 Sello</button>
          <button id="insp-desmarcar-btn" type="button" class="btn btn-outline" ${tieneMarcacionEliminable ? '' : 'disabled'} title="Quitar última marcación en esta sede">-1 Quitar</button>
        </div>
        <button id="insp-canjear-btn" type="button" class="btn btn-outline btn-full" ${ready ? '' : 'disabled'}>Canjear Beneficio (${meta} sellos)</button>
        ${movHtml ? `<ul class="cc-mov-list">${movHtml}</ul>` : ''}
      </div>`;

    const currentCliId = Number(cli.id || cli.cliente_id || state.selectedFidelidadId);

    document.getElementById('insp-cli-select').addEventListener('change', async (e) => {
      await selectFidelidadCliente(Number(e.target.value), activeSedeId);
    });

    document.getElementById('insp-sede').addEventListener('change', async (e) => {
      await selectFidelidadCliente(currentCliId, Number(e.target.value));
    });

    card.querySelectorAll('button[data-fid-sede-pill]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await selectFidelidadCliente(currentCliId, Number(btn.dataset.fidSedePill));
      });
    });

    document.getElementById('insp-marcar-btn').addEventListener('click', async (e) => {
      const btn = e.currentTarget;
      if (btn.disabled) return;
      btn.disabled = true;
      try {
        const sedeSel = Number(document.getElementById('insp-sede').value) || activeSedeId;
        await api('/fidelidad/marcar', {
          method: 'POST',
          body: {
            cliente_id: currentCliId,
            sede_id: sedeSel,
            cita_id: document.getElementById('insp-cita').value
              ? Number(document.getElementById('insp-cita').value)
              : null,
            nota: document.getElementById('insp-nota').value.trim(),
          },
        });
        toast(`Sello de fidelidad (+1) registrado en Sede ${activeSedeNombre}.`);
        state.selectedFidelidadSedeId = String(sedeSel);
        await Promise.all([loadResumen(), loadCitas(), loadFidelidad(), loadClientesModulo({ silent: true })]);
      } catch (err) {
        toast(err.message, true);
        btn.disabled = false;
      }
    });

    document.getElementById('insp-desmarcar-btn').addEventListener('click', async (e) => {
      const btn = e.currentTarget;
      if (btn.disabled) return;
      if (!window.confirm(`¿Eliminar la última marcación en Sede ${activeSedeNombre}?`)) return;
      btn.disabled = true;
      try {
        const sedeSel = Number(document.getElementById('insp-sede').value) || activeSedeId;
        await api(`/fidelidad/clientes/${currentCliId}/ultima-marcacion?sede_id=${sedeSel}`, {
          method: 'DELETE',
        });
        toast(`Última marcación eliminada en Sede ${activeSedeNombre}.`);
        state.selectedFidelidadSedeId = String(sedeSel);
        await Promise.all([loadResumen(), loadCitas(), loadFidelidad(), loadClientesModulo({ silent: true })]);
      } catch (err) {
        toast(err.message, true);
        btn.disabled = false;
      }
    });

    card.querySelectorAll('button[data-action="del-fid-mov"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Eliminar esta marcación de sello de la tarjeta?')) return;
        btn.disabled = true;
        try {
          await api(`/fidelidad/movimientos/${btn.dataset.movId}`, {
            method: 'DELETE',
          });
          toast('Marcación eliminada correctamente.');
          await Promise.all([loadResumen(), loadCitas(), loadFidelidad(), loadClientesModulo({ silent: true })]);
        } catch (err) {
          toast(err.message, true);
          btn.disabled = false;
        }
      });
    });

    document.getElementById('insp-canjear-btn').addEventListener('click', async (e) => {
      const btn = e.currentTarget;
      if (btn.disabled) return;
      btn.disabled = true;
      try {
        const sedeSel = Number(document.getElementById('insp-sede').value) || activeSedeId;
        const canjeMsgEl = document.getElementById('insp-canje-msg');
        const mensajeNotif = canjeMsgEl ? canjeMsgEl.value.trim() : '';
        await api('/fidelidad/canjear', {
          method: 'POST',
          body: {
            cliente_id: currentCliId,
            sede_id: sedeSel,
            nota: document.getElementById('insp-nota').value.trim(),
            mensaje_notificacion: mensajeNotif || 'TU TARJETA YA FUE CANJEADA',
          },
        });
        toast(`Beneficio canjeado y notificación enviada en Sede ${activeSedeNombre}.`);
        state.selectedFidelidadSedeId = String(sedeSel);
        await Promise.all([loadResumen(), loadFidelidad(), loadClientesModulo({ silent: true })]);
      } catch (err) {
        toast(err.message, true);
        btn.disabled = false;
      }
    });
  }

  async function openNewCitaModal() {
    if (!state.clientesAdmin || state.clientesAdmin.length === 0) {
      await loadClientesModulo({ silent: true });
    }
    const apkClientes = (state.clientesAdmin || []).filter(
      (c) =>
        c.es_registrada_apk === true ||
        (c.email && !String(c.email).toLowerCase().endsWith('@ccentesalon.local'))
    );
    const apkClientesOpts = [
      '<option value="">— Selecciona una clienta registrada en la APK —</option>',
      ...apkClientes.map(
        (c) =>
          `<option value="${c.id}">${esc(c.nombre_completo)}${c.dni ? ` · DNI ${esc(c.dni)}` : ''}${c.telefono && c.telefono !== '000000000' ? ` · ${esc(c.telefono)}` : ''}</option>`
      ),
    ].join('');

    const sedesOpts = state.sedes
      .filter((s) => s.activo !== false)
      .map(
        (s) =>
          `<option value="${s.id}" ${String(state.sedeFiltro) === String(s.id) ? 'selected' : ''}>Sede ${esc(s.nombre)}</option>`
      )
      .join('');
    const srvOpts = state.servicios
      .filter((s) => s.estado !== false)
      .map((s) => `<option value="${s.id}">${esc(s.nombre)} (${s.duracion_base_min} min · S/ ${Number(s.precio_base).toFixed(0)})</option>`)
      .join('');

    openModal(
      'Registrar Cita / Walk-in (Admin)',
      `
      <form id="modal-cita-form" class="stack">
        <div>
          <span style="display:block;font-size:0.78rem;font-weight:700;color:var(--text-muted);margin-bottom:6px;">
            Tipo de clienta
          </span>
          <div class="cc-client-mode-tabs">
            <button type="button" id="mc-mode-reg" class="cc-client-mode-btn ${apkClientes.length > 0 ? 'active' : ''}">
              <i class='bx bx-mobile-alt'></i> Clienta registrada en APK
            </button>
            <button type="button" id="mc-mode-new" class="cc-client-mode-btn ${apkClientes.length === 0 ? 'active' : ''}">
              <i class='bx bx-user-plus'></i> Nueva clienta (Presencial)
            </button>
          </div>
        </div>

        <label id="mc-reg-wrap" class="field ${apkClientes.length > 0 ? '' : 'hidden'}">
          <span>Clienta registrada en la APK *</span>
          <select id="mc-cli-reg">${apkClientesOpts}</select>
        </label>

        <div class="grid-2">
          <label class="field"><span>Nombre clienta *</span><input id="mc-nombre" required /></label>
          <label class="field"><span>DNI * (8 dígitos)</span><input id="mc-dni" inputmode="numeric" maxlength="8" placeholder="Ej. 71234567" required /></label>
        </div>
        <div class="grid-2">
          <label class="field"><span>Celular *</span><input id="mc-tel" placeholder="952374069" required /></label>
          <label class="field"><span>Sede *</span><select id="mc-sede">${sedesOpts}</select></label>
        </div>
        <div class="grid-2">
          <label class="field"><span>Servicio capilar *</span><select id="mc-srv">${srvOpts}</select></label>
          <label class="field"><span>Fecha *</span><input id="mc-fecha" type="date" value="${esc(state.fechaFiltro || todayIso())}" required /></label>
        </div>
        <label class="field"><span>Estilista</span><select id="mc-est"><option value="">Cualquiera disponible (Walk-in)</option></select></label>
        <label class="field">
          <span>Horario disponible *</span>
          <select id="mc-hora" required></select>
        </label>
        <label class="field"><span>Notas / diagnóstico capilar</span><input id="mc-notas" /></label>
        <button type="submit" class="btn btn-gold">Guardar Cita</button>
      </form>`
    );

    let clientMode = apkClientes.length > 0 ? 'REGISTERED' : 'NEW';
    const modeRegBtn = document.getElementById('mc-mode-reg');
    const modeNewBtn = document.getElementById('mc-mode-new');
    const regWrap = document.getElementById('mc-reg-wrap');
    const regSelect = document.getElementById('mc-cli-reg');
    const nombreEl = document.getElementById('mc-nombre');
    const dniEl = document.getElementById('mc-dni');
    const telEl = document.getElementById('mc-tel');
    const sedeEl = document.getElementById('mc-sede');
    const srvEl = document.getElementById('mc-srv');
    const fechaEl = document.getElementById('mc-fecha');
    const estEl = document.getElementById('mc-est');
    const horaEl = document.getElementById('mc-hora');

    function syncClientMode(nextMode) {
      clientMode = nextMode;
      modeRegBtn.classList.toggle('active', nextMode === 'REGISTERED');
      modeNewBtn.classList.toggle('active', nextMode === 'NEW');
      regWrap.classList.toggle('hidden', nextMode !== 'REGISTERED');
      if (nextMode === 'NEW') {
        regSelect.value = '';
        nombreEl.value = '';
        dniEl.value = '';
        telEl.value = '';
        nombreEl.readOnly = false;
        dniEl.readOnly = false;
        telEl.readOnly = false;
      } else {
        const selectedCli = apkClientes.find((c) => Number(c.id) === Number(regSelect.value));
        if (!selectedCli && apkClientes.length === 1) {
          regSelect.value = String(apkClientes[0].id);
        }
        applySelectedRegisteredClient();
      }
    }

    function applySelectedRegisteredClient() {
      if (clientMode !== 'REGISTERED') return;
      const selectedCli = apkClientes.find((c) => Number(c.id) === Number(regSelect.value));
      if (!selectedCli) {
        nombreEl.value = '';
        dniEl.value = '';
        telEl.value = '';
        nombreEl.readOnly = false;
        dniEl.readOnly = false;
        telEl.readOnly = false;
        return;
      }
      nombreEl.value = selectedCli.nombre_completo || '';
      dniEl.value = selectedCli.dni || '';
      telEl.value =
        selectedCli.telefono && selectedCli.telefono !== '000000000'
          ? selectedCli.telefono
          : '';
      nombreEl.readOnly = true;
      dniEl.readOnly = Boolean(selectedCli.dni);
      telEl.readOnly = false;
      if (selectedCli.sede_id && sedeEl.querySelector(`option[value="${selectedCli.sede_id}"]`)) {
        sedeEl.value = String(selectedCli.sede_id);
        refreshEstilistas();
        refreshSlots();
      }
    }

    modeRegBtn.addEventListener('click', () => syncClientMode('REGISTERED'));
    modeNewBtn.addEventListener('click', () => syncClientMode('NEW'));
    regSelect.addEventListener('change', applySelectedRegisteredClient);

    function refreshEstilistas() {
      const sId = Number(sedeEl.value);
      estEl.innerHTML = '<option value="">Cualquiera disponible (Walk-in)</option>';
      state.estilistas
        .filter((e) => !e.sede_id || Number(e.sede_id) === sId)
        .forEach((e) => {
          const opt = document.createElement('option');
          opt.value = String(e.id);
          opt.textContent = e.nombre_completo;
          estEl.appendChild(opt);
        });
    }

    async function refreshSlots() {
      const qs = new URLSearchParams({
        sede_id: sedeEl.value,
        servicio_id: srvEl.value,
        fecha: fechaEl.value,
      });
      if (estEl.value) qs.set('estilista_id', estEl.value);
      horaEl.innerHTML = '<option value="">Cargando horarios...</option>';
      try {
        const res = await api(`/citas/disponibilidad?${qs.toString()}`);
        const libres = (res.slots || []).filter((s) => s.disponible);
        if (libres.length === 0) {
          horaEl.innerHTML = '<option value="">Sin horarios disponibles</option>';
        } else {
          horaEl.innerHTML = libres
            .map((s) => `<option value="${s.hora_inicio}">${s.hora_inicio} - ${s.hora_fin}</option>`)
            .join('');
        }
      } catch (err) {
        horaEl.innerHTML = `<option value="">${esc(err.message)}</option>`;
      }
    }

    sedeEl.addEventListener('change', () => {
      refreshEstilistas();
      refreshSlots();
    });
    srvEl.addEventListener('change', refreshSlots);
    fechaEl.addEventListener('change', refreshSlots);
    estEl.addEventListener('change', refreshSlots);

    refreshEstilistas();
    await refreshSlots();
    if (clientMode === 'REGISTERED') applySelectedRegisteredClient();

    document.getElementById('modal-cita-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      if (!horaEl.value) {
        toast('Selecciona un horario disponible.', true);
        return;
      }
      const selectedId = clientMode === 'REGISTERED' && regSelect.value ? Number(regSelect.value) : null;
      if (clientMode === 'REGISTERED' && !selectedId) {
        toast('Selecciona una clienta registrada de la lista desplegable o cambia a Nueva clienta.', true);
        return;
      }
      const dniDigits = (dniEl.value || '').replace(/\D/g, '');
      if (clientMode === 'NEW' && (!/^\d{8}$/.test(dniDigits) || /^0+$/.test(dniDigits))) {
        toast('Ingresa un número de DNI válido (8 dígitos) para registrar a la clienta.', true);
        return;
      }
      try {
        await api('/admin/citas', {
          method: 'POST',
          body: {
            cliente_id: selectedId,
            cliente_nombre: nombreEl.value.trim(),
            cliente_dni: dniDigits,
            cliente_telefono: telEl.value.trim(),
            sede_id: Number(sedeEl.value),
            servicio_id: Number(srvEl.value),
            estilista_id: estEl.value ? Number(estEl.value) : null,
            fecha: fechaEl.value,
            hora_inicio: horaEl.value,
            origen: 'PRESENCIAL',
            estado: 'CONFIRMADA',
            notas: document.getElementById('mc-notas').value.trim(),
          },
        });
        closeModal();
        toast('Cita registrada correctamente.');
        await Promise.all([
          loadResumen(),
          loadCitas(),
          loadAgendaCalendarCounts(),
          loadFidelidad(),
          loadClientesModulo({ silent: true }),
        ]);
      } catch (err) {
        toast(err.message, true);
        await refreshSlots();
      }
    });
  }

  // ==================== VISTA 2B: CLIENTES REGISTRADOS Y FIDELIDAD ====================
  async function loadClientesModulo({ silent = false } = {}) {
    try {
      const qs = new URLSearchParams();
      if (state.sedeFiltro) qs.set('sede_id', state.sedeFiltro);
      const data = await api(`/admin/clientes?${qs.toString()}`);
      state.clientesAdmin = data.clientes || [];
      state.clientesResumen = data.resumen || null;
      renderClientesModulo();
    } catch (err) {
      if (!silent) toast(err.message, true);
    }
  }

  function renderClientesModulo() {
    const kpiStrip = document.getElementById('clientes-kpi-strip');
    const wrap = document.getElementById('clientes-table-wrap');
    const countLabel = document.getElementById('clientes-count-label');
    if (!wrap) return;

    const all = state.clientesAdmin || [];
    const r = state.clientesResumen || {
      total: all.length,
      registrados_hoy: all.filter((c) => c.registrado_hoy).length,
      recientes_7_dias: all.filter((c) => c.es_reciente).length,
      con_google: all.filter((c) => c.metodo_registro === 'GOOGLE').length,
      sin_citas: all.filter((c) => Number(c.total_citas || 0) === 0).length,
    };

    if (kpiStrip) {
      kpiStrip.innerHTML = `
        <div class="kpi-card">
          <div class="kpi-top"><span class="kpi-label">Total Clientes</span><span class="kpi-icon-box"><i class='bx bx-group'></i></span></div>
          <div class="kpi-bottom"><strong class="kpi-value">${r.total}</strong><span class="kpi-pill">Registrados</span></div>
          <div class="kpi-hint"><span>Base completa de clientes</span><i class='bx bx-check'></i></div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top"><span class="kpi-label">Registrados Hoy</span><span class="kpi-icon-box"><i class='bx bx-sparkles'></i></span></div>
          <div class="kpi-bottom"><strong class="kpi-value">${r.registrados_hoy}</strong><span class="kpi-pill ok">Hoy</span></div>
          <div class="kpi-hint"><span>Nuevos ingresos del día</span><i class='bx bx-up-arrow-alt'></i></div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top"><span class="kpi-label">Últimos 7 Días</span><span class="kpi-icon-box"><i class='bx bx-user-plus'></i></span></div>
          <div class="kpi-bottom"><strong class="kpi-value">${r.recientes_7_dias}</strong><span class="kpi-pill">Recientes</span></div>
          <div class="kpi-hint"><span>Recién registrados</span><i class='bx bx-right-arrow-alt'></i></div>
        </div>
        <div class="kpi-card">
          <div class="kpi-top"><span class="kpi-label">Con Google / Sin citas</span><span class="kpi-icon-box"><i class='bx bxl-google'></i></span></div>
          <div class="kpi-bottom"><strong class="kpi-value">${r.con_google}</strong><span class="kpi-pill warn">${r.sin_citas} sin cita</span></div>
          <div class="kpi-hint"><span>Google Sign-In activos</span><i class='bx bx-dots-horizontal-rounded'></i></div>
        </div>`;
    }

    const filtered = all.filter((c) => {
      const f = state.clientesFiltro || 'all';
      const filterOk =
        f === 'all' ||
        (f === 'hoy' && c.registrado_hoy) ||
        (f === 'recientes' && (c.es_reciente || c.registrado_hoy)) ||
        (f === 'google' && c.metodo_registro === 'GOOGLE') ||
        (f === 'app' && c.metodo_registro === 'APP') ||
        (f === 'presencial' && c.metodo_registro === 'PRESENCIAL') ||
        (f === 'sin_citas' && Number(c.total_citas || 0) === 0);
      return (
        filterOk &&
        matchesSearch([
          c.nombre_completo,
          c.email,
          c.telefono,
          c.dni,
          c.sede_nombre,
          c.metodo_registro,
        ])
      );
    });

    if (countLabel) {
      countLabel.textContent = `${filtered.length} ${filtered.length === 1 ? 'cliente' : 'clientes'}`;
    }

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:26px;text-align:center;" class="muted">No hay clientes registrados para este filtro.</div>';
      return;
    }

    const fidByCliente = new Map(
      (state.fidelidadClientes || []).map((f) => [Number(f.cliente_id), f])
    );

    const rowsHtml = filtered
      .map((c) => {
        const fid = fidByCliente.get(Number(c.id));
        const meta = Math.max(2, Number(fid?.meta_sellos || 5));
        const sellos = Number(fid?.sellos_actuales || 0);
        const pct = Math.min(100, Math.round((sellos / meta) * 100));
        const badgeHtml = c.registrado_hoy
          ? '<span class="cc-badge-hoy">HOY</span>'
          : c.es_reciente
            ? '<span class="cc-badge-nuevo">RECIÉN REGISTRADO</span>'
            : '';
        const origenLabel =
          c.metodo_registro === 'GOOGLE'
            ? 'Google'
            : c.metodo_registro === 'PRESENCIAL'
              ? 'Presencial'
              : 'App / Correo';
        const origenCls =
          c.metodo_registro === 'GOOGLE'
            ? 'google'
            : c.metodo_registro === 'PRESENCIAL'
              ? 'presencial'
              : '';
        const cleanTel = String(c.telefono || '').replace(/\D/g, '');
        const hasValidTel = cleanTel && cleanTel !== '000000000' && cleanTel.length >= 6;
        const waHref = hasValidTel
          ? `https://wa.me/${cleanTel.startsWith('51') ? cleanTel : `51${cleanTel}`}?text=${encodeURIComponent(
              `Hola ${c.nombre_completo}, ¡bienvenida(o) a CCENTE Salon Spa! Estamos atentos para ayudarte con tu próxima cita capilar.`
            )}`
          : '';

        return `
          <tr>
            <td>
              <div class="cc-user-cell">
                ${renderUserAvatarHtml(c)}
                <div>
                  <div>
                    <strong>${esc(c.nombre_completo)}</strong>${badgeHtml}
                  </div>
                  <div class="muted" style="font-size:0.78rem;">${esc(c.email)}</div>
                </div>
              </div>
            </td>
            <td class="cc-mono">
              <div>${esc(c.dni || 'Sin DNI')}</div>
              <div class="muted" style="font-size:0.76rem;">${esc(hasValidTel ? c.telefono : 'Sin celular')}</div>
            </td>
            <td><span class="cc-origen-pill ${origenCls}">${origenLabel}</span></td>
            <td>${esc(c.sede_nombre ? `Sede ${c.sede_nombre}` : 'Sin sede fija')}</td>
            <td style="min-width:130px;">
              <div style="display:flex;justify-content:space-between;font-size:0.76rem;margin-bottom:4px;">
                <span class="cc-mono" style="color:#DFBD52;">${sellos} / ${meta}</span>
                <span class="muted">${c.total_citas || 0} cita${Number(c.total_citas) === 1 ? '' : 's'}</span>
              </div>
              <div class="progress-bar"><div class="progress-fill ${sellos >= meta ? 'ready' : ''}" style="width:${pct}%"></div></div>
            </td>
            <td class="cc-mono" style="font-size:0.8rem;">${esc(c.fecha_registro_lima || '-')}</td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;">
                <button type="button" class="btn btn-sm btn-gold" data-action="cli-fid" data-id="${c.id}">Tarjeta</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="cli-edit" data-id="${c.id}">Editar</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="cli-pw" data-id="${c.id}" title="Cambiar contraseña"><i class='bx bx-key'></i></button>
                ${
                  waHref
                    ? `<a class="btn btn-sm btn-outline" href="${waHref}" target="_blank" rel="noopener">WhatsApp</a>`
                    : ''
                }
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>CLIENTE</th>
              <th>DNI / CELULAR</th>
              <th>ORIGEN</th>
              <th>SEDE</th>
              <th>FIDELIDAD (5 SELLOS)</th>
              <th>FECHA REGISTRO</th>
              <th>ACCIONES</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('button[data-action="cli-fid"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await selectFidelidadCliente(Number(btn.dataset.id));
        const insp = document.getElementById('fidelidad-inspector-card');
        if (insp) insp.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
      });
    });

    wrap.querySelectorAll('button[data-action="cli-edit"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u =
          state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id)) ||
          state.clientesAdmin.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openUsuarioModal(u, 'CLIENTE');
      });
    });

    wrap.querySelectorAll('button[data-action="cli-pw"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u =
          state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id)) ||
          state.clientesAdmin.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openChangePasswordModal(u);
      });
    });
  }

  // ==================== VISTA 3: CATÁLOGO DE SERVICIOS ====================
  function renderServiciosCategoryCards() {
    const box = document.getElementById('servicios-cat-cards');
    if (!box) return;

    box.innerHTML = CAT_CARDS_CONFIG.map((cat) => {
      const count = state.servicios.filter((s) => matchServicioCategory(s.categoria, cat.key)).length;
      const active = state.servicioCatFiltro === cat.key;
      return `
        <button type="button" class="cat-card ${active ? 'active' : ''}" data-cat="${esc(cat.key)}">
          <div style="display:flex;justify-content:space-between;align-items:center;width:100%;margin-bottom:6px;">
            <strong class="cc-serif" style="color:#F6F3EB;font-size:1rem;">${esc(cat.label)}</strong>
            <span class="cc-mono" style="color:#DFBD52;font-weight:700;">${count}</span>
          </div>
          <span class="muted" style="font-size:0.78rem;text-align:left;">${esc(cat.sub)}</span>
        </button>`;
    }).join('');

    box.querySelectorAll('.cat-card[data-cat]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.servicioCatFiltro =
          state.servicioCatFiltro === btn.dataset.cat ? '' : btn.dataset.cat;
        renderServicios();
      });
    });
  }

  function renderServicios() {
    renderServiciosCategoryCards();

    const wrap = document.getElementById('servicios-table-wrap');
    const countLabel = document.getElementById('servicios-count-label');
    if (!wrap) return;

    const filtered = state.servicios.filter((s) => {
      const sedeMatch =
        !state.sedeFiltro ||
        (s.sedes_config || []).some((c) => Number(c.sede_id) === Number(state.sedeFiltro) && c.activo);
      const catMatch = matchServicioCategory(s.categoria, state.servicioCatFiltro);
      const visMatch =
        state.servicioVisFiltro === 'all' ||
        (state.servicioVisFiltro === 'active' && s.estado !== false) ||
        (state.servicioVisFiltro === 'paused' && s.estado === false);
      return (
        sedeMatch &&
        catMatch &&
        visMatch &&
        matchesSearch([s.nombre, s.categoria, s.descripcion, s.tipo_cabello_compatible])
      );
    });

    if (countLabel) {
      countLabel.textContent = `${filtered.length} servicio${filtered.length === 1 ? '' : 's'} capilar${filtered.length === 1 ? '' : 'es'}`;
    }

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:26px;text-align:center;" class="muted">No hay servicios capilares que coincidan con el filtro.</div>';
      return;
    }

    const rowsHtml = filtered
      .map((s) => {
        const mediaUrl = resolveMediaUrl(s.imagen_url);
        const thumbHtml = mediaUrl
          ? `<img class="cc-thumb" src="${esc(mediaUrl)}" alt="${esc(s.nombre)}" />`
          : '<div class="cc-thumb-empty">Sin foto</div>';

        const sedeChips = (s.sedes_config || [])
          .map((cfg) => {
            const durText = cfg.duracion_override_min
              ? `${cfg.duracion_override_min}m`
              : `${s.duracion_base_min}m`;
            return `<span class="cc-sede-chip ${cfg.activo ? '' : 'inactive'}">${esc(cfg.sede_nombre)}: <span class="cc-mono">${durText}</span></span>`;
          })
          .join('');

        return `
          <tr>
            <td>
              <div style="display:flex;align-items:center;gap:12px;">
                ${thumbHtml}
                <div>
                  <strong>${esc(s.nombre)}</strong>
                  <div class="muted" style="font-size:0.78rem;">${esc(s.categoria)} · ${esc(s.tipo_cabello_compatible || 'Todo tipo de cabello')}</div>
                </div>
              </div>
            </td>
            <td>${sedeChips || '<span class="muted">Todas las sedes</span>'}</td>
            <td class="cc-mono">${s.duracion_base_min} min</td>
            <td class="cc-mono"><strong>${esc(formatMoney(s.precio_base))}</strong></td>
            <td>
              <label class="cc-switch">
                <input type="checkbox" data-action="srv-toggle-estado" data-id="${s.id}" ${s.estado !== false ? 'checked' : ''} />
                <span class="cc-switch-track"></span>
                <span style="font-size:0.78rem;">${s.estado !== false ? 'Activo en App' : 'Pausado'}</span>
              </label>
            </td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;">
                <button type="button" class="btn btn-sm btn-outline" data-action="edit-srv" data-id="${s.id}">Editar</button>
                <button type="button" class="btn btn-sm btn-danger" data-action="del-srv" data-id="${s.id}">Desactivar</button>
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>SERVICIO</th>
              <th>SEDES Y DURACIÓN OVERRIDE</th>
              <th>DURACIÓN BASE</th>
              <th>PRECIO</th>
              <th>VISIBILIDAD APP</th>
              <th>ACCIONES</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('input[data-action="srv-toggle-estado"]').forEach((chk) => {
      chk.addEventListener('change', async () => {
        try {
          await api(`/admin/servicios/${chk.dataset.id}/estado`, {
            method: 'PATCH',
            body: { estado: chk.checked },
          });
          toast(`Servicio ${chk.checked ? 'activado' : 'pausado'} en la app.`);
          await loadAllData();
        } catch (err) {
          chk.checked = !chk.checked;
          toast(err.message, true);
        }
      });
    });

    wrap.querySelectorAll('button[data-action="edit-srv"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const srv = state.servicios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (srv) openServicioModal(srv);
      });
    });

    wrap.querySelectorAll('button[data-action="del-srv"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Deseas desactivar este servicio capilar?')) return;
        try {
          await api(`/admin/servicios/${btn.dataset.id}`, { method: 'DELETE' });
          toast('Servicio desactivado.');
          await loadAllData();
        } catch (err) {
          toast(err.message, true);
        }
      });
    });
  }

  function openAddChoiceModal() {
    openModal(
      'Agregar al Catálogo',
      `
      <div class="stack">
        <p class="muted" style="margin:0;">Elige qué elemento deseas publicar o configurar para las sedes y la APK móvil:</p>
        <div class="grid-2">
          <button id="choice-new-srv" type="button" class="btn btn-gold" style="padding:16px;">
            + Nuevo Servicio Capilar
          </button>
          <button id="choice-new-promo" type="button" class="btn btn-outline" style="padding:16px;">
            + Nueva Promoción por Sede
          </button>
        </div>
      </div>`
    );
    document.getElementById('choice-new-srv').addEventListener('click', () => {
      closeModal();
      openServicioModal(null);
    });
    document.getElementById('choice-new-promo').addEventListener('click', () => {
      closeModal();
      openPromoModal(null);
    });
  }

  function openServicioModal(srv) {
    const catOpts = HAIR_CATEGORIES.map((c) => {
      const selected =
        srv?.categoria === c ||
        (c === 'Tratamientos Capilares' && String(srv?.categoria || '').toLowerCase() === 'tratamientos');
      return `<option value="${c}" ${selected ? 'selected' : ''}>${c}</option>`;
    }).join('');

    const sedesActivas = state.sedes.filter((s) => s.activo !== false);
    const sedesHtml = sedesActivas
      .map((s) => {
        const cfg = (srv?.sedes_config || []).find((c) => Number(c.sede_id) === Number(s.id));
        const activo = cfg ? cfg.activo !== false : true;
        const pOv = cfg?.precio_override ?? '';
        const dOv = cfg?.duracion_override_min ?? '';
        return `
          <div class="sede-config-box">
            <label class="check-inline" style="margin-bottom:8px;">
              <input type="checkbox" class="srv-sede-act" data-sede="${s.id}" ${activo ? 'checked' : ''} />
              <strong>Sede ${esc(s.nombre)}</strong>
            </label>
            <div class="grid-2">
              <label class="field">
                <span>Precio sede (S/ opc.)</span>
                <input type="number" step="0.01" min="0" class="srv-sede-precio" data-sede="${s.id}" value="${esc(pOv)}" placeholder="Base" />
              </label>
              <label class="field">
                <span>duracion_override_min (opc.)</span>
                <input type="number" min="1" class="srv-sede-dur" data-sede="${s.id}" value="${esc(dOv)}" placeholder="Base" />
              </label>
            </div>
          </div>`;
      })
      .join('');

    const initialMediaUrl = resolveMediaUrl(srv?.imagen_url);
    let selectedFile = null;
    let quitarImagen = false;
    let previewObjectUrl = null;

    openModal(
      srv ? 'Editar Servicio Capilar' : 'Nuevo Servicio Capilar',
      `
      <form id="modal-srv-form" class="stack">
        <div class="srv-preview-box">
          <img id="ms-preview-img" class="srv-preview-img ${initialMediaUrl ? '' : 'hidden'}"
               src="${esc(initialMediaUrl)}" alt="Vista previa" />
          <div id="ms-preview-empty" class="srv-preview-empty ${initialMediaUrl ? 'hidden' : ''}">
            Sin imagen
          </div>
          <div class="srv-preview-actions">
            <span style="font-size:0.8rem;font-weight:700;color:#F1D476;">
              Imagen del servicio (PNG, JPG o WebP · máx. 5 MB)
            </span>
            <input id="ms-imagen-file" type="file" accept="image/png,image/jpeg,image/webp" class="hidden" />
            <div style="display:flex;gap:8px;flex-wrap:wrap;">
              <button id="ms-pick-img-btn" type="button" class="btn btn-sm btn-outline">
                ${initialMediaUrl ? 'Cambiar imagen' : 'Subir imagen'}
              </button>
              <button id="ms-remove-img-btn" type="button" class="btn btn-sm btn-danger ${initialMediaUrl ? '' : 'hidden'}">
                Quitar imagen
              </button>
            </div>
          </div>
        </div>
        <label class="field"><span>Nombre (solo servicios de cabello) *</span><input id="ms-nombre" value="${esc(srv?.nombre || '')}" required /></label>
        <div class="grid-2">
          <label class="field"><span>Categoría capilar *</span><select id="ms-cat">${catOpts}</select></label>
          <label class="field"><span>Tipo de cabello compatible</span><input id="ms-cabello" value="${esc(srv?.tipo_cabello_compatible || '')}" placeholder="Todo tipo" /></label>
        </div>
        <div class="grid-2">
          <label class="field"><span>Precio base (S/) *</span><input id="ms-precio" type="number" step="0.01" min="0" value="${esc(srv?.precio_base ?? '')}" required /></label>
          <label class="field"><span>Duración base (min) *</span><input id="ms-dur" type="number" min="1" value="${esc(srv?.duracion_base_min ?? 60)}" required /></label>
        </div>
        <label class="field"><span>Descripción</span><textarea id="ms-desc" rows="2">${esc(srv?.descripcion || '')}</textarea></label>
        <label class="check-inline"><input id="ms-activo" type="checkbox" ${srv?.estado !== false ? 'checked' : ''} /><span>Servicio visible en la aplicación</span></label>
        ${sedesHtml}
        <button type="submit" class="btn btn-gold">Guardar Servicio</button>
      </form>`
    );

    const fileInput = document.getElementById('ms-imagen-file');
    const pickBtn = document.getElementById('ms-pick-img-btn');
    const removeBtn = document.getElementById('ms-remove-img-btn');
    const previewImg = document.getElementById('ms-preview-img');
    const previewEmpty = document.getElementById('ms-preview-empty');

    function setPreview(url) {
      if (url) {
        previewImg.src = url;
        previewImg.classList.remove('hidden');
        previewEmpty.classList.add('hidden');
        removeBtn.classList.remove('hidden');
        pickBtn.textContent = 'Cambiar imagen';
      } else {
        previewImg.src = '';
        previewImg.classList.add('hidden');
        previewEmpty.classList.remove('hidden');
        removeBtn.classList.add('hidden');
        pickBtn.textContent = 'Subir imagen';
      }
    }

    pickBtn.addEventListener('click', () => fileInput.click());

    fileInput.addEventListener('change', () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      const validTypes = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp'];
      if (!validTypes.includes(file.type.toLowerCase()) && !/\.(png|jpe?g|webp)$/i.test(file.name)) {
        toast('Formato inválido. Solo se permiten PNG, JPG o WebP.', true);
        fileInput.value = '';
        return;
      }
      if (file.size > 5 * 1024 * 1024) {
        toast('La imagen supera el límite de 5 MB.', true);
        fileInput.value = '';
        return;
      }
      if (previewObjectUrl) URL.revokeObjectURL(previewObjectUrl);
      previewObjectUrl = URL.createObjectURL(file);
      selectedFile = file;
      quitarImagen = false;
      setPreview(previewObjectUrl);
    });

    removeBtn.addEventListener('click', () => {
      if (previewObjectUrl) {
        URL.revokeObjectURL(previewObjectUrl);
        previewObjectUrl = null;
      }
      selectedFile = null;
      quitarImagen = true;
      fileInput.value = '';
      setPreview('');
    });

    document.getElementById('modal-srv-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const nombre = document.getElementById('ms-nombre').value.trim();
      const categoria = document.getElementById('ms-cat').value;
      if (NON_HAIR_REGEX.test(nombre) || NON_HAIR_REGEX.test(categoria)) {
        toast('Solo se permiten servicios capilares (sin faciales ni uñas).', true);
        return;
      }

      const sedes_config = sedesActivas.map((s) => {
        const actEl = document.querySelector(`.srv-sede-act[data-sede="${s.id}"]`);
        const pEl = document.querySelector(`.srv-sede-precio[data-sede="${s.id}"]`);
        const dEl = document.querySelector(`.srv-sede-dur[data-sede="${s.id}"]`);
        return {
          sede_id: s.id,
          activo: actEl.checked,
          precio_override: pEl.value.trim() ? Number(pEl.value) : null,
          duracion_override_min: dEl.value.trim() ? Number(dEl.value) : null,
        };
      });

      const formData = new FormData();
      formData.append('nombre', nombre);
      formData.append('categoria', categoria);
      formData.append('descripcion', document.getElementById('ms-desc').value.trim());
      formData.append('precio_base', document.getElementById('ms-precio').value);
      formData.append('duracion_base_min', document.getElementById('ms-dur').value);
      formData.append('tipo_cabello_compatible', document.getElementById('ms-cabello').value.trim());
      formData.append('estado', document.getElementById('ms-activo').checked ? 'true' : 'false');
      formData.append('sedes_config', JSON.stringify(sedes_config));
      formData.append('quitar_imagen', quitarImagen ? 'true' : 'false');
      if (selectedFile) {
        formData.append('imagen', selectedFile);
      }

      try {
        await apiMultipart(srv ? `/admin/servicios/${srv.id}` : '/admin/servicios', {
          method: srv ? 'PUT' : 'POST',
          formData,
        });
        if (previewObjectUrl) URL.revokeObjectURL(previewObjectUrl);
        closeModal();
        toast('Servicio capilar guardado.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  function openSedeModal(sede) {
    openModal(
      `Configurar Sede · ${sede.nombre}`,
      `
      <form id="modal-sede-form" class="stack">
        <label class="field"><span>Nombre *</span><input id="msede-nombre" value="${esc(sede.nombre)}" required /></label>
        <label class="field"><span>Dirección *</span><input id="msede-dir" value="${esc(sede.direccion)}" required /></label>
        <label class="field"><span>Teléfono / WhatsApp</span><input id="msede-tel" value="${esc(sede.telefono)}" /></label>
        <label class="check-inline"><input id="msede-act" type="checkbox" ${sede.activo !== false ? 'checked' : ''} /><span>Sede activa</span></label>
        <button type="submit" class="btn btn-gold">Guardar Sede</button>
      </form>`
    );

    document.getElementById('modal-sede-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        await api(`/admin/sedes/${sede.id}`, {
          method: 'PUT',
          body: {
            nombre: document.getElementById('msede-nombre').value.trim(),
            direccion: document.getElementById('msede-dir').value.trim(),
            telefono: document.getElementById('msede-tel').value.trim(),
            activo: document.getElementById('msede-act').checked,
          },
        });
        closeModal();
        toast('Sede actualizada.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  // ==================== VISTA 5: CONTENIDO APK ====================
  function renderContenido() {
    const c = state.contenido;
    if (!c) return;
    document.getElementById('cont-whatsapp').value = c.whatsapp_display || '952374069';
    document.getElementById('cont-titulo').value = c.titulo_cartelera || '';
    document.getElementById('cont-subtitulo').value = c.subtitulo_cartelera || '';
    document.getElementById('cont-horario').value = c.horario_atencion || '';
    document.getElementById('cont-asesoria').value = c.mensaje_asesoria || '';
    document.getElementById('cont-bioseguridad').value = c.nota_bioseguridad || '';

    const floatWa = document.getElementById('floating-wa-btn');
    const waNum = c.whatsapp_numero || SALON_WHATSAPP_DEFAULT;
    const waDisp = c.whatsapp_display || '952374069';
    if (floatWa) {
      floatWa.href = `https://wa.me/${waNum}`;
      floatWa.title = `WhatsApp Oficial Salón (+${waNum})`;
    }

    const prevTit = document.getElementById('cont-prev-titulo');
    const prevSub = document.getElementById('cont-prev-subtitulo');
    const prevHor = document.getElementById('cont-prev-horario');
    const prevAse = document.getElementById('cont-prev-asesoria');
    const prevBio = document.getElementById('cont-prev-bio');
    const prevWa = document.getElementById('cont-prev-wa');
    if (prevTit) prevTit.textContent = c.titulo_cartelera || 'CCENTE Salon Spa';
    if (prevSub) prevSub.textContent = c.subtitulo_cartelera || '';
    if (prevHor) prevHor.textContent = c.horario_atencion || '';
    if (prevAse) prevAse.textContent = c.mensaje_asesoria || '';
    if (prevBio) prevBio.textContent = c.nota_bioseguridad || '';
    if (prevWa) prevWa.textContent = `WhatsApp: +${waNum} (${waDisp})`;
  }

  async function saveContenido(e) {
    e.preventDefault();
    try {
      const res = await api('/admin/contenido', {
        method: 'PUT',
        body: {
          whatsapp_numero: document.getElementById('cont-whatsapp').value.trim(),
          titulo_cartelera: document.getElementById('cont-titulo').value.trim(),
          subtitulo_cartelera: document.getElementById('cont-subtitulo').value.trim(),
          horario_atencion: document.getElementById('cont-horario').value.trim(),
          mensaje_asesoria: document.getElementById('cont-asesoria').value.trim(),
          nota_bioseguridad: document.getElementById('cont-bioseguridad').value.trim(),
        },
      });
      state.contenido = res.contenido;
      renderContenido();
      toast('Contenido del salón actualizado.');
    } catch (err) {
      toast(err.message, true);
    }
  }

  function addDaysIso(isoDate, days) {
    const [y, m, d] = String(isoDate || todayIso()).split('-').map(Number);
    const dt = new Date(Date.UTC(y, (m || 1) - 1, (d || 1) + days));
    return dt.toISOString().slice(0, 10);
  }

  function renderPromociones() {
    const wrap = document.getElementById('promociones-table-wrap');
    const countLabel = document.getElementById('promo-count-label');
    if (!wrap) return;

    const filtered = state.promociones.filter((p) => {
      const sedeMatch =
        !state.sedeFiltro || !p.sede_id || Number(p.sede_id) === Number(state.sedeFiltro);
      return (
        sedeMatch &&
        matchesPromoQuickFilter(p, state.promoViewFiltro) &&
        matchesSearch([p.titulo, p.descripcion, p.sede_nombre, p.servicio_nombre])
      );
    });

    if (countLabel) {
      countLabel.textContent = `${filtered.length} ${filtered.length === 1 ? 'promoción' : 'promociones'}`;
    }

    if (filtered.length === 0) {
      wrap.innerHTML =
        '<div style="padding:26px;text-align:center;" class="muted">No hay promociones registradas para este filtro.</div>';
      return;
    }

    const rowsHtml = filtered
      .map((p) => {
        const imgUrl = resolveMediaUrl(p.imagen_url);
        const thumb = imgUrl
          ? `<img src="${esc(imgUrl)}" alt="${esc(p.titulo)}" class="cc-thumb" />`
          : '<div class="cc-thumb-empty">Promo</div>';
        return `
        <tr>
          <td>
            <div style="display:flex;align-items:center;gap:10px;">
              ${thumb}
              <div>
                <strong>${esc(p.titulo)}</strong>
                <div class="muted" style="font-size:0.78rem;">${esc(p.descripcion || '')}</div>
              </div>
            </div>
          </td>
          <td><span class="cc-cat-pill">${esc(p.sede_nombre || 'Todas las sedes')}</span></td>
          <td class="cc-mono" style="font-size:0.8rem;">${esc(p.fecha_inicio || '-')} → ${esc(p.fecha_fin || '-')}</td>
          <td class="cc-mono"><strong>${esc(formatMoney(p.precio_oferta))}</strong></td>
          <td>
            <label class="cc-switch" title="Mostrar u ocultar promoción en App">
              <input type="checkbox" data-action="toggle-promo" data-id="${p.id}" ${p.activo !== false ? 'checked' : ''} />
              <span class="cc-switch-track"></span>
            </label>
          </td>
          <td>
            <div class="cc-action-icons">
              <button type="button" class="cc-icon-btn" title="Editar promoción" data-action="edit-promo" data-id="${p.id}"><i class='bx bx-edit-alt'></i></button>
              <button type="button" class="cc-icon-btn danger" title="Desactivar promoción" data-action="del-promo" data-id="${p.id}"><i class='bx bx-trash'></i></button>
            </div>
          </td>
        </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead>
            <tr>
              <th>PROMOCIÓN</th>
              <th>SEDE</th>
              <th>VIGENCIA (INICIO → FIN)</th>
              <th>PRECIO (S/)</th>
              <th>ESTADO APP</th>
              <th>ACCIONES</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('input[data-action="toggle-promo"]').forEach((chk) => {
      chk.addEventListener('change', async () => {
        try {
          await api(`/admin/promociones/${chk.dataset.id}/estado`, {
            method: 'PATCH',
            body: { activo: chk.checked },
          });
          toast(`Promoción ${chk.checked ? 'activada' : 'pausada'}.`);
          await loadAllData();
        } catch (err) {
          chk.checked = !chk.checked;
          toast(err.message, true);
        }
      });
    });

    wrap.querySelectorAll('button[data-action="edit-promo"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const promo = state.promociones.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (promo) openPromoModal(promo);
      });
    });

    wrap.querySelectorAll('button[data-action="del-promo"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Desactivar esta promoción?')) return;
        try {
          await api(`/admin/promociones/${btn.dataset.id}`, { method: 'DELETE' });
          toast('Promoción desactivada.');
          await loadAllData();
        } catch (err) {
          toast(err.message, true);
        }
      });
    });
  }

  function openPromoModal(promo) {
    const sedeOpts = [
      '<option value="">Todas las sedes</option>',
      ...state.sedes.map(
        (s) =>
          `<option value="${s.id}" ${Number(promo?.sede_id) === Number(s.id) ? 'selected' : ''}>Sede ${esc(s.nombre)}</option>`
      ),
    ].join('');
    const srvOpts = [
      '<option value="">Promoción general</option>',
      ...state.servicios
        .filter((s) => s.estado !== false)
        .map(
          (s) =>
            `<option value="${s.id}" ${Number(promo?.servicio_id) === Number(s.id) ? 'selected' : ''}>${esc(s.nombre)}</option>`
        ),
    ].join('');

    const initialPromoImg = resolveMediaUrl(promo?.imagen_url);
    const defaultStart = promo?.fecha_inicio || todayIso();
    const defaultEnd = promo?.fecha_fin || addDaysIso(todayIso(), 15);
    let promoImgState = { selectedFile: null, quitarImagen: false, previewObjectUrl: null };

    openModal(
      promo ? 'Editar Promoción' : 'Nueva Promoción',
      `
      <form id="modal-promo-form" class="stack">
        <div class="srv-preview-box">
          <img id="mp-preview-img" class="srv-preview-img ${initialPromoImg ? '' : 'hidden'}"
               src="${esc(initialPromoImg)}" alt="Foto de promoción" />
          <div id="mp-preview-empty" class="srv-preview-empty ${initialPromoImg ? 'hidden' : ''}">
            Sin foto
          </div>
          <div class="srv-preview-actions">
            <span style="font-size:0.8rem;font-weight:700;color:#F1D476;">
              Foto de la promoción (PNG, JPG o WebP · máx. 5 MB)
            </span>
            <input id="mp-imagen-file" type="file" accept="image/png,image/jpeg,image/webp" class="hidden" />
            <div style="display:flex;gap:8px;flex-wrap:wrap;">
              <button id="mp-pick-img-btn" type="button" class="btn btn-sm btn-outline">
                ${initialPromoImg ? 'Cambiar foto' : 'Subir foto'}
              </button>
              <button id="mp-remove-img-btn" type="button" class="btn btn-sm btn-danger ${initialPromoImg ? '' : 'hidden'}">
                Quitar foto
              </button>
            </div>
          </div>
        </div>
        <label class="field"><span>Título *</span><input id="mp-titulo" value="${esc(promo?.titulo || '')}" required /></label>
        <label class="field"><span>Descripción *</span><textarea id="mp-desc" rows="2" required>${esc(promo?.descripcion || '')}</textarea></label>
        <div class="grid-2">
          <label class="field"><span>Sede</span><select id="mp-sede">${sedeOpts}</select></label>
          <label class="field"><span>Servicio capilar vinculado</span><select id="mp-srv">${srvOpts}</select></label>
        </div>
        <div class="grid-2">
          <label class="field"><span>Precio Oferta (S/) *</span><input id="mp-precio" type="number" step="0.01" min="0" value="${esc(promo?.precio_oferta ?? '')}" required /></label>
          <label class="field"><span>Estado</span>
            <select id="mp-estado">
              <option value="ACTIVA" ${promo?.activo !== false ? 'selected' : ''}>ACTIVA</option>
              <option value="INACTIVA" ${promo?.activo === false ? 'selected' : ''}>INACTIVA</option>
            </select>
          </label>
        </div>
        <div class="grid-2">
          <label class="field"><span>Fecha inicio (vigencia) *</span><input id="mp-inicio" type="date" class="mono" value="${esc(defaultStart)}" required /></label>
          <label class="field"><span>Fecha fin (vigencia) *</span><input id="mp-fin" type="date" class="mono" value="${esc(defaultEnd)}" required /></label>
        </div>
        <button type="submit" class="btn btn-gold">Guardar Promoción</button>
      </form>`
    );

    const fileInput = document.getElementById('mp-imagen-file');
    const pickBtn = document.getElementById('mp-pick-img-btn');
    const removeBtn = document.getElementById('mp-remove-img-btn');
    const previewImg = document.getElementById('mp-preview-img');
    const previewEmpty = document.getElementById('mp-preview-empty');

    const syncPreview = (url) => {
      if (url) {
        previewImg.src = url;
        previewImg.classList.remove('hidden');
        previewEmpty.classList.add('hidden');
        removeBtn.classList.remove('hidden');
        pickBtn.textContent = 'Cambiar foto';
      } else {
        previewImg.src = '';
        previewImg.classList.add('hidden');
        previewEmpty.classList.remove('hidden');
        removeBtn.classList.add('hidden');
        pickBtn.textContent = 'Subir foto';
      }
    };

    pickBtn.addEventListener('click', () => fileInput.click());
    fileInput.addEventListener('change', () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      const validTypes = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp'];
      if (!validTypes.includes(file.type.toLowerCase()) && !/\.(png|jpe?g|webp)$/i.test(file.name)) {
        toast('Formato inválido. Solo se permiten PNG, JPG o WebP.', true);
        fileInput.value = '';
        return;
      }
      if (file.size > 5 * 1024 * 1024) {
        toast('La imagen supera el límite de 5 MB.', true);
        fileInput.value = '';
        return;
      }
      if (promoImgState.previewObjectUrl) URL.revokeObjectURL(promoImgState.previewObjectUrl);
      promoImgState.previewObjectUrl = URL.createObjectURL(file);
      promoImgState.selectedFile = file;
      promoImgState.quitarImagen = false;
      syncPreview(promoImgState.previewObjectUrl);
    });

    removeBtn.addEventListener('click', () => {
      if (promoImgState.previewObjectUrl) URL.revokeObjectURL(promoImgState.previewObjectUrl);
      promoImgState = { selectedFile: null, quitarImagen: true, previewObjectUrl: null };
      fileInput.value = '';
      syncPreview('');
    });

    document.getElementById('modal-promo-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const fInicio = document.getElementById('mp-inicio').value.trim();
      const fFin = document.getElementById('mp-fin').value.trim();
      if (!fInicio || !fFin) {
        toast('Las fechas de inicio y término son obligatorias.', true);
        return;
      }
      if (fInicio > fFin) {
        toast('La fecha de inicio debe ser menor o igual a la fecha de término.', true);
        return;
      }

      const formData = new FormData();
      formData.append('titulo', document.getElementById('mp-titulo').value.trim());
      formData.append('descripcion', document.getElementById('mp-desc').value.trim());
      formData.append('sede_id', document.getElementById('mp-sede').value || '');
      formData.append('servicio_id', document.getElementById('mp-srv').value || '');
      formData.append('precio_oferta', document.getElementById('mp-precio').value);
      formData.append('estado', document.getElementById('mp-estado').value);
      formData.append('fecha_inicio', fInicio);
      formData.append('fecha_fin', fFin);
      formData.append('quitar_imagen', promoImgState.quitarImagen ? 'true' : 'false');
      if (promoImgState.selectedFile) {
        formData.append('imagen', promoImgState.selectedFile);
      }

      try {
        await apiMultipart(promo ? `/admin/promociones/${promo.id}` : '/admin/promociones', {
          method: promo ? 'PUT' : 'POST',
          formData,
        });
        if (promoImgState.previewObjectUrl) URL.revokeObjectURL(promoImgState.previewObjectUrl);
        closeModal();
        toast('Promoción guardada con foto y vigencia.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  // ==================== VISTA 6: PERSONAL Y ROLES (ESTILISTA Y ASISTENTE) ====================
  function renderPersonal() {
    const wrap = document.getElementById('personal-table-wrap');
    if (!wrap) return;

    const filtered = state.usuarios.filter((u) => {
      const roleUpper = String(u.rol || '').toUpperCase();
      const isOperationalStaff = roleUpper === 'ESTILISTA' || roleUpper === 'ASISTENTE';
      const rolMatch =
        !state.personalRolFiltro || roleUpper === state.personalRolFiltro;
      const sedeMatch = !state.sedeFiltro || Number(u.sede_id) === Number(state.sedeFiltro);
      return (
        isOperationalStaff &&
        rolMatch &&
        sedeMatch &&
        matchesSearch([u.nombre_completo, u.email, u.telefono, u.rol, u.sede_nombre])
      );
    });

    if (filtered.length === 0) {
      wrap.innerHTML = '<div style="padding:26px;" class="muted">No hay estilistas ni asistentes registrados para este filtro.</div>';
      return;
    }

    const rowsHtml = filtered
      .map((u) => {
        const isSelf = Number(u.id) === Number(state.user?.id);
        return `
          <tr>
            <td>
              <div class="cc-user-cell">
                ${renderUserAvatarHtml(u)}
                <div>
                  <strong>${esc(u.nombre_completo)}</strong>
                  <div class="muted" style="font-size:0.78rem;">${esc(u.email)}</div>
                </div>
              </div>
            </td>
            <td class="cc-mono">${esc(u.telefono || '-')}</td>
            <td><span class="badge">${esc(u.rol)}</span></td>
            <td>${esc(u.sede_nombre ? `Sede ${u.sede_nombre}` : 'Todas / Sin sede fija')}</td>
            <td>
              <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;">
                <button type="button" class="btn btn-sm btn-outline" data-action="edit-usr" data-id="${u.id}">Editar</button>
                <button type="button" class="btn btn-sm btn-outline" data-action="pw-usr" data-id="${u.id}"><i class='bx bx-key'></i> Contraseña</button>
                ${
                  isSelf
                    ? '<span class="muted" style="font-size:0.78rem;">Sesión actual</span>'
                    : `<button type="button" class="btn btn-sm btn-danger" data-action="del-usr" data-id="${u.id}">Eliminar</button>`
                }
              </div>
            </td>
          </tr>`;
      })
      .join('');

    wrap.innerHTML = `
      <div style="overflow-x:auto;">
        <table>
          <thead><tr><th>NOMBRE Y CORREO</th><th>CELULAR</th><th>ROL</th><th>SEDE</th><th>ACCIONES</th></tr></thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>`;

    wrap.querySelectorAll('button[data-action="edit-usr"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openUsuarioModal(u);
      });
    });

    wrap.querySelectorAll('button[data-action="pw-usr"]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const u = state.usuarios.find((x) => Number(x.id) === Number(btn.dataset.id));
        if (u) openChangePasswordModal(u);
      });
    });

    wrap.querySelectorAll('button[data-action="del-usr"]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!window.confirm('¿Eliminar este miembro del sistema?')) return;
        try {
          await api(`/admin/usuarios/${btn.dataset.id}`, { method: 'DELETE' });
          toast('Usuario eliminado.');
          await loadAllData();
        } catch (err) {
          toast(err.message, true);
        }
      });
    });
  }

  function bindAvatarPickerWidget({
    fileInputId,
    pickBtnId,
    removeBtnId,
    imgId,
    emptyId,
    onChange,
  }) {
    const fileInput = document.getElementById(fileInputId);
    const pickBtn = document.getElementById(pickBtnId);
    const removeBtn = document.getElementById(removeBtnId);
    const previewImg = document.getElementById(imgId);
    const previewEmpty = document.getElementById(emptyId);

    let selectedFile = null;
    let quitarAvatar = false;
    let previewObjectUrl = null;

    function sync(url) {
      if (url) {
        previewImg.src = url;
        previewImg.classList.remove('hidden');
        previewEmpty.classList.add('hidden');
        removeBtn.classList.remove('hidden');
        pickBtn.textContent = 'Cambiar foto';
      } else {
        previewImg.src = '';
        previewImg.classList.add('hidden');
        previewEmpty.classList.remove('hidden');
        removeBtn.classList.add('hidden');
        pickBtn.textContent = 'Subir foto';
      }
      onChange({ selectedFile, quitarAvatar, previewObjectUrl });
    }

    pickBtn.addEventListener('click', () => fileInput.click());

    fileInput.addEventListener('change', () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      const validTypes = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp'];
      if (!validTypes.includes(file.type.toLowerCase()) && !/\.(png|jpe?g|webp)$/i.test(file.name)) {
        toast('Formato inválido. Solo se permiten PNG, JPG o WebP.', true);
        fileInput.value = '';
        return;
      }
      if (file.size > 5 * 1024 * 1024) {
        toast('La foto supera el límite de 5 MB.', true);
        fileInput.value = '';
        return;
      }
      if (previewObjectUrl) URL.revokeObjectURL(previewObjectUrl);
      previewObjectUrl = URL.createObjectURL(file);
      selectedFile = file;
      quitarAvatar = false;
      sync(previewObjectUrl);
    });

    removeBtn.addEventListener('click', () => {
      if (previewObjectUrl) {
        URL.revokeObjectURL(previewObjectUrl);
        previewObjectUrl = null;
      }
      selectedFile = null;
      quitarAvatar = true;
      fileInput.value = '';
      sync('');
    });
  }

  function openUsuarioModal(u, defaultRol = 'ESTILISTA') {
    const selectedRol = String(u?.rol || defaultRol || 'ESTILISTA').toUpperCase();
    const isClientModal = selectedRol === 'CLIENTE';
    const sedeOpts = [
      '<option value="">Todas / Sin sede fija</option>',
      ...state.sedes.map(
        (s) =>
          `<option value="${s.id}" ${Number(u?.sede_id) === Number(s.id) ? 'selected' : ''}>Sede ${esc(s.nombre)}</option>`
      ),
    ].join('');

    const roleOptionsHtml = isClientModal
      ? `<option value="CLIENTE" selected>CLIENTE</option>`
      : `
          <option value="ESTILISTA" ${selectedRol === 'ESTILISTA' ? 'selected' : ''}>ESTILISTA</option>
          <option value="ASISTENTE" ${selectedRol === 'ASISTENTE' ? 'selected' : ''}>ASISTENTE</option>
          ${selectedRol === 'ADMIN' ? '<option value="ADMIN" selected>ADMIN</option>' : ''}
        `;

    const initialAvatarUrl = resolveMediaUrl(u?.avatar_url);
    let avatarState = { selectedFile: null, quitarAvatar: false, previewObjectUrl: null };

    openModal(
      u
        ? `Editar ${isClientModal ? 'Clienta' : 'Personal'}`
        : isClientModal
          ? 'Registrar Nueva Clienta'
          : 'Nuevo Miembro de Personal',
      `
      <form id="modal-usr-form" class="stack">
        <div class="srv-preview-box">
          <img id="mu-preview-img" class="srv-preview-img ${initialAvatarUrl ? '' : 'hidden'}" style="border-radius:50%;"
               src="${esc(initialAvatarUrl)}" alt="Foto de perfil" />
          <div id="mu-preview-empty" class="srv-preview-empty ${initialAvatarUrl ? 'hidden' : ''}" style="border-radius:50%;">
            ${esc(getInitials(u?.nombre_completo || 'Nuevo'))}
          </div>
          <div class="srv-preview-actions">
            <span style="font-size:0.8rem;font-weight:700;color:#F1D476;">
              Foto de perfil (PNG, JPG, WebP · máx. 5 MB)
            </span>
            <input id="mu-avatar-file" type="file" accept="image/png,image/jpeg,image/webp" class="hidden" />
            <div style="display:flex;gap:8px;flex-wrap:wrap;">
              <button id="mu-pick-img-btn" type="button" class="btn btn-sm btn-outline">
                ${initialAvatarUrl ? 'Cambiar foto' : 'Subir foto'}
              </button>
              <button id="mu-remove-img-btn" type="button" class="btn btn-sm btn-danger ${initialAvatarUrl ? '' : 'hidden'}">
                Quitar foto
              </button>
            </div>
          </div>
        </div>
        <div class="grid-2">
          <label class="field"><span>Nombre completo *</span><input id="mu-nombre" value="${esc(u?.nombre_completo || '')}" required /></label>
          <label class="field"><span>DNI * (8 dígitos)</span><input id="mu-dni" inputmode="numeric" maxlength="8" value="${esc(u?.dni || '')}" placeholder="Ej. 71234567" required /></label>
        </div>
        <label class="field">
          <span>Correo electrónico *</span>
          <input id="mu-email" type="email" value="${esc(u?.email || '')}" placeholder="${isClientModal ? 'clienta@gmail.com' : 'nombre@ccentesalon.com'}" required />
          <small class="muted" id="mu-email-hint" style="font-size:0.74rem;">
            ${isClientModal ? 'Editable para corregir el correo del cliente.' : 'Para personal del salón debe terminar en @ccentesalon.com'}
          </small>
        </label>
        <div class="grid-2">
          <label class="field"><span>Celular *</span><input id="mu-tel" value="${esc(u?.telefono || '')}" required /></label>
          <label class="field">
            <span>Rol *</span>
            <select id="mu-rol">${roleOptionsHtml}</select>
          </label>
        </div>
        <label class="field"><span>Sede asignada</span><select id="mu-sede">${sedeOpts}</select></label>
        <label class="field">
          <span>${u ? 'Nueva contraseña (opcional · estándar estricto)' : 'Contraseña inicial * (estándar estricto)'}</span>
          <input id="mu-pass" type="password" autocomplete="new-password" placeholder="${u ? 'Dejar vacío para mantener' : 'Ej. Ccente#2026'}" ${u ? '' : 'required'} />
        </label>
        ${buildPasswordStrengthHtml('mu')}
        <button type="submit" class="btn btn-gold">Guardar Usuario</button>
      </form>`
    );

    bindAvatarPickerWidget({
      fileInputId: 'mu-avatar-file',
      pickBtnId: 'mu-pick-img-btn',
      removeBtnId: 'mu-remove-img-btn',
      imgId: 'mu-preview-img',
      emptyId: 'mu-preview-empty',
      onChange: (next) => {
        avatarState = next;
      },
    });

    const evalMuPass = bindPasswordStrengthInput(document.getElementById('mu-pass'), 'mu');

    document.getElementById('modal-usr-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const dniVal = (document.getElementById('mu-dni').value || '').replace(/\D/g, '');
      if (!/^\d{8}$/.test(dniVal) || /^0+$/.test(dniVal)) {
        toast('Ingresa un número de DNI válido (8 dígitos).', true);
        return;
      }
      const emailVal = document.getElementById('mu-email').value.trim().toLowerCase();
      const rolVal = String(document.getElementById('mu-rol').value || '').toUpperCase();
      if (['ESTILISTA', 'ASISTENTE', 'ADMIN'].includes(rolVal) && !emailVal.endsWith('@ccentesalon.com')) {
        toast('El correo del personal (Estilista, Asistente o Admin) debe terminar en @ccentesalon.com.', true);
        return;
      }
      const passVal = document.getElementById('mu-pass').value;
      if (!u || passVal.trim().length > 0) {
        const strength = evalMuPass();
        if (!strength.meetsStandards) {
          toast(`Contraseña de seguridad ${strength.label}. Cumple los 5 estándares para guardar.`, true);
          return;
        }
      }
      try {
        const formData = new FormData();
        formData.append('nombre_completo', document.getElementById('mu-nombre').value.trim());
        formData.append('dni', dniVal);
        formData.append('email', emailVal);
        formData.append('telefono', document.getElementById('mu-tel').value.trim());
        formData.append('rol', rolVal);
        formData.append('sede_id', document.getElementById('mu-sede').value || '');
        if (passVal.trim()) formData.append('password', passVal.trim());
        formData.append('quitar_avatar', avatarState.quitarAvatar ? 'true' : 'false');
        if (avatarState.selectedFile) {
          formData.append('avatar', avatarState.selectedFile);
        }

        const res = await apiMultipart(u ? `/admin/usuarios/${u.id}` : '/admin/usuarios', {
          method: u ? 'PUT' : 'POST',
          formData,
        });
        if (avatarState.previewObjectUrl) URL.revokeObjectURL(avatarState.previewObjectUrl);
        if (res.usuario && Number(res.usuario.id) === Number(state.user?.id)) {
          state.user = { ...state.user, ...res.usuario };
          updateAdminHeaderBadge();
        }
        closeModal();
        toast('Usuario y foto de perfil guardados.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  function openChangePasswordModal(u) {
    if (!u) return;
    openModal(
      `Cambiar Contraseña · ${u.rol}`,
      `
      <form id="modal-chpw-form" class="stack">
        <div class="sede-config-box">
          <strong>${esc(u.nombre_completo)}</strong>
          <div class="muted" style="font-size:0.8rem;">${esc(u.email)} · Rol: ${esc(u.rol)}</div>
        </div>
        <label class="field">
          <span>Nueva contraseña *</span>
          <input id="cpw-new" type="password" autocomplete="new-password" placeholder="Mínimo 8 caracteres, mayús., minús., número y símbolo" required />
        </label>
        ${buildPasswordStrengthHtml('cpw')}
        <label class="field">
          <span>Confirmar nueva contraseña *</span>
          <input id="cpw-confirm" type="password" autocomplete="new-password" required />
        </label>
        <button type="submit" class="btn btn-gold">Guardar Nueva Contraseña</button>
      </form>`
    );

    const evalPw = bindPasswordStrengthInput(document.getElementById('cpw-new'), 'cpw');

    document.getElementById('modal-chpw-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const newPassword = document.getElementById('cpw-new').value;
      const confirmPassword = document.getElementById('cpw-confirm').value;
      const strength = evalPw();
      if (!strength.meetsStandards) {
        toast(`Nivel ${strength.label}: cumple los 5 estándares de seguridad para guardar.`, true);
        return;
      }
      if (newPassword !== confirmPassword) {
        toast('La contraseña y su confirmación no coinciden.', true);
        return;
      }
      try {
        await api(`/admin/usuarios/${u.id}/password`, {
          method: 'PATCH',
          body: { new_password: newPassword, confirm_password: confirmPassword },
        });
        closeModal();
        toast(`Contraseña (${strength.label}) actualizada para ${u.nombre_completo}.`);
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  function openOwnProfileModal() {
    const me = state.user;
    if (!me) return;
    const initialAvatarUrl = resolveMediaUrl(me.avatar_url);
    let avatarState = { selectedFile: null, quitarAvatar: false, previewObjectUrl: null };

    openModal(
      'Mi Perfil y Seguridad · Administradora',
      `
      <div class="stack">
        <form id="modal-own-profile-form" class="stack" style="margin-top:0;">
          <div class="srv-preview-box">
            <img id="mpf-preview-img" class="srv-preview-img ${initialAvatarUrl ? '' : 'hidden'}" style="border-radius:50%;"
                 src="${esc(initialAvatarUrl)}" alt="Foto de Administradora" />
            <div id="mpf-preview-empty" class="srv-preview-empty ${initialAvatarUrl ? 'hidden' : ''}" style="border-radius:50%;">
              ${esc(getInitials(me.nombre_completo || 'AD'))}
            </div>
            <div class="srv-preview-actions">
              <span style="font-size:0.8rem;font-weight:700;color:#F1D476;">
                Tu foto de perfil administrativa (PNG, JPG o WebP · máx. 5 MB)
              </span>
              <input id="mpf-avatar-file" type="file" accept="image/png,image/jpeg,image/webp" class="hidden" />
              <div style="display:flex;gap:8px;flex-wrap:wrap;">
                <button id="mpf-pick-img-btn" type="button" class="btn btn-sm btn-outline">
                  ${initialAvatarUrl ? 'Cambiar foto' : 'Subir foto'}
                </button>
                <button id="mpf-remove-img-btn" type="button" class="btn btn-sm btn-danger ${initialAvatarUrl ? '' : 'hidden'}">
                  Quitar foto
                </button>
              </div>
            </div>
          </div>
          <div class="grid-2">
            <label class="field"><span>Nombre completo *</span><input id="mpf-nombre" value="${esc(me.nombre_completo || '')}" required /></label>
            <label class="field"><span>DNI * (8 dígitos)</span><input id="mpf-dni" inputmode="numeric" maxlength="8" value="${esc(me.dni || '')}" placeholder="Ej. 71234567" required /></label>
          </div>
          <label class="field"><span>Celular *</span><input id="mpf-tel" value="${esc(me.telefono || '')}" required /></label>
          <label class="field"><span>Correo</span><input type="email" value="${esc(me.email || '')}" disabled /></label>
          <button type="submit" class="btn btn-gold">Guardar Mi Perfil</button>
        </form>

        <div style="border-top:1px solid var(--border-subtle);padding-top:14px;">
          <h4 style="margin:0 0 10px;">Cambio de Contraseña (ADMIN)</h4>
          <form id="modal-own-pw-form" class="stack" style="margin-top:0;">
            <label class="field"><span>Contraseña actual *</span><input id="mpf-pw-cur" type="password" required /></label>
            <label class="field"><span>Nueva contraseña *</span><input id="mpf-pw-new" type="password" autocomplete="new-password" required /></label>
            ${buildPasswordStrengthHtml('mpf')}
            <label class="field"><span>Confirmar nueva contraseña *</span><input id="mpf-pw-cnf" type="password" autocomplete="new-password" required /></label>
            <button type="submit" class="btn btn-outline">Actualizar Mi Contraseña</button>
          </form>
        </div>
      </div>`
    );

    bindAvatarPickerWidget({
      fileInputId: 'mpf-avatar-file',
      pickBtnId: 'mpf-pick-img-btn',
      removeBtnId: 'mpf-remove-img-btn',
      imgId: 'mpf-preview-img',
      emptyId: 'mpf-preview-empty',
      onChange: (next) => {
        avatarState = next;
      },
    });

    const evalOwnPw = bindPasswordStrengthInput(document.getElementById('mpf-pw-new'), 'mpf');

    document.getElementById('modal-own-profile-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const dniVal = (document.getElementById('mpf-dni').value || '').replace(/\D/g, '');
      if (!/^\d{8}$/.test(dniVal) || /^0+$/.test(dniVal)) {
        toast('Ingresa un número de DNI válido (8 dígitos).', true);
        return;
      }
      try {
        const formData = new FormData();
        formData.append('nombre_completo', document.getElementById('mpf-nombre').value.trim());
        formData.append('dni', dniVal);
        formData.append('telefono', document.getElementById('mpf-tel').value.trim());
        formData.append('quitar_avatar', avatarState.quitarAvatar ? 'true' : 'false');
        if (avatarState.selectedFile) {
          formData.append('avatar', avatarState.selectedFile);
        }
        const res = await apiMultipart('/profile', {
          method: 'PUT',
          formData,
        });
        if (avatarState.previewObjectUrl) URL.revokeObjectURL(avatarState.previewObjectUrl);
        if (res.usuario) {
          state.user = res.usuario;
          updateAdminHeaderBadge();
        }
        closeModal();
        toast('Perfil de Administradora actualizado.');
        await loadAllData();
      } catch (err) {
        toast(err.message, true);
      }
    });

    document.getElementById('modal-own-pw-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const cur = document.getElementById('mpf-pw-cur').value;
      const next = document.getElementById('mpf-pw-new').value;
      const cnf = document.getElementById('mpf-pw-cnf').value;
      const strength = evalOwnPw();
      if (!strength.meetsStandards) {
        toast(`Contraseña de seguridad ${strength.label}. Debe cumplir los 5 estándares.`, true);
        return;
      }
      if (next !== cnf) {
        toast('La nueva contraseña y su confirmación no coinciden.', true);
        return;
      }
      try {
        await api('/profile/password', {
          method: 'PUT',
          body: {
            current_password: cur,
            new_password: next,
            confirm_password: cnf,
          },
        });
        document.getElementById('modal-own-pw-form').reset();
        evalOwnPw();
        toast('Contraseña administrativa actualizada correctamente.');
      } catch (err) {
        toast(err.message, true);
      }
    });
  }

  // ==================== MODAL ====================
  function openModal(title, html) {
    document.getElementById('modal-title').textContent = title;
    document.getElementById('modal-body').innerHTML = html;
    document.getElementById('modal-backdrop').classList.remove('hidden');
  }

  function closeModal() {
    document.getElementById('modal-backdrop').classList.add('hidden');
    document.getElementById('modal-body').innerHTML = '';
  }

  init();
})();
