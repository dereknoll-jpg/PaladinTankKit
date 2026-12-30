local _,P=...
local skin=P.skin
local minimum={PRIEST=10,PALADIN=12,SHAMAN=12,DRUID=12}
local media="Interface\\AddOns\\PaladinTankKit\\Media\\"
local dockWidth, dockHeight = 38, 28
local statusHints={
    ["DI rescue is off"]="Disabled",["Divine Intervention is not learned"]="Spell not learned",
    ["Group required"]="Join a group",["Enable raid DI outside combat"]="Raid use disabled",
    ["No eligible living group member"]="No living recipient",["Unavailable while dead"]="You are dead",
    ["Group type changed; refresh outside combat"]="Set up outside combat",
    ["Recipient list refreshes outside combat"]="Set up outside combat",
    ["Recipient out of range"]="Out of range",["On cooldown"]="On cooldown",
    ["Unavailable: check reagent / spell requirements"]="Check reagent / requirements",
    ["Recipient offline; list refreshes after combat"]="Recipient offline",
}
local function safeName(value)
    return type(value)=="string" and #value>0 and #value<160 and not value:find("[%s%[%];,/\\|%c]")
end

function P:RescueIdentity(unit)
    if self:Call(UnitExists,unit)~=true or self:Call(UnitIsUnit,unit,"player")~=false then return end
    if type(UnitFullName)~="function" then return end
    local ok,name,realm=pcall(UnitFullName,unit)
    if not ok or not self:Readable(name) or not self:Readable(realm) or not safeName(name) then return end
    if realm==nil or realm=="" then realm=self:Call(GetNormalizedRealmName) end
    if not safeName(realm) then return end
    return name.."-"..realm,name
end

