local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function near(a,b)return math.abs(a-b)<.000001 end
local function clone(t)local c={};for k,v in pairs(t)do c[k]=v end;return c end
local function item(values,loc)
    return {id=9000,stats=values or {},equipLoc=loc or "INVTYPE_CHEST",classID=4,subclass=3,required=1}
end
local current=item()
local c={level=60,hp=6000,armor=6000,mana=4000,strength=200,agility=100,stamina=300,intellect=150,spirit=100,
    hpPerStamina=15,defense=350,dodge=10,parry=7,block=15,blockValue=100,crit=10,spellCrit=6,haste=0,
    regen=25,castingRegen=6.25,spiritRegen=18.75,spiritCasting=0,speed=2,weaponDPS=110,
    meleeHit=3,spellHit=3,expertise=0,hasShield=true,strengthMultiplier=1,intellectMultiplier=1,
    armorMultiplier=1,blockMultiplier=1,shieldTalent=0,reverence=0,sealMultiplier=1,primaryMultiplier=1,damageMultiplier=1,
    dodgeFromAgility=5,critFromAgility=5,critFromIntellect=2.5,
    groundDamage={damage=500,known=true},holyDamage={damage=100,known=true},furyDamage={damage=60,known=true}}
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+400+85*level)end}
p.db.smartGear=true;p.db.gearProfile="balanced"
local function result(values,context,old)
    return p:ProtectionGearUpgrade(item(values),old or current,context or c)
end
check(not result({}).yes and near(result({}).percent,0),"An identical replacement cannot create an upgrade")
for _,key in ipairs({"stamina","armor","health","strength","agility","intellect","spirit","mp5","mana","blockValue",
    "defense","dodge","parry","block","crit","haste","hit","meleeHit","spellHit","expertise","sp","holy","ap"})do
    local positive=result({[key]=10});local negative=result({},nil,item({[key]=10}))
    check(positive and positive.yes and positive.percent>0,"A useful gain is positive: "..key)
    check(negative and not negative.yes,"A loss is negative: "..key)
end
local health=result({health=150})
local spellOnly=result({spellCrit=10});local meleeOnly=result({meleeCrit=10})
check(spellOnly.after.threat>spellOnly.before.threat and meleeOnly.after.threat>meleeOnly.before.threat,"Separate spell and melee crit remain useful in their own damage channels")
local groundOnly=clone(c);groundOnly.weaponDPS=0;groundOnly.furyDamage={known=false};groundOnly.holyDamage={known=false}
local groundCrit=result({spellCrit=10},groundOnly)
check(near(groundCrit.after.threat/groundCrit.before.threat,1.08/1.03),"Consecration alone gains the expected 50% spell-critical damage bonus")
local derived=clone(c);derived.dodgePerAgility=.05;derived.critPerAgility=.05;derived.critPerIntellect=1/60;derived.spiritShare=0
local spellProjection=p:GearProjection(item({spellCrit=5}),current,derived,{})
check(spellProjection.crit==c.crit and spellProjection.spellCrit==c.spellCrit+5,"Spell-only crit cannot increase melee crit")
local meleeProjection=p:GearProjection(item({meleeCrit=5}),current,derived,{})
check(meleeProjection.spellCrit==c.spellCrit and meleeProjection.crit==c.crit+5,"Melee-only crit cannot increase spell crit")
local rf=clone(c);rf.holyThreatMultiplier=1.9
check(result({sp=20},rf).percent>result({sp=20}).percent,"Righteous Fury increases Holy's relative contribution instead of treating it like white damage")
check(near(health.percent,((6150/6000)^health.weights.survival-1)*100),"Health-only composite agrees with the independently exposed goal weight")
local healthPiece=p:ProtectionGearUpgrade(item({health=300}),item({health=150}),c,true)
local neutralHealth=(5850/6000)^healthPiece.weights.survival
check(healthPiece.yes and near(healthPiece.percent,health.percent)
    and near(healthPiece.piecePercent,health.percent/(1-neutralHealth)),"Item percent divides by the equipped item's contribution, with the same live goal weights")
