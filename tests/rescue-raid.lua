local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function member(name,class)return {name=name,class=class,level=60,realm="ExampleRealm",online=true,role="HEALER"}end
GROUP,RAID=true,true
UNITS={player=member("Tank","PALADIN")};UNITS.raid1=UNITS.player
for i=2,40 do UNITS["raid"..i]=member("Healer"..i..string.rep("a",55),"PRIEST")end
function GetNormalizedRealmName()return "ExampleRealm"end
function UnitFullName(unit)local u=UNITS[unit];if u then return u.name,u.realm end end
function UnitLevel(unit)return UNITS[unit] and UNITS[unit].level end
function UnitIsConnected(unit)return UNITS[unit] and UNITS[unit].online end
function UnitCanAssist(_,unit)return UNITS[unit] and not UNITS[unit].hostile or false end
function UnitGroupRolesAssigned(unit)return UNITS[unit] and UNITS[unit].role end
local info=C_Spell.GetSpellInfo
C_Spell.GetSpellInfo=function(id)if id==19752 then return {name="Divine Intervention",spellID=id}end;return info(id)end
KNOWN[19752]=true;C_Spell.IsSpellUsable=function()return true end
function SecureCmdOptionParse(text)
    if text=="[@player,party] PTK" then return nil end
    for identity,kind in text:gmatch("%[@([^,]+),(%a+),help,nodead%]")do
        if (kind=="raid" and RAID) or (kind=="party" and not RAID) then
            for i=1,(RAID and 40 or 4)do
                local u=UNITS[(RAID and "raid" or "party")..i]
                if u and u.name.."-"..u.realm==identity and not u.dead and not u.hostile then return text:match("%]%s+([^%]]+)$"),identity end
            end
        end
    end
end
p:RefreshRescue();check(not p.rescueMacro,"Raids remain disallowed until explicitly enabled")
p.db.diAllowRaid=true;p:RefreshRescue()
check(p.rescueMacro and #p.rescueMacro<=1023,"A large raid produces a bounded secure macro")
check(#p.rescueCandidates<p.rescueTotal and p.rescueTotal==39,"Macro overflow is an explicit shortlist, not total failure")
for _,entry in ipairs(p.rescueCandidates)do check(entry.name~="Tank" and entry.class=="PRIEST","Only eligible non-self raid members are prepared")end
local preferred=UNITS.raid40.name.."-ExampleRealm"
p.db.diPreferred=preferred;p:RefreshRescue()
check(p.rescueCandidates[1].identity==preferred,"Preferred recipient survives the large-raid capacity limit")
check(p.rescueMacro:find(",raid,help,nodead",1,true) and not p.rescueMacro:find("[group:raid]",1,true),"Raid actions require current raid membership")
local macro=p.rescueMacro
COMBAT=true
UNITS.raid2=UNITS.raid40;UNITS.raid40=member("Warrior","WARRIOR")
p:RefreshRescue();check(p.rescueDirty and p.rescueMacro==macro,"Raid-slot changes do not rewrite combat actions")
local _,selected=SecureCmdOptionParse(macro:match("\n/cast (.+)$"))
check(selected==preferred,"Raid-slot changes still select the named preferred healer")
UNITS.raid2.dead=true
local _,nextSelected=SecureCmdOptionParse(macro:match("\n/cast (.+)$"))
check(nextSelected~=preferred and nextSelected~=UNITS.raid40.name.."-ExampleRealm","Dead healer falls back without selecting the new warrior")
for _,u in pairs(UNITS)do if u~=UNITS.player then u.dead=true end end
check(SecureCmdOptionParse(macro:match("\n/cast (.+)$"))==nil,"All prepared raid recipients dead means no action")
RAID=false
check(SecureCmdOptionParse(macro:match("\n/cast (.+)$"))==nil,"Leaving the raid invalidates its prepared membership conditions")
RAID=true;COMBAT=false
p:ToggleSettings();COMBAT=true
p.checks.diAllowRaid.scripts.OnClick(p.checks.diAllowRaid)
check(p.db.diAllowRaid,"Raid policy changes wait until combat ends")
COMBAT=false;p.db.diAllowRaid=false;p:RefreshRescue()
check(not p.rescueMacro,"Disabling raids clears their secure action")
local saved=PaladinTankKitDB
PaladinTankKitDB={showDI=false,diHealersOnly=true,diPreferredOnly=true,diAllowRaid=true};p:InitializeDB()
check(not p.db.showDI and p.db.diHealersOnly and p.db.diPreferredOnly and p.db.diAllowRaid,"Existing explicit settings survive the changed defaults")
PaladinTankKitDB=saved
print("PASS: "..n.." raid rescue, capacity and default-migration checks.")
