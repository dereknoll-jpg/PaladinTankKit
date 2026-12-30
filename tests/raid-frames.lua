local kit, total = TEST_NS, 0
local function check(condition, message)
    assert(condition, message)
    total = total + 1
end
UIParent:SetSize(1920,1440)

local function applyVisibility(frame)
    local rule = frame.stateDrivers.visibility
    if not rule then return end
    for clause in rule:gmatch("[^;]+") do
        clause = clause:match("^%s*(.-)%s*$")
        local conditions, outcome = clause:match("^%[(.-)%]%s+(%a+)$")
        local matched, unit = true, "player"
        if conditions then
            unit = conditions:match("@([%w]+)") or unit
            for condition in conditions:gmatch("[^,]+") do
                if condition:sub(1, 1)~="@" then
                    local member = UNITS[unit]
                    local values = {
                        ["group:raid"]=RAID, ["group:party"]=GROUP and not RAID,
                        ["nogroup:raid"]=not RAID, ["nogroup"]=not GROUP,
                        exists=member~=nil, noexists=member==nil,
                        help=member~=nil and not member.hostile, harm=member~=nil and member.hostile==true,
                        nodead=member~=nil and not member.dead,
                        combat=COMBAT, nocombat=not COMBAT,
                    }
                    assert(values[condition]~=nil, "Unknown secure visibility condition "..condition)
                    matched = matched and values[condition]
                end
            end
        else outcome = clause end
        assert(outcome=="show" or outcome=="hide", "Unknown secure visibility outcome "..tostring(outcome))
        if matched then
            local wasShown = frame.shown
            frame.shown = outcome=="show"
            local handler = frame.scripts[frame.shown and "OnShow" or "OnHide"]
            if handler and wasShown~=frame.shown then handler(frame) end
            return
        end
    end
end

local rosterCount = 0
function GetNumGroupMembers() return rosterCount end
function GetRaidRosterInfo(index)
    local unit = UNITS["raid"..index]
    if unit then
        return unit.name, unit.rank or 0, math.ceil(index/5), 60, "Paladin", unit.class, "Blackrock Mountain",
            true, unit.dead or false, "NONE", false, unit.role
    end
end
function UnitCanAssist(_,unit) return UNITS[unit]~=nil and not UNITS[unit].hostile end
function UnitIsConnected(unit) return UNITS[unit]~=nil and not UNITS[unit].offline end
function UnitGroupRolesAssigned(unit) return UNITS[unit] and UNITS[unit].role or "NONE" end
function UnitIsGroupLeader(unit) return UNITS[unit or "player"] and UNITS[unit or "player"].rank==2 end
function UnitIsGroupAssistant(unit) return UNITS[unit or "player"] and UNITS[unit or "player"].rank==1 end
function UnitPowerType(unit) if UNITS[unit] then return 0,"MANA" end end
function UnitPower(unit) return UNITS[unit] and UNITS[unit].mana end
function UnitPowerMax(unit) return UNITS[unit] and UNITS[unit].manaMax end
RAID_CLASS_COLORS = {
    PALADIN={r=.96,g=.55,b=.73}, MAGE={r=.25,g=.78,b=.92},
}
local function setRaid(count)
    GROUP, RAID, rosterCount = count>0, count>0, count
    for index=1,40 do
        UNITS["raid"..index] = index<=count and {
            name="Raid member "..index, class="PALADIN", health=1000+index, healthMax=2000,
            mana=400,manaMax=1000,
            guid="Player-1234-"..index,
        } or nil
    end
end
local function rosterEvent()
    local events = kit.unitFrameEvents
    assert(events.events.GROUP_ROSTER_UPDATE, "Raid frames use the supported roster event")
    events.scripts.OnEvent(events,"GROUP_ROSTER_UPDATE")
    local blizzard = kit.blizzardFrameEvents
    blizzard.scripts.OnEvent(blizzard,"GROUP_ROSTER_UPDATE")
    for unit,frame in pairs(kit.unitFrames) do
        if unit:find("^raid%d+$") or unit:find("^party%d+$") then
            applyVisibility(frame)
            for _,button in pairs(frame.blessings or {}) do applyVisibility(button) end
        end
    end
end
local function regen()
    local events = kit.unitFrameEvents
    events.scripts.OnEvent(events,"PLAYER_REGEN_ENABLED")
    rosterEvent()
end

local nativeParent = CreateFrame("Frame",nil,UIParent)
local nativeRaid = CreateFrame("Frame","CompactRaidFrameContainer",nativeParent)
nativeRaid.protected = true
local nativeParty = CreateFrame("Frame","PartyFrame",nativeParent)
local nativeCompactParty = CreateFrame("Frame","CompactPartyFrame",nativeParent)
setRaid(0)
UNITS.player = {name="Derek",health=900,healthMax=1000,class="PALADIN"}
UNITS.party1 = {name="Party member",health=800,healthMax=900,class="WARRIOR"}
KNOWN[1022],KNOWN[1044],KNOWN[633] = true,true,true
check(not kit.db.unitFrameRaid and nativeRaid:IsVisible(),"Existing saves leave raid replacement opt-in")

