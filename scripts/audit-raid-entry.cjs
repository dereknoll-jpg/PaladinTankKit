// Recompute set totals from the small, pinned research snapshot. Not an optimizer.
const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const data=require('../research/raid-entry.json');
const catalog=fs.readFileSync(path.join(__dirname,'../PaladinTankKit/BisData.lua'),'utf8');
for(const [key,ids] of Object.entries(data.profiles)){
  const live=catalog.match(new RegExp(`key="${key}"[^}]*?defense=(\\d+),hit=([\\d.]+)[^}]*?ids=\\{([^}]+)\\}`));
  assert.ok(live,`Missing runtime ${key} profile`);
  assert.deepEqual(live[3].match(/\d+/g).map(Number),ids,'Runtime goals drifted from the audited plan');
  const result=total(ids);
  assert.equal(320+result.defense,Number(live[1]),'Displayed Defense must match actual item/set arithmetic');
  assert.ok(Math.abs(3+result.hitPercent-Number(live[2]))<1e-9,'Displayed hit must include Precision exactly once');
  assert.equal(new Set(ids).size,ids.length);
  const limits=new Set();
  for(const id of ids){const item=data.items.find(i=>i.id===id);
    if(item.limitCategory){assert.ok(!limits.has(item.limitCategory),'Unique-equipped category collision');limits.add(item.limitCategory)}
  }
}
function total(ids){
  const sum={};let deathbone=0;
  for(const id of ids){
    const item=data.items.find(i=>i.id===id);assert.ok(item,`Missing research item ${id}`);
    for(const [key,value] of Object.entries(item.stats))sum[key]=(sum[key]||0)+value;
    if(item.setId===124)deathbone++;
  }
  // Static, verified set breakpoint; don't average procs into permanent stats.
  if(deathbone>=2)sum['22']=(sum['22']||0)+3;
  return {armor:(sum['27']||0)+(sum['28']||0),stamina:sum['2']||0,
    intellect:sum['3']||0,strength:sum['0']||0,spellPower:sum['5']||0,
    defense:sum['22']||0,hitPercent:(sum['17']||0)/10,
    deathbone,expertisePercent:deathbone>=5?2:0};
}
const old=total(data.previous),budget=total(data.budget);
assert.equal(budget.defense+300+20,440);
assert.equal(budget.hitPercent,2.3);
assert.equal(budget.deathbone,5);
assert.equal(new Set(data.budget).size,16);
assert.ok(data.budget.every(id=>{const i=data.items.find(i=>i.id===id);return i.sources.length&&i.sources.every(s=>!s.crafted&&!s.soldBy)}));
const profiles=Object.fromEntries(Object.entries(data.profiles).map(([key,ids])=>[key,total(ids)]));
assert.ok(profiles.hit.defense>=120&&profiles.hit.hitPercent+3>=8,'Affordable plan must meet both boss targets');
assert.ok(profiles.allin.defense>=120&&profiles.allin.hitPercent+3>=8,'All-in plan must meet both boss targets');
assert.ok(data.profiles.hit.every(id=>data.items.find(i=>i.id===id).quality<4||id===19325),'Only the AV reputation epic is required by the affordable plan');
const report={revision:data.revision,previous:old,profiles,
  assumptions:{trainedDefense:300,anticipation:20,precision:3,enchants:false,buffs:false,procs:false},
  defenseTotal:300+20+budget.defense};
if(process.argv.includes('--write'))fs.writeFileSync(path.join(__dirname,'../research/raid-entry-totals.json'),JSON.stringify(report,null,2)+'\n');
if(require.main===module)console.log(JSON.stringify(report,null,2));
