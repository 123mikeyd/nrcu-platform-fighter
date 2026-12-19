const prefix='nrcu-ui:'+self.registration.scope+':',name=prefix+'VERSION_KEY';
const paths=UI_PATHS;
self.addEventListener('install',event=>event.waitUntil((async()=>{
 const cache=await caches.open(name);
 await cache.addAll(paths.map(path=>new Request(new URL(path,self.registration.scope),{cache:'reload'})));
})()));
self.addEventListener('activate',event=>event.waitUntil((async()=>{
 for(const old of await caches.keys())if(old.startsWith(prefix)&&old!==name)await caches.delete(old);
 await self.clients.claim();
})()));
self.addEventListener('fetch',event=>{
 const r=event.request;if(r.method!=='GET')return;
 const url=new URL(r.url);url.search='';
 if(url.href===self.registration.scope)url.pathname+='index.html';
 if(!paths.some(p=>new URL(p,self.registration.scope).href===url.href))return;
 event.respondWith((async()=>{const cache=await caches.open(name);return (await cache.match(url.href))||fetch(r)})());
});