SlashCmdList.PALADINTANKKIT("settings")
kit.settingsTabs.frames.scripts.OnClick(kit.settingsTabs.frames,"LeftButton")
local function pageButton(page,label,anchorY)
    for _,frame in ipairs(FRAMES) do
        if frame.parent==page and frame.label and frame.label.text==label
            and (not anchorY or frame.point[3]==anchorY) then return frame end
    end
    error("Missing Settings button "..label)
end
local function press(button)
    button.scripts.OnClick(button,"LeftButton")
end
local function click(key)
    local row = assert(kit.checks[key],"Missing Settings toggle "..key)
    press(row)
end
local tabs=kit.unitFrameTabs
check(kit.unitFrameNav:IsShown() and tabs.frames.selected and kit.settingsPages.frames:IsShown(),
    "Entering Unit frames selects its Solo tab")
press(tabs.frameAuras)
check(kit.settingsPages.frameAuras:IsShown() and tabs.frameAuras.selected and not tabs.frames.selected,
    "Auras can be selected independently from Solo")
press(tabs.raidFrames)
check(kit.settingsPages.raidFrames:IsShown() and tabs.raidFrames.selected,
    "The Unit frames tabs link directly to the Raid controls")
click("unitFrameRaid")
check(not nativeRaid:IsVisible() and nativeParty:IsVisible() and nativeCompactParty:IsVisible(),
    "Prepared raid replacement parks only the native raid container before grouping")
check(not kit.unitFrameRaidHandle:IsShown(),"The live raid header remains hidden outside a raid")
press(tabs.partyFrames)
check(kit.settingsPages.partyFrames:IsShown() and tabs.partyFrames.selected and not tabs.raidFrames.selected,
    "Party has its own selected tab with its frame controls")
click("unitFrameParty")
press(tabs.raidFrames)
press(kit.settingsTabs.appearance)
check(not kit.unitFrameNav:IsShown(),"Unit frame subtabs hide outside their Settings section")
press(kit.settingsTabs.frames)
check(kit.settingsPages.raidFrames:IsShown() and tabs.raidFrames.selected,
    "Returning to Unit frames restores the last selected subtab")
local frames = kit.unitFrames
local first, twentieth, twentyFirst, last = frames.raid1, frames.raid20, frames.raid21, frames.raid40
check(first and twentieth and twentyFirst and last,"Raid enable prepares every secure slot outside combat")
local registry = RAID_CLIQUE_REGISTRATIONS or ClickCastFrames
for index=1,40 do
    local unit = "raid"..index
    local frame = frames[unit]
    check(frame.protected and frame:GetAttribute("unit")==unit and frame:GetAttribute("*type1")=="target"
        and frame.scripts.OnClick==frame.templateOnClick and registry[frame],
        unit.." is a secure Clique-compatible native unit button")
end
check(not nativeRaid:IsVisible() and nativeParty:GetParent()~=nativeParent and nativeCompactParty:GetParent()~=nativeParent,
    "The party replacement can be enabled independently alongside prepared raid frames")

GROUP = true
rosterEvent()
check(frames.party1:IsShown() and not first:IsShown(),"Native rules show a party member outside a raid")
COMBAT = true
local preRaidPoint = twentieth.point
setRaid(20)
rosterEvent()
check(first:IsShown() and twentieth:IsShown() and not twentyFirst:IsShown() and not last:IsShown()
    and not frames.party1:IsShown(),"A twenty-member raid shows its own members and suppresses party cards")
check(twentieth.point==preRaidPoint and not nativeRaid:IsVisible(),
    "Party-to-raid conversion in combat shows TankKit without moving anchors or exposing Blizzard duplicates")
check(first.health.value==1001 and twentieth.health.value==1020,"Raid health resolves the corresponding native token")
check(not nativeRaid:IsVisible() and nativeRaid:IsShown(),"An active raid replacement parks the Blizzard container without changing its own state")
local previousTarget=UNITS.target
local function target(member)
    UNITS.target=member
    local events=kit.unitFrameEvents
    events.scripts.OnEvent(events,"PLAYER_TARGET_CHANGED")
end
local function goldEdge(frame)
    return frame.armorChassis[2].texture:find("UnitRaidTargetEdge$",1)~=nil
end
check(first.armorChassis[2].vertexColor[1]<.7 and not goldEdge(first),"Idle raid armor has subdued gold")
target(UNITS.raid1)
check(goldEdge(first) and not goldEdge(twentieth) and registry[first],
    "A friendly target gains the bright edge during combat without disturbing Clique")
