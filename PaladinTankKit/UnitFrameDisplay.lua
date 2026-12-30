local _, P = ...
local skin = P.skin
local white = "Interface\\Buttons\\WHITE8X8"
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"
local neutral = {.43,.49,.59}
local healthTrack = {0x14/255,0x13/255,0x16/255}
-- Health fills match the approved palette. Separate class accents keep
-- death skulls readable on black.
local classPalette = {
    HUNTER  ={fill={0x89/255,0xAF/255,0x61/255},accent={0xA8/255,0xCA/255,0x73/255}},
    PALADIN ={fill={0xD6/255,0x84/255,0xA9/255},accent={0xD6/255,0x8C/255,0xA2/255}},
    DRUID   ={fill={0xE8/255,0x78/255,0x23/255},accent={0xDD/255,0x79/255,0x00/255}},
    WARRIOR ={fill={0xA9/255,0x81/255,0x57/255},accent={0xB9/255,0x94/255,0x5F/255}},
    SHAMAN  ={fill={0x32/255,0x6A/255,0xC7/255},accent={0x42/255,0x69/255,0xD9/255}},
    MAGE    ={fill={0x50/255,0xB5/255,0xD2/255},accent={0x6F/255,0xB8/255,0xE0/255}},
    PRIEST  ={fill={0xEC/255,0xED/255,0xEA/255},accent={0xF7/255,0xEE/255,0xD8/255}},
    WARLOCK ={fill={0x89/255,0x69/255,0xC7/255},accent={0x83/255,0x7C/255,0xCA/255}},
    ROGUE   ={fill={0xDF/255,0xD2/255,0x53/255},accent={0xF7/255,0xEE/255,0x61/255}},
}
local manaBlue = {.27,.56,.91}
local manaTrack = {.08,.16,.29}
local manaType = 0
local resourceInset, levelWidth = 7, 22
local agedBorder = {.48,.32,.19}
local untinted = {1,1,1}
local raidArmorTint = {.59,.63,.70}
local selectedRaidEdge = {1,.81,.31}
local eliteBorder = {elite={.88,.64,.29},boss={.98,.48,.19}}
local eliteText = {elite={1,.83,.53},boss={1,.66,.40}}
local raidRoleSize, deadPreviewRoleSize = 9, 11
local roleMedia = {
    TANK="RaidRoleTank",
    HEALER="RaidRoleHealer",
    DAMAGER="RaidRoleDamage",
}
local dispelIcons = {
    Debuff="Interface\\Icons\\Spell_Holy_Purify",
    Magic="Interface\\Icons\\Spell_Holy_DispelMagic",
    Poison="Interface\\Icons\\Spell_Nature_NullifyPoison",
    Disease="Interface\\Icons\\Spell_Nature_NullifyDisease",
}

local function tint(texture, color, alpha)
    texture:SetColorTexture(color[1],color[2],color[3],alpha or 1)
end

local function label(parent, size, color)
    local font=parent:CreateFontString(nil,"OVERLAY")
    font:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE")
    font:SetTextColor(unpack(color))
    font:SetWordWrap(false)
    font:SetMaxLines(1)
    return font
end

local function newBar(parent, color, reverse)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:SetStatusBarTexture(media.."UnitFrameFill")
    bar:SetStatusBarColor(unpack(color))
    bar:SetMinMaxValues(0,1)
    bar:SetValue(0)
    if reverse and bar.SetReverseFill then bar:SetReverseFill(true) end
    return bar
end

local function resourceLabels(parent, bar, size)
    local number,percent=label(parent,size,skin.ivory),label(parent,size,skin.ivory)
    number:SetPoint("LEFT",bar,"LEFT",resourceInset,0)
    percent:SetPoint("RIGHT",bar,"RIGHT",-resourceInset,0)
    return number,percent
end

