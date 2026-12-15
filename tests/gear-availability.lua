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
check((#GameTooltip.lines==2 and GameTooltip.lines[1]:find("Protection: Yes",1,true)
    and GameTooltip.lines[2]:find("Overall Protection",1,true)) or (#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade"),
    "Optomatic versus Maw retains a real Yes/No verdict with an unrelated statless libram")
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
check(#GameTooltip.lines==2 and GameTooltip.lines[1]:find("% piece upgrade",1,true)
    and GameTooltip.lines[2]:find("Overall Protection: +",1,true),"The boot tooltip gives Yes with piece and overall percentages")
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
check(GameTooltip.lines[1] and GameTooltip.lines[1]:match("^Protection: (.+)"),"A successful retry adds the calculated verdict")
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
-- Empty slots, pending links and unique group limits go through the loot tooltip.
local slots={}
local pendingID
function GetInventoryItemLink(_,slot)return slots[slot]end
function GetInventoryItemID(_,slot)
    if slot==11 and pendingID then return pendingID end
    return slots[slot] and tonumber(slots[slot]:match("item:(%d+)"))
end
local uniqueAPI=false
local ring1,ring2,candidate="item:19325","item:991002","item:21563"
local trinket="item:991005"
local stats={[ring1]=30,[ring2]=1,[candidate]=20,[trinket]=20}
local selectedSlot="INVTYPE_FINGER"
C_Item.GetItemInfo=function(link)return "Item",link,3,50,1,"Armor","Misc",1,selectedSlot,1,1,4,0 end
C_Item.GetItemStats=function(link)return {ITEM_MOD_STAMINA_SHORT=stats[link] or 2}end
C_TooltipInfo.GetHyperlink=function(link)
    local group=not uniqueAPI and (link==candidate or link==ring1)
    return {lines={{leftText=group and "Unique-Equipped: Alterac Valley Rings (1)" or "Item"}}}
end
C_Item.GetItemUniquenessByID=function(link)
    if not uniqueAPI then return end
    if link==candidate or link==ring1 or link==19325 or link==21563 then
        return true,"Alterac Valley Rings",1,73
    end
    return false
end
p.GearCharacter=function()local ctx=clone(c);ctx.level=60;return ctx end
local function verdict(link)
    p:ClearGearCache()
    local queue={}
    C_Timer={After=function(_,fn)queue[#queue+1]=fn end}
    GameTooltip.ptkGearRequest=nil;GameTooltip.ptkGearDone=nil;GameTooltip.lines={}
    p:AddGearComparison(GameTooltip,link)
    local retries=0
    while #queue>0 do table.remove(queue,1)();retries=retries+1;assert(retries<=4) end
    C_Timer=oldTimers
    return GameTooltip.lines[1],retries
end
local message,retries=verdict(candidate)
check(message and message:find("Protection: Yes",1,true) and retries==0,"First ring gives immediate usable advice")
check(message:find("fills empty slot",1,true) and not message:find("%",1,true)
    and GameTooltip.lines[2]:find("Overall Protection",1,true),"An empty ring slot shows the outfit gain without a fabricated piece percentage")
selectedSlot="INVTYPE_TRINKET"
message,retries=verdict(trinket)
check(message and message:find("Protection: Yes",1,true) and retries==0,"First trinket gives immediate usable advice")
selectedSlot="INVTYPE_FINGER";slots[12]=ring2;pendingID=19325
message,retries=verdict(candidate)
check(not message and retries>0,"An occupied unresolved link can hide a unique conflict, so retry")
pendingID=nil;slots[11]=ring1
for _,byAPI in ipairs({false,true}) do
    uniqueAPI=byAPI
    message,retries=verdict(candidate)
    check(message=="Protection: No upgrade" and retries==0,"Only legal AV ring replacement is a downgrade")
end
-- Arbitrary shared family across different equipment slots, independent of bundled IDs.
local unrelated="item:991020"
candidate="item:991021";stats[candidate]=20
slots[11]=nil;slots[1]=unrelated
local limit=1
C_Item.GetItemUniquenessByID=function(link)
    return true,(link==unrelated or link==candidate) and "Shared craft" or nil,limit,
        (link==unrelated or link==candidate) and 7219 or nil
end
message=verdict(candidate)
check(message=="Protection: No upgrade","An equipped item outside the ring slots can forbid a ring")
limit=2
message=verdict(candidate)
check(message and message:find("Protection: Yes",1,true),"A family with a limit of two permits its second item")
limit=1
C_Item.GetItemUniquenessByID=function(link)
    if link==candidate then return true,"Shared craft",1,7219 end
    if link~=unrelated then return false end
end
C_TooltipInfo.GetHyperlink=function(link)
    return {lines={{leftText=link==unrelated and "Unique-Equipped: Shared craft (1)" or "Item"}}}
end
message=verdict(candidate)
check(message=="Protection: No upgrade","Native category and fallback tooltip agree across two different slots")
local savedLocale=GetLocale
function GetLocale()return "deDE" end
C_Item.GetItemUniquenessByID=function()return nil end
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Einzigartig anlegbar: Test (1)"}}} end
message,retries=verdict(candidate)
check(not message and retries>0,"An unreadable native category with a localized tooltip cannot certify a legal outfit")
p:ClearGearCache()
local family,maximum,ready=p:GearEquipLimit(p:ReadGearItem(ring1))
check(ready and family and maximum==1,"Verified AV ring limits still resolve without a translated tooltip")
GetLocale=savedLocale
slots[1]=nil
-- Shields cannot fill an off hand while an incompatible weapon occupies both hands.
local shield,twoHand="item:991030","item:991031"
local mainHandReady=true
slots[11]=nil;slots[12]=nil;slots[16]=twoHand
C_Item.GetItemUniquenessByID=function()return false end
C_Item.GetItemInfo=function(link)
    if link==twoHand then
        if not mainHandReady then return end
        return "Two-handed sword",link,3,50,1,"Weapon","Swords",1,"INVTYPE_2HWEAPON",1,1,2,8
    end
    return "Shield",link,3,50,1,"Armor","Shields",1,"INVTYPE_SHIELD",1,1,4,6
end
C_Item.GetItemStats=function()return {RESISTANCE0_NAME=800} end
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Shield"}}} end
message=verdict(shield)
check(message=="Protection: No upgrade","An occupied two-handed weapon prevents an empty off-hand shield recommendation")
mainHandReady=false
message,retries=verdict(shield)
check(not message and retries>0,"Unreadable main-hand identity cannot authorize a shield")
slots[16]=nil
message=verdict(shield)
check(message and message:find("Protection: Yes",1,true) and message:lower():find("empty",1,true)
    and not message:find("%",1,true),"An empty hand gets a usable fill verdict without inventing a percentage")
-- An item link can gain speed after the item's primary stat record arrives.
local warmed=false
C_Item.GetItemInfo=function(link) return "Sword",link,3,50,1,"Weapon","Sword",1,"INVTYPE_WEAPON",1,1,2,7 end
C_Item.GetItemStats=function()return {ITEM_MOD_DAMAGE_PER_SECOND_SHORT=30}end
C_TooltipInfo.GetHyperlink=function()if warmed then return {lines={{leftText="Sword",rightText="Speed 2.00"}}} end end
p:ClearGearCache()
local cold=p:ReadGearItem("item:991006")
check(not cold or not cold.speed,"Missing weapon speed remains unresolved")
warmed=true
p.events.scripts.OnEvent(p.events,"GET_ITEM_INFO_RECEIVED",991006,true)
local warm=p:ReadGearItem("item:991006")
check(warm and warm.speed==2,"The same weapon acquires speed after its tooltip warms")
-- The opposite loading order must work without waiting for a second mouseover.
local rawReady=false
local weapon="item:991035:43"
C_Item.GetItemStats=function()if rawReady then return {ITEM_MOD_DAMAGE_PER_SECOND_SHORT=30} end end
C_Item.GetItemUniquenessByID=function()return false end
local delayed={}
C_Timer={After=function(_,callback)delayed[#delayed+1]=callback end}
p:ClearGearCache();GameTooltip.ptkGearRequest=nil;GameTooltip.ptkGearDone=nil;GameTooltip.lines={}
p:AddGearComparison(GameTooltip,weapon)
check(#delayed==1 and #GameTooltip.lines==0,"Equippable weapon with delayed stats gets one quiet retry")
rawReady=true
table.remove(delayed,1)()
check(#GameTooltip.lines==1 and GameTooltip.lines[1]:find("Protection: Yes",1,true) and #delayed==0,
    "Enchanted weapon with ready speed receives its verdict on the original hover")
C_Item.GetItemInfo=function(link)return "Potion",link,1,1,1,"Consumable","Potion",1,"",1,1,0,1 end
C_Item.GetItemStats=function()return nil end
p:ClearGearCache();GameTooltip.ptkGearRequest=nil;GameTooltip.ptkGearDone=nil;GameTooltip.lines={}
p:AddGearComparison(GameTooltip,"item:991036")
p:AddGearComparison(GameTooltip,nil)
check(#delayed==0 and #GameTooltip.lines==0,"Known consumables and missing links never schedule a gear retry")
C_Timer=oldTimers
C_Item.GetItemInfo=function(link)return "Ring",link,3,50,1,"Armor","Misc",1,"INVTYPE_FINGER",1,1,4,0 end
C_Item.GetItemStats=function(link)return {RESISTANCE2_NAME=link=="item:991007" and 20 or 0}end
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Ring"}}} end
p:ClearGearCache()
local fire,plain=p:ReadGearItem("item:991007"),p:ReadGearItem("item:991008")
local resistanceCompare=p:ProtectionGearUpgrade(fire,plain,c)
check(resistanceCompare and resistanceCompare.gain>0,"Fire resistance affects a mixed-magic comparison")
C_Item.GetItemInfo=function(link)
    local isDagger=link=="item:991009"
    return "Weapon",link,3,50,1,"Weapon",isDagger and "Daggers" or "Swords",1,"INVTYPE_WEAPON",1,1,2,isDagger and 15 or 7
end
C_Item.GetItemStats=function(link)return {ITEM_MOD_DAMAGE_PER_SECOND_SHORT=link=="item:991009" and 88 or 30} end
C_TooltipInfo.GetHyperlink=function()return {lines={{leftText="Weapon",rightText="Speed 1.80"}}} end
p:ClearGearCache()
local dagger,sword=p:ReadGearItem("item:991009"),p:ReadGearItem("item:991010")
for _,smart in ipairs({true,false})do
    p.db.smartGear=smart
    check(not p:ProtectionGearUpgrade(dagger,sword,c).yes,"Every scoring mode rejects daggers")
end
p.db.smartGear=true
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
