local p,n=TEST_NS,0
local function check(value,message)assert(value,message);n=n+1 end
local function clone(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end
local c={level=48,hp=4800,armor=5000,mana=2300,strength=180,agility=80,stamina=250,intellect=100,spirit=70,
    hpPerStamina=15,defense=270,dodge=10,parry=7,block=15,blockValue=60,crit=8,spellCrit=5,haste=0,
    regen=20,castingRegen=5,spiritRegen=15,spiritCasting=0,speed=1.7,weaponDPS=65,
    meleeHit=3,spellHit=3,expertise=0,hasShield=true,strengthMultiplier=1,intellectMultiplier=1,
    armorMultiplier=1,blockMultiplier=1,shieldTalent=0,reverence=0,sealMultiplier=1,primaryMultiplier=1,damageMultiplier=1,
    dodgeFromAgility=4,critFromAgility=4,critFromIntellect=1.5,holyThreatMultiplier=1.9,
    groundDamage={damage=300,known=true},holyDamage={damage=80,known=true},furyDamage={damage=20,known=true}}
p.db.smartGear=true;p.db.gearAdvice=true
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+400+85*level)end}
local equipment={[17]="item:274608:43",[18]="item:249442",[13]="item:990010"}
function GetInventoryItemLink(_,slot)return equipment[slot] end
function GetInventoryItemID(_,slot)local link=equipment[slot];return link and tonumber(link:match("item:(%d+)")) end
C_Item.GetItemInfo=function(link)
    local relic=link:find("249442",1,true)
    local boots=link:find("9637",1,true) or link:find("3482",1,true)
    return "Availability fixture",link,2,42,1,"Armor",relic and "Libram" or "Shield",1,
        boots and "INVTYPE_FEET" or (relic and "INVTYPE_RELIC" or (link:find("990010",1,true) and "INVTYPE_TRINKET" or "INVTYPE_SHIELD")),1,1,4,
        boots and (link:find("9637",1,true) and 4 or 3) or (relic and 7 or 6)
end
C_Item.GetItemStats=function(link)
    if link:find("9637",1,true) then return {RESISTANCE0_NAME=300,ITEM_MOD_STRENGTH_SHORT=10,ITEM_MOD_AGILITY_SHORT=9} end
    if link:find("3482",1,true) then return {RESISTANCE0_NAME=128,ITEM_MOD_STRENGTH_SHORT=4,ITEM_MOD_STAMINA_SHORT=4,ITEM_MOD_SPIRIT_SHORT=3} end
    if link:find("249442",1,true) then return {} end
    if link:find("990010",1,true) then return {ITEM_MOD_HASTE_RATING_SHORT=10} end
    if link:find("274608",1,true) then return {RESISTANCE0_NAME=1287,ITEM_MOD_STAMINA_SHORT=8} end
    if link:find("9643",1,true) then return {RESISTANCE0_NAME=1578,ITEM_MOD_STRENGTH_SHORT=5} end
    return {ITEM_MOD_STAMINA_SHORT=10}
