(async()=>{
const safe=o=>JSON.stringify(o,(k,v)=>{if(v&&typeof v==='object'&&(v.tagName||v.getContext||v instanceof Image))return '<'+(v.tagName||'img')+(v.width?(' '+v.width+'x'+v.height):'')+'>';if(k==='_sceneItem'||k==='_fallItems')return '[..]';return v}).slice(0,900);
__log('TREE',safe(treeItems[0]));__log('PLANT',safe(groundPlants[0]));__log('PLANT2',safe(groundPlants[500]));
__log('MAP_CHUNKS',MAP_CHUNKS_X,MAP_CHUNKS_Y,'exp',expandedWorldChunks.size,'rocks',groundRocks.length);
for(const n of ['bushes','fruitTrees','BUSHES','FRUIT_TREES','treeNests','hiveItems','sceneQueue','waterLife','flyers','insects','rabbits','squirrels','wolves']){try{const v=eval(n);__log(n,Array.isArray(v)?v.length:typeof v)}catch(e){}}
})()
