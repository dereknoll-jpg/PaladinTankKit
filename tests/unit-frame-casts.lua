local kit,total=TEST_NS,0
local function check(condition,message)
    assert(condition,message)
    total=total+1
end
local function near(a,b) return math.abs(a-b)<.001 end
local function press(button) button.scripts.OnClick(button,"LeftButton") end
local function toggle(key) press(assert(kit.checks[key],key)) end
local function event(name,...)
    kit.unitFrameEvents.scripts.OnEvent(kit.unitFrameEvents,name,...)
end
local function castEvent(bar,name,unit,...)
    check(bar.events[name],name.." is registered for its attached cast bar")
    bar.scripts.OnEvent(bar,name,unit,...)
end

UIParent:SetSize(1920,1080)
UNITS.target={name="Training caster",guid="Creature-0-1-2-3-1000-1",hostile=true,health=700,healthMax=1000}
UNITS.targettarget={name="Second caster",guid="Creature-0-1-2-3-1001-1",hostile=true,health=500,healthMax=800}
local stock=CreateFrame("Button","TargetFrame",UIParent)
local stockCast=CreateFrame("StatusBar","TargetFrameSpellBar",stock)
local stockToT=CreateFrame("Button","TargetFrameToT",stock)
local playerCast=CreateFrame("StatusBar","PlayerCastingBarFrame",UIParent,"SecureUnitButtonTemplate")
stock.totFrame=stockToT
playerCast:SetPoint("CENTER",UIParent,"CENTER",-17,-193)
playerCast:SetSize(200,18)
playerCast:SetValue(.37)
function playerCast:UpdateBarFillTexture()
    self:SetStatusBarTexture("native-"..(self.barType or "standard"))
    self:SetStatusBarColor(1,1,1)
end
playerCast:UpdateBarFillTexture()
local playerCastPoint=playerCast.point
Enum={StatusBarInterpolation={Immediate=0},StatusBarTimerDirection={ElapsedTime=0,RemainingTime=1}}
local states,queries={},0
local function readCast(unit,channel)
    queries=queries+1
    local cast=states[unit]
    if cast and cast.channel==channel then
        if channel then return cast.name,cast.name,101,cast.start,cast.finish,false,false,190 end
        return cast.name,cast.name,100,cast.start,cast.finish,false,"cast-id",false,133
    end
end
function UnitCastingInfo(unit) return readCast(unit,false) end
function UnitChannelInfo(unit) return readCast(unit,true) end
function UnitCastingDuration(unit)
    local state=states[unit]
    if state and not state.channel then return state.native end
end
function UnitChannelDuration(unit)
    local state=states[unit]
    if state and state.channel then return state.native end
end

SlashCmdList.PALADINTANKKIT("settings")
press(kit.settingsTabs.frames)
check(kit.db.unitFramePlayerCast and kit.db.unitFrameTargetCast and kit.db.unitFrameTargetTargetCast,
    "All three cast preferences are on by default")
check(not kit.unitFrames.player and not kit.unitFrames.target and not kit.unitFrames.targettarget
    and playerCast:IsVisible() and stockCast:IsVisible() and playerCast.statusBarTexture=="native-standard",
    "Default cast options preserve Blizzard displays when no TankKit solo cards are enabled")
toggle("unitFrameTargetTargetCast")
toggle("unitFrameTargetCast")
toggle("unitFrameTargetCast")
check(not kit.unitFrames.target and stockCast:IsVisible(),"Enabling an attached bar alone preserves Blizzard's cast display")
toggle("unitFrameTarget")
toggle("unitFrameTargetTarget")
local target,tot=kit.unitFrames.target,kit.unitFrames.targettarget
target:Show();tot:Show()
local bar=target.castBar
check(bar and bar:GetParent()==target and not bar:IsShown() and not bar.mouse
    and not bar.protected and ClickCastFrames[target] and not ClickCastFrames[bar],
    "The installed Target card owns a click-transparent cast bar without registering it with Clique")
check(not tot.castBar and not stockCast:IsVisible() and playerCast:IsVisible(),
    "Target and target-of-target bars are independently opt-in and never change Blizzard's player cast bar")
