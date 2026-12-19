(async()=>{
for(let cy=0;cy<MAP_CHUNKS_Y;cy++)for(let cx=0;cx<MAP_CHUNKS_X;cx++){if(expandedChunkAreaRatio(cx,cy)<=0||expandedWorldChunks.has(expandedChunkKey(cx,cy)))continue;addExpandedChunk(cx,cy)}
const size=GROUND_CHUNK,G=4,M=12,cw=(size+2*M)/G+2,cells=cw*cw;
const list=[];let t0=Date.now();
for(let y0=0;y0<WORLD_H;y0+=size)for(let x0=0;x0<WORLD_W;x0+=size){
 if(!riverChunkMightContainWater(Math.floor(x0/RIVER_CHUNK)*RIVER_CHUNK,Math.floor(y0/RIVER_CHUNK)*RIVER_CHUNK))continue;
 const R=await groundRiverField(x0,y0,size,G,M,cw,cells);if(!R)continue;
 const name='river_fields/'+x0+'_'+y0+'.f32';__saveBin(name,new Uint8Array(R.buffer));list.push([x0,y0]);
}
__log('campos do rio',list.length,(Date.now()-t0)+'ms','cw',cw);
__writeText('river_fields/list.json',JSON.stringify({cw,G,M,size,chunks:list}));
// blocos de referência pintados pela própria v508
const refs=[[1024,1024],[1536,1024],[0,0],[2560,1536],[1024,2048],[5120,3072],[3072,512]];
for(const [x,y] of refs){const cv=await buildGroundChunk(x,y);__save('ref/ground_'+x+'_'+y+'.png',cv)}
__log('referencias ok');
})()
