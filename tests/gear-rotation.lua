local p,n=TEST_NS,0
local function check(value,message)assert(value,message);n=n+1 end
local function near(a,b,epsilon)return math.abs(a-b)<(epsilon or .000001)end
local function clone(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end
local function gear(id,stats,loc)
    return {id=id,stats=stats or {},equipLoc=loc or "INVTYPE_CHEST",classID=4,subclass=4,required=1}
end
local baseTalents={["holy shield"]=1,["shieldsworn"]=1,["redoubt"]=5,["reckoning"]=5,["iron creed"]=3,
    ["shield specialization"]=2,["improved righteous fury"]=3,["divine strength"]=5,["toughness"]=5,
    ["improved judgement"]=2,["consecrated ground"]=2,["improved seals"]=5,["benediction"]=5}
for _,id in ipairs({10333,20924,20423,20271,1239570,10314,24239,10301})do KNOWN[id]=true end
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+400+85*level)end}
p.db.smartGear=true;p.db.gearSetGuard=true;p.db.gearEnemyOffset=3;p.db.gearProfile="balanced"
local function context(talents)
    local c={level=60,hp=6000,armor=6500,mana=4000,strength=220,agility=100,stamina=300,intellect=150,spirit=100,
        hpPerStamina=15,defense=440,dodge=12,parry=10,block=20,blockValue=150,crit=12,spellCrit=8,haste=0,
        regen=25,castingRegen=6,spiritRegen=18.75,spiritCasting=0,speed=1.7,weaponDPS=48.5/1.7+500/14,
        attackPower=500,spellPower=180,baseMana=1512,meleeHit=5,rangedHit=5,spellHit=5,expertise=2,hasShield=true,
        strengthMultiplier=1.1,intellectMultiplier=1,armorMultiplier=1.1,blockMultiplier=1.3,shieldTalent=2,
        reverence=0,sealMultiplier=1.15,primaryMultiplier=1,damageMultiplier=1,resistance=12,
        dodgeFromAgility=5,critFromAgility=5,critFromIntellect=2.5,talents=talents or baseTalents,holyThreatMultiplier=1.9,outfit={}}
    p:GearLearnedRotation(c);return c