target(UNITS.raid20)
check(not goldEdge(first) and goldEdge(twentieth),"Changing targets transfers the gold edge")
UNITS.raid1,UNITS.raid20=UNITS.raid20,UNITS.raid1
rosterEvent()
check(goldEdge(first) and not goldEdge(twentieth),"The highlight follows a target across roster slots in combat")
UNITS.raid1,UNITS.raid20=UNITS.raid20,UNITS.raid1
rosterEvent()
target(nil)
check(not goldEdge(first) and not goldEdge(twentieth),"Clearing the target restores subdued raid edges")
target(previousTarget)
COMBAT = false
regen()
check(not kit.unitFrameRaidHandle:IsShown() and first:IsShown(),"Locked raid cards show without the layout handle")
click("unitFramesLocked")
check(kit.unitFrameRaidHandle:IsShown() and kit.unitFrameRaidHandle:IsMouseEnabled()
    and kit.unitFrameRaidHandle.label.text:find("Raid 20",1,true),"Unlocking shows the live raid layout handle")
COMBAT=true
kit.unitFrameEvents.scripts.OnEvent(kit.unitFrameEvents,"PLAYER_REGEN_DISABLED")
check(not kit.unitFrameRaidHandle:IsShown() and first:IsShown(),"Combat hides the movement handle, preserving raid cards")
COMBAT=false
regen()
check(kit.unitFrameRaidHandle:IsShown(),"An unlocked layout restores its handle after combat")
click("unitFramesLocked")
check(not kit.unitFrameRaidHandle:IsShown() and first:IsShown(),"Locking hides only the movement handle")

local twentiethPoint, lastPoint = twentieth.point, last.point
COMBAT = true
setRaid(40)
rosterEvent()
check(last:IsShown() and last.health.value==1040 and twentyFirst:IsShown(),
    "Existing secure cards show newly joined raid members during combat through raid40")
check(twentieth.point==twentiethPoint and last.point==lastPoint and registry[last],
    "Combat roster growth preserves anchors and Clique registration")
UNITS.raid40.health=760
local resource = last.resourceEvents
resource.scripts.OnEvent(resource,"UNIT_HEALTH",SECRET)
check(last.health.value==760,"Raid40 scoped resource events repaint even when the event token is restricted")
setRaid(20)
rosterEvent()
check(twentieth:IsShown() and not twentyFirst:IsShown() and not last:IsShown(),
    "Leaving members hide securely during combat")
COMBAT = false
regen()

setRaid(40)
rosterEvent()
local function framePosition(frame)
    return frame.point[4]*frame:GetScale(),frame.point[5]*frame:GetScale()
end
local function near(a,b) return math.abs(a-b)<.001 end
local function noOverlaps(count)
    for index=1,count do
        local a = frames["raid"..index]
        local ax,ay = framePosition(a)
        for nextIndex=index+1,count do
            local b = frames["raid"..nextIndex]
            local bx,by = framePosition(b)
            local combinedWidth = (a.width*a:GetScale()+b.width*b:GetScale())/2
            local combinedHeight = (a.height*a:GetScale()+b.height*b:GetScale())/2
            if math.abs(ax-bx)<combinedWidth-.001 and math.abs(ay-by)<combinedHeight-.001 then return false end
        end
    end
    return true
end
check(noOverlaps(40),"All forty live positions avoid overlapping card click areas")
local unmodifiedSlots = {}
for index=1,40 do
    local x,y = framePosition(frames["raid"..index])
    unmodifiedSlots[index] = {x=x,y=y}
end
local function hasSlot(unit, slot)
    local x,y = framePosition(frames[unit])
    return near(x,unmodifiedSlots[slot].x) and near(y,unmodifiedSlots[slot].y)
end
UNITS.raid1.role, UNITS.raid2.role, UNITS.raid3.role = "DAMAGER","TANK",SECRET
UNITS.raid4.role, UNITS.raid5.role = "HEALER","TANK"
UNITS.raid2.rank, UNITS.raid4.rank = 2,1
check(kit.db.unitFrameRaidSort=="roster","The raid keeps native roster order by default")
press(kit.raidSortButton)
check(kit.db.unitFrameRaidSort=="role","The Raid page provides a role-sort control")
check(hasSlot("raid2",1) and hasSlot("raid5",2) and hasSlot("raid4",3)
    and hasSlot("raid1",4) and hasSlot("raid3",5),
    "Role sorting puts tanks first, then healer, damage and unassigned, with stable raid-token ties")
local roles = kit.unitFrameEvents
check(roles.events.PLAYER_ROLES_ASSIGNED and roles.events.ROLE_CHANGED_INFORM,
    "Role assignment uses the supported native role events")
