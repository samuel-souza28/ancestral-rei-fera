(async()=>{
const T0=performance.now?Date.now():0;
let n=0;const t0=Date.now();
for(let cy=0;cy<MAP_CHUNKS_Y;cy++)for(let cx=0;cx<MAP_CHUNKS_X;cx++){if(expandedChunkAreaRatio(cx,cy)<=0||expandedWorldChunks.has(expandedChunkKey(cx,cy)))continue;addExpandedChunk(cx,cy);n++}
__log('chunks expandidos',n,(Date.now()-t0)+'ms','arvores',treeItems.length,'plantas',groundPlants.length);
const r=(v,d=2)=>Math.round(v*10**d)/10**d;
const trees=treeItems.map(t=>({x:r(t.x),y:r(t.y),v:t.v,w:r(t.w),h:r(t.h),s:r(t.scale,3),tier:t.sizeTier,lp:r(t.leafPhase||0,3),lwr:r(t.leafWindRate||0,3),lwp:r(t.leafWindPhase||0,3),cut:t.baseCut,poly:(t.poly||[]).map(p=>[r(p.x,1),r(p.y,1)])}));
const plants=groundPlants.map(p=>[r(p.x,1),r(p.y,1),p.type,p.cover?1:0,r(p.scale,3),r(p.phase,3),r(p.motionRate,3),p.flipX?1:0,p.family||0]);
const assets={};for(const k in ASSETS)assets[k]=ASSETS[k];
const out={MAP_W,MAP_H,BASE_MAP_W,BASE_MAP_H,WORLD_W,WORLD_H,CHUNK_SIZE,trees,plantsFields:['x','y','type','cover','scale','phase','motionRate','flipX','family'],plants,assets,
 bushes:BUSHES.map(b=>{const o={};for(const k in b){const v=b[k];if(typeof v==='number'||typeof v==='boolean'||typeof v==='string')o[k]=v}return o}),
 fruitTrees:FRUIT_TREES.map(b=>{const o={};for(const k in b){const v=b[k];if(typeof v==='number'||typeof v==='boolean'||typeof v==='string')o[k]=v}return o}),
 giant:{x:GIANT.x,y:GIANT.y,w:GIANT.w,h:GIANT.h,cx:GIANT.cx,soilRx:GIANT.soilRx,soilRy:GIANT.soilRy,clearRx:GIANT.clearRx,clearRy:GIANT.clearRy},
 hill:{ox:HILL.ox,oy:HILL.oy,w:HILL.w,h:HILL.h,pieces:HILL.pieces.length}};
__writeText('world.json',JSON.stringify(out));
__log('world.json ok',trees.length,plants.length);
// tempo de pintar um bloco de chão
const tt=Date.now();const cv=await buildGroundChunk(1024,1024);__log('bloco chao ms',Date.now()-tt);__save('ground_1024_1024.png',cv);
})()
