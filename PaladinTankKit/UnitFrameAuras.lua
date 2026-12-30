local _, P = ...
local skin = P.skin
local buffColumns, debuffLimit, debuffSize = 5, 3, 15
local cleanseGroup = "PaladinTankKitCleanse"
local noAuras = {}

-- Visible world buffs and flask effects on Forever. Keep item IDs and crafting
-- spell IDs out of the filter: UnitAuras returns the applied effect's ID.
local worldBuffs = {
    [22888]=true,[16609]=true,[460939]=true,[15366]=true,[22817]=true,[22818]=true,[22820]=true,
    [23735]=true,[23736]=true,[23737]=true,[23738]=true,[23766]=true,[23767]=true,[23768]=true,[23769]=true,
    [24425]=true,[355365]=true,[1304452]=true,[1304594]=true,[1304678]=true,[1304690]=true,
    [1304751]=true,[1304753]=true,[1304759]=true,[1304769]=true,[1304782]=true,
}
local flasks = {[17624]=true,[17626]=true,[17627]=true,[17628]=true,[17629]=true,
    [1293740]=true,[1293741]=true,[1293742]=true,[1293743]=true}
local paladinBuffs = {}
local function addPaladinBuffs(ids)
    for _,id in ipairs(ids) do paladinBuffs[id]=true end
end
-- Applied class effects, independent of who cast them. An item activated by
-- a Paladin still belongs to its own filter.
addPaladinBuffs({
    19740,19834,19835,19836,19837,19838,25291,25782,25916,   -- Might and Greater Might
    19742,19850,19852,19853,19854,25290,25894,25918,        -- Wisdom and Greater Wisdom
    20217,25898,                                         -- Kings and Greater Kings
    1044,1022,5599,10278,6940,20729,407804,                -- Freedom, Protection and Sacrifice
    19746,20218,                                         -- Concentration and Sanctity Aura
    498,5573,642,1020,19752,20216,                        -- Divine Protection, Shield, Intervention and Favor
    1310909,1311593,1311597,1328548,                      -- Applied Light's Vigil ranks and Oath of Light
    20911,20912,20913,20914,25899,                        -- Legacy Sanctuary ranks
    19977,19978,19979,25890,1038,25895,                    -- Legacy Light and Salvation ranks
})
for _,aura in pairs(P.auraChoices) do addPaladinBuffs(aura.ids) end
for _,key in ipairs({"seal","fury","holy","bulwark"}) do addPaladinBuffs(P.definitions[key].ids) end
local examples = {
    {spellId=15366, name="Songflower Serenade", icon="Interface\\Icons\\Spell_Holy_MindVision", remaining=145},
    {spellId=17626, name="Flask of the Titans", icon="Interface\\Icons\\INV_Potion_62", remaining=860},
    {spellId=25898, name="Greater Blessing of Kings", icon="Interface\\Icons\\Spell_Magic_MageArmor", remaining=493},
    {spellId=21562, name="Power Word: Fortitude", icon="Interface\\Icons\\Spell_Holy_PrayerOfFortitude", remaining=1220},
    {spellId=22888, name="Rallying Cry of the Dragonslayer", icon="Interface\\Icons\\INV_Misc_Head_Dragon_01", remaining=1520},
    {spellId=1459, name="Arcane Intellect", icon="Interface\\Icons\\Spell_Holy_MagicalSentry", remaining=1690},
    {spellId=25782, name="Greater Blessing of Might", icon="Interface\\Icons\\Spell_Holy_GreaterBlessingofKings", remaining=1780},
}
local sampleDebuffs = {{name="Poison",dispelName="Poison",icon="Interface\\Icons\\Spell_Nature_NullifyPoison",remaining=14}}
local raidSampleDebuffs = {
    sampleDebuffs[1],
    {name="Magic",dispelName="Magic",icon="Interface\\Icons\\Spell_Holy_MindVision",remaining=23},
    {name="Disease",dispelName="Disease",icon="Interface\\Icons\\Spell_Holy_Purify",remaining=38},
}

function P:UnitFrameAuraModes(spec)
    if spec and spec.raid then
        return self.db.unitFrameRaidBuffs,self.db.unitFrameRaidDebuffs
    elseif spec and spec.party then
        return self.db.unitFramePartyBuffs,self.db.unitFramePartyDebuffs
    elseif spec and spec.unit=="target" then
        return self.db.unitFrameTargetBuffs,self.db.unitFrameTargetDebuffs
    elseif spec and spec.unit=="targettarget" then
        return self.db.unitFrameTargetTargetBuffs,self.db.unitFrameTargetTargetDebuffs
    end
    return self.db.unitFrameBuffs,self.db.unitFrameDebuffs
end