check(near(health.after.survival/health.before.survival,6150/6000),"HP gain does not increase reference incoming hit size")
check(near(result({stamina=10}).percent,health.percent),"Native HP-per-Stamina is used for the swap delta")
local moreHP=clone(c);moreHP.hp=12000
check(result({stamina=10},moreHP).percent<result({stamina=10}).percent,"Stamina marginal value depends on current health")
local moreArmor=clone(c);moreArmor.armor=12000
check(result({armor=100},moreArmor).percent<result({armor=100}).percent,"Armor uses native diminishing effectiveness")
local capped=clone(c);capped.armor=100000
check(not result({armor=500},capped).yes,"Armor beyond native 75% physical reduction is not useful")
local weakShield=clone(c);weakShield.blockValue=10
local strongShield=clone(c);strongShield.blockValue=500
check(result({block=2},strongShield).after.survival/result({block=2},strongShield).before.survival>
    result({block=2},weakShield).after.survival/result({block=2},weakShield).before.survival,"Block chance scales with the actual shield")
local cappedShield=clone(c);cappedShield.blockValue=100000
check(not result({blockValue=10},cappedShield).yes,"A block cannot prevent more than the incoming hit")
local noShield=clone(c);noShield.hasShield=false
check(not result({blockValue=100,block=10},noShield).yes,"Shield stats have no invented benefit without an equipped shield")
local noHoly=clone(noShield);noHoly.holyDamage={damage=0,known=false}
check(near(result({strength=10},noShield).percent,result({strength=10},noHoly).percent),"An unavailable shield cannot trigger Holy Shield damage")
local shieldTalent=clone(c);shieldTalent.blockMultiplier=1.3;shieldTalent.shieldTalent=2
check(result({blockValue=100},shieldTalent).percent>result({blockValue=100}).percent,"Shield Specialization changes replacement block value")
check(result({block=2},shieldTalent).after.blockMana>result({block=2},shieldTalent).before.blockMana,"Talented blocks contribute mana with an internal cooldown")
check(result({block=500},shieldTalent).after.blockMana<=shieldTalent.mana*.04/3,"Block mana never exceeds the three-second cooldown")
local allAvoid=clone(c);allAvoid.dodge=99;allAvoid.parry=99;allAvoid.block=99
check(not result({block=10,blockValue=100},allAvoid).yes,"Saturated avoidance does not also grant blocks")
local capHit=clone(c);capHit.meleeHit=8;capHit.spellHit=17;capHit.expertise=14
check(not result({hit=10,expertise=10},capHit).yes,"Capped hit and Expertise have no fictitious offensive value")
check(result({hit=1}).percent>result({hit=1},capHit).percent,"Useful hit is valued from actual current hit")
local capDef=clone(c);capDef.defense=440
p.db.gearEnemyOffset=2
local level62=clone(c);level62.defense=435
check(near(result({defense=1},level62).before.crit,0),"435 Defense removes ordinary level-62 crit exposure at level 60")
level62.defense=434
check(near(result({defense=1},level62).before.crit,.0004),"One missing Defense point leaves 0.04 percentage points of crit exposure")
p.db.gearEnemyOffset=3;level62.defense=435
check(near(result({defense=1},level62).before.crit,.002),"435 is not mislabeled crit-immune against a level-63 boss")
check(result({defense=5}).after.survival/result({defense=5}).before.survival>
    result({defense=5},capDef).after.survival/result({defense=5},capDef).before.survival,"Defense loses the crit-reduction contribution above the crit reference")
