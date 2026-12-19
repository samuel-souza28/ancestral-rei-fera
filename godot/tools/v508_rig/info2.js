(async()=>{
const bb=a=>{let x0=1e9,y0=1e9,x1=-1e9,y1=-1e9;for(const t of a){x0=Math.min(x0,t.x);y0=Math.min(y0,t.y);x1=Math.max(x1,t.x);y1=Math.max(y1,t.y)}return[x0|0,y0|0,x1|0,y1|0]};
const o={trees:bb(treeItems),plants:bb(groundPlants),treeVariants:treeItems.map(t=>t.v).join(','),
 expanded:typeof isExpandedWorldPoint==='function'?[isExpandedWorldPoint(1000,1000),isExpandedWorldPoint(5000,1000),isExpandedWorldPoint(8000,1000),isExpandedWorldPoint(20000,1000)]:null,
 hills:typeof HILLS!=='undefined'?HILLS.length:'?',
 riverY:[0,1000,2000,3000,4000,6000,7800].map(x=>typeof riverCenterYAtX==='function'?Math.round(riverCenterYAtX(x)):null),
 giant:typeof GIANT!=='undefined'?JSON.stringify(GIANT).slice(0,200):'?',
};
__log(JSON.stringify(o));
const names=Object.getOwnPropertyNames(window).length;__log('globals',names);
})()