local function predictionBar(frame, base, reverse, spending, color)
    local clip=CreateFrame("Frame",nil,base)
    clip:SetAllPoints(base)
    clip:SetClipsChildren(true)
    local growsLeft=reverse~=spending
    local overlay=newBar(clip,color,growsLeft)
    overlay:SetWidth(frame.spec.width-2)
    local side=growsLeft and "RIGHT" or "LEFT"
    local edge=reverse and "LEFT" or "RIGHT"
    local fill=base:GetStatusBarTexture()
    overlay:SetPoint("TOP"..side,fill,"TOP"..edge)
    overlay:SetPoint("BOTTOM"..side,fill,"BOTTOM"..edge)
    overlay:Hide()
    return overlay
end

local function positionRaidResources(frame, mode)
    if frame.raidManaText==mode then return end
    frame.raidManaText=mode
    local powerTop=mode=="off" and 4 or 10
    local nameY=powerTop+5
    frame.raidStrip:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-1,powerTop+10)
    frame.health:SetPoint("BOTTOMRIGHT",-1,powerTop+10)
    frame.power:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-1,powerTop)
    frame.nameLabel:SetPoint("LEFT",frame,"BOTTOMLEFT",29,nameY)
    frame.nameLabel:SetPoint("RIGHT",frame,"BOTTOMRIGHT",-17,nameY)
    frame.raidRole:SetPoint("LEFT",frame,"BOTTOMLEFT",5,nameY)
    frame.raidLeaderLabel:SetPoint("LEFT",frame,"BOTTOMLEFT",18,nameY)
    frame.dispel:SetPoint("RIGHT",frame,"BOTTOMRIGHT",-6,nameY)
end

local function createRaidDisplay(frame, ornament)
    local background=ornament:CreateTexture(nil,"BACKGROUND")
    background:SetPoint("TOPLEFT",frame,"TOPLEFT",1,-1)
    background:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-1,1)
    background:SetColorTexture(.015,.015,.018,1)
    background:Hide()
    frame.raidDeadBackground=background

    local skull=ornament:CreateTexture(nil,"ARTWORK")
    skull:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
    skull:SetSize(13,13)
    skull:SetPoint("CENTER",frame.health,"CENTER")
    skull:Hide()
    frame.raidSkull=skull

    local role=ornament:CreateTexture(nil,"OVERLAY",nil,2)
    role:SetSize(raidRoleSize,raidRoleSize)
    role:Hide()
    frame.raidRole=role
    frame.raidLeaderLabel=label(ornament,8,skin.brass)
    positionRaidResources(frame,"off")
end

local function applyBorder(frame, artwork)
    local selected=frame.raidSelected
    local edge=selected and selectedRaidEdge or eliteBorder[frame.eliteTier] or (artwork and agedBorder or skin.edge)
    frame:SetBackdropBorderColor(edge[1],edge[2],edge[3],(not artwork or frame.eliteTier) and 1 or 0)
    local tintColor=eliteText[frame.eliteTier] or (frame.spec.raid and not selected and raidArmorTint or untinted)
    local texture=media..(selected and "UnitRaidTargetEdge" or "UnitArmorChassis")
    for _,piece in ipairs(frame.armorChassis) do
        piece:SetTexture(texture)
        piece:SetVertexColor(unpack(tintColor))
    end
end

local function setRaidTarget(frame, selected, artwork)
    if frame and (frame.raidSelected==true)~=selected then
        frame.raidSelected=selected
        applyBorder(frame,artwork)
    end
end

function P:RefreshRaidFrameTarget()
    local selected
    if self.db.enabled and self.db.unitFrameRaid and self:Call(UnitExists,"target")==true then
        for _,spec in ipairs(self.raidFrameSpecs) do
            local frame=self.unitFrames[spec.unit]
            if frame and frame.enabled and self:Call(UnitIsUnit,spec.unit,"target")==true then
                selected=frame
                break
            end
        end
    end
    if self.raidTargetFrame==selected then return end
    local artwork=self.db.unitFrameArtwork~=false
    setRaidTarget(self.raidTargetFrame,false,artwork)
    setRaidTarget(selected,true,artwork)
    self.raidTargetFrame=selected
end

