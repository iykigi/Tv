// Kurdish channels — offline shell and fast repeat visits. Only same-origin files are cached; live streams are never touched.
const C='kc-shell-v37';
const SHELL=['./','index.html','manifest.json','apple-touch-icon.png','icon-192.png','icon-512.png','favicon.png','favicon.svg','fonts/plex-arabic-400.woff2','fonts/plex-arabic-700.woff2'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(C).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==C).map(x=>caches.delete(x)))).then(()=>self.clients.claim()))});
const put=(r,res)=>{if(res&&res.ok&&res.type==='basic'){const cp=res.clone();caches.open(C).then(c=>c.put(r,cp))}return res};
// page: network first (fresh channel list), but never wait more than 3.5 s before showing the saved copy
function page(e){
  const fromCache=()=>caches.match(e.request).then(m=>m||caches.match('index.html'));
  const net=fetch(e.request).then(res=>put(e.request,res));e.waitUntil(net.catch(()=>{}));
  return new Promise(res=>{let done=false;const fin=r=>{if(!done&&r){done=true;res(r)}};
    net.then(fin,()=>fromCache().then(m=>fin(m||Response.error())));
    setTimeout(()=>fromCache().then(fin),3500)});
}
// files that rarely change: answer from the cache at once and refresh it in the background
function fast(e){
  return caches.match(e.request).then(m=>{const net=fetch(e.request).then(res=>put(e.request,res)).catch(()=>m);if(m){e.waitUntil(net.catch(()=>{}));return m}return net});
}
self.addEventListener('fetch',e=>{
  const r=e.request;if(r.method!=='GET')return;
  const u=new URL(r.url);if(u.origin!==location.origin)return;
  if(/\.(m3u8?|ts|m4s|aac|mp4|key|bin)$/i.test(u.pathname)||/\/(live|api)\//.test(u.pathname))return;
  if(r.mode==='navigate'||/\/(index\.html)?$/.test(u.pathname)){e.respondWith(page(e));return}
  if(/\/(fonts|logos|splash)\/|hls\.min\.js$|\.(png|webp|svg|woff2|json)$/i.test(u.pathname)){e.respondWith(fast(e));return}
  e.respondWith(fetch(r).then(res=>put(r,res)).catch(()=>caches.match(r)));
});