local s49=clone(c);s49.spirit=49;s49.spiritRegen=p:SpiritManaRate(49);s49.regen=s49.spiritRegen+5;s49.castingRegen=5
local crossing=result({spirit=4},s49)
check(near(crossing.after.regen-crossing.before.regen,.25+3*.125),"Spirit correctly crosses the 50-point breakpoint")
check(near(crossing.after.castingRegen-crossing.before.castingRegen,0),"No Reverence means no Spirit regeneration during the spending window")
local rev=clone(c);rev.reverence=.3;rev.spiritCasting=rev.spiritRegen*.3;rev.castingRegen=6.25+rev.spiritCasting
local spirit=result({spirit=16},rev)
check(near(spirit.after.regen-spirit.before.regen,2),"Above 50 Spirit, 16 Spirit adds two mana per second")
check(near(spirit.after.castingRegen-spirit.before.castingRegen,.6),"Reverence allows 30% of the added Spirit regeneration")
check(spirit.percent>result({spirit=16}).percent,"The same Spirit item is worth more with Reverence")
check(near(result({mp5=10}).after.castingRegen-result({mp5=10}).before.castingRegen,2),"MP5 regenerates while spending mana")
local boosted=clone(c);boosted.spiritRegen=37.5
check(near(result({spirit=16},boosted).after.regen-result({spirit=16},boosted).before.regen,4),"Native Spirit modifiers scale the replacement curve")
local strength=clone(c);strength.strengthMultiplier=1.1
check(result({strength=20},strength).percent>result({strength=20}).percent,"Divine Strength applies once to the replacement delta")
local int=clone(c);int.intellectMultiplier=1.1
check(result({intellect=20},int).percent>result({intellect=20}).percent,"Divine Intellect applies once to the replacement delta")
local kings=clone(c);kings.primaryMultiplier=1.1
check(result({stamina=10},kings).percent>result({stamina=10}).percent,"Kings affects the incremental primary stat")
local tough=clone(c);tough.armorMultiplier=1.1
check(result({armor=100},tough).percent>result({armor=100}).percent,"Toughness affects item armor rather than reapplying to total armor")
local trade=item({sp=20});local staminaOld=item({stamina=5})
p.db.gearProfile="survival"
check(not p:ProtectionGearUpgrade(trade,staminaOld,c).yes,"Survival can reject an offensive trade that loses health")
p.db.gearProfile="threat"
check(p:ProtectionGearUpgrade(trade,staminaOld,c).yes,"Dungeon Threat can accept the same offensive trade")
p.db.gearProfile="balanced"
local noAgility=clone(c);noAgility.dodgeFromAgility=nil;noAgility.critFromAgility=nil
check(result({stamina=5},noAgility).yes,"An unrelated missing attribute conversion does not hide health-only advice")
check(not result({agility=5},noAgility),"A missing Agility conversion defers a swap that actually needs it")
local noSpiritAPI=clone(c);noSpiritAPI.spiritRegen=nil;noSpiritAPI.spiritCasting=nil
check(near(result({spirit=16},noSpiritAPI).percent,result({spirit=16}).percent),"Public normal/casting regeneration calibrates the missing Spirit-only API")
local low=clone(c);low.level=39;low.defense=195
local plate=item({armor=200,stamina=5});plate.subclass=4;plate.required=40
local future=p:ProtectionGearUpgrade(plate,current,low)
check(future.yes and future.requiresLevel==40 and low.level==39 and low.defense==195,"Future gear keeps today's stats and talents without mutating the snapshot")
local flimsy=item({sp=1000});flimsy.subclass=1
check(not p:ProtectionGearUpgrade(flimsy,current,c).yes,"Lighter armor remains opt-in even with a large modeled threat gain")
p.db.allowLighterArmor=true;check(p:ProtectionGearUpgrade(flimsy,current,c).yes,"A deliberate lighter threat set can be enabled")
p.db.allowLighterArmor=false
local weapon=item({dps=50},"INVTYPE_WEAPON");weapon.speed=2
local faster=item({dps=50},"INVTYPE_WEAPON");faster.speed=1.5
check(p:ProtectionGearUpgrade(faster,weapon,c).yes,"Fury uses actual swing rate rather than a flat speed weight")
local noFury=clone(c);noFury.furyDamage={damage=0,known=false}
check(not p:ProtectionGearUpgrade(faster,weapon,noFury).yes,"A faster equal-DPS weapon gains no Fury damage if Fury is unknown")
local unknownSpeed=clone(faster);unknownSpeed.speed=nil
check(not p:ProtectionGearUpgrade(unknownSpeed,weapon,c),"Incomplete weapon speed quietly retries")
local two=item({dps=10000},"INVTYPE_2HWEAPON")
check(not p:ProtectionGearUpgrade(two,weapon,c).yes,"The player-based model preserves the two-hand safeguard")
for _,profile in ipairs({"balanced","survival","threat"})do
    p.db.gearProfile=profile
    for _,level in ipairs({10,20,39,40,60})do
        local context=clone(c);context.level=level;context.defense=level*5
        for _,hp in ipairs({500,2000,8000,16000})do
            context.hp=hp
            for _,armor in ipairs({0,500,3000,10000})do
                context.armor=armor
                local value=result({stamina=5,armor=40,sp=8,spirit=3},context)
                check(value and value.yes and p:Number(value.percent),"All-positive swaps work across levels, health, armor and goals")
            end
        end
    end