end
local blank=gear(900001)
local function compare(new,old,c)return p:ProtectionGearUpgrade(new,old or blank,c or context())end
local same=compare(blank)
check(same and near(same.percent,0) and not same.yes,"Identical full-rotation equipment is exactly neutral")
local metrics=same.before
check(metrics.rotation.strike>0 and metrics.rotation.judgement>0 and metrics.rotation.ground>0,"Full tank rotation includes Holy Strike, Judgement and Consecration")
check(metrics.rotation.holyShield>0 and metrics.rotation.seal>0,"Shield and seal events contribute to damage")
check(metrics.rotation.rates.strike>1/10,"Shieldsworn shortens Holy Strike's cooldown")
check(metrics.rotation.spellBlockUptime>0 and metrics.absorb>0,"Shieldsworn spell block and Fury absorption contribute survival")
check(metrics.rotation.rates.judgement<=8/60+.000001 and metrics.rotation.rates.judgement>7/60,"Improved Judgement permits eight casts including the pull in a sixty-second encounter")
local noShieldTalent=clone(baseTalents);noShieldTalent["shieldsworn"]=0
local ordinary=compare(blank,nil,context(noShieldTalent)).before
check(ordinary.rotation.rates.strike<=.100001 and ordinary.rotation.spellBlockUptime==0,"Removing Shieldsworn removes its cooldown and spell-block advantages")
check(ordinary.rotation.holyShield<metrics.rotation.holyShield,"Shieldsworn's extra Holy Shield strike is separate from block damage")
local untrained=clone(baseTalents);untrained["holy shield"]=0
local noHoly=context(untrained)
check(not noHoly.rotation.shield,"An unspent Holy Shield talent never grants its block bonus, even with stale spell knowledge")
local shieldOff=compare(blank,nil,noHoly).before
check(shieldOff.rotation.holyShield==0 and shieldOff.tableData.shieldUptime==0,"Untrained Holy Shield has no damage or defensive uptime")
local hit=compare(gear(900002,{expertise=2}))
check(hit.after.rotation.seal>hit.before.rotation.seal,"Expertise increases seal frequency by landing more originating swings")
local noReck=clone(baseTalents);noReck.reckoning=nil;noReck["reckoning"]=0
check(compare(blank,nil,context(noReck)).before.tableData.reckoning==0,"Reckoning is absent without the talent")
check(metrics.tableData.reckoning>0,"Talented blocks generate bounded extra Reckoning attacks")
local noCreed=clone(baseTalents);noCreed["iron creed"]=0
local creedless=compare(blank,nil,context(noCreed)).before
check(metrics.threat>creedless.threat and metrics.survival>creedless.survival,"Iron Creed changes threat and incoming damage")
local precise=clone(baseTalents);precise["divine precision"]=2
local precision=compare(blank,nil,context(precise)).before
check(precision.tableData.holySpellLand>metrics.tableData.holySpellLand and near(precision.tableData.spellLand,metrics.tableData.spellLand),"Holy-only hit talent never improves Nature item-proc hit chance")
local vengeance=clone(baseTalents);vengeance.vengeance=3
check(compare(blank,nil,context(vengeance)).before.rotation.vengeance>1,"Vengeance uses current non-periodic critical-event frequency")
KNOWN[1310994]=true
local swift=clone(baseTalents);swift["swift judgement"]=1
check(compare(blank,nil,context(swift)).before.rotation.judgement>metrics.rotation.judgement,"Swift Judgement contributes a separate off-cooldown judgement")
local undead=context();undead.targetUndead=true
check(compare(blank,nil,undead).before.rotation.exorcism>0 and metrics.rotation.exorcism==0,"Exorcism requires an eligible encounter target")
local exorcist=context();exorcist.exorcist=true
check(compare(blank,nil,exorcist).before.rotation.exorcism>0,"The current Exorcist unlock permits Exorcism against ordinary targets")
local rage=context();rage.retributionAura=true
check(compare(blank,nil,rage).before.rotation.aura>0,"Active Retribution Aura contributes reactive damage")

local rich=context();rich.mana=30000;rich.castingRegen=100
local poor=context();poor.mana=100;poor.castingRegen=0
local wealthy=compare(blank,nil,rich).before;local starved=compare(blank,nil,poor).before
check(wealthy.rotation.ground>starved.rotation.ground,"Mana availability limits actual spell casts instead of giving free full-rotation damage")
local refunds=clone(baseTalents);refunds["sanctified judgement"]=3
check(compare(blank,nil,context(refunds)).before.rotation.manaSpent<metrics.rotation.manaSpent,"Sanctified Judgement returns the judged seal's cost rather than discounting the wrong spell")
local r=p:GearEffectRate({ppm=.9,trigger="weapon"},{weapon=2},1.6,60)
check(near(r,.048),"0.9 PPM at base speed 1.6 gives 2.4 percent per eligible landed hit")
check(near(p:GearEffectRate({chance=.01,trigger="weapon",icd=2},{weapon=4},2,60),.04/1.08),"Flat proc chance and internal cooldown have independent meanings")
local storm=gear(12794,{dps=66/1.6},"INVTYPE_WEAPON");storm.classID=2;storm.subclass=4;storm.speed=1.6;storm.required=57
local plain=clone(storm);plain.id=900003
local rapier=gear(7944,{dps=48.5/1.7,agility=8},"INVTYPE_WEAPON");rapier.speed=1.7;rapier.classID=2;rapier.subclass=7
local proc=compare(storm,rapier);local noProc=compare(plain,rapier)
check(proc.yes and proc.after.procDamage>0 and proc.percent>noProc.percent,"Stormhammer receives real proc value in addition to its weapon improvement")
local weaponPiece=p:ProtectionGearUpgrade(storm,rapier,context(),true)
local plainWeaponPiece=p:ProtectionGearUpgrade(plain,rapier,context(),true)
check(weaponPiece.piecePercent>plainWeaponPiece.piecePercent and weaponPiece.piecePercent>weaponPiece.percent,
    "The weapon's own comparison credits its intrinsic proc while the overall gain remains separate")
