// Only factual selected records are retained; the full public download stays ignored.
const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..'),runtime=require('./wardrobe-data.cjs')();
const file=path.join(root,'research/raid-entry.json'),old=JSON.parse(fs.readFileSync(file,'utf8'));
const db=require('../research/gear-source/db.json');
const profiles=Object.fromEntries(runtime.bisProfiles.map(p=>[p.key,p.ids]));
const ids=new Set([...old.items.map(i=>i.id),...Object.values(profiles).flat()]);
const data={...old,checked:'2026-12-14',revision:'b052038be26ce017ad0dc92828b91f8b2965dd53',
 scope:'Forever 1.60.1; December 14 reviewed outfits. Cap totals include listed enhancements and talents. Not live character data.',
 published123:old.published123||old.profiles,profiles,budget:profiles.budget,
 items:[...ids].sort((a,b)=>a-b).map(id=>{const i=db.items.find(i=>i.id===id);if(!i)throw Error('Missing '+id);
  return {id,name:i.name,type:i.type,armorType:i.armorType,weaponType:i.weaponType,handType:i.handType,phase:i.phase,
   quality:i.quality,required:i.reqLvl||0,setId:i.setId,limitCategory:i.limitCategory,sources:i.sources||[],stats:i.scalingOptions?.[0]?.stats||{}};}),
 enchants:[],
};
const seen=new Set();
const types={1:1,2:2,3:3,15:4,5:5,9:6,10:7,7:9,8:10,16:13,17:13};
for(const plan of Object.values(runtime.bisEnchantPlans))for(const[slot,key]of Object.entries(plan.slots)){
 const e=runtime.bisEnchants[key],type=types[slot],id=e.effectID+':'+type;if(seen.has(id))continue;seen.add(id);
 const record=db.enchants.find(x=>x.effectId===e.effectID&&(x.type===type||x.extraTypes?.includes(type)));
 if(!record)throw Error('Missing enchant '+key+' for '+slot);
 data.enchants.push({effectID:record.effectId,type,phase:record.phase,stats:Object.fromEntries(record.stats.map((v,k)=>[k,v]).filter(x=>x[1]))});
}
fs.writeFileSync(file,JSON.stringify(data,null,2)+'\n');
console.log('Updated pinned wardrobe snapshot: '+data.items.length+' items / '+data.enchants.length+' enhancement/slot records.');
