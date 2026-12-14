// Audit, not a build-time or runtime source of guessed proc values.
// Input: pinned public Forever database, downloaded separately for research.
const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const crypto=require('node:crypto');
const input=process.argv[2]||'research/gear-source/db.json';
const raw=fs.readFileSync(input);
const data=JSON.parse(raw.toString('utf8'));
const root=path.resolve(__dirname,'..');
const eligible=data.items.filter(i=>i.phase===1&&(!i.reqLvl||i.reqLvl<=60)
  &&(!i.classAllowlist||i.classAllowlist.includes(2))&&i.type>=1&&i.type<=14);
// This class filter is intentionally broader than Paladin wearability. Daggers,
// ranged weapons and inappropriate armor must not be presented as recommendations.
const source=i=>i.sources?.some(s=>s.quest)?'quest':i.sources?.some(s=>s.crafted)?'crafted':
  i.sources?.some(s=>s.drop)?'drop':i.sources?.some(s=>s.soldBy)?'vendor':'unknown';
const effectItems=eligible.filter(i=>i.itemEffects?.length);
const tally=fn=>effectItems.reduce((a,i)=>(a[fn(i)]=(a[fn(i)]||0)+1,a),{});
const counts={phase1Records:eligible.length,effectItems:effectItems.length,
  withTopLevelRate:effectItems.filter(i=>i.procRate).length,
  onUse:effectItems.filter(i=>i.itemEffects.some(e=>e.onUse)).length,
  statBuffMetadata:effectItems.filter(i=>i.itemEffects.some(e=>e.scalingOptions?.['0']?.stats)).length,
  sourceGroups:tally(source)};
const csv=v=>'"'+String(v??'').replaceAll('"','""')+'"';
const rows=[['ID','Item','Source group','Minimum level','Type','Armor type','Effect spell IDs','On-use','Rate kind','Rate','Uninterpreted evidence status','Review'].map(csv).join(',')];
for(const i of effectItems){
 rows.push([i.id,i.name,source(i),i.reqLvl||'',i.type,i.armorType||'',i.itemEffects.map(e=>e.buffId).join(' / '),
   i.itemEffects.some(e=>e.onUse),i.procRate?.kind||'',i.procRate?.rate??'',i.procRate?.status||'',
   'Needs effect/trigger/conditional validation; not an equip recommendation'].map(csv).join(','));
}
assert.equal(rows.length-1,effectItems.length);
fs.writeFileSync(path.join(root,'research/gear-effect-inventory.csv'),rows.join('\n')+'\n');
fs.writeFileSync(path.join(root,'research/gear-effect-coverage.json'),JSON.stringify({checked:'2026-12-14',
 revision:'b052038be26ce017ad0dc92828b91f8b2965dd53',source:'https://github.com/wowsims/forever',
 inputSHA256:crypto.createHash('sha256').update(raw).digest('hex'),
 scope:'Phase 1, required level <=60 where provided, item types 1-14, no explicit non-Paladin class restriction. Includes raid sources and unusable weapon/armor types. Not a wearable, pre-raid or ranked loot list.',counts},null,2)+'\n');
console.log(JSON.stringify(counts,null,2));
