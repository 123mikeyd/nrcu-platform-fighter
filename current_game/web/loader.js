// Godot normally fetches the whole pack. Supply a verified stream in the same order.
const nativeFetch = window.fetch.bind(window), budget = new Map(), stored = new Set();
const cacheName = 'nrcu-blocks:' + new URL('./',location.href).pathname;
let store, fetched=0, reused=0, saved=0, ephemeral=false, pending=new Map(), fatal=false;
const all = Object.values(files).flat();
for(const [id,n] of all)budget.set(id,n);
const total = Array.from(budget.values()).reduce((a,b)=>a+b,0);
function progressText(){
 const missing=total-saved;
 by('amount').textContent = missing ? `${(missing/1e6).toFixed(1)} MB to download` : 'Game data saved · play locally';
 if(!store)by('amount').textContent=`${(total/1e6).toFixed(1)} MB · session only`;
}
const ready = (async()=>{
 if('serviceWorker' in navigator) navigator.serviceWorker.register('./sw.js').catch(()=>{});
 try {
  store = await caches.open(cacheName);
  for(const req of await store.keys()){
   const id=new URL(req.url).pathname.split('/').pop();
   if(budget.has(id)&&!stored.has(id)){stored.add(id);saved+=budget.get(id)}
  }
 }catch{store=null}
 progressText();
})();
async function valid(buf,key,n){
 if(buf.byteLength!==n)return false;
 const digest=await crypto.subtle.digest('SHA-256',buf);
 return Array.from(new Uint8Array(digest),b=>b.toString(16).padStart(2,'0')).join('')===key;
}
async function block([key,n]){
 const url='./blocks/'+key;
 if(store && stored.has(key)){
  try{const response=await store.match(url);if(response){const buf=await response.arrayBuffer();if(await valid(buf,key,n)){reused+=n;return buf}}}catch{}
  saved-=n;stored.delete(key);
 }
 for(let retry=0;;retry++){
  try{
   const r=await nativeFetch(url,{cache:'no-store'});
   if(!r.ok)throw Error(`Download stopped (${r.status})`);
   const buf=await r.arrayBuffer();if(!await valid(buf,key,n))throw Error('Damaged game file');
   fetched+=n;
   if(store&&!ephemeral)try{await store.put(url,new Response(buf));if(!stored.has(key)){stored.add(key);saved+=n}}catch{ephemeral=true}
   return buf;
  }catch(e){if(retry>=2)throw e;await new Promise(resolve=>setTimeout(resolve,400*(retry+1)))}
 }
}
function obtain(row){
 if(!pending.has(row[0]))pending.set(row[0],block(row).finally(()=>pending.delete(row[0])));
 return pending.get(row[0]);
}
async function decode(row){
 const bytes=await obtain(row);
 const body=new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'));
 const b=await new Response(body).arrayBuffer();
 if(!row[3]){if(b.byteLength!==row[2])throw Error('Incorrect block size');return new Uint8Array(b)}
 const mode=row[3], normals=mode===4||mode===5;
 if(!Number.isInteger(mode)||mode<1||mode>5||b.byteLength%2||b.byteLength*(normals?1:2)!==row[2])throw Error('Invalid animation block');
 const src=new Uint8Array(b), n=src.length/2;
 if(mode!==1){
  const stride=mode%2?49152:24576;
  const words=new Int16Array(n);
  for(let i=0;i<n;i++){
   const z=src[i]|src[i+n]<<8;
   words[i]=((z>>>1)^-(z&1))+(i<stride?0:words[i-stride]);
  }
  if(normals)return new Uint8Array(words.buffer);
  const coords=new Float32Array(n);
  for(let i=0;i<n;i++)coords[i]=words[i]===-32768?-0:words[i]/1024;
  return new Uint8Array(coords.buffer);
 }
 const out=new Float32Array(n);
 for(let i=0;i<n;i++){
  const q=((src[i]|src[i+n]<<8)<<16)>>16;
  out[i]=q===-32768?-0:q/1024;
 }
 return new Uint8Array(out.buffer);
}
// Godot may defer progress until WASM starts, even while most of the PCK is downloading.
const unpackedTotal=all.reduce((sum,row)=>sum+row[2],0);
let delivered=0;
function updateLoad(current,max){
   if(!max||fatal||Math.floor(current/max*100)<=Number(by('play').dataset.pct||-1))return;by('play').dataset.pct=Math.floor(current/max*100);by('amount').textContent=current>=max?'Starting…':(store&&!ephemeral?'Saving game data locally':'Session only');
   by('meter').value=current/max;by('play').querySelector('strong').textContent=Math.floor(current/max*100)+'%';
   by('status').textContent=current>=max?'Starting the engine…':`${(fetched/1e6).toFixed(1)} MB downloaded · ${(reused/1e6).toFixed(1)} MB reused${ephemeral?' · Storage full; remaining files are temporary':''}`;
}
function packageResponse(name){
 const rows=files[name], queue=[];let i=0;
 return new Response(new ReadableStream({async pull(c){
  while(queue.length<6&&i<rows.length&&!fatal)queue.push(decode(rows[i++]).catch(error=>({error})));
  if(!queue.length){c.close();return}
  const chunk=await queue.shift();
  if(chunk.error){fatal=true;showError(chunk.error);c.error(chunk.error);return}
  delivered+=chunk.byteLength;updateLoad(delivered,unpackedTotal);
  c.enqueue(chunk);
 }}),{headers:{'Content-Type':name.endsWith('wasm')?'application/wasm':'application/octet-stream','Content-Length':String(config.fileSizes[name])}});
}
function showError(e){loadingGuide.stop();by('status').textContent=`${e.message}. Reload to resume from saved files.`;by('play').disabled=false;by('play').querySelector('strong').textContent='Retry';by('play').onclick=()=>location.reload()}
async function launch(){
 if(by('play').disabled)return;
 by('quick').disabled=true;by('quick').hidden=true;by('play').disabled=true;by('play').querySelector('strong').textContent='Preparing…';by('meter').hidden=false;
 by('status').textContent='Checking local files…';loadingGuide.start();
 try{
  await ready;
  if(!crypto.subtle||!window.DecompressionStream)throw Error('Open on localhost or HTTPS in a current browser');
  navigator.storage?.persist?.().catch(()=>{});
  const missing=Engine.getMissingFeatures({threads:false});if(missing.length)throw Error(missing.join(', '));
  const engine=new Engine(config);
  window.fetch=(input,opts)=>{
   const url=new URL(input.url||input,location.href), name=url.pathname.split('/').pop();
   if(files[name]&&url.href===new URL(name,location.href).href)return Promise.resolve(packageResponse(name));
   return nativeFetch(input,opts);
  };
  await engine.startGame({canvas:by('canvas')});
  window.fetch=nativeFetch;loadingGuide.stop();by('gate').hidden=true;document.body.classList.add('running');by('canvas').focus();
  if(store&&!ephemeral&&saved===total){for(const req of await store.keys()){if(!budget.has(req.url.split('/').pop()))await store.delete(req)}}
 }catch(e){window.fetch=nativeFetch;showError(e)}
}
by('play').onclick=launch;
const surface=by('canvas');
surface.oncontextmenu=e=>e.preventDefault();
surface.addEventListener('pointerdown',()=>surface.focus({preventScroll:true}),{capture:true});
window.addEventListener('focus',()=>{if(document.body.classList.contains('running'))surface.focus({preventScroll:true})});