local originalAnchor = frames.raid4.point
COMBAT = true
UNITS.raid4.role="TANK"
roles.scripts.OnEvent(roles,"PLAYER_ROLES_ASSIGNED")
check(frames.raid4.point==originalAnchor and frames.raid4:GetAttribute("unit")=="raid4" and registry[frames.raid4],
    "In-combat role changes cannot move or reassign an actionable card")
COMBAT = false
regen()
check(hasSlot("raid2",1) and hasSlot("raid4",2) and hasSlot("raid5",3)
    and hasSlot("raid1",4) and hasSlot("raid3",5),
    "Leaving combat applies the remembered role order without changing unit identity")
check(frames.raid2.raidLeaderLabel.text=="L" and frames.raid4.raidLeaderLabel.text=="A"
    and first.raidLeaderLabel.text=="","Leader and assistant each get their own left-hand badge")
check(frames.raid2.raidRole:IsShown() and frames.raid2.raidRoleKey=="TANK"
    and frames.raid2.raidRole.texture:find("RaidRoleTank",1,true)
    and frames.raid2.raidRole.point[1]=="LEFT" and frames.raid2.raidRole.point[4]==5
    and frames.raid2.raidLeaderLabel.point[4]==18 and not frames.raid3.raidRole:IsShown(),
    "Readable roles and leadership each get separate name-strip space without covering health")
UNITS.raid4.role="HEALER"
roles.scripts.OnEvent(roles,"ROLE_CHANGED_INFORM")
check(frames.raid4.raidRoleKey=="HEALER" and hasSlot("raid4",3),"A role event updates the badge and reorders outside combat")
UNITS.raid2.rank,UNITS.raid4.rank=1,2
rosterEvent()
check(frames.raid2.raidLeaderLabel.text=="A" and frames.raid4.raidLeaderLabel.text=="L"
    and frames.raid2:GetAttribute("unit")=="raid2" and frames.raid4:GetAttribute("unit")=="raid4",
    "A roster event refreshes cached leadership even when the secure tokens do not change")
press(kit.raidSortButton)

UNITS.raid3.class,UNITS.raid3.dead="MAGE",true
roles.scripts.OnEvent(roles,"UNIT_FLAGS","raid3")
local dead = frames.raid3
local skull = dead.raidSkull.vertexColor
local black = dead.raidDeadBackground.colorTexture
check(dead.raidSkull:IsShown() and dead.raidDeadBackground:IsShown()
    and near(skull[1],0x6F/255) and near(skull[2],0xB8/255) and near(skull[3],0xE0/255)
    and dead.raidSkull.point[1]=="CENTER" and dead.raidSkull.point[2]==dead.health
    and black[1]<.03 and black[2]<.03 and black[3]<.03 and dead.health.value==0,
    "A dead Mage uses a black tile and the bright class accent from the reference")
UNITS.raid3.dead=false
roles.scripts.OnEvent(roles,"UNIT_FLAGS","raid3")
check(not dead.raidSkull:IsShown() and not dead.raidDeadBackground:IsShown() and dead.health.value==1003,
    "A living member resumes normal health and clears death art")

check(kit.db.unitFrameRaidName and kit.db.unitFrameRaidHealthText=="off" and kit.db.unitFrameRaidManaText=="off"
    and first.nameLabel:IsShown() and first.healthLabel.text=="" and first.healthPercentLabel.text==""
    and first.powerLabel.text=="" and first.powerPercentLabel.text=="",
    "The default raid display retains names and suppresses numerical health and mana readouts")
check(first.blessings.bop:GetAttribute("*spell-ptkBlessing")==1022
    and first.blessings.freedom:GetAttribute("*spell-ptkBlessing")==1044
    and first.blessings.loh:GetAttribute("*spell-ptkBlessing")==633 and not registry[first.blessings.loh]
    and not kit.db.unitFrameBoP and not kit.db.unitFrameFreedom and not kit.db.unitFrameLayOnHands,
    "Raid quick actions independently enable learned spells without exposing them to Clique")
COMBAT=true
UNITS.raid1.hostile=true
applyVisibility(first.blessings.bop)
check(first:IsShown() and not first.blessings.bop:IsShown()
    and not first.blessings.bop:GetAttribute("*type1") and registry[first],
    "A hostility change hides the emergency button in combat without breaking card targeting or Clique")
UNITS.raid1.hostile=false
applyVisibility(first.blessings.bop)
check(first.blessings.bop:IsShown(),"A friendly living roster member regains its secure emergency button")
COMBAT=false
check(kit.checks.unitFrameRaidName.settingsPage==kit.settingsPages.raidFrames
    and kit.checks.unitFrameRaidActions.settingsPage==kit.settingsPages.raidFrames,
    "Raid customization is available directly on its tab")
