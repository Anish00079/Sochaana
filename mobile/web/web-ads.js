(() => {
  'use strict';
  const config = window.sochaaNaaAdsConfig || {};
  const valid = config.enabled === true && config.privacyMessagingConfigured === true &&
    /^ca-pub-\d{16}$/.test(config.publisherId || '');
  const isEnabled = placement => valid && /^\d{6,20}$/.test(config.slots?.[placement] || '');
  const slots = new Map();
  const requestedPlacements = new Set();
  let scriptPromise;
  let frameReady = !location.pathname.startsWith('/play') || !document.getElementById('app-loading');

  function privacyControls(parent) {
    const row = document.createElement('div');
    row.style.cssText = 'display:flex;justify-content:center;gap:12px;flex-wrap:wrap;margin-top:10px;font:12px/1.4 system-ui,sans-serif';
    const policy = document.createElement('a');
    policy.href = '/privacy/';
    policy.textContent = 'Privacy';
    row.append(policy);
    const eu = document.createElement('button');
    eu.type = 'button';
    eu.textContent = 'Privacy & cookies';
    eu.hidden = true;
    const us = document.createElement('button');
    us.type = 'button';
    us.textContent = 'Do not sell or share';
    us.hidden = true;
    for (const button of [eu, us]) {
      button.style.cssText = 'border:0;padding:0;background:none;text-decoration:underline;color:#3457c9;font:inherit;cursor:pointer';
      row.append(button);
    }
    parent.append(row);
    const fc = window.googlefc = window.googlefc || {};
    fc.callbackQueue = fc.callbackQueue || [];
    fc.usstatesoptout = fc.usstatesoptout || {};
    // Our links are inside content and on /privacy/, clear of quiz controls.
    fc.usstatesoptout.overrideDnsLink = true;
    let tcfListener;
    let privacyActive = true;
    fc.callbackQueue.push({ CONSENT_API_READY: () => {
      if (typeof window.__tcfapi !== 'function' || !privacyActive) return;
      window.__tcfapi('addEventListener', 2, (data, success) => {
        if (success && data) {
          tcfListener = data.listenerId;
          eu.hidden = data.gdprApplies !== true;
        }
      });
    } });
    fc.callbackQueue.push({ INITIAL_US_STATES_OPT_OUT_DATA_READY: () => {
      const status = fc.usstatesoptout.getInitialUsStatesOptOutStatus?.();
      us.hidden = status !== 2 && status !== 3;
    } });
    eu.addEventListener('click', () => fc.showRevocationMessage?.());
    us.addEventListener('click', () => fc.usstatesoptout.openConfirmationDialog?.(() => {}));
    return () => {
      privacyActive = false;
      if (tcfListener !== undefined && typeof window.__tcfapi === 'function') {
        window.__tcfapi('removeEventListener', 2, () => {}, tcfListener);
      }
    };
  }

  function loadSdk() {
    if (scriptPromise) return scriptPromise;
    scriptPromise = new Promise((resolve, reject) => {
      const fc = window.googlefc = window.googlefc || {};
      fc.callbackQueue = fc.callbackQueue || [];
      // AdSense deploys the publisher's published Google consent messages.
      // The SDK consumes their consent signals; do not manufacture consent.
      fc.callbackQueue.push({ CONSENT_DATA_READY: resolve });
      const script = document.createElement('script');
      script.async = true;
      script.crossOrigin = 'anonymous';
      script.src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=' + config.publisherId;
      const timeout = setTimeout(() => reject(new Error('Ad script unavailable')), 15000);
      script.onload = () => clearTimeout(timeout);
      script.onerror = () => { clearTimeout(timeout); reject(new Error('Ad script unavailable')); };
      document.head.append(script);
    });
    return scriptPromise;
  }

  function unmount(element) {
    const state = slots.get(element);
    if (!state) return;
    state.disposed = true;
    state.intersection.disconnect();
    state.mutation.disconnect();
    state.removePrivacy();
    clearTimeout(state.timeout);
    slots.delete(element);
    element.replaceChildren();
  }

  function mount(element, placement, onState = () => {}) {
    if (slots.has(element)) return;
    if (!isEnabled(placement)) { element.hidden = true; return; }
    for (const [oldElement, oldState] of slots) {
      if (oldState.placement === placement && !oldElement.isConnected) unmount(oldElement);
    }
    if (requestedPlacements.has(placement)) {
      element.hidden = true;
      queueMicrotask(() => onState('empty'));
      return;
    }
    element.hidden = false;
    element.dataset.adPlacement = placement;
    element.setAttribute('aria-label', 'Advertisement');
    element.style.cssText = 'box-sizing:border-box;width:300px;min-height:312px;max-width:100%;margin:auto;font:12px/1.4 system-ui,sans-serif;color:#526075';
    const label = document.createElement('div');
    label.textContent = 'Advertisement';
    label.style.cssText = 'margin-bottom:8px';
    const ad = document.createElement('ins');
    // Only expose a slot to the SDK when this specific page requests it.
    // Otherwise a push for Learn could fill an offscreen World placeholder.
    ad.className = 'sochaanaa-ad-space';
    ad.style.cssText = 'display:inline-block;width:300px;height:250px';
    ad.dataset.adClient = config.publisherId;
    ad.dataset.adSlot = config.slots[placement];
    element.append(label, ad);
    const state = { placement, active: true, visible: false, requested: false, pending: false, disposed: false };
    state.removePrivacy = privacyControls(element);
    function finish(status) {
      if (state.disposed) return;
      clearTimeout(state.timeout);
      if (status !== 'filled') element.hidden = true;
      onState(status);
    }
    state.tryRequest = async () => {
      if (!frameReady || state.disposed || state.requested || state.pending || !state.active || !state.visible || document.hidden) return;
      state.pending = true;
      try {
        await loadSdk();
        if (state.disposed || !state.active || !state.visible || document.hidden) return;
        if (requestedPlacements.has(placement)) { finish('empty'); return; }
        state.requested = true;
        requestedPlacements.add(placement);
        ad.classList.add('adsbygoogle');
        state.timeout = setTimeout(() => finish('empty'), 30000);
        (window.adsbygoogle = window.adsbygoogle || []).push({});
      } catch (_) {
        finish('failed');
      } finally {
        state.pending = false;
      }
    };
    state.intersection = new IntersectionObserver(entries => {
      state.visible = entries.some(entry => entry.isIntersecting && entry.intersectionRatio >= 0.1);
      state.tryRequest();
    }, { threshold: [0, 0.1] });
    state.mutation = new MutationObserver(() => {
      if (ad.dataset.adStatus === 'unfilled') finish('empty');
      else if (ad.dataset.adStatus === 'filled') finish('filled');
    });
    slots.set(element, state);
    state.mutation.observe(ad, { attributes: true, attributeFilter: ['data-ad-status'] });
    state.intersection.observe(element);
  }

  window.sochaaNaaAds = Object.freeze({
    isEnabled, mount, unmount,
    setActive(element, active) {
      const state = slots.get(element);
      if (state) { state.active = active; state.tryRequest(); }
    },
  });
  window.addEventListener('flutter-first-frame', () => {
    frameReady = true;
    for (const state of slots.values()) state.tryRequest();
  }, { once: true });
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) for (const state of slots.values()) state.tryRequest();
  });
  function ready() {
    document.querySelectorAll('[data-web-ad]').forEach(element => mount(element, element.dataset.webAd));
    const privacyPage = document.querySelector('[data-ad-privacy-page]');
    if (privacyPage && valid) {
      privacyControls(privacyPage);
      loadSdk().catch(() => {});
    }
    window.dispatchEvent(new Event('sochaanaa-ads-ready'));
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ready, { once: true });
  else ready();
})();
