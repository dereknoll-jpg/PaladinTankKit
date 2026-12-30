local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
local spellInfo=C_Spell.GetSpellInfo
C_Spell.GetSpellInfo=function(id)if id==19752 then return {name="Divine Intervention",spellID=19752,iconID=19752}end;return spellInfo(id)end
local usable=true
C_Spell.IsSpellUsable=function()return usable end
KNOWN[19752]=true
function GetNormalizedRealmName()return "HomeRealm" end
function UnitFullName(unit)local u=UNITS[unit];if u then return u.name,u.realm or "HomeRealm"end end
function UnitLevel(unit)return UNITS[unit] and UNITS[unit].level or 60 end
function UnitIsConnected(unit)return UNITS[unit] and UNITS[unit].online~=false or false end
function UnitCanAssist(_,unit)return UNITS[unit] and UNITS[unit].friendly~=false or false end
function UnitGroupRolesAssigned(unit)return UNITS[unit] and UNITS[unit].role or "NONE"end
function SecureCmdOptionParse(text)
    if text=="[@player,party] PTK" then return nil end
    for identity in text:gmatch("%[@([^,]+),party,help,nodead%]")do
        for i=1,4 do
            local u=UNITS["party"..i]
            if u and u.name.."-"..(u.realm or "HomeRealm")==identity and not u.dead and u.friendly~=false then
                return text:match("%]%s+([^%]]+)$"),identity
            end
        end
    end
end
local function member(name,class,role)return {name=name,class=class,role=role or "DAMAGER",level=60,online=true,friendly=true}end
UNITS={player=member("Tank","PALADIN"),target=member("Enemy","WARRIOR"),party1=member("Priest","PRIEST","HEALER"),
    party2=member("OtherPally","PALADIN"),party3=member("Druid","DRUID"),party4=member("Shaman","SHAMAN")}