click("unitFrameRaidName")
for _=1,3 do press(kit.raidValueButtons.Health) end
for _=1,2 do press(kit.raidValueButtons.Mana) end
check(not first.nameLabel:IsShown() and first.healthLabel.text:find("1001",1,true)
    and first.healthPercentLabel.text:find("50%",1,true) and first.powerLabel.text==""
    and first.powerPercentLabel.text:find("40%",1,true),
    "Name, health readout and mana readout settings are independent")
click("unitFrameRaidName")
press(kit.raidValueButtons.Health)
press(kit.raidValueButtons.Mana)
press(kit.raidValueButtons.Mana)
local previousRaidHeight = first.height
local _,beforeActionY=framePosition(frames.raid2)
local _,firstActionY=framePosition(first)
kit.db.unitFrameDebuffs="off"
click("unitFrameRaidActions")
local _,afterActionY=framePosition(frames.raid2)
local _,afterFirstY=framePosition(first)
check(first.height==34 and first.height==previousRaidHeight
    and math.abs(afterActionY-afterFirstY)<math.abs(beforeActionY-firstActionY)
    and not first.blessings.loh:GetAttribute("*spell-ptkBlessing")
    and not first.blessings.bop:GetAttribute("*spell-ptkBlessing") and first.health.value==1001,
    "Turning raid actions off gives an independently compact layout and preserves the unit card")
click("unitFrameRaidActions")
kit.db.unitFrameBuffs,kit.db.unitFrameDebuffs="all","all"
kit.cleanseSpell=1152
local readFilter = C_UnitAuras.GetAuraDataByIndex
local scans={HELPFUL=0,HARMFUL=0,["HARMFUL|RAID"]=0}
local harmfulAuras = {
    {name="Test curse",dispelName="Curse",spellId=321,icon=15,expirationTime=NOW+60},
    {name="Test disease",dispelName="Disease",spellId=322,icon=16,expirationTime=NOW+40},
    {name="Test magic",dispelName="Magic",spellId=323,icon=17,expirationTime=NOW+30},
    {name="Test poison",dispelName="Poison",spellId=324,icon=18,expirationTime=NOW+20},
}
local helpfulAuras = {
    {name="Test world buff",spellId=15366,icon=14,expirationTime=NOW+120},
    {name="Greater Blessing of Kings",spellId=25898,sourceUnit="raid11",icon=19,expirationTime=NOW+150},
    {name="Item supplied by a Paladin",spellId=85000,sourceUnit="player",icon=20,expirationTime=NOW+20},
    {name="Restricted buff",spellId=SECRET,sourceUnit="player",icon=21,expirationTime=NOW+6},
}
C_UnitAuras.GetAuraDataByIndex=function(unit,index,filter)
    if unit=="raid1" and filter=="HELPFUL" then
        scans.HELPFUL=scans.HELPFUL+1
        return helpfulAuras[index]
    end
    if unit=="raid1" and (filter=="HARMFUL" or filter=="HARMFUL|RAID") then
        scans[filter]=scans[filter]+1
        return harmfulAuras[index]
    end
    return readFilter(unit,index,filter)
end
local function selectRaidBuffs(mode)
    local button=kit.auraModeButtons.unitFrameRaidBuffs.button
    for _=1,7 do
        if kit.db.unitFrameRaidBuffs==mode then return end
        press(button)
    end
    error("Raid buff mode is unavailable: "..mode)
end
local function shownAuras(frame)
    local count=0
    for _,badge in ipairs(frame.auraBadges or {}) do
        if badge:IsShown() then count=count+1 end
    end
    return count
end
local function raidPitch()
    local _,one=framePosition(first)
    local _,two=framePosition(frames.raid2)
    return math.abs(one-two)
end
kit:RefreshUnitFrames()
local originalPitch=raidPitch()
check(kit.db.unitFrameRaidBuffs=="off" and kit.db.unitFrameRaidDebuffs=="off" and scans.HELPFUL==0
    and scans["HARMFUL|RAID"]==0 and shownAuras(first)==0 and not first.dispel:IsShown(),
    "Default raid aura modes remain off independently of ordinary frame buffs and debuffs")
press(kit.raidDebuffMode)
check(kit.db.unitFrameRaidDebuffs=="cleanse" and kit.db.unitFrameDebuffs=="all"
    and shownAuras(first)==2 and first.auraBadges[1].auraName=="Test poison"
    and first.auraBadges[2].auraName=="Test disease" and first.dispel:IsShown() and scans["HARMFUL|RAID"]>0,
    "Raid cleanse mode shows only effects a Paladin with Purify can remove and preserves ordinary mode")
press(kit.raidDebuffMode)
check(kit.db.unitFrameRaidDebuffs=="all" and shownAuras(first)==3 and first.auraBadges[2].auraName=="Test magic"
    and first.auraBadges[3].auraName=="Test disease" and near(raidPitch(),originalPitch),
    "The three shortest raid debuffs go inline without enlarging row pitch")
