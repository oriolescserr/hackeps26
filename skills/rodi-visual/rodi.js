// Rodi Vision UI helpers. No dependencies; works from file://.
(() => {
  // Filled 24px glyphs.
  const ICONS = {
    camera: '<path d="M9 3h6l1.8 3H20a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h3.2zm3 6a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9z"/>',
    tire: '<path d="M12 1a11 11 0 1 1 0 22 11 11 0 0 1 0-22zm0 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zm0 2a5 5 0 1 1 0 10 5 5 0 0 1 0-10zm0 3a2 2 0 1 0 0 4 2 2 0 0 0 0-4z"/>',
    sidewall: '<path fill-rule="evenodd" d="M12 0.4a11.6 11.6 0 1 1 0 23.2 11.6 11.6 0 1 1 0 -23.2zM12 6.8a5.2 5.2 0 1 1 0 10.4 5.2 5.2 0 1 1 0 -10.4zM3.57 6.55L5.93 8.40L7.04 6.98L4.67 5.13zM6.81 3.41L8.12 6.10L9.74 5.31L8.43 2.62zM11.10 2.00L11.10 5.00L12.90 5.00L12.90 2.00zM15.57 2.62L14.26 5.31L15.88 6.10L17.19 3.41zM19.33 5.13L16.96 6.98L18.07 8.40L20.43 6.55zM17.19 20.59L15.88 17.90L14.26 18.69L15.57 21.38zM12.90 22.00L12.90 19.00L11.10 19.00L11.10 22.00zM8.43 21.38L9.74 18.69L8.12 17.90L6.81 20.59zM12 9.6a2.4 2.4 0 1 1 0 4.8 2.4 2.4 0 1 1 0 -4.8z"/>',
    car: '<path d="M6.5 4h11l2.2 6H21a1 1 0 0 1 1 1v7h-2v1.5a1.5 1.5 0 0 1-3 0V18H7v1.5a1.5 1.5 0 0 1-3 0V18H2v-7a1 1 0 0 1 1-1h1.3zm1.4 2-1.5 4h11.2l-1.5-4zM6 12.5a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3zm12 0a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3z"/>',
    check: '<path d="M9.5 19 3 12.5 5.8 9.7l3.7 3.7 8.7-8.7L21 7.5z"/>',
    clock: '<path d="M12 2a10 10 0 1 1 0 20 10 10 0 0 1 0-20zm-1.5 4v7l5.5 3.3 1.5-2.5-4-2.4V6z"/>',
    warn: '<path d="M12 2 23 21H1zm-1.5 7v6h3V9zm0 7.5v3h3v-3z"/>',
    cross: '<path d="m6 3 6 6 6-6 3 3-6 6 6 6-3 3-6-6-6 6-3-3 6-6-6-6z"/>',
    arrow: '<path d="M13 4l8 8-8 8-2.5-2.5 3.7-3.7H3v-3.6h11.2L10.5 6.5z"/>',
    report: '<path d="M5 2h10l5 5v15H5zm3 9v2h9v-2zm0 4v2h9v-2z"/>',
  };

  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;

  const icon = (name) => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true">${ICONS[name]}</svg>`;

  // Counts from 0 to `to`, formatted for ca-ES (decimal comma).
  function countUp(el, to, { decimals = 0, ms = 900 } = {}) {
    const fmt = new Intl.NumberFormat("ca-ES", { minimumFractionDigits: decimals, maximumFractionDigits: decimals });
    if (reduced) { el.textContent = fmt.format(to); return; }
    const t0 = performance.now();
    const tick = (t) => {
      const k = Math.min(1, Math.max(0, (t - t0) / ms));
      el.textContent = fmt.format(to * (1 - (1 - k) ** 4));
      if (k < 1) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }

  // Fills icons, stagger indexes and counters inside `root`. Call after rendering a screen.
  function mount(root = document) {
    root.querySelectorAll("[data-icon]").forEach((el) => (el.outerHTML = icon(el.dataset.icon)));
    root.querySelectorAll("[data-stagger]").forEach((p) => [...p.children].forEach((c, i) => c.style.setProperty("--i", i)));
    root.querySelectorAll("[data-count]").forEach((el) => countUp(el, +el.dataset.count, { decimals: +(el.dataset.decimals || 0) }));
  }

  window.Rodi = { icon, countUp, mount, reduced };
})();
