/* SSS RSK FMIS — Lightweight Offline App-Shell Service Worker
 * Caches only the static portal shell and logos.
 * NEVER caches /api/* responses, authentication tokens, or cross-origin requests.
 */
'use strict';

const CACHE_NAME = 'sss-rsk-fmis-shell-v3';
const SHELL_ASSETS = [
  '/',
  '/index.html',
  '/manifest.json',
  '/assets/ap_govt_logo.png',
  '/assets/sss_district_logo.jpg',
  '/assets/dashboard_hero.jpg',
  '/assets/login_bg.jpg',
  '/assets/icon-192.png',
  '/assets/icon-512.png',
];

self.addEventListener('install', event => {
  event.waitUntil(
    caches.open(CACHE_NAME).then(async cache => {
      await Promise.allSettled(
        SHELL_ASSETS.map(url =>
          fetch(url, { cache: 'reload' }).then(res => {
            if (res && res.ok) return cache.put(url, res);
          })
        )
      );
    }).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys().then(keys =>
      Promise.all(
        keys
          .filter(key => key !== CACHE_NAME)
          .map(key => caches.delete(key))
      )
    ).then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;

  let url;
  try {
    url = new URL(req.url);
  } catch {
    return;
  }

  // Never intercept cross-origin requests (e.g., Google Sign-In)
  if (url.origin !== self.location.origin) return;

  // NEVER cache API or auth responses
  if (url.pathname.startsWith('/api/')) return;

  // Don't cache the service worker itself
  if (url.pathname === '/sw.js') return;

  // App shell navigations: network-first, fallback to cached shell
  if (req.mode === 'navigate' || url.pathname === '/' || url.pathname === '/index.html') {
    event.respondWith(
      fetch(req)
        .then(res => {
          if (res && res.ok) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then(cache => cache.put('/index.html', copy));
          }
          return res;
        })
        .catch(() =>
          caches.match('/index.html').then(hit => hit || caches.match('/'))
        )
    );
    return;
  }

  // Static shell assets (logos, hero, manifest): cache-first with background refresh
  event.respondWith(
    caches.match(req).then(cached => {
      const networkFetch = fetch(req)
        .then(res => {
          if (res && res.ok) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then(cache => cache.put(req, copy));
          }
          return res;
        })
        .catch(() => cached);
      return cached || networkFetch;
    })
  );
});