toggle("unitFrameTargetTargetCast")
local second=tot.castBar
check(second and second:GetParent()==tot and not second.mouse and ClickCastFrames[tot] and not ClickCastFrames[second],
    "Target of target receives its own non-interactive attached bar")

toggle("unitFramePlayer")
local player=kit.unitFrames.player
check(player and not player.castBar and ClickCastFrames[player] and playerCast:GetParent()==UIParent
    and playerCast:IsVisible() and not ClickCastFrames[playerCast] and playerCast.point==playerCastPoint
    and playerCast.value==.37 and playerCast.statusBarTexture~="native-standard",
    "TankKit styles the existing Player cast bar without adding a duplicate or moving it")
toggle("unitFramePlayerCast")
check(not playerCast:IsVisible() and playerCast.point==playerCastPoint,
    "Player cast opt-out suppresses the native bar while the Player replacement is active")
COMBAT=true
toggle("unitFramePlayerCast")
check(not playerCast:IsVisible(),"Player cast restoration waits for combat to end")
COMBAT=false
event("PLAYER_REGEN_ENABLED")
check(playerCast:IsVisible() and playerCast:GetParent()==UIParent and playerCast.point==playerCastPoint,
    "Restoring the Player cast keeps the original parent and exact placement")

local castTimer,channelTimer={},{}
states.target={name="Fireball",channel=false,start=NOW*1000,finish=NOW*1000+2800,native=castTimer}
states.targettarget={name="Drain Life",channel=true,start=NOW*1000,finish=NOW*1000+5000,native=channelTimer}
castEvent(bar,"UNIT_SPELLCAST_START","target")
castEvent(second,"UNIT_SPELLCAST_CHANNEL_START","targettarget")
check(bar:IsShown() and bar.text.text=="Fireball" and bar.timerDuration==castTimer and bar.timerDirection==0,
    "A Target cast uses the native elapsed timer and original spell label")
check(second:IsShown() and second.text.text=="Drain Life" and second.timerDuration==channelTimer and second.timerDirection==1,
    "A Target-of-target channel uses the native remaining timer in the opposite direction")

local reassigned={}
states.targettarget={name="Renewed Channel",channel=true,start=NOW*1000,finish=NOW*1000+3500,native=reassigned}
UNITS.targettarget.guid="Creature-0-1-2-3-1002-1"
NOW=NOW+.2
kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.2)
check(second.timerDuration==reassigned and second.text.text=="Renewed Channel" and bar.timerDuration==castTimer,
    "Changing target of target refreshes its own cast even without a Target-change event")

COMBAT=true
local function nativeText(label,value) label.text=value end
bar.text.SetText=nativeText
second.text.SetText=nativeText
states.target={name=SECRET,channel=false,start=SECRET,finish=SECRET,native=SECRET}
states.targettarget={name=SECRET,channel=true,start=SECRET,finish=SECRET,native=SECRET}
castEvent(bar,"UNIT_SPELLCAST_START","target")
castEvent(second,"UNIT_SPELLCAST_CHANNEL_START","targettarget")
check(bar:IsShown() and second:IsShown() and issecretvalue(bar.timerDuration)
    and issecretvalue(second.timerDuration) and issecretvalue(bar.text.text) and issecretvalue(second.text.text),
    "Restricted cast and channel durations and names pass through native controls during combat")
check(bar.timerDirection==0 and second.timerDirection==1,
    "Combat restrictions preserve each native timer's direction")
states.target,states.targettarget=nil,nil
castEvent(bar,"UNIT_SPELLCAST_INTERRUPTED","target")
castEvent(second,"UNIT_SPELLCAST_CHANNEL_STOP","targettarget")
check(not bar:IsShown() and not second:IsShown(),"Interrupted casts and completed channels remove their bars immediately")
COMBAT=false
event("PLAYER_REGEN_ENABLED")

states.target={name="Legacy Fireball",channel=false,start=NOW*1000-250,finish=NOW*1000+1250}
castEvent(bar,"UNIT_SPELLCAST_START","target")
check(bar:IsShown() and bar.text.text=="Legacy Fireball" and near(bar.startAt,NOW-.25) and near(bar.endAt,NOW+1.25),
    "Readable time endpoints remain a fallback when the native duration is absent")
