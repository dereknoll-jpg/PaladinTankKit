local kit, total = TEST_NS, 0
local function check(condition, message)
    assert(condition, message)
    total = total + 1
end

UNITS = {
    player = {name = "Derek", health = 900, healthMax = 1000, class = "PALADIN", powerType = 0, power = 300, powerMax = 1000},
    target = {name = "Training target", health = 600, healthMax = 2000, hostile = true},
    targettarget = {name = "Historian", health = 718, healthMax = 1000},
    party1 = {name = "Protector", health = 170, healthMax = 500, class = "WARRIOR", powerType = 1, power = 32, powerMax = 100},
    party2 = {name = "Mage", health = 479, healthMax = 600, class = "MAGE", powerType = 0, power = 802, powerMax = 900},
    party3 = {name = "Hunter", health = 492, healthMax = 650},
    party4 = {name = "Rogue", health = 599, healthMax = 750, class = "ROGUE"},
}
RAID_CLASS_COLORS = {
    PALADIN = {r = 0.96, g = 0.55, b = 0.73},
    WARRIOR = {r = 0.78, g = 0.61, b = 0.43},
    MAGE = {r = 0.25, g = 0.78, b = 0.92},
}
Enum = {PowerType = {Mana = 0, Rage = 1}}
function UnitIsPlayer(unit) return (UNITS[unit] and UNITS[unit].class ~= nil) or false end
function UnitPowerType(unit)
    local entry = UNITS[unit]
    if entry then return entry.powerType, entry.powerType == 0 and "MANA" or "RAGE" end
end
function UnitPower(unit, powerType)
    local entry = UNITS[unit]
    if not entry then return end
    if powerType ~= nil and powerType ~= entry.powerType then return 0 end
    return entry.power
end
function UnitPowerMax(unit, powerType)
    local entry = UNITS[unit]
    if not entry then return end
    if powerType ~= nil and powerType ~= entry.powerType then return 0 end
    return entry.powerMax
end
function UnitCanAssist(_, unit)
    local entry = UNITS[unit]
    if entry then return not entry.hostile end
    return false
end
UnitIsFriend = UnitCanAssist
function UnitIsConnected(unit)
    local entry = UNITS[unit]
    return entry ~= nil and entry.connected ~= false
end
function UnitInRange(unit)
    local entry = UNITS[unit]
    return entry ~= nil and entry.inRange ~= false, entry ~= nil
end

local filters = {}
local oldAuraRead = C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex = function(unit, index, filter)
    if unit == "party1" or unit == "party2" then
        local list = UNITS[unit].removable
        if filter:find("RAID", 1, true) then
            filters[unit] = filter
            return list and list[index]
        end
        if filter == "HARMFUL" and UNITS[unit].forbearance and index == 1 then
            return {spellId = 25771}
        end
        return nil
    end
    return oldAuraRead(unit, index, filter)
end

local frameEvents = kit.unitFrameEvents
check(frameEvents and frameEvents.scripts.OnEvent, "Addon initializes its unit frame event dispatcher")
local function event(name, ...)
    check(frameEvents.events[name], name .. " is registered on the frame dispatcher")
    frameEvents.scripts.OnEvent(frameEvents, name, ...)
end

local db = kit.db
check(not db.unitFramePlayer and not db.unitFrameTarget and not db.unitFrameTargetTarget
    and not db.unitFrameParty, "Existing saves opt into experimental frames separately")
SlashCmdList.PALADINTANKKIT("settings")
kit.settingsTabs.frames.scripts.OnClick(kit.settingsTabs.frames, "LeftButton")
check(kit.settingsPages.frames:IsShown(), "Unit frames page opens from the real Settings navigation")
local function clickSetting(key)
    local row = kit.checks[key]
    local page=(key=="unitFrameParty" or key=="unitFramePartyActions" or key=="unitFramePartyGrouped")
        and "partyFrames" or key=="unitFrameBuffTimers" and "frameAuras" or "frames"
    check(row and row.settingsPage == kit.settingsPages[page], key .. " has a control on the correct Unit frames tab")
    if not row.settingsPage:IsShown() then
        local tab=kit.unitFrameTabs[page]
        tab.scripts.OnClick(tab,"LeftButton")
    end
    row.scripts.OnClick(row, "LeftButton")
end
KNOWN[4987], KNOWN[1022], KNOWN[1044] = true, true, true
kit.events.scripts.OnEvent(kit.events, "SPELLS_CHANGED")
clickSetting("unitFrameTargetTarget")
check(db.unitFrameTargetTarget and not db.unitFrameTarget and not db.unitFramePlayer,
    "Target of target can be enabled independently")
clickSetting("unitFrameTarget")
clickSetting("unitFramePlayer")
clickSetting("unitFrameParty")
clickSetting("unitFrameBoP")
clickSetting("unitFrameFreedom")
check(db.unitFrameBoP and db.unitFrameFreedom, "Quick Blessings are separately opt-in")

local tokens = {"player", "target", "targettarget", "party1", "party2", "party3", "party4"}
for _, unit in ipairs(tokens) do
    local frame = kit.unitFrames[unit]
    check(frame and frame.protected and frame:GetAttribute("unit") == unit,
        unit .. " uses the correct native secure unit token")
    check(frame:GetAttribute("*type1") == "target" and frame:GetAttribute("*type2") == "togglemenu"
        and frame.templateOnClick
        and frame.scripts.OnClick == frame.templateOnClick and #frame.clicks == 1 and frame.clicks[1] == "AnyUp",
        unit .. " preserves native clicks")
    check((FIRST_CLIQUE or ClickCastFrames)[frame] == true, unit .. " is offered to Clique")
    check(frame.stateDrivers.visibility, unit .. " uses native visibility")
end
if not FIRST_CLIQUE then
    -- Mirrors the installed Clique's capture of a pre-existing vanilla registry.
    local previous = ClickCastFrames
    FIRST_CLIQUE = {}
    ClickCastFrames = setmetatable({}, {__newindex = function(_, frame, enabled)
        assert(not InCombatLockdown(), "Clique registration remains out of combat")
        FIRST_CLIQUE[frame] = enabled
    end})
    for frame, enabled in pairs(previous) do ClickCastFrames[frame] = enabled end
