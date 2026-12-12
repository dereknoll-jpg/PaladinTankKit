local _,P=...
local minimum={PRIEST=10,PALADIN=12,SHAMAN=12,DRUID=12}
local media="Interface\\AddOns\\PaladinTankKit\\Media\\"
local function safeName(value)
    return type(value)=="string" and #value>0 and #value<160 and not value:find("[%s%[%];,/\\|%c]")
end

function P:RescueIdentity(unit)
    if self:Call(UnitExists,unit)~=true or self:Call(UnitIsUnit,unit,"player")==true then return end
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
    if self:Call(IsInGroup)~=true or self:Call(IsInRaid)~=false then return list end
    for index=1,4 do
        local unit="party"..index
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
    for _,entry in ipairs(candidates or {})do
        if not safeName(entry.identity) then return end
        options[#options+1]="[@"..entry.identity..",party,help,nodead]"
    end
    if #options==0 then return end
    -- No empty [] clause, current-target fallback, target command, /run or
    -- insecure cast. Names (not party slots) survive roster reordering safely.
    local macro="/stopmacro [nogroup][group:raid][dead]\n/cast "..table.concat(options).." "..spell
    if #macro>1023 then return end
    return macro
end

function P:RefreshRescue()
    if not self.rescueButton then return end
    if InCombatLockdown() then self.rescueDirty=true;return end
    self.rescueDirty=nil
    local enabled=self.db.enabled and self.db.showDI and self:IsKnownSpell(19752)==true and self:IsForeverNotesClient()
    local info=self:SpellInfo(19752)
    local candidates=enabled and self:BuildRescueCandidates() or {}
    local macro=enabled and info and self:BuildRescueMacro(candidates,info.name) or nil
    self.rescueCandidates=candidates
    self.rescueCompileError=nil
    if macro then
        local valid,reason=self:ValidateRescueMacro(macro,info.name,candidates)
        if not valid then macro=nil;self.rescueCompileError=reason end
    end
    self.rescueButton:SetAttribute("type1",macro and "macro" or nil)
    self.rescueButton:SetAttribute("macrotext1",macro)
    self.rescueButton:SetShown(self.db.showDI and self.db.enabled)
    if type(self.frame.SetClampRectInsets)=="function" then self.frame:SetClampRectInsets(0,self.db.showDI and -62 or 0,0,0) end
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
    return false,"Native recipient was outside the prepared party list"
end

function P:CheckRescueRecipients()
    if InCombatLockdown() then self:Print("Check emergency recipients outside combat.");return end
    self:RefreshRescue()
    local names={}
    for _,entry in ipairs(self.rescueCandidates or {})do names[#names+1]=entry.identity end
    self:Print("DI recipients: "..(#names>0 and table.concat(names,", ") or "none"))
    self:Print(self.rescueCompileError or (self.rescueMacro and "Native recipient conditions verified. No spell was cast." or "Not armed. Enable DI, learn the spell and join an eligible party."))
end

function P:RescueStatus(now)
    if self.rescueStateAt and now-self.rescueStateAt<.2 then return self.rescueState end
    local state={ready=false,reason="No eligible living party member"}
    if not self.db.showDI or not self.db.enabled then state.reason="DI rescue is off"
    elseif self:IsKnownSpell(19752)~=true then state.reason="Divine Intervention is not learned"
    elseif self:Call(IsInRaid)==true or self:Call(IsInGroup)~=true then state.reason="Party only"
    elseif self:Call(UnitIsDeadOrGhost,"player")~=false then state.reason="Unavailable while dead"
    elseif not self.rescueMacro then state.reason=self.rescueCompileError or "Recipient list refreshes outside combat"
    else
        local members={}
        for index=1,4 do local unit="party"..index;local identity=self:RescueIdentity(unit);if identity then members[identity]=unit end end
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
            local remaining,start,duration=self:ReadCooldown(19752)
            if not self:Number(start) or not self:Number(duration) then state.ready=false;state.reason="Readiness unavailable"
            elseif duration>1.5 and start+duration>now then state.ready=false;state.reason="On cooldown" end
            local usable=self:Call(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,19752)
            if usable~=true then state.ready=false;state.reason="Unavailable: check reagent / spell requirements" end
        end
    end
    self.rescueStateAt,self.rescueState=now,state
    return state
end

function P:CreateRescue()
    if self.rescueButton then return end
    if InCombatLockdown() then self.rescueCreatePending=true;return end
    self.rescueCreatePending=nil
    local b=CreateFrame("Button","PaladinTankKitRescue",self.frame,"SecureActionButtonTemplate")
    self.rescueButton=b
    b:SetSize(30,30);b:SetPoint("LEFT",self.frame,"TOPRIGHT",12,self.layout.y)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp")
    b:SetAttribute("useOnKeyDown",false)
    b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints();b.icon:SetTexture(media.."RescueIcon")
    b.rim=b:CreateTexture(nil,"OVERLAY");b.rim:SetAllPoints();b.rim:SetTexture(media.."MetalRim")
    b.glow=b:CreateTexture(nil,"BACKGROUND");b.glow:SetPoint("CENTER");b.glow:SetSize(54,54)
    b.glow:SetTexture(media.."Halo");b.glow:SetBlendMode("ADD");b.glow:SetVertexColor(1,.48,.18)
    b.label=b:CreateFontString(nil,"OVERLAY");b.label:SetFont(STANDARD_TEXT_FONT,9,"OUTLINE")
    b.label:SetPoint("TOP",b,"BOTTOM",0,-2);b.label:SetText("SOS")
    b:SetScript("OnEnter",function()
        local s=self:RescueStatus(GetTime())
        GameTooltip:SetOwner(b,"ANCHOR_TOP");GameTooltip:SetText("Divine Intervention — emergency rescue",1,.8,.4)
        GameTooltip:AddLine((s.name and s.name..": " or "")..s.reason,.9,.86,.75,true)
        GameTooltip:AddLine("Left-click / keybind: sacrifice yourself to protect a living resurrection-class party member. No enemy target change.",.8,.8,.8,true)
        GameTooltip:AddLine("Recipients are prepared before combat. Range, line of sight, reagent and spell rules still apply. Resurrection training cannot be inspected.",.6,.65,.7,true)
        GameTooltip:AddLine("Right-click: settings. Middle-click: hide outside combat.",.6,.65,.7,true);GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function()GameTooltip:Hide()end)
    b:SetScript("OnClick",function(_,button)
        if button=="RightButton" then self:ToggleSettings();self:SelectSettingsPage("emergency")
        elseif button=="MiddleButton" then
            if InCombatLockdown() then self:Print("Change emergency-button settings outside combat.");return end
            self.db.showDI=false;self:RefreshRescue();self:SyncSettings()
        end
    end)
    self:RefreshRescue()
end

function P:RenderRescue(now)
    local b=self.rescueButton
    if not b or not self.db.showDI then return end
    local state=self:RescueStatus(now)
    local animated=self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
    local dt=math.max(0,math.min(.1,now-(b.lastRender or now)))
    b.lastRender=now
    local target=state.ready and 1 or .35
    b.opacity=animated and (b.opacity or target)+(target-(b.opacity or target))*(1-math.exp(-12*dt)) or target
    b.icon:SetAlpha(b.opacity);b.rim:SetAlpha(self.db.metalSkin and 1 or 0)
    local glow=self.db.effects and state.ready and (animated and .25+.09*math.sin(now*2.4) or .25) or 0
    b.glow:SetAlpha(glow)
end
