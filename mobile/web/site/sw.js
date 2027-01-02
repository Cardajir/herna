// Keeps the app on the phone. The two big files (the engine and the games) come from the cache as long as
// the server still has the same version, asked by a tiny HEAD request, so a new version is never missed.
// Everything else comes from the network first. Without a connection all of it comes from the cache.
const CACHE = 'arcade-app';
const BIG = /\.(pck|wasm)$/;

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	if (event.request.method !== 'GET' || url.origin !== location.origin) {
		return;
	}
	event.respondWith(BIG.test(url.pathname) ? big(event) : fresh(event));
});

async function big(event) {
	const cache = await caches.open(CACHE);
	const kept = await cache.match(event.request);
	if (kept) {
		try {
			const head = await fetch(event.request.url, { method: 'HEAD', cache: 'no-store' });
			const tag = head.headers.get('etag');
			if (!head.ok || (tag && tag === kept.headers.get('etag'))) {
				return kept;
			}
		} catch (e) {
			return kept; // offline
		}
	}
	return store(event, cache, await fetch(event.request));
}

async function fresh(event) {
	const cache = await caches.open(CACHE);
	try {
		return store(event, cache, await fetch(event.request));
	} catch (e) {
		const kept = await cache.match(event.request, { ignoreSearch: true });
		if (kept) {
			return kept;
		}
		throw e;
	}
}

function store(event, cache, response) {
	if (response.status === 200) {
		event.waitUntil(cache.put(event.request, response.clone()).catch(() => {})); // e.g. no space left
	}
	return response;
}