for index=1,3 do
    local badge=first.auraBadges[index]
    check(badge.inline and badge.width==12 and not badge.mouse and badge.point[1]=="CENTER"
        and badge.point[2]==first.health and badge.point[4]==(index-2)*14
        and ClickCastFrames~=nil and registry[first] and not registry[badge],
        "Inline raid debuffs fit inside the health bar without consuming target or Clique clicks")
    check(badge:GetFrameLevel()>first.health:GetFrameLevel()+3,
        "Inline raid debuffs draw above the health fill and its label ornament")
end
check(first.healthLabel.width==29 and first.healthPercentLabel.width==29
    and first.healthLabel.point[4]==7 and first.healthPercentLabel.point[4]==-7
    and first.auraBadges[1].time.text=="" and not first.auraBadges[1].timerShade:IsShown(),
    "Raid health readouts flank the three centered plain debuffs")
selectRaidBuffs("all")
local outside=first.auraBadges[4]
check(scans.HELPFUL>0 and outside:IsShown() and not outside.inline and not outside.harmful and outside.mouse
    and outside.point[1]=="BOTTOMLEFT" and outside.point[2]==first and raidPitch()>originalPitch,
    "Raid buffs add their own row above the card without replacing the inline debuffs")
selectRaidBuffs("paladin")
check(shownAuras(first)==4 and first.auraBadges[4].auraName=="Greater Blessing of Kings"
    and not first.auraBadges[5]:IsShown() and kit.db.unitFrameBuffs=="all",
    "The real Raid Paladin mode excludes world, item, and restricted buffs without changing ordinary frames")
UNITS.raid1.dead=true
roles.scripts.OnEvent(roles,"UNIT_FLAGS","raid1")
check(shownAuras(first)==0 and not first.dispel:IsShown() and first.raidSkull:IsShown(),
    "A raid death immediately clears both inline and above-card auras")
UNITS.raid1.dead=false
roles.scripts.OnEvent(roles,"UNIT_FLAGS","raid1")
UNITS.raid1.offline=true
roles.scripts.OnEvent(roles,"UNIT_CONNECTION","raid1")
check(shownAuras(first)==0 and not first.dispel:IsShown() and first.statusLabel.text=="Offline",
    "An offline raid member also clears aura and dispel clutter")
UNITS.raid1.offline=false
roles.scripts.OnEvent(roles,"UNIT_CONNECTION","raid1")
selectRaidBuffs("off")
press(kit.raidDebuffMode)
check(kit.db.unitFrameRaidDebuffs=="off" and shownAuras(first)==0
    and first.healthPercentLabel.point[4]==-7 and first.healthLabel.point[4]==7,
    "Turning inline debuffs off clears icons while the two resource readouts stay aligned")
C_UnitAuras.GetAuraDataByIndex=readFilter
kit.db.unitFrameBuffs,kit.db.unitFrameDebuffs="off","off"
kit:RefreshUnitFrames()
local healthReads, auraReads = 0,0
local readHealth, readAura = UnitHealth,C_UnitAuras.GetAuraDataByIndex
function UnitHealth(unit,...)
    if unit:find("^raid%d+$") then healthReads=healthReads+1 end
    return readHealth(unit,...)
end
C_UnitAuras.GetAuraDataByIndex=function(unit,...)
    if unit:find("^raid%d+$") then auraReads=auraReads+1 end
    return readAura(unit,...)
end
for _=1,8 do
    NOW=NOW+.2
    kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.2)
end
check(healthReads==0 and auraReads==0,
    "Idle full raid frames avoid per-card resource and aura polling when aura rows are off")
local missedAura
kit.db.unitFrameRaidDebuffs="cleanse"
kit:RefreshUnitFrames()
healthReads=0
C_UnitAuras.GetAuraDataByIndex=function(unit,index,filter)
    if unit=="raid1" and filter=="HARMFUL|RAID" then return index==1 and missedAura or nil end
    return readAura(unit,index,filter)
end
COMBAT=true
missedAura={name="Missed combat poison",spellId=324,dispelName=SECRET,icon=18,expirationTime=SECRET}
for _=1,7 do
    NOW=NOW+.3
    kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.3)
end
check(first.auraBadges[1]:IsShown() and first.auraBadges[1].auraName=="Missed combat poison" and healthReads==0,
    "Raid aura reconciliation finds a missed combat event without rereading every card's health")
missedAura=nil
for _=1,7 do
    NOW=NOW+.3
    kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.3)