castEvent(bar,"UNIT_SPELLCAST_STOP","target","cast-id",133)
check(not bar:IsShown(),"A terminal event hides the cast even while the native query still reports it")
event("PLAYER_TARGET_CHANGED")
check(bar:IsShown(),"Changing target can immediately show its current cast after a stop")

local function y(frame) return frame.point[5]*frame:GetScale() end
local function top(frame)
    return y(frame)+frame:GetHeight()*frame:GetScale()/2
end
local function castBottom(frame)
    local point,parent,anchor,_,gap=frame.castBar:GetPoint(1)
    check(point=="TOPLEFT" and parent==frame and anchor=="BOTTOMLEFT" and gap<0,
        "The cast bar anchors below its own unit and keeps a visible gap")
    return y(frame)+(-frame:GetHeight()/2+gap-frame.castBar:GetHeight())*frame:GetScale()
end
toggle("unitFrameParty")
local party=kit.unitFrames.party1
for _,width in ipairs({1920,800}) do
    UIParent:SetSize(width,1080)
    kit:PositionUnitFrames()
    check(castBottom(target)>top(tot) and castBottom(tot)>top(party),
        "Docked cast bars clear target of target and party cards at width "..width)
end
UIParent:SetSize(1920,1080)
kit.db.unitFramePositions.target={x=220,y=170,scale=.9}
kit:PositionUnitFrames()
check(near(y(target),170) and bar:GetParent()==target and bar:IsShown(),
    "Detaching Target keeps its visible cast bar attached")
kit:ResetUnitFramePositions()
check(target.docked and bar:GetParent()==target and not near(y(target),170),
    "Docking Target moves the same cast bar with its card")

press(kit.soloFramePreviewButton)
check(kit.settings:IsShown() and kit.unitFramePreviewLayout=="solo"
    and kit.unitFrameSamples.target.castBar:IsShown() and kit.unitFrameSamples.targettarget.castBar:IsShown(),
    "Solo preview shows both opted-in sample cast bars without closing Settings")
check(not kit.playerCastBarPreview or not kit.playerCastBarPreview:IsShown(),
    "A running native Player cast does not display a duplicate preview bar")
playerCast:Hide()
kit:RefreshPlayerCastBarPreview()
local playerSample=kit.playerCastBarPreview
local _,previewRelative=playerSample:GetPoint(1)
check(playerSample:IsShown() and previewRelative==playerCast and not playerSample.mouse
    and not ClickCastFrames[playerSample] and not kit.unitFrameSamples.player.castBar,
    "The inert Player cast sample uses the native bar location without attaching a duplicate to the Player card")
local previewStart=queries
NOW=NOW+.2
kit.unitFrameEvents.scripts.OnUpdate(kit.unitFrameEvents,.2)
check(queries==previewStart and not ClickCastFrames[kit.unitFrameSamples.target.castBar],
    "Preview animation performs no new live cast queries and adds no Clique entries")
toggle("unitFrameTargetTargetCast")
check(kit.unitFrameSamples.target.castBar:IsShown() and not kit.unitFrameSamples.targettarget.castBar:IsShown(),
    "Switching off target-of-target hides only its sample bar while preview stays open")
COMBAT=true
event("PLAYER_REGEN_DISABLED")
check(not kit.unitFramePreview and not kit.unitFrameSamples.target.castBar:IsVisible() and not playerSample:IsShown()
    and kit.settings:IsShown(),
    "Entering combat closes the sample cast displays without dismissing Settings")
COMBAT=false
event("PLAYER_REGEN_ENABLED")
toggle("unitFrameTarget")
check(stockCast:IsVisible() and not playerCast:IsShown() and ClickCastFrames[target],
    "Disabling the replacement restores Blizzard's Target cast while retaining stable card registration")
playerCast:Show()
toggle("unitFramePlayerCast")
toggle("unitFramePlayer")
check(playerCast:IsVisible() and playerCast:GetParent()==UIParent and playerCast.point==playerCastPoint
    and playerCast.statusBarTexture=="native-standard" and playerCast.value==.37,
    "Disabling the Player replacement restores the original native bar even with the cast preference off")
print("PASS: "..total.." Player, Target and Target-of-target cast checks.")