local hoj=gear(11815,{ap=12},"INVTYPE_TRINKET");local ordinaryTrinket=clone(hoj);ordinaryTrinket.id=900004
local trinket=compare(hoj,ordinaryTrinket)
check(trinket.after.extraAttacks>0 and trinket.after.rotation.seal>trinket.before.rotation.seal,"Hand of Justice's extra attacks also trigger seal damage")
check(trinket.after.extraAttacks<.1,"Hand of Justice does not apply the Dwarf-only 3 percent rate to ordinary encounters")
local trinketPiece=p:ProtectionGearUpgrade(hoj,ordinaryTrinket,context(),true)
check(trinketPiece.yes and trinketPiece.piecePercent>trinketPiece.percent,"A trinket proc contributes to the piece score even with identical printed stats")
local equipped=context();equipped.outfit={[13]=hoj,[16]=rapier};equipped.replaceSlot=16
local withTrinket=compare(storm,rapier,equipped)
check(withTrinket.before.extraAttacks>0 and withTrinket.after.extraAttacks>0,"Unchanged equipped procs stay in both sides of a weapon swap")
local chain=p.gearEffectReference[12794][1]
check(chain.targets==3 and near(chain.chain,.7),"Stormhammer bounces preserve their measured 70 percent falloff")
p.db.gearProfile="threat"
local pack=compare(storm,rapier)
check(pack.after.procDamage>proc.after.procDamage and pack.after.procDamage<3*proc.after.procDamage,"AoE proc damage scales with available targets and bounce falloff")
p.db.gearProfile="balanced"
local dr=gear(900005);dr.effectModels={{unknown=true}}
check(compare(dr).estimatedEffects and not compare(dr).yes,"Unknown effects retain a calculated tie instead of canceling the comparison")
local removing=compare(blank,dr)
check(removing.estimatedEffects and p:Number(removing.percent),"An unmodeled effect still produces a numerical best-available comparison")
local reflect=gear(11669,{stamina=10,defense=5,armor=60},"INVTYPE_FINGER")
check(compare(reflect).after.procDamage>0,"Reactive ring damage uses incoming hits")
local orb=gear(20512,{sp=15},"INVTYPE_TRINKET")
check(compare(orb).after.mana>compare(gear(900006,{sp=15})).after.mana,"Quest mana use increases the available spell budget")
local flurry=gear(871,{dps=35.333},"INVTYPE_WEAPON");flurry.classID=2;flurry.subclass=0;flurry.speed=1.5
check(compare(flurry,rapier).after.extraAttacks>0,"An observed extra-attack weapon uses the same effect engine as trinkets")
local unknown=gear(17705,{dps=35.18},"INVTYPE_WEAPON");unknown.speed=2.7;unknown.classID=2;unknown.subclass=7
check(compare(unknown,rapier).estimatedEffects and p:Number(compare(unknown,rapier).percent),"Unknown weapon procs do not erase the real base-weapon comparison")

