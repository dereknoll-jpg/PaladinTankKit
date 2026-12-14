const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const data=require('../research/raid-entry.json'),runtime=require('./wardrobe-data.cjs')();
const slots=[1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18];
const types={1:1,2:2,3:3,15:4,5:5,9:6,10:7,6:8,7:9,8:10,11:11,12:11,13:12,14:12,16:13,17:13,18:14};
function total(ids,plan){const sum={},sets={};
 for(let n=0;n<ids.length;n++){const i=data.items.find(i=>i.id===ids[n]);assert(i,'Missing item '+ids[n]);
  assert.equal(i.phase,1);assert(i.required<=60);assert.equal(i.type,types[slots[n]],'Incorrect equipment slot');
  if([1,3,5,9,10,6,7,8].includes(i.type))assert.equal(i.armorType,4,'Body armor must be plate');
  if(n===14)assert(i.weaponType!==7&&i.handType!==4,'One-handed weapon required');
  if(n===15)assert.equal(i.weaponType,7,'Equipped shield required');
  for(const[k,v]of Object.entries(i.stats))sum[k]=(sum[k]||0)+v;if(i.setId)sets[i.setId]=(sets[i.setId]||0)+1;
 }
 if((sets[124]||0)>=2)sum[22]=(sum[22]||0)+3;
 if((sets[1673]||0)>=3)sum[31]=(sum[31]||0)+8;
 if((sets[1673]||0)>=6)sum[5]=(sum[5]||0)+23;
 const raw={...sum};let enchantDefense=0;
 if(plan)for(const[slot,key]of Object.entries(plan.slots)){
  const e=runtime.bisEnchants[key];assert(e,'Unknown enhancement');
  const record=data.enchants.find(x=>x.effectID===e.effectID&&x.type===types[slot]);assert(record,'Missing slot-valid enchant');
  assert.equal(record.phase,1);
  for(const[k,v]of Object.entries(record.stats))sum[k]=(sum[k]||0)+v;
  assert.equal(e.defense||0,record.stats[22]||0,'Displayed enchant Defense disagrees with effect');
  assert.equal(e.stamina||0,record.stats[2]||0);assert.equal(e.health||0,record.stats[29]||0);
  assert.equal(e.armor||0,(record.stats[27]||0)+(record.stats[28]||0));
  enchantDefense+=record.stats[22]||0;
 }
 const armor=(sum[27]||0)+(sum[28]||0);
 return {stamina:sum[2]||0,rawStamina:raw[2]||0,defense:sum[22]||0,rawDefense:raw[22]||0,
  enchantDefense,hitPercent:(sum[17]||0)/10,armor,spellPower:sum[5]||0,
  referenceHP:1381+15*(100+(sum[2]||0)-20)+(sum[29]||0),sets};
}
const profiles={};
for(const p of runtime.bisProfiles){
 assert.deepEqual(p.ids,data.profiles[p.key]);assert.equal(new Set(p.ids).size,p.ids.length);
 assert.equal(p.level,60);assert.equal(p.baseDefense,300);assert.equal(p.anticipation,5);assert.equal(p.precision,3);
 const plan=runtime.bisEnchantPlans[p.enchantPlan],r=total(p.ids,plan);profiles[p.key]=r;
 assert.equal(r.enchantDefense,plan.defense);
 assert.equal(p.defense,p.baseDefense+4*p.anticipation+r.defense);
 assert(Math.abs(p.hit-(p.precision+r.hitPercent))<1e-9);
 assert.equal(p.targetDefense,p.enemy*5+125);assert(p.defense>=p.targetDefense);
 assert(p.baseDefense+4*p.anticipation+r.rawDefense<p.targetDefense,'Required enchants must not be misrepresented as already present');
 const unique=new Set();for(const id of p.ids){const item=data.items.find(i=>i.id===id);if(item.limitCategory){assert(!unique.has(item.limitCategory));unique.add(item.limitCategory);}}
 if(p.key==='budget')assert(p.ids.every(id=>data.items.find(i=>i.id===id).sources.every(s=>!s.soldBy&&!s.crafted)));
 else assert(p.hit>=8);
 if(p.key==='hit'){
  assert(p.ids.includes(19325)&&p.ids.includes(19321));
  assert(p.ids.every(id=>data.items.find(i=>i.id===id).quality<4||[19321,19325].includes(id)));
 }
 const prior=total(data.published123[p.key],plan);
 assert(r.rawStamina>prior.rawStamina&&r.referenceHP>prior.referenceHP,'New outfits must improve permanent health');
}
assert.deepEqual(Object.values(profiles).map(r=>r.rawStamina),[196,199,237]);
const report={revision:data.revision,profiles,assumptions:{level:60,trainedDefense:300,anticipation:20,precision:3,
 enchants:true,buffs:false,procs:false,referenceCharacter:'Nonracial class baseline; not live player data'}};
if(process.argv.includes('--write'))fs.writeFileSync(path.join(__dirname,'../research/raid-entry-totals.json'),JSON.stringify(report,null,2)+'\n');
if(require.main===module)console.log('PASS: three cap-checked, slot-valid Forever wardrobes; enhancements, unique groups, AV and permanent health verified.');
module.exports={total,report};
