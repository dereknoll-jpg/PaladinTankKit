local p,n=TEST_NS,0
-- Preserve 1.1.0 score/cap regressions independently of the new default model.
p.ProtectionGearUpgrade=p.LegacyGearUpgrade
local function check(v,message)assert(v,message);n=n+1 end
local function near(a,b)return math.abs(a-b)<.00001 end
local function item(id,values,loc)
    local st={};for _,key in ipairs({"stamina","strength","agility","intellect","armor","sp","holy","ap","health","blockValue","defense","dps","hit","meleeHit","spellHit","crit","haste","dodge","parry","block","expertise"})do st[key]=0 end
    for key,value in pairs(values or {})do st[key]=value end
    return {id=id,stats=st,equipLoc=loc or "INVTYPE_LEGS"}
end
local ctx={level=60,hpPerStamina=15,meleeHit=0,spellHit=0,expertise=0,defense=400}
local stamina=item(1,{stamina=10});local power=item(2,{sp=20})
p.db.gearProfile="survival"
check(not p:ProtectionGearUpgrade(power,stamina,ctx).yes,"Survival keeps the stronger stamina option")
p.db.gearProfile="threat"
check(p:ProtectionGearUpgrade(power,stamina,ctx).yes,"Dungeon Threat can favor the Holy damage alternative")
local future=item(20,{stamina=20});future.required=40
local nowContext={level=39,hpPerStamina=15,defense=195,meleeHit=5,spellHit=5,expertise=0,talents={}}
local later=p:ProtectionGearUpgrade(future,stamina,nowContext)
check(later.yes and later.requiresLevel==40 and nowContext.level==39 and nowContext.defense==195,"Future comparisons retain the original character snapshot")
p.db.smartGear=false
check(p:ProtectionGearUpgrade(future,stamina,nowContext).yes,"Disabling Smart mode does not reclassify keep-for-later gear as vendor gear")
p.db.smartGear=true
p.db.gearProfile="balanced"
check(not p:ProtectionGearUpgrade(power,stamina,ctx).yes,"Balanced handles equal scores as No")
local blank=item(3)
check(near(p:ProtectionGearScore(item(4,{haste=1}),blank,ctx),7),"Smart haste uses the researched offensive reference")
p.db.smartGear=false
check(near(p:ProtectionGearScore(item(4,{haste=1}),blank,ctx),3),"Smart mode is optional and preserves the original baseline when off")
p.db.smartGear=true
local flat=item(5,{health=30})
check(near(p:ProtectionGearScore(flat,blank,{level=60}),4),"Missing native HP conversion uses the current 15 health reference")
local str=item(6,{strength=10})
local plain=p:ProtectionGearScore(str,blank,ctx)
ctx.talents={["divine strength"]=5}
check(near(p:ProtectionGearScore(str,blank,ctx),plain*1.1),"Known Divine Strength ranks affect primary-stat valuation")
ctx.talents={};ctx.spellBlockKnown=true
check(p:ProtectionGearScore(item(7,{block=1}),blank,ctx)==7,"Shieldsworn changes the declared block heuristic")
ctx.spellBlockKnown=false
local fast=item(8,{dps=40},"INVTYPE_WEAPON");fast.speed=1.5
local slow=item(9,{dps=40},"INVTYPE_WEAPON");slow.speed=2.5
ctx.furyKnown=false
check(p:ProtectionGearScore(fast,blank,ctx)==p:ProtectionGearScore(slow,blank,ctx),"No Fury weapon-speed bonus is invented before it is learned")
ctx.furyKnown=true
check(p:ProtectionGearScore(fast,blank,ctx)>p:ProtectionGearScore(slow,blank,ctx),"Fury distinguishes equally damaging fast and slow weapons")
ctx.level=19;local low=p:ProtectionGearScore(power,blank,ctx);ctx.level=20
check(low<p:ProtectionGearScore(power,blank,ctx),"Leveling model changes at Consecration's level-20 milestone")
ctx.level=60;ctx.defense=430;p.db.gearEnemyOffset=0
check(near(p:ProtectionGearScore(item(10,{defense=10}),blank,ctx),7.5),"Same-level defense reference has reduced marginal value above 425")
p.db.gearEnemyOffset=3
check(near(p:ProtectionGearScore(item(10,{defense=10}),blank,ctx),15),"Boss defense reference remains 440")
local deathbone=item(14624,{stamina=10});local replacement=item(11,{stamina=11})
ctx.defense=400;ctx.setCounts={[124]=2}
check(not p:ProtectionGearUpgrade(replacement,deathbone,ctx).yes,"Losing the two-piece Defense bonus can reverse a nominal upgrade")
ctx.setCounts={[124]=1}
check(p:ProtectionGearUpgrade(replacement,deathbone,ctx).yes,"No unearned two-piece bonus is counted")
ctx.setCounts={[124]=3};replacement=item(11,{stamina=1000})
check(not p:ProtectionGearUpgrade(replacement,deathbone,ctx).yes,"Proc protection preserves Deathbone's three-piece breakpoint without fake uptime")
p.db.gearSetGuard=false
check(p:ProtectionGearUpgrade(replacement,deathbone,ctx).yes,"Set preservation is independently optional")
p.db.gearSetGuard=true;ctx.setCounts={[1673]=6}
local soul=item(226992,{stamina=10});local spell=item(12,{stamina=10,sp=10})
check(not p:ProtectionGearUpgrade(spell,soul,ctx).yes,"Losing Soulforge's six-piece Spell Power is scored")
ctx.setCounts={[1673]=4}
check(not p:ProtectionGearUpgrade(spell,soul,ctx).yes,"Soulforge's four-piece proc breakpoint is protected")
ctx.setCounts={[1673]=3}
check(p:ProtectionGearUpgrade(spell,soul,ctx).yes,"A nonexistent proc breakpoint cannot block an upgrade")
ctx.setCounts=nil
check(not p:ProtectionGearUpgrade(spell,soul,ctx),"Unknown outfit data retries instead of producing a false verdict")
local otherSoul=item(226990,{stamina=12})
check(p:ProtectionGearUpgrade(otherSoul,soul,ctx).yes,"A same-family replacement preserves bonuses without an unnecessary outfit read")
function GetExpertise()return 60 end
p:ClearGearCache()
check(p:GearCharacter().expertise==nil,"Expertise skill units never masquerade as a percentage")
function GetExpertisePercent()return 6.5,6.5 end
p:ClearGearCache()
check(p:GearCharacter().expertise==6.5,"Explicit native expertise percentages are accepted")
KNOWN[20163]=false;KNOWN[1311649]=false;KNOWN[1311656]=false;KNOWN[20423]=true;p:ClearGearCache()
check(p:GearCharacter().furyKnown,"Highest-rank-only spell knowledge still enables Fury's speed valuation")
COMBAT=true;p:ClearGearCache();check(p:GearCharacter()==nil and p:GearSetCounts()==nil,"Character and outfit reads stay out of combat")
COMBAT=false
p:ToggleSettings();p:SelectSettingsPage("gear")
check(p.checks.smartGear and p.checks.gearSetGuard and p.gearProfileButton,"Profiles and both optional model switches are exposed")
local selected=p.db.gearProfile;p.gearProfileButton.scripts.OnClick(p.gearProfileButton)
check(p.db.gearProfile~=selected,"Goal selection updates the live model preference")
check(#p.timerKeys==5 and #p.statusSpecs==5,"Gear features add no sliding or fixed combat icons")
function GetLocale()return "enUS"end
C_Item.GetItemInfo=function(link)return "Fixture",link,2,60,60,"Weapon","Sword",1,"INVTYPE_WEAPON",1,1,2,7,1,0,1673 end
C_Item.GetItemStats=function()return {ITEM_MOD_DAMAGE_PER_SECOND_SHORT=40}end
C_TooltipInfo={GetHyperlink=function()return {lines={{leftText="60 - 100 Damage",rightText="Speed 1.50"}}}end}
p:ClearGearCache();local parsed=p:ReadGearItem("item:99001")
check(parsed.speed==1.5,"Weapon speed is read from the real tooltip's right column")
check(parsed.setID==1673 and p:GearItemSet(parsed)==1673,"Native Forever set IDs cover variants outside the explicit catalog")
function GetInventoryItemLink(_,slot)if slot==4 then return "item:shirt"end end
function GetInventoryItemID(_,slot)if slot==1 then return 226989 end end
check(p:GearSetCounts()==nil,"An equipped item whose link is still loading cannot be mistaken for an empty slot")
function GetInventoryItemID()return nil end
check(p:GearSetCounts() and not next(p:GearSetCounts()),"Cosmetic shirts never block outfit evaluation")
local saved=p.db;p.db.gearProfile="bad";p.db.bisProfile="bad";p.db.preferredAura="bad";p.db.smartGear=false
p:InitializeDB()
check(p.db.gearProfile=="balanced" and p.db.bisProfile=="budget" and p.db.preferredAura=="devotion" and not p.db.smartGear,"Saved choices validate while explicit disabled preferences survive initialization")
print("PASS: "..n.." gear-profile, marginal-cap and set-breakpoint checks.")
