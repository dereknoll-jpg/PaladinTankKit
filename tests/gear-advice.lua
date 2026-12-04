local p,n=TEST_NS,0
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
function GetHitModifier()return 7 end
function GetSpellHitModifier()return 16 end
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
check(upgrade(spellCloth,old).yes,"Armor class alone cannot invalidate a genuine higher Protection score")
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
check(not upgrade(plate,old,{level=26}).yes,"Plate remains blocked before proficiency level")
local high=add(117,{ITEM_MOD_STAMINA_SHORT=1000},{required=61})
check(not upgrade(high,old).yes,"Unmet level requirement is No even for a higher score")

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
check(#GameTooltip.lines==1 and GameTooltip.lines[1]=="Protection: Yes - +20.0% upgrade","A clean improvement produces exactly one Yes/percentage line")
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
check(#MARKS==0 and #SENT_CHAT==0,"Gear advice still never equips or sends messages")
UnitHealthMax=originalHealthMax
print("PASS: "..n.." single-verdict Protection gear, score percentage and screenshot regressions.")
