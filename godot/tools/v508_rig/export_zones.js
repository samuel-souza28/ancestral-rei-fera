(async()=>{
const W=RIVER_W,H=RIVER_H,t0=Date.now();
const c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d');
for(let y0=0;y0<H;y0+=256){const h=Math.min(256,H-y0);const im=g.createImageData(W,h),d=im.data;
 for(let y=0;y<h;y++)for(let x=0;x<W;x++){const z=riverZoneAt(x+.5,y0+y+.5);const i=(y*W+x)*4;d[i]=z;d[i+1]=z;d[i+2]=z;d[i+3]=255}
 g.putImageData(im,0,y0);await new Promise(r=>setTimeout(r,0))}
__save('river/zones.png',c);
const plain=a=>a.map(b=>{const o={};for(const k in b){const v=b[k];if(typeof v==='number'||typeof v==='boolean'||typeof v==='string')o[k]=v}return o});
__writeText('river/walk.json',JSON.stringify({BRIDGES:plain(BRIDGES),LOGS:plain(LOGS),BRIDGE_AX,BRIDGE_AY,LAGOON_POLY,RIVER_WALK_FACTOR,PLAYER_FOOT_W,PLAYER_FOOT_H}));
__log('zonas',(Date.now()-t0)+'ms');
})()