end
p.db.gearProfile="balanced"
local set=item();set.id=14624
local setContext=clone(c);setContext.setCounts={[124]=2}
local bonus=p:CharacterGearSetDelta(current,set,setContext)
check(bonus.defense==-3,"Set loss is a real before/after stat delta")
setContext.setCounts={[1673]=3};set.id=226992
check(p:CharacterGearSetDelta(current,set,setContext).mp5==-8,"Soulforge mana regeneration is included in the delta")
setContext.setCounts={[1673]=2}
check(p:ProtectionGearUpgrade(item({stamina=100}),set,setContext).estimatedEffects,"Missing resistance data stays internal while real health gains are compared")
setContext.setCounts={[1673]=4}
check(p:ProtectionGearUpgrade(item({stamina=1000}),set,setContext).yes,"An unmodeled set proc cannot cancel a large calculated health upgrade")
check(p:ProtectionGearUpgrade(current,set,c)==nil,"Missing set counts do not become a fabricated No")
for _,key in ipairs({"hp","armor","mana","blockValue","defense","spirit","spiritRegen","dodgeFromAgility"})do
    local secret=clone(c);secret[key]=SECRET
    if key=="spiritRegen" then
        check(result({spirit=1},secret)~=nil,"Unreadable optional Spirit rate can use public native total regeneration")
    else check(result(key=="dodgeFromAgility" and {agility=1} or {stamina=1},secret)==nil,"Secret character data is never used: "..key) end
end
local missing=clone(c);missing.hp=nil
check(not result({stamina=10},missing),"Missing snapshot data retries without falling back to fixed weights")
local temp=clone(c);temp.temporaryDefense=true
check(not result({stamina=10},temp),"A short-lived block buff cannot be treated as permanent gear")
COMBAT=true
check(not result({stamina=10}) and not p:GearCharacter(),"No player-based comparisons or stat reads run in combat")
COMBAT=false