function P:BuildRescueCandidates()
    if InCombatLockdown() then return end
    local list={}
    local raid=self:Call(IsInRaid)
    if self:Call(IsInGroup)~=true or raid==nil or (raid and not self.db.diAllowRaid) then return list end
    for index=1,(raid and 40 or 4) do
        local unit=(raid and "raid" or "party")..index
        local identity,name=self:RescueIdentity(unit)
        local ok,_,class=pcall(UnitClass,unit)
        local level=self:Call(UnitLevel,unit)
        local healer=self:Call(UnitGroupRolesAssigned,unit)=="HEALER"
        if identity and ok and self:Readable(class) and minimum[class] and self:Number(level) and level>=minimum[class]
            and self:Call(UnitIsConnected,unit)==true
            and (not self.db.diHealersOnly or healer)
            and (not self.db.diPreferredOnly or identity==self.db.diPreferred) then
            list[#list+1]={identity=identity,name=name,class=class,healer=healer,unit=unit}
        end
    end
    table.sort(list,function(a,b)
        local ap,bp=a.identity==self.db.diPreferred,b.identity==self.db.diPreferred
        if ap~=bp then return ap end
        if a.healer~=b.healer then return a.healer end
        return a.unit<b.unit
    end)
    return list
end

function P:BuildRescueMacro(candidates,spell)
    if not self:Readable(spell) or type(spell)~="string" or #spell==0 or spell:find("[\r\n%[%];/\\|]") then return end
    local options={}
    local raid=self:Call(IsInRaid)==true
    if raid and not self.db.diAllowRaid then return end
    local prefix="/stopmacro [nogroup][dead]"..(not raid and "[group:raid]" or "").."\n/cast "
    local size=#prefix+#spell+1
    for _,entry in ipairs(candidates or {})do
        if not safeName(entry.identity) then return end
        local option="[@"..entry.identity..","..(raid and "raid" or "party")..",help,nodead]"
        if size+#option>1023 then break end
        options[#options+1]=option;size=size+#option
    end
    if #options==0 then return end
    -- No empty [] clause, current-target fallback, target command, /run or
    -- insecure cast. Names (not party slots) survive roster reordering safely.
    local macro=prefix..table.concat(options).." "..spell
    if #macro>1023 then return end
    return macro,#options
end

function P:RefreshRescue()
    if not self.rescueButton then return end
    if InCombatLockdown() then self.rescueDirty=true;self.rescueMembers=nil;self.rescueStateAt=nil;return end
    self.rescueDirty=nil
    local enabled=self.db.enabled and self.db.showDI and self:IsKnownSpell(19752)==true and self:IsForeverNotesClient()
    local info=self:SpellInfo(19752)
    local candidates=enabled and self:BuildRescueCandidates() or {}
    local macro,count
    if enabled and info then macro,count=self:BuildRescueMacro(candidates,info.name) end
    self.rescueTotal=#candidates
    if count then while #candidates>count do table.remove(candidates) end end
    self.rescueRaid=self:Call(IsInRaid)==true
    self.rescueCandidates=candidates
    self.rescueMembers={}
    for _,entry in ipairs(candidates)do self.rescueMembers[entry.identity]=entry.unit end
    self.rescueCompileError=nil
    if macro then
        local valid,reason=self:ValidateRescueMacro(macro,info.name,candidates)
        if not valid then macro=nil;self.rescueCompileError=reason end
    end
    self.rescueButton:SetAttribute("type1",macro and "macro" or nil)
    self.rescueButton:SetAttribute("macrotext1",macro)
    local showInGroup=self.db.showDI and self.db.enabled
    if showInGroup~=self.rescueGroupVisibility then
        if showInGroup then RegisterStateDriver(self.rescueButton,"visibility","[group] show; hide")
        elseif self.rescueGroupVisibility then UnregisterStateDriver(self.rescueButton,"visibility") end
        self.rescueGroupVisibility=showInGroup
    end
    self.rescueButton:SetShown(showInGroup and self:Call(IsInGroup)==true)
    self.rescueMacro=macro
    self.rescueStateAt=nil
end

function P:ValidateRescueMacro(macro,spell,candidates)
    if type(SecureCmdOptionParse)~="function" then return false,"Native secure condition parser unavailable" end
    -- Check the client's party conditional excludes self, then verify any
    -- currently selected recipient is explicitly in the prepared allowlist.
    local ok,selfResult=pcall(SecureCmdOptionParse,"[@player,party] PTK")
    if not ok or not self:Readable(selfResult) or selfResult~=nil then return false,"Native party-condition check failed" end
    local cast=macro:match("\n/cast (.+)$")
    local parsed,selected,unit=pcall(SecureCmdOptionParse,cast)
    if not parsed or not self:Readable(selected) or not self:Readable(unit) then return false,"Native recipient check unavailable" end
    if selected==nil then return true end -- Everyone can be dead / absent.
    if selected~=spell or type(unit)~="string" then return false,"Native recipient check failed" end
    for _,entry in ipairs(candidates)do if unit==entry.identity then return true end end
    return false,"Native recipient was outside the prepared group list"
end

function P:CheckRescueRecipients()
    if InCombatLockdown() then self:Print("Check emergency recipients outside combat.");return end
    self:RefreshRescue()
    local names={}
    for _,entry in ipairs(self.rescueCandidates or {})do names[#names+1]=entry.identity end
    self:Print("DI recipients: "..(#names>0 and table.concat(names,", ") or "none"))
    if #names<(self.rescueTotal or 0) then self:Print(#names.." of "..self.rescueTotal.." eligible recipients fit the secure action. Preferred/healers have priority.") end
    self:Print(self.rescueCompileError or (self.rescueMacro and "Native recipient conditions verified. No spell was cast." or "Not armed. Enable DI, learn the spell and join an eligible group."))
end

function P:RescueStatus(now)
    if self.rescueStateAt and now-self.rescueStateAt<.2 then return self.rescueState end
    local state={ready=false,reason="No eligible living group member"}
    if not self.db.showDI or not self.db.enabled then state.reason="DI rescue is off"
    elseif self:IsKnownSpell(19752)~=true then state.reason="Divine Intervention is not learned"
    elseif self:Call(IsInGroup)~=true then state.reason="Group required"
    elseif self:Call(IsInRaid)==true and not self.db.diAllowRaid then state.reason="Enable raid DI outside combat"
    elseif self.rescueRaid~=(self:Call(IsInRaid)==true) then state.reason="Group type changed; refresh outside combat"
    elseif self:Call(UnitIsDeadOrGhost,"player")~=false then state.reason="Unavailable while dead"
    elseif not self.rescueMacro then state.reason=self.rescueCompileError or "Recipient list refreshes outside combat"
    else
        local members=self.rescueMembers
        if not members then
        members={}
        for index=1,(self.rescueRaid and 40 or 4)do
            local unit=(self.rescueRaid and "raid" or "party")..index
            local identity=self:RescueIdentity(unit);if identity then members[identity]=unit end
        end
        self.rescueMembers=members
        end
        for _,entry in ipairs(self.rescueCandidates or {})do
            local unit=members[entry.identity]
            if unit then
                local dead=self:Call(UnitIsDeadOrGhost,unit);local friendly=self:Call(UnitCanAssist,"player",unit)
                if dead==nil or friendly==nil then state.reason="Recipient state unavailable";break end
                if dead==false and friendly==true then
                    state.name=entry.name;state.identity=entry.identity
                    if self:Call(UnitIsConnected,unit)~=true then state.reason="Recipient offline; list refreshes after combat";break end
                    state.ready=true;state.reason="Ready"
                    local inRange=self:Call(C_Spell and C_Spell.IsSpellInRange,19752,unit)
                    if inRange==false then state.ready=false;state.reason="Recipient out of range" end
                    break
                end
            end
        end
        if state.ready then
            local _,start,duration=self:ReadCooldown(19752)
            if not self:Number(start) or not self:Number(duration) then state.ready=false;state.reason="Readiness unavailable"
            elseif duration>1.5 and start+duration>now then state.ready=false;state.reason="On cooldown" end
            local usable=self:Call(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,19752)
            if usable~=true then state.ready=false;state.reason="Unavailable: check reagent / spell requirements" end
        end
    end
    self.rescueStateAt,self.rescueState=now,state
    return state
end

local function rescueArt(b,bridgeWidth)
    b.dock=b:CreateTexture(nil,"BACKGROUND",nil,-3);b.dock:SetAllPoints()
    b.dock:SetTexture(media.."IconFace");b.dock:SetVertexColor(skin.shell[1],skin.shell[2],skin.shell[3],.95)
    b.bridge=b:CreateTexture(nil,"BACKGROUND",nil,-4)
    b.bridge:SetTexture(media.."Rail");b.bridge:SetVertexColor(skin.brass[1],skin.brass[2],skin.brass[3],.42)
    b.bridge:SetPoint("RIGHT",b,"LEFT");b.bridge:SetSize(bridgeWidth,2)
    b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("CENTER");b.icon:SetSize(24,24)
    b.icon:SetTexture(media.."RescueIcon")
    b.rim=b:CreateTexture(nil,"OVERLAY");b.rim:SetAllPoints();b.rim:SetTexture(media.."MetalRim")
    b.glow=b:CreateTexture(nil,"BACKGROUND",nil,-2);b.glow:SetPoint("CENTER");b.glow:SetSize(46,46)
    b.glow:SetTexture(media.."Halo");b.glow:SetBlendMode("ADD");b.glow:SetVertexColor(unpack(skin.brass))
    b.label=b:CreateFontString(nil,"OVERLAY");b.label:SetFont(STANDARD_TEXT_FONT,9,"OUTLINE")
    b.label:SetPoint("TOP",b,"BOTTOM",0,-2);b.label:SetText("DI unavailable")
end

function P:PositionRescueDock(sideDocks)
    local button, layout = self.rescueButton, self.layout
    if not button or InCombatLockdown() then return end
    local railEnd = layout.start + layout.length
    local center = sideDocks and layout.width + layout.dockOverhang - dockWidth/2 or railEnd + layout.rescueOffset
    if button.dockCenter == center then return end
    button.dockCenter = center
    button:ClearAllPoints()
    button:SetPoint("CENTER", self.frame, "TOPLEFT", center, layout.y)
    local bridgeWidth = center - dockWidth/2 - railEnd
    button.bridge:SetWidth(bridgeWidth)
    if self.previewRescue then self.previewRescue.bridge:SetWidth(bridgeWidth) end
    for _, art in ipairs({button,self.previewRescue}) do
        art.label:ClearAllPoints()
        if sideDocks then art.label:SetPoint("TOPRIGHT",art,"BOTTOMRIGHT",0,-3)
        else art.label:SetPoint("TOP",art,"BOTTOM",0,-2) end
    end
end

function P:CreateRescue()
    if self.rescueButton then return end
    if InCombatLockdown() then self.rescueCreatePending=true;return end
    self.rescueCreatePending=nil
    local b=CreateFrame("Button","PaladinTankKitRescue",self.frame,"SecureActionButtonTemplate")
    self.rescueButton=b
    local layout=self.layout
    local bridgeWidth=layout.rescueOffset-dockWidth/2
    b:SetSize(dockWidth,dockHeight)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp")
    b:SetAttribute("useOnKeyDown",false)
    rescueArt(b,bridgeWidth)
    local sample=CreateFrame("Frame",nil,self.frame)
    self.previewRescue=sample
    sample:SetSize(dockWidth,dockHeight);sample:SetPoint("CENTER",b,"CENTER")
    sample:SetFrameLevel(b:GetFrameLevel()+2);sample:EnableMouse(true)
    rescueArt(sample,bridgeWidth)
    self:PositionRescueDock(false)
    sample:SetScript("OnEnter",function()
        local scene=self:PreviewSample()
        if not scene then return end
        GameTooltip:SetOwner(sample,"ANCHOR_TOP");GameTooltip:SetText("DI preview",1,.8,.4)
        GameTooltip:AddLine(scene.rescue.ready and "Ready" or statusHints[scene.rescue.reason],.9,.86,.75,true)
        GameTooltip:AddLine("Sample only. This control cannot cast.",.65,.68,.7,true);GameTooltip:Show()
    end)
    sample:SetScript("OnLeave",function()GameTooltip:Hide()end)
    sample:Hide()
    b:SetScript("OnEnter",function()
        local s=self:RescueStatus(GetTime())
        GameTooltip:SetOwner(b,"ANCHOR_TOP");GameTooltip:SetText("Divine Intervention",1,.8,.4)
        GameTooltip:AddLine((s.name and s.name..": " or "")..(s.ready and "Ready" or statusHints[s.reason] or "Unavailable"),.9,.86,.75,true)
        GameTooltip:AddLine("Click: sacrifice yourself to protect an ally.",.8,.8,.8,true)
        GameTooltip:AddLine("Right-click: options. Middle-click: hide (out of combat).",.6,.65,.7,true);GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function()GameTooltip:Hide()end)
    b:SetScript("PostClick",function(_,button,down)
        if down then return end
        if button=="RightButton" then self:ToggleSettings();self:SelectSettingsPage("emergency")
        elseif button=="MiddleButton" then
            if InCombatLockdown() then self:Print("Change emergency-button settings outside combat.");return end
            self.db.showDI=false;self:RefreshRescue();self:SyncSettings()
        end
    end)
    self:RefreshRescue()
end

local function showRescueArt(self,b,state,now,preview)
    local animated=not preview and self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
    if not animated or not state.ready then b.readySince=nil
    elseif b.lastReady==false then b.readySince=now end
    b.lastReady=state.ready
    local age=b.readySince and now-b.readySince
    if age and age>=skin.release then b.readySince=nil;age=nil end
    local mounted=self.db.metalSkin and 1 or 0
    b.icon:SetAlpha(state.ready and 1 or .54)
    b.dock:SetAlpha(mounted);b.bridge:SetAlpha(mounted);b.rim:SetAlpha(mounted)
    b.rim:SetVertexColor(unpack(state.ready and skin.brass or skin.trim))
    local emphasis=age and .12*math.sin(math.pi*age/skin.release) or 0
    b.glow:SetAlpha(self.db.effects and state.ready and (.12+emphasis) or 0)
    b.label:SetAlpha(1);b.label:SetText(state.ready and "DI ready" or "DI unavailable")
    b.label:SetTextColor(unpack(state.ready and skin.brass or skin.muted))
end

function P:RenderRescue(now,scene)
    local b=self.rescueButton
    if not b then return end
    local sample=self.previewRescue
    local simulate=scene~=nil and self.db.showDI
    if not not sample:IsShown()~=simulate then sample:SetShown(simulate) end
    if not self.db.showDI then return end
    if simulate then
        -- The sample has no secure template or binding. Its mouse surface
        -- intercepts preview clicks while the real action keeps its attributes.
        b.label:SetAlpha(0);b.icon:SetAlpha(0);b.rim:SetAlpha(0);b.glow:SetAlpha(0)
        b.dock:SetAlpha(0);b.bridge:SetAlpha(0)
        showRescueArt(self,sample,scene.rescue,now,true)
    else
        showRescueArt(self,b,self:RescueStatus(now),now,false)
    end
end
