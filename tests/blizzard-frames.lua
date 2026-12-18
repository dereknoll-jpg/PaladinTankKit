local kit, total = TEST_NS, 0
local function check(condition, message)
    assert(condition, message)
    total = total + 1
end

local function stock(name, parent, shown)
    local frame = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
    frame:SetShown(shown)
    return frame
end
local originalPlayerParent = CreateFrame("Frame", nil, UIParent)
local originalTargetParent = CreateFrame("Frame", nil, UIParent)
local originalPartyParent = CreateFrame("Frame", nil, UIParent)
local player = stock("PlayerFrame", originalPlayerParent, true)
local target = stock("TargetFrame", originalTargetParent, true)
local tot = stock("TargetFrameToT", target, true)
target.totFrame = tot
local party = stock("PartyFrame", originalPartyParent, true)
local raid = stock("CompactRaidFrameContainer", UIParent, true)
local function nativeFrameEvent(event, ...)
    local watcher = kit.blizzardFrameEvents
    check(watcher.events[event], event .. " is registered for live frame compatibility")
    watcher.scripts.OnEvent(watcher, event, ...)
end

kit:WatchBlizzardUnitFrames()
kit:RefreshBlizzardUnitFrames()
check(player:IsVisible() and target:IsVisible() and tot:IsVisible() and party:IsVisible(),
    "Native frames are preserved when their TankKit replacements are disabled")

SlashCmdList.PALADINTANKKIT("settings")
kit.settingsTabs.frames.scripts.OnClick(kit.settingsTabs.frames, "LeftButton")
local function click(key)
    kit.checks[key].scripts.OnClick(kit.checks[key], "LeftButton")
end
click("unitFrameTargetTarget")
check(target:GetParent()==originalTargetParent and target:IsVisible() and not tot:IsVisible() and tot:IsShown(),
    "Replacing only target of target keeps the regular native target visible")
click("unitFrameTarget")
check(not target:IsVisible() and target:IsShown() and not tot:IsVisible(),
    "Replaced native target is parked without changing its shown flag")
click("unitFrameTarget")
check(target:IsVisible() and not tot:IsVisible(),
    "Disabling the target replacement leaves independently replaced target of target parked")
click("unitFrameTargetTarget")
check(tot:GetParent()==target and tot:IsVisible(), "Restoring native target of target restores its original parent")
click("unitFrameTarget")
check(tot:GetParent()==target and not tot:IsVisible(),
    "The native target carries its native target-of-target child when parked")
click("unitFrameTarget")
check(target:GetParent()==originalTargetParent and tot:GetParent()==target and tot:IsVisible(),
    "Disabling the replacement restores both native target ancestors")

click("unitFramePlayer")
click("unitFrameParty")
check(not player:IsVisible() and player:IsShown() and not party:IsVisible() and party:IsShown(),
    "Player and party compatibility removes duplicate frames while retaining native shown state")
check(raid:GetParent()==UIParent and raid:IsVisible(), "Independent native raid frames are outside the current replacements")
local compact = stock("CompactPartyFrame", originalPartyParent, false)
nativeFrameEvent("ADDON_LOADED", "Blizzard_CompactRaidFrames")
check(compact:GetParent()~=originalPartyParent and not compact:IsShown(), "Late native compact party is discovered without forcing its shown state")

COMBAT = true
click("unitFramePlayer")
click("unitFrameParty")
check(not player:IsVisible() and not party:IsVisible() and compact:GetParent()~=originalPartyParent,
    "Protected native parents stay parked during combat settings changes")
COMBAT = false
nativeFrameEvent("PLAYER_REGEN_ENABLED")
check(player:GetParent()==originalPlayerParent and player:IsVisible()
    and party:GetParent()==originalPartyParent and party:IsVisible()
    and compact:GetParent()==originalPartyParent and not compact:IsShown(),
    "Leaving combat restores original roots and each native shown state")

click("unitFramePlayer")
SlashCmdList.PALADINTANKKIT("off")
check(player:IsVisible() and player:GetParent()==originalPlayerParent,
    "TankKit global off restores the parked native player")
SlashCmdList.PALADINTANKKIT("on")
check(not player:IsVisible(), "TankKit global on reapplies opted-in replacement")
print("PASS: " .. total .. " native frame replacement, hierarchy and combat checks.")
