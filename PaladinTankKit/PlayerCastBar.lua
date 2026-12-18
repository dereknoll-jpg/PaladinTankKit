local _, P = ...
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"
local ink={17/255,24/255,33/255,1}
local ivory={245/255,236/255,217/255,1}
local fillColors = {
    standard = {177/255,138/255,85/255},
    channel = {110/255,145/255,175/255},
}
fillColors.applyingcrafting=fillColors.standard
fillColors.applyingtalents=fillColors.standard
local unitCastOptions={target="unitFrameTargetCast",targettarget="unitFrameTargetTargetCast"}
local barHeight,barGap,pollInterval=14,4,.15
local castEvents={
    UNIT_SPELLCAST_START=false, UNIT_SPELLCAST_DELAYED=false,
    UNIT_SPELLCAST_CHANNEL_START=false, UNIT_SPELLCAST_CHANNEL_UPDATE=false,
    UNIT_SPELLCAST_EMPOWER_START=false, UNIT_SPELLCAST_EMPOWER_UPDATE=false,
    UNIT_SPELLCAST_STOP=4, UNIT_SPELLCAST_FAILED=4, UNIT_SPELLCAST_FAILED_QUIET=4,
    UNIT_SPELLCAST_INTERRUPTED=5, UNIT_SPELLCAST_CHANNEL_STOP=5, UNIT_SPELLCAST_EMPOWER_STOP=6,
    UNIT_FLAGS=false, UNIT_CONNECTION=false,
}

local function createTrack(bar)
    local track=bar:CreateTexture(nil,"BACKGROUND",nil,2)
    track:SetAllPoints(bar)
    track:SetColorTexture(unpack(ink))
    return track
end

local function applyFill(bar, color)
    bar:SetStatusBarTexture(media.."UnitFrameFill")
    bar:SetStatusBarColor(unpack(color))
end

function P:RefreshPlayerCastBarStyle()
    self:RefreshPlayerCastBarPreview()
    local bar=PlayerCastingBarFrame
    if not bar or type(bar.UpdateBarFillTexture)~="function" then return end
    local player=self.unitFrames and self.unitFrames.player
    local replacement=self.db.unitFramePlayer and player and player.liveConfigured
    local enabled=not not (self.db.enabled and ((replacement and self.db.unitFramePlayerCast~=false)
        or (not replacement and self.db.castBarStyle)))
    local style=self.playerCastBarStyle
    if not style and not enabled then return end
    if not style then
        style={track=createTrack(bar),regionAlpha={}}
        self.playerCastBarStyle=style
        hooksecurefunc(bar,"UpdateBarFillTexture",function(_, isFull)
            style.isFull=isFull
            if not style.enabled or not self:Readable(bar.barType) then return end
            local color=fillColors[bar.barType or "standard"]
            if not color then return end
            applyFill(bar,color)
        end)
    end
    if style.enabled==enabled then return end
    style.enabled=enabled
    style.track:SetShown(enabled)
    for _,key in ipairs({"Background","Border","BarBorder","TextBorder"}) do
        local region=bar[key]
        if region then
            if enabled then
                local alpha=self:Call(region.GetAlpha,region)
                if self:Number(alpha) then
                    style.regionAlpha[key]=alpha
                    region:SetAlpha(key=="TextBorder" and alpha*.44 or 0)
                end
            elseif style.regionAlpha[key] then
                region:SetAlpha(style.regionAlpha[key])
            end
        end
    end
    bar:UpdateBarFillTexture(style.isFull)
end

