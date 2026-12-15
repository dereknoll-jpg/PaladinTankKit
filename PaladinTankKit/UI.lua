local _, PTK = ...
local gold = {0.94, 0.78, 0.47}

local function text(parent, size, r, g, b)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
    label:SetTextColor(r or 0.88, g or 0.88, b or 0.87)
    return label
end

local function tooltip(frame, title, body)
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(type(title) == "function" and title() or title, gold[1], gold[2], gold[3])
        local detail=type(body)=="function" and body() or body
        if frame.timerOption then detail=detail.."\nMiddle-click: hide. /ptk restore: restore all." end
        GameTooltip:AddLine(detail, 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function tile(parent, texture, size)
    local frame = CreateFrame("Button", nil, parent)
    frame:SetSize(size, size)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
    frame.bg:SetAllPoints(); frame.bg:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\IconFace")
    frame.bg:SetVertexColor(0.025, 0.025, 0.03, 0.96)
    frame.icon = frame:CreateTexture(nil, "ARTWORK", nil, 0)
    frame.icon:SetPoint("TOPLEFT", 1, -1); frame.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    frame.icon:SetTexture(texture); frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- Soft corners and fine numerals match the study without replacing spell art.
    if frame.CreateMaskTexture and frame.icon.AddMaskTexture then
        frame.iconMask = frame:CreateMaskTexture()
        frame.iconMask:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\IconFace", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        frame.iconMask:SetAllPoints(frame.icon); frame.icon:AddMaskTexture(frame.iconMask)
    end
    frame.count = frame:CreateFontString(nil, "OVERLAY", nil)
    frame.count:SetFont("Fonts\\ARIALN.TTF", 10, "OUTLINE")
    frame.count:SetShadowColor(0, 0, 0, 0.95); frame.count:SetShadowOffset(0, -1)
    frame.count:SetTextColor(0.88, 0.84, 0.75)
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

function PTK:SaveHUDPosition()
    if InCombatLockdown() then return false end
    local f=self.frame
    local ok,x,y=pcall(f.GetCenter,f)
    local parentOK,px,py=pcall(UIParent.GetCenter,UIParent)
    local scale=self:Call(f.GetEffectiveScale,f)
    local parentScale=self:Call(UIParent.GetEffectiveScale,UIParent)
    if not ok or not parentOK or not self:Number(x) or not self:Number(y) or not self:Number(px) or not self:Number(py)
        or not self:Number(scale) or scale<=0 or not self:Number(parentScale) or parentScale<=0 then return false end
    -- GetCenter is in each frame's own coordinates. Save one shared space so
    -- changing HUD scale cannot corrupt the offset restored after combat/reload.
    local ratio=scale/parentScale
    self.db.position={x=x*ratio-px,y=y*ratio-py,space="UIParent"}
    return true
end

function PTK:FinishHUDDrag(discard)
    if not self.draggingHUD then return false end
    if discard then self.discardHUDDrag=true end
    if InCombatLockdown() then self.pendingDragStop=true;return false end
    self.frame:StopMovingOrSizing()
    local saved=not self.discardHUDDrag and self:SaveHUDPosition()
    self.draggingHUD,self.pendingDragStop,self.discardHUDDrag=nil,nil,nil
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
        if not self.db.locked and not InCombatLockdown() then self.draggingHUD=true;f:StartMoving() end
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
    self.anchorBG:SetAllPoints(); self.anchorBG:SetColorTexture(0.06, 0.065, 0.075, 0.82)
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
    line:SetPoint("TOPLEFT", self.layout.start, self.layout.y); line:SetSize(self.layout.length, 1)
    line:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\Rail")
    line:SetVertexColor(gold[1], gold[2], gold[3], 0.25)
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
    self.nowLabel = text(f, 8, 0.48, 0.48, 0.48)
    -- Keep the axis labels above the icons and countdowns at both endpoints.
    self.nowLabel:SetPoint("BOTTOM", f, "TOPLEFT", self.layout.start, self.layout.y+13)
    self.nowLabel:SetText("0")
    self.horizonLabel = text(f, 8, 0.48, 0.48, 0.48)
    self.horizonLabel:SetPoint("BOTTOM", f, "TOPLEFT", self.layout.start+self.layout.length, self.layout.y+13)
    self.warning = text(f, 10, 1, 0.64, 0.40)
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

function PTK:Render()
    if not self.frame then return end
    local enabled = self.isPaladin and self.db.enabled
    if not InCombatLockdown() then self.frame:SetShown(enabled) end
    if not enabled then self.buffAlertEpisodes=nil;return end
    local now = GetTime()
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
            self:RefreshUsedCooldowns(now); self.lastCooldownRefresh = now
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
    local bossNote=self:CurrentBossNote()
    local active = self.preview or not self.db.locked or InCombatLockdown() or bossNote
        or (seal and seal.active) or ground or justice or (holy and holy.active) or bulwark or warning ~= "" or (fb and fb.active)
        or next(self.protection or {})~=nil or self.personalCleanse~=nil
    if sample then self.frame:SetAlpha(1)
    else self:HUDOpacity(active and 1 or (self.db.idleFade and 0.25 or 1), now) end
    if self.db.locked and self:FinishHUDDrag() then self:Position() end
    self.anchor:EnableMouse(not self.db.locked)
    self.anchorLabel:SetShown(not self.db.locked)
    self.anchorBG:SetShown(not self.db.locked)
    self.horizonLabel:SetText(self.db.horizon .. "s")
    if suppressed and not self.preview then
        for _, key in ipairs(self.timerKeys) do self[key.."Tile"]:Hide(); self[key.."Tile"].pin:Hide() end
    else
        if not ground then ground = groundCooldown end
        local sealState = seal and seal.active and "active" or (seal and seal.uncertain and self.used.seal and "unknown" or "hidden")
        local actualGroundState = ground and (ground.cooldown and "cooldown" or "active") or groundState or "hidden"
        local holyState = holy and holy.active and "active" or (holy and holy.uncertain and self.used.holy and "unknown" or "hidden")
        local views={seal={aura=seal,state=sealState}, ground={aura=ground,state=actualGroundState},
            justice={aura=justice,state=justiceState or "hidden"}, holy={aura=holy,state=holyState},
            bulwark={aura=bulwark,state=bulwarkState or "hidden"}}
        for _,key in ipairs(self.timerKeys) do
            local option="track"..key:sub(1,1):upper()..key:sub(2)
            local view=views[key]
            if not self.db[option] or view.state=="unknown"
                or (view.state~="ready" and view.aura and (not view.aura.expires or view.aura.expires<=now)) then
                views[key]={state="hidden"}
            end
        end
        self:BuildTimerLayout(views,now)
        for _,key in ipairs(self.timerKeys) do
            local view=views[key]
            self:RenderLane(key,view.aura,now,view.state=="active" and nil or view.state)
        end
    end
    self.warning:SetText(warning)
    if sample then
        self.warning:SetAlpha(1);self.warning:SetTextColor(1,.78,.45)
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
