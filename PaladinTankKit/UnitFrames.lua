local _, P = ...
local skin = P.skin
local white = "Interface\\Buttons\\WHITE8X8"
local rail = "Interface\\AddOns\\PaladinTankKit\\Media\\Rail"
local gap = 12
local partyGap = 8
local sideActionSize, sideActionPitch, sideActionGap = 20, 25, 6
local specs = {
    {unit="player", option="unitFramePlayer", width=212, height=49, side=-1, bridge=true},
    {unit="target", option="unitFrameTarget", width=212, height=49, side=1, bridge=true},
    {unit="targettarget", option="unitFrameTargetTarget", width=142, height=39, side=1},
}
for index=1,4 do
    specs[#specs+1]={unit="party"..index, option="unitFrameParty", width=170, height=43, side=-1, party=index}
end
local blessings = {
    {key="bop", option="unitFrameBoP", ids={10278,5599,1022}, label="Blessing of Protection",
        icon="Interface\\Icons\\Spell_Holy_SealOfProtection"},
    {key="freedom", option="unitFrameFreedom", ids={1044}, label="Blessing of Freedom",
        icon="Interface\\Icons\\Spell_Holy_SealOfValor"},
    {key="loh", option="unitFrameLayOnHands", ids={10310,2800,633}, label="Lay on Hands",
        icon="Interface\\Icons\\Spell_Holy_LayOnHands", tip="Spends your remaining mana."},
    {key="cleanse", option="unitFrameCleanse", ids={4987,1152}, label="Purify / Cleanse",
        icon="Interface\\Icons\\Spell_Holy_Purify", optIn=true},
}
local divineProtection = {key="divineProtection", option="unitFrameDivineProtection", ids={1020,642,5573,498},
    label="Divine Protection", icon="Interface\\Icons\\Spell_Holy_Restoration", playerOnly=true}
local sideBlessings = {blessings[3], blessings[1], blessings[2], blessings[4]}
local playerBlessings = {blessings[3], blessings[1], blessings[2], divineProtection, blessings[4]}

local function frameBlessings(spec)
    if spec.unit=="player" then return playerBlessings end
    if spec.party or spec.raid then return blessings end
    return sideBlessings
end

local function sampleBlessingEnabled(self,spec,blessing)
    if blessing.optIn and not self.db[blessing.option] then return false end
    if spec.party then return self.db.unitFramePartyActions end
    if spec.raid then return self.db.unitFrameRaidActions end
    return self.db[blessing.option]
end
local samples = {
    player={name="Aurelia",surname="Dawnward",race="Human",level=51,class="PALADIN",role="TANK",pvp=true,health=2980,healthMax=4100,mana=1390,manaMax=2100},
    target={name="Stormcaller",surname="Rainward",race="Tauren",level=60,class="SHAMAN",role="DAMAGER",health=2560,healthMax=3500,mana=1490,manaMax=3300},
    targettarget={name="Stone Sentinel",level=63,classification="elite",health=1480,healthMax=2700,mana=0,manaMax=0},
    party1={name="Wren",surname="Lightwell",race="Dwarf",level=57,class="PRIEST",role="HEALER",health=2650,healthMax=3050,mana=1880,manaMax=2700},
    party2={name="Ash",surname="Emberfall",race="Gnome",level=59,class="MAGE",role="DAMAGER",health=1340,healthMax=2810,mana=1950,manaMax=2750,dispel="Magic"},
    party3={name="Cinder",surname="Quickstep",race="Human",level=60,class="ROGUE",role="DAMAGER",health=1980,healthMax=3050,mana=0,manaMax=0},
    party4={name="Briar",surname="Oakheart",race="Night Elf",level=58,class="DRUID",role="HEALER",health=3390,healthMax=3760,mana=1840,manaMax=2660},
}
local actionEvents = {SPELLS_CHANGED=true, LEARNED_SPELL_IN_SKILL_LINE=true, PLAYER_TALENT_UPDATE=true}
local worldEvents = {PLAYER_ENTERING_WORLD=true, GROUP_ROSTER_UPDATE=true}
local roleEvents = {PLAYER_ROLES_ASSIGNED=true, ROLE_CHANGED_INFORM=true}
local resourceEvents = {"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER"}
local unitEvents = {
    UNIT_HEALTH=true, UNIT_MAXHEALTH=true, UNIT_CONNECTION=true, UNIT_NAME_UPDATE=true, UNIT_LEVEL=true,
    UNIT_AURA=true, UNIT_FLAGS=true, UNIT_FACTION=true, UNIT_TARGET=true,
    UNIT_POWER_UPDATE=true, UNIT_POWER_FREQUENT=true, UNIT_MAXPOWER=true, UNIT_DISPLAYPOWER=true,
}

local function tint(texture, color, alpha)
    texture:SetColorTexture(color[1],color[2],color[3],alpha or 1)
end

local function watchUnitEvent(frame,event,unit)
    local ok,registered=pcall(frame.RegisterUnitEvent,frame,event,unit)
    if ok and registered~=false then return true end
    pcall(frame.RegisterEvent,frame,event)
    return false
end

local function setVisibility(frame, rule)
    if frame.visibilityRule==rule then return end
    if frame.visibilityRule then
        UnregisterStateDriver(frame,"visibility")
        frame.visibilityRule=nil
    end
    if rule then RegisterStateDriver(frame,"visibility",rule)
    else frame:Hide() end
    frame.visibilityRule=rule
end

local function createBlessing(frame, spec, blessing)
    local secure=not frame.isSample
    local name=secure and frame:GetName()..blessing.key or nil
    local template=secure and "SecureActionButtonTemplate,BackdropTemplate" or "BackdropTemplate"
    local button=CreateFrame("Button",name,frame,template)
    local size=spec.raid and 17 or sideActionSize
    button:SetSize(size,size)
    if secure then
        button:RegisterForClicks("LeftButtonUp")
        button:SetAttribute("useOnKeyDown",false)
        button:SetAttribute("unit",spec.unit)
        button:SetAttribute("*helpbutton1","ptkBlessing")
    end
    button:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    button:SetBackdropColor(skin.shell[1],skin.shell[2],skin.shell[3],1)
    button:SetBackdropBorderColor(skin.brass[1],skin.brass[2],skin.brass[3],.9)
    button.icon=button:CreateTexture(nil,"ARTWORK")
    button.icon:SetPoint("TOPLEFT",1,-1);button.icon:SetPoint("BOTTOMRIGHT",-1,1)
    button.icon:SetTexture(blessing.icon);button.icon:SetTexCoord(.08,.92,.08,.92)
    button:SetScript("OnEnter",function()
        GameTooltip:SetOwner(button,"ANCHOR_TOP")
        GameTooltip:SetText(button.spellName or blessing.label,unpack(skin.brass))
        if button.blocked then GameTooltip:AddLine("Forbearance is active on this unit.",1,.76,.43,true) end
        if blessing.tip then GameTooltip:AddLine(blessing.tip,unpack(skin.muted)) end
        if button.cancelImmunity then
            GameTooltip:AddLine("Left-click to cast. Right-click to cancel the buff.",.8,.8,.8,true)
        end
        if not secure then GameTooltip:AddLine("Sample only",unpack(skin.muted)) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function()GameTooltip:Hide()end)
    button:Hide()
    return button
end

local function createFrame(self, spec, sample)
    local name=sample and "PaladinTankKitUnitSample"..spec.unit or "PaladinTankKitUnitFrame"..spec.unit
    local template=sample and "BackdropTemplate" or "SecureUnitButtonTemplate,BackdropTemplate"
    local frame=CreateFrame("Button",name,UIParent,template)
    frame.spec=spec
    frame.isSample=sample
    frame:SetSize(spec.width,spec.height)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("MEDIUM")
    frame:RegisterForDrag("LeftButton")
    if not sample then
        frame:RegisterForClicks("AnyUp")
        frame:SetAttribute("useOnKeyDown",false)
        frame:SetAttribute("unit",spec.unit)
        frame:SetAttribute("*type1","target")
        frame:SetAttribute("*type2","togglemenu")
    end
    self:CreateUnitFrameDisplay(frame)
    if spec.bridge then
        local side=spec.side==-1 and "RIGHT" or "LEFT"
        local opposite=spec.side==-1 and "LEFT" or "RIGHT"
        frame.bridge=frame:CreateTexture(nil,"BACKGROUND")
        frame.bridge:SetTexture(rail)
        frame.bridge:SetVertexColor(skin.brass[1],skin.brass[2],skin.brass[3],.42)
        frame.bridge:SetPoint(opposite,frame,side,0,5)
        frame.bridge:SetSize(gap,2)
        frame.bridge:Hide()
    elseif spec.party and spec.party>1 then
        frame.bridge=frame:CreateTexture(nil,"BACKGROUND")
        frame.bridge:SetPoint("RIGHT",frame,"LEFT",0,0)
        frame.bridge:SetSize(partyGap,2)
        tint(frame.bridge,skin.trim)
        frame.bridge:Hide()
    end
    frame.blessings={}
    for _,blessing in ipairs(frameBlessings(spec)) do
        frame.blessings[blessing.key]=createBlessing(frame,spec,blessing)
    end
    frame:SetScript("OnDragStart",function() self:StartUnitFrameDrag(frame) end)
    frame:SetScript("OnDragStop",function() self:FinishUnitFrameDrag() end)
    frame:SetScript("OnEnter",function() self:ShowUnitFrameStats(frame) end)
    frame:SetScript("OnLeave",function() self:HideUnitFrameStats(frame) end)
    if not sample then
        local resources=CreateFrame("Frame",nil,frame)
        frame.resourceEvents=resources
        local scoped={}
        frame.scopedUnitEvents=scoped
        for _,event in ipairs(resourceEvents) do scoped[event]=watchUnitEvent(resources,event,spec.unit) end
        if spec.unit=="player" then
            for _,event in ipairs({"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_STOP",
                "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED"}) do scoped[event]=watchUnitEvent(resources,event,"player") end
            local casts=CreateFrame("Frame",nil,frame)
            frame.manaRuleEvents=casts
            local scopedCast={}
            for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_START","UNIT_SPELLCAST_SUCCEEDED",
                "UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED"}) do scopedCast[event]=watchUnitEvent(casts,event,"player") end
            casts:SetScript("OnEvent",function(_,event,unit,...)
                if scopedCast[event] or (self:Readable(unit) and unit=="player") then self:HandleManaRuleCastEvent(event,unit,...) end
            end)
        end
        scoped.UNIT_AURA=watchUnitEvent(resources,"UNIT_AURA",spec.unit)
        resources:SetScript("OnEvent",function(_,event,unit,info)
            -- RegisterUnitEvent already matched the unit. Use the card's own
            -- token, since the event payload may be opaque in combat.
            if not scoped[event] and (not self:Readable(unit) or unit~=spec.unit) then return end
            local auras=event=="UNIT_AURA"
            if auras and frame.enabled then self:NoteUnitFrameAuraChange(frame,info) end
            self:UpdateUnitFrame(spec.unit,auras,false)
            if auras and frame.enabled then self:UpdateUnitFrameBlessings(frame) end
        end)
        frame:SetScript("OnShow",function()
            self:UpdateUnitFrame(spec.unit,true,true)
            if frame.castBar then self:RefreshUnitFrameCastBar(frame) end
            if not spec.raid then self:UpdateUnitFrameBridges() end
            self:UpdateUnitFrameBlessings(frame)
        end)
    end
    frame:SetScript("OnHide",function()
        self:HideUnitFrameStats(frame)
        if frame.castBar then self:ClearUnitFrameCastBar(frame) end
        if not spec.raid then self:UpdateUnitFrameBridges() end
    end)
    frame:Hide()
    return frame
