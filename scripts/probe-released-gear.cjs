// Research harness: runs the released Lua evaluator against declared fixtures.
// Does not edit, install, or alter the addon. These are NOT live player results.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const root=path.resolve(__dirname,'..'),L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(source,name){
 if(lauxlib.luaL_loadbuffer(L,to_luastring(source),null,to_luastring(name))!==lua.LUA_OK||lua.lua_pcall(L,0,0,0)!==lua.LUA_OK)
  throw Error(to_jsstring(lua.lua_tostring(L,-1)));
}
const release='PaladinTankKit-1.2.1.zip';
const released=file=>execFileSync('git',['-c','safe.directory='+root.replaceAll('\\','/'),'show',release+':'+file],{cwd:root,encoding:'utf8'});
run(released('tests/wow-mock.lua'),'mock');run('CLASS="PALADIN"','class');
const files=released('PaladinTankKit/PaladinTankKit.toc').split(/\r?\n/).filter(x=>x.endsWith('.lua'));
for(const file of files)run(`assert(load(${JSON.stringify(released('PaladinTankKit/'+file))}))('PaladinTankKit',TEST_NS)`,file);
run(`TEST_NS.events.scripts.OnEvent(TEST_NS.events,'ADDON_LOADED','PaladinTankKit')`,'load');
run(`
local p=TEST_NS
p.db.smartGear=true;p.db.gearProfile="balanced";p.db.gearSetGuard=false;p.db.gearEnemyOffset=3
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+400+85*level)end}
local old={id=7944,stats={agility=8,dps=48.5/1.7},speed=1.7,equipLoc="INVTYPE_WEAPON",classID=2,subclass=7,required=43}
local new={id=12794,stats={dps=66/1.6},speed=1.6,equipLoc="INVTYPE_WEAPON",classID=2,subclass=4,required=57,special=true,effects=true}
local plain={id=900001,stats=new.stats,speed=1.6,equipLoc="INVTYPE_WEAPON",classID=2,subclass=4,required=57}
local rows={}
KNOWN[26573]=true
C_Spell.GetSpellDescription=function()return 'Deals 96 Holy damage over 8 sec. The first 4 enemies take an additional 216 damage over 8 sec.'end
local ground=p:GearSpellDamage({26573},{})
assert(ground.damage==96,'Consecration parsing has changed; recheck audit finding')
for _,ap in ipairs({200,400,600})do for _,sp in ipairs({0,100,200})do
 local c={level=48,hp=4764,armor=5000,mana=1853,strength=175,agility=80,stamina=250,intellect=80,spirit=70,
 hpPerStamina=15,defense=260,dodge=10,parry=7,block=15,blockValue=70,crit=10,spellCrit=6,haste=0,
 regen=20,castingRegen=5,spiritRegen=15,spiritCasting=0,speed=1.7,weaponDPS=48.5/1.7+ap/14,
 meleeHit=3,spellHit=3,expertise=0,hasShield=true,strengthMultiplier=1,intellectMultiplier=1,
 armorMultiplier=1,blockMultiplier=1.3,shieldTalent=2,reverence=0,sealMultiplier=1,primaryMultiplier=1,damageMultiplier=1,
 dodgeFromAgility=4,critFromAgility=4,critFromIntellect=1.5,holyThreatMultiplier=1.9,
 groundDamage={damage=208+.336*sp,known=true},holyDamage={damage=65+.08*sp,known=true},furyDamage={damage=20+.1*sp,known=true}}
 local actual=p:ProtectionGearUpgrade(new,old,c);local twin=p:ProtectionGearUpgrade(plain,old,c)
 assert(actual and twin and math.abs(actual.percent-twin.percent)<1e-10,'Released engine unexpectedly includes proc metadata')
 local land=1-.05-.065-.14
 local rate=.024*(2*land/1.6+land/6)
 local natureDPS=rate*125*.86*1.03
 local survival=actual.after.survival/actual.before.survival
 local threat=actual.after.threat/actual.before.threat
 local mana=actual.after.mana/actual.before.mana
 local procThreat=(actual.after.threat+natureDPS)/actual.before.threat
 local procOnly=100*(survival^.6*procThreat^.3*mana^.1-1)
 local threatBalanced=100*(survival^.45*procThreat^.5*mana^.05-1)
 rows[#rows+1]=string.format('{"attackPower":%d,"spellPower":%d,"releasedPercent":%.8f,"threatPercentBeforeProc":%.8f,"survivalPercent":%.8f,"prototypeProcSameWeights":%.8f,"prototypeProcThreat50":%.8f,"natureDPS":%.8f}',
 ap,sp,actual.percent,100*(threat-1),100*(survival-1),procOnly,threatBalanced,natureDPS)
end end
PTK_RESEARCH_JSON='['..table.concat(rows,',')..']'
PTK_GROUND_READ=ground.damage
`,'weapon research');
lua.lua_getglobal(L,to_luastring('PTK_RESEARCH_JSON'));
const rows=JSON.parse(to_jsstring(lua.lua_tostring(L,-1)));assert.equal(rows.length,9);
const report={scope:'Synthetic sensitivity study, NOT Magra-Longhammer stats, NOT a completed replacement model.',
 model:'Released 1.2.1 Lua; proc-only prototype adds the declared Stormhammer expected Nature damage. Neither prototype adds missing Holy Strike/Judgement/glancing/Fury absorption.',
 reference:{level:48,futureEquipLevel:57,hp:4764,mana:1853,armor:5000,meleeHit:3,spellHit:3,expertise:0,meleeCrit:10,spellCrit:6,haste:0,holyStrikeForProcInterval:6,
  groundBase:208,holyShieldBase:65,furyBase:20,allOtherStats:'Declared in script; not read from the game.'},
 procIgnoredProof:'The real Stormhammer ID with effects flags returns exactly the same percentage as an otherwise identical plain item in every fixture.',
 consecrationParserProof:{descriptionBase:96,descriptionFirstFourBonus:216,expectedTotalOnFirstFour:312,releasedReaderReturns:96},rows};
fs.writeFileSync(path.join(root,'research/released-weapon-probe.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report,null,2));