-- Native snapshot + parser + tooltip integration, independent of legacy scores.
local reads=0
function UnitLevel()return 60 end
function UnitHPPerStamina()return 15 end
function UnitHealthMax()reads=reads+1;return c.hp end
function UnitArmor()return c.armor,c.armor end
function UnitPowerMax()return c.mana end
function UnitStat(_,index)local value=({c.strength,c.agility,c.stamina,c.intellect,c.spirit})[index];return value,value,0,0 end
function UnitDefenseSkill()return 300,50 end
function GetDodgeChance()return c.dodge end
function GetParryChance()return c.parry end
function GetBlockChance()return c.block end
function GetShieldBlock()return c.blockValue end
function GetCritChance()return c.crit end
function GetSpellCritChance()return c.spellCrit end
function GetMeleeHaste()return c.haste end
function GetHitModifier()return c.meleeHit end
function GetRangedHitModifier()return c.meleeHit end
function GetCombatRatingBonus()return 0 end
function GetSpellHitModifier()return c.spellHit end
function GetExpertisePercent()return c.expertise,c.expertise end
function GetManaRegen()return c.regen,c.castingRegen end
function GetManaRegenFromSpirit()return c.spiritRegen,c.spiritCasting end
function GetDodgeChanceFromAttribute()return c.dodgeFromAgility end
function GetCritChanceFromAgility()return c.critFromAgility end
function GetSpellCritChanceFromIntellect()return c.critFromIntellect end
function UnitAttackSpeed()return 2 end
function UnitDamage()return 200,240,0,0,0,0,1 end
function GetSpellBonusDamage()return 100 end
function GetSpellPowerCost()return {{type=0,cost=100}}end
function UnitAttackPower()return 400,0,0 end
function GetInventoryItemID()return nil end
C_PaperDollInfo.OffhandHasShield=function()return true end
C_Spell.GetSpellDescription=function(id)
    if id==26573 then return "Inflicts 500 Holy damage over 8 sec." end
    return "Deals an additional 60 Holy damage. Unleashing the seal deals 126 to 137 Holy damage."
end
local fixture=p:GearSpellDamage({1311656},{})
check(fixture.damage==60,"Fury's first on-swing damage is not replaced by the later Judgement range")
p:ClearGearCache();local snapshot=p:GearCharacter()
check(snapshot.hp==6000 and snapshot.armor==6000 and snapshot.weaponDPS==110 and snapshot.hasShield,"Snapshot reads actual native character and shield values")
check(snapshot.spiritRegen==18.75 and snapshot.castingRegen==6.25,"Snapshot reads both mana regeneration regimes")
p.talentRanks={["shield specialization"]=2,["reverence"]=2,["divine strength"]=5,["toughness"]=5}
p:ClearGearCache();local talented=p:GearCharacter()
check(talented.shieldTalent==2 and near(talented.blockMultiplier,1.3),"Native snapshot applies the current two-rank Shield Specialization")
check(near(talented.reverence,.3) and near(talented.strengthMultiplier,1.1) and near(talented.armorMultiplier,1.1),"Native cached talents supply replacement multipliers")
p.talentRanks={};p.gearContext=snapshot
p:GearCharacter();check(reads==2,"Repeated tooltip work shares the short-lived snapshot")
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
event("UNIT_MAXPOWER","party1");check(p.gearContext~=nil,"Other players do not invalidate the gear snapshot")
event("UNIT_MAXPOWER","player");check(p.gearContext==nil,"Player mana changes invalidate the snapshot without querying stats")
check(reads==2,"Stat events do not start background character scans")
p:GearCharacter();event("COMBAT_RATING_UPDATE");check(p.gearContext==nil,"Rating changes invalidate the next on-demand snapshot")
local data={ ["item:9001"]={ITEM_MOD_STAMINA_SHORT=10},["item:9002"]={ITEM_MOD_STAMINA_SHORT=20},
    ["item:9003"]={ITEM_MOD_STAMINA_SHORT=5},["item:9004"]={ITEM_MOD_SPIRIT_SHORT=16,ITEM_MOD_POWER_REGEN0_SHORT=5}}