end

local function addFrameDisplays(self,frame)
    local function add(create)
        local ok,err=pcall(create,self,frame)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
    add(self.CreateUnitFramePredictions)
    if frame.spec.unit=="player" then add(self.CreateManaRuleBar) end
end

local function position(frame, x, y, scale)
    frame:SetScale(scale)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",x/scale,y/scale)
end

local function savedPosition(self, value)
    return type(value)=="table" and self:Number(value.x) and self:Number(value.y)
end

local function followsHUD(self, spec)
    return not spec.party and (self.db[spec.option] or self.unitFramePreview)
end

function P:ShiftHUDLinkedUnitPositions(dx,dy)
    local positions=self.db.unitFramePositions
    if type(positions)~="table" then return end
    for _,spec in ipairs(specs) do
        local saved=positions[spec.unit]
        if followsHUD(self,spec) and savedPosition(self,saved) then
            saved.x,saved.y=saved.x+dx,saved.y+dy
        end
    end
end

local function countParty(self)
    local count=0
    for index=1,4 do
        if self:Call(UnitExists,"party"..index)==true then count=index end
    end
    return math.max(1,count)
end

local function positionRaidSets(self,dockedOnly)
    if not (self.unitFrameRaidHandle or self.unitFrameRaidSampleHandle) then return end
    local layout=self:EffectiveRaidFrameLayout()
    local layoutChanged=layout~=self.liveRaidLayout
    self.liveRaidLayout=layout
    self:LayoutRaidFrames(self.unitFrames,layout,self.unitFrameRaidHandle,position,dockedOnly and not layoutChanged)
    if self.unitFrameRaidHandle then
        local visible=not self.db.unitFramesLocked and not self.unitFramePreview
            and self:Call(IsInRaid)==true and self:HasRaidFrameReplacement()
        self.unitFrameRaidHandle:SetShown(visible)
        self.unitFrameRaidHandle:EnableMouse(visible)
        if visible then self.unitFrameRaidHandle.label:SetText("Raid "..layout.." layout · Drag to move") end
    end
    local preview=self.unitFramePreview and self.unitFramePreviewLayout
    local showing=preview=="20" or preview=="40"
    if self.unitFrameRaidSampleHandle then
        self.unitFrameRaidSampleHandle:SetShown(showing)
        if showing then
            self.unitFrameRaidSampleHandle.label:SetText("Raid "..preview.." layout · Drag to move")
            self:LayoutRaidFrames(self.unitFrameRaidSamples,preview,self.unitFrameRaidSampleHandle,position,dockedOnly)
        end
    end
