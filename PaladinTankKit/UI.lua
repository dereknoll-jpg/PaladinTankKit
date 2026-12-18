local _, PTK = ...
local skin = PTK.skin
local timerViews = {}
for _,key in ipairs(PTK.timerKeys) do
    timerViews[key]={option="track"..key:sub(1,1):upper()..key:sub(2)}
end
local gold = skin.brass

local function text(parent, size, r, g, b)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
    label:SetTextColor(r or skin.ivory[1], g or skin.ivory[2], b or skin.ivory[3])
    return label
end

local function tooltip(frame, title, body)
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(type(title) == "function" and title() or title, gold[1], gold[2], gold[3])
        local detail=type(body)=="function" and body() or body
        if frame.timerOption then detail=detail.."\nMiddle-click: hide. /ptk restore: restore all." end
        GameTooltip:AddLine(detail, skin.ivory[1], skin.ivory[2], skin.ivory[3], true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function tile(parent, texture, size)
    local frame = CreateFrame("Button", nil, parent)
    frame:SetSize(size, size)
    frame:SetScale(1)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
    frame.bg:SetAllPoints(); frame.bg:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\IconFace")
    frame.bg:SetVertexColor(skin.shell[1], skin.shell[2], skin.shell[3], 0.96)
    frame.icon = frame:CreateTexture(nil, "ARTWORK", nil, 0)
    frame.icon:SetPoint("TOPLEFT", 1, -1); frame.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    frame.icon:SetTexture(texture); frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- Match the tile profile while preserving the game's spell illustrations.
    if frame.CreateMaskTexture and frame.icon.AddMaskTexture then
        frame.iconMask = frame:CreateMaskTexture()
        frame.iconMask:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\IconFace", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        frame.iconMask:SetAllPoints(frame.icon); frame.icon:AddMaskTexture(frame.iconMask)
    end
    frame.count = frame:CreateFontString(nil, "OVERLAY", nil)
    frame.count:SetFont("Fonts\\ARIALN.TTF", 10, "OUTLINE")
    frame.count:SetShadowColor(0, 0, 0, 0.95); frame.count:SetShadowOffset(0, -1)
    frame.count:SetTextColor(unpack(skin.ivory))
    frame.count:SetPoint("TOP", frame, "BOTTOM", 0, -2)
    return frame
end

function PTK:AttachTimerHiding(frame,option)
    frame.timerOption=option
    frame:RegisterForClicks("MiddleButtonUp")
    frame:SetScript("OnClick",function(_,button)
        if button~="MiddleButton" then return end
        self.db[option]=false
        if frame.motion then frame.motion.alpha=0 end
        frame:Hide()
        if frame.pin then frame.pin:Hide() end
        self:SyncSettings();self:Render()
        self:Print("Item hidden. Restore in /ptk > Ability timers or Protection; /ptk restore enables all.")
    end)
end

function PTK:RestoreTimers()
    for _,key in ipairs(self.timerKeys) do self.db["track"..key:sub(1,1):upper()..key:sub(2)]=true end
    self.db.showForbearance=true
    for _,option in ipairs(self.protectionOptions) do self.db[option]=true end
    self:SyncSettings();self:Render()
    self:Print("All timers and protection reminders restored. Inactive effects remain hidden.")
end

function PTK:LayoutFrameCenter(frame)
    local ok,x,y=pcall(frame.GetCenter,frame)
    local parentOK,px,py=pcall(UIParent.GetCenter,UIParent)
    local scale=self:Call(frame.GetEffectiveScale,frame)
    local parentScale=self:Call(UIParent.GetEffectiveScale,UIParent)
    if not ok or not parentOK or not self:Number(x) or not self:Number(y) or not self:Number(px) or not self:Number(py)
        or not self:Number(scale) or scale<=0 or not self:Number(parentScale) or parentScale<=0 then return end
    local ratio=scale/parentScale
    return x*ratio-px,y*ratio-py,ratio
end

local function snapCoordinate(value, minimum, maximum)
    local step=8
    local point=math.floor(math.abs(value)/step+.5)*step
    point=value<0 and -point or point
    if minimum and maximum then
        local low,high=math.ceil(minimum/step)*step,math.floor(maximum/step)*step
        if low<=high then return math.max(low,math.min(high,point)) end
        return math.max(minimum,math.min(maximum,value))
    end
    return point
end

function PTK:SnapLayoutPoint(x,y,minX,maxX,minY,maxY)
    if not self.db.snapToGrid then return x,y end
    return snapCoordinate(x,minX,maxX),snapCoordinate(y,minY,maxY)
end

function PTK:SaveHUDPosition()
    if InCombatLockdown() then return false end
    local x,y=self:LayoutFrameCenter(self.frame)
    if not x then return false end
    if self.draggingHUD then x,y=self:SnapLayoutPoint(x,y) end
    local origin=self.hudDragOrigin
    if origin then self:ShiftHUDLinkedUnitPositions(x-origin.x,y-origin.y) end
    self.db.position={x=x,y=y,space="UIParent"}
    return true
end

function PTK:FinishHUDDrag(discard)
    if not self.draggingHUD then return false end
    if discard then self.discardHUDDrag=true end
    if InCombatLockdown() then self.pendingDragStop=true;return false end
    self.frame:StopMovingOrSizing()
    local saved=not self.discardHUDDrag and self:SaveHUDPosition()
    self.draggingHUD,self.pendingDragStop,self.discardHUDDrag=nil,nil,nil
    self.hudDragOrigin=nil
    return saved
end

function PTK:Position()
    if InCombatLockdown() then self.pendingPosition=true; return end
    self.pendingPosition=nil
    self:FinishHUDDrag()
    local f, p = self.frame, self.db.position
    f:SetScale(self.db.scale)
    local ratio=1
    if type(p)=="table" and p.space=="UIParent" then
        local scale=self:Call(f.GetEffectiveScale,f)
        local parentScale=self:Call(UIParent.GetEffectiveScale,UIParent)
        if not self:Number(scale) or scale<=0 or not self:Number(parentScale) or parentScale<=0 then return end
        ratio=parentScale/scale
    end
    f:ClearAllPoints()
    if type(p) == "table" and self:Number(p.x) and self:Number(p.y) then
        -- Unversioned positions retain their existing appearance. New drags use
        -- UIParent offsets converted back to the HUD's own anchor coordinates.
        f:SetPoint("CENTER", UIParent, "CENTER", p.x*ratio, p.y*ratio)
    else f:SetPoint("CENTER", UIParent, "CENTER", 0, -155) end
    self:PositionUnitFrames(true)
end

function PTK:CreateUI()
    local f = CreateFrame("Frame", "PaladinTankKitFrame", UIParent)
    self.frame = f
    f:SetSize(self.layout.width, self.layout.height); f:SetClampedToScreen(true); f:SetMovable(true)
    f:SetFrameStrata("MEDIUM"); f:EnableMouse(false)
    local anchor = CreateFrame("Button", nil, f)
    self.anchor = anchor
    anchor:SetAllPoints(); anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function()
        if self.db.locked or InCombatLockdown() then return end
        local x,y=self:LayoutFrameCenter(f)
        self.hudDragOrigin=x and {x=x,y=y} or nil
        self.draggingHUD=true
        f:StartMoving()
    end)
    anchor:SetScript("OnDragStop", function()
        if self:FinishHUDDrag() then self:Position() end
    end)
    anchor:SetScript("OnClick", function(_, button) if button == "RightButton" then self:ToggleSettings() end end)
    anchor:RegisterForClicks("RightButtonUp")
    anchor:SetFrameLevel(f:GetFrameLevel() + 1)
    self.anchorLabel = text(anchor, 10, gold[1], gold[2], gold[3])
    self.anchorLabel:SetPoint("TOP", 0, 26); self.anchorLabel:SetText("PALADIN TANKKIT  /  DRAG TO MOVE")
    self.anchorBG = anchor:CreateTexture(nil, "BACKGROUND")
    self.anchorBG:SetAllPoints(); self.anchorBG:SetColorTexture(skin.panel[1],skin.panel[2],skin.panel[3],0.82)
    anchor:EnableMouse(not self.db.locked)
    self.anchorLabel:SetShown(not self.db.locked)
    self.anchorBG:SetShown(not self.db.locked)
    -- Fixed secure actions are set once out of combat, never from advice or target events.
    local skull = CreateFrame("Button", "PaladinTankKitSkull", f, "SecureActionButtonTemplate")
    self.skull = skull
    skull:SetSize(20, 20); skull:SetPoint("TOPLEFT", 0, -7)
    skull:SetFrameLevel(f:GetFrameLevel() + 3)
    skull.icon = skull:CreateTexture(nil, "ARTWORK"); skull.icon:SetAllPoints()
    skull.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
    local function secureMarker(button,marker)
        button:RegisterForClicks("AnyDown","AnyUp")
        button:SetAttribute("useOnKeyDown",false)
        button:SetAttribute("unit","target")
        button:SetAttribute("*type1","raidtarget")
        button:SetAttribute("*marker1",marker)
        button:SetAttribute("*action1","set")
        button:SetAttribute("ctrl-action1","clear")
        -- A separate virtual button keeps modified key chords (e.g. Shift-S)
        -- from inheriting the mouse-only Shift-X / Ctrl-clear gestures.
        button:SetAttribute("*type-Mark","raidtarget")
        button:SetAttribute("*marker-Mark",marker)
        button:SetAttribute("*action-Mark","set")
        button:SetScript("PostClick",function(_,mouseButton,down)
            if mouseButton=="RightButton" and not down then self:ToggleSettings() end
        end)
    end
    secureMarker(skull,8)
    skull:SetAttribute("shift-marker1",7)
    local cross=CreateFrame("Button","PaladinTankKitCross",f,"SecureActionButtonTemplate")
    self.cross=cross
    cross:SetSize(15,15);cross:SetPoint("TOPLEFT",23,-10)
    cross:SetFrameLevel(f:GetFrameLevel()+3)
    cross.icon=cross:CreateTexture(nil,"ARTWORK");cross.icon:SetAllPoints()
    cross.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_7")
    secureMarker(cross,7)
    tooltip(skull,"Paladin TankKit",function()
        local status=self:MarkingStatus()
        return status.."\nClick: Skull. Shift-click: X. Ctrl-click: clear.\nRight-click: open TankKit."..(self.secureMarkBlocked and "\nUse WoW's Raid Targeting keys." or "")
    end)
    tooltip(cross,"Cross / X","Click: mark your target. Ctrl-click: clear.\nRight-click: open TankKit.")
    self.markStatus = text(f, 8, gold[1], gold[2], gold[3])
    self.markStatus:SetPoint("TOPLEFT", -1, -32)
    self:CreateMarkEffects()
    local line = f:CreateTexture(nil, "BACKGROUND")
    line:SetPoint("CENTER", f, "TOPLEFT", self.layout.start+self.layout.length/2, self.layout.y)
    line:SetSize(self.layout.length, 2)
    line:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\Rail")
    line:SetVertexColor(gold[1], gold[2], gold[3], 0.42)
    for _, key in ipairs(self.timerKeys) do
        local icon = tile(f, self.spells[key].icon, 20)
        icon:SetFrameLevel(f:GetFrameLevel() + 2)
        local defensiveTip = key == "holy" and "Time remaining on Holy Shield."
            or (key == "bulwark" and "Time until Bulwark is ready.")
        tooltip(icon, key == "seal" and function() return self.activeSeal and self.activeSeal.name or "Last cast Seal" end or self.spells[key].name, key=="bulwark" and function()
            return defensiveTip..(self.db.forbearanceAware and self:ForbearanceActive() and "\nUnavailable during Forbearance." or "")
        end or defensiveTip or (key == "ground"
            and "Consecration duration, then remaining cooldown."
            or (key == "justice" and "Time until Hammer of Justice is ready."
            or "Time remaining on your active Seal.")))
        self[key .. "Tile"] = icon
        self:AttachTimerEffects(icon)
        self:AttachTimerHiding(icon,"track"..key:sub(1,1):upper()..key:sub(2))
    end
    self.nowLabel = text(f, 9, unpack(skin.muted))
    -- Keep the axis labels above the icons and countdowns at both endpoints.
    self.nowLabel:SetPoint("BOTTOM", f, "TOPLEFT", self.layout.start, self.layout.y+13)
    self.nowLabel:SetText("0")
    self.horizonLabel = text(f, 9, unpack(skin.muted))
    self.horizonLabel:SetPoint("BOTTOM", f, "TOPLEFT", self.layout.start+self.layout.length, self.layout.y+13)
    self.warning = text(f, 10, unpack(skin.amber))
    self.warning:SetPoint("BOTTOM", f, "TOP", 0, 4); self.warning:SetWidth(620)
    self.warning:SetWordWrap(false); self.warning:SetMaxLines(1)
    self.warningGlow=f:CreateTexture(nil,"BACKGROUND")
    self.warningGlow:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\Halo")
    self.warningGlow:SetBlendMode("ADD");self.warningGlow:SetVertexColor(1,.28,.05)
    self.warningGlow:SetSize(360,32);self.warningGlow:SetPoint("CENTER",self.warning,"CENTER");self.warningGlow:SetAlpha(0)
    self.forbearanceTile = tile(f, self.spells.forbearance.icon, 17)
    self.forbearanceTile:SetPoint("TOPLEFT", 35, -8)
    tooltip(self.forbearanceTile, self.spells.forbearance.name,
        "Some defensive abilities are unavailable while active.")
    self:AttachTimerHiding(self.forbearanceTile,"showForbearance")
    self:CreateProtectionUI(tile,tooltip,text)
    self:CreateRescue()
    self:Position()
    self:CreateNotesUI()
