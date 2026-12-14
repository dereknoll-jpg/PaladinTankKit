// Research workbench only. Does not modify addon data or release files.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const root=path.resolve(__dirname,'..'),db=require('./gear-source/db.json');
const byId=new Map(db.items.map(x=>[x.id,x]));
const snapshot=require('./raid-entry.json'),old=snapshot.published123||snapshot.profiles;
const slotIds=[1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18];
const names=['Head','Neck','Shoulders','Back','Chest','Wrists','Hands','Waist','Legs','Feet','Ring 1','Ring 2','Trinket 1','Trinket 2','Weapon','Shield','Libram'];
const pools={
 budget:[[11746,12952,276071,22411],[275736],[13955,18384,18493,16729],[18495,15421],
 [14624,18503,18312],[18351,13951,18754],[14622,14525],[14620,13142],[14623,22328],
 [14621,13381,14537],[18315,11669,13373,17713,22433],[18315,11669,13373,17713,22433],
 [11810,11815,13966],[20512,11815,13966],[18048,18396,12794],[12602,18485]],
};
pools.hit=pools.budget.map(x=>[...x]);
pools.hit[3].push(272415,272411);pools.hit[10].push(272409,19325);pools.hit[11].push(272409,19325);
pools.hit[12].push(272440,272437);pools.hit[15].push(19321);pools.hit.push([272435]);
pools.allin=pools.hit.map(x=>[...x]);
for(const [slot,ids] of [[0,[250599,226989]],[1,[19426]],[2,[14552,226987]],[4,[226992]],
 [5,[250583,226985]],[6,[226990]],[7,[226986]],[8,[226988]],[9,[226991]],[14,[22383,871]]])pools.allin[slot].push(...ids);
for(const [slot,ids]of [[0,[12620,250597]],[4,[12618,250595]],[6,[250553,279264,273917]],
 [7,[250573]],[8,[250596,273916]],[2,[273918]],[9,[273919]]])pools.allin[slot].push(...ids);
// One enhancement per eligible slot. No oils, raid buffs, world buffs or consumables.
const enchantSets={
 budget:[[0,1503],[1,925],[3,1889],[4,8490],[5,8214],[6,8490],[8,8490],[9,8490],[15,1886]],
 raid:[[0,1503],[1,925],[3,1889],[4,8719],[5,8214],[6,8719],[8,8719],[9,8719],[15,1886]],
};
function enchant(slot,id){const item=byId.get(slot);return db.enchants.find(e=>e.effectId===id&&e.type===item.type)||db.enchants.find(e=>e.effectId===id&&(e.extraTypes||[]).includes(item.type));}
function stats(ids,kind){const s={},sets={};for(const id of ids){const i=byId.get(id);assert(i,'Missing '+id);for(const [k,v]of Object.entries(i.scalingOptions?.[0]?.stats||{}))s[k]=(s[k]||0)+v;if(i.setId)sets[i.setId]=(sets[i.setId]||0)+1;}
 for(const [slot,id]of enchantSets[kind]){const e=enchant(ids[slot],id);assert(e&&e.phase===1,'Invalid enchant');e.stats.forEach((v,k)=>{s[k]=(s[k]||0)+v;});}
 if((sets[124]||0)>=2)s[22]=(s[22]||0)+3;
 if((sets[1673]||0)>=3)s[31]=(s[31]||0)+8;
 if((sets[1673]||0)>=6)s[5]=(s[5]||0)+23;
 return {s,sets};}
function summary(ids,kind,enemy=63){const {s,sets}=stats(ids,kind),sta=100+(s[2]||0),hp=1381+15*(sta-20)+(s[29]||0),armor=1.1*((s[27]||0)+(s[28]||0))+2*(65+(s[1]||0)),dr=Math.min(.75,armor/(armor+400+85*enemy));
 return {staminaGear:(s[2]||0)-(kind==='budget'?29:49),staminaEnhancements:kind==='budget'?29:49,hp,armor,ehp:hp/(1-dr),magicEHP:hp,defense:320+(s[22]||0),hit:3+(s[17]||0)/10,sp:s[5]||0,sets};}
