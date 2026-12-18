local kit, total = TEST_NS, 0
local function check(condition, message)
    assert(condition, message)
    total = total + 1
end
local nativePlayer = CreateFrame("Button", "PlayerFrame", UIParent)
local nativeTarget = CreateFrame("Button", "TargetFrame", UIParent)
UNITS.player = {name="Paladin", health=900, healthMax=1000}
UNITS.target = {name="Target", health=450, healthMax=600}

check(kit.frame and not kit.unitFrameEvents, "The addon can open Settings while world-entry initialization is missing")
check(nativePlayer:IsVisible() and nativeTarget:IsVisible(), "Native frames remain available before replacements initialize")
SlashCmdList.PALADINTANKKIT("settings")
kit.settingsTabs.frames.scripts.OnClick(kit.settingsTabs.frames, "LeftButton")
local function toggle(key)
    local row = kit.checks[key]
    row.scripts.OnClick(row, "LeftButton")
end

local create = CreateFrame
local clipAttempts, eventAttempts, obsoleteAttempts, optionalAttempts = 0, 0, 0, 0
function CreateFrame(kind, name, parent, template)
    local frame = create(kind,name,parent,template)
    local registerEvent = frame.RegisterEvent
    frame.RegisterEvent = function(self,event)
        if event=="LEARNED_SPELL_IN_TAB" then
            obsoleteAttempts = obsoleteAttempts+1
            error("Frame:RegisterEvent(): Unknown event LEARNED_SPELL_IN_TAB")
        end
        if event=="UI_SCALE_CHANGED" then
            optionalAttempts = optionalAttempts+1
            error("Frame:RegisterEvent(): simulated unavailable UI_SCALE_CHANGED")
        end
        return registerEvent(self,event)
    end
    if kind=="Frame" and parent and parent.statusBarTexture then
        frame.SetClipsChildren = function()
            clipAttempts = clipAttempts+1
            error("simulated missing prediction clip support")
        end
    end
    if kind=="Frame" and parent and parent:GetAttribute("unit")=="player" then
        local register = frame.RegisterUnitEvent
        frame.RegisterUnitEvent = function(self,event,unit)
            if event=="UNIT_HEALTH" then
                eventAttempts = eventAttempts+1
                error("simulated native scoped-event rejection")
            end
            return register(self,event,unit)
        end
    end
    return frame
end

if COLD_PREVIEW then
    GROUP, RAID, UNITS.target = false, false, nil
    local function clickPreview()
        local button = kit.unitFramePreviewButton
        button.scripts.OnClick(button, "LeftButton")
    end
    COMBAT = true
    clickPreview()
    check(not kit.unitFramePreview and not kit.unitFrameEvents
        and MESSAGES[#MESSAGES]:find("out of combat",1,true),
        "A genuine combat lock blocks cold preview and reports combat")
    COMBAT = false
    local messages = #MESSAGES
    clickPreview()
    check(kit.unitFrameEvents and kit.unitFramePreview and #MESSAGES==messages,
        "Out-of-combat solo preview initializes an absent controller without a false combat message")
    check(optionalAttempts>0 and obsoleteAttempts==0,
        "Preview tolerates a missing optional event without trying the removed event")
    local visible = 0
    for _,sample in pairs(kit.unitFrameSamples) do
        check(sample:IsVisible() and not sample.protected, "Cold preview creates visible, nonsecure sample frames")
        visible = visible+1
    end
    check(visible==7 and not next(kit.unitFrames) and (not ClickCastFrames or not next(ClickCastFrames))
        and nativePlayer:IsVisible(), "Preview is available solo without touching live or Blizzard frames")
    check(kit.unitFrameEvents.events.LEARNED_SPELL_IN_SKILL_LINE,
        "The controller watches the current spell-learn event")
    print("PASS: " .. total .. " cold solo preview, combat and current client event checks.")
    return
end

toggle("unitFramePlayer")
local player = kit.unitFrames and kit.unitFrames.player
check(kit.db.unitFramePlayer and player and player.liveConfigured and player:IsVisible()
    and player.point and player.health.value==900, "Settings immediately initializes and positions the live player")
check(optionalAttempts>0 and obsoleteAttempts==0 and kit.unitFrameEvents.events.LEARNED_SPELL_IN_SKILL_LINE,
    "A live toggle tolerates a rejected optional event and registers the supported spell-learn event")
check(clipAttempts>0, "The fixture exercised a native failure in the optional prediction widget")
local resources = player.resourceEvents
check(eventAttempts>0 and resources.events.UNIT_HEALTH==true,
    "A rejected unit-scoped event falls back to normal registration")
UNITS.player.health=825
resources.scripts.OnEvent(resources,"UNIT_HEALTH","target")
check(player.health.value==900,"Fallback filters an unrelated readable token")
resources.scripts.OnEvent(resources,"UNIT_HEALTH","player")
check(player.health.value==825,"The matching fallback event still updates the visible frame")
check(ClickCastFrames[player] and not nativePlayer:IsVisible(), "The working player frame can replace the Blizzard frame and register with Clique")
toggle("unitFrameTarget")
local target = kit.unitFrames.target
check(target and target.liveConfigured and target.point and target.health.value==450
    and target.stateDrivers.visibility, "An optional display failure leaves target setup and its native driver working")
check(not nativeTarget:IsVisible(), "Native target remains suppressed only once the target card is configured")

toggle("unitFramePlayer")
check(not player:IsShown() and nativePlayer:IsVisible(), "Disabling a live setting restores the native player")
toggle("unitFramePlayer")
check(kit.unitFrames.player==player and player:IsVisible() and not nativePlayer:IsVisible(),
    "Off and back on restores the same live frame immediately")

COMBAT = true
toggle("unitFramePlayer")
check(player:IsVisible() and not nativePlayer:IsVisible(), "In-combat disable leaves existing visibility intact")
COMBAT = false
local events = kit.unitFrameEvents
events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
check(not player:IsVisible() and nativePlayer:IsVisible(), "Deferred disable reconciles after combat")
COMBAT = true
toggle("unitFramePlayer")
check(not player:IsVisible() and nativePlayer:IsVisible(), "In-combat enable never preemptively parks the native frame")
COMBAT = false
events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
check(player:IsVisible() and not nativePlayer:IsVisible(), "Deferred re-enable reconciles after combat")
print("PASS: " .. total .. " live unit frame activation, optional API failure and combat checks.")
