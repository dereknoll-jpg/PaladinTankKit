local _,P=...
local skin=P.skin
local absorbEdgeColor={.75,.94,.68}

function P:CreateProtectionUI(makeTile,tooltip,makeText)
    self.statusTiles={}
    local specs={}
    for _,def in ipairs(self.protectionDefs) do specs[#specs+1]=def end
    specs[#specs+1]={key="forbearance",option="showForbearance",short="Locked",name="Forbearance",
        icon=self.spells.forbearance.icon}
    specs[#specs+1]={key="cleanse",option="warnCleanse",short="Cleanse",name="Personal cleanse",
        icon="Interface\\Icons\\Spell_Holy_Purify"}
    self.statusSpecs=specs
    for i,def in ipairs(specs) do
        local tile=def.key=="forbearance" and self.forbearanceTile or makeTile(self.frame,def.texture or def.icon,18)
        tile:SetFrameLevel(self.frame:GetFrameLevel()+3)
        tile:ClearAllPoints();tile:SetPoint("CENTER",self.frame,"TOPLEFT",self.layout.start+20+(i-1)*52,30)
        self:AttachTimerEffects(tile)
        self:AttachTimerHiding(tile,def.option)
        tile.caption=makeText(tile,9,unpack(skin.muted))
        tile.caption:SetPoint("TOP",tile,"BOTTOM",0,-3);tile.caption:SetText(def.short)
        tile.count:ClearAllPoints();tile.count:SetPoint("BOTTOMRIGHT",tile,"TOPRIGHT",4,-3)
        tooltip(tile,def.name,function()
            if def.key=="forbearance" then
                local sample=self:PreviewSample()
                if sample then return "Sample defensive lockout." end
                return self:ForbearanceDetails()
            end
            if def.key=="cleanse" then
                local effect=self.personalCleanse
                if not effect then return "Reminds you to cleanse yourself." end
                local label=effect.name and (effect.kind..": "..effect.name) or "Removable debuff"
                return label.."\nUse Cleanse or Purify."
            end
            local sample=self:PreviewSample()
            local effects=sample and sample.protection or self.protection
            local effect=effects and effects[def.key]
            local detail=def.key=="iron" and "Holy Strike's Iron Creed protection is active."
                or (def.key=="block" and "Shieldsworn's spell-block window is active." or "Templar's Bulwark absorb shield is active.")
            if effect and effect.amount then
                detail=detail.."\nRemaining absorb: "..math.floor(effect.amount)
            end
            return detail
        end)
        tile:Hide();tile.pin:Hide()
        self.statusTiles[def.key]=tile
        if def.key=="absorb" then
            tile.absorbFill=tile:CreateTexture(nil,"ARTWORK",nil,2)
            tile.absorbFill:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\IconFace")
            tile.absorbFill:SetBlendMode("ADD")
            tile.absorbFill:SetPoint("BOTTOMLEFT",tile,"BOTTOMLEFT",1,1)
            tile.absorbFill:Hide()
            tile.absorbTick=tile:CreateTexture(nil,"OVERLAY")
            tile.absorbTick:SetSize(3,1.5);tile.absorbTick:SetPoint("LEFT",tile,"LEFT",1,0)
            tile.absorbTick:SetColorTexture(.95,.90,.73,.85);tile.absorbTick:Hide()
            tile.absorbEdge=tile:CreateTexture(nil,"OVERLAY",nil,1)
            tile.absorbEdge:SetSize(14,2);tile.absorbEdge:Hide()
        end
    end
    self.bulwarkTile.lock=makeText(self.bulwarkTile,10,unpack(skin.amber))
    self.bulwarkTile.lock:SetPoint("TOPRIGHT",4,4);self.bulwarkTile.lock:SetText("!");self.bulwarkTile.lock:Hide()
end

function P:RenderProtection(now,fb,suppressed)
    local any=false
    local sample=self:PreviewSample()
    for _,def in ipairs(self.statusSpecs) do
        local tile=self.statusTiles[def.key]
        local aura=self.protection and self.protection[def.key]
        if def.key=="forbearance" then aura=fb end
        if def.key=="cleanse" then aura=self.personalCleanse and {active=true} or nil end
        if sample then
            aura=sample.protection[def.key]
            if def.key=="forbearance" then aura=sample.fb end
        end
        local visible=self.db[def.option] and not suppressed and aura and aura.active
            and (def.key=="cleanse" or (aura.expires and aura.expires>now))
        if def.key=="cleanse" and not self.db.warnings then visible=false end
        local m=tile.motion
        local refreshed=visible and aura.expires and m.expiration and aura.expires>m.expiration+.5
        if visible and (m.state~="active" or refreshed) then
            m.entered=now;m.expiryAt=nil;tile.absorbFraction=nil
        end
        local dt=math.max(0,math.min(.1,now-(m.at or now)))
        m.at=now;m.state=visible and "active" or "hidden"
        m.expiration=visible and aura.expires or nil
        -- Disabling/hiding a feature is immediate; natural arrivals/departures ease.
        local immediate=sample or self.restoringLiveHUD or not self.db[def.option] or suppressed or not self.db.effects or self.db.reducedMotion or not self.db.stateAnimations
        m.alpha=immediate and (visible and 1 or 0) or (m.alpha+((visible and 1 or 0)-m.alpha)*(1-math.exp(-(visible and 24 or 32)*dt)))
        if m.alpha<.002 then m.alpha=0 end
        tile:SetShown(visible or m.alpha>0);tile:SetAlpha(m.alpha)
        local age=now-m.entered
        local animated=not sample and self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
        local arrival=animated and visible and math.max(0,1-age/skin.arrival) or 0
        local glow=0
        local r,g,b=unpack(skin.brass)
        if def.key=="block" then r,g,b=.61,.81,1 end
        if def.key=="absorb" then r,g,b=.74,.91,.69 end
        local attention=def.key=="forbearance" or def.key=="cleanse"
        tile.expiring=not not (visible and self.db.protectionExpiryCue and self.db.effects
            and (def.key=="iron" or def.key=="block") and not aura.estimated and aura.expires-now<=2)
        if attention or tile.expiring then r,g,b=unpack(skin.amber) end
        if tile.expiring and not m.expiryAt then m.expiryAt=now end
        if animated and m.expiryAt then glow=math.sin(math.min(1,(now-m.expiryAt)/skin.release)*math.pi)*.07 end
        tile.halo:SetVertexColor(r,g,b);tile.halo:SetAlpha(self.db.effects and visible and (.09+glow+arrival*.07) or 0)
        tile.rim:SetVertexColor(r,g,b);tile.rim:SetAlpha(tile.expiring and 1 or .78)
        self:ApplyMetalSkin(tile,attention or tile.expiring)
        tile.faceLight:SetVertexColor(r,g,b);tile.faceLight:SetAlpha(self.db.effects and .10 or 0)
        tile.shade:SetAlpha(self.db.metalSkin and .17 or .24);tile.wash:SetAlpha(0);tile.trail:SetAlpha(0);tile.pin:Hide()
        tile.sweep:ClearAllPoints();tile.sweep:SetPoint("CENTER",tile,"CENTER",tile.iconMask and (-8+(1-arrival)*16) or 0,0)
        tile.sweep:SetAlpha(arrival>0 and math.sin((1-arrival)*math.pi)*.35 or 0)
        tile.icon:SetDesaturated(false);tile.icon:SetAlpha(1)
        tile.count:SetText(visible and aura.expires and self:FormatTime(aura.expires-now,aura.estimated) or "")
        if tile.absorbFill then
            local show=visible and self.db.bulwarkFill and not aura.estimated and self:Number(aura.amount) and aura.amount>0 and self:Number(aura.capacity) and aura.capacity>=aura.amount
            local low=false
            tile.absorbTick:SetShown(not not show)
            if show then
                local ratio=math.max(0,math.min(1,aura.amount/aura.capacity))
                low=ratio<=.25
                local smooth=not sample and self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
                tile.absorbFraction=smooth and tile.absorbFraction and
                    (tile.absorbFraction+(ratio-tile.absorbFraction)*(1-math.exp(-18*dt))) or ratio
                local fill=tile.absorbFraction
                local fillHeight=16*fill
                tile.absorbFill:SetSize(16,fillHeight)
                tile.absorbFill:SetTexCoord(0,1,1-fill,1)
                tile.absorbFill:SetVertexColor(low and 1 or .45,low and .66 or .85,low and .28 or .62,low and .5 or .28)
                tile.absorbFill:Show()
                -- The solid cap stays readable even when the true fill is under two pixels.
                tile.absorbEdge:ClearAllPoints()
                tile.absorbEdge:SetPoint("BOTTOMLEFT",tile,"BOTTOMLEFT",2,1+math.max(0,fillHeight-2))
                local edge=low and skin.amber or absorbEdgeColor
                tile.absorbEdge:SetColorTexture(edge[1],edge[2],edge[3],low and 1 or .66)
                tile.absorbEdge:Show()
            else tile.absorbFill:Hide();tile.absorbEdge:Hide();tile.absorbFraction=nil end
            tile.caption:SetTextColor(unpack(low and skin.amber or skin.muted))
        end
        if tile:IsShown() then any=true end
    end
    self.bulwarkTile.lock:SetShown(self.db.forbearanceAware and fb and fb.active and fb.expires and fb.expires>now and not suppressed or false)
    self.warning:ClearAllPoints();self.warning:SetPoint("BOTTOM",self.frame,"TOP",0,any and 53 or 4)
    self.anchorLabel:ClearAllPoints();self.anchorLabel:SetPoint("TOP",0,any and 80 or 26)
    return any
end