end

function P:PositionUnitFrames(dockedOnly)
    if not self.unitFrames or not self.frame or InCombatLockdown() then return end
    local drag=self.unitFrameDrag
    local movingParty=drag and drag.partyGroup
    if not (dockedOnly and (self.draggingHUD or movingParty)) then positionRaidSets(self,dockedOnly) end
    local x,y,ratio=self:LayoutFrameCenter(self.frame)
    if not x then return end
    local width=self:Call(UIParent.GetWidth,UIParent)
    local hasWidth=self:Number(width) and width>0
    local left=(self.layout.width/2+gap)*ratio
    local halfRoom=hasWidth and width/2-8
    local fitting=halfRoom and (halfRoom-left)/258 or ratio
    local compactDock=fitting<.64*ratio
    local frameScale=ratio
    if compactDock then
        frameScale=math.max(.45,math.min(ratio,(width-16)/(4*170+3*partyGap)))
    else frameScale=math.min(ratio,fitting) end
    local pairY=compactDock and -82 or 0
    local totClearance=self:UnitFrameAuraClearance(specs[3])
    local partyClearance=self:UnitFrameAuraClearance(specs[4])
    local targetCastClearance=self:UnitFrameCastClearance(specs[2])
    local totCastClearance=self:UnitFrameCastClearance(specs[3])
    local sideSlots=0
    for _, blessing in ipairs(playerBlessings) do
        if self.db[blessing.option] then sideSlots=sideSlots+1 end
    end
    local stackRadius=sideSlots>0 and (sideActionSize+(sideSlots-1)*sideActionPitch)/2 or 0
    local targetRadius, totRadius, partyRadius=specs[2].height/2,specs[3].height/2,specs[4].height/2
    local targetTargetY=-79-totClearance-targetCastClearance
    if compactDock then
        local notesHeight=self.notesCard and self.notesCard:GetHeight() or 0
        local notesDepth=self.layout.height/2+8+notesHeight
        local primaryClearance=math.max(self:UnitFrameAuraClearance(specs[1]),self:UnitFrameAuraClearance(specs[2]))
        local pairTop=math.max(targetRadius+primaryClearance,stackRadius)
        pairY=math.min(pairY,-math.ceil(notesDepth+pairTop+sideActionGap))
        local step=math.max(48+totClearance,math.ceil(targetRadius+stackRadius+sideActionGap))
        targetTargetY=pairY-step-targetCastClearance
    end
    local partyStep=math.max(compactDock and 47 or 48,math.ceil(math.max(totRadius,stackRadius)+partyRadius+sideActionGap))
    local rowY=targetTargetY-partyStep-partyClearance-totCastClearance
    local pairX=compactDock and 0 or left
    local grouped=self.db.unitFramePartyGrouped~=false
    local groupPosition=self.db.unitFramePartyPosition
    local groupDetached=grouped and savedPosition(self,groupPosition)
    local partyX=groupDetached and groupPosition.x or x
    local partyY=groupDetached and groupPosition.y or y+rowY*ratio
    if movingParty then partyX,partyY=drag.currentX or drag.x,drag.currentY or drag.y end
    if grouped then
        local halfWidth=(4*specs[4].width+3*partyGap)*frameScale/2
        local xLimit=hasWidth and width/2-halfWidth-4
        local minX,maxX,minY,maxY
        if xLimit and xLimit>=0 then
            minX,maxX=-xLimit,xLimit
            partyX=math.max(minX,math.min(maxX,partyX))
        end
        local screenHeight=self:Call(UIParent.GetHeight,UIParent)
        if self:Number(screenHeight) and screenHeight>0 then
            local actionRoom=self.db.unitFramePartyActions and sideActionSize+sideActionGap or 0
            minY=-screenHeight/2+(partyRadius+actionRoom)*frameScale+4
            maxY=screenHeight/2-(partyRadius+partyClearance)*frameScale-4
            if minY<=maxY then partyY=math.max(minY,math.min(maxY,partyY))
            else minY,maxY=nil,nil end
        end
        if movingParty then
            drag.appliedX,drag.appliedY=partyX,partyY
            drag.minX,drag.maxX,drag.minY,drag.maxY=minX,maxX,minY,maxY
        end
    end
    local origin=self.hudDragOrigin
    local function placeSet(frames, partyCount)
        if not frames then return end
        for _,spec in ipairs(specs) do
            local frame=frames[spec.unit]
            local partyGrouped=grouped and spec.party~=nil
            if frame and (not movingParty or partyGrouped) and (not drag or drag.frame~=frame or movingParty) then
                local saved=self.db.unitFramePositions and self.db.unitFramePositions[spec.unit]
                local detached=savedPosition(self,saved)
                local offsetX=spec.side*(pairX+spec.width*frameScale/2)
                local offsetY=pairY*ratio
                if compactDock then offsetX=spec.side*((212+gap)/2)*frameScale end
                if spec.unit=="targettarget" then
                    offsetY=targetTargetY*ratio
                    if compactDock then offsetX=(212+gap)/2*frameScale end
                elseif spec.party then
                    local slots=partyGrouped and 4 or partyCount
                    offsetX=(spec.party-(slots+1)/2)*(spec.width+partyGap)*frameScale
                    offsetY=rowY*ratio
                end
                local movingLinked=detached and origin and followsHUD(self,spec)
                if partyGrouped then
                    if not dockedOnly or not groupDetached or movingParty then
                        position(frame,partyX+offsetX,partyY,frameScale)
                    end
                    frame.partyGroupX,frame.partyGroupY=partyX,partyY
                    frame.docked=not groupDetached and not movingParty
                elseif not detached then
                    position(frame,x+offsetX,y+offsetY,frameScale)
                    frame.docked=true
                elseif not dockedOnly or movingLinked then
                    local scale=self:Number(saved.scale) and math.max(.45,math.min(1.5,saved.scale)) or frameScale
                    local dx,dy=0,0
                    if movingLinked then dx,dy=x-origin.x,y-origin.y end
                    position(frame,saved.x+dx,saved.y+dy,scale)
                    frame.docked=false
                else
                    frame.docked=false
                end
                frame.partyGrouped=partyGrouped
                if spec.bridge then
                    local length=(gap-6)*ratio
                    local inner=spec.side==-1 and "RIGHT" or "LEFT"
                    local outer=spec.side==-1 and "LEFT" or "RIGHT"
                    local height=(self.layout.height/2+self.layout.y)*ratio/frameScale
                    frame.railLinked=not compactDock
                    frame.bridge:ClearAllPoints()
                    frame.bridge:SetPoint(outer,frame,inner,0,height)
                    frame.bridge:SetWidth(length/frameScale)
                end
            end
        end
    end
    placeSet(self.unitFrames,countParty(self))
    placeSet(self.unitFrameSamples,4)
    local active=self.unitFramePreview and self.unitFrameSamples or self.unitFrames
    local usesSideDocks=false
    for _,unit in ipairs({"player","target"}) do
        local frame=active[unit]
        if frame and frame.docked and (self.unitFramePreview or frame.enabled) then usesSideDocks=true end
    end
    if not movingParty and self.PositionRescueDock then self:PositionRescueDock(usesSideDocks and not compactDock) end
    self:UpdateUnitFrameBridges()