C_Item.GetItemInfo=function(link)return "Fixture",link,2,60,1,"Armor","Mail",1,"INVTYPE_CHEST",1,1,4,3 end
C_Item.GetItemStats=function(link)return data[link] end
C_TooltipInfo={GetHyperlink=function()return {lines={}}end}
function GetInventoryItemLink(_,slot)if slot==5 then return "item:9001" end end
p:ClearGearCache()
local parsed=p:ReadGearItem("item:9004")
check(parsed.stats.spirit==16 and parsed.stats.mp5==5,"Native Spirit and mana regeneration aliases are parsed")
local oldTooltip=C_TooltipInfo.GetHyperlink
data["item:9005"]={ITEM_MOD_BLOCK_VALUE_SHORT=10}
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="30 Block"},{leftText="Equip: Increases the block value of your shield by 10."}}}end
check(p:ReadGearItem("item:9005").stats.blockValue==40,"Shield base and explicit bonus block value are both included")
data["item:9006"]={ITEM_MOD_BLOCK_VALUE_SHORT=40}
check(p:ReadGearItem("item:9006").stats.blockValue==40,"An already-complete native block total is not added twice")
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Equip: Increases the block value of your shield by 12."}}}end
data["item:9007"]={ITEM_MOD_STAMINA_SHORT=5}
check(p:ReadGearItem("item:9007").stats.blockValue==12,"Explicit bonus block value also parses on non-shield items")
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="(31.5 damage per second)"}}}end
data["item:9008"]={ITEM_MOD_STAMINA_SHORT=5}
check(p:ReadGearItem("item:9008").stats.dps==31.5,"Native displayed weapon DPS resolves an absent raw DPS alias")
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Equip: Improves your chance to get a critical strike with spells by 1%."}}}end
data["item:9009"]={ITEM_MOD_STAMINA_SHORT=5}
local spellItem=p:ReadGearItem("item:9009")
check(spellItem.stats.spellCrit==1 and spellItem.stats.crit==0 and spellItem.stats.meleeCrit==0,"Native spell-only crit text is not parsed as unified crit")
C_TooltipInfo.GetHyperlink=oldTooltip
GameTooltip.lines={};function GameTooltip:AddLine(line)self.lines[#self.lines+1]=line end
p:AddGearComparison(GameTooltip,"item:9002")
check(#GameTooltip.lines==2 and GameTooltip.lines[1]:match("^Protection: Yes %- %+[%d%.]+%% piece upgrade$")
    and GameTooltip.lines[2]:match("^Overall Protection: %+[%d%.]+%% estimated$"),"The real tooltip labels the two distinct percentages")
GameTooltip.lines={};GameTooltip.ptkGearDone=nil
p:AddGearComparison(GameTooltip,"item:9003")
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","No upgrade stays one line with no negative percentage")
local before=reads;COMBAT=true;GameTooltip.ptkGearDone=nil
p:AddGearComparison(GameTooltip,"item:9002")
check(reads==before,"Combat tooltip hooks never query character stats")
COMBAT=false
p.db.smartGear=false
check(p:ProtectionGearUpgrade(p:ReadGearItem("item:9002"),p:ReadGearItem("item:9001"),{level=60,hpPerStamina=15}).yes,"Disabling the player-based option retains the original weighted mode")
-- Match Forever's PaperDollFrame_SetHitChance, including each rating channel.
function GetHitModifier()return 1 end
function GetRangedHitModifier()return 2 end
function GetSpellHitModifier()return 3 end
function GetCombatRatingBonus(channel)return ({[6]=4,[7]=5,[8]=6})[channel] end
p:ClearGearCache()
local chan=p:GearCharacter()
check(chan.meleeHit==5 and chan.rangedHit==7 and chan.spellHit==9,
    "Melee, ranged and spell each combine their own native modifier and rating")
function GetCombatRating()return 40 end
data["item:991440"]={ITEM_MOD_HIT_RATING_SHORT=10,ITEM_MOD_HIT_MELEE_RATING_SHORT=10,
    ITEM_MOD_HIT_RANGED_RATING_SHORT=10,ITEM_MOD_HIT_SPELL_RATING_SHORT=10}
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Unified hit item"}}} end
local unified=p:ReadGearItem("item:991440").stats
check(unified.hit==1 and unified.meleeHit==0 and unified.rangedHit==0 and unified.spellHit==0,
    "A unified rating and its aliases count only once")
function GetRangedHitModifier()return SECRET end
function GetCombatRatingBonus(channel)return channel==6 and SECRET or 1 end
p:ClearGearCache()
local private=p:GearCharacter()
check(private.meleeHit==nil and private.rangedHit==nil and private.spellHit==4,
    "Unreadable hit components must not turn into zero or another channel")
print("PASS: "..n.." player-based gear checks (native snapshots, shield math, Spirit, talents, caps, broad gear ranges and simple tooltips).")
