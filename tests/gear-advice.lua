local p,n=TEST_NS,0
-- Archived fixed-score regression suite. The default player-based model has
-- its own native-snapshot and tooltip integration coverage in gear-character.lua.
p.ProtectionGearUpgrade=p.LegacyGearUpgrade
p.GearOutfit=function()return {}end -- Archived fixed-score fixtures have no native outfit.
local function check(v,message)assert(v,message);n=n+1 end
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
local items,equipment,tooltipLines={},{},{}
local statsReads,contextReads=0,0
function GetLocale()return "enUS"end
function UnitLevel()return 60 end
function UnitHPPerStamina()return 15 end
local originalHealthMax=UnitHealthMax
function UnitHealthMax()contextReads=contextReads+1;return 1000 end
function UnitArmor()return 1500,1500,1500,0 end
function UnitDefenseSkill()return 300,140 end
function GetHitModifier()return 6 end
function GetRangedHitModifier()return 6 end
function GetSpellHitModifier()return 15 end
function GetExpertise()return 6 end
function GetCombatRating()return 10 end
function GetCombatRatingBonus()return 1 end
function GetInventoryItemLink(_,slot)return equipment[slot]end
C_PaperDollInfo={GetArmorEffectiveness=function(armor,level)return armor/(armor+4000)end}
C_Item.GetItemInfo=function(link)
    local item=items[link];if not item then return end
    return item.name,link,2,30,item.required or 1,"Armor","Mail",1,item.equipLoc or "INVTYPE_LEGS",1,1,item.classID or 4,item.subclass or 3
end
C_Item.GetItemStats=function(link)statsReads=statsReads+1;return items[link] and items[link].stats end
C_TooltipInfo={GetHyperlink=function(link)return {lines=tooltipLines[link] or {}}end}
local function add(id,stats,options)
    local link="item:"..id
    items[link]={name="Test item "..id,stats=stats}
    for k,v in pairs(options or {})do items[link][k]=v end
    return link
end
local function upgrade(new,old,context)
    return p:ProtectionGearUpgrade(p:ReadGearItem(new),p:ReadGearItem(old),context or p:GearCharacter())