local function buffGeometry(spec)
    if spec and spec.raid then return 15,17 end
    if spec and spec.unit=="targettarget" then return 25,28 end
    return 28,31
end

function P:UnitFrameAuraClearance(spec)
    if self:UnitFrameAuraModes(spec)=="off" then return 0 end
    local size,pitch=buffGeometry(spec)
    return size+3+(math.ceil(self.db.unitFrameAuraLimit/buffColumns)-1)*pitch
end

function P:CanDispelFrameAura(aura, nativeFiltered)
    local kind=self:Field(aura,"dispelName")
    if not self.cleanseSpell then return end
    local canDispel=self:Field(aura,"canActivePlayerDispel")
    if nativeFiltered and canDispel==false then return end
    if kind=="Poison" or kind=="Disease" or (kind=="Magic" and self.cleanseSpell==4987) then
        return kind
    end
    -- The native HARMFUL|RAID filter already checks the player's dispel spell.
    -- An explicit positive from the client can confirm an otherwise hidden type.
    if kind==nil then
        if canDispel==true or (nativeFiltered and canDispel~=false and not self:Readable(aura.dispelName)) then
            return "Debuff"
        end
    end
end

-- Call only for rows returned by the native HARMFUL|RAID filter.
function P:FilteredDispelCue(aura, now, inCombat)
    if not self:Readable(aura) or type(aura)~="table" then return end
    local id=self:Field(aura,"spellId")
    local expiration=self:Field(aura,"expirationTime")
    if id==25771 or (self:Number(expiration) and expiration~=0 and expiration<=now) then return end
    local kind=self:CanDispelFrameAura(aura,true)
    if not kind then return end
    if kind~="Debuff" and self:Number(id) and not self:AurasRestricted(id) then
        return kind,self:Field(aura,"name"),id
    end
    if inCombat then return "Debuff" end
end

local function includeBuff(self, aura, mode)
    if mode=="off" then return false end
    if mode=="all" then return true end
    local id=self:Field(aura,"spellId")
    if mode=="paladin" then return paladinBuffs[id] end
    return ((mode=="world" or mode=="consumables") and worldBuffs[id])
        or ((mode=="flask" or mode=="consumables") and flasks[id])
end

