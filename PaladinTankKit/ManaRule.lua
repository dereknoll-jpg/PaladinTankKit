local _, P = ...
local skin = P.skin
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"

function P:GetFrameSpellManaCost(id)
    local costs=self:Call(C_Spell and C_Spell.GetSpellPowerCost,id)
    if type(costs)~="table" then return end
    for _,entry in ipairs(costs) do
        if self:Field(entry,"type")==0 then
            local aura=self:Field(entry,"requiredAuraID")
            if not aura or aura==0 or self:Field(entry,"hasRequiredAura")==true then
                local cost=self:Field(entry,"cost")
                if self:Number(cost) and cost>0 then return cost end
                local percentage=self:Field(entry,"costPercent")
                if cost==nil and self:Number(percentage) and percentage>0 then return nil,percentage end
            end
        end
    end
end

local function costsMana(self,id)
    -- Forever's Lay on Hands drains mana without delaying Spirit regeneration.
    if id==633 or id==2800 or id==10310 then return false end
    local cost,percent=self:GetFrameSpellManaCost(id)
    return cost~=nil or percent~=nil
end

local function token(self,value)
    if self:Readable(value) and type(value)=="string" then return value end
end

function P:RememberManaRuleCast(unit,guid,id)
    if not self.db.unitFrameManaRule or not self:Readable(unit) or unit~="player" then return end
    local request=self.pendingCast
    local spell=self:Number(id) and id or request and request.id
    if not spell then return end
    local mana=self:Call(UnitPower,"player",0)
    self.manaRuleRequest={id=spell,guid=token(self,guid),at=GetTime(),paid=costsMana(self,spell),before=mana}
end

function P:CancelManaRuleCast(unit,guid)
    local request=self.manaRuleRequest
    if not request or not self:Readable(unit) or unit~="player" then return end
    local cast=token(self,guid)
    if not cast or not request.guid or cast==request.guid then self.manaRuleRequest=nil end
end

function P:FinishManaRuleCast(guid,id)
    if not self.db.unitFrameManaRule then return end
    local now,cast=GetTime(),token(self,guid)
    local spell=self:Number(id) and id or nil
    local request=self.manaRuleRequest
    if request and now-request.at<=10 and (not request.guid or not cast or request.guid==cast)
        and (not spell or spell==request.id) then
        self.manaRuleRequest=nil
        if not request.paid then return end
        if self:Number(request.before) then
            self.manaRuleCheck={mana=request.before,at=now}
            return
        end
    elseif not spell or not costsMana(self,spell) then
        return
    end
    self.manaRuleUntil=now+5
end

function P:HandleManaRuleCastEvent(event,_,first,second,third)
    if not self.db.enabled or not self.db.unitFrameManaRule then return end
    if event=="UNIT_SPELLCAST_SENT" then
        self:RememberManaRuleCast("player",second,third)
    elseif event=="UNIT_SPELLCAST_START" then
        local request=self.manaRuleRequest
        local cast=token(self,first)
        if not request or GetTime()-request.at>10 or (cast and request.guid and cast~=request.guid) then
            self:RememberManaRuleCast("player",first,second)
        end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        self:FinishManaRuleCast(first,second)
    else
        self:CancelManaRuleCast("player",first)
    end
end

function P:CreateManaRuleBar(frame)
    local bar=CreateFrame("StatusBar",nil,frame,"BackdropTemplate")
    bar:SetPoint("TOPLEFT",frame,"BOTTOMLEFT",2,-3)
    bar:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-2,-3)
    bar:SetHeight(5)
    self:ApplyPanelSkin(bar,skin.shell,skin.trim)
    bar:SetStatusBarTexture(media.."ManaBurnFill")
    bar:SetStatusBarColor(1,1,1)
    bar:SetMinMaxValues(0,5)
    if frame.isSample then bar:SetValue(3) end
    bar.glow=bar:CreateTexture(nil,"OVERLAY")
    bar.glow:SetTexture(media.."ManaBurnTip")
    bar.glow:SetBlendMode("ADD")
    bar.glow:SetSize(23,12)
    bar.glow:SetPoint("CENTER",bar,"LEFT")
    bar:Hide()
    frame.manaRuleBar=bar
end

function P:RenderManaRule(now)
    local pending=self.manaRuleCheck
    if pending then
        local mana=self:Call(UnitPower,"player",0)
        if not self:Number(mana) or mana<pending.mana then
            self.manaRuleUntil=pending.at+5
            self.manaRuleCheck=nil
        elseif now-pending.at>=.30 then self.manaRuleCheck=nil end
    end
    local remaining=self.manaRuleUntil and self.manaRuleUntil-now or 0
    local player=self.unitFrames and self.unitFrames.player
    if player and player.manaRuleBar then
        local bar=player.manaRuleBar
        local show=not not (self.db.enabled and self.db.unitFrameManaRule and player.enabled and not self.unitFramePreview and remaining>0)
        if bar:IsShown()~=show then bar:SetShown(show) end
        if show then
            local animated=self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
            local fade=math.min(1,remaining/.45)
            bar:SetValue(remaining)
            bar.glow:SetPoint("CENTER",bar,"LEFT",(bar:GetWidth() or 0)*remaining/5,0)
            bar:SetAlpha(animated and fade*fade*(3-2*fade) or 1)
            local glow=0
            if animated then glow=.46+.05*math.sin(now*11)+.03*math.sin(now*17)
            elseif self.db.effects then glow=.32 end
            bar.glow:SetAlpha(glow)
        end
    end
    local sample=self.unitFrameSamples and self.unitFrameSamples.player
    if sample and sample.manaRuleBar then
        local bar=sample.manaRuleBar
        local show=not not (self.unitFramePreview and self.db.unitFrameManaRule)
        if bar:IsShown()~=show then bar:SetShown(show) end
        if show then
            local width,alpha=bar:GetWidth() or 0,self.db.effects and .32 or 0
            if bar.previewWidth~=width then
                bar.previewWidth=width
                bar.glow:SetPoint("CENTER",bar,"LEFT",width*.6,0)
            end
            if bar.previewAlpha~=alpha then
                bar.previewAlpha=alpha
                bar.glow:SetAlpha(alpha)
            end
        end
    end
end