end
local chain=add(250527,{RESISTANCE0_NAME=191,ITEM_MOD_STRENGTH_SHORT=7,ITEM_MOD_STAMINA_SHORT=8,ITEM_MOD_SPELL_POWER_SHORT=13})
local leather=add(4108,{RESISTANCE0_NAME=96,ITEM_MOD_AGILITY_SHORT=10,ITEM_MOD_STAMINA_SHORT=11},{subclass=2})
COMBAT=false;equipment[7]=chain;p:ClearGearCache()
check(not upgrade(leather,chain).yes,"Screenshot leather legs lose on the balanced Protection score")
local boots=add(4109,{RESISTANCE0_NAME=77,ITEM_MOD_STRENGTH_SHORT=7,ITEM_MOD_AGILITY_SHORT=9},{equipLoc="INVTYPE_FEET",subclass=2})
local oldBoots=add(100,{RESISTANCE0_NAME=128,ITEM_MOD_STAMINA_SHORT=4,ITEM_MOD_STRENGTH_SHORT=4},{equipLoc="INVTYPE_FEET"})
check(not upgrade(boots,oldBoots).yes,"Screenshot boots get a direct No from armor/Stamina/threat weights")
local old=add(101,{RESISTANCE0_NAME=100,ITEM_MOD_STAMINA_SHORT=10,ITEM_MOD_SPELL_POWER_SHORT=10})
local better=add(102,{RESISTANCE0_NAME=120,ITEM_MOD_STAMINA_SHORT=12,ITEM_MOD_SPELL_POWER_SHORT=12})
local result=upgrade(better,old)
check(result.yes and math.abs(result.oldScore-35)<.00001 and math.abs(result.newScore-42)<.00001,"Balanced score uses documented armor, Stamina and Spell Power weights")
check(math.abs(result.percent-20)<.00001,"Upgrade percent is the relative equipped-item score increase")
check(not upgrade(old,old).yes and not upgrade(old,better).yes,"Ties and downgrades are No")
local cloth=add(103,{RESISTANCE0_NAME=40,ITEM_MOD_STAMINA_SHORT=2,ITEM_MOD_INTELLECT_SHORT=8},{subclass=1})
check(upgrade(cloth,chain) and not upgrade(cloth,chain).yes,"Ordinary cloth receives No, not incomplete-data spam")
local spellCloth=add(104,{RESISTANCE0_NAME=50,ITEM_MOD_STAMINA_SHORT=10,ITEM_MOD_SPELL_POWER_SHORT=50},{subclass=1})
check(not upgrade(spellCloth,old).yes,"Default tanking policy rejects a lighter armor-class swap even with a higher score")
p.db.allowLighterArmor=true
check(upgrade(spellCloth,old).yes,"A player can explicitly opt into lighter armor for a deliberate threat set")
p.db.allowLighterArmor=false
C_Item.GetItemSpell=function()return "Equip effect" end;p:ClearGearCache()
check(upgrade(better,old).yes,"An equip spell does not invalidate readable ordinary item stats")
C_Item.GetItemSpell=nil
local info=C_Item.GetItemInfo
C_Item.GetItemInfo=function(link)local a,b,c,d,e,f,g,h,i,j,k,l,m=info(link);return a,b,c,d,nil,f,g,h,i,j,k,l,m end
p:ClearGearCache();check(upgrade(better,old).yes,"Quest rewards without a required-level value can be scored")
C_Item.GetItemInfo=info;p:ClearGearCache()
local hit=add(105,{ITEM_MOD_HIT_RATING_SHORT=1})
tooltipLines[hit]={{leftText="Equip: Improves your chance to hit by 1%."}}
local blank=add(106,{RESISTANCE0_NAME=1})
local ctx={level=60,meleeHit=8,spellHit=17,expertise=14,defense=440,hpPerStamina=15}
check(p:ProtectionGearScore(p:ReadGearItem(hit),p:ReadGearItem(blank),ctx)==0,"Hit above both caps adds no score")
ctx.meleeHit=7;ctx.spellHit=16
check(p:ProtectionGearScore(p:ReadGearItem(hit),p:ReadGearItem(blank),ctx)==21,"Useful unified hit retains the researched 21-point baseline")
ctx.meleeHit=8
check(p:ProtectionGearScore(p:ReadGearItem(hit),p:ReadGearItem(blank),ctx)==9,"After melee cap, only the 9-point spell component remains")
local expertise=add(107,{ITEM_MOD_EXPERTISE_RATING_SHORT=1})
tooltipLines[expertise]={{leftText="Equip: Reduces the chance your attacks are dodged or parried by 1%."}}
ctx.expertise=6
check(p:ProtectionGearScore(p:ReadGearItem(expertise),p:ReadGearItem(blank),ctx)==11.25,"Expertise crossing the soft cap is weighted piecewise")
ctx.expertise=14
check(p:ProtectionGearScore(p:ReadGearItem(expertise),p:ReadGearItem(blank),ctx)==0,"Capped expertise cannot create an upgrade")
ctx.level=26;ctx.meleeHit=nil;ctx.spellHit=nil
check(p:ProtectionGearScore(p:ReadGearItem(hit),p:ReadGearItem(blank),ctx)==21,"Leveling uses the declared pre-cap reference instead of rejecting the item")
local proc=add(108,{ITEM_MOD_STAMINA_SHORT=5})
tooltipLines[proc]={{leftText="Equip: When struck, increases hit by 50% for 10 sec."}}
check(p:ReadGearItem(proc).stats.hit==0,"Temporary proc percentages are not permanent score stats")
check(upgrade(proc,blank).yes,"Base stats on a proc item remain scoreable")
local secret=add(109,{ITEM_MOD_STAMINA_SHORT=SECRET})
check(not upgrade(secret,old),"Unreadable core stats never produce a fabricated Yes or No")
local pending=add(110,nil)
check(not p:ReadGearItem(pending),"Uncached stats are not invented")
items[pending].stats={ITEM_MOD_STAMINA_SHORT=1};check(p:ReadGearItem(pending),"Uncached data is retried on a later hover")
local healing=add(111,{ITEM_MOD_SPELL_HEALING_DONE_SHORT=100})
check(p:ReadGearItem(healing).stats.sp==0,"Healing-only bonuses are not counted as Holy threat")
local aliases=add(112,{RESISTANCE0_NAME=100,ITEM_MOD_ARMOR_SHORT=100,ITEM_MOD_SPELL_POWER_SHORT=13,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=13})
check(p:ReadGearItem(aliases).stats.sp==13 and p:ReadGearItem(aliases).stats.armor==100,"Equivalent stat aliases are not double-counted")
local shield=add(113,{RESISTANCE0_NAME=500},{equipLoc="INVTYPE_SHIELD",subclass=6})
local offhand=add(114,{ITEM_MOD_SPELL_POWER_SHORT=1000},{equipLoc="INVTYPE_HOLDABLE",subclass=0})
check(not upgrade(offhand,shield).yes,"High Spell Power cannot endorse discarding the equipped shield")
local twohand=add(115,{ITEM_MOD_STRENGTH_SHORT=1000},{equipLoc="INVTYPE_2HWEAPON",classID=2})
check(not upgrade(twohand,old).yes,"Two-handed weapon cannot be endorsed through a one-slot score")
local plate=add(116,{RESISTANCE0_NAME=1000},{subclass=4})
check(upgrade(plate,old,{level=26}).yes and upgrade(plate,old,{level=26}).requiresLevel==40,"Valuable Plate is recommended to keep before proficiency level")
local high=add(117,{ITEM_MOD_STAMINA_SHORT=1000},{required=61})
check(not upgrade(high,old).yes,"Requirements beyond Forever's level cap are not recommended")

