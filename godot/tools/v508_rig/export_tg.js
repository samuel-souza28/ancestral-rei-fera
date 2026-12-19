(async()=>{
if(!TG_LIST)tgBuild();
const b=tgBase();b.forEach((c,i)=>__save('tallgrass/v'+i+'.png',c));
__writeText('tallgrass/list.json',JSON.stringify({W:TG_W,H:TG_H,PAD:TG_PAD,MAXB:TG_MAXB,PUSH_R:TG_PUSH_R,windSpeed:typeof windSpeed!=='undefined'?windSpeed:null,windDirection:typeof windDirection!=='undefined'?windDirection:null,tufts:TG_LIST.map(t=>[t.x,t.y,t.v,Math.round(t.ph*10000)/10000]),patches:window.__tallGrass.patches}));
__log('capim',TG_LIST.length,'vento',windSpeed,windDirection);
})()