local function applyArtwork(frame, enabled)
    for _,texture in ipairs(frame.artwork) do texture:SetShown(enabled) end
    if enabled then frame.identityStrip:SetTexture(media.."UnitArmorNameplate")
    else tint(frame.identityStrip,skin.raised) end
    frame.identityStrip:SetVertexColor(unpack(enabled and frame.spec.raid and raidArmorTint or untinted))
    applyBorder(frame,enabled)
end

function P:RefreshUnitFrameArtwork()
    local enabled=self.db.unitFrameArtwork~=false
    for _,frames in ipairs({self.unitFrames or {},self.unitFrameSamples or {},self.unitFrameRaidSamples or {}}) do
        for _,frame in pairs(frames) do applyArtwork(frame,enabled) end
    end
    self:UpdateUnitFrameBridges()
end

local function positionNameRow(frame, y)
    if frame.nameRowY==y then return end
    frame.nameRowY=y
    frame.nameLabel:SetPoint("LEFT",frame,"BOTTOMLEFT",6,y)
    if frame.groupRoleIcon then frame.groupRoleIcon:SetPoint("CENTER",frame,"BOTTOM",0,y) end
    if frame.levelLabel then
        -- Status bars start one pixel inside the frame border.
        frame.levelLabel:SetPoint("RIGHT",frame,"BOTTOMRIGHT",-(resourceInset+1),y)
    end
    local dispelInset=frame.levelLabel and resourceInset+1+levelWidth+3 or resourceInset
    frame.dispel:SetPoint("RIGHT",frame,"BOTTOMRIGHT",-dispelInset,y)
end

