/* Comic Writing Room phone shell — caches the empty app only. */
var CACHE = 'cwr-phone-v1.5.0';
var ASSETS = [
  './',
  './index.html',
  './privacy.html',
  './support.html',
  './styles/site-pages.css',
  './manifest.webmanifest',
  './styles/fonts.css',
  './styles/themes.css',
  './styles/theme-bridge.css',
  './styles/comic-base.css',
  './styles/comic-integrate.css',
  './styles/guidance.css',
  './styles/drips.svg',
  './styles/empty-no-comics.svg',
  './styles/empty-page.svg',
  './styles/empty-moodboard.svg',
  './fonts/Bangers-Regular.ttf',
  './fonts/Fredoka-Variable.ttf',
  './fonts/Creepster-Regular.ttf',
  './fonts/Orbitron-Variable.ttf',
  './fonts/SpecialElite-Regular.ttf',
  './fonts/Karantina-Bold.ttf',
  './fonts/Rubik-Variable.ttf',
  './fonts/FrankRuhlLibre-Variable.ttf',
  './fonts/ComicNeue-Bold.ttf',
  './icons/AppIcon.svg',
  './icons/AppIcon-dark.svg',
  './icons/AppIcon-tinted.svg',
  './icons/thumb-midnight-512.png',
  './icons/thumb-chill-512.png',
  './icons/thumb-horror-512.png',
  './icons/thumb-action-512.png',
  './icons/thumb-scifi-512.png',
  './icons/thumb-noir-512.png',
  './icons/onboarding-1-write-your-comic-1024.png',
  './icons/onboarding-2-pick-a-genre-look-1024.png',
  './icons/onboarding-3-stays-on-your-device-1024.png',
  './icons/apple-touch-icon.png',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-192-maskable.png',
  './icons/icon-512-maskable.png'
];

self.addEventListener('install', function (event) {
  event.waitUntil(
    caches.open(CACHE).then(function (cache) { return cache.addAll(ASSETS); }).then(function () {
      return self.skipWaiting();
    })
  );
});

self.addEventListener('activate', function (event) {
  event.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.filter(function (key) { return key !== CACHE; }).map(function (key) {
        return caches.delete(key);
      }));
    }).then(function () { return self.clients.claim(); })
  );
});

self.addEventListener('fetch', function (event) {
  if (event.request.method !== 'GET') return;
  var url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  event.respondWith(
    fetch(event.request).then(function (response) {
      if (response && response.ok && event.request.url.indexOf('index.html') !== -1) {
        var copy = response.clone();
        caches.open(CACHE).then(function (cache) { cache.put(event.request, copy); });
      }
      return response;
    }).catch(function () {
      return caches.match(event.request).then(function (cached) {
        return cached || caches.match('./index.html');
      });
    })
  );
});
