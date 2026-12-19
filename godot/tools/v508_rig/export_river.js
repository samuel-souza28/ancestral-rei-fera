(async()=>{
const meta=[];const t0=Date.now();
for(let cy=0;cy<RIVER_H;cy+=RIVER_CHUNK)for(let cx=0;cx<RIVER_W;cx+=RIVER_CHUNK){
 if(!riverChunkMightContainWater(cx,cy))continue;
 const k=await riverBuildChunk(cx,cy);const m={x:k.x,y:k.y,w:k.w,h:k.h,frames:k.frames.length,bank:!!k.bank,foam:k.foam?{x:k.foam.x,y:k.foam.y,w:k.foam.w,h:k.foam.h,n:k.foam.frames.length}:null};
 k.frames.forEach((c,i)=>__save('river/'+cx+'_'+cy+'_w'+i+'.png',c));
 if(k.bank)__save('river/'+cx+'_'+cy+'_bank.png',k.bank);
 if(k.foam)k.foam.frames.forEach((c,i)=>__save('river/'+cx+'_'+cy+'_f'+i+'.png',c));
 meta.push(m);
}
__writeText('river/meta.json',JSON.stringify({chunk:RIVER_CHUNK,waterFps:waterFrameRate(),foamK:RIVER_FOAM_K,chunks:meta}));
__log('rio',meta.length,(Date.now()-t0)+'ms');
})()