end

function PTK:RenderLane(key, aura, now, state)
    if state=="ready" then
        local locked=key=="bulwark" and self.db.forbearanceAware and self:ForbearanceActive(now)
        self:PresentTimer(key,"ready",nil,now,locked and "Locked" or "Ready");return
    end
    if state=="hidden" or not aura or not aura.active or not aura.expires or aura.expires<=now then
        self:PresentTimer(key,"hidden",nil,now,"");return
    end
    self:PresentTimer(key,state=="cooldown" and "cooldown" or "active",aura,now,
        self:FormatTime(aura.expires-now,aura.estimated))
end
PTK.previewScenes={"Boss pull","Crowded timers","Expiring effects","DI unavailable"}
function PTK:PreviewSample()
    if not self.preview then return end
    local index=self.previewScene or 1
    local at=self.previewStart or 0
    local cached=self.previewSample
    if cached and cached.index==index and cached.at==at then return cached end
    local function aura(seconds) return {active=true,expires=at+seconds,duration=seconds} end
    local sample={index=index,at=at,protection={},rescue={ready=true,reason="Ready"}}
    if index==1 then
        sample.seal=aura(24);sample.ground=aura(8);sample.holy=aura(10)
        sample.protection.iron=aura(6);sample.protection.absorb=aura(8)
        sample.protection.absorb.amount=1000;sample.protection.absorb.capacity=1000
        sample.note=self.dungeons[36].byName["edwin vancleef"]
    elseif index==2 then
        sample.seal=aura(8);sample.ground=aura(7);sample.holy=aura(9)
        sample.justice=aura(8);sample.bulwark=aura(8);sample.fb=aura(20)
        sample.protection.block=aura(6);sample.protection.absorb=aura(5)
        sample.protection.absorb.amount=500;sample.protection.absorb.capacity=1000
    elseif index==3 then
        sample.seal=aura(2);sample.ground=aura(1);sample.holy=aura(2)
        sample.protection.iron=aura(1);sample.protection.block=aura(2);sample.protection.absorb=aura(1)
        sample.protection.absorb.amount=100;sample.protection.absorb.capacity=1000
    else
        sample.rescue={ready=false,reason="No eligible living group member"}
    end
    self.previewSample=sample
    return sample
