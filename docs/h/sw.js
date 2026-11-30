// Old Bunyan was discontinued: clear its caches, remove this worker, and reload old-app pages so they show the stop notice.
self.addEventListener('install',e=>self.skipWaiting());
self.addEventListener('activate',e=>{e.waitUntil((async()=>{const k=await caches.keys();await Promise.all(k.filter(x=>/^bunyan-v/.test(x)).map(x=>caches.delete(x)));await self.registration.unregister();const cs=await self.clients.matchAll({type:'window'});const base=self.registration.scope;cs.forEach(c=>{const u=c.url.split('?')[0];if(u===base||u===base+'index.html')c.navigate(c.url).catch(()=>{})})})())});