local windows=p:GearUseWindows({{use=120,duration=15,category=1,shared=15},{use=120,duration=15,category=1,shared=15}},60)
check(windows[1].windows[1][1]==0 and windows[2].windows[1][1]==15,"Shared on-use cooldowns stagger activations")
local states=p:GearStatStates({{stats={health=620},windows=windows[1].windows},{stats={ap=100},windows=windows[2].windows}},60)
local weight=0
for _,state in ipairs(states)do weight=weight+state.weight;check(not(state.stats.health and state.stats.ap),"Shared-use buffs never coexist in a fictitious overlap state") end
check(near(weight,1),"State probabilities cover the whole encounter")
local scaling=gear(900250);scaling.effectModels={{damage=20,coefficient=.2,school=8,trigger="weapon",chance=.05}}
local boosted=clone(scaling);boosted.id=900251;boosted.effectModels={scaling.effectModels[1],{stats={sp=100},use=120,duration=30}}
check(compare(boosted).after.procDamage>compare(scaling).after.procDamage,"Temporary spell power changes coefficient-bearing item damage within its actual buff states")
local def=context();def.defense=435
local temp=gear(900007);temp.effectModels={{stats={defense=20},use=120,duration=30}}
local temporary=compare(temp,nil,def)
check(temporary.after.critExposure>0 and temporary.after.critExposure<temporary.before.critExposure,"Temporary Defense retains crit exposure during actual downtime")
check(near(temporary.weights.readiness,compare(blank,nil,def).weights.readiness),"A Defense proc cannot certify permanent readiness")
local ready=compare(gear(900008,{sp=10}))
local vulnerable=context();vulnerable.defense=350
check(ready.weights.threat>compare(gear(900008,{sp=10}),nil,vulnerable).weights.threat,"Threat receives more weight once permanent survival needs are met")
local capLoss=compare(gear(900009,{sp=30}),gear(900010,{defense=1}))
check(not capLoss.yes and capLoss.safetyGuard,"Balanced keeps permanent crit immunity rather than trading it for a small threat gain")
local guarded=p:ProtectionGearUpgrade(gear(900009,{sp=30}),gear(900010,{defense=1}),context(),true)
check(guarded.safetyGuard and not guarded.yes and not guarded.piecePercent,"A requested piece percentage cannot bypass a Defense cap guard")
local setContext=context();setContext.setCounts={[124]=2}
local deathbone=gear(14624)
local setGain=compare(deathbone,blank,setContext)
check(setGain.after.procStats.sp>0,"Completing Deathbone's three-piece bonus adds a real temporary spell-power proc")
setContext.setCounts={[124]=3}
local setLoss=compare(blank,deathbone,setContext)
check(not setLoss.unrated and (setLoss.before.procStats.sp or 0)>(setLoss.after.procStats.sp or 0),"Losing Deathbone is quantified, not an unconditional veto")
local oldSetPiece=gear(14624,{stamina=12})
local newSetPiece=gear(14622,{stamina=24})
local keptSet=p:ProtectionGearUpgrade(newSetPiece,oldSetPiece,setContext,true)
p.db.gearSetGuard=false
local ignoredSet=p:ProtectionGearUpgrade(newSetPiece,oldSetPiece,setContext,true)
p.db.gearSetGuard=true
check(keptSet.yes and keptSet.before.procStats.sp>0 and keptSet.after.procStats.sp>0
    and keptSet.piecePercent<ignoredSet.piecePercent,"A retained set proc counts in the equipped piece's contribution")
setContext.setCounts={[321]=2}
local imperial=gear(12422)
local delta=p:CharacterGearSetDelta(imperial,blank,setContext)
check(delta.hit==1,"Imperial Plate's current three-piece hit bonus is included")
setContext.setCounts={[1673]=3}
check(compare(gear(226992),blank,setContext).estimatedEffects,"Unverified set coverage remains internal to the model")

local beltContext=context();beltContext.level=49;beltContext.defense=245;beltContext.hp=4000;beltContext.armor=3500
local stonefist=gear(6742,{armor=234,strength=6,stamina=5},"INVTYPE_WAIST");stonefist.subclass=3
local brigam=gear(13142,{armor=369,strength=14,stamina=18,hit=1},"INVTYPE_WAIST");brigam.required=58
local belt=p:ProtectionGearUpgrade(brigam,stonefist,beltContext,true)
check(belt.yes and belt.requiresLevel==58 and belt.piecePercent>belt.percent*10 and belt.percent>0,
    "Brigam shows a large belt improvement, a smaller outfit gain and the required level")
print(string.format("BELT FIXTURE: +%.1f%% piece, +%.1f%% overall at level %d (declared character stats).",
    belt.piecePercent,belt.percent,belt.requiresLevel))