local function createArmorChassis(frame,ornament,outset,shoulderWidth)
    local left=ornament:CreateTexture(nil,"ARTWORK",nil,1)
    local center=ornament:CreateTexture(nil,"ARTWORK",nil,1)
    local right=ornament:CreateTexture(nil,"ARTWORK",nil,1)
    frame.armorChassis={left,center,right}
    for _,piece in ipairs(frame.armorChassis) do
        frame.artwork[#frame.artwork+1]=piece
    end

    -- Stretch the rails between the shoulders so the bevels and studs keep their shape.
    left:SetTexCoord(0,.125,0,1)
    center:SetTexCoord(.125,.875,0,1)
    right:SetTexCoord(.875,1,0,1)
    left:SetPoint("TOPLEFT",frame,"TOPLEFT",-outset,outset)
    left:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",-outset,-outset)
    right:SetPoint("TOPRIGHT",frame,"TOPRIGHT",outset,outset)
    right:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",outset,-outset)
    left:SetWidth(shoulderWidth)
    right:SetWidth(shoulderWidth)
    center:SetPoint("TOPLEFT",left,"TOPRIGHT")
    center:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT")
end

function P:CreateUnitFrameDisplay(frame)
    local spec=frame.spec
    local compact=spec.unit=="targettarget" or spec.raid
    local mirrored=not spec.party and spec.side==1
    local powerTop=compact and 9 or 11
    local stripTop=powerTop+(spec.raid and 9 or compact and 10 or 12)
    local inner=mirrored and "RIGHT" or "LEFT"
    local innerSign=mirrored and -1 or 1

    frame:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    frame:SetBackdropColor(skin.panel[1],skin.panel[2],skin.panel[3],1)
    frame.artwork={}

    local strip=frame:CreateTexture(nil,"ARTWORK")
    strip:SetPoint("BOTTOMLEFT",1,1)
    strip:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-1,stripTop)
    tint(strip,skin.raised)
    frame.identityStrip=strip
    if spec.raid then frame.raidStrip=strip end

    frame.health=newBar(frame,neutral,mirrored)
    frame.health:SetPoint("TOPLEFT",1,-1)
    frame.health:SetPoint("BOTTOMRIGHT",-1,stripTop)
    local emptyHealth=frame.health:CreateTexture(nil,"BACKGROUND")
    emptyHealth:SetAllPoints()
    tint(emptyHealth,healthTrack)
    frame.power=newBar(frame,manaBlue,mirrored)
    frame.power:SetPoint("BOTTOMLEFT",1,1)
    frame.power:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-1,powerTop)
    local powerTrack=frame.power:CreateTexture(nil,"BACKGROUND")
    powerTrack:SetAllPoints()
    tint(powerTrack,manaTrack)
    local ornament=CreateFrame("Frame",nil,frame)
    ornament:SetAllPoints(frame)
    ornament:SetFrameLevel(frame.health:GetFrameLevel()+3)
    ornament:EnableMouse(false)
    frame.healthLabel,frame.healthPercentLabel=resourceLabels(ornament,frame.health,compact and 10 or 13)
    if spec.raid then
        -- Three centered debuff icons occupy 40 pixels of the 116-pixel card.
        frame.healthLabel:SetWidth(29)
        frame.healthLabel:SetJustifyH("LEFT")
        frame.healthPercentLabel:SetWidth(29)
        frame.healthPercentLabel:SetJustifyH("RIGHT")
    end
    frame.powerLabel,frame.powerPercentLabel=resourceLabels(ornament,frame.power,compact and 8 or 10)
    frame.statusLabel=label(ornament,compact and 8 or 10,skin.ivory)
    frame.statusLabel:SetPoint("CENTER",frame.health,"CENTER")

    frame.nameLabel=label(ornament,compact and 8 or 10,skin.ivory)
    local outer=mirrored and "LEFT" or "RIGHT"
    if not spec.raid then
        local roleIcon=ornament:CreateTexture(nil,"OVERLAY")
        local roleSize=compact and 9 or 12
        roleIcon:SetSize(roleSize,roleSize)
        roleIcon:SetAlpha(.9)
        roleIcon:Hide()
        frame.groupRoleIcon=roleIcon
        frame.nameLabel:SetPoint("RIGHT",roleIcon,"LEFT",-3,0)
    end
    frame.nameLabel:SetJustifyH("LEFT")
    if spec.party or spec.unit=="target" or spec.unit=="targettarget" then
        local level=label(ornament,compact and 9 or 10,skin.ivory)
        level:SetWidth(levelWidth)
        level:SetJustifyH("RIGHT")
        level:Hide()
        frame.levelLabel=level
    end

    frame.dispel=ornament:CreateTexture(nil,"OVERLAY",nil,2)
    frame.dispel:SetSize(compact and 8 or 11,compact and 8 or 11)
    frame.dispel:Hide()
    local nameY=(powerTop+stripTop)/2
    positionNameRow(frame,nameY)
    if mirrored then
        frame.nameRowWithMana=nameY
        frame.nameRowWithoutMana=(1+stripTop)/2
    end
    frame.dispelEdge=ornament:CreateTexture(nil,"OVERLAY",nil,1)
    frame.dispelEdge:SetPoint("TOP"..inner,frame,"TOP"..inner,1*innerSign,-1)
    frame.dispelEdge:SetPoint("BOTTOM"..outer,frame,"BOTTOM"..inner,3*innerSign,4)
    tint(frame.dispelEdge,skin.amber)
    frame.dispelEdge:Hide()

    if spec.unit=="player" then
        local stamp=ornament:CreateTexture(nil,"ARTWORK")
        stamp:SetTexture(media.."PvPWaxSeal")
        stamp:SetSize(30,30)
        stamp:SetPoint("CENTER",frame.health,"CENTER",0,1)
        stamp:Hide()
        local caption=label(ornament,10,{1,.79,.72})
        caption:SetPoint("CENTER",stamp,"CENTER")
        caption:SetText("PvP")
        caption:Hide()
        frame.pvpStamp,frame.pvpLabel=stamp,caption
    end
    if spec.raid then createRaidDisplay(frame,ornament) end

    local outset=spec.raid and 2 or compact and 3 or spec.party and 4 or 5
    local shoulderWidth=spec.raid and 9 or compact and 11 or spec.party and 13 or 16
    createArmorChassis(frame,ornament,outset,shoulderWidth)
    if not spec.raid then
        local clasp=ornament:CreateTexture(nil,"ARTWORK",nil,2)
        clasp:SetTexture(media.."UnitArmorClasp")
        local claspSize=compact and 10 or spec.party and 11 or 14
        clasp:SetSize(claspSize,claspSize)
        clasp:SetPoint("TOP"..inner,frame,"TOP"..inner,-innerSign,outset+2)
        clasp:SetAlpha(.92)
        frame.artwork[#frame.artwork+1]=clasp
    end
    applyArtwork(frame,self.db.unitFrameArtwork~=false)
end

function P:CreateUnitFramePredictions(frame)
    local spec=frame.spec
    frame.incomingHeal=predictionBar(frame,frame.health,not spec.party and spec.side==1,false,{.40,.82,.62})
    if spec.unit=="player" then
        frame.pendingMana=predictionBar(frame,frame.power,false,true,{.91,.68,.37})
    end
end

local function abbreviated(value)
    if value>=1000000 then return string.format("%.1fM",value/1000000) end
    if value>=10000 then return string.format("%.1fk",value/1000) end
    return tostring(math.floor(value))
end

local function available(self, ok, value, minimum)
    return ok and (not self:Readable(value) or (self:Number(value) and value>=minimum))
end

local function drawNumber(font, format, ...)
    if not pcall(font.SetFormattedText,font,format,...) then font:SetText("") end
end

local function setBar(self, bar, number, percentLabel, status, interpolation, currentOK, current, maxOK, maximum, unit, isMana, mode)
    local hasCurrent=available(self,currentOK,current,0)
    local hasMax=available(self,maxOK,maximum,1)
    if status or not (hasCurrent and hasMax) or not pcall(bar.SetMinMaxValues,bar,0,maximum)
        or not pcall(bar.SetValue,bar,current,interpolation) then
        bar:SetMinMaxValues(0,1)
        bar:SetValue(0)
    end
    if status or not hasCurrent or mode=="off" then
        number:SetText("");percentLabel:SetText("")
    else
        local currentReadable=self:Readable(current)
        if mode=="percent" then number:SetText("")
        elseif currentReadable then number:SetText(abbreviated(current))
        else drawNumber(number,"%.0f",current) end
        local hasPercent, percent=false,nil
        if mode~="number" and hasMax then
            if currentReadable and self:Readable(maximum) then
                hasPercent,percent=true,math.min(1,current/maximum)*100
            elseif CurveConstants and CurveConstants.ScaleTo100 then
                local curve=CurveConstants.ScaleTo100
                if isMana then hasPercent,percent=pcall(UnitPowerPercent,unit,manaType,false,curve)
                else hasPercent,percent=pcall(UnitHealthPercent,unit,false,curve) end
                hasPercent=available(self,hasPercent,percent,0)
            end
        end
        if hasPercent then drawNumber(percentLabel,"%.0f%%",percent)
        else percentLabel:SetText("") end
    end
    -- Keep the snapshot for display only. Native widgets accept restricted
    -- arguments without exposing the values to Lua arithmetic or formatting.
    if not hasCurrent then current=nil end
    if not hasMax then maximum=nil end
    return current,maximum,hasCurrent,hasMax
end

local function visibleClass(self, unit, isKnownPlayer)
    local player=self:Call(UnitIsPlayer,unit)
    if player~=true and (player==false or not isKnownPlayer) then return end
    local ok,_,class=pcall(UnitClass,unit)
    if ok and self:Readable(class) and type(class)=="string" then return class end
end

local function classColor(self, class, useAccent)
    local palette=classPalette[class]
    if palette then return unpack(useAccent and palette.accent or palette.fill) end
    local color=class and self:Field(RAID_CLASS_COLORS,class)
    local r,g,b=self:Field(color,"r"),self:Field(color,"g"),self:Field(color,"b")
    if self:Number(r) and self:Number(g) and self:Number(b) then
        local gray=.2126*r+.7152*g+.0722*b
        local base=.14+.40*gray
        return base+.35*r,base+.35*g,base+.35*b
    end
    return unpack(neutral)
end

local function paintGroupRole(self, frame, class, sample)
    local unit=frame.spec.unit
    local role
    if sample then
        role=sample.role
    elseif (unit=="player" or frame.spec.party or class) and self:Call(IsInGroup)==true then
        role=self:Call(UnitGroupRolesAssigned,unit)
    end

    local texture=role=="TANK" and class=="PALADIN" and "UnitFrameCrest" or roleMedia[role]
    if frame.groupRoleTexture==texture then return end
    frame.groupRoleTexture=texture
    if texture then frame.groupRoleIcon:SetTexture(media..texture) end
    frame.groupRoleIcon:SetShown(texture~=nil)
end

local function paintRaidMarkers(self, frame, class, dead, reset, sample)
    frame.raidDeadBackground:SetShown(dead)
    frame.raidSkull:SetShown(dead)
    if dead then
        local r,g,b=classColor(self,class,true)
        frame.raidSkull:SetVertexColor(r,g,b,.96)
    end

    if frame.raidRosterPainted and not reset then return end
    frame.raidRosterPainted=true
    local unit=frame.spec.unit
    local role,leader,assistant
    if sample then
        role,leader,assistant=sample.role,sample.leader,sample.assistant
        local size=dead and deadPreviewRoleSize or raidRoleSize
        frame.raidRole:SetSize(size,size)
    else
        role=self:GetRaidUnitRole(unit)
        leader=self:Call(UnitIsGroupLeader,unit)==true
        assistant=self:Call(UnitIsGroupAssistant,unit)==true
    end
    local texture=roleMedia[role]
    frame.raidLeaderLabel:SetText(leader and "L" or assistant and "A" or "")
    if texture and role~=frame.raidRoleKey then
        frame.raidRole:SetTexture(media..texture)
    end
    frame.raidRoleKey=texture and role or nil
    frame.raidRole:SetShown(texture~=nil)
end

local function tooltipIdentity(self, frame)
    local spec=frame.spec
    local sample=frame.sampleData
    local level,race,class
    if sample then
        level=sample.level
        race=sample.race
        class=sample.class and sample.class:sub(1,1)..sample.class:sub(2):lower()
    else
        if not frame.levelLabel then level=self:Call(UnitLevel,spec.unit) end
        if spec.unit=="player" or spec.party or spec.raid or self:Call(UnitIsPlayer,spec.unit)==true then
            race=self:Call(UnitRace,spec.unit)
            class=self:Call(UnitClass,spec.unit)
        end
    end

    local levelText=frame.levelText or (self:Number(level) and level>0 and tostring(level))
    local parts={}
    if levelText then parts[#parts+1]=(LEVEL or "Level").." "..levelText end
    if type(race)=="string" and race~="" then parts[#parts+1]=race end
    if type(class)=="string" and class~="" then parts[#parts+1]=class end
    return table.concat(parts," ")
end

function P:ShowUnitFrameStats(frame)
    local tip=self.unitFrameStats
    if not tip then
        tip=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        tip:SetFrameStrata("TOOLTIP")
        tip:SetClampedToScreen(true)
        tip:EnableMouse(false)
        self:ApplyPanelSkin(tip,skin.shell,skin.trim)
        tip.lines={label(tip,14,skin.brass),label(tip,12,skin.muted),label(tip,12,skin.ivory),
            label(tip,12,skin.ivory),label(tip,11,skin.amber),label(tip,11,skin.muted)}
        self.unitFrameStats=tip
    end
    if tip.owner~=frame then
        tip:ClearAllPoints();tip:SetPoint("BOTTOM",frame,"TOP",0,5)
        tip.owner=frame
    end
    local function stat(font, title, current, maximum, hasCurrent, hasMax)
        if hasCurrent and hasMax then drawNumber(font,"%s  %.0f / %.0f",title,current,maximum)
        elseif hasMax then drawNumber(font,"%s  Max %.0f",title,maximum)
        elseif hasCurrent then drawNumber(font,"%s  %.0f",title,current)
        else font:SetText(title.."  Unavailable") end
    end
    local lines=tip.lines
    local identity=tooltipIdentity(self,frame)
    lines[1]:SetText(frame.statsName or "Unit")
    lines[2]:SetText(identity)
    stat(lines[3],"Health",frame.currentHealth,frame.maximumHealth,frame.hasCurrentHealth,frame.hasMaxHealth)
    if frame.showManaInTooltip then
        stat(lines[4],"Mana",frame.currentMana,frame.maximumMana,frame.hasCurrentMana,frame.hasMaxMana)
    end
    lines[5]:SetText(frame.dispelKind and "Dispellable "..frame.dispelKind or "")
    lines[6]:SetText(frame.isSample and "Layout preview" or "")
    local visible={true,identity~="",true,frame.showManaInTooltip,frame.dispelKind~=nil,frame.isSample}
    local y=8
    for index,font in ipairs(lines) do
        font:SetShown(not not visible[index])
        if visible[index] then
            font:ClearAllPoints();font:SetPoint("TOPLEFT",tip,"TOPLEFT",10,-y)
            y=y+(index==1 and 18 or 15)
        end
    end
    local identityWidth=self:Call(lines[2].GetStringWidth,lines[2])
    tip:SetSize(self:Number(identityWidth) and math.max(208,identityWidth+20) or 208,y+6)
    tip:Show()
end

function P:HideUnitFrameStats(frame)
    local tip=self.unitFrameStats
    if tip and tip.owner==frame then tip.owner=nil;tip:Hide() end
end

function P:UpdateUnitFrameDispel(frame, kind)
    frame.dispelKind=kind or nil
    frame.dispel:SetShown(not not kind)
    frame.dispelEdge:SetShown(not not kind)
    if kind then frame.dispel:SetTexture(dispelIcons[kind]) end
end

local function showPrediction(self, bar, amount, maximum)
    -- Solid fills and prediction spans share native status bars. The prediction
    -- follows the current fill edge and clips to the same meter's bounds.
    local visible=available(self,true,amount,1) and available(self,true,maximum,1)
        and pcall(bar.SetMinMaxValues,bar,0,maximum) and pcall(bar.SetValue,bar,amount)
    bar:SetShown(not not visible)
end

local function castingManaCost(self)
    local ok,name,_,_,startTime,endTime,_,_,_,id=pcall(UnitCastingInfo,"player")
    if not ok or (self:Readable(name) and name==nil) then return end
    local now=GetTime()
    if self:Number(endTime) and (endTime<=now*1000 or (self:Number(startTime) and endTime<=startTime)) then return end
    if not self:Number(id) then
        local pending=self.pendingCast
        if not pending or now-pending.at>10 then return end
        if self:Number(startTime) and math.abs(pending.at-startTime/1000)>.75 then return end
        id=pending.id
    end
    if self:Number(id) then return self:GetFrameSpellManaCost(id) end
end

local function updatePredictions(self, frame, status, sample)
    local amount
    if sample and not status then amount=math.floor(sample.healthMax*.16)
    elseif not status then
        local ok,predicted=pcall(UnitGetIncomingHeals,frame.spec.unit)
        if ok then amount=predicted end
    end
    if frame.incomingHeal then
        showPrediction(self,frame.incomingHeal,amount,frame.maximumHealth)
    end

    if not frame.pendingMana then return end
    local cost,percent
    if sample then cost=math.floor(sample.manaMax*.18)
    elseif not status and frame.showManaInTooltip then cost,percent=castingManaCost(self) end
    local maximum=frame.maximumMana
    if percent then maximum=100 end
    showPrediction(self,frame.pendingMana,cost or percent,maximum)
end

local function paintLevel(self, frame, sample)
    local unit=frame.spec.unit
    local level,classification
    if sample then
        level,classification=sample.level,sample.classification
    else
        level=self:Call(UnitLevel,unit)
        if not frame.spec.party then classification=self:Call(UnitClassification,unit) end
    end
    local elite=classification=="elite" or classification=="rareelite"
    level=self:Number(level) and level or nil
    local overCap=level and level>=62
    local boss=classification=="worldboss" or (elite and overCap)
    local tier=boss and "boss" or elite and "elite" or nil
    local text
    if boss and (overCap or not level or level<=0) then text="62+"
    elseif level==-1 then text="??"
    elseif level and level>0 then text=tostring(level) end

    local label=frame.levelLabel
    if frame.levelText~=text then
        frame.levelText=text
        label:SetText(text or "")
        label:SetShown(text~=nil)
    end
    if frame.eliteTier~=tier then
        frame.eliteTier=tier
        label:SetTextColor(unpack(eliteText[tier] or skin.ivory))
        applyBorder(frame,self.db.unitFrameArtwork~=false)
    end
end

function P:PaintUnitFrameDisplay(frame, name, status, reset, sample)
    local unit=frame.spec.unit
    if frame.isSample then frame.sampleData=sample end
    frame.statsName=type(name)=="string" and name or nil
    frame.nameLabel:SetText(frame.statsName or (unit=="targettarget" and "Target of target" or ""))
    local raid=frame.spec.raid~=nil
    local healthText,powerText=self.db.unitFrameHealthText,self.db.unitFrameHealthText
    if raid then
        if sample then
            status=sample.status or (sample.dead and "Dead") or status
            setRaidTarget(frame,sample.selected==true,self.db.unitFrameArtwork~=false)
        end
        healthText,powerText=self.db.unitFrameRaidHealthText or "off",self.db.unitFrameRaidManaText or "off"
        positionRaidResources(frame,powerText)
    end
    local dead=raid and status=="Dead"
    frame.nameLabel:SetShown(not raid or self.db.unitFrameRaidName~=false)
    frame.statusLabel:SetText(not dead and status or "")
    local class=sample and sample.class or visibleClass(self,unit,unit=="player" or frame.spec.party~=nil or raid)
    frame.health:SetStatusBarColor(classColor(self,class))
    if raid then paintRaidMarkers(self,frame,class,dead,reset,sample)
    else paintGroupRole(self,frame,class,sample) end
    if frame.levelLabel then paintLevel(self,frame,sample) end
    if frame.pvpStamp then
        local flag
        if sample then flag=sample.pvp else flag=self:Call(UnitIsPVP,unit) end
        local flagged=flag==true or flag==1
        if frame.pvpStamp:IsShown()~=flagged then
            frame.pvpStamp:SetShown(flagged)
            frame.pvpLabel:SetShown(flagged)
            frame.statusLabel:SetPoint("CENTER",frame.health,"CENTER",flagged and -38 or 0,0)
        end
    end
    local interpolation=not reset and not InCombatLockdown() and self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
        and Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut or 0

    local healthOK,health,maximumOK,maximum,manaOK,mana,manaMaxOK,manaMax
    local activePower
    if sample then
        healthOK,health,maximumOK,maximum=true,sample.health,true,sample.healthMax
        manaOK,mana,manaMaxOK,manaMax=true,sample.mana,true,sample.manaMax
    else
        healthOK,health=pcall(UnitHealth,unit,false)
        maximumOK,maximum=pcall(UnitHealthMax,unit)
        manaOK,mana=pcall(UnitPower,unit,manaType)
        manaMaxOK,manaMax=pcall(UnitPowerMax,unit,manaType)
        activePower=self:Call(UnitPowerType,unit)
    end
    frame.currentHealth,frame.maximumHealth,frame.hasCurrentHealth,frame.hasMaxHealth=
        setBar(self,frame.health,frame.healthLabel,frame.healthPercentLabel,status,interpolation,
            healthOK,health,maximumOK,maximum,unit,false,healthText)
    local hasMana=(activePower==nil or activePower==manaType) and manaMaxOK
        and (not self:Readable(manaMax) or (self:Number(manaMax) and manaMax>0))
    frame.power:SetShown(not not (hasMana and not dead))
    if frame.nameRowWithoutMana then
        positionNameRow(frame,hasMana and frame.nameRowWithMana or frame.nameRowWithoutMana)
    end
    frame.currentMana,frame.maximumMana,frame.hasCurrentMana,frame.hasMaxMana=
        setBar(self,frame.power,frame.powerLabel,frame.powerPercentLabel,status,interpolation,
            hasMana and manaOK,mana,hasMana and manaMaxOK,manaMax,unit,true,powerText)
    frame.showManaInTooltip=hasMana
    updatePredictions(self,frame,status,sample)
    if self.unitFrameStats and self.unitFrameStats.owner==frame then self:ShowUnitFrameStats(frame) end
end