end

function P:UpdateUnitFrameBridges()
    local function updateSet(frames)
        if not frames then return end
        for _,frame in pairs(frames) do
            if frame.bridge then
                local party=frame.spec.party
                local neighbor=party and frames["party"..(party-1)]
                local dragged=self.unitFrameDrag and self.unitFrameDrag.frame
                local linked
                if party then linked=frame.partyGrouped and neighbor and neighbor.partyGrouped and neighbor:IsShown()
                else linked=self.db.unitFrameArtwork~=false and frame.docked and frame~=dragged and frame.railLinked end
                frame.bridge:SetShown(not not linked)
            end
        end
    end
    updateSet(self.unitFrames)
    updateSet(self.unitFrameSamples)
end

local function cursorInParent(self)
    if type(GetCursorPosition)~="function" then return end
    local ok,x,y=pcall(GetCursorPosition)
    local scale=self:Call(UIParent.GetEffectiveScale,UIParent)
    if ok and self:Number(x) and self:Number(y) and self:Number(scale) and scale>0 then return x/scale,y/scale end
end

function P:StartUnitFrameDrag(frame)
    if InCombatLockdown() or (self.db.unitFramesLocked and not frame.isSample) then return end
    local x,y,scale=self:LayoutFrameCenter(frame)
    local cursorX,cursorY=cursorInParent(self)
    if not x or not cursorX then return end
    local partyGroup=frame.spec and frame.spec.party and frame.partyGrouped
    if partyGroup then x,y=frame.partyGroupX,frame.partyGroupY end
    self.unitFrameDrag={frame=frame,x=x,y=y,scale=scale,cursorX=cursorX,cursorY=cursorY,
        raidLayout=frame.raidLayout,partyGroup=partyGroup}
    self:UpdateUnitFrameBridges()
end

function P:FinishUnitFrameDrag(discard)
    local drag=self.unitFrameDrag
    if not drag then return end
    self.unitFrameDrag=nil
    if InCombatLockdown() then return end
    local x,y
    if drag.frame.isRaidHandle or drag.partyGroup then x,y=drag.appliedX or drag.x,drag.appliedY or drag.y
    else x,y=self:LayoutFrameCenter(drag.frame) end
    if not discard and x then
        x,y=self:SnapLayoutPoint(x,y,drag.minX,drag.maxX,drag.minY,drag.maxY)
        if drag.raidLayout then
            local positions=self:RaidFramePositions(drag.raidLayout,true)
            local key=drag.frame.isRaidHandle and "anchor" or drag.frame.spec.unit
            positions[key]={x=x,y=y,scale=drag.scale}
        elseif drag.partyGroup then
            self.db.unitFramePartyPosition={x=x,y=y,space="UIParent"}
        else
            self.db.unitFramePositions=self.db.unitFramePositions or {}
            self.db.unitFramePositions[drag.frame.spec.unit]={x=x,y=y,scale=drag.scale}
        end
    end
    self:PositionUnitFrames()
end

function P:ResetUnitFramePositions(layout)
    self:FinishUnitFrameDrag(true)
    if layout=="20" or layout=="40" then
        local positions=self:RaidFramePositions(layout,true)
        for key in pairs(positions) do positions[key]=nil end
    elseif layout=="party" or layout=="solo" then
        local resetParty=layout=="party"
        if resetParty then self.db.unitFramePartyPosition=nil end
        for _,spec in ipairs(specs) do
            if resetParty==(spec.party~=nil) then self.db.unitFramePositions[spec.unit]=nil end
        end
    else
        self.db.unitFramePositions={}
        self.db.unitFramePartyPosition=nil
    end
    self:PositionUnitFrames()
end

local function spellAction(self, blessing)
    for _,id in ipairs(blessing.ids) do
        if self:IsKnownSpell(id)==true then return id end
    end
end