end
check(shownAuras(first)==0,"A missed removal also clears from the raid card in combat")
COMBAT=false
kit.db.unitFrameRaidDebuffs="off"
kit:RefreshUnitFrames()
healthReads=0
local mid = frames.raid11
UNITS.raid11.health=841
local roleReads=0
local readRole,readLeader,readAssistant=UnitGroupRolesAssigned,UnitIsGroupLeader,UnitIsGroupAssistant
UnitGroupRolesAssigned=function(unit) roleReads=roleReads+1;return readRole(unit) end
UnitIsGroupLeader=function(unit) roleReads=roleReads+1;return readLeader(unit) end
UnitIsGroupAssistant=function(unit) roleReads=roleReads+1;return readAssistant(unit) end
mid.resourceEvents.scripts.OnEvent(mid.resourceEvents,"UNIT_HEALTH",SECRET)
check(healthReads==1 and mid.health.value==841 and roleReads==0,
    "A scoped health event refreshes only its raid card and reuses cached role metadata")
UnitGroupRolesAssigned,UnitIsGroupLeader,UnitIsGroupAssistant=readRole,readLeader,readAssistant
UnitHealth,C_UnitAuras.GetAuraDataByIndex = readHealth,readAura
press(kit.raidLayoutButton)
check(kit.db.unitFrameRaidLayout=="20" and first.raidLayout=="20" and last:IsShown(),
    "A fixed twenty-player profile retains its positions and shows the extra half of a larger raid")
press(kit.raidLayoutButton)
check(kit.db.unitFrameRaidLayout=="40","The live layout control cycles from automatic to twenty to forty")
kit.db.unitFrameRaidPositions["40"].raid1={x=140,y=115,scale=.90}
kit:RefreshUnitFrames()
local detachedX,detachedY = framePosition(first)
check(near(detachedX,140) and near(detachedY,115),"The forty-player layout restores its saved slot position")
press(pageButton(kit.settingsPages.raidFrames,"-",kit.raidScaleLabels["40"].point[5]+5))
local scaledX,scaledY = framePosition(first)
check(kit.db.unitFrameRaidScale40==.9 and kit.db.unitFrameRaidScale20==1
    and near(first:GetScale(),.9) and near(scaledX,140) and near(scaledY,115),
    "The forty-player scale control resizes a detached card without moving its saved center")
setRaid(20)
press(kit.raidLayoutButton)
check(kit.db.unitFrameRaidLayout=="auto" and first.raidLayout=="20",
    "Automatic layout returns to twenty in a smaller roster")
local otherX,otherY = framePosition(first)
check(not (near(otherX,140) and near(otherY,115))
    and kit.db.unitFrameRaidPositions["40"].raid1.x==140,
    "The twenty-player grid uses independent saved positions")
check(noOverlaps(20),"The twenty-player layout keeps click areas distinct")
kit.db.unitFrameRaidPositions["20"].raid1={x=20,y=55,scale=1}
kit:RefreshUnitFrames()
local twentyX,twentyY = framePosition(first)
check(near(twentyX,20) and near(twentyY,55),"The twenty-player grid restores its own saved slot")
press(pageButton(kit.settingsPages.raidFrames,"Reset 20-player positions"))
check(not next(kit.db.unitFrameRaidPositions["20"]) and kit.db.unitFrameRaidPositions["40"].raid1.x==140,
    "Resetting one raid layout preserves the other layout")

press(kit.raidPreviewButtons["20"])
check(kit.unitFramePreview and kit.settings:IsShown() and not nativeRaid:IsVisible(),
    "Preview in a real raid does not expose a second Blizzard grid")
COMBAT = true
kit.unitFrameEvents.scripts.OnEvent(kit.unitFrameEvents,"PLAYER_REGEN_DISABLED")
rosterEvent()
check(not kit.unitFramePreview and kit.settings:IsShown() and first:IsShown() and not nativeRaid:IsVisible(),
    "Combat ends preview without briefly surfacing a duplicate native raid")
COMBAT = false
regen()

COMBAT = true
click("unitFrameRaid")
check(first:IsShown() and not nativeRaid:IsVisible(),"Combat disable preserves the existing live replacement and native state")
COMBAT = false
regen()
check(not first:IsShown() and nativeRaid:GetParent()==nativeParent and nativeRaid:IsVisible(),
    "Deferred disable restores the native raid container and its parent")

setRaid(0)
rosterEvent()
local registrations = 0
for _ in pairs(registry) do registrations=registrations+1 end
press(kit.raidDebuffMode)
press(kit.raidPreviewButtons["20"])
check(kit.unitFramePreview and kit.unitFramePreviewLayout=="20" and kit.settings:IsShown(),
    "A solo player can preview the twenty-player raid without its Settings closing")
local function previewCount(expected)
    local count = 0
    for _,frame in pairs(kit.unitFrameRaidSamples) do
        if frame:IsVisible() then
            check(not frame.protected and not frame.templateOnClick and not registry[frame]
                and not frame:GetAttribute("*type1"),"Preview raid cards provide no native action or Clique registration")
            for _,button in pairs(frame.blessings or {}) do
                check(not button.protected and not button.templateOnClick and not registry[button],
                    "Preview quick buttons remain inert")
            end
            count = count+1
        end
    end
    check(count==expected,"Preview has "..expected.." active sample slots")
