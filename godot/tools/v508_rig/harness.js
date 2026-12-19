// Roda a v508 (HTML/Canvas) no Node com jsdom + node-canvas para tirar fotos da tela e comparar com o Godot.
const fs=require('fs'),path=require('path');
const {JSDOM,VirtualConsole}=require('jsdom');
const file=process.argv[2], outDir=process.argv[3], plan=JSON.parse(process.argv[4]||'{}');
const W=plan.w||787,H=plan.h||384;
let fakeNow=1000; const rafQ=[];
const vc=new VirtualConsole();
vc.on('error',(...a)=>console.log('[err]',a.map(x=>x&&x.stack?x.stack.split('\n').slice(0,4).join(' | '):String(x)).join(' ').slice(0,700)));
vc.on('warn',e=>{});vc.on('log',e=>{if(plan.verbose)console.log('[log]',String(e).slice(0,200))});
vc.on('jsdomError',e=>console.log('[jsdomError]',String(e.message||e).slice(0,300)));
const t0=Date.now();
const html=fs.readFileSync(file,'utf8');
console.log('lido',html.length,(Date.now()-t0)+'ms');
const dom=new JSDOM(html,{runScripts:'dangerously',resources:'usable',url:'file://'+path.resolve(file),virtualConsole:vc,
 beforeParse(w){
  Object.defineProperty(w,'innerWidth',{value:W,configurable:true});Object.defineProperty(w,'innerHeight',{value:H,configurable:true});
  w.devicePixelRatio=plan.dpr||1;
  w.matchMedia=q=>({matches:/coarse/.test(q)?!!plan.coarse:false,media:q,addEventListener(){},removeEventListener(){},addListener(){},removeListener(){}});
  w.requestAnimationFrame=cb=>{rafQ.push(cb);return rafQ.length};w.cancelAnimationFrame=()=>{};
  const perf=w.performance; perf.now=()=>fakeNow;
  w.fetch=()=>Promise.reject(new Error('offline'));
  w.AudioContext=w.webkitAudioContext=undefined;
  w.HTMLMediaElement.prototype.play=function(){return Promise.resolve()};w.HTMLMediaElement.prototype.pause=function(){};
  w.HTMLImageElement.prototype.decode=function(){return new Promise((res,rej)=>{if(this.complete&&this.naturalWidth)return res();this.addEventListener('load',()=>res(),{once:true});this.addEventListener('error',()=>rej(new Error('img')),{once:true})})};
  w.scrollTo=()=>{};
  const NC=require('@napi-rs/canvas');{const P=NC.createCanvas(1,1).getContext('2d').constructor;const od=P.prototype.drawImage;let inD=false;P.prototype.drawImage=function(...a){if(inD)return od.apply(this,a);const own=Object.getOwnPropertyDescriptor(this,'drawImage');if(own&&own.value&&own.value!==P.prototype.drawImage){inD=true;try{return own.value.apply(this,a)}finally{inD=false}}return od.apply(this,a)};w.CanvasRenderingContext2D=P;}w.DOMMatrix=NC.DOMMatrix;w.ImageData=NC.ImageData;w.MessageChannel=MessageChannel;w.MessagePort=MessagePort;w.structuredClone=structuredClone;w.__harness=true;
 }});
const w=dom.window;
function sleep(ms){return new Promise(r=>setTimeout(r,ms))}
async function step(n,dtMs){for(let i=0;i<n;i++){fakeNow+=dtMs;const q=rafQ.splice(0);for(const cb of q){try{cb(fakeNow)}catch(e){console.log('raf err',e.message)}}await sleep(0)}}
function shot(name){const c=w.document.getElementById('game');if(!c)return console.log('sem canvas');const buf=c.toBuffer?c.toBuffer('image/png'):null;if(buf){fs.writeFileSync(path.join(outDir,name+'.png'),buf)}else{const d=c.toDataURL();fs.writeFileSync(path.join(outDir,name+'.png'),Buffer.from(d.split(',')[1],'base64'))}console.log('foto',name,c.width+'x'+c.height)}
(async()=>{
 fs.mkdirSync(outDir,{recursive:true});
 // espera o boot (o botão Começar habilitado)
 for(let i=0;i<600;i++){await sleep(500);fakeNow+=500;const b=w.document.getElementById('start');if(b&&!b.disabled&&w.__bootStarted){console.log('boot pronto',(Date.now()-t0)/1000+'s');break}const gl=w.document.getElementById('groundLoading')?.textContent||'';if(/Falha/.test(gl)){console.log('FALHA',gl);break}if(i%20==0)console.log('esperando boot',i,w.document.getElementById('groundLoading')?.textContent)}
 w.__save=(name,c)=>{fs.mkdirSync(path.dirname(path.join(outDir,name)),{recursive:true});fs.writeFileSync(path.join(outDir,name),c.toBuffer?c.toBuffer('image/png'):Buffer.from(c.toDataURL().split(',')[1],'base64'))};w.__saveBin=(name,u8)=>{fs.mkdirSync(path.dirname(path.join(outDir,name)),{recursive:true});fs.writeFileSync(path.join(outDir,name),Buffer.from(u8.buffer,u8.byteOffset,u8.byteLength))};w.__writeText=(name,t)=>fs.writeFileSync(path.join(outDir,name),t);w.__log=(...a)=>console.log(...a);
 if(plan.pre){await w.eval(fs.readFileSync(plan.pre,'utf8'))}
 if(plan.eval){try{console.log('eval',w.eval(plan.eval))}catch(e){console.log('eval err',e.message)}}
 w.document.getElementById('start').click();
 await step(plan.warmFrames||240,1000/60);
 console.log('warming?',w.eval('typeof WORLD_WARMING!=="undefined"&&WORLD_WARMING'));
 if(plan.post){try{await w.eval(fs.readFileSync(plan.post,'utf8'))}catch(e){console.log('post err',e.stack)}}
 for(const s of plan.shots||[{name:'inicio'}]){
  if(s.eval){try{console.log('eval',String(w.eval(s.eval)).slice(0,300))}catch(e){console.log('eval err',e.message)}}
  await step(s.frames||30,1000/60);shot(s.name);
 }
 process.exit(0);
})();
