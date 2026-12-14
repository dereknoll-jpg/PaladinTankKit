// Extract factual Forever spell parameters. No simulator implementation is copied.
// Input is the pinned public spell export and database named in GEAR_SCORING_SOURCES.md.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),source=path.join(root,'research/gear-source');
const raw=fs.readFileSync(path.join(source,'spells_auto_gen.go'),'utf8');
const db=JSON.parse(fs.readFileSync(path.join(source,'db.json'),'utf8'));
const num=(s,k,f=0)=>Number(s.match(new RegExp('\\b'+k+': (-?[\\d.eE+]+)'))?.[1]??f);
const rows={};
for(const m of raw.matchAll(/^\t\{ID: (\d+), Name: "([^"]*)"([\s\S]*?)(?=^\t\{ID:|^}\s*$)/gm)){
 const header=m[0].split('\n')[0];
 rows[m[1]]={id:+m[1],name:m[2],level:num(header,'SpellLevel'),duration:num(header,'DurationMs')/1000,
  cd:Math.max(num(header,'CooldownMs'),num(header,'CategoryCooldownMs'))/1000,
  gcd:num(header,'GCDMs')/1000,school:num(header,'School',1),charges:num(header,'ProcCharges'),
  cost:num(m[0].match(/Powers: \[\]Power\{([^\n]*)/)?.[1]||'','Cost'),
  costPct:num(m[0].match(/Powers: \[\]Power\{([^\n]*)/)?.[1]||'','CostPct'),
  refs:(header.match(/RefIDs: \[\]int32\{([^}]+)/)?.[1]||'').match(/\d+/g)?.map(Number)||[],
  effects:[...m[0].matchAll(/^\t\t\t\{ID:.*$/gm)].map(e=>({
   type:e[0].match(/Type: dbcenums\.(\w+)/)?.[1]||'',aura:e[0].match(/Aura: dbcenums\.(\w+)/)?.[1]||'',
   base:num(e[0],'BasePoints'),ppl:num(e[0],'PPL'),level:num(e[0],'BaseLevel'),max:num(e[0],'MaxLevel'),
   sp:num(e[0],'SPCoef'),period:num(e[0],'PeriodMs')/1000,trigger:num(e[0],'TriggerID'),
   misc:num(e[0],'Misc'),target:Number(e[0].match(/Target: \[2\]dbcenums\.ImplicitTarget\{(\d+)/)?.[1]||0),targets:num(e[0],'ChainTargets',1),chain:num(e[0],'ChainAmp',1)}))};
}
const groups={strike:[679,678,1866,680,2495,5569,10332,10333],ground:[26573,20116,20922,20923,20924],
 shield:[20925,20927,20928,1239570],fury:[1311649,1311656,20163,20419,20421,20422,20423],
 righteous:[20154,21084,20287,20288,20289,20290,20291,20292,20293],judgement:[20271],
 shock:[1311606,20473,20929,20930],exorcism:[879,5614,5615,10312,10313,10314],
 wrath:[24275,24274,24239],aura:[7294,10298,10299,10300,10301],swift:[1310994]};
const needed=new Set();function include(id){if(needed.has(id)||!rows[id])return;needed.add(id);for(const ref of rows[id].refs)include(ref);for(const e of rows[id].effects)if(e.trigger)include(e.trigger)}
Object.values(groups).flat().forEach(include);
const statMap={0:'strength',1:'agility',2:'stamina',3:'intellect',4:'spirit'};
function payload(s){
 if(!s)return;
 const result={stats:{}};let recognized=false;
 for(const e of s.effects){
  if(e.type==='E_SCHOOL_DAMAGE'){if(result.damage)return;Object.assign(result,{damage:e.base,coefficient:e.sp,school:s.school,targets:e.targets,chain:e.chain});recognized=true;}
  else if(e.type==='E_ADD_EXTRA_ATTACKS'){result.extra=e.base;recognized=true;}
  else if(e.aura==='A_PERIODIC_DAMAGE'){Object.assign(result,{damage:e.base*s.duration/e.period,coefficient:e.sp*s.duration/e.period,school:s.school,dot:s.duration});recognized=true;}
  else if(e.aura==='A_MOD_STAT'&&statMap[e.misc]){result.stats[statMap[e.misc]]=e.base;recognized=true;}
  else if(e.aura==='A_MOD_ATTACK_POWER'){result.stats.ap=e.base;recognized=true;}
  else if(e.aura==='A_MOD_RANGED_ATTACK_POWER'||e.aura==='A_MOD_LANGUAGE'){}
  else if(e.aura==='A_MOD_DAMAGE_DONE'&&e.misc===126){result.stats.sp=e.base;recognized=true;}
  else if(e.aura==='A_MOD_INCREASE_HEALTH'){result.stats.health=e.base;recognized=true;}
  else if(e.aura==='A_MOD_INCREASE_HEALTH_2'){result.stats.health=e.base;recognized=true;}
  else if(e.aura==='A_MOD_BLOCK_PERCENT'){result.stats.block=e.base;recognized=true;}
  else if(e.aura==='A_MOD_SHIELD_BLOCKVALUE'){result.stats.blockValue=e.base;recognized=true;}
  else if(e.aura==='A_MOD_DODGE_PERCENT'){result.stats.dodge=e.base;recognized=true;}
  else if(e.aura==='A_MOD_PARRY_PERCENT'){result.stats.parry=e.base;recognized=true;}
  else if(e.aura==='A_MOD_RESISTANCE'&&e.misc===1){result.stats.armor=e.base;recognized=true;}
  else if(e.aura==='A_MOD_DAMAGE_TAKEN'&&e.base<0){result.flatReduction=-e.base;recognized=true;}
  else if(e.aura==='A_SCHOOL_ABSORB'){result.absorb=e.base;recognized=true;}
  else if(e.type==='E_ENERGIZE'&&e.misc===0){result.mana=e.base;recognized=true;}
  else return;
  if((Object.keys(result.stats).length||result.flatReduction||result.absorb||result.mana)&&e.target!==1&&e.target!==0)return;
 }
 return recognized?result:undefined;
}
const effects={},setItems={},itemNames={};let supported=0,unrated=0;
for(const item of db.items){
 if(item.phase!==1||item.reqLvl>60||(item.classAllowlist&&!item.classAllowlist.includes(2)))continue;
 if(item.setId)setItems[item.id]=item.setId;
 if(!item.itemEffects?.length)continue;
 const list=[];
 for(const e of item.itemEffects){
  const s=rows[e.buffId],p=payload(s),rate=item.procRate;
  const conditional=item.mobTypes?.length||item.creatureFamilies?.length||item.areaTypes?.length;
  let entry;
  if(p&&!conditional&&e.onUse&&e.onUse.cooldownMs>0){entry={...p,use:e.onUse.cooldownMs/1000,
    duration:(e.effectDurationMs||s.duration*1000)/1000,category:e.onUse.categoryId||0,shared:(e.onUse.categoryCooldownMs||0)/1000};}
  else if(p&&item.type===13&&item.weaponType!==7&&item.handType!==3&&!conditional&&rate&&rate.status>=2){entry={...p,trigger:'weapon',
    ppm:rate.kind===1?rate.rate:undefined,chance:rate.kind===2?rate.rate/100:undefined,
    icd:(e.proc?.icdMs||0)/1000,duration:Math.max(0,(e.effectDurationMs||0)/1000),evidence:rate.status};}
  if(e.maxCumulativeStacks>1)entry=undefined;
  if(entry){entry.aura=e.buffId;if(entry.extra&&item.type===13)entry.queued=true;list.push(entry);}else list.push({unknown:true,aura:e.buffId});
 }
 effects[item.id]=list;itemNames[item.id]=item.name;
}
// Current tooltip/trigger exceptions checked individually, never inferred from a conditional maximum.
effects[11815]=[{extra:1,trigger:'weapon',chance:.01,icd:2,aura:15601}];
effects[12632]=[{damage:3,school:8,trigger:'weapon',chance:1,aura:16614}];
effects[11669]=[{damage:3,school:64,trigger:'taken',chance:1,aura:15438}];
effects[20512]=[{mana:340,use:300,aura:24865}]; // Neutral-area value; no conditional doubling.
effects[13966]=[{stats:{health:620},use:300,duration:15,category:2554,shared:15,aura:1287842}];
effects[274608]=[{damage:40,school:1,leech:1,trigger:'taken',chance:.10,icd:3,aura:1295065}];
// Librams whose effects alter the tank rotation, rather than character-sheet stats.
effects[249442]=[{sealCost:-.05}];effects[272435]=[{judgementDamage:.04}];
effects[279247]=[{shieldValue:.30}];effects[279248]=[{shockCrit:6}];
for(const list of Object.values(effects))for(const e of list)e.unknown?unrated++:supported++;
function lua(v){if(v===null||v===undefined)return 'nil';if(typeof v==='string')return JSON.stringify(v);if(typeof v==='number')return Number(v.toFixed(8))+'';if(typeof v==='boolean')return v?'true':'false';return '{'+Object.entries(v).filter(([,v])=>v!==undefined).map(([k,v])=>'['+(Array.isArray(v)?+k+1:/^\d+$/.test(k)?+k:JSON.stringify(k))+']='+lua(v)).join(',')+'}';}
// Arrays use Lua's 1-based indexing; object keys remain exact spell/item IDs.
function emit(v){if(Array.isArray(v))return '{'+v.map(emit).join(',')+'}';if(v&&typeof v==='object')return '{'+Object.entries(v).filter(([,v])=>v!==undefined).map(([k,v])=>'['+(/^\d+$/.test(k)?k:JSON.stringify(k))+']='+emit(v)).join(',')+'}';return lua(v);}
const spells={};for(const id of needed){const {name,...s}=rows[id];spells[id]=s;}
const talents={};for(const tree of JSON.parse(fs.readFileSync(path.join(source,'paladin.json'),'utf8'))){
 for(const t of tree.talents)talents[t.fancyName.toLowerCase()]={id:t.spellId,max:t.maxPoints};}
assert.equal(rows[16921].effects[0].base,125);assert.equal(rows[10333].cd,10);assert.equal(rows[1239570].charges,4);
fs.writeFileSync(path.join(root,'PaladinTankKit/GearReference.lua'),
 '-- Generated factual parameters for Forever 1.60.1. See GEAR_SCORING_SOURCES.md.\nlocal _,P=...\nP.gearTalentReference='+emit(talents)+'\nP.gearSpellGroups='+emit(groups)+'\nP.gearSpellReference='+emit(spells)+'\nP.gearEffectReference='+emit(effects)+'\nP.gearSetItems='+emit(setItems)+'\n');
fs.writeFileSync(path.join(root,'research/gear-reference-coverage.json'),JSON.stringify({revision:'b052038be26ce017ad0dc92828b91f8b2965dd53',spells:needed.size,itemRecords:Object.keys(effects).length,supportedEffects:supported,unratedEffects:unrated,scope:'Conservative structural extraction plus documented exceptions. Support is not a claim of universal log validation.'},null,2)+'\n');
const locations={1:'INVTYPE_HEAD',2:'INVTYPE_NECK',3:'INVTYPE_SHOULDER',4:'INVTYPE_CLOAK',5:'INVTYPE_CHEST',6:'INVTYPE_WRIST',7:'INVTYPE_HAND',8:'INVTYPE_WAIST',9:'INVTYPE_LEGS',10:'INVTYPE_FEET',11:'INVTYPE_FINGER',12:'INVTYPE_TRINKET',13:'INVTYPE_WEAPON',14:'INVTYPE_RELIC'};
const statKeys={0:'strength',1:'agility',2:'stamina',3:'intellect',5:'sp',9:'holy',13:'spirit',14:'ap',22:'defense',24:'blockValue',27:'armor',28:'armor',29:'health',30:'mana',31:'mp5'};
const sample=[],counts={};
for(const i of db.items){
 if(i.phase!==1||i.reqLvl>60||!locations[i.type]||(i.classAllowlist&&!i.classAllowlist.includes(2)))continue;
 if(i.type===13&&(![1,4,9,7].includes(i.weaponType)||i.handType===4))continue;
 if(i.type===14&&i.rangedWeaponType!==7)continue;
 if(i.armorType&&i.type!==4&&![3,4].includes(i.armorType)&&i.type!==14)continue;
 if((counts[i.type]||0)>=12&&!effects[i.id]?.some(e=>!e.unknown))continue;
 const data=i.scalingOptions?.['0'];if(!data)continue;
 const stats={};for(const [id,key] of Object.entries(statKeys))if(data.stats?.[id])stats[key]=(stats[key]||0)+data.stats[id];
 if(i.type===13&&i.weaponType!==7)stats.dps=(data.weaponDamageMin+data.weaponDamageMax)/(2*i.weaponSpeed);
 sample.push({id:i.id,name:i.name,stats,equipLoc:i.weaponType===7?'INVTYPE_SHIELD':locations[i.type],speed:i.weaponSpeed,required:i.reqLvl||0,
  classID:i.type===13&&i.weaponType!==7?2:4,subclass:i.type===13?({1:0,4:4,9:7,7:6})[i.weaponType]:i.armorType||0});
 counts[i.type]=(counts[i.type]||0)+1;
}
fs.mkdirSync(path.join(root,'tests/fixtures'),{recursive:true});
fs.writeFileSync(path.join(root,'tests/fixtures/gear-items.lua'),'-- Factual item fields from the pinned Forever export. Secondary ratings intentionally omitted.\nGEAR_REAL_ITEMS='+emit(sample)+'\n');
console.log({spells:needed.size,supported,unrated});