local function addReadout(bar,size)
    local text=bar:CreateFontString(nil,"OVERLAY")
    text:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE")
    text:SetTextColor(unpack(ivory))
    text:SetPoint("LEFT",bar,"LEFT",5,0)
    text:SetPoint("RIGHT",bar,"RIGHT",-5,0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
end

function P:RefreshPlayerCastBarPreview()
    local native=PlayerCastingBarFrame
    local bar=self.playerCastBarPreview
    local wanted=self.unitFramePreview and self.db.enabled and self.db.unitFramePlayer
        and self.db.unitFramePlayerCast~=false and native
    if wanted and not bar and not InCombatLockdown() then
        bar=CreateFrame("StatusBar",nil,UIParent)
        self.playerCastBarPreview=bar
        bar:SetPoint("TOPLEFT",native,"TOPLEFT")
        bar:SetPoint("BOTTOMRIGHT",native,"BOTTOMRIGHT")
        bar:EnableMouse(false)
        createTrack(bar)
        applyFill(bar,fillColors.standard)
        bar:SetMinMaxValues(0,1)
        bar:SetValue(.58)
        bar.text=addReadout(bar,10)
        bar.text:SetText("Sample cast")
        if native.HookScript then
            native:HookScript("OnShow",function() self:RefreshPlayerCastBarPreview() end)
            native:HookScript("OnHide",function() self:RefreshPlayerCastBarPreview() end)
        end
    end
    if bar then bar:SetShown(not not (wanted and not native:IsVisible())) end
end

local function wantsBar(self,spec)
    local option=unitCastOptions[spec.unit]
    return option and self.db.enabled and self.db[spec.option] and self.db[option]
end

function P:UnitFrameCastClearance(spec)
    return wantsBar(self,spec) and barHeight+barGap+2 or 0
end

local function hasName(self,name)
    return not self:Readable(name) or (type(name)=="string" and name~="")
end

local function castID(self,value)
    if self:Readable(value) and (type(value)=="string" or self:Number(value)) then return value end
end

local function setCastText(self,bar,name,display,channel)
    local text=display
    if not hasName(self,text) then text=name end
    -- FontString is a native display sink for an opaque spell name.
    if not pcall(bar.text.SetText,bar.text,text) then
        bar.text:SetText(channel and "Channeling" or "Casting")
    end
end

local function hideCast(bar)
    if not bar then return end
    if bar:IsShown() then
        bar:Hide()
        bar.text:SetText("")
    end
    bar.castBarID,bar.castGUID,bar.channel=nil,nil,nil
    bar.startAt,bar.endAt,bar.nativeTimer=nil,nil,nil
end

function P:ClearUnitFrameCastBar(frame)
    local bar=frame and frame.castBar
    if not bar then return end
    hideCast(bar)
    bar.stoppedID,bar.stoppedGUID=nil,nil
end

local function advanceValue(bar,now)
    if not bar.endAt then return end
    if now>=bar.endAt then
        hideCast(bar)
    elseif not bar.nativeTimer then
        local elapsed=bar.channel and bar.endAt-now or now-bar.startAt
        bar:SetValue(math.max(0,math.min(bar.endAt-bar.startAt,elapsed)))
    end
end

local function startNativeTimer(self,bar,api,unit,channel)
    if type(api)~="function" or type(bar.SetTimerDuration)~="function" then return false end
    local ok,duration=pcall(api,unit)
    if not ok or (self:Readable(duration) and duration==nil) then return false end
    local directions=Enum and Enum.StatusBarTimerDirection
    local direction=channel and (directions and directions.RemainingTime or 1)
        or (directions and directions.ElapsedTime or 0)
    -- The native widget reads the duration object. Lua never inspects it.
    local applied,result=pcall(bar.SetTimerDuration,bar,duration,0,direction)
    return applied and (not self:Readable(result) or result~=false)
end

function P:RefreshUnitFrameCastBar(frame, periodical)
    local bar=frame and frame.castBar
    if not bar or not bar.watching then return end
    local unit=frame.spec.unit
    if self.unitFramePreview or not wantsBar(self,frame.spec) or not frame.enabled or not frame:IsVisible()
        or self:Call(UnitExists,unit)==false or self:Call(UnitIsDeadOrGhost,unit)==true then
        self:ClearUnitFrameCastBar(frame)
        return
    end
    local now=GetTime()
    bar.nextScan=now+pollInterval
    local ok,name,display,_,startMs,endMs,_,guid,_,_,id=pcall(UnitCastingInfo,unit)
    local channel,empowered=false,false
    if not ok or not hasName(self,name) then
        local isEmpowered
        ok,name,display,_,startMs,endMs,_,_,_,isEmpowered,_,id=pcall(UnitChannelInfo,unit)
        guid=nil
        empowered=self:Readable(isEmpowered) and isEmpowered==true
        channel=not empowered
    end
    if not ok or not hasName(self,name) then self:ClearUnitFrameCastBar(frame);return end
    id,guid=castID(self,id),castID(self,guid)
    if (id~=nil and id==bar.stoppedID) or (guid~=nil and guid==bar.stoppedGUID) then
        hideCast(bar)
        return
    end
    local startAt,endAt
    if self:Number(startMs) and self:Number(endMs) and endMs>startMs then
        startAt,endAt=startMs/1000,endMs/1000
        if empowered then
            local hold=self:Call(GetUnitEmpowerHoldAtMaxTime,unit)
            if self:Number(hold) then endAt=endAt+hold/1000 end
        end
        if endAt<=now then hideCast(bar);return end
    end
    if periodical and startAt and bar:IsShown() and channel==bar.channel
        and startAt==bar.startAt and endAt==bar.endAt
        and ((id~=nil and id==bar.castBarID) or (guid and guid==bar.castGUID)) then return end
    local durationAPI
    if empowered then durationAPI=UnitEmpoweredChannelDuration
    elseif channel then durationAPI=UnitChannelDuration
    else durationAPI=UnitCastingDuration end
    bar.nativeTimer=startNativeTimer(self,bar,durationAPI,unit,channel)
    bar.startAt,bar.endAt,bar.castBarID,bar.castGUID,bar.channel=startAt,endAt,id,guid,channel
    if not bar.nativeTimer then
        bar:SetMinMaxValues(0,startAt and endAt-startAt or 1)
        if startAt then advanceValue(bar,now) else bar:SetValue(0) end
    end
    setCastText(self,bar,name,display,channel)
    bar:SetStatusBarColor(unpack(channel and fillColors.channel or fillColors.standard))
    bar:Show()
end

function P:RetargetUnitFrameCastBar(frame)
    self:ClearUnitFrameCastBar(frame)
    self:RefreshUnitFrameCastBar(frame)
end

local function createUnitCastBar(self,frame)
    local bar=CreateFrame("StatusBar",nil,frame)
    frame.castBar=bar
    bar.track=createTrack(bar)
    applyFill(bar,fillColors.standard)
    bar:SetPoint("TOPLEFT",frame,"BOTTOMLEFT",0,-barGap)
    bar:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",0,-barGap)
    bar:SetHeight(barHeight)
    bar:EnableMouse(false)
    bar.text=addReadout(bar,frame.spec.unit=="targettarget" and 8 or 9)
    bar:Hide()
    if frame.isSample then return bar end
    bar.scoped={}
    bar:SetScript("OnUpdate",function()
        if wantsBar(self,frame.spec) then advanceValue(bar,GetTime())
        else self:ClearUnitFrameCastBar(frame) end
    end)
    bar:SetScript("OnEvent",function(_,event,eventUnit,eventGUID,...)
        local unit=frame.spec.unit
        if not bar.scoped[event] and (not self:Readable(eventUnit)
            or (eventUnit~=unit and self:Call(UnitIsUnit,unit,eventUnit)~=true)) then return end
        local terminal=castEvents[event]
        if terminal then
            -- Terminal events have different extra payloads in Forever.
            local id,guid=castID(self,select(terminal-2,...)),castID(self,eventGUID)
            if id and id==bar.castBarID and (not guid or not bar.castGUID or guid==bar.castGUID) then bar.stoppedID=id
            elseif not id and guid and guid==bar.castGUID then bar.stoppedGUID=guid end
        end
        self:RefreshUnitFrameCastBar(frame)
    end)
    return bar
end

function P:ConfigureUnitFrameCastBar(frame)
    local wanted=not not wantsBar(self,frame.spec)
    local bar=frame.castBar
    if wanted and not bar and not InCombatLockdown() then bar=createUnitCastBar(self,frame) end
    if not bar then return end
    if frame.isSample then
        if wanted then
            local channel=frame.spec.unit=="targettarget"
            bar.channel=channel
            bar.text:SetText(channel and "Sample channel" or "Sample cast")
            bar:SetStatusBarColor(unpack(channel and fillColors.channel or fillColors.standard))
            bar:SetMinMaxValues(0,1)
            bar:SetValue(channel and .65 or .42)
            bar:Show()
        else hideCast(bar) end
        return
    end
    if bar.watching~=wanted then
        bar.watching=wanted
        bar.pollAll=false
        for event in pairs(castEvents) do
            if wanted then
                local ok,registered=pcall(bar.RegisterUnitEvent,bar,event,frame.spec.unit)
                local scoped=ok and registered~=false
                bar.scoped[event]=scoped
                if not scoped then
                    pcall(bar.RegisterEvent,bar,event)
                    bar.pollAll=true
                end
            else
                bar:UnregisterEvent(event)
                bar.scoped[event]=nil
            end
        end
    end
    if wanted then self:RefreshUnitFrameCastBar(frame)
    else self:ClearUnitFrameCastBar(frame) end
end

function P:PollUnitFrameCastBars(now)
    if self.unitFramePreview or not (self.db.unitFrameTargetCast or self.db.unitFrameTargetTargetCast) then return end
    for unit in pairs(unitCastOptions) do
        local frame=self.unitFrames[unit]
        local bar=frame and frame.castBar
        if bar and bar.watching and wantsBar(self,frame.spec) and frame:IsVisible() and now>=(bar.nextScan or 0)
            and (unit=="targettarget" or bar.pollAll or bar:IsShown()) then
            self:RefreshUnitFrameCastBar(frame,true)
        end
    end
end