function valid(ids,key){if(new Set(ids).size!==ids.length)return false;const limits=new Set();let artisan=0;for(const id of ids){const i=byId.get(id);if([273916,273917,273918,273919].includes(id))artisan++;if(i.limitCategory){if(limits.has(i.limitCategory))return false;limits.add(i.limitCategory);}}if(artisan>1)return false;const a=summary(ids,key==='budget'?'budget':'raid',key==='budget'?62:63);return a.defense>=(key==='budget'?435:440)&&a.hit>=(key==='budget'?5:8);}
function emit(v){if(v===undefined||v===null)return 'nil';if(Array.isArray(v))return '{'+v.map(emit).join(',')+'}';if(typeof v==='object')return '{'+Object.entries(v).map(([k,v])=>'['+(/^-?\d+$/.test(k)?k:JSON.stringify(k))+']='+emit(v)).join(',')+'}';return JSON.stringify(v);}
const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(s){if(lauxlib.luaL_loadstring(L,to_luastring(s))!==lua.LUA_OK||lua.lua_pcall(L,0,0,0)!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
run(fs.readFileSync(path.join(root,'tests/wow-mock.lua'),'utf8'));
for(const file of ['Util.lua','GearReference.lua','GearSets.lua','GearCharacter.lua','GearRotation.lua','GearEffects.lua']){
 if(!fs.existsSync(path.join(root,'PaladinTankKit',file)))continue;
 run(`assert(load(${JSON.stringify(fs.readFileSync(path.join(root,'PaladinTankKit',file),'utf8'))}))('PaladinTankKit',TEST_NS)`);
}
run(`local p=TEST_NS
function p:Number(v)return type(v)=='number' and v==v end
function p:Call(fn,...)if type(fn)~='function' then return end local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end end
function p:Field(t,k)return type(t)=='table' and t[k] end
function p:SpellInfo(id)return {name=tostring(id)} end
function p:IsKnownSpell(id)return KNOWN[id]==true end
p.db={gearSetGuard=true,gearEnemyOffset=3}
for _,id in ipairs({10333,20924,20423,20271,1239570,10314,24239,10301,1310994})do KNOWN[id]=true end
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+400+85*level)end}
function ReviewEvaluate(ids,stats,sets,enemy,targets,speed,weaponDPS,shieldBV,duration,enchants)
 local p=TEST_NS;local function v(k)return stats[k] or 0 end
 local str,agi,sta,int,spirit=105+v(0),65+v(1),100+v(2),70+v(3),75+v(13)
 local def=320+v(22);local defenseChance=(def-300)*.04
 local c={level=60,hp=1381+15*(sta-20)+v(29),armor=(v(27)+v(28))*1.1+2*agi,mana=1512+15*(int-20)+v(30),
 strength=str,agility=agi,stamina=sta,intellect=int,spirit=spirit,hpPerStamina=15,defense=def,
 dodge=.7+agi*.0506+defenseChance+v(25)/12,parry=10+defenseChance+v(26)/15,block=5+defenseChance+v(23)/5,
 blockValue=(shieldBV+str/20+v(24))*1.3,crit=.7+agi*.0506+v(18)/14,spellCrit=3.5+int*.0167+v(18)/14,haste=v(19)/10,
 regen=0,castingRegen=v(31)/5,spiritRegen=0,spiritCasting=0,spiritShare=0,speed=speed,weaponDPS=weaponDPS+2*str/14,
 attackPower=2*str,spellPower=v(5)+v(9),baseMana=1512,meleeHit=3+v(17)/10,spellHit=3+v(17)/10,
 expertise=v(21)/10+((sets[124] or 0)>=5 and 2 or 0),hasShield=true,strengthMultiplier=1,intellectMultiplier=1,
 armorMultiplier=1.1,blockMultiplier=1.3,shieldTalent=2,reverence=0,sealMultiplier=1,primaryMultiplier=1,damageMultiplier=1,
 resistance=(v(32)+v(33)+v(34)+v(35)+v(36))/5+((sets[124] or 0)>=4 and 5 or 0)+((sets[1673] or 0)>=2 and 8 or 0),
 dodgePerAgility=.0506,critPerAgility=.0506,critPerIntellect=.0167,holyThreatMultiplier=1.9,
 talents={redoubt=5,precision=3,['sacred duty']=2,["templar's bulwark"]=1,['shield specialization']=2,toughness=5,
 ['swift judgement']=1,['improved righteous fury']=3,anticipation=5,['holy shield']=1,reckoning=5,['iron creed']=3,shieldsworn=1,
 deflection=5,benediction=5,['improved judgement']=2,['pursuit of justice']=2}}
 c.spiritRegen=p:SpiritManaRate(spirit);c.regen=c.spiritRegen+c.castingRegen
 p:GearLearnedRotation(c)
 local effects={};local unknown=0
 for _,id in ipairs(ids)do for _,e in ipairs(p.gearEffectReference[id] or {})do if e.unknown then unknown=unknown+1 else effects[#effects+1]=e end end end
 for id,count in pairs(sets)do local set=p.gearSetDefinitions[id];if set then for threshold,list in pairs(set.effects)do if count>=threshold then for _,e in ipairs(list)do if e.unknown then unknown=unknown+1 else effects[#effects+1]=e end end end end end end
 for _,e in ipairs(enchants)do effects[#effects+1]=e end
 p.db.gearEnemyOffset=enemy-60
 local m=assert(p:GearMetrics(c,c,{targets=targets,hit=1800/c.hp,duration=duration,level=60},60,effects))
 REVIEW={m.threat*1.8,m.damage,m.survival,m.critExposure,m.crush,unknown,m.procDamage,m.absorb,m.rotation.seal,m.rotation.holyShield}
end`);
function evaluate(ids,kind,enemy,targets,options={}){const {s,sets}=stats(ids,kind);if(options.stats)for(const [k,v]of Object.entries(options.stats))s[k]=(s[k]||0)+v;const w=byId.get(ids[14]),wd=w.scalingOptions[0];
 // v(24) already includes the shield's block value, so do not add it twice.
 run(`ReviewEvaluate(${emit(ids)},${emit(s)},${emit(sets)},${enemy},${targets},${w.weaponSpeed},${(wd.weaponDamageMin+wd.weaponDamageMax)/(2*w.weaponSpeed)},0,${options.duration||60},${emit(options.effects||[])})`);
 lua.lua_getglobal(L,to_luastring('REVIEW'));const result=[];for(let i=1;i<=10;i++){lua.lua_rawgeti(L,-1,i);result.push(lua.lua_tonumber(L,-1));lua.lua_pop(L,1);}lua.lua_pop(L,1);
 return Object.fromEntries(['tps','dps','meanSurvival','critExposure','crushExposure','unratedEffects','procDPS','absorbDPS','sealDPS','shieldDPS'].map((k,i)=>[k,result[i]]));}
module.exports={db,byId,old,names,pools,stats,summary,valid,evaluate,enchantSets};
if(require.main===module){for(const [k,ids]of Object.entries(old))console.log(k,summary(ids,k==='budget'?'budget':'raid'),evaluate(ids,k==='budget'?'budget':'raid',k==='budget'?62:63,1));}