local nativeStats,info,tip=C_Item.GetItemStats,C_Item.GetItemInfo,C_TooltipInfo
local ench={id=2568,amount=22}
C_Item.GetItemInfo=function(link)return "Enchantment fixture",link,2,60,1,"Weapon","Sword",1,"INVTYPE_WEAPON",1,1,2,7 end
C_Item.GetItemStats=function(link)
    return {ITEM_MOD_INTELLECT_SHORT=10,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=30}
end
C_TooltipInfo={GetHyperlink=function()return {lines={{leftText="30 - 60 Damage",rightText="Speed 1.50"}}}end}
p:ClearGearCache()
check(p:ReadGearItem("item:900300:2568").stats.intellect==10,"Raw comparisons ignore permanent enchant stats when the native reader excludes them")
C_Item.GetItemStats=function(link)return {ITEM_MOD_INTELLECT_SHORT=link:find(":2568",1,true) and 32 or 10,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=30}end
p:ClearGearCache()
check(p:ReadGearItem("item:900300:2568").stats.intellect==10,"Raw comparisons also remove enchants when the native reader includes them")
C_Item.GetItemStats=nativeStats;C_Item.GetItemInfo=info;C_TooltipInfo=tip;p:ClearGearCache()
local enchanted=clone(rapier);enchanted.link="item:7944:1900";enchanted.enchantID=1900
local rawWeapon,enchantedWeapon=compare(storm,rapier),compare(storm,enchanted)
check(not enchantedWeapon.unrated and near(rawWeapon.percent,enchantedWeapon.percent),"Applied weapon procs cannot penalize an unenchanted drop")
local sameRaw=clone(unknown);sameRaw.link="item:17705:1900";sameRaw.enchantID=1900
local onlyEnchant=compare(unknown,sameRaw)
check(not onlyEnchant.unrated and not onlyEnchant.yes and near(onlyEnchant.gain,0),"An enchant-only difference cannot activate an unrelated unknown intrinsic-proc warning")