local function placeBlessing(button, frame, slot, slots)
    button:ClearAllPoints()
    if frame.spec.raid then
        button:SetPoint("TOP",frame,"BOTTOM",(slot-(slots+1)/2)*25,-4)
    elseif frame.spec.party then
        button:SetPoint("TOP",frame,"BOTTOM",(slot-(slots+1)/2)*23,-4)
    else
        local side=frame.spec.side
        local edge=side==-1 and "LEFT" or "RIGHT"
        local opposite=side==-1 and "RIGHT" or "LEFT"
        button:SetPoint(opposite,frame,edge,side*sideActionGap,((slots+1)/2-slot)*sideActionPitch)
    end
end

local function createBlessingCooldown(button)
    local cooldown=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate")
    cooldown:SetAllPoints(button.icon)
    cooldown:EnableMouse(false)
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(false) end
    if cooldown.SetDrawEdge then cooldown:SetDrawEdge(false) end
    if cooldown.SetDrawBling then cooldown:SetDrawBling(false) end
    button.cooldown=cooldown
end

local function configureImmunityCancel(self,button,spellID)
    local baseID
    if spellID==642 or spellID==1020 then
        baseID=642
    elseif spellID then
        baseID=498
    end
    local name=baseID and self:Field(self:SpellInfo(baseID),"name")
    local canCancel=type(name)=="string" and name~=""
    button:SetAttribute("type2",canCancel and "cancelaura" or nil)
    button:SetAttribute("spell2",canCancel and name or nil)
    if canCancel then button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    else button:RegisterForClicks("LeftButtonUp") end
    button.cancelImmunity=canCancel
end

local function configureFrame(self, frame, enabled, actions)
    local spec=frame.spec
    local unit=spec.unit
    local rule=(spec.party and "[group:raid] hide; " or "").."[@"..unit..(spec.raid and ",group:raid" or "")
        ..",exists] show; hide"
    if self.unitFramePreview then rule="[nocombat] hide; "..rule end
    frame.enabled=enabled
    local slot=0
    local slots=0
    local ordered=frameBlessings(spec)
    for _,blessing in ipairs(ordered) do
        if actions[blessing.key] then slots=slots+1 end
    end
    for _,blessing in ipairs(ordered) do
        local button=frame.blessings[blessing.key]
        local spellID=enabled and actions[blessing.key] or nil
        if button.spellID~=spellID then
            -- Only the native help remapping has a cast action. If a target
            -- changes before its visibility rule settles, the raw click does nothing.
            button:SetAttribute("*type-ptkBlessing",spellID and "spell" or nil)
            button:SetAttribute("*spell-ptkBlessing",spellID)
            if blessing==divineProtection then configureImmunityCancel(self,button,spellID) end
            button.spellID=spellID
        end
        local info=spellID and self:SpellInfo(spellID)
        button.spellName=info and info.name
        if spellID then
            if not button.cooldown then createBlessingCooldown(button) end
            button.icon:SetTexture(info and info.iconID or blessing.icon)
            slot=slot+1
            placeBlessing(button,frame,slot,slots)
        end
        -- The native driver reacts to target changes during combat. Only the
        -- helpbutton remap casts, so a hostile unit cannot dispatch a spell.
        setVisibility(button,spellID and ("[@"..unit..",harm] hide; [@"..unit..",help,nodead] show; hide") or nil)
    end
    setVisibility(frame,enabled and rule or nil)
    if unit=="player" and enabled and not self.unitFramePreview and not frame:IsShown() then frame:Show() end
    frame.liveConfigured=enabled
    if self.unitFramePreview or not enabled then frame:Hide() end
end

local function registerClique(frame)
    -- Clique imports this conventional registry on load. Register only each
    -- health surface once; the fast-action buttons retain their own click.
    local registry=ClickCastFrames
    if type(registry)~="table" then registry={};ClickCastFrames=registry end
    if frame.clickRegistry~=registry then
        local ok=pcall(function() registry[frame]=true end)
        if ok then frame.clickRegistry=registry end
    end
end

local function identifyDispel(self, frame, effects, now)
    local inCombat=InCombatLockdown()
    local generic
    for _,aura in ipairs(effects) do
        local instance=self:Field(aura,"auraInstanceID")
        local removed=frame.removedAuras and self:Number(instance) and frame.removedAuras[instance]
        if not removed or removed<=now then
            local kind=self:FilteredDispelCue(aura,now,inCombat)
            if kind and kind~="Debuff" then return kind end
            generic=kind or generic
        end
    end
    return generic
end

local function hasForbearance(self, unit)
    local api=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for index=1,255 do
        local aura=self:Call(api,unit,index,"HARMFUL")
        if type(aura)~="table" then return false end
        if self:Field(aura,"spellId")==25771 and not self:AurasRestricted(25771) then return true end
    end
    return false
end

local function refreshFrameAuras(self,frame,now)
    local unit,friendly,status=frame.spec.unit,frame.auraFriendly,frame.auraStatus
    local bop,protection=frame.blessings.bop,frame.blessings.divineProtection
    local locked=(bop.spellID or (protection and protection.spellID)) and friendly and not status
        and hasForbearance(self,unit)
    bop.blocked=not not (bop.spellID and locked)
    if protection then
        protection.blocked=not not (protection.spellID and (locked or self:ForbearanceActive(now)))
    end
    local buffs,debuffs=self:UnitFrameAuraModes(frame.spec)
    local effects=(debuffs~="off" or unit=="player") and friendly and not status and self.cleanseSpell
        and self:ReadUnitFrameAuras(unit,"HARMFUL|RAID")
    self:UpdateUnitFrameDispel(frame,effects and identifyDispel(self,frame,effects,now))
    if buffs~="off" or debuffs~="off" or frame.auraBadges then
        self:UpdateUnitFrameAuras(frame,now,friendly,status,effects)
    end
    frame.lastAuraScan=now
end

local function displayName(self, name, surname, player)
    if not self:Readable(name) or type(name)~="string" then return end
    if not player or name==UNKNOWNOBJECT or name==UNKNOWN then return name end
    if self.db.unitFrameSurnames==false then return name:match("^%S+") or name end
    -- Forever can return the surname separately or inside the first result.
    if self:Readable(surname) and type(surname)=="string" and surname~="" and not name:find("%s") then
        return name.." "..surname
    end
    return name
end