end
C_TooltipInfo={GetHyperlink=function(link)
    if link:find("3482",1,true) then return {lines={{leftText="Equipment sets: Tank"},{leftText="Made for when you need a steady step."}}} end
    if link:find("9643",1,true) then return {lines={{leftText="25 Block"},{leftText="Equip: Increases your chance to Block attacks with a shield by 2.0%."}}} end
    if link:find("274608",1,true) then return {lines={{leftText="22 Block"},{leftText="Equip: When struck in melee combat, has a 10% chance of stealing 40 life from the target enemy."}}} end
    return {lines={{leftText="Availability fixture"}}}
end}
function GetCombatRating()return 0 end
function GetCombatRatingBonus()return 0 end
p:ClearGearCache()
local outfit=p:GearOutfit()
check(outfit and outfit[18] and outfit[13],"A statless libram and unrelated unresolved trinket cannot suppress all advice")
check(p:GearItemEffects(outfit[18])[1].sealCost==-.05,"Identity-only outfit reads still retain the equipped libram effect")
local saved=p.GearCharacter
p.GearCharacter=function()local ctx=clone(c);return ctx end
GameTooltip.lines={};function GameTooltip:AddLine(line)self.lines[#self.lines+1]=line end
p:AddGearComparison(GameTooltip,"item:9643")
check(#GameTooltip.lines==1 and (GameTooltip.lines[1]:find("Protection: Yes",1,true) or GameTooltip.lines[1]=="Protection: No upgrade"),"Optomatic versus Maw retains a real Yes/No verdict with an unrelated statless libram")
local matched=p:ProtectionGearUpgrade(p:ReadGearItem("item:9643"),p:ReadGearItem("item:274608:43"),c)
check(matched and matched.before.selfHealing>0 and matched.before.procDamage>0,"The screenshot's built-in lifesteal remains in the comparison")
local bare=p:ProtectionGearUpgrade(p:ReadGearItem("item:9643"),p:ReadGearItem("item:274608:0"),c)
check(math.abs(matched.gain-bare.gain)<.000001,"Shield spike cannot make an otherwise identical equipped shield beat an unspiked drop")
check(#p:GearItemEffects(p:ReadGearItem("item:274608:43"))==#p:GearItemEffects(p:ReadGearItem("item:274608:0")),"Only intrinsic shield procs enter either loadout")
local lines=#GameTooltip.lines;p:AddGearComparison(GameTooltip,"item:9643")
check(#GameTooltip.lines==lines,"Availability retries never duplicate advice")
check(p:GearSetCounts()~=nil,"Set scans also tolerate unrelated statless equipment")
equipment[8]="item:3482";p:ClearGearCache()
local newBoots,oldBoots=p:ReadGearItem("item:9637"),p:ReadGearItem("item:3482")
check(not newBoots.unratedEffect and not oldBoots.unratedEffect,"Boot flavor text and equipment-set labels are not gear procs")
local boots=p:ProtectionGearUpgrade(newBoots,oldBoots,c)
check(boots and boots.yes and boots.percent>0,"The screenshot's Shinkicker Boots are a Balanced upgrade in the declared character fixture")
newBoots.unratedEffect=true -- Reproduce the previous false coverage flag.
local flagged=p:ProtectionGearUpgrade(newBoots,oldBoots,c)
check(flagged.yes and math.abs(flagged.percent-boots.percent)<.000001,"An unsupported-effect flag cannot cancel ordinary boot stat gains")
GameTooltip.lines={};GameTooltip.ptkGearDone=nil;p:AddGearComparison(GameTooltip,"item:9637")
check(#GameTooltip.lines==1 and GameTooltip.lines[1]:find("Protection: Yes - +",1,true),"The boot tooltip gives Yes and its calculated percentage")
print(string.format("BOOT FIXTURE: +%.3f%% Protection; survival %+.3f%%; threat %+.3f%%; mana %+.3f%% (declared level-48 stats, not a live snapshot).",
    boots.percent,100*(boots.after.survival/boots.before.survival-1),100*(boots.after.threat/boots.before.threat-1),100*(boots.after.mana/boots.before.mana-1)))
p.GearCharacter=function()local ctx=clone(c);ctx.hp=nil;return ctx end
GameTooltip.lines={};GameTooltip.ptkGearDone=nil;p:AddGearComparison(GameTooltip,"item:9643")
check(#GameTooltip.lines==0,"Pending native data never adds diagnostic text to the item tooltip")
local timers,oldTimers={},C_Timer
C_Timer={After=function(_,callback)timers[#timers+1]=callback end}
GameTooltip.ptkGearDone=nil;GameTooltip.ptkGearRequest=nil
p:AddGearComparison(GameTooltip,"item:9643")
check(#timers==1 and #GameTooltip.lines==0,"Pending data schedules a quiet retry rather than a third verdict")
p.GearCharacter=function()return clone(c)end
table.remove(timers,1)()
check(#GameTooltip.lines==1 and GameTooltip.lines[1]:match("^Protection: (.+)"),"A successful retry adds the calculated verdict")
GameTooltip.lines={};GameTooltip.ptkGearDone=nil;GameTooltip.ptkGearRequest=nil
p.GearCharacter=function()local ctx=clone(c);ctx.hp=nil;return ctx end
p:AddGearComparison(GameTooltip,"item:9643")
local reads=0
while #timers>0 do table.remove(timers,1)();reads=reads+1;assert(reads<10,"Unbounded tooltip retries") end
check(reads==4 and #GameTooltip.lines==0,"Retries are bounded and cannot produce a diagnostic tooltip loop")
GameTooltip.ptkGearRequest=nil;p:AddGearComparison(GameTooltip,"item:9643")
local stale=table.remove(timers,1)
GameTooltip.ptkGearRequest=nil;p.GearCharacter=function()return clone(c)end
stale()
check(#GameTooltip.lines==0,"A cleared tooltip cancels an old item retry")
C_Timer=oldTimers
p.GearCharacter=saved
-- An unavailable optional getter must not shadow a working Classic getter.
function UnitHealthMax()return 4800 end
function GetShieldBlock()return 60 end
function GetBlockValue()return nil end
local snapshot={talents={}}
p:ReadGearCharacterStats(snapshot)
check(snapshot.blockValue==60,"A nil optional block-value API falls back to the working shield API")
KNOWN[20271]=true
local nativeCost,legacyCost=C_Spell.GetSpellPowerCost,GetSpellPowerCost
C_Spell.GetSpellPowerCost=function(id)if id=="Judgement" then return {{type=0,cost=25}} end end
GetSpellPowerCost=nil
local rank={talents={}};p:GearLearnedRotation(rank)
check(rank.rotation.judgement.cost==25 and not rank.rotation.unresolvedCost,"An available localized spell-name cost resolves an empty spell-ID lookup")
C_Spell.GetSpellPowerCost=function()return nil end
GetSpellPowerCost=function()return {{type=0,cost=30}}end
p:GearLearnedRotation(rank)
check(rank.rotation.judgement.cost==30 and not rank.rotation.unresolvedCost,"A preferred API returning nil cannot shadow a working legacy cost getter")
C_Spell.GetSpellPowerCost,GetSpellPowerCost=nativeCost,legacyCost
print("PASS: "..n.." live-tooltip availability regressions.")