function P:ReadUnitFrameAuras(unit, filter)
    local api=C_UnitAuras
    if not api then return noAuras end
    local sort=Enum and Enum.UnitAuraSortRule and Enum.UnitAuraSortRule.Expiration
    local list=self:Call(api.GetUnitAuras,unit,filter,nil,sort)
    if type(list)=="table" then return list end
    if type(api.GetAuraDataByIndex)~="function" then return noAuras end
    list={}
    for index=1,255 do
        local ok,aura=pcall(api.GetAuraDataByIndex,unit,index,filter)
        if not ok then break end
        if self:Readable(aura) then
            if type(aura)~="table" then break end
            list[#list+1]=aura
        end
    end
    return list
end

local function eligible(self, frame, source, harmful, cleanseOnly, now, buffMode)
    local list, hasRestrictedTime={},false
    for index,aura in ipairs(source) do
        if self:Readable(aura) and type(aura)=="table"
            and ((harmful and (not cleanseOnly or self:CanDispelFrameAura(aura,not frame.isSample)))
                or (not harmful and includeBuff(self,aura,buffMode))) then
            local expiration=self:Field(aura,"expirationTime")
            local instance=self:Field(aura,"auraInstanceID")
            local removed=self:Number(instance) and frame.removedAuras and frame.removedAuras[instance]
            if frame.isSample then expiration=now+aura.remaining end
            if not self:Number(expiration) then expiration=nil;hasRestrictedTime=true end
            if (not removed or removed<=now) and (not expiration or expiration==0 or expiration>now)
                and (not self:Readable(aura.icon) or aura.icon~=nil) then
                list[#list+1]={aura=aura,expiration=expiration,order=index,harmful=harmful}
            end
        end
    end
    -- Use true shortest-first ordering when all times are readable. Otherwise
    -- keep the client's expiration order and never compare restricted values.
    if not hasRestrictedTime then
        table.sort(list,function(a,b)
            local first=a.expiration>0 and a.expiration or math.huge
            local second=b.expiration>0 and b.expiration or math.huge
            if first==second then return a.order<b.order end
            return first<second
        end)
    end
    return list
end

local function makeBadge(self, frame)
    local badge=CreateFrame("Frame",nil,frame)
    badge:SetFrameLevel(frame.health:GetFrameLevel()+4)
    badge.icon=badge:CreateTexture(nil,"ARTWORK")
    badge.icon:SetAllPoints()
    badge.icon:SetTexCoord(.08,.92,.08,.92)
    local timerShade=badge:CreateTexture(nil,"ARTWORK",nil,1)
    timerShade:SetColorTexture(skin.shell[1],skin.shell[2],skin.shell[3],.9)
    timerShade:SetPoint("BOTTOMLEFT",1,1)
    timerShade:SetPoint("BOTTOMRIGHT",-1,1)
    timerShade:SetHeight(12)
    timerShade:Hide()
    badge.timerShade=timerShade
    badge.time=badge:CreateFontString(nil,"OVERLAY")
    badge.time:SetFont("Fonts\\ARIALN.TTF",11,"OUTLINE")
    -- Let the client size the label from its glyphs. A fixed-width FontString
    -- can ellipsize even short countdowns at fractional UI scales.
    badge.time:SetPoint("BOTTOM",0,1)
    badge.time:SetTextColor(unpack(skin.ivory))
    badge:SetScript("OnEnter",function()
        GameTooltip:SetOwner(badge,"ANCHOR_TOP")
        if badge.instance and not frame.isSample and type(GameTooltip.SetUnitAuraByAuraInstanceID)=="function"
            and pcall(GameTooltip.SetUnitAuraByAuraInstanceID,GameTooltip,frame.spec.unit,badge.instance,
                badge.harmful and "HARMFUL" or "HELPFUL") then return end
        GameTooltip:SetText(badge.auraName or (badge.harmful and "Debuff" or "Buff"))
        GameTooltip:Show()
    end)
    badge:SetScript("OnLeave",function() if GameTooltip:IsOwned(badge) then GameTooltip:Hide() end end)
    return badge
end

local function initializeCleanseIcon(button)
    button:EnableMouse(false)
    button:SetSize(debuffSize,debuffSize)
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetAllPoints(button)
    icon:SetTexCoord(.08,.92,.08,.92)
    button:SetIcon(icon)
end

local function configureNativeCleanse(self,frame,mode)
    if frame.isSample or frame.spec.unit~="player" then return end
    local spell=mode=="cleanse" and self.cleanseSpell or nil
    local container=frame.nativeCleanse
    if container==false or spell==frame.nativeCleanseSpell then return end
    if not container then
        self:Call(C_AddOns and C_AddOns.LoadAddOn,"Blizzard_AuraContainer")
        local ok,native=pcall(CreateFrame,"AuraContainer",nil,frame,"CustomAuraContainerTemplate")
        if not ok or not native or not native.AddAuraGroup or not native.SetAuraGroupCandidateFilters then
            frame.nativeCleanse=false
            return
        end
        container=native
        container:SetEnabled(false)
        container:EnableMouse(false)
        container:SetFrameLevel(frame.health:GetFrameLevel()+4)
        container:SetPoint("TOP",frame.health,"CENTER",0,debuffSize/2)
        self:Call(container.SetEditModePreviewEnabled,container,false)
        self:Call(container.SetFlowLayoutAnchorPoint or container.SetAuraLayoutAnchorPoint,container,"TOPLEFT")
        self:Call(container.SetFlowLayoutMaximumLineSize or container.SetAuraLayoutRowWidth,container,
            debuffLimit*(debuffSize+2))
        local added=pcall(container.AddAuraGroup,container,cleanseGroup,"HARMFUL",{
            maxFrameCount=debuffLimit,
            layout={elementSpacing=2},
            initializeFrame=initializeCleanseIcon,
        })
        if not added then
            container:Hide()
            frame.nativeCleanse=false
            return
        end
        container:SetUnit("player")
        frame.nativeCleanse=container
    end
    if spell then
        local accepted=pcall(container.SetAuraGroupCandidateFilters,container,cleanseGroup,{
            includeDispelTypes={Poison=true,Disease=true,Magic=spell==4987 or nil},
            excludeSpellIDs={[25771]=true},
        })
        if not accepted then spell=nil end
    end
    frame.nativeCleanseSpell=spell
    container:SetEnabled(spell~=nil)
    container:SetShown(spell~=nil)
end

function P:PrepareUnitFrameAuras(frame)
    if InCombatLockdown() then return end
    local buffs,debuffs=self:UnitFrameAuraModes(frame.spec)
    configureNativeCleanse(self,frame,debuffs)
    if buffs=="off" and debuffs=="off" then return end
    frame.auraBadges=frame.auraBadges or {}
    local limit=(buffs~="off" and self.db.unitFrameAuraLimit or 0)+(debuffs~="off" and debuffLimit or 0)
    for index=#frame.auraBadges+1,limit do
        local badge=makeBadge(self,frame)
        badge:Hide()
        frame.auraBadges[index]=badge
    end
end

function P:NoteUnitFrameAuraChange(frame, info)
    local now=GetTime()
    frame.nextAuraScan=now+.05
    local removed=self:Field(info,"removedAuraInstanceIDs")
    if type(removed)~="table" then return end
    frame.removedAuras=frame.removedAuras or {}
    for _,id in ipairs(removed) do
        if self:Number(id) then frame.removedAuras[id]=now+.5 end
    end
    for _,badge in ipairs(frame.auraBadges or {}) do
        if badge.instance and frame.removedAuras[badge.instance] then
            badge:Hide()
            if GameTooltip:IsOwned(badge) then GameTooltip:Hide() end
        end
    end
end

function P:UpdateUnitAuraTimes(frame, now)
    local showTimers=self.db.unitFrameBuffTimers and not frame.spec.raid
    for _,badge in ipairs(frame.auraBadges or {}) do
        if badge:IsShown() then
            local time=badge.expiration and badge.expiration>0 and badge.expiration-now
            if time and time<=0 then return false end
            local text=""
            if time and showTimers and not badge.harmful then
                local minutes=math.ceil(time/60)
                if minutes>999 then text=math.ceil(time/3600).."h"
                elseif time>=60 then text=minutes.."m"
                else text=tostring(math.ceil(time)) end
            end
            if badge.lastTime~=text then
                badge.lastTime=text
                badge.time:SetText(text)
                badge.timerShade:SetShown(text~="")
            end
        end
    end
    return true
end

local function placeBadge(badge,frame,index,harmfulCount)
    local inline=badge.harmful
    local size,pitch=buffGeometry(frame.spec)
    local x,y
    if inline then
        size=frame.spec.raid and 12 or debuffSize
        x=(index-(harmfulCount+1)/2)*(size+2)
        y=0
    else
        local slot=index-harmfulCount-1
        x=(slot%buffColumns)*pitch
        y=3+math.floor(slot/buffColumns)*pitch
    end
    local changedKind=badge.inline~=inline
    if changedKind then
        badge.inline=inline
        badge:SetSize(size,size)
        -- Keep the entire health card available for targeting and Clique.
        badge:EnableMouse(not inline)
        if inline and GameTooltip:IsOwned(badge) then GameTooltip:Hide() end
    end
    if not changedKind and badge.layoutX==x and badge.layoutY==y then return end
    badge.layoutX,badge.layoutY=x,y
    badge:ClearAllPoints()
    if inline then
        badge:SetPoint("CENTER",frame.health,"CENTER",x,y)
    else
        badge:SetPoint("BOTTOMLEFT",frame,"TOPLEFT",x,y)
    end
end

function P:UpdateUnitFrameAuras(frame, now, friendly, status, dispellable)
    for id,untilTime in pairs(frame.removedAuras or {}) do
        if untilTime<=now then frame.removedAuras[id]=nil end
    end
    local unit=frame.spec.unit
    local buffMode,debuffMode=self:UnitFrameAuraModes(frame.spec)
    if status then buffMode,debuffMode="off","off" end
    local cleanseOnly=debuffMode=="cleanse"
    local harmful,helpful=noAuras,noAuras
    if debuffMode=="all" or (cleanseOnly and friendly and self.cleanseSpell and not frame.nativeCleanseSpell) then
        local effects
        if frame.isSample then
            effects=sampleDebuffs
            if frame.spec.raid then effects=frame.spec.raid%4==1 and raidSampleDebuffs or noAuras end
        elseif cleanseOnly then effects=dispellable or self:ReadUnitFrameAuras(unit,"HARMFUL|RAID")
        else effects=self:ReadUnitFrameAuras(unit,"HARMFUL") end
        harmful=eligible(self,frame,effects,true,cleanseOnly,now)
    end
    if buffMode~="off" then
        helpful=eligible(self,frame,frame.isSample and examples or self:ReadUnitFrameAuras(unit,"HELPFUL"),false,false,now,buffMode)
    end
    frame.auraBadges=frame.auraBadges or {}
    local harmfulCount=math.min(#harmful,debuffLimit)
    local total=math.min(#frame.auraBadges,harmfulCount+math.min(#helpful,self.db.unitFrameAuraLimit))
    for index=1,total do
        local entry=index<=harmfulCount and harmful[index] or helpful[index-harmfulCount]
        local badge=frame.auraBadges[index]
        local aura=entry.aura
        local textureOK=pcall(badge.icon.SetTexture,badge.icon,aura.icon)
        if not textureOK then badge.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
        badge.instance=self:Field(aura,"auraInstanceID")
        badge.auraName=self:Field(aura,"name")
        badge.expiration=entry.expiration
        badge.harmful=entry.harmful
        placeBadge(badge,frame,index,harmfulCount)
        badge:Show()
    end
    for index=total+1,#frame.auraBadges do
        local badge=frame.auraBadges[index]
        badge:Hide()
        if GameTooltip:IsOwned(badge) then GameTooltip:Hide() end
    end
    self:UpdateUnitAuraTimes(frame,now)
end
