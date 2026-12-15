local _,P=...
local caps={{5,4},{5.5,6},{6,11},{8,17}}
local slots={[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2"}
local bodyArmor={INVTYPE_HEAD=true,INVTYPE_SHOULDER=true,INVTYPE_CHEST=true,INVTYPE_ROBE=true,
    INVTYPE_WAIST=true,INVTYPE_LEGS=true,INVTYPE_FEET=true,INVTYPE_WRIST=true,INVTYPE_HAND=true}
local function clipped(x,cap)return math.max(0,math.min(cap,x))end

-- One balanced Protection item score. Percentages compare item scores, not
-- predicted character DPS/TPS/EH. See GEAR_MODEL.md for all fixed weights.
function P:ProtectionGearScore(item,current,context)
    if item.partial then return end
    local st=item.stats
    local crit=st.crit+(st.meleeCrit or 0)+(st.spellCrit or 0)
    local hpPerStamina=self:Number(context.hpPerStamina) and context.hpPerStamina>0 and context.hpPerStamina<100
        and context.hpPerStamina or (self.db.smartGear and 15 or 10)
    local profile=self.db.smartGear and (self.gearProfiles[self.db.gearProfile] or self.gearProfiles.balanced)
    local score=2*st.stamina+.05*st.armor+.7*st.agility+.5*st.strength+st.sp+st.holy
        +.2*st.intellect+.25*st.ap+12*crit+3*st.haste+6*st.block+8*st.dodge+8*st.parry
        +.3*st.blockValue+2*st.dps+st.health*(2/hpPerStamina)
    if profile then
        local talents=context.talents or {}
        local strength=1+.02*math.max(0,math.min(5,talents["divine strength"] or 0))
        local intellect=1+.02*math.max(0,math.min(5,talents["divine intellect"] or 0))
        local leveling=context.level and context.level<20
        local sp=leveling and profile.sp*.65 or profile.sp
        score=profile.stamina*(st.stamina+st.health/hpPerStamina)+profile.armor*st.armor
            +.7*st.agility+.5*strength*st.strength+sp*(st.sp+st.holy)+.2*intellect*st.intellect
            +profile.threat*(.25*st.ap+12*crit+7*st.haste+2*st.dps)
            +(profile.block+(context.spellBlockKnown and 1 or 0))*st.block
            +8*st.dodge+8*st.parry+.3*st.blockValue
        if context.furyKnown and self:Number(item.speed) and item.speed>=.5 and item.speed<=5
            and (item.equipLoc=="INVTYPE_WEAPON" or item.equipLoc=="INVTYPE_WEAPONMAINHAND") then
            score=score+profile.speed*(1/item.speed-.5)
        end
    end
    local function contribution(total,old,value,soft,hard,first,second)
        if value==0 then return 0 end
        if context.level~=60 or not self:Number(total) then return value*first end
        local base=math.max(0,total-old)
        local function f(x)return clipped(x,soft)*first+clipped(x-soft,hard-soft)*second end
        return f(base+value)-f(base)
    end
    local cap=caps[(self.db.gearEnemyOffset or 3)+1]
    local old=current.stats
    local threat=profile and profile.threat or 1
    local defenseCap=self.db.smartGear and context.level==60 and (425+5*(self.db.gearEnemyOffset or 3)) or 440
    score=score+threat*(contribution(context.meleeHit,old.hit+old.meleeHit,st.hit+st.meleeHit,cap[1],cap[1],12,0)
        +contribution(context.spellHit,old.hit+old.spellHit,st.hit+st.spellHit,cap[2],cap[2],9,0)
        +contribution(context.expertise,old.expertise,st.expertise,6.5,14,15,7.5))
        +contribution(context.defense,old.defense,st.defense,defenseCap,10000,profile and profile.defense or 1.5,profile and profile.afterDefense or .75)
    return math.max(0,score)
end

local function blockedSwap(self,candidate,current,required)
    return candidate.unusable or required>60
        or (not self.db.allowLighterArmor and bodyArmor[candidate.equipLoc] and candidate.classID==4 and current.classID==4
            and self:Number(candidate.subclass) and self:Number(current.subclass)
            and candidate.subclass>=1 and candidate.subclass<=4 and current.subclass<=4 and candidate.subclass<current.subclass)
        or candidate.equipLoc=="INVTYPE_2HWEAPON"
        or (candidate.classID==2 and self:Number(candidate.subclass) and candidate.subclass~=0 and candidate.subclass~=4 and candidate.subclass~=7)
        or (current.equipLoc=="INVTYPE_SHIELD" and candidate.equipLoc~="INVTYPE_SHIELD")
end

function P:LegacyGearUpgrade(candidate,current,context)
    -- Value and eligibility are separate: a future upgrade is worth keeping.
    -- Compare both items at its earliest usable level, retaining today's known
    -- talents/outfit rather than inventing future equipment or talent points.
    local required=candidate.required or 0
    if candidate.classID==4 and candidate.subclass==4 then required=math.max(40,required) end
    if blockedSwap(self,candidate,current,required) then
        return {yes=false,gain=0,percent=0,newScore=1,oldScore=1}
    end
    local future=context.level and required>context.level and required<=60 and required or nil
    local comparison=context
    if future then
        comparison={};for key,value in pairs(context)do comparison[key]=value end
        comparison.level=future
        comparison.meleeHit=nil;comparison.spellHit=nil;comparison.expertise=nil;comparison.defense=nil
    end
    local newScore=self:ProtectionGearScore(candidate,current,comparison)
    local oldScore=self:ProtectionGearScore(current,current,comparison)
    if not newScore or not oldScore then return end
    local newAdjustment,oldAdjustment,protected=self:GearSetAdjustment(candidate,current,comparison)
    if newAdjustment==nil then return end
    newScore,oldScore=newScore+newAdjustment,oldScore+oldAdjustment
    local gain=newScore-oldScore
    local percent=oldScore>0 and math.max(0,gain/oldScore*100) or nil
    return {yes=not protected and gain>0.0001,percent=percent,piecePercent=percent,
        gain=gain,newScore=newScore,oldScore=oldScore,requiresLevel=future}
end

function P:ProtectionGearUpgrade(candidate,current,context,measurePiece)
    if not self.db.smartGear then return self:LegacyGearUpgrade(candidate,current,context) end
    if InCombatLockdown() then return end
    if candidate.partial or current.partial then return nil,"item" end
    local required=math.max(candidate.required or 0,candidate.classID==4 and candidate.subclass==4 and 40 or 0)
    local blocked=blockedSwap(self,candidate,current,required)
    if blocked then return {yes=false,percent=0,gain=0,newScore=1,oldScore=1} end
    local result,reason=self:CharacterGearUpgrade(candidate,current,context,measurePiece)
    if not result then return nil,reason end
    return result
end

function P:RetryGearComparison(tooltip,link)
    if not C_Timer or type(C_Timer.After)~="function" or InCombatLockdown() then return end
    local request=tooltip.ptkGearRequest
    if not request or request.link~=link then request={link=link,attempts=0};tooltip.ptkGearRequest=request end
    if request.queued or request.attempts>=4 then return end
    request.queued=true;request.attempts=request.attempts+1
    C_Timer.After(.15,function()
        request.queued=false
        if tooltip.ptkGearRequest~=request or tooltip.ptkGearDone or InCombatLockdown() then return end
        if type(tooltip.IsShown)=="function" and not tooltip:IsShown() then return end
        self.gearContext=nil
        self:AddGearComparison(tooltip,link)
        if tooltip.ptkGearDone and type(tooltip.Show)=="function" then tooltip:Show() end
    end)
end

local function outfitAllows(self,candidate,category,maximum,outfit,slot)
    if not category then return true end
    local count=0
    for other,equipped in pairs(outfit)do
        if other~=slot then
            local family,_,ready=self:GearEquipLimit(equipped)
            if not ready then return nil end
            if family then
                local same=self:GearLimitMatches(candidate,equipped)
                if same==nil then return nil end
                if same then count=count+1 end
            end
        end
    end
    return count<maximum
end

local function emptySlotItem(candidate)
    local stats={}
    for key in pairs(candidate.stats)do stats[key]=0 end
    return {stats=stats,empty=true}
end

local function positivePercent(percent)
    if percent<.1 then return "<0.1%" end
    return string.format("+%.1f%%",percent)
end

function P:AddGearComparison(tooltip,link)
    if not self.isPaladin or not self.db.enabled or not self.db.gearAdvice or not self:IsForeverNotesClient() then return end
    if tooltip~=GameTooltip and tooltip~=ItemRefTooltip then return end
    if tooltip.ptkGearDone or self.gearReading or InCombatLockdown() then return end
    self.gearReading=true
    local candidate,reason=self:ReadGearItem(link)
    local context=candidate and self:GearCharacter()
    self.gearReading=nil
    if not candidate then
        if reason=="pending" then self:RetryGearComparison(tooltip,link) end
        return
    end
    if candidate.partial or candidate.pendingWeapon or not context or not context.level then
        self:RetryGearComparison(tooltip,link);return
    end
    local compareSlots=self.gearSlots[candidate.equipLoc]
    local category,maximum,ready=self:GearEquipLimit(candidate)
    if not ready then self:RetryGearComparison(tooltip,link);return end
    local shield=candidate.equipLoc=="INVTYPE_SHIELD"
    if self.db.smartGear or category or shield then
        context.outfit=self:GearOutfit(category~=nil)
        if not context.outfit then self:RetryGearComparison(tooltip,link);return end
    end
    for _,slot in ipairs(compareSlots)do if self:Call(GetInventoryItemLink,"player",slot)==link then return end end
    if #compareSlots>1 then
        for _,slot in ipairs(compareSlots)do
            local linkWorn=self:Call(GetInventoryItemLink,"player",slot)
            if type(linkWorn)=="string" and tonumber(linkWorn:match("item:(%d+)"))==candidate.id then
                compareSlots={slot};break
            end
        end
    end
    local best
    for _,slot in ipairs(compareSlots)do
        local allowed=outfitAllows(self,candidate,category,maximum,context.outfit,slot)
        if allowed==nil then self:RetryGearComparison(tooltip,link);return end
        if allowed then
            context.replaceSlot=slot
            local equipped,readable=self:Call(GetInventoryItemLink,"player",slot)
            if not readable then self:RetryGearComparison(tooltip,link);return end
            local current=self:ReadGearItem(equipped)
            if equipped==nil then
                local id,idReadable=self:Call(GetInventoryItemID,"player",slot)
                if idReadable and (id==nil or id==0) then current=emptySlotItem(candidate) end
            end
            if not current or current.pendingWeapon then self:RetryGearComparison(tooltip,link);return end
            if self.db.smartGear and self.db.gearSetGuard and self:GearItemSet(current)~=self:GearItemSet(candidate) then
                context.setCounts=self:GearSetCounts()
            end
            local result
            if current.empty and (slot==16 or slot==17) then
                -- A blank hand has no item speed or shield block baseline.
                -- Report usability without fabricating a percentage.
                local required=candidate.required or 0
                local yes=not blockedSwap(self,candidate,current,required) and
                    (slot==16 or candidate.equipLoc=="INVTYPE_SHIELD")
                if yes and slot==17 then
                    local mainLink,linkReady=self:Call(GetInventoryItemLink,"player",16)
                    if not linkReady then self:RetryGearComparison(tooltip,link);return end
                    if mainLink then
                        local main=self:ReadGearIdentity(mainLink)
                        if not main or not main.equipLoc then self:RetryGearComparison(tooltip,candidate.link);return end
                        yes=main.equipLoc~="INVTYPE_2HWEAPON"
                    else
                        local id,idReady=self:Call(GetInventoryItemID,"player",16)
                        if not idReady or (id~=nil and id~=0) then self:RetryGearComparison(tooltip,candidate.link);return end
                    end
                end
                result={yes=yes,gain=0,requiresLevel=required>context.level and required or nil}
            else
                result=self:ProtectionGearUpgrade(candidate,current,context,true)
            end
            if not result then self:RetryGearComparison(tooltip,link);return end
            result.slot=slot;result.empty=current.empty
            if not best or (result.yes and not best.yes) or (result.yes==best.yes and result.gain>best.gain) then best=result end
        end
    end
    if not best then best={yes=false} end
    tooltip.ptkGearDone=true
    if best.yes then
        local which=#compareSlots>1 and ((best.empty and " (equip in " or " (replace ")..slots[best.slot]..")") or ""
        local future=best.requiresLevel and (" at level "..best.requiresLevel) or ""
        local assessment=best.piecePercent and (" - "..positivePercent(best.piecePercent).." piece upgrade")
            or (best.empty and " - fills empty slot" or "")
        tooltip:AddLine("Protection: Yes"..assessment..future..which,.45,1,.5,true)
        if best.overallPercent then
            tooltip:AddLine("Overall Protection: "..positivePercent(best.overallPercent).." estimated",.75,.81,.75,true)
        end
    else tooltip:AddLine("Protection: No upgrade",.85,.65,.50,true) end
end

function P:InstallGearTooltips()
    if self.gearHooksInstalled then return end
    self.gearHooksInstalled=true
    for _,tooltip in ipairs({GameTooltip,ItemRefTooltip})do
        if tooltip and type(tooltip.HookScript)=="function" then
            tooltip:HookScript("OnTooltipCleared",function(t)t.ptkGearDone=nil;t.ptkBisDone=nil;t.ptkGearRequest=nil end)
        end
    end
    local function append(tooltip,data)
        if not tooltip or self.gearReading then return end
        local link=self:Field(data,"hyperlink")
        if type(link)~="string" and type(tooltip.GetItem)=="function" then
            local ok,_,itemLink=pcall(tooltip.GetItem,tooltip)
            if ok and self:Readable(itemLink) then link=itemLink end
        end
        self:AddBisTooltip(tooltip,link,self:Field(data,"id"))
        self:AddGearComparison(tooltip,link)
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,append)
    else
        for _,tooltip in ipairs({GameTooltip,ItemRefTooltip})do
            if tooltip and type(tooltip.HookScript)=="function" then pcall(tooltip.HookScript,tooltip,"OnTooltipSetItem",append) end
        end
    end
end