end
previewCount(20)
check(goldEdge(kit.unitFrameRaidSamples.raid3) and not goldEdge(kit.unitFrameRaidSamples.raid1),
    "Raid preview shows the selected member treatment without selecting any live frame")
local demo=kit.unitFrameRaidSamples.raid1
check(shownAuras(demo)>0 and demo.auraBadges[1].inline and not demo.auraBadges[1].mouse
    and demo.auraBadges[1].point[2]==demo.health,
    "Solo raid preview demonstrates the configured inline debuffs without a clickable overlay")
check(kit.unitFrameRaidSamples.raid1.raidLeaderLabel.text=="L"
    and kit.unitFrameRaidSamples.raid5.raidLeaderLabel.text=="A",
    "Solo raid previews show leader and assistant examples")
for _,entry in ipairs({{6,"TANK"},{10,"HEALER"},{11,"DAMAGER"}}) do
    local sample=kit.unitFrameRaidSamples["raid"..entry[1]]
    check(sample.raidSkull:IsShown() and sample.raidDeadBackground:IsShown()
        and sample.raidRole:IsShown() and sample.raidRoleKey==entry[2] and sample.raidRole.width==11,
        "Dead "..entry[2].." sample has its own role and readable enlarged preview mark")
end
check(kit.unitFrameRaidSamples.raid1.raidRole.width==9 and frames.raid2.raidRole.width==9,
    "Live and living preview roles preserve the compact marker size")
local handle = kit.unitFrameRaidSampleHandle
local card = kit.unitFrameRaidSamples.raid3
local function dragSample(frame,dx,dy)
    local startX,startY = framePosition(frame)
    frame.GetCenter = function(self)
        local x,y = framePosition(self)
        return (400+x)/self:GetScale(),(300+y)/self:GetScale()
    end
    local cursorX,cursorY = 400,300
    function GetCursorPosition() return cursorX,cursorY end
    frame.scripts.OnDragStart(frame)
    cursorX,cursorY = cursorX+dx,cursorY+dy
    kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.016)
    frame.scripts.OnDragStop(frame)
    local function nearest(value)
        local direction=value<0 and -1 or 1
        return direction*math.floor(math.abs(value)/8+.5)*8
    end
    return nearest(startX+dx),nearest(startY+dy)
end
local headerX,headerY = dragSample(handle,25,-14)
local anchor20 = kit.db.unitFrameRaidPositions["20"].anchor
check(anchor20 and near(anchor20.x,headerX) and near(anchor20.y,headerY)
    and not kit.db.unitFrameRaidPositions["40"].anchor,
    "Dragging the solo raid header saves only the selected raid layout anchor")
local cardX,cardY = dragSample(card,17,9)
local card20 = kit.db.unitFrameRaidPositions["20"].raid3
check(card20 and near(card20.x,cardX) and near(card20.y,cardY)
    and not kit.db.unitFrameRaidPositions["40"].raid3,
    "Dragging a solo preview card saves it independently from the header and other profiles")
kit:SetUnitFramePreview(false)
press(kit.raidPreviewButtons["40"])
check(kit.unitFramePreview and kit.unitFramePreviewLayout=="40" and kit.settings:IsShown(),
    "A solo player can preview the forty-player raid while Settings stays open")
previewCount(40)
check(nativeRaid:GetParent()==nativeParent and nativeRaid:IsVisible(),"Solo previews never park Blizzard raid frames")
local afterPreview = 0
for _ in pairs(registry) do afterPreview=afterPreview+1 end
check(afterPreview==registrations,"Raid previews never grow the Clique registry")
COMBAT = true
local events = kit.unitFrameEvents
events.scripts.OnEvent(events,"PLAYER_REGEN_DISABLED")
previewCount(0)
check(not kit.unitFramePreview,"Combat ends raid previews")
COMBAT = false
regen()
setRaid(20)
click("unitFrameRaid")
rosterEvent()
local restoredX,restoredY = framePosition(frames.raid3)
local liveHeaderX,liveHeaderY = framePosition(kit.unitFrameRaidHandle)
check(near(restoredX,cardX) and near(restoredY,cardY)
    and near(liveHeaderX,headerX) and near(liveHeaderY,headerY),
    "Live twenty-player frames reuse both positions saved from solo preview")
if RAID_CLIQUE_COUNTS then
    for index=1,40 do
        check(RAID_CLIQUE_COUNTS[frames["raid"..index]]==1,
            "Raid "..index.." registers with preloaded Clique exactly once across refresh and off/on")
    end
end
print("PASS: "..total.." raid layout, secure roster, default-frame restoration, and solo preview checks.")
