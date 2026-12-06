local _,P=...
P.gearProfiles={
    balanced={label="Balanced",stamina=2,armor=.05,sp=1,defense=1.5,afterDefense=.75,threat=1,block=6,speed=12},
    survival={label="Survival",stamina=3.5,armor=.09,sp=.65,defense=3,afterDefense=1.1,threat=.65,block=9,speed=6},
    threat={label="Dungeon Threat",stamina=1.5,armor=.035,sp=1.4,defense=1.1,afterDefense=.55,threat=1.4,block=5,speed=17},
}
local sets={
    [124]={static={[2]={defense=3},[5]={expertise=2}},proc=3},
    [1673]={static={[2]={resist=8},[3]={mp5=8},[6]={sp=23}},proc=4},
}
local setItems={[14624]=124,[14622]=124,[14620]=124,[14623]=124,[14621]=124,
    [226985]=1673,[226986]=1673,[226987]=1673,[226988]=1673,[226989]=1673,
    [226990]=1673,[226991]=1673,[226992]=1673,[226971]=1673}

function P:CharacterGearSetDelta(candidate,current,context)
    local delta={}
    if not self.db.gearSetGuard then return delta,false end
    local oldSet,newSet=self:GearItemSet(current),self:GearItemSet(candidate)
    if oldSet==newSet then return delta,false end
    if not context.setCounts then return end
    local protected=false
    for id,record in pairs(sets)do
        local before=context.setCounts[id] or 0
        local after=before+(newSet==id and 1 or 0)-(oldSet==id and 1 or 0)
        for threshold,bonus in pairs(record.static)do
            local change=(after>=threshold and 1 or 0)-(before>=threshold and 1 or 0)
            for key,value in pairs(bonus)do delta[key]=(delta[key] or 0)+change*value end
        end
        if before>=record.proc and after<record.proc then protected=true end
    end
    return delta,protected
end
function P:GearItemSet(item)return item and (sets[item.setID] and item.setID or setItems[item.id]) end

function P:GearSetCounts()
    if InCombatLockdown() then return end
    if self.gearSetCounts then return self.gearSetCounts end
    local counts={}
    for slot=1,18 do
        local link,readable=self:Call(GetInventoryItemLink,"player",slot)
        if not readable then return end
        if slot~=4 and type(link)~="string" then
            local id=self:Call(GetInventoryItemID,"player",slot)
            if self:Number(id) and id>0 then return end
        end
        if type(link)=="string" and slot~=4 then
            local item=self:ReadGearItem(link)
            if not item then return end -- Retry pending equipped data, never guess a set loss.
            local set=self:GearItemSet(item)
            if set then counts[set]=(counts[set] or 0)+1 end
        end
    end
    self.gearSetCounts=counts;return counts
end

function P:GearSetAdjustment(candidate,current,context)
    if not self.db.smartGear or not self.db.gearSetGuard then return 0,0,false end
    local oldSet,newSet=self:GearItemSet(current),self:GearItemSet(candidate)
    if oldSet==newSet then return 0,0,false end
    local counts=context.setCounts
    if not counts then return nil end
    local profile=self.gearProfiles[self.db.gearProfile] or self.gearProfiles.balanced
    local function count(id,after)
        return math.max(0,(counts[id] or 0)+(after and ((newSet==id and 1 or 0)-(oldSet==id and 1 or 0)) or 0))
    end
    local ids={};if oldSet then ids[#ids+1]=oldSet end;if newSet and newSet~=oldSet then ids[#ids+1]=newSet end
    local function combined(afterSwap)
        local result={stats={}};for key in pairs(current.stats)do result.stats[key]=0 end
        local extra=0
        for _,id in ipairs(ids)do
            for threshold,stats in pairs(sets[id].static)do if count(id,afterSwap)>=threshold then
                for key,value in pairs(stats)do
                    if key=="resist" then extra=extra+value*(profile==self.gearProfiles.survival and .6 or .3)
                    elseif key=="mp5" then extra=extra+value*.4
                    else result.stats[key]=(result.stats[key] or 0)+value end
                end
            end end
        end
        return result,extra
    end
    local oldBonus,oldExtra=combined(false);local newBonus,newExtra=combined(true)
    local function merge(item,add)
        local result={stats={},speed=item.speed,equipLoc=item.equipLoc}
        for key,value in pairs(item.stats)do result.stats[key]=value+(add.stats[key] or 0) end
        return result
    end
    local baseline=merge(current,oldBonus)
    local oldScore=self:ProtectionGearScore(baseline,baseline,context)+oldExtra
    local newScore=self:ProtectionGearScore(merge(candidate,newBonus),baseline,context)+newExtra
    local oldPlain=self:ProtectionGearScore(current,current,context)
    local newPlain=self:ProtectionGearScore(candidate,current,context)
    local losesProc=oldSet and count(oldSet,false)>=sets[oldSet].proc and count(oldSet,true)<sets[oldSet].proc
    -- Never fabricate proc uptime. Preserve an existing breakpoint unless the
    -- player disables set protection. Gaining one has no invented percentage.
    return newScore-newPlain,oldScore-oldPlain,not not losesProc
end
