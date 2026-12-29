'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"main.dart.js": "f2a45bb8c496dacae5f930795fac3b40",
"manifest.json": "6b800cd95f66d4ee385b41e36a1fb6b3",
"version.json": "8ab04d1db306b15af4ee02e68d70733c",
"index.html": "dcba966f13a6fd406ab30ac76e3085fa",
"/": "dcba966f13a6fd406ab30ac76e3085fa",
"canvaskit/canvaskit.js.symbols": "48c83a2ce573d9692e8d970e288d75f7",
"canvaskit/canvaskit.js": "66177750aff65a66cb07bb44b8c6422b",
"canvaskit/skwasm.js.symbols": "262f4827a1317abb59d71d6c587a93e2",
"canvaskit/canvaskit.wasm": "1f237a213d7370cf95f443d896176460",
"canvaskit/skwasm.wasm": "9f0c0c02b82a910d12ce0543ec130e60",
"canvaskit/chromium/canvaskit.js.symbols": "a012ed99ccba193cf96bb2643003f6fc",
"canvaskit/chromium/canvaskit.js": "671c6b4f8fcc199dcc551c7bb125f239",
"canvaskit/chromium/canvaskit.wasm": "b1ac05b29c127d86df4bcfbf50dd902a",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c",
"canvaskit/skwasm.js": "694fda5704053957c2594de355805228",
"flutter_bootstrap.js": "a88f5a47bd45c51e40b7892cecf31d39",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/NOTICES": "1719348ecf422dc1ad8d2271c3b42bb9",
"assets/AssetManifest.json": "4253ef969cc8d915c1cabb1ccb75479a",
"assets/AssetManifest.bin": "ce16c48c1f4d8c13af9f484ea001d7ea",
"assets/FontManifest.json": "fe390f63932b9779fcc40bcea8859908",
"assets/fonts/MaterialIcons-Regular.otf": "f1f793eff3edb6a87c1e15dc99aa113e",
"assets/fonts/PlexArabic-700.ttf": "10e8144cc43c6bd192beb0dd6bc93d83",
"assets/fonts/PlexArabic-500.ttf": "1749c9ed1fbce8c2a6e55170ef4de6f9",
"assets/fonts/PlexArabic-600.ttf": "824b93b1e5f972362a7389dd8819dd9e",
"assets/AssetManifest.bin.json": "20af788eba85aae5419b5b9c7c3902a7",
"assets/assets/hq.json": "81130e4b5b7f9f0ee29568f0f84bcac2",
"assets/assets/fonts/poppins-700.ttf": "4d36d2ee4fbbb9b8bb755a352e133f44",
"assets/assets/fonts/ct-head.ttf": "a152ed9241b645729f48ed0dc76811ea",
"assets/assets/fonts/el-messiri-arabic.ttf": "5a1750e1648974e7a33c4c48659bfd7d",
"assets/assets/fonts/el-messiri-latin.ttf": "a482f0dcec393953a901d396cbe97fa4",
"assets/assets/fonts/ct-600.ttf": "d68868418a61718fd756778ba7afa160",
"assets/assets/fonts/poppins-600.ttf": "14b2e39def3241057c6a239f3370af9e",
"assets/assets/fonts/tajawal-700.ttf": "63af45a98892eb005a34ebc36f73c0dd",
"assets/assets/fonts/ct-400.ttf": "1c67f49f3873dfa641b44d8989791c7f",
"assets/assets/fonts/ct-700.ttf": "0b7011e7c4e5628a9a1894acff6974e7",
"assets/assets/logo.svg": "d097bb68694db47ebd328a0a19203408",
"flutter.js": "f393d3c16b631f36852323de8e583132",
"icons/Icon-maskable-512.png": "266d51ae103c565e90c3a6a5c8569328",
"icons/Icon-maskable-192.png": "d2454745e13371cb9ad548187db657f7",
"icons/Icon-192.png": "344d0fe09bc58ce0ca3c8a502e8e1ab0",
"icons/Icon-512.png": "54efdba6b9658521eed926e0bdd55fa8",
"favicon.png": "278985a29d72010b645a8235d25f517f"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
