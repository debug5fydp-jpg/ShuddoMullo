// Kill-switch service worker. Replaces any earlier Flutter PWA SW
// the moment the browser fetches an update for this URL, then:
//   1. activates immediately (skipWaiting + clients.claim),
//   2. unregisters itself so future visits don't go through any SW,
//   3. wipes Cache Storage so stale builds aren't served from there,
//   4. reloads every controlled tab into a fresh, SW-less state.
//
// Once the user has been through one reload they're permanently
// uncached — every future deploy reaches them on a normal F5.

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    try {
      await self.registration.unregister();
    } catch (_) {/* ignore */}
    try {
      const keys = await caches.keys();
      await Promise.all(keys.map((k) => caches.delete(k)));
    } catch (_) {/* ignore */}
    try {
      const clients = await self.clients.matchAll({ type: 'window' });
      for (const client of clients) {
        client.navigate(client.url).catch(() => {});
      }
    } catch (_) {/* ignore */}
  })());
});