check(p.db.showDI and not p.db.diAllowRaid and not p.db.diHealersOnly and not p.db.diPreferredOnly and not p.rescueButton:GetAttribute("type1"),"New defaults enable DI, leave restrictions/raids off and do not arm an unknown spell")
p.db.showDI=true;p:RefreshRescue()
check(p.rescueButton:GetAttribute("type1")=="macro" and #p.rescueCandidates==4,"Only a known spell and eligible precombat party arm the button")
check(p.rescueButton:IsShown() and p.rescueButton.stateDrivers.visibility=="[group] show; hide",
    "Divine Intervention is visible in a group through a secure visibility rule")
GROUP=false;p:RefreshRescue()
check(not p.rescueButton:IsShown() and not p.rescueButton:GetAttribute("type1"),
    "Divine Intervention is hidden and unarmed when solo")
GROUP=true;p:RefreshRescue()
check(p.rescueCandidates[1].name=="Priest","Healer role is preferred without excluding resurrection-class damage specs")
check(p.rescueMacro:find("@Priest%-HomeRealm,party,help,nodead") and not p.rescueMacro:find("@party1",1,true),"Actions use qualified names with live membership and life conditions")
check(not p.rescueMacro:find("[]",1,true) and not p.rescueMacro:find("/target",1,true) and not p.rescueMacro:find("/run",1,true),"No unconditional cast, target change or insecure script exists")
check(not p.rescueButton:GetAttribute("type2") and not p.rescueButton:GetAttribute("type3"),"Settings and hide clicks cannot cast DI")
check(p.rescueButton:GetAttribute("useOnKeyDown")==false,"Only the release action casts; key-down does not duplicate it")

-- Independent model of native secure-condition selection. Production has no
-- Lua casting routine. This does not execute the WoW client or sacrifice a toon.
local function press()
    local macro=p.rescueButton:GetAttribute("macrotext1")
    if not macro or not GROUP or RAID or DEAD then return end
    for conditions in macro:gmatch("%[(@[^%]]+)%]")do
        local identity=conditions:match("^@([^,]+),party,help,nodead$")
        assert(identity,"Unexpected secure action conditions")
        for i=1,4 do
            local u=UNITS["party"..i]
            if u and u.name.."-"..(u.realm or "HomeRealm")==identity and not u.dead and u.friendly~=false then
                -- The client rejects offline, cooldown, reagent, range and LOS
                -- failures. They do not authorize an unrelated fallback target.
                if u.online==false or u.inRange==false or u.lineOfSight==false or not usable then return end
                local cd=COOLDOWNS[19752]
                if cd and cd.startTime+cd.duration>NOW then return end
                return identity
            end
        end
    end
end
local target=UNITS.target
local originalButton=p.rescueButton;local frameCount=#FRAMES
p.rescueButton=nil;COMBAT=true;p:CreateRescue()
check(#FRAMES==frameCount and p.rescueCreatePending,"First rescue-button creation in combat is deferred")
p.rescueButton=originalButton;p.rescueCreatePending=nil;COMBAT=false
for mask=0,15 do
    for i=1,4 do UNITS["party"..i].dead=math.floor(mask/2^(i-1))%2==1 end
    local selected=press()
    local expected
    for _,entry in ipairs(p.rescueCandidates)do
        local u=UNITS[entry.unit]
        if not u.dead then expected=entry.identity;break end
    end
    check(selected==expected,"All living/dead recipient combinations select a valid fallback or no action")
end
check(UNITS.target==target,"Enemy selection remains untouched")
for i=1,4 do UNITS["party"..i].dead=false end
for _,field in ipairs({"online","inRange","lineOfSight","friendly"})do
    for i=2,4 do UNITS["party"..i].dead=true end
    UNITS.party1[field]=false
    check(not press(),"An invalid sole recipient cannot trigger a rescue: "..field)
    UNITS.party1[field]=true
    for i=2,4 do UNITS["party"..i].dead=false end
end
GROUP=false;check(not press(),"Leaving the party blocks the previously armed macro")
GROUP=true;RAID=true;check(not press(),"Converting to a raid cannot use the party-only action")
RAID=false;DEAD=true;check(not press(),"A dead player cannot cast")
DEAD=false;usable=false;check(not press(),"Reagent or other native usability failures cannot cast")
usable=true;COOLDOWNS[19752]={startTime=NOW,duration=3600,isEnabled=true}
check(not press(),"Cooldown prevents a cast")
COOLDOWNS[19752]=nil
local oldPriest=UNITS.party1
COMBAT=true;event("PLAYER_REGEN_DISABLED")
local oldMacro=p.rescueMacro
UNITS.party1=member("Warrior","WARRIOR");UNITS.party2=oldPriest
event("GROUP_ROSTER_UPDATE")
check(p.rescueDirty and p.rescueMacro==oldMacro and press()=="Priest-HomeRealm","Roster reordering never rewrites protected actions or redirects onto a warrior")
UNITS.party2=member("Priest","WARRIOR");UNITS.party2.realm="DifferentRealm"
UNITS.party3.dead=true;UNITS.party4.dead=true
check(not press(),"A same-short-name stranger cannot replace an approved qualified recipient")
UNITS.party1=member("NewHealer","PRIEST","HEALER")
check(not press(),"New members cannot silently enter the precombat recipient list")
p:ToggleSettings();local oldOption=p.db.showDI
p.checks.showDI.scripts.OnClick(p.checks.showDI)
check(p.db.showDI==oldOption,"Secure feature toggles are explicitly blocked until combat ends")
p:Command("off");check(p.db.enabled,"Master disable cannot leave a hidden armed rescue binding during combat")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(not p.rescueDirty and press()=="NewHealer-HomeRealm","Precombat list refresh resumes after combat")
p.db.diHealersOnly=true;p:RefreshRescue()
check(#p.rescueCandidates==1 and p.rescueCandidates[1].name=="NewHealer","Healer-only mode excludes non-healer roles")
p.db.diHealersOnly=false
UNITS.party2=member("OtherPally","PALADIN");UNITS.party3.dead=false;UNITS.party4.dead=false
p.db.diPreferred="Shaman-HomeRealm";p:RefreshRescue()
check(press()=="Shaman-HomeRealm","Preferred recipient is first")
p.db.diPreferredOnly=true;p:RefreshRescue();UNITS.party4.dead=true
check(not press(),"Preferred-only mode never casts on another target")
UNITS.party4.dead=false;p.db.diPreferredOnly=false;p.db.diPreferred=""
for _,class in ipairs({"WARRIOR","MAGE","ROGUE","HUNTER","WARLOCK","PRIEST","DRUID","PALADIN","SHAMAN"})do
    UNITS.party1=member("Test",class);UNITS.party2=nil;UNITS.party3=nil;UNITS.party4=nil
    p:RefreshRescue()
    local eligible=class=="PRIEST" or class=="DRUID" or class=="PALADIN" or class=="SHAMAN"
    check((press()~=nil)==eligible,"Eligibility class filter: "..class)
    UNITS.party1.level=1;p:RefreshRescue();check(not press(),"Characters below resurrection training level are excluded")
end
UNITS.party1=member("Bad];/cast Evil","PRIEST");p:RefreshRescue()
check(not press(),"Names cannot inject macro syntax")
UNITS.party1=member("Test","PRIEST")
local savedFull=UnitFullName;function UnitFullName()return SECRET,SECRET end
p:RefreshRescue();check(not press(),"Secret identities do not arm a spell")
UnitFullName=savedFull;p:RefreshRescue()
local realKnown=KNOWN[19752];KNOWN[19752]=false;p:RefreshRescue()
check(not press(),"Unlearned DI never arms a secure action")
KNOWN[19752]=realKnown;p:RefreshRescue()
local nativeParser=SecureCmdOptionParse
SecureCmdOptionParse=nil;p:RefreshRescue()
check(not press() and p.rescueCompileError,"An unavailable native condition parser leaves DI unarmed")
SecureCmdOptionParse=function()return "PTK","player"end;p:RefreshRescue()
check(not press(),"A native party condition that unexpectedly includes self fails closed")
SecureCmdOptionParse=function(text)if text=="[@player,party] PTK" then return nil end;return "Divine Intervention","target"end
p:RefreshRescue();check(not press(),"An unexpected current-target parser result cannot arm DI")
SecureCmdOptionParse=nativeParser;p:CheckRescueRecipients()
check(press()=="Test-HomeRealm","Recipient dry run validates native conditions without casting")
local calls=0;local realFull=UnitFullName
UnitFullName=function(...)calls=calls+1;return realFull(...)end
p.rescueStateAt=nil;p:RescueStatus(NOW);local firstCalls=calls;p:RescueStatus(NOW)
check(calls==firstCalls and firstCalls<=4,"Readiness shares a bounded party snapshot instead of scanning per candidate or render frame")
UnitFullName=realFull
p.rescueStateAt=nil;check(p:RescueStatus(NOW).ready,"Readable native readiness allows a ready glow")
COMBAT=true;UNITS.party1.online=false;p.rescueStateAt=nil
check(not p:RescueStatus(NOW).ready,"An offline first recipient cannot produce a misleading ready glow")
COMBAT=false;UNITS.party1.online=true
C_Spell.IsSpellInRange=function()return false end;p.rescueStateAt=nil
check(not p:RescueStatus(NOW).ready,"Known out-of-range recipient removes the ready glow")
C_Spell.IsSpellInRange=nil
usable=false;p.rescueStateAt=nil;check(not p:RescueStatus(NOW).ready,"Missing reagent/usability removes the ready glow")
usable=true;p.db.showDI=false;p:RefreshRescue()
check(not press() and not p.rescueButton:IsShown(),"Disabling outside combat clears both action and button")
check(#MARKS==0 and #SENT_CHAT==0,"DI setup and tests never mark or send chat")
print("PASS: "..n.." secure DI checks (selection model and protected actions; native casts require client verification).")