end

function PTK:Render(periodic, renderAt)
    if not self.frame then return end
    local enabled = not not (self.isPaladin and self.db.enabled)
    if not InCombatLockdown() and self.frame:IsShown()~=enabled then self.frame:SetShown(enabled) end
    if not enabled then self.buffAlertEpisodes=nil;self.hudBossNoteAt=nil;return end
    renderAt=renderAt or GetTime()
    local now = renderAt
    local sample=self:PreviewSample()
    -- Real spells must never inherit fading sample tiles or their deadlines.
    self.restoringLiveHUD=self.hudWasPreview and not sample
    if self.restoringLiveHUD then
        for _,key in ipairs(self.timerKeys)do
            local motion=self[key.."Tile"].motion
            motion.state="hidden";motion.alpha=0;motion.expiration=nil;motion.refreshAt=nil;motion.x=nil
        end
        for _,tile in pairs(self.statusTiles)do
            tile.motion.state="hidden";tile.motion.alpha=0;tile.motion.expiration=nil;tile.absorbFraction=nil
        end
    end
    self.hudWasPreview=sample~=nil
    local seal,ground,fb,justice,justiceState,holy,bulwark,bulwarkState,groundCooldown,groundState,warning
    if sample then
        now=sample.at
        seal,ground,fb,holy=sample.seal,sample.ground,sample.fb,sample.holy
        justice,bulwark=sample.justice,sample.bulwark
        justiceState=justice and "cooldown";bulwarkState=bulwark and "cooldown"
        warning="PREVIEW  /  "..self.previewScenes[sample.index]
    else
        if not self.lastCooldownRefresh or now-self.lastCooldownRefresh >= 0.1 then
            self:RefreshUsedCooldowns(now)
        end
        seal = self.auras and self.auras.seal
        ground, fb = self.ground, self.auras and self.auras.forbearance
        justice, justiceState = self:UsedTimerView("justice",now)
        holy = self.auras and self.auras.holy
        bulwark, bulwarkState = self:UsedTimerView("bulwark",now)
        groundCooldown, groundState = self:UsedTimerView("ground",now)
        warning = self:Warnings()
        local markingIssue = not self.assistedMarking and (self:MarkPermissionIssue() or self.markingBlocked or (self.marking and self.marking.paused))
        if not self.assistedMarking and self.markingBlocked then markingIssue="WoW blocked addon marking; use native target-marker bindings." end
        if markingIssue then warning = warning ~= "" and (warning .. " / " .. markingIssue) or markingIssue end
        if ground and ground.expires <= now then ground = nil; self.ground = nil end
    end
    local suppressed = UnitIsDeadOrGhost("player") or IsMounted()
    if suppressed and not self.preview then seal, ground, fb, warning, justice = nil, nil, nil, "", nil end
    -- Game events and direct actions paint immediately. The animation driver
    -- can reuse the identity lookup between the encounter's regular polls.
    if not periodic or self.hudBossNoteScene~=sample or not self.hudBossNoteAt
        or renderAt-self.hudBossNoteAt>=.2 then
        self.hudBossNote=self:CurrentBossNote()
        self.hudBossNoteAt,self.hudBossNoteScene=renderAt,sample
    end
    local bossNote=self.db.bossNotes and self.hudBossNote or nil
    local active = self.preview or not self.db.locked or InCombatLockdown() or bossNote
        or (seal and seal.active) or ground or justice or (holy and holy.active) or bulwark or warning ~= "" or (fb and fb.active)
        or (self.protection and next(self.protection)~=nil) or self.personalCleanse~=nil
    if sample then self.frame:SetAlpha(1)
    else self:HUDOpacity(active and 1 or (self.db.idleFade and 0.25 or 1), now) end
    if self.db.locked and self:FinishHUDDrag() then self:Position() end
    local unlocked=not self.db.locked
    if self.hudUnlocked~=unlocked then
        self.hudUnlocked=unlocked
        self.anchor:EnableMouse(unlocked)
        self.anchorLabel:SetShown(unlocked)
        self.anchorBG:SetShown(unlocked)
    end
    if self.hudHorizon~=self.db.horizon then
        self.hudHorizon=self.db.horizon
        self.horizonLabel:SetText(self.hudHorizon.."s")
    end
    if suppressed and not self.preview then
        for _, key in ipairs(self.timerKeys) do self[key.."Tile"]:Hide(); self[key.."Tile"].pin:Hide() end
    else
        if not ground then ground = groundCooldown end
        local sealState = seal and seal.active and "active" or (seal and seal.uncertain and self.used.seal and "unknown" or "hidden")
        local actualGroundState = ground and (ground.cooldown and "cooldown" or "active") or groundState or "hidden"
        local holyState = holy and holy.active and "active" or (holy and holy.uncertain and self.used.holy and "unknown" or "hidden")
        local views=timerViews
        views.seal.aura,views.seal.state=seal,sealState
        views.ground.aura,views.ground.state=ground,actualGroundState
        views.justice.aura,views.justice.state=justice,justiceState or "hidden"
        views.holy.aura,views.holy.state=holy,holyState
        views.bulwark.aura,views.bulwark.state=bulwark,bulwarkState or "hidden"
        for _,key in ipairs(self.timerKeys) do
            local view=views[key]
            if not self.db[view.option] or view.state=="unknown"
                or (view.state~="ready" and view.aura and (not view.aura.expires or view.aura.expires<=now)) then
                view.aura,view.state=nil,"hidden"
            end
        end
        self:BuildTimerLayout(views,now)
        for _,key in ipairs(self.timerKeys) do
            local view=views[key]
            self:RenderLane(key,view.aura,now,view.state)
        end
    end
    self.warning:SetText(warning)
    if sample then
        self.warning:SetAlpha(1);self.warning:SetTextColor(unpack(skin.brass))
        self.warning:SetFont(STANDARD_TEXT_FONT,10,"OUTLINE");self.warningUrgent=nil
        self.warningGlow:SetAlpha(0)
    else self:RenderTankBuffAlerts(now) end
    self:RenderProtection(now,fb,suppressed and not self.preview)
    local markingStatus=sample and "ASSIST" or self:MarkingStatus()
    self.markStatus:SetText(markingStatus)
    self:RenderNotes(bossNote,true)
    if sample then self.markGlow:SetAlpha(0);self.markGhost:SetAlpha(0)
    else self:TickMarkEffects(now) end
    self:RenderRescue(now,sample)
    self.restoringLiveHUD=nil
end

function PTK:SetScale(value)
    self.db.scale = math.max(0.75, math.min(1.5, value))
    self:Position(); self:SyncSettings()
end

function PTK:TogglePreview()
    if InCombatLockdown() then self:Print("Preview is available out of combat."); return end
    if not self.db.enabled then self:Print("Turn on Tank mode to preview the layout."); return end
    self.preview = not self.preview; self.previewStart = GetTime()
    self.previewSample=nil
    self:SyncSettings(); self:Render()
end