local savedCharacter,savedOutfit=p.GearCharacter,p.GearOutfit
local savedRead,savedInventory=p.ReadGearItem,GetInventoryItemLink
local tc=context();p.GearCharacter=function()return tc end;p.GearOutfit=function()return {[5]=blank}end
p.ReadGearItem=function(_,link)if link=="candidate" then return dr elseif link=="equipped" then return blank end end
GetInventoryItemLink=function(_,slot)if slot==5 then return "equipped" end end
GameTooltip.lines={};GameTooltip.ptkGearDone=nil
function GameTooltip:AddLine(line)self.lines[#self.lines+1]=line end
p:AddGearComparison(GameTooltip,"candidate")
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","Unknown effects never replace the Yes/No tooltip")
p.GearCharacter,p.GearOutfit,p.ReadGearItem,GetInventoryItemLink=savedCharacter,savedOutfit,savedRead,savedInventory

local tested,pieceSlots=0,{}
check(#GEAR_REAL_ITEMS>=150,"Broad fixtures contain at least 150 real Forever gear records")
for _,talents in ipairs({{},baseTalents,{["holy shield"]=1,["holy shock"]=1,["reverence"]=2}})do
    local c=context(talents)
    for _,candidate in ipairs(GEAR_REAL_ITEMS)do
        local old=gear(900100,{stamina=8,armor=100},candidate.equipLoc)
        old.classID=candidate.classID;old.subclass=candidate.subclass
        if candidate.classID==2 then old.stats={dps=48.5/1.7,agility=8};old.speed=1.7 end
        local value=p:ProtectionGearUpgrade(candidate,old,c,true)
        check(value and (value.unrated or (p:Number(value.gain) and p:Number(value.percent))),"Finite real-item comparison: "..candidate.name)
        if value and not value.unrated then
            check(value.before.threat>0 and value.after.threat>0 and value.after.survival>0,"Positive bounded outcomes: "..candidate.name)
        end
        if value.yes and value.piecePercent then
            check(p:Number(value.piecePercent) and value.piecePercent>0 and value.percent>0,"Finite positive piece and outfit gains: "..candidate.name)
            pieceSlots[candidate.equipLoc]=true
        end
        tested=tested+1
    end
end
check(pieceSlots.INVTYPE_WEAPON and pieceSlots.INVTYPE_SHIELD and pieceSlots.INVTYPE_FINGER and pieceSlots.INVTYPE_CHEST,
    "The real-item suite exercises piece scores for weapons, shields, rings and armor")
-- Isolate attack type from mana and rotation cadence.
local rangedContext=context()
rangedContext.mana=100000
local function rangedMetric(stat)
    return compare(gear(990950,{[stat]=2}),blank,rangedContext)
end
local meleeOnly=rangedMetric("meleeHit")
local rangedOnly=rangedMetric("rangedHit")
local generic=rangedMetric("hit")
check(near(meleeOnly.after.rotation.judgement,meleeOnly.before.rotation.judgement),"Melee-only hit cannot improve Fury Judgement")
check(rangedOnly.after.rotation.judgement>rangedOnly.before.rotation.judgement and
    near(generic.after.rotation.judgement,rangedOnly.after.rotation.judgement),"Ranged and generic hit both improve Fury Judgement")

local limited=context()
local goal={duration=180,targets=1,hit=.18}
local mods={extra=0,mana=0}
local tab=p:GearCombatTable(limited,limited,goal,60,mods)
limited.mana=0;limited.castingRegen=0;tab.blockMana=0
limited.rotation.seal.cost=0;limited.rotation.judgement.cost=0
limited.gearTalents.consecratedGround=0
local off=p:GearRotationDamage(limited,limited,goal,tab,mods)
limited.gearTalents.consecratedGround=2
local on=p:GearRotationDamage(limited,limited,goal,tab,mods)
check(on.rates.ground==0 and on.judgement>0 and near(on.judgement,off.judgement),"Uncast Consecration grants no Holy damage bonus")

local avoidance=context()
p.db.gearEnemyOffset=0
avoidance.defense=300;avoidance.dodge=93.9;avoidance.parry=0;avoidance.block=0
avoidance.rotation.shield=nil
-- At most 1.1% of swings can deal damage. Over ten seconds at 0.5 swings/s
-- the probability of any 10% proc is at most 0.0055, before charge removal.
local rare=p:GearCombatTable(avoidance,avoidance,goal,60,mods)
check(rare.block<=.011*.0055+.000001,"Redoubt uses damaging attacks, not attempts")
p.db.gearEnemyOffset=3

-- At marginal mana, newly funded strikes also earn the same percentage refund.
-- Check the returned rotation against each stream, across encounter lengths.
for _,seconds in ipairs({30,60,180}) do
    for _,mana in ipairs({1800,3000,4500}) do
        local snap=context()
        snap.mana=mana
        local result=p:GearMetrics(snap,snap,{duration=seconds,targets=1,hit=.18},60,{})
        local q=result.tableData.blockRate*.5*snap.shieldTalent
        local expected=snap.mana*.04*(q/(1+3*q)+result.rotation.strikeHits*.5*snap.shieldTalent)
        check(near(result.blockMana,expected,.01),"Refunds match final eligible strikes and blocks at "..seconds.."s/"..mana.." mana")
    end
end
local registered=0
for id,effects in pairs(p.gearEffectReference)do for _,e in ipairs(effects)do if not e.unknown then
    local fixture=gear(999999);fixture.effectModels={e}
    local value=compare(fixture)
    check(value and not value.unrated and p:Number(value.percent),"Finite supported effect: "..id)
    registered=registered+1
end end end
check(registered>=70,"Registry-wide checks cover every structurally supported item effect")
COMBAT=true;check(not compare(storm,rapier),"Expanded gear work remains disabled in combat");COMBAT=false
check(#MARKS==0 and #SENT_CHAT==0,"The scorer never equips, casts, marks or chats")
print("PASS: "..n.." rotation/effect checks; "..tested.." real-item comparisons across three talent builds.")