end
local player, target, targettarget = kit.unitFrames.player, kit.unitFrames.target, kit.unitFrames.targettarget
local party = kit.unitFrames.party1
local function showsRole(frame, artwork)
    local icon = frame.groupRoleIcon
    return icon:IsShown() and icon.texture:sub(-#artwork) == artwork
end

local getAssignedRole = UnitGroupRolesAssigned
local assignedRoles = {player="TANK",party1="TANK",party2="HEALER",party4="DAMAGER",target="TANK"}
UnitGroupRolesAssigned = function(unit) return assignedRoles[unit] or "NONE" end
event("PLAYER_ROLES_ASSIGNED")
check(showsRole(player,"UnitFrameCrest"), "An assigned Paladin tank gets the TankKit crest")
check(showsRole(party,"RaidRoleTank"), "An assigned non-Paladin tank gets a shield")
check(showsRole(kit.unitFrames.party2,"RaidRoleHealer"), "Assigned healing role takes precedence over class")
check(showsRole(kit.unitFrames.party4,"RaidRoleDamage"), "An assigned damage role gets a sword")
check(not kit.unitFrames.party3.groupRoleIcon:IsShown() and not target.groupRoleIcon:IsShown(),
    "Unassigned members and NPC targets have no role badge")
assignedRoles.player, assignedRoles.party1 = "HEALER", "DAMAGER"
COMBAT = true
event("ROLE_CHANGED_INFORM")
check(showsRole(player,"RaidRoleHealer") and showsRole(party,"RaidRoleDamage"),
    "Assigned role changes replace the badges immediately in combat")
COMBAT = false
assignedRoles.party1 = nil
event("GROUP_ROSTER_UPDATE")
check(not party.groupRoleIcon:IsShown(), "The roster event clears an old badge when the role is removed")
local wasGrouped = GROUP
GROUP = false
event("GROUP_ROSTER_UPDATE")
check(not player.groupRoleIcon:IsShown(), "Leaving the group clears the role badge")
GROUP = wasGrouped
UnitGroupRolesAssigned = getAssignedRole
event("GROUP_ROSTER_UPDATE")

local oldPvpAPI = UnitIsPVP
local pvpFlag
UnitIsPVP = function(unit)
    assert(unit=="player","PvP status is read only for the player card")
    return pvpFlag
end
check(not player.pvpStamp:IsShown() and not target.pvpStamp and not party.pvpStamp,
    "The personal PvP stamp starts hidden and does not affect other unit cards")
pvpFlag = true
event("PLAYER_PVP_FLAG_CHANGED",true)
check(player.pvpStamp:IsShown() and player.pvpLabel:IsShown() and player.pvpLabel.text=="PvP",
    "A manual PvP flag shows the stamp outside combat")
local stampPoint, stampBar, stampAnchor, stampX = player.pvpStamp:GetPoint()
check(stampPoint=="CENTER" and stampBar==player.health and stampAnchor=="CENTER" and stampX==0
    and player.pvpStamp.texture:find("PvPWaxSeal",1,true) and player.statusLabel.point[4]==-38,
    "The wax seal centers over the health bar with space for player status text")
pvpFlag = false
event("UNIT_FACTION","player")
check(not player.pvpStamp:IsShown() and not player.pvpLabel:IsShown() and player.statusLabel.point[4]==0,
    "The stamp clears and the normal status anchor returns when WoW unflags the player")
COMBAT = true
pvpFlag = 1
event("UNIT_FLAGS","player")
check(player.pvpStamp:IsShown(),"A combat PvP flag also shows the stamp")
pvpFlag = nil
event("PLAYER_PVP_FLAG_CHANGED",false)
check(not player.pvpStamp:IsShown(),"The stamp clears if WoW removes the flag during combat")
COMBAT = false
UnitIsPVP = oldPvpAPI

local originalName,originalLevel=UnitName,UnitLevel
local testNames={
    player={"Derek Dawnward","Dawnward"},party1={"Protector","Shieldward"},
    target={"Old Stone Guardian","Ignored"},targettarget={"Historian","Nightfall"},
}
local levels={player=60,party1=57,target=61,targettarget=49}
UnitName=function(unit)
    if testNames[unit] then return unpack(testNames[unit]) end
    return originalName(unit)
end
UnitLevel=function(unit) return levels[unit] end
local oldTargetKind,oldToTClass=UNITS.target.classification,UNITS.targettarget.class
UNITS.target.classification,UNITS.targettarget.class="rareelite","MAGE"
kit:RefreshUnitFrameText()
check(db.unitFrameSurnames and player.nameLabel.text=="Derek Dawnward" and party.statsName=="Protector Shieldward"
    and targettarget.nameLabel.text=="Historian Nightfall",
    "Character surnames are on by default and support combined and separate client results")
check(not player.levelLabel and party.levelLabel.text=="57" and target.levelLabel.text=="61"
    and targettarget.levelLabel.text=="49" and target.eliteTier=="elite",
    "Only party and target cards display levels, and rare elites get the gold border")
for _,card in ipairs({party,target,targettarget}) do
    local nameEdge=card.nameLabel:GetPoint(2)
    local levelEdge,_,_,levelX=card.levelLabel:GetPoint()
    local dispelEdge,_,_,dispelX=card.dispel:GetPoint()
    local _,_,_,resourceX=card.healthPercentLabel:GetPoint()
    check(nameEdge=="LEFT" and levelEdge=="RIGHT" and levelX==resourceX-1 and dispelEdge=="RIGHT"
        and levelX-dispelX>=card.levelLabel:GetWidth()+3,
        card.spec.unit.." places the name on the left and the level at the right edge beside the dispel slot")
end
for _,card in ipairs({target,targettarget}) do
    local unit=card.spec.unit
    local entry=UNITS[unit]
    local function checkRow(height)
        local _,_,_,_,nameY=card.nameLabel:GetPoint(2)
        local _,_,_,_,levelY=card.levelLabel:GetPoint()
        local _,_,_,_,roleY=card.groupRoleIcon:GetPoint()
        local _,_,_,_,dispelY=card.dispel:GetPoint()
        check(nameY==height and nameY==levelY and levelY==roleY and roleY==dispelY,
            unit.." aligns name, level, role and dispel on the same row")
    end
    local compact=card==targettarget
    check(not card.power:IsShown(),"The target fixture starts without a mana bar")
    checkRow(compact and 10 or 12)
    entry.powerType,entry.power,entry.powerMax=0,30,100
    event("UNIT_MAXPOWER",unit)
    check(card.power:IsShown(),"A mana bar appears for the same target")
    checkRow(compact and 14 or 17)
    entry.powerType,entry.power,entry.powerMax=nil,nil,nil
    event("UNIT_MAXPOWER",unit)
    checkRow(compact and 10 or 12)
end
COMBAT=true
levels.party1=58
event("UNIT_LEVEL","party1")
check(party.levelLabel.text=="58","Party level updates during combat")
levels.target=-1
UNITS.target.classification="worldboss"
event("PLAYER_TARGET_CHANGED")
check(target.levelLabel.text=="62+" and target.eliteTier=="boss","A skull-level raid boss gets 62+ and a distinct border")
levels.target=-1
UNITS.target.classification="normal"
event("PLAYER_TARGET_CHANGED")
check(target.levelLabel.text=="??" and not target.eliteTier,"An unknown ordinary enemy is not mislabeled as a boss")
levels.target=SECRET
event("UNIT_LEVEL","target")
check(not target.levelLabel:IsShown() and not target.eliteTier,"An unreadable level clears the old badge")
clickSetting("unitFrameSurnames")
check(not db.unitFrameSurnames and player.nameLabel.text=="Derek" and party.nameLabel.text=="Protector"
    and targettarget.nameLabel.text=="Historian" and target.nameLabel.text=="Old Stone Guardian",
    "The names switch hides player surnames immediately without shortening NPC names")
clickSetting("unitFrameSurnames")
check(db.unitFrameSurnames and party.statsName=="Protector Shieldward","Re-enabling surnames restores full names")
COMBAT=false
UNITS.target.classification,UNITS.targettarget.class=oldTargetKind,oldToTClass
UnitName,UnitLevel=originalName,originalLevel
kit:RefreshUnitFrameText()

local function anchorOffsetY(region, name)
    for index=1,region:GetNumPoints() do
        local point, relative, relativePoint, _, y=region:GetPoint(index)
        if point==name then return type(relative)=="number" and relativePoint or y end
    end
end
local function checkBars(card, healthHeight, manaHeight, label)
    local health=card.height+anchorOffsetY(card.health,"TOPLEFT")-anchorOffsetY(card.health,"BOTTOMRIGHT")
    local mana=anchorOffsetY(card.power,"TOPRIGHT")-anchorOffsetY(card.power,"BOTTOMLEFT")
    check(health==healthHeight and mana==manaHeight,label.." preserves its outer geometry with slimmer mana")
end
checkBars(player,25,10,"Player")
checkBars(target,25,10,"Target")
checkBars(targettarget,19,8,"Target of target")
checkBars(party,19,10,"Party")
check(player.health.maximum == 1000 and player.health.value == 900, "Player starts with observed health")
check(target.health.maximum == 2000 and target.health.value == 600, "Target uses its own health")
check(party.health.maximum == 500 and party.health.value == 170, "Party uses its own health")
check(targettarget.nameLabel.text == "Historian", "Target of target uses its own name")
local function dockButton()
    for _, frame in ipairs(FRAMES) do
        if frame.parent == kit.settingsPages.frames and frame.label and frame.label.text == "Dock all frames" then
            return frame
        end
    end
end
local dock = dockButton()
check(dock and dock.scripts.OnClick, "Unit settings expose a Dock all frames button")
local hudPosition = {x = 35, y = -20}
db.position = hudPosition
db.unitFramePositions.target = {x = 400, y = 300, scale = .9}
kit:PositionUnitFrames()
local function near(a, b) return math.abs(a-b) < .001 end
local function nearestGrid(value)
    local direction=value<0 and -1 or 1
    return direction*math.floor(math.abs(value)/8+.5)*8
end
local function anchorX(frame) return frame.point[4] * frame:GetScale() end
local function anchorY(frame) return frame.point[5] * frame:GetScale() end
check(target.point[2] == UIParent and not target.docked and player.docked,
    "A saved standalone frame uses screen coordinates")
local dockedX = player.point[4] * player.scale
local detachedPoint = target.point
kit.frame.GetCenter = function() return 490, 400 end
kit:SetScale(1.10)
check(not near(player.point[4] * player.scale, dockedX), "Docked frame follows HUD movement and scaling")
check(target.point == detachedPoint and target.scale == .9
    and near(target.point[4] * target.scale, 400) and near(target.point[5] * target.scale, 300),
    "A detached frame keeps its screen position despite moving and scaling the HUD")
dock.scripts.OnClick(dock, "LeftButton")
check(next(db.unitFramePositions) == nil and db.position == hudPosition and target.docked,
    "Dock all clears only unit frame positions")
local hudX = 490 * kit.frame:GetScale() - 400
check(near(hudX-anchorX(player), anchorX(target)-hudX) and near(anchorY(player),anchorY(target)),
    "Docked player and target sit symmetrically on the same HUD line")
check(not player.health.reverseFill and target.health.reverseFill
    and not player.power.reverseFill and target.power.reverseFill,
    "Health and mana fill direction mirrors across the HUD")
check(anchorX(targettarget)>hudX and anchorY(targettarget)<anchorY(target),
    "Target of target sits underneath the right-hand card")
local partyLeft, partyRight = kit.unitFrames.party1, kit.unitFrames.party4
check(near((anchorX(partyLeft)+anchorX(partyRight))/2,hudX),
    "Four party cards are centered under the HUD")
for index = 1, 4 do
    local current = kit.unitFrames["party"..index]
    check(near(anchorY(partyLeft),anchorY(current)), "Party cards all share one horizontal row")
    if index > 1 then
        local previous = kit.unitFrames["party"..(index-1)]
        check(anchorX(previous)+previous.width*previous.scale/2 < anchorX(current)-current.width*current.scale/2,
            "Adjacent party cards have usable spacing")
    end
end
local partyTop = anchorY(partyLeft)+partyLeft.height*partyLeft.scale/2
local totBottom = anchorY(targettarget)-targettarget.height*targettarget.scale/2
local notesBottom = anchorY(player)-(kit.frame.height/2+8+kit.notesCard.height)*kit.frame:GetScale()
check(partyTop < totBottom and partyTop < notesBottom, "Party cards leave space for target of target and boss notes")
local third, fourth = UNITS.party3, UNITS.party4
local fixedParty1X,fixedParty2X=anchorX(partyLeft),anchorX(kit.unitFrames.party2)
UNITS.party3, UNITS.party4 = nil, nil
event("GROUP_ROSTER_UPDATE")
check(near(anchorX(partyLeft),fixedParty1X) and near(anchorX(kit.unitFrames.party2),fixedParty2X),
    "Grouped live Party fills permanent left-to-right slots without sliding existing cards")
clickSetting("unitFramePartyGrouped")
check(near((anchorX(partyLeft)+anchorX(kit.unitFrames.party2))/2,hudX),
    "Ungrouped live Party can still recenter the remaining members")
clickSetting("unitFramePartyGrouped")
UNITS.party3, UNITS.party4 = third, fourth
event("GROUP_ROSTER_UPDATE")
local targetX = anchorX(target)
clickSetting("unitFramePlayer")
check(near(anchorX(target),targetX), "Removing the player card keeps target geometry stable")
clickSetting("unitFramePlayer")
local playerX = anchorX(player)
clickSetting("unitFrameTarget")
check(near(anchorX(player),playerX), "Removing the target card keeps player geometry stable")
clickSetting("unitFrameTarget")

check(db.unitFramePartyGrouped and db.snapToGrid, "Party cards link and snap by default")
local party2=kit.unitFrames.party2
local beforeGroupX,beforeGroupY=party.partyGroupX,party.partyGroupY
local separation=anchorX(party2)-anchorX(party)
local cursorX,cursorY=450,405
function GetCursorPosition() return cursorX,cursorY end
clickSetting("unitFramesLocked")
party.scripts.OnDragStart(party)
cursorX,cursorY=cursorX+27,cursorY-19
frameEvents.scripts.OnUpdate(frameEvents,.016)
check(near(anchorX(party2)-anchorX(party),separation) and near(anchorY(party),anchorY(party2)),
    "Dragging any grouped Party card translates all cards without changing their spacing")
party.scripts.OnDragStop(party)
local groupDrop=db.unitFramePartyPosition
check(groupDrop.space=="UIParent" and groupDrop.x==nearestGrid(beforeGroupX+27)
    and groupDrop.y==nearestGrid(beforeGroupY-19) and not db.unitFramePositions.party1,
    "Grouped Party uses one snapped center without creating detached card saves")
kit:PositionUnitFrames()
check(near((anchorX(party)+anchorX(kit.unitFrames.party4))/2,groupDrop.x)
    and near(anchorY(party2),groupDrop.y),"Grouped Party rebuilds from its saved center")
db.unitFramePositions.party1={x=104,y=56,scale=.90}
kit:PositionUnitFrames()
check(not near(anchorX(party),104),"Grouped Party keeps a previous per-card save in reserve")
clickSetting("unitFramePartyGrouped")
check(near(anchorX(party),104) and near(anchorY(party),56) and not party.partyGrouped,
    "Turning grouping off restores the existing individually placed card")
clickSetting("unitFramePartyGrouped")
check(near(anchorY(party),groupDrop.y) and party.partyGrouped,
    "Re-enabling grouping restores the linked anchor")
clickSetting("unitFramesLocked")
local savedSolo={x=222,y=111,scale=1}
db.unitFramePositions.target=savedSolo
kit:ResetUnitFramePositions("party")
check(not db.unitFramePartyPosition and not db.unitFramePositions.party1 and db.unitFramePositions.target==savedSolo,
    "Resetting Party does not change an independently placed Solo card")
db.unitFramePositions.target=nil
kit:PositionUnitFrames()

local expectedClassFills={
    HUNTER={137,175,97},PALADIN={214,132,169},DRUID={232,120,35},WARRIOR={169,129,87},
    SHAMAN={50,106,199},MAGE={80,181,210},PRIEST={236,237,234},WARLOCK={137,105,199},ROGUE={223,210,83},
}
local originalClass=UNITS.party1.class
for class,expected in pairs(expectedClassFills) do
    UNITS.party1.class=class
    kit:UpdateUnitFrame("party1",false,true)
    local fill=party.health.statusBarColor
    check(near(fill[1],expected[1]/255) and near(fill[2],expected[2]/255) and near(fill[3],expected[3]/255),
        class.." uses the approved matte swatch")
end
UNITS.party1.class=originalClass
kit:UpdateUnitFrame("party1",false,true)
for _,frame in ipairs({player,target,targettarget,party}) do
    check(frame.healthLabel.point[1]=="LEFT" and frame.healthPercentLabel.point[1]=="RIGHT"
        and frame.powerLabel.point[1]=="LEFT" and frame.powerPercentLabel.point[1]=="RIGHT",
        "Numbers and percentages hold the same left and right positions on every frame")
end
check(kit.rescueButton.label.point[1]=="TOPRIGHT" and kit.rescueButton.label.point[3]=="BOTTOMRIGHT",
    "The DI label ends at the dock edge beside the target card")
check(player.power:IsShown() and player.power.value == 300 and player.power.maximum == 1000,
    "A mana user gets an independent native mana bar")
local powerColor = player.power.statusBarColor
check(powerColor and powerColor[3]>powerColor[2] and powerColor[2]>powerColor[1], "Mana fill reads blue")
check(not party.power:IsShown(), "Nonmana power bars stay hidden")
UNITS.player.power = 412
event("UNIT_POWER_UPDATE", "player", "MANA")
check(player.power.value == 412 and player.health.value == 900, "Live mana changes leave the health amount intact")

for _, mode in ipairs({"number","percent","both","off"}) do
    check(db.unitFrameHealthText==mode, "Settings cycles to " .. mode .. " mode")
    local value = player.healthLabel.text or ""
    local number, percent = value:find("900",1,true), (player.healthPercentLabel.text or ""):find("90%",1,true)
    local mana = player.powerLabel.text or ""
    check((not not number)==(mode=="number" or mode=="both")
        and (not not percent)==(mode=="percent" or mode=="both"),
        "Health text renders " .. mode .. " mode")
    check((not not mana:find("412",1,true))==(mode=="number" or mode=="both")
        and (not not (player.powerPercentLabel.text or ""):find("41%",1,true))==(mode=="percent" or mode=="both"),
        "Mana text renders " .. mode .. " mode")
    check(player.health.value == 900, "Health bar remains available in every text mode")
    kit.unitFrameValueButton.scripts.OnClick(kit.unitFrameValueButton, "LeftButton")
end
check(db.unitFrameHealthText=="number", "The mode cycle returns to numbers")
db.unitFrameHealthText = "both"
kit:RefreshUnitFrames()
local oldLevel,oldRace,oldClass=UnitLevel,UnitRace,UnitClass
UnitLevel=function(unit) return unit=="player" and 51 or unit=="party1" and 49 or 60 end
UnitRace=function(unit) return unit=="party1" and "Dwarf" or "Human" end
UnitClass=function(unit) return unit=="party1" and "Warrior" or "Paladin",unit=="party1" and "WARRIOR" or "PALADIN" end
kit:RefreshUnitFrameText()
player.scripts.OnEnter(player)
local tooltip = kit.unitFrameStats
check(tooltip:IsShown() and tooltip.lines[2].text=="Level 51 Human Paladin"
    and tooltip.lines[3].text:find("900 / 1000",1,true) and tooltip.lines[4].text:find("412 / 1000",1,true),
    "Hover shows identity above the precise health and mana values")
player.scripts.OnLeave(player)
check(not tooltip:IsShown(),"Leaving a unit card hides its resource tooltip")
party.scripts.OnEnter(party)
check(tooltip.lines[2].text=="Level 49 Dwarf Warrior","Each card tooltip uses its own unit's identity")
UnitRace=function() return SECRET end
COMBAT=true
event("UNIT_LEVEL","party1")
check(tooltip.lines[2].text=="Level 49 Warrior","A restricted race is omitted while the other details still show")
COMBAT=false
target.scripts.OnEnter(target)
check(tooltip.lines[2].text=="Level 60","An NPC tooltip shows its level without player race or class")
target.scripts.OnLeave(target)
UnitLevel,UnitRace,UnitClass=oldLevel,oldRace,oldClass
kit:RefreshUnitFrameText()

local oldPartyValue = party.health.value
UNITS.party1.health = 90
event("UNIT_HEALTH", "target")
check(party.health.value == oldPartyValue, "Target events do not repaint an unrelated party health bar")
event("UNIT_HEALTH", "party1")
check(party.health.value == 90, "Per-unit health event refreshes the affected bar")
UNITS.party1.healthMax = 700
event("UNIT_MAXHEALTH", "party1")
check(party.health.maximum == 700, "Max-health event updates scale")
UNITS.targettarget = {name = "New target", health = 710, healthMax = 1234}
event("UNIT_TARGET", "target")
check(targettarget.nameLabel.text == "New target" and targettarget.health.maximum == 1234,
    "A target changing targets refreshes both the name and health scale")
UNITS.targettarget = UNITS.party2
UNITS.party2.health = 348
event("UNIT_HEALTH", "party2")
check(targettarget.health.value == 348 and kit.unitFrames.party2.health.value == 348,
    "Health events repaint the same character under both unit aliases")
UNITS.targettarget = {name = "Third target", health = 374, healthMax = 1000}
NOW = NOW + .3
frameEvents.scripts.OnUpdate(frameEvents, .3)
check(targettarget.nameLabel.text == "Third target" and targettarget.health.value == 374,
    "Target of target fallback refreshes when the client sends no direct event")

local function assertBlessing(button, spell, spellID, unit)
    unit = unit or "party1"
    check(button and button.protected and button.scripts.OnClick == button.templateOnClick,
        spell .. " is a native protected click")
    check(button:GetAttribute("unit") == unit
        and button:GetAttribute("*helpbutton1") == "ptkBlessing"
        and button:GetAttribute("*type-ptkBlessing") == "spell"
        and button:GetAttribute("*spell-ptkBlessing") == spellID,
        spell .. " binds the native spell specifically to the friendly member")
    local rule = button.stateDrivers.visibility
    local expectedRule="[@"..unit..",harm] hide; [@"..unit..",help,nodead] show; hide"
    check(rule==expectedRule,spell .. " checks hostile first and presents only for a living, friendly member")
    check(not (FIRST_CLIQUE or ClickCastFrames)[button], spell .. " preserves its click from Clique remapping")
end
assertBlessing(party.blessings.bop, "Blessing of Protection", 1022)
assertBlessing(party.blessings.freedom, "Blessing of Freedom", 1044)
KNOWN[10278] = true
event("SPELLS_CHANGED")
assertBlessing(party.blessings.bop, "Blessing of Protection", 10278)
KNOWN[10278] = false
event("SPELLS_CHANGED")
check(party.stateDrivers.visibility:find("[group:raid] hide", 1, true),
    "The secure party visibility rule hides party slots in raids")
clickSetting("unitFrameFreedom")
check(not player.blessings.freedom:GetAttribute("*spell-ptkBlessing")
    and party.blessings.freedom:GetAttribute("*spell-ptkBlessing")==1044
    and party.blessings.bop:GetAttribute("*spell-ptkBlessing") == 1022,
    "A Solo quick-cast toggle leaves independently enabled Party actions alone")
KNOWN[1044] = false
clickSetting("unitFrameFreedom")
check(not party.blessings.freedom:IsShown() and party.blessings.freedom:GetAttribute("*spell-ptkBlessing") == nil,
    "An enabled but unlearned spell creates no active button")
KNOWN[1044] = true
event("SPELLS_CHANGED")
assertBlessing(party.blessings.freedom, "Blessing of Freedom", 1044)

local layOnHands = party.blessings.loh
check(not db.unitFrameLayOnHands and not layOnHands:GetAttribute("*spell-ptkBlessing"),
    "Lay on Hands is a separate opt-in quick action")
clickSetting("unitFrameLayOnHands")
check(not layOnHands:IsShown() and not layOnHands:GetAttribute("*spell-ptkBlessing"),
    "The optional action stays hidden without a learned rank")
KNOWN[633] = true
event("LEARNED_SPELL_IN_SKILL_LINE")
assertBlessing(layOnHands, "Lay on Hands", 633)
KNOWN[2800] = true
event("LEARNED_SPELL_IN_SKILL_LINE")
assertBlessing(layOnHands, "Lay on Hands", 2800)
KNOWN[10310] = true
event("LEARNED_SPELL_IN_SKILL_LINE")
assertBlessing(layOnHands, "Lay on Hands", 10310)
assertBlessing(target.blessings.loh, "Lay on Hands", 10310, "target")
assertBlessing(targettarget.blessings.loh, "Lay on Hands", 10310, "targettarget")
local protectionX, freedomX, layOnHandsX = party.blessings.bop.point[4], party.blessings.freedom.point[4], layOnHands.point[4]
check(near((protectionX+layOnHandsX)/2,freedomX)
    and freedomX-protectionX>=layOnHands.width and layOnHandsX-freedomX>=layOnHands.width,
    "The three quick actions remain centered and individually clickable beneath the party card")
local function checkSideActionStack(card,side)
    local cardEdge=side==-1 and "LEFT" or "RIGHT"
    local actionEdge=side==-1 and "RIGHT" or "LEFT"
    local previous
    for _,key in ipairs({"loh","bop","freedom"}) do
        local action=card.blessings[key]
        local point=assert(action.point,card.spec.unit.." "..key.." has an anchor")
        check(point[1]==actionEdge and point[2]==card and point[3]==cardEdge and point[4]==side*6,
            key.." is separated from the card on its outer edge")
        if previous then
            check(previous-point[5]==action.height+5,key.." has a five-pixel gap below the preceding action")
        end
        previous=point[5]
    end
    check(card.blessings.bop.point[5]==0,"The action stack is centered on the card")
end
checkSideActionStack(player,-1)
checkSideActionStack(target,1)
checkSideActionStack(targettarget,1)
local previousWidth, previousBuffs=UIParent:GetWidth(),db.unitFrameBuffs
UIParent:SetWidth(800)
local _, hudCenterY=kit.frame:GetCenter()
local _, screenCenterY=UIParent:GetCenter()
local bossNotesBottom=(hudCenterY-kit.layout.height/2-8-kit.notesCard:GetHeight())*kit.frame:GetScale()-screenCenterY
local function actionEdge(card,key,edge)
    local action=card.blessings[key]
    return anchorY(card)+(action.point[5]+edge*action.height/2)*card:GetScale()
end
for _, mode in ipairs({"off","all"}) do
    db.unitFrameBuffs=mode
    kit:PositionUnitFrames()
    local targetAuraTop=anchorY(target)+(target.height/2+kit:UnitFrameAuraClearance(target.spec))*target:GetScale()
    check(bossNotesBottom>math.max(actionEdge(target,"loh",1),targetAuraTop),
        "Compact target actions and auras leave room below boss notes")
    check(anchorY(target)-target.height*target:GetScale()/2>actionEdge(targettarget,"loh",1),
        "Compact target-of-target actions clear the target card above")
    local partyAuraTop=anchorY(party)+(party.height/2+kit:UnitFrameAuraClearance(party.spec))*party:GetScale()
    check(actionEdge(targettarget,"freedom",-1)>partyAuraTop,
        "Compact target-of-target actions clear party cards and auras below")
end
UIParent.width,db.unitFrameBuffs=previousWidth,previousBuffs
kit:PositionUnitFrames()
local spellTooltip, tooltipAddLine = {}, GameTooltip.AddLine
GameTooltip.AddLine = function(_, line) spellTooltip[#spellTooltip+1] = line end
layOnHands.scripts.OnEnter(layOnHands)
layOnHands.scripts.OnLeave(layOnHands)
GameTooltip.AddLine = tooltipAddLine
check(GameTooltip.text=="Lay on Hands" and table.concat(spellTooltip," "):lower():find("mana",1,true),
    "Hovering over Lay on Hands identifies its mana cost")
check(not target.blessings.loh:GetAttribute("type1") and not target.blessings.loh:GetAttribute("*type1")
    and not target.blessings.loh:GetAttribute("macrotext1")
    and not targettarget.blessings.loh:GetAttribute("*type1")
    and not targettarget.blessings.loh:GetAttribute("macrotext1"),
    "A hostile or absent target or target-of-target has no unmodified spell or macro fallback")
COOLDOWNS[10310] = {startTime=NOW-1,duration=600,isEnabled=true}
local durationQueries, getDuration=0,C_Spell.GetSpellCooldownDuration
C_Spell.GetSpellCooldownDuration=function(id,ignoreGCD)
    if id==10310 then
        if ignoreGCD then durationQueries=durationQueries+1 end
        return SECRET
    end
end
event("SPELL_UPDATE_COOLDOWN")
check(layOnHands.icon.desaturated and not party.blessings.freedom.icon.desaturated,
    "Lay on Hands reflects its own highest-rank cooldown independently")
check(durationQueries==1 and layOnHands.cooldown and issecretvalue(layOnHands.cooldown.durationObject)
    and not layOnHands.cooldown.mouse and not (FIRST_CLIQUE or ClickCastFrames)[layOnHands.cooldown],
    "Native emergency cooldown accepts restricted duration without intercepting the protected click")
C_Spell.GetSpellCooldownDuration=getDuration
event("SPELL_UPDATE_COOLDOWN")
check(layOnHands.cooldown.cooldownStart==NOW-1 and layOnHands.cooldown.cooldownDuration==600,
    "Emergency cooldown falls back to a readable start and duration")
COOLDOWNS[10310] = nil
event("SPELL_UPDATE_COOLDOWN")
check(not layOnHands.icon.desaturated and not layOnHands.cooldown.cooldownDuration
    and not layOnHands.cooldown.durationObject,"The Lay on Hands cooldown style and overlay clear when ready")
COMBAT = true
clickSetting("unitFrameLayOnHands")
check(player.blessings.loh:GetAttribute("*spell-ptkBlessing")==10310,
    "Disabling Lay on Hands defers removing its secure action during combat")
COMBAT = false
event("PLAYER_REGEN_ENABLED")
check(not player.blessings.loh:GetAttribute("*spell-ptkBlessing") and layOnHands:GetAttribute("*spell-ptkBlessing")==10310
    and party.blessings.bop:GetAttribute("*spell-ptkBlessing")==1022
    and party.blessings.freedom:GetAttribute("*spell-ptkBlessing")==1044,
    "Leaving combat removes the Solo Lay on Hands action without changing the Party actions")
clickSetting("unitFrameLayOnHands")
clickSetting("unitFramePartyActions")
check(not layOnHands:GetAttribute("*spell-ptkBlessing") and not party.blessings.bop:GetAttribute("*spell-ptkBlessing")
    and not party.blessings.freedom:GetAttribute("*spell-ptkBlessing")
    and player.blessings.loh:GetAttribute("*spell-ptkBlessing")==10310,
    "Party can disable all of its emergency buttons without changing Solo")
clickSetting("unitFramePartyActions")

do
    local protection=player.blessings.divineProtection
    local cleanse=player.blessings.cleanse
    check(not db.unitFrameDivineProtection and not db.unitFrameCleanse
        and not protection:IsShown() and not cleanse:IsShown(),
        "The new emergency buttons are opt-in")
    check(not target.blessings.divineProtection and not party.blessings.divineProtection,
        "Divine Protection is only created for the player")
    clickSetting("unitFrameDivineProtection")
    clickSetting("unitFrameCleanse")
    KNOWN[498],KNOWN[1152],KNOWN[4987]=true,true,false
    KNOWN[642],KNOWN[1020]=false,false
    event("LEARNED_SPELL_IN_SKILL_LINE")
    assertBlessing(protection,"Divine Protection",498,"player")
    check(protection:GetAttribute("type2")=="cancelaura" and protection:GetAttribute("spell2")=="Divine Protection"
        and protection.clicks[2]=="RightButtonUp",
        "Divine Protection right-click cancels Divine Protection")
    assertBlessing(cleanse,"Purify",1152,"player")
    assertBlessing(party.blessings.cleanse,"Purify",1152)
    KNOWN[5573],KNOWN[4987]=true,true
    COMBAT=true
    event("LEARNED_SPELL_IN_SKILL_LINE")
    check(cleanse.spellID==1152 and protection.spellID==498,
        "Spell training never reconfigures emergency buttons during combat")
    COMBAT=false
    event("PLAYER_REGEN_ENABLED")
    assertBlessing(protection,"Divine Protection",5573,"player")
    check(protection:GetAttribute("spell2")=="Divine Protection","Higher ranks still cancel Divine Protection")
    assertBlessing(cleanse,"Cleanse",4987,"player")
    KNOWN[642]=true
    event("LEARNED_SPELL_IN_SKILL_LINE")
    check(protection:GetAttribute("*spell-ptkBlessing")==642 and protection.clicks[2]=="RightButtonUp",
        "Divine Shield replaces the highest trained rank of Divine Protection in the same button")
    check(protection:GetAttribute("type2")=="cancelaura" and protection:GetAttribute("spell2")=="Divine Shield",
        "Divine Shield's right click securely cancels Divine Shield")
    KNOWN[1020]=true
    event("SPELLS_CHANGED")
    check(protection:GetAttribute("*spell-ptkBlessing")==1020 and protection:GetAttribute("spell2")=="Divine Shield",
        "The highest trained Divine Shield rank keeps right-click cancellation")
    check(party.blessings.cleanse.spellID==4987,"Group cards upgrade to Cleanse as well")
    clickSetting("unitFramePartyActions")
    check(not party.blessings.cleanse.spellID and cleanse.spellID==4987,
        "Disabling party actions leaves the player's Cleanse button active")
    clickSetting("unitFramePartyActions")
    clickSetting("unitFrameCleanse")
    clickSetting("unitFrameDivineProtection")
    check(not protection:GetAttribute("type2") and not protection:GetAttribute("spell2"),
        "Disabling the button clears its cancellation action")
    KNOWN[498],KNOWN[5573],KNOWN[1152],KNOWN[642],KNOWN[1020]=nil,nil,nil,nil,nil
end

db.unitFramePartyDebuffs="cleanse"
kit:RefreshUnitFrames()
UNITS.party1.removable = {{name = "Poison", dispelName = "Poison", icon = 1122, spellId = 1234,
    auraInstanceID = 1, canActivePlayerDispel = true}}
event("UNIT_AURA", "party1")
check(filters.party1 and filters.party1:find("HARMFUL", 1, true) and filters.party1:find("RAID", 1, true),
    "Dispel indicator asks the native harmful raid filter")
check(party.dispel:IsShown() and not kit.unitFrames.party2.dispel:IsShown(),
    "A dispellable aura lights up only the affected member")
db.unitFramePartyDebuffs="off"
kit:RefreshUnitFrames()
check(not party.dispel:IsShown(),"Party Debuffs Off independently removes the unit dispel cue")
db.unitFramePartyDebuffs="cleanse"
kit:RefreshUnitFrames()
UNITS.party1.removable = {}
event("UNIT_AURA", "party1")
check(not party.dispel:IsShown(), "Dispellable indicator clears when the aura leaves")
UNITS.party1.removable = {{spellId = SECRET, dispelName = SECRET},
    {spellId = 8888, dispelName = "Curse"}}
event("UNIT_AURA", "party1")
check(not party.dispel:IsShown(), "Restricted and curse aura records cannot produce a Paladin dispel cue")
UNITS.party1.removable = nil
UNITS.party1.forbearance = true
event("UNIT_AURA", "party1")
check(party.blessings.bop.icon.desaturated and not party.dispel:IsShown(),
    "Forbearance warns on the protection button without presenting a dispel")
check(not layOnHands.icon.desaturated, "Forever's Forbearance does not block Lay on Hands")
UNITS.party1.forbearance = nil
event("UNIT_AURA", "party1")
check(not party.blessings.bop.icon.desaturated, "Protection button clears Forbearance styling when it ends")
UNITS.party1.connected = false
event("UNIT_CONNECTION", "party1")
check(party.statusLabel.text == "Offline" and party.health.value == 0, "Offline status replaces the health reading")
UNITS.party1.connected, UNITS.party1.dead = true, true
event("UNIT_FLAGS", "party1")
check(party.statusLabel.text == "Dead" and party.health.value == 0, "Dead status replaces the health reading")
UNITS.party1.dead = false
event("GROUP_ROSTER_UPDATE")
check(party.statusLabel.text == "" and party.health.value == 90, "Roster changes clear stale status")

COMBAT = true
UNITS.party1.health = 42
event("UNIT_HEALTH", "party1")
check(party.health.value == 42, "Secure frames can still repaint readable health in combat")
UNITS.party1.health, UNITS.party1.healthMax, UNITS.party1.name = SECRET, SECRET, SECRET
CurveConstants={ScaleTo100={}}
function UnitHealthPercent(unit, predicted, curve)
    assert(unit=="party1" and not predicted and curve==CurveConstants.ScaleTo100)
    return SECRET
end
function UnitPowerPercent(unit, power, unmodified, curve)
    assert(unit=="player" and power==0 and not unmodified and curve==CurveConstants.ScaleTo100)
    return SECRET
end
event("UNIT_HEALTH", "party1")
event("UNIT_NAME_UPDATE", "party1")
check(party.health.value ~= 42 and party.healthLabel.text=="777" and party.healthPercentLabel.text=="777%"
    and not issecretvalue(party.nameLabel.text), "Restricted health reaches native fill and text formatting")
UNITS.player.power, UNITS.player.powerMax = SECRET, SECRET
event("UNIT_POWER_UPDATE", "player", "MANA")
check(player.power.value ~= 412 and player.power:IsShown() and player.powerLabel.text=="777"
    and player.powerPercentLabel.text=="777%",
    "Restricted mana uses native fill, numbers and percentage")
player.scripts.OnEnter(player)
check(tooltip.lines[4].text=="Mana  777 / 777", "Hover formats restricted current and max mana natively")
player.scripts.OnLeave(player)
party.scripts.OnEnter(party)
check(tooltip.lines[3].text=="Health  777 / 777", "Hover formats restricted current and max health natively")
party.scripts.OnLeave(party)
local previousDriver, previousPoint = party.stateDrivers.visibility, party.point
clickSetting("unitFrameParty")
kit:PositionUnitFrames()
check(party.stateDrivers.visibility == previousDriver and party.point == previousPoint,
    "Combat settings defer protected visibility and layout")
COMBAT = false
event("PLAYER_REGEN_ENABLED")
check(not party:IsShown() or party.stateDrivers.visibility ~= previousDriver, "Deferred settings apply after combat")
check(FIRST_CLIQUE[party] == true, "Hide/show leaves registration discoverable without re-hooking the slot")

GROUP, RAID = false, false
UNITS.target, UNITS.targettarget, UNITS.party1, UNITS.party2 = nil, nil, nil, nil
UNITS.party3, UNITS.party4 = nil, nil
db.unitFramePlayer, db.unitFrameTarget, db.unitFrameTargetTarget, db.unitFrameParty = false, false, false, false
kit:RefreshUnitFrames()
local function registryCount()
    local count = 0
    for _ in pairs(FIRST_CLIQUE) do count = count+1 end
    return count
end
local originalCliqueCount = registryCount()
kit.previewButton.scripts.OnClick(kit.previewButton,"LeftButton")
check(kit.preview and kit.settings:IsShown(), "HUD preview keeps its Settings window open")
COMBAT=true
kit.events.scripts.OnEvent(kit.events,"PLAYER_REGEN_DISABLED")
check(not kit.preview and kit.settings:IsShown(), "Combat ends HUD preview without closing Settings")
COMBAT=false
kit.events.scripts.OnEvent(kit.events,"PLAYER_REGEN_ENABLED")
kit.unitFrameTabs.frames.scripts.OnClick(kit.unitFrameTabs.frames,"LeftButton")
kit.soloFramePreviewButton.scripts.OnClick(kit.soloFramePreviewButton,"LeftButton")
check(kit.settings:IsShown() and kit.unitFramePreviewLayout=="solo" and kit.unitFrameSamples.player:IsShown()
    and kit.unitFrameSamples.target:IsShown() and kit.unitFrameSamples.targettarget:IsShown()
    and not kit.unitFrameSamples.party1:IsShown() and registryCount()==originalCliqueCount,
    "Solo preview shows only three inert sample cards and leaves Settings open")
checkBars(kit.unitFrameSamples.player,25,10,"Player preview")
checkBars(kit.unitFrameSamples.targettarget,19,8,"Target-of-target preview")
kit.unitFramePreviewExit.scripts.OnClick(kit.unitFramePreviewExit,"LeftButton")
check(not kit.unitFramePreview and kit.settings:IsShown(),"The Solo preview exit restores the live layout without closing Settings")
kit.unitFrameTabs.partyFrames.scripts.OnClick(kit.unitFrameTabs.partyFrames,"LeftButton")
kit.unitFramePreviewButton.scripts.OnClick(kit.unitFramePreviewButton, "LeftButton")
check(kit.settings:IsShown() and kit.unitFramePreview and kit.unitFramePreviewLayout=="party",
    "Party preview can be enabled solo while Settings stays open")
checkBars(kit.unitFrameSamples.party1,19,10,"Party preview")
check(kit.unitFramePreviewExit:IsShown(), "Sample layouts have a persistent exit control")
for _, unit in ipairs(tokens) do
    local sample = kit.unitFrameSamples[unit]
    check(sample and sample:IsShown() and sample ~= kit.unitFrames[unit],
        unit .. " has a visible representative preview card")
    check(not sample.protected and not sample.templateOnClick and not sample:GetAttribute("unit")
        and not sample:GetAttribute("*type1") and not FIRST_CLIQUE[sample],
        unit .. " preview has no secure or Clique action")
    for _, button in pairs(sample.blessings or {}) do
        check(not button.protected and not button.templateOnClick and not button:GetAttribute("*type-ptkBlessing")
            and not FIRST_CLIQUE[button], unit .. " has no working preview Blessing")
    end
end
check(registryCount() == originalCliqueCount, "Preview leaves Clique registrations untouched")
check(kit.unitFrameSamples.party1.blessings.loh:IsShown(),
    "Preview shows the opted-in Lay on Hands slot without making it actionable")
checkSideActionStack(kit.unitFrameSamples.player,-1)
checkSideActionStack(kit.unitFrameSamples.target,1)
checkSideActionStack(kit.unitFrameSamples.targettarget,1)
check(not db.unitFramePlayer and not db.unitFrameTarget and not db.unitFrameTargetTarget and not db.unitFrameParty,
    "Preview never enables a live frame setting")

local previewTarget = kit.unitFrameSamples.target
local startX, startY = anchorX(previewTarget), anchorY(previewTarget)
previewTarget.GetCenter = function(frame)
    return (400+anchorX(frame))/frame:GetEffectiveScale(), (300+anchorY(frame))/frame:GetEffectiveScale()
end
local cursorX, cursorY = 580, 410
function GetCursorPosition() return cursorX, cursorY end
check(db.unitFramesLocked, "Live frame positions are still locked before preview drag")
previewTarget.scripts.OnDragStart(previewTarget)
cursorX, cursorY = cursorX+25, cursorY-19
frameEvents.scripts.OnUpdate(frameEvents, .016)
previewTarget.scripts.OnDragStop(previewTarget)
local previewPosition = db.unitFramePositions.target
check(previewPosition and near(previewPosition.x,nearestGrid(startX+25)) and near(previewPosition.y,nearestGrid(startY-19)),
    "Dragging a preview snaps and persists the real card's screen position")
COMBAT = true
frameEvents.scripts.OnUpdate(frameEvents,.016)
check(not kit.unitFramePreview and not previewTarget:IsShown() and not kit.unitFramePreviewExit:IsShown() and kit.settings:IsShown(),
    "The update loop ends preview in combat even before the event is received")
check(db.unitFramePositions.target == previewPosition, "Combat exit preserves completed preview drags")
COMBAT = false
event("PLAYER_REGEN_ENABLED")
clickSetting("unitFrameTarget")
check(near(anchorX(target),previewPosition.x) and near(anchorY(target),previewPosition.y),
    "The actual target card restores the position set in preview")
kit:SetUnitFramePreview(true)
local previewDriver = target.stateDrivers.visibility
check(previewDriver and previewDriver:find("[nocombat] hide;",1,true),
    "Preview safely suppresses duplicate live cards until combat starts")
COMBAT = true
event("PLAYER_REGEN_DISABLED")
check(not previewTarget:IsShown() and target.stateDrivers.visibility == previewDriver,
    "The preview leaves live secure visibility to its native combat rule")
COMBAT = false
event("PLAYER_REGEN_ENABLED")
check(target.stateDrivers.visibility and not target.stateDrivers.visibility:find("[nocombat] hide;",1,true),
    "Normal live visibility is restored out of combat")

db.unitFramePlayer=true
UNITS.player.power,UNITS.player.powerMax=310,1000
kit:RefreshUnitFrames()
-- The mock records secure drivers but does not run the client's visibility rules.
player:Show()
COMBAT=true
event("PLAYER_REGEN_DISABLED")
UNITS.player.health,UNITS.player.power=755,260
event("UNIT_HEALTH",SECRET)
event("UNIT_POWER_FREQUENT",SECRET,"MANA")
check(player.health.value~=755 and player.power.value~=260,"Opaque combat events do not identify a frame")
NOW=NOW+.15
frameEvents.scripts.OnUpdate(frameEvents,.15)
check(player.health.value==755 and player.power.value==260,"Combat reconciliation still fetches live health and mana")
UNITS.player.health,UNITS.player.power=701,231
local playerEvents=player.resourceEvents
check(playerEvents.events.UNIT_HEALTH[1]=="player" and playerEvents.events.UNIT_POWER_FREQUENT[1]=="player",
    "Live health and mana events are registered for this card's unit")
playerEvents.scripts.OnEvent(playerEvents,"UNIT_HEALTH",SECRET)
check(player.health.value==701 and player.power.value==231,"Unit-bound events repaint without reading a secret payload")
COMBAT=false

local buffList={
    {name="Fortitude",spellId=21562,icon=100,expirationTime=NOW+90},
    {name="Flask",spellId=17626,icon=101,expirationTime=NOW+350},
    {name="Songflower",spellId=15366,icon=102,expirationTime=NOW+20},
    {name="Permanent",spellId=99999,icon=103,expirationTime=0},
}
local debuffList={
    {name="Magic",spellId=101,icon=201,dispelName="Magic",expirationTime=NOW+10},
    {name="Poison",spellId=102,icon=202,dispelName="Poison",expirationTime=NOW+11},
    {name="Curse",spellId=103,icon=203,dispelName="Curse",expirationTime=NOW+5},
}
Enum.UnitAuraSortRule={Expiration=3}
local lastDebuffFilter
C_UnitAuras.GetUnitAuras=function(_,filter,_,sort)
    check(sort==3,"Native aura fallback requests expiration sorting")
    if filter=="HELPFUL" then return buffList end
    lastDebuffFilter=filter
    return debuffList
end
db.unitFrameBuffs,db.unitFrameDebuffs,db.unitFrameAuraLimit="all","off",2
kit:RefreshUnitFrames()
check(player.auraBadges[1].auraName=="Songflower" and player.auraBadges[2].auraName=="Fortitude"
    and not player.auraBadges[3],"Aura cap keeps the shortest timed buffs above the frame")
db.unitFrameBuffs="flask";kit:RefreshUnitFrames()
check(player.auraBadges[1].auraName=="Flask" and not player.auraBadges[2]:IsShown(),"Flask-only filter hides other buffs")
db.unitFrameBuffs="world";kit:RefreshUnitFrames()
check(player.auraBadges[1].auraName=="Songflower" and not player.auraBadges[2]:IsShown(),"World-buff filter hides flasks and normal buffs")
db.unitFrameBuffs,db.unitFrameDebuffs="off","cleanse"
kit.cleanseSpell=1152;kit:RefreshUnitFrames()
check(lastDebuffFilter=="HARMFUL|RAID" and player.auraBadges[1].auraName=="Poison"
    and not player.auraBadges[2]:IsShown(),"Purify shows poison but does not show magic or curses")
kit.cleanseSpell=4987;kit:RefreshUnitFrames()
check(player.auraBadges[1].auraName=="Magic" and player.auraBadges[2].auraName=="Poison", "Cleanse adds magic effects")
BuffFrame=CreateFrame("Frame","BuffFrame",UIParent)
DebuffFrame=CreateFrame("Frame","DebuffFrame",UIParent)
db.unitFrameBuffs,db.unitFrameAuraLimit="all",5
kit:RefreshUnitFrames()
check(not BuffFrame:IsVisible() and not DebuffFrame:IsVisible(),"Full buffs and enabled dispels replace native aura frames")
check(player.auraBadges[1].point[1]=="CENTER" and player.auraBadges[1].point[2]==player.health
    and player.auraBadges[1].point[4]==-8.5 and player.auraBadges[2].point[4]==8.5
    and not player.auraBadges[1].mouse and player.auraBadges[1].width==15
    and player.auraBadges[1].time.text=="" and not player.auraBadges[1].timerShade:IsShown()
    and player.auraBadges[3].point[1]=="BOTTOMLEFT" and player.auraBadges[3].point[4]==0
    and player.auraBadges[3].width==28 and not player.auraBadges[3].template,
    "Mixed effects split centered pointer-transparent debuffs from plain, left-packed buffs")
buffList[#buffList+1]={name="Rallying Cry of the Dragonslayer",spellId=22888,icon=104,expirationTime=NOW+7200}
db.unitFrameDebuffs="off"
kit:RefreshUnitFrames()
local longBuff,untimed=player.auraBadges[4],player.auraBadges[5]
check(longBuff.auraName=="Rallying Cry of the Dragonslayer" and longBuff.time.text=="120m"
    and longBuff.time.fontSize==11 and longBuff.timerShade:IsShown()
    and longBuff.time:GetNumPoints()==1 and longBuff.time:GetPoint(1)=="BOTTOM" and not longBuff.time:GetWidth(),
    "A three-digit world buff timer uses its natural text width with a shaded backdrop")
check(untimed.time.text=="" and not untimed.timerShade:IsShown(),"Permanent buffs keep the full icon visible")
db.unitFrameTargetTargetBuffs="all"
check(kit:UnitFrameAuraClearance(targettarget.spec)==28,
    "The narrower target-of-target card reserves exactly one row for five smaller buff icons")

local modes={}
for _,key in ipairs({"unitFrameBuffs","unitFrameDebuffs","unitFrameAuraLimit","unitFrameTargetBuffs",
    "unitFrameTargetDebuffs","unitFrameTargetTargetBuffs","unitFrameTargetTargetDebuffs",
    "unitFramePartyBuffs","unitFramePartyDebuffs","unitFrameTarget","unitFrameTargetTarget","unitFrameParty"}) do
    modes[key]=db[key]
end
local originalTarget,originalToT,originalParty,originalGroup=UNITS.target,UNITS.targettarget,UNITS.party1,GROUP
UNITS.target={name="Enemy",health=800,healthMax=900,hostile=true}
UNITS.targettarget={name="Ally",health=700,healthMax=1000}
UNITS.party1={name="Party",health=650,healthMax=900,class="WARRIOR"}
GROUP=true
db.unitFrameTarget,db.unitFrameTargetTarget,db.unitFrameParty=true,true,true
db.unitFrameBuffs,db.unitFrameDebuffs,db.unitFrameAuraLimit="all","all",9
db.unitFrameTargetBuffs,db.unitFrameTargetDebuffs="flask","all"
db.unitFrameTargetTargetBuffs,db.unitFrameTargetTargetDebuffs="all","off"
db.unitFramePartyBuffs,db.unitFramePartyDebuffs="world","cleanse"
for index=6,9 do
    buffList[index]={name="Extra buff "..index,spellId=600+index,icon=300+index,expirationTime=NOW+800+index}
end
kit:RefreshUnitFrames()
local function visibleAuras(frame,harmful)
    local result={}
    for _,badge in ipairs(frame.auraBadges or {}) do
        if badge:IsShown() and badge.harmful==harmful then result[#result+1]=badge end
    end
    return result
end
local ownBuffs,ownDebuffs=visibleAuras(player,false),visibleAuras(player,true)
check(#ownBuffs==9 and #ownDebuffs==3 and ownDebuffs[1].point[4]==-17 and ownDebuffs[3].point[4]==17,
    "Debuffs are capped at three without consuming the independent nine-slot buff budget")
check(ownBuffs[1].point[4]==0 and ownBuffs[5].point[4]==124 and ownBuffs[5].point[5]==3
    and ownBuffs[6].point[4]==0 and ownBuffs[6].point[5]==34 and ownBuffs[9].point[4]==93,
    "Helpful effects advance through five columns per row regardless of the number of debuffs")
local targetBuffs,totBuffs,partyBuffs=visibleAuras(target,false),visibleAuras(targettarget,false),visibleAuras(party,false)
check(#targetBuffs==1 and targetBuffs[1].auraName=="Flask" and #visibleAuras(target,true)==3,
    "Target can use Flask-only buffs and unfiltered debuffs independently")
check(#totBuffs==9 and #visibleAuras(targettarget,true)==0 and totBuffs[5].point[4]==112
    and totBuffs[5].width==25 and totBuffs[6].point[4]==0 and totBuffs[6].point[5]==31,
    "Target of target fits five smaller icons per row and respects its own Off debuff mode")
check(#partyBuffs==2 and partyBuffs[1].auraName=="Songflower"
    and #visibleAuras(party,true)==2,"Party can show world buffs and only Paladin dispels simultaneously")
kit.unitFrameTabs.frameAuras.scripts.OnClick(kit.unitFrameTabs.frameAuras,"LeftButton")
local targetMode=kit.auraModeButtons.unitFrameTargetBuffs.button
targetMode.scripts.OnClick(targetMode,"LeftButton")
check(db.unitFrameTargetBuffs=="consumables" and db.unitFrameBuffs=="all"
    and db.unitFramePartyBuffs=="world" and db.unitFrameTargetTargetBuffs=="all"
    and #visibleAuras(target,false)==3 and #visibleAuras(party,false)==2,
    "Changing the real Target Buffs setting leaves every other unit's filter alone")
buffList[10]={name="Greater Blessing of Kings",spellId=25898,icon=410,sourceUnit="party3",expirationTime=NOW+130}
buffList[11]={name="Item supplied by a Paladin",spellId=85000,icon=411,sourceUnit="player",expirationTime=NOW+55}
buffList[12]={name="Restricted buff",spellId=SECRET,icon=412,sourceUnit="player",expirationTime=NOW+10}
kit.unitFrameTabs.partyFrames.scripts.OnClick(kit.unitFrameTabs.partyFrames,"LeftButton")
local partyMode=kit.auraModeButtons.unitFramePartyBuffs.button
for _=1,7 do
    if db.unitFramePartyBuffs=="paladin" then break end
    partyMode.scripts.OnClick(partyMode,"LeftButton")
end
local paladinBuffs=visibleAuras(party,false)
check(db.unitFramePartyBuffs=="paladin" and #paladinBuffs==1 and paladinBuffs[1].auraName=="Greater Blessing of Kings"
    and db.unitFrameTargetBuffs=="consumables" and db.unitFrameBuffs=="all",
    "Party Paladin mode selects recognized buffs from other Paladins, excluding item and restricted spell IDs")
for index=12,10,-1 do buffList[index]=nil end
kit:RefreshUnitFrames()
clickSetting("unitFrameBuffTimers")
check(ownBuffs[1].time.text=="" and not ownBuffs[1].timerShade:IsShown() and ownBuffs[1]:IsShown()
    and ownDebuffs[1]:IsShown(),"The Buff countdown control hides countdown text independently of the icons")
clickSetting("unitFrameBuffTimers")
check(ownBuffs[1].time.text~="" and ownBuffs[1].timerShade:IsShown() and ownDebuffs[1].time.text=="",
    "Re-enabling countdowns restores helpful text only")
local readPartyAuras = C_UnitAuras.GetUnitAuras
local partyHarmful = {}
local partyPoison = {name="Dungeon poison",spellId=102,icon=202,auraInstanceID=300,dispelName="Poison"}
C_UnitAuras.GetUnitAuras = function(unit, filter, ...)
    if unit=="party1" then
        if filter=="HARMFUL|RAID" then return partyHarmful end
        if filter=="HELPFUL" and COMBAT then return SECRET end
    end
    return readPartyAuras(unit,filter,...)
end
for _,inCombat in ipairs({false,true}) do
    COMBAT = inCombat
    partyPoison.expirationTime = inCombat and SECRET or NOW+12
    partyPoison.dispelName = inCombat and SECRET or "Poison"
    partyHarmful[1] = partyPoison
    event("UNIT_AURA","party1")
    local shown = visibleAuras(party,true)
    check(#shown==1 and shown[1].auraName=="Dungeon poison",
        "The client's cleanse filter preserves a debuff even when its type and timing are restricted")
    if inCombat then
        check(#visibleAuras(party,false)==0,"Restricted combat buffs do not prevent a readable party debuff")
        check(party.dispelKind=="Debuff" and party.dispel:IsShown(),
            "The unit-frame Cleanse marker displays a generic icon while the dispel type is secret")
    end
    partyHarmful[1] = nil
    event("UNIT_AURA","party1")
    check(#visibleAuras(party,true)==0,"Party dispels clear on removal: combat="..tostring(inCombat))
    check(not party.dispel:IsShown(),"The unit-frame Cleanse marker clears when the removable debuff leaves")
end
COMBAT=true
local originalByIndex=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetUnitAuras=function(unit,filter,...)
    if unit=="party1" and filter=="HARMFUL|RAID" then return SECRET end
    return readPartyAuras(unit,filter,...)
end
C_UnitAuras.GetAuraDataByIndex=function(unit,index,filter)
    if unit=="party1" and filter=="HARMFUL|RAID" then
        if index==1 then return SECRET end
        if index==2 then return partyPoison end
        return nil
    end
    return originalByIndex(unit,index,filter)
end
party.resourceEvents.scripts.OnEvent(party.resourceEvents,"UNIT_AURA",SECRET,SECRET)
check(#visibleAuras(party,true)==1,"An opaque indexed aura does not hide a later readable combat debuff")
C_UnitAuras.GetAuraDataByIndex=originalByIndex
COMBAT = false
C_UnitAuras.GetUnitAuras = readPartyAuras
event("UNIT_AURA","party1")

for key,value in pairs(modes) do db[key]=value end
db.unitFrameTargetTargetBuffs="off"
UNITS.target,UNITS.targettarget,UNITS.party1,GROUP=originalTarget,originalToT,originalParty,originalGroup
for index=9,6,-1 do buffList[index]=nil end
db.unitFrameBuffs,db.unitFrameDebuffs="flask","off"
kit:RefreshUnitFrames()
check(BuffFrame:IsVisible() and DebuffFrame:IsVisible(),"Filtering buffs or turning debuffs off restores the corresponding stock frames")
db.unitFrameBuffs,db.unitFrameDebuffs="off","cleanse"
kit.cleanseSpell=nil;kit:RefreshUnitFrames()
check(not player.auraBadges[1]:IsShown(),"No cleanse-only icons when neither spell is learned")
kit.cleanseSpell=4987
debuffList[1].auraInstanceID=44
kit:RefreshUnitFrames()
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_AURA",SECRET,{removedAuraInstanceIDs={44}})
check(player.auraBadges[1].auraName=="Poison" and not player.auraBadges[2]:IsShown(),
    "A unit-bound removal clears the old card even before the aura snapshot catches up")
table.remove(debuffList,1)
table.remove(debuffList,1)
NOW=NOW+.3
frameEvents.scripts.OnUpdate(frameEvents,.3)
check(not player.auraBadges[1]:IsShown(),"Out-of-combat reconciliation removes an aura even when no event arrives")
table.insert(debuffList,{name="New poison",spellId=102,icon=202,auraInstanceID=45,dispelName="Poison",expirationTime=NOW+10})
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_AURA",SECRET,SECRET)
check(player.auraBadges[1]:IsShown() and player.auraBadges[1].auraName=="New poison",
    "A unit-bound aura event picks up additions with an opaque payload")

db.unitFrameManaRule=true
for _, rank in ipairs({633,2800,10310}) do
    C_Spell.GetSpellPowerCost=function() return {{type=0,cost=300}} end
    UNITS.player.power=300
    kit:RememberManaRuleCast("player","lay-on-hands",rank)
    kit:FinishManaRuleCast("lay-on-hands",rank)
    UNITS.player.power=0
    kit:RenderManaRule(NOW)
    check(not player.manaRuleBar:IsShown(), "Forever Lay on Hands mana drain does not interrupt regeneration")
end
C_Spell.GetSpellPowerCost=function(id) return {{type=0,cost=id==19750 and 40 or 0}} end
kit:RememberManaRuleCast("player","cancel",19750)
kit:CancelManaRuleCast("player","cancel")
kit:RenderManaRule(NOW)
check(not player.manaRuleBar:IsShown(),"Canceled casts do not start the mana rule")
kit:RememberManaRuleCast("player","free",21084)
kit:FinishManaRuleCast("free",21084)
kit:RenderManaRule(NOW)
check(not player.manaRuleBar:IsShown(),"A successful zero-mana spell does not start the countdown")
UNITS.player.power=300
kit:RememberManaRuleCast("player","paid",19750)
kit:FinishManaRuleCast("paid",19750)
kit:RenderManaRule(NOW)
check(not player.manaRuleBar:IsShown(),"Readable mana waits for the confirmed spend")
UNITS.player.power=260
NOW=NOW+.05
kit:RenderManaRule(NOW)
check(player.manaRuleBar:IsShown() and near(player.manaRuleBar.value,4.95),"Confirmed spend starts at the successful cast time")
check(player.manaRuleBar.statusBarTexture:find("ManaBurnFill",1,true)
    and player.manaRuleBar.glow.texture:find("ManaBurnTip",1,true),
    "The five-second rule uses the new luminous fill and leading ember")
NOW=NOW+5
kit:RenderManaRule(NOW)
check(not player.manaRuleBar:IsShown(),"The mana rule bar hides after five seconds")
UNITS.player.power=SECRET
kit:RememberManaRuleCast("player","secret-cost",19750)
kit:FinishManaRuleCast("secret-cost",19750)
kit:RenderManaRule(NOW)
check(player.manaRuleBar:IsShown() and player.manaRuleBar.value==5,"Restricted mana uses the observed spell cost on a successful cast")
check(not COMBAT and player.manaRuleBar.glow.alpha>0,"The out-of-combat timer starts with a glow")
NOW=NOW+4.8
kit:RenderManaRule(NOW)
check(player.manaRuleBar:IsShown() and player.manaRuleBar.alpha>0 and player.manaRuleBar.alpha<1,
    "The bar fades inside the final part of its five-second window")
db.reducedMotion=true
kit:RenderManaRule(NOW)
local quietGlow=player.manaRuleBar.glow.alpha
NOW=NOW+.04
kit:RenderManaRule(NOW)
check(player.manaRuleBar.alpha==1 and player.manaRuleBar.glow.alpha==quietGlow
    and near(player.manaRuleBar.value,.16),
    "Reduced Motion holds a steady light while the timer still drains")
db.reducedMotion=false
NOW=NOW+.3
kit:RenderManaRule(NOW)
check(not player.manaRuleBar:IsShown(),"The fade leaves no bar after the five-second window")
local manaEvents=player.manaRuleEvents
check(manaEvents.events.UNIT_SPELLCAST_SUCCEEDED[1]=="player","The mana rule listens on the player spell event directly")
manaEvents.scripts.OnEvent(manaEvents,"UNIT_SPELLCAST_SENT",SECRET,"", "ooc-cast",19750)
manaEvents.scripts.OnEvent(manaEvents,"UNIT_SPELLCAST_SUCCEEDED",SECRET,"ooc-cast",19750)
kit:RenderManaRule(NOW)
check(player.manaRuleBar:IsShown() and player.manaRuleBar.value==5,"A paid out-of-combat cast starts even with a restricted event unit")
NOW=NOW+5.01
kit:RenderManaRule(NOW)
local incoming={player=180}
function UnitGetIncomingHeals(unit,healer)
    check(healer==nil,"Incoming healing includes every healer and the player")
    return incoming[unit]
end
UNITS.player.power=280
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_POWER_FREQUENT",SECRET,"MANA")
local function checkResourceHover(message)
    local lines=kit.unitFrameStats.lines
    local forecast=false
    for _,line in ipairs(lines) do
        if line:IsShown() and type(line.text)=="string"
            and (line.text:find("Incoming healing",1,true) or line.text:find("Mana cost",1,true)) then
            forecast=true
        end
    end
    check(not forecast and lines[3].text=="Health  701 / 1000" and lines[4].text=="Mana  280 / 1000",message)
end
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_HEAL_PREDICTION",SECRET)
check(player.incomingHeal:IsShown() and player.incomingHeal.value==180 and player.incomingHeal:GetParent().clipsChildren,
    "Native healing attaches a clipped prediction without changing the health amount")
player.scripts.OnEnter(player)
checkResourceHover("Hover keeps exact health and mana and omits the incoming-heal forecast")
player.scripts.OnLeave(player)
incoming.player=SECRET
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_HEAL_PREDICTION",SECRET)
check(player.incomingHeal:IsShown() and issecretvalue(player.incomingHeal.value),"Restricted heals go directly to the native meter")
incoming.player=nil
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_HEAL_PREDICTION",SECRET)
check(not player.incomingHeal:IsShown(),"Removed heal predictions clear on the next unit event")

local casting=19750
function UnitCastingInfo(unit)
    if unit=="player" and casting then
        return "Flash of Light",nil,nil,NOW*1000,NOW*1000+1500,nil,nil,nil,casting
    end
end
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_SPELLCAST_START",SECRET)
check(player.pendingMana:IsShown() and player.pendingMana.value==40 and player.pendingMana.reverseFill,
    "A cast-time spell forecasts its mana cost backward from the current fill")
player.scripts.OnEnter(player)
checkResourceHover("Hover keeps exact health and mana and omits the mana-cost forecast")
player.scripts.OnLeave(player)
casting=nil
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_SPELLCAST_INTERRUPTED",SECRET)
check(not player.pendingMana:IsShown(),"Interrupting the cast clears the mana forecast")
casting=21084
player.resourceEvents.scripts.OnEvent(player.resourceEvents,"UNIT_SPELLCAST_START",SECRET)
check(not player.pendingMana:IsShown(),"A zero-cost cast does not draw a mana forecast")

local create=CreateFrame
local nativeCalls=0
function CreateFrame(kind,name,parent,template)
    if kind~="AuraContainer" then return create(kind,name,parent,template) end
    assert(not COMBAT and parent==player and template=="CustomAuraContainerTemplate")
    nativeCalls=nativeCalls+1
    local container=create("Frame",name,parent)
    function container:SetEnabled(value) assert(not COMBAT); self.active=value end
    function container:SetUnit(unit) assert(not COMBAT); self.unit=unit end
    function container:AddAuraGroup(key,filter,options)
        assert(not COMBAT and key=="PaladinTankKitCleanse" and filter=="HARMFUL")
        self.options=options
    end
    function container:SetAuraGroupCandidateFilters(key,filters)
        assert(not COMBAT and key=="PaladinTankKitCleanse")
        self.filters=filters
    end
    return container
end
player.nativeCleanse=nil
db.unitFrameDebuffs="cleanse"
kit.cleanseSpell=4987
kit:PrepareUnitFrameAuras(player)
local native=player.nativeCleanse
check(nativeCalls==1 and native.active and native.unit=="player" and native.options.maxFrameCount==3
    and native.filters.includeDispelTypes.Disease and native.filters.includeDispelTypes.Poison
    and native.filters.includeDispelTypes.Magic and not native.filters.includeDispelTypes.Curse
    and native.filters.excludeSpellIDs[25771],"The client draws up to three Paladin-removable harmful auras on the player")
COMBAT=true
local rendered=create("Button",nil,native)
function rendered:SetIcon(icon) self.icon=icon end
native.options.initializeFrame(rendered)
check(rendered.icon and not rendered:IsMouseEnabled(),"The client can allocate new aura icons during combat without intercepting Clique")
event("UNIT_AURA","player")
check(native.active and native:IsShown() and #visibleAuras(player,true)==0,
    "The native display stays active through combat without drawing a duplicate Lua icon")
COMBAT=false
kit.cleanseSpell=1152
kit:PrepareUnitFrameAuras(player)
check(nativeCalls==1 and native.filters.includeDispelTypes.Disease and not native.filters.includeDispelTypes.Magic,
    "Purify reuses the native display and removes Magic eligibility")
db.unitFrameDebuffs="off"
kit:PrepareUnitFrameAuras(player)
check(not native.active and not native:IsShown(),"Debuffs Off disables the native player icons")
CreateFrame=create
print("PASS: " .. total .. " unit-frame identity, health, spell, dispel and combat checks.")
