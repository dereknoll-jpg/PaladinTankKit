local _,P=...
-- Permanent bonuses are already in native character totals. Only their swap
-- delta is projected; triggered bonuses are evaluated in each complete outfit.
P.gearSetDefinitions={
    [124]={static={[2]={defense=3},[4]={resist=5},[5]={expertise=2}},effects={
        [3]={{stats={sp=70},duration=10,trigger="taken",chance=.15,icd=60,aura=1299743}}}},
    [1673]={static={[2]={resist=8},[3]={mp5=8},[6]={sp=23}},effects={
        [4]={{unknown=true,aura=450625}},[5]={{unknown=true}}}},
    [2108]={static={[2]={defense=7},[4]={expertise=1.2}},effects={}},
    [2106]={static={[2]={haste=1},[4]={ap=24}},effects={[5]={{judgementCD=-.5}}}},
    [2107]={static={[2]={spirit=10},[4]={sp=9}},effects={[5]={{shockCD=-1}}}},
    [321]={static={[2]={defense=7},[3]={hit=1},[5]={strength=20},[6]={crit=1}},effects={}},
    [188]={static={[2]={resist=8},[3]={sp=18},[6]={mp5=8}},effects={
        [4]={{unknown=true}},[5]={{unknown=true,aura=27499}}}},
}

function P:GearItemSet(item)
    return item and (item.setID or self.gearSetItems[item.id])
end

function P:GearSetCountStates(candidate,current,c)
    local oldSet,newSet=self:GearItemSet(current),self:GearItemSet(candidate)
    local counts=c.setCounts
    if not counts and c.outfit then
        counts={};for _,item in pairs(c.outfit)do
            local id=self:GearItemSet(item);if id then counts[id]=(counts[id] or 0)+1 end
        end
    end
    if not counts then
        if oldSet or newSet then return end
        counts={}
    end
    local after={};for id,count in pairs(counts)do after[id]=count end
    if oldSet then after[oldSet]=math.max(0,(after[oldSet] or 0)-1) end
    if newSet then after[newSet]=(after[newSet] or 0)+1 end
    return counts,after
end

function P:CharacterGearSetDelta(candidate,current,c)
    if not self.db.gearSetGuard then return {},false end
    local before,after=self:GearSetCountStates(candidate,current,c)
    if not before then return end
    local delta={};local protected=false
    for id,record in pairs(self.gearSetDefinitions)do
        for threshold,stats in pairs(record.static)do
            local change=((after[id] or 0)>=threshold and 1 or 0)-((before[id] or 0)>=threshold and 1 or 0)
            for key,value in pairs(stats)do delta[key]=(delta[key] or 0)+change*value end
        end
    end
    -- Without a native resistance baseline, a loss cannot be quantified safely.
    if (delta.resist or 0)<0 and not self:Number(c.resistance) then protected=true end
    return delta,protected
end

function P:GearSetEffects(candidate,current,c)
    if not self.db.gearSetGuard then return {},{},false end
    local before,after=self:GearSetCountStates(candidate,current,c)
    if not before then return {},{},true end
    local oldEffects,newEffects={},{};local unknown=false
    local ids={};for id in pairs(before)do ids[id]=true end;for id in pairs(after)do ids[id]=true end
    for id in pairs(ids)do
        local record=self.gearSetDefinitions[id]
        if not record then
            if before[id]~=after[id] and math.max(before[id] or 0,after[id] or 0)>=2 then unknown=true end
        else
            for threshold,effects in pairs(record.effects)do
                local old=(before[id] or 0)>=threshold;local new=(after[id] or 0)>=threshold
                for _,e in ipairs(effects)do
                    if old then oldEffects[#oldEffects+1]=e end
                    if new then newEffects[#newEffects+1]=e end
                    if old~=new and e.unknown then unknown=true end
                end
            end
        end
    end
    return oldEffects,newEffects,unknown and self.db.gearSetGuard
end