GameTooltip.lines={}
function GameTooltip:AddLine(line)self.lines[#self.lines+1]=line end
function GameTooltip:HookScript(name,callback)self.scripts[name]=callback end
local callback
TooltipDataProcessor={AddTooltipPostCall=function(_,cb)callback=cb end};Enum={TooltipDataType={Item=0}}
p.gearHooksInstalled=nil;p:InstallGearTooltips()
local function hover(link)
    GameTooltip.lines={};GameTooltip.scripts.OnTooltipCleared(GameTooltip);callback(GameTooltip,{hyperlink=link})
end
equipment[7]=old;hover(better)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +20.0% piece upgrade","Fixed-weight mode reports only the piece percentage")
hover(chain);check(#GameTooltip.lines==1,"Mixed-stat items still produce only one line")
hover(old);check(#GameTooltip.lines==0,"Already equipped identical item does not compare to itself")
equipment[7]=chain;hover(leather)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","Screenshot legs produce exactly one No line without stats or negative percent")
equipment[8]=oldBoots;hover(boots)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","Screenshot boots no longer produce incomplete warnings")
p.db.gearDetails=true;SHIFT=true;hover(leather)
check(#GameTooltip.lines==1,"Old expanded-display preference and Shift cannot bring back tooltip clutter")
SHIFT=false;p.db.gearAdvice=false;hover(better);check(#GameTooltip.lines==0,"Advice can still be disabled")
p.db.gearAdvice=true;COMBAT=true;hover(better);check(#GameTooltip.lines==0,"Combat does not run gear comparisons")
COMBAT=false;hover(secret);check(#GameTooltip.lines==0,"Genuinely secret item data produces no false verdict or incomplete-data block")
local ring=add(278017,{ITEM_MOD_STAMINA_SHORT=8},{equipLoc="INVTYPE_FINGER",subclass=0})
local ring1=add(118,{RESISTANCE0_NAME=50,ITEM_MOD_STAMINA_SHORT=8},{equipLoc="INVTYPE_FINGER",subclass=0})
local ring2=add(119,{ITEM_MOD_STAMINA_SHORT=4,ITEM_MOD_STRENGTH_SHORT=3,ITEM_MOD_AGILITY_SHORT=3},{equipLoc="INVTYPE_FINGER",subclass=0})
equipment[11],equipment[12]=ring1,ring2;hover(ring)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]:find("Yes") and GameTooltip.lines[1]:find("replace Ring 2"),"Screenshot ring gets one recommendation identifying the actual beneficial replacement")
check(GameTooltip.lines[1]:find("37.9%%"),"Ring percentage compares its score with the recommended equipped ring")
local count=#GameTooltip.lines;callback(GameTooltip,{hyperlink=ring});check(#GameTooltip.lines==count,"Repeated callback cannot duplicate the one-line answer")
equipment[11]=ring;hover(ring);check(#GameTooltip.lines==0,"Identical equipped ring does not recommend a duplicate")
p:ClearGearCache();statsReads=0;p:ReadGearItem(chain);p:ReadGearItem(chain)
check(statsReads==1,"Simple recommendations preserve native item caching")
event("PLAYER_EQUIPMENT_CHANGED",7);check(not next(p.gearCache),"Equipment changes invalidate score inputs")
BUILD_VERSION="1.60.2";hover(leather);check(#GameTooltip.lines==0,"Forever model is not silently used on another client version")
BUILD_VERSION="1.60.1";p:ToggleSettings();p:SelectSettingsPage("gear")
check(p.settingsPages.gear:IsShown() and p.checks.gearAdvice and not p.checks.gearDetails,"Settings no longer offer the removed verbose display")
local bisHelm=add(12952,{ITEM_MOD_STAMINA_SHORT=21},{equipLoc="INVTYPE_HEAD",subclass=4})
equipment[1]=add(120,{ITEM_MOD_STAMINA_SHORT=30},{equipLoc="INVTYPE_HEAD",subclass=4})
hover(bisHelm)
check(#GameTooltip.lines==2 and GameTooltip.lines[1]:find("PROTECTION GOAL",1,true) and GameTooltip.lines[2]=="Protection: No upgrade","A goal membership never overrides a lower equipped-item score")
equipment[1]=add(121,{ITEM_MOD_STAMINA_SHORT=10},{equipLoc="INVTYPE_HEAD",subclass=4})
hover(bisHelm)
check(#GameTooltip.lines==2 and GameTooltip.lines[2]:find("Yes - +110.0%",1,true),"BiS highlights coexist with the unchanged weighted upgrade verdict")
-- User's level-35 screenshots: reproduce the old hit-heavy scores, but require
-- the safer default verdict and resolve native fixed Defense without rating.
function UnitLevel()return 35 end
local oldRating,oldBonus=GetCombatRating,GetCombatRatingBonus
function GetCombatRating()return 0 end
function GetCombatRatingBonus()return 0 end
local grips=add(286662,{RESISTANCE0_NAME=36,ITEM_MOD_STAMINA_SHORT=4},{equipLoc="INVTYPE_HAND",subclass=1})
tooltipLines[grips]={{leftText="Equip: Improves your chance to hit by 1.0%."}}
local gauntlets=add(9435,{RESISTANCE0_NAME=149,ITEM_MOD_STRENGTH_SHORT=13,ITEM_MOD_STAMINA_SHORT=5},{equipLoc="INVTYPE_HAND",subclass=3})
p:ClearGearCache();equipment[10]=gauntlets;hover(grips)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","Deep-Dweller's cloth grips cannot trade 113 armor for hit under the default tank policy")
local oath=add(274599,{RESISTANCE0_NAME=52,ITEM_MOD_AGILITY_SHORT=6},{equipLoc="INVTYPE_WRIST",subclass=2})
tooltipLines[oath]={{leftText="Equip: Improves your chance to hit by 0.9%."}}
local golden=add(6040,{RESISTANCE0_NAME=96,ITEM_MOD_STRENGTH_SHORT=6,ITEM_MOD_STAMINA_SHORT=5},{equipLoc="INVTYPE_WRIST",subclass=3})
equipment[9]=golden;hover(oath)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","Oathbound leather bracers cannot sacrifice mail armor and Stamina for hit by default")
local risen=add(287002,{RESISTANCE0_NAME=222,ITEM_MOD_STRENGTH_SHORT=8,ITEM_MOD_STAMINA_SHORT=15,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=8})
tooltipLines[risen]={{leftText="Equip: Increased Defense +8."}}
equipment[7]=chain;p:ClearGearCache()
check(not p:ReadGearItem(risen).partial and p:ReadGearItem(risen).stats.defense==8,"Risen Sentry's fixed +8 Defense resolves even with zero rating conversion data")
hover(risen)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +35.8% piece upgrade","Risen Sentry's Links produce a clear positive Balanced verdict against the screenshot chain legs")
items[risen].stats.ITEM_MOD_DEFENSE_SKILL_SHORT=8;p:ClearGearCache()
check(p:ReadGearItem(risen).stats.defense==8,"Displayed Defense and raw stat aliases never double count")
local cloak=add(123,{RESISTANCE0_NAME=40,ITEM_MOD_STAMINA_SHORT=10,ITEM_MOD_SPELL_POWER_SHORT=50},{equipLoc="INVTYPE_CLOAK",subclass=1})
check(upgrade(cloak,old).yes,"Cloaks are not incorrectly rejected for their normal cloth classification")
local late=add(122,{RESISTANCE0_NAME=50,ITEM_MOD_HASTE_RATING_SHORT=1})
p:ClearGearCache();check(p:ReadGearItem(late).partial,"Unresolved secondary data initially remains quiet")
tooltipLines[late]={{leftText="Equip: Increases haste by 1%."}}
check(not p:ReadGearItem(late).partial,"A later readable tooltip retries instead of keeping a cached incomplete item forever")
local mithril=add(7919,{RESISTANCE0_NAME=188,ITEM_MOD_EXTRA_ARMOR_SHORT=80,ITEM_MOD_STAMINA_SHORT=8},
    {equipLoc="INVTYPE_HAND",subclass=4,required=40})
tooltipLines[mithril]={{leftText="188 Armor"},{leftText="+8 Stamina"},{leftText="+80 Armor"}}
p:ClearGearCache()
check(p:ReadGearItem(mithril).stats.armor==268,"Heavy Mithril counts 188 base plus 80 bonus armor")
equipment[10]=gauntlets;hover(mithril)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +22.8% piece upgrade at level 40","Future Plate upgrades say Yes with their level rather than being marked as vendor gear")
function UnitLevel()return 39 end
p:ClearGearCache();hover(mithril)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +22.8% piece upgrade at level 40","The user's level-39 example explicitly recommends keeping the level-40 gloves")
function UnitLevel()return 40 end
p:ClearGearCache();hover(mithril)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +22.8% piece upgrade","At level 40 the screenshot Plate gloves become a Balanced upgrade over the mail gloves")
items[mithril].stats.RESISTANCE0_NAME=268;p:ClearGearCache()
check(p:ReadGearItem(mithril).stats.armor==268,"A native armor total that already contains the bonus is never doubled")
items[mithril].stats.RESISTANCE0_NAME=188;tooltipLines[mithril]={{leftText="188 Armor"},{leftText="Set: +80 Armor"}}
p:ClearGearCache()
check(p:ReadGearItem(mithril).stats.armor==188,"Conditional set armor is not treated as a permanent bonus")
local weakPlate=add(124,{RESISTANCE0_NAME=150,ITEM_MOD_STAMINA_SHORT=5},{equipLoc="INVTYPE_HAND",subclass=4,required=40})
check(not upgrade(weakPlate,gauntlets).yes,"Reaching 40 does not automatically endorse a worse Plate piece over good mail")
function UnitLevel()return 39 end
p:ClearGearCache();hover(weakPlate)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","A future level requirement does not turn genuinely worse Plate into an upgrade")
local futureMail=add(125,{RESISTANCE0_NAME=300,ITEM_MOD_STAMINA_SHORT=20},{equipLoc="INVTYPE_HAND",subclass=3,required=45})
hover(futureMail)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]:find("Yes",1,true) and GameTooltip.lines[1]:find("at level 45",1,true),"Future-level handling applies to all equipment, not just Plate")
local wrongClass=add(126,{RESISTANCE0_NAME=1000,ITEM_MOD_STAMINA_SHORT=100},{equipLoc="INVTYPE_HAND",subclass=4,required=45})
tooltipLines[wrongClass]={{leftText="Classes: Warrior"}};hover(wrongClass)
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: No upgrade","A future level cannot bypass permanent class restrictions")
function UnitLevel()return 60 end
GetCombatRating,GetCombatRatingBonus=oldRating,oldBonus;p:ClearGearCache()
check(#MARKS==0 and #SENT_CHAT==0,"Gear advice still never equips or sends messages")
UnitHealthMax=originalHealthMax
print("PASS: "..n.." single-verdict Protection gear, score percentage and screenshot regressions.")