function P:UpdateUnitFrame(unit, updateAuras, reset)
    local frame=self.unitFrames and self.unitFrames[unit]
    if not frame or not frame.enabled then return end
    local canAssist=self:Call(UnitCanAssist,"player",unit)
    local member=frame.spec.party or frame.spec.raid
    local friendly=unit=="player" or canAssist==true or (canAssist==nil and member~=nil)
    local playerUnit=unit=="player" or member~=nil or self:Call(UnitIsPlayer,unit)==true
    local offline=playerUnit and self:Call(UnitIsConnected,unit)==false
    local dead=self:Call(UnitIsDeadOrGhost,unit)==true
    local status=offline and "Offline" or dead and "Dead" or nil
    local named,name,surname=pcall(UnitName,unit)
    if named then name=displayName(self,name,surname,playerUnit) else name=nil end
    local auraChanged=frame.auraStatus~=status or frame.auraFriendly~=friendly
    frame.auraStatus,frame.auraFriendly=status,friendly
    if updateAuras or auraChanged then refreshFrameAuras(self,frame,GetTime()) end
    self:PaintUnitFrameDisplay(frame,name,status,reset)
end

local function paintSample(self,frame,data)
    local spec=frame.spec
    local _,debuffs=self:UnitFrameAuraModes(spec)
    self:UpdateUnitFrameDispel(frame,(spec.unit=="player" or debuffs~="off") and not data.status and data.dispel)
    self:PaintUnitFrameDisplay(frame,displayName(self,data.name,data.surname,data.surname~=nil),data.status,true,data)
    self:PrepareUnitFrameAuras(frame)
    self:UpdateUnitFrameAuras(frame,GetTime(),true,data.status)
    local slot,slots=0,0
    local ordered=frameBlessings(spec)
    for _,blessing in ipairs(ordered) do
        if sampleBlessingEnabled(self,spec,blessing) then slots=slots+1 end
    end
    for _,blessing in ipairs(ordered) do
        local button=frame.blessings[blessing.key]
        local show=not data.status and sampleBlessingEnabled(self,spec,blessing)
        if show then
            if blessing.optIn or blessing==divineProtection then
                local info=self:SpellInfo(spellAction(self,blessing) or blessing.ids[#blessing.ids])
                button.spellName=info and info.name
                button.icon:SetTexture(info and info.iconID or blessing.icon)
            end
            slot=slot+1
            placeBlessing(button,frame,slot,slots)
        end
        button:SetShown(not not show)
    end
end

local function updateSamples(self)
    if not self.unitFramePreview then return end
    local raidCount=tonumber(self.unitFramePreviewLayout)
    local showParty=self.unitFramePreviewLayout=="party"
    for _,spec in ipairs(specs) do
        local frame=self.unitFrameSamples[spec.unit]
        if showParty or not spec.party then
            paintSample(self,frame,samples[spec.unit])
            if spec.unit=="target" or spec.unit=="targettarget" then self:ConfigureUnitFrameCastBar(frame) end
        end
    end
    if raidCount then
        for index=1,raidCount do
            local spec=self.raidFrameSpecs[index]
            paintSample(self,self.unitFrameRaidSamples[spec.unit],self:RaidFrameSample(index))
        end
    end
end

function P:RefreshUnitFrameText()
    for unit in pairs(self.unitFrames or {}) do self:UpdateUnitFrame(unit,false,true) end
    updateSamples(self)
end

function P:SetUnitFramePreview(enabled, layout)
    enabled=not not enabled
    layout=(layout=="20" or layout=="40" or layout=="solo") and layout or "party"
    if enabled and InCombatLockdown() then return false,"combat" end
    if not self.frame or not self.isPaladin then return false,"unavailable" end
    if (self.unitFramePreview or false)==enabled
        and (not enabled or self.unitFramePreviewLayout==layout) then return true end
    if enabled then self:InitializeUnitFrames() end
    self:FinishUnitFrameDrag(true)
    if enabled and not self.unitFrameSamples then
        self.unitFrameSamples={}
        for _,spec in ipairs(specs) do
            local frame=createFrame(self,spec,true)
            self.unitFrameSamples[spec.unit]=frame
            addFrameDisplays(self,frame)
        end
        self:CreateUnitFramePreviewToolbar()
    end
    if enabled and tonumber(layout) and not self.unitFrameRaidSamples then
        self.unitFrameRaidSamples={}
        self.unitFrameRaidSampleHandle=self:CreateRaidFrameHandle(true)
        for _,spec in ipairs(self.raidFrameSpecs) do
            local frame=createFrame(self,spec,true)
            self.unitFrameRaidSamples[spec.unit]=frame
            addFrameDisplays(self,frame)
        end
    end
    self.unitFramePreview=enabled
    self.unitFramePreviewLayout=enabled and layout or nil
    if not enabled then
        if self.unitFramePreviewToolbar then
            self.unitFramePreviewExit:Hide()
            self.unitFramePreviewToolbar:Hide()
        end
        if self.unitFrameRaidSampleHandle then self.unitFrameRaidSampleHandle:Hide() end
        for _,frame in pairs(self.unitFrameSamples or {}) do frame:Hide() end
        for _,frame in pairs(self.unitFrameRaidSamples or {}) do frame:Hide() end
    end
    if not InCombatLockdown() then self:RefreshUnitFrames() end
    if not enabled then self:RefreshPlayerCastBarPreview() end
    if enabled then
        self.unitFramePreviewToolbar:Show()
        self.unitFramePreviewExit:Show()
        self:SyncUnitFramePreviewToolbar()
        for _,frame in pairs(self.unitFrameSamples) do frame:SetShown(layout=="party" or not frame.spec.party) end
        local raidCount=tonumber(layout) or 0
        for _,frame in pairs(self.unitFrameRaidSamples or {}) do frame:SetShown(frame.spec.raid<=raidCount) end
        self:UpdateUnitFrameBridges()
    end
    self:SyncSettings()
    return true
end

function P:ToggleUnitFramePreview(layout)
    local enabled=not self.unitFramePreview or (layout~=nil and self.unitFramePreviewLayout~=layout)
    local ok,reason=self:SetUnitFramePreview(enabled,layout)
    if not ok then
        self:Print(reason=="combat" and "Unit frame preview is available out of combat."
            or "Unit frame preview could not start because the TankKit HUD is unavailable.")
    end
end

local function blessingCooldown(self,id)
    local state={}
    state.remaining,state.start,state.duration=self:ReadCooldown(id)
    local native=C_Spell and C_Spell.GetSpellCooldownDuration
    if type(native)=="function" then
        local ok,duration=pcall(native,id,true)
        if ok then state.native=duration end
    end
    return state
end

local function paintBlessingCooldown(button,state)
    local cooldown=button.cooldown
    if not cooldown or button.cooldownState==state then return end
    button.cooldownState=state
    if state and type(state.native)~="nil" and cooldown.SetCooldownFromDurationObject
        and pcall(cooldown.SetCooldownFromDurationObject,cooldown,state.native,true) then return end
    if state and state.remaining and state.remaining>0 and cooldown.SetCooldown then
        pcall(cooldown.SetCooldown,cooldown,state.start,state.duration)
    elseif cooldown.Clear then pcall(cooldown.Clear,cooldown) end
end

function P:UpdateUnitFrameBlessings(onlyFrame)
    if not self.unitFrames then return end
    if not onlyFrame or not self.unitFrameBlessingCooldowns then
        self.unitFrameBlessingCooldowns={}
        self.unitFrameBlessingExpiry=nil
    end
    local cooldowns=self.unitFrameBlessingCooldowns
    local function style(frame)
        if frame.enabled then
            for _,blessing in ipairs(frameBlessings(frame.spec)) do
                local button=frame.blessings[blessing.key]
                local id=button.spellID
                if id and not cooldowns[id] then
                    local state=blessingCooldown(self,id)
                    cooldowns[id]=state
                    if state.remaining and state.remaining>0 then
                        local expiry=state.start+state.duration
                        self.unitFrameBlessingExpiry=math.min(self.unitFrameBlessingExpiry or expiry,expiry)
                    end
                end
                local state=id and cooldowns[id]
                paintBlessingCooldown(button,state)
                local remaining=state and state.remaining
                local unavailable=button.blocked or (remaining and remaining>0)
                button.icon:SetDesaturated(not not unavailable)
                button.icon:SetAlpha(unavailable and .55 or 1)
            end
        end
    end
    if onlyFrame then style(onlyFrame)
    else for _,frame in pairs(self.unitFrames) do style(frame) end end
end

function P:RefreshUnitFrames()
    if not self.frame or not self.isPaladin then return end
    if InCombatLockdown() then self.unitLayoutPending=true;return end
    self:InitializeUnitFrames()
    if not self.unitFramePreview and (self.db.unitFramesLocked or not self.db.enabled) then
        self:FinishUnitFrameDrag(true)
    end
    local actions,partyActions,raidActions={},{},{}
    for _,blessing in ipairs(playerBlessings) do
        local solo=self.db[blessing.option]
        local group=not blessing.playerOnly and (not blessing.optIn or solo)
        local party=group and self.db.unitFrameParty and self.db.unitFramePartyActions
        local raid=group and self.db.unitFrameRaid and self.db.unitFrameRaidActions
        if solo or party or raid then
            local id=spellAction(self,blessing)
            if solo then actions[blessing.key]=id end
            if party then partyActions[blessing.key]=id end
            if raid then raidActions[blessing.key]=id end
        end
    end
    local anyEnabled=false
    local function configureSet(set, enabledActions)
        for _,spec in ipairs(set) do
            local enabled=not not (self.db.enabled and self.db[spec.option])
            anyEnabled=anyEnabled or enabled
            local frame=self.unitFrames[spec.unit]
            if not frame and enabled then
                frame=createFrame(self,spec)
                self.unitFrames[spec.unit]=frame
                addFrameDisplays(self,frame)
            end
            if frame then
                if enabled then self:PrepareUnitFrameAuras(frame) end
                configureFrame(self,frame,enabled,spec.party and partyActions or enabledActions)
                if spec.unit=="target" or spec.unit=="targettarget" then self:ConfigureUnitFrameCastBar(frame) end
                if not spec.raid or frame:IsVisible() then self:UpdateUnitFrame(spec.unit,true,true) end
            end
        end
    end
    configureSet(specs,actions)
    if self.db.enabled and self.db.unitFrameRaid and not self.unitFrameRaidHandle then
        self.unitFrameRaidHandle=self:CreateRaidFrameHandle(false)
    end
    if self.unitFrameRaidHandle then configureSet(self.raidFrameSpecs,raidActions) end
    self:RefreshRaidFrameTarget()
    self.unitFramesActive=anyEnabled
    self:PositionUnitFrames()
    self:UpdateUnitFrameBlessings()
    updateSamples(self)
    self:RenderManaRule(GetTime())
    self:RefreshBlizzardUnitFrames()
    for _,frame in pairs(self.unitFrames) do
        if frame.liveConfigured then registerClique(frame) end
    end
end

local function refreshAll(self, updateAuras)
    for unit,frame in pairs(self.unitFrames) do
        if not frame.spec.raid or frame:IsVisible() then self:UpdateUnitFrame(unit,updateAuras,true) end
    end
    self:RefreshRaidFrameTarget()
    self:UpdateUnitFrameBridges()
    self:UpdateUnitFrameBlessings()
end

function P:InitializeUnitFrames()
    if self.unitFrameEvents or not self.isPaladin then return end
    self.unitFrames={}
    local events=CreateFrame("Frame",nil,UIParent)
    -- Individual unit/spell notifications are supplemental to the controller's
    -- polling and lifecycle events. Registration failure must not abort setup.
    for event in pairs(unitEvents) do pcall(events.RegisterEvent,events,event) end
    for event in pairs(actionEvents) do pcall(events.RegisterEvent,events,event) end
    for event in pairs(worldEvents) do pcall(events.RegisterEvent,events,event) end
    for event in pairs(roleEvents) do pcall(events.RegisterEvent,events,event) end
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    pcall(events.RegisterEvent,events,"DISPLAY_SIZE_CHANGED")
    pcall(events.RegisterEvent,events,"UI_SCALE_CHANGED")
    pcall(events.RegisterEvent,events,"SPELL_UPDATE_COOLDOWN")
    pcall(events.RegisterEvent,events,"PLAYER_PVP_FLAG_CHANGED")
    local nextTargetCheck,nextResourceRefresh,nextAuraTick,nextAuraWork=0,0,0,0
    local raidAuraBucket=0
    events:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_REGEN_DISABLED" then
            nextResourceRefresh=0
            if self.unitFrameRaidHandle then self.unitFrameRaidHandle:Hide() end
            if self.unitFramePreview then self:SetUnitFramePreview(false)
            else self:FinishUnitFrameDrag(true) end
        elseif event=="PLAYER_REGEN_ENABLED" or actionEvents[event] then
            self:RefreshUnitFrames()
            if InCombatLockdown() then refreshAll(self,true) end
        elseif not (self.unitFramesActive or self.unitFramePreview) then return
        elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then self:PositionUnitFrames()
        elseif event=="SPELL_UPDATE_COOLDOWN" then self:UpdateUnitFrameBlessings()
        elseif event=="PLAYER_PVP_FLAG_CHANGED" then self:UpdateUnitFrame("player",false,false)
        elseif worldEvents[event] then
            self:PositionUnitFrames(true)
            refreshAll(self,true)
            if event=="PLAYER_ENTERING_WORLD" then
                self:RetargetUnitFrameCastBar(self.unitFrames.target)
                self:RetargetUnitFrameCastBar(self.unitFrames.targettarget)
            end
        elseif roleEvents[event] then
            if self.db.unitFrameRaidSort=="role" then self:PositionUnitFrames(true) end
            for token,frame in pairs(self.unitFrames) do
                if not frame.spec.raid or frame:IsVisible() then self:UpdateUnitFrame(token,false,true) end
            end
        elseif event=="PLAYER_TARGET_CHANGED" then
            self:RefreshRaidFrameTarget()
            self:UpdateUnitFrame("target",true,true)
            self:UpdateUnitFrame("targettarget",true,true)
            self:RetargetUnitFrameCastBar(self.unitFrames.target)
            self:RetargetUnitFrameCastBar(self.unitFrames.targettarget)
            self:UpdateUnitFrameBridges()
            self:UpdateUnitFrameBlessings()
        elseif unitEvents[event] and self:Readable(unit) and type(unit)=="string" then
            if event=="UNIT_TARGET" and (unit=="target" or self:Call(UnitIsUnit,unit,"target")==true) then
                self:UpdateUnitFrame("targettarget",true,true)
                self:RetargetUnitFrameCastBar(self.unitFrames.targettarget)
                self:UpdateUnitFrameBlessings()
            elseif event~="UNIT_TARGET" then
                local auras=event=="UNIT_AURA" or event=="UNIT_FLAGS" or event=="UNIT_CONNECTION" or event=="UNIT_FACTION"
                for _,spec in ipairs(specs) do
                    local token=spec.unit
                    local frame=self.unitFrames[token]
                    if frame and frame.enabled and (token==unit or self:Call(UnitIsUnit,token,unit)==true) then
                        self:UpdateUnitFrame(token,auras,false)
                        if auras then self:UpdateUnitFrameBlessings(frame) end
                    end
                end
                local raidFrame=self.unitFrames[unit]
                if raidFrame and raidFrame.spec.raid and raidFrame.enabled and raidFrame.scopedUnitEvents[event]==nil then
                    self:UpdateUnitFrame(unit,auras,false)
                    if auras then self:UpdateUnitFrameBlessings(raidFrame) end
                end
            end
        end
    end)
    events:SetScript("OnUpdate",function()
        if not (self.unitFramesActive or self.unitFramePreview) then return end
        local now=GetTime()
        local inCombat=InCombatLockdown()
        if inCombat and self.unitFramePreview then self:SetUnitFramePreview(false) end
        if self.unitFrameBlessingExpiry and now>=self.unitFrameBlessingExpiry then self:UpdateUnitFrameBlessings() end
        local tot=self.unitFrames.targettarget
        if tot and tot.enabled and now>=nextTargetCheck then
            nextTargetCheck=now+.25
            local guid=self:Call(UnitGUID,"targettarget")
            local changed=guid~=tot.lastGuid
            tot.lastGuid=guid
            local unknown=not guid and self:Call(UnitExists,"targettarget")==true
            self:UpdateUnitFrame("targettarget",changed or unknown,changed)
            if changed and tot.castBar then
                self:RetargetUnitFrameCastBar(tot)
            end
            if changed or unknown then self:UpdateUnitFrameBlessings() end
        end
        self:PollUnitFrameCastBars(now)
        if not self.unitFramePreview and now>=nextResourceRefresh then
            nextResourceRefresh=now+(inCombat and .1 or .25)
            for _,spec in ipairs(specs) do
                local frame=self.unitFrames[spec.unit]
                if frame and frame.enabled and (spec.unit=="player" or frame:IsVisible()) then
                    self:UpdateUnitFrame(spec.unit,false,false)
                end
            end
        end
        if now>=nextAuraWork then
            nextAuraWork=now+.05
            local pollAuras=now>=nextAuraTick
            if pollAuras then nextAuraTick=now+.25;raidAuraBucket=(raidAuraBucket+1)%5 end
            for token,frame in pairs(self.unitFrames) do
                local queued=frame.nextAuraScan and now>=frame.nextAuraScan
                if (queued or pollAuras) and frame.enabled and (token=="player" or frame:IsVisible()) then
                    local buffs,debuffs=self:UnitFrameAuraModes(frame.spec)
                    local hasAuras=buffs~="off" or debuffs~="off"
                    local raid=frame.spec.raid
                    -- Spread missed-event checks across ticks. A scoped aura
                    -- event still updates its own card immediately.
                    local reconcile=raid and raid%5==raidAuraBucket and now-(frame.lastAuraScan or 0)>=1
                    if queued or (hasAuras and (not raid or reconcile or not self:UpdateUnitAuraTimes(frame,now))) then
                        frame.nextAuraScan=nil
                        refreshFrameAuras(self,frame,now)
                    end
                end
            end
        end
        self:RenderManaRule(now)
        if not (self.unitFrameDrag or self.draggingHUD) or InCombatLockdown() then return end
        local drag=self.unitFrameDrag
        if drag then
            local x,y=cursorInParent(self)
            if x then
                local newX,newY=drag.x+x-drag.cursorX,drag.y+y-drag.cursorY
                if drag.frame.isRaidHandle then
                    drag.currentX,drag.currentY=newX,newY
                    positionRaidSets(self,false)
                elseif drag.partyGroup then
                    drag.currentX,drag.currentY=newX,newY
                    self:PositionUnitFrames(true)
                else position(drag.frame,newX,newY,drag.scale) end
            end
        elseif self.draggingHUD then self:PositionUnitFrames(true) end
    end)
    self.unitFrameEvents=events
end
