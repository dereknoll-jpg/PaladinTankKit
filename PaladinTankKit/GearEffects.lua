local _,P=...
local function clamp(x,lo,hi)return math.max(lo,math.min(hi,x))end
local function copy(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end
local function add(list,effects)
    for _,e in ipairs(effects or {})do list[#list+1]=e end
end

function P:GearOutfit(requireConfirmedSlots)
    if InCombatLockdown() then return end
    if self.gearOutfit and (not requireConfirmedSlots or self.gearOutfitConfirmed) then return self.gearOutfit end
    local outfit,confirmed={},true
    for slot=1,18 do if slot~=4 then
        local link,readable=self:Call(GetInventoryItemLink,"player",slot)
        if not readable then return end
        if type(link)=="string" then
            local item=self:ReadGearIdentity(link)
            if not item then return end
            outfit[slot]=item
        else
            local id,idReadable=self:Call(GetInventoryItemID,"player",slot)
            if self:Number(id) and id>0 then return end
            if not idReadable or (id~=nil and id~=0) then
                if requireConfirmedSlots then return end
                confirmed=false
            end
        end
    end end
    self.gearOutfit=outfit;self.gearOutfitConfirmed=confirmed
    return outfit
end

function P:GearItemEffects(item)
    local effects={}
    if item then
        add(effects,item.effectModels or self.gearEffectReference[item.id])
    end
    return effects
end

function P:GearSwapEffects(candidate,current,c)
    local before,after={},{};local found=false
    for slot=1,18 do local item=c.outfit and c.outfit[slot];if item then
        local replace=(c.replaceSlot and slot==c.replaceSlot) or (not c.replaceSlot and not found and item==current)
        if replace then found=true;add(before,self:GearItemEffects(current));add(after,self:GearItemEffects(candidate))
        else add(before,self:GearItemEffects(item));add(after,self:GearItemEffects(item)) end
    end end
    if not found then add(before,self:GearItemEffects(current));add(after,self:GearItemEffects(candidate)) end
    local unknown=false
    -- Unchanged effects cancel only where their unmodeled interaction is not
    -- being sold as a measured contribution. Changed unknown effects defer.
    local intrinsicChanged=candidate.id~=current.id or candidate.speed~=current.speed
    for key,value in pairs(candidate.stats or {})do if value~=(current.stats[key] or 0) then intrinsicChanged=true end end
    for key,value in pairs(current.stats or {})do if value~=(candidate.stats[key] or 0) then intrinsicChanged=true end end
    if intrinsicChanged then
        for _,item in ipairs({candidate,current})do
            for _,e in ipairs(self:GearItemEffects(item))do if e.unknown then unknown=true end end
            if item.unratedEffect then unknown=true end
        end
    end
    local setBefore,setAfter,setUnknown=self:GearSetEffects(candidate,current,c)
    add(before,setBefore);add(after,setAfter)
    c.nativeSealCostModifier=0
    for _,e in ipairs(before)do
        c.nativeSealCostModifier=c.nativeSealCostModifier+(e.sealCost or 0)
        if e.stats and (e.duration or 0)>0 and e.aura
            and type(self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,e.aura))=="table" then
            c.activeGearProc=true
        end
    end
    return before,after,unknown or setUnknown
end

function P:GearEffectRate(e,streams,speed,duration)
    if e.use then return (1+math.floor((duration-.001)/e.use))/duration end
    local rate=e.trigger=="taken" and streams.taken or e.trigger=="block" and streams.blocks
        or e.trigger=="spell" and streams.spells or e.trigger=="cast" and streams.casts or streams.weapon
    rate=math.max(0,rate or 0)
    local chance=e.ppm and e.ppm*speed/60 or e.chance or 0
    rate=rate*clamp(chance,0,1)
    if e.icd and e.icd>0 then rate=rate/(1+rate*e.icd) end
    if e.queued and rate>0 then
        local autos=math.max(.001,streams.autos or 0)
        rate=autos*(1-math.exp(-rate/autos))
    end
    return rate
end

function P:GearUseWindows(effects,duration)
    local result,groups={},{}
    for index,e in ipairs(effects)do if e.use then
        local category=e.category and e.category>0 and e.category or -index
        local group=groups[category] or {};groups[category]=group;group[#group+1]=index
    end end
    for _,group in pairs(groups)do
        local ready={};local sharedReady=0
        -- Stable slot/effect ordering keeps shared-use comparisons deterministic.
        for _,index in ipairs(group)do ready[index]=0 end
        for _=1,256 do
            local nextIndex,nextAt
            for _,index in ipairs(group)do
                local at=math.max(ready[index],sharedReady)
                if not nextAt or at<nextAt then nextIndex,nextAt=index,at end
            end
            if not nextAt or nextAt>=duration then break end
            local e=effects[nextIndex];local out=result[nextIndex] or {uses=0,active=0,windows={}};result[nextIndex]=out
            out.uses=out.uses+1;out.active=out.active+math.min(math.max(0,e.duration or 0),duration-nextAt)
            out.windows[#out.windows+1]={nextAt,math.min(duration,nextAt+math.max(0,e.duration or 0))}
            ready[nextIndex]=nextAt+math.max(.1,e.use)
            sharedReady=nextAt+math.max(0,e.shared or 0)
        end
    end
    return result
end

function P:GearCombatTable(a,c,goal,level,mods)
    local offset=self.db.gearEnemyOffset or 3
    local armor=self:Call(C_PaperDollInfo and C_PaperDollInfo.GetArmorEffectiveness,a.armor,level+offset)
    if not self:Number(armor) or armor<0 or armor>1 then return end
    armor=math.min(.75,armor)
    local t=c.gearTalents or {};local incoming=goal.targets*.5
    local defense=a.defense-(level+offset)*5
    local nativeCrit=clamp((5-.04*defense)/100,0,1)
    local shield=c.hasShield and c.rotation and c.rotation.shield
    local hs=(shield and 1 or 0)*(mods.shieldUptime or 1)
    local blockNative=c.hasShield and a.block or 0
    -- Charge-limited Holy Shield and Redoubt are mixtures of active/inactive
    -- attack tables; their block chance is never made permanently available.
    local hsBlock=clamp((blockNative+30-.2*offset)/100,0,1)
    local charge=math.min(1,4/math.max(.001,incoming*hsBlock*10))
    hs=hs*charge
    local miss=clamp((5+.04*defense)/100,0,1)
    local dodge=clamp((a.dodge-.2*offset)/100,0,1-miss)
    local parry=clamp((a.parry-.2*offset)/100,0,1-miss-dodge)
    local landed=1-miss-dodge-parry
    local rawHit=c.hp*goal.hit;local hit=rawHit*(1-armor)
    -- A fully absorbed block cannot proc Redoubt. Calculate the damaging
    -- probability for each Holy Shield / Redoubt state before mixing them.
    local function damagingFraction(active)
        local ordinary=clamp((blockNative+active*6*(t.redoubt or 0)-.2*offset)/100,0,landed)
        local holy=clamp((blockNative+30+active*6*(t.redoubt or 0)-.2*offset)/100,0,landed)
        return landed-(a.blockValue>=hit and ordinary*(1-hs) or 0)
            -(a.blockValue*(1+(mods.shieldValue or 0))>=hit and holy*hs or 0)
    end
    local redoubt=0
    if c.hasShield and (t.redoubt or 0)>0 then
        local inactive,active=damagingFraction(0),damagingFraction(1)
        local charges=math.min(1,5/math.max(.001,incoming*clamp((blockNative+6*t.redoubt)/100,0,landed)*10))
        local function uptime(u)
            return charges*(1-math.exp(-incoming*.1*10*(inactive+(active-inactive)*u)))
        end
        redoubt=uptime(0)
        if active~=inactive then
            local low,high=0,redoubt
            for i=1,18 do
                local mid=(low+high)/2
                if uptime(mid)>mid then low=mid else high=mid end
            end
            redoubt=(low+high)/2
        end
    end
    local physical,blocks,crits,crushes,landedIncoming,hsBlocks=0,0,0,0,0,0
    local coverage=0
    for _,h in ipairs({0,1})do for _,r in ipairs({0,1})do
        local weight=(h==1 and hs or 1-hs)*(r==1 and redoubt or 1-redoubt)
        local block=clamp((blockNative+30*h+6*(t.redoubt or 0)*r-.2*offset)/100,0,1-miss-dodge-parry)
        if not c.hasShield then block=0 end
        local remaining=math.max(0,1-miss-dodge-parry-block)
        local crit=math.min(nativeCrit,remaining)
        local crush=offset==3 and math.min(.15,math.max(0,remaining-crit)) or 0
        local bv=a.blockValue*(1+(mods.shieldValue or 0)*h)
        local damage=(1-miss-dodge-parry+crit+.5*crush)*hit-block*math.min(hit,bv)
        physical=physical+weight*math.max(0,damage)
        blocks=blocks+weight*block;crits=crits+weight*crit;crushes=crushes+weight*crush
        hsBlocks=hsBlocks+weight*block*h
        landedIncoming=landedIncoming+weight*(1-miss-dodge-parry)
        coverage=coverage+weight*(miss+dodge+parry+block)
    end end
    local caps=({{5,4},{5.5,6},{6,11},{8,17}})[offset+1]
    local meleeMiss=math.max(0,caps[1]-a.meleeHit)/100
    local avoided=math.max(0,5+.5*offset-a.expertise)/100+math.max(0,(offset==3 and 14 or 5+.5*offset)-a.expertise)/100
    local land=clamp(1-meleeMiss-avoided,0,1)
    local blockRate=incoming*blocks
    local reckBlock=blockRate*.08*(t.reckoning or 0)
    local reckoning=reckBlock/(1+1.5*reckBlock)+incoming*crits*.2*(t.reckoning or 0)
    reckoning=math.min(4/a.speed,reckoning)
    local proc=blockRate*.5*c.shieldTalent
    local blockMana=c.hasShield and a.mana*.04*proc/(1+3*proc) or 0
    local glance=math.min(land,offset==3 and .4 or .1+.1*offset)
    return {armor=armor,physical=physical,rawHit=rawHit,armoredHit=hit,block=blocks,blockRate=blockRate,
        crit=crits,critExposure=nativeCrit,crush=crushes,coverage=coverage,takenRate=incoming*landedIncoming,hsBlockRate=math.min(.4,incoming*hsBlocks),
        landed=land,rangedMiss=clamp((caps[1]-(a.rangedHit or a.meleeHit))/100,0,1),redoubtUptime=redoubt,spellLand=clamp(1-math.max(0,caps[2]-a.spellHit)/100,0,1),meleeMiss=meleeMiss,
        holySpellLand=clamp(1-math.max(0,caps[2]-a.spellHit-4*(t.divinePrecision or 0))/100,0,1),
        reckoning=reckoning,blockMana=blockMana,shieldChargeUptime=charge,shieldUptime=hs,
        glance=glance,glanceMultiplier=offset==3 and .65 or .95-.1*offset,enemyPhysical=.6}
end

local function blend(out,record,weight)
    for key,value in pairs(record)do
        if type(value)=="number" then out[key]=(out[key] or 0)+value*weight
        elseif type(value)=="table" then out[key]=out[key] or {};blend(out[key],value,weight) end
    end
end

function P:GearStatStates(buffs,duration)
    duration=duration or 60
    local points={0,duration};local timed,random={},{}
    for _,buff in ipairs(buffs)do
        if buff.windows then
            timed[#timed+1]=buff
            for _,window in ipairs(buff.windows)do points[#points+1]=window[1];points[#points+1]=window[2] end
        else random[#random+1]=buff end
    end
    table.sort(points)
    local states={}
    for i=2,#points do if points[i]>points[i-1] then
        local stats={};local mid=(points[i]+points[i-1])/2
        for _,buff in ipairs(timed)do for _,window in ipairs(buff.windows)do
            if mid>=window[1] and mid<window[2] then
                for key,value in pairs(buff.stats)do stats[key]=(stats[key] or 0)+value end
                break
            end
        end end
        states[#states+1]={stats=stats,weight=(points[i]-points[i-1])/duration}
    end end
    for _,buff in ipairs(random)do
        local nextStates={}
        for _,state in ipairs(states)do
            if buff.uptime<1 then nextStates[#nextStates+1]={stats=state.stats,weight=state.weight*(1-buff.uptime)} end
            if buff.uptime>0 then
                local stats=copy(state.stats)
                for key,value in pairs(buff.stats)do stats[key]=(stats[key] or 0)+value end
                nextStates[#nextStates+1]={stats=stats,weight=state.weight*buff.uptime}
            end
        end
        states=nextStates
        if #states>64 then return end -- Bound tooltip work; never average a cap away.
    end
    return states
end

function P:GearLoadoutState(a,base,c,goal,level,mods,stats)
    local duration=goal.duration or 60
    local tab=self:GearCombatTable(a,c,goal,level,mods);if not tab then return end
    local rotation=self:GearRotationDamage(a,c,goal,tab,mods)
    local t=c.gearTalents or {}
    if c.hasShield and (t.shieldsworn or 0)>0 then
        local blockRefund=tab.blockMana
        local refundPerStrike=.5*c.shieldTalent*a.mana*.04
        local refund=rotation.strikeHits*refundPerStrike
        if refund>0 then
            -- Reconcile the funded cast rate with the mana it generates.
            -- All strikes take a global, bounding the maximum refund at 1/1.5 s.
            local low,high=0,refundPerStrike/1.5
            for i=1,32 do
                tab.blockMana=blockRefund+refund
                rotation=self:GearRotationDamage(a,c,goal,tab,mods)
                local earned=rotation.strikeHits*refundPerStrike
                if math.abs(earned-refund)<.000001 then break end
                if earned>refund then low=refund else high=refund end
                refund=i<=3 and earned or (low+high)/2
            end
        end
    end
    local physical=.8*tab.physical/tab.rawHit
    local magic=.2*(1-math.min(.75,math.max(0,a.resistance or 0)*.75/(5*(level+(self.db.gearEnemyOffset or 3)))))
    if rotation.spellBlockUptime>0 then
        magic=magic*(1-rotation.spellBlockUptime*tab.block*math.min(1,a.blockValue/math.max(1,tab.rawHit)))
    end
    local reduction=(1-.04*(t.improvedRF or 0))*(1-.02*(t.ironCreed or 0)*rotation.ironUptime)
    local incomingDPS=(physical+magic)*tab.rawHit*goal.targets*.5*reduction
    local fury=rotation.furyAbsorb*tab.takenRate/math.max(.001,tab.takenRate+rotation.sealHits)
    local absorb=math.min(incomingDPS,math.max(0,fury)+mods.absorb+mods.flatReduction*tab.takenRate)
    local damage=math.max(.00001,(incomingDPS-absorb)/(tab.rawHit*goal.targets*.5))
    local procDamage,procThreat,procHealing=0,0,0
    for _,entry in ipairs(mods.damageEffects or {})do
        local e,rate=entry.effect,entry.rate
        local bounces=0;for index=1,math.min(goal.targets,e.targets or 1)do bounces=bounces+(e.chain or 1)^(index-1) end
        local sp=(c.schoolSpellPower and c.schoolSpellPower[e.school]) or c.spellPower or 0
        local delta=e.school==2 and (a.spellDelta or 0) or (a.genericSpellDelta or 0)
        local amount=(e.damage+(e.coefficient or 0)*(sp+delta))*bounces
        if e.dot and e.dot>0 then amount=amount*(1-math.exp(-rate*e.dot))/math.max(.000001,rate*e.dot) end
        local land=e.school==2 and tab.holySpellLand or tab.spellLand
        local crit=e.dot and 1 or 1+.5*clamp(a.spellCrit/100,0,1)
        if e.school==1 then land=tab.landed;crit=1+clamp(a.crit/100,0,1);amount=amount*tab.enemyPhysical end
        if e.alwaysHit then land=1 end
        if e.noCrit then crit=1 end
        if e.school==1 or e.school==2 then amount=amount*rotation.vengeance end
        local value=rate*amount*land*crit
        procDamage=procDamage+value;procThreat=procThreat+value*(e.school==2 and (c.holyThreatMultiplier or 1) or 1)
        procHealing=procHealing+value*(e.leech or 0)
    end
    local healing=math.min(math.max(0,incomingDPS-absorb),procHealing)
    damage=math.max(.00001,(incomingDPS-absorb-healing)/(tab.rawHit*goal.targets*.5))
    return {survival=math.max(1,a.hp)/damage,threat=math.max(.001,rotation.threat+procThreat),
        damage=rotation.damage+procDamage,mana=a.mana+duration*(a.castingRegen+tab.blockMana+mods.mana)+10*a.regen,
        block=tab.block,crit=tab.crit,critExposure=tab.critExposure,crush=tab.crush,coverage=tab.coverage,blockMana=tab.blockMana,
        physical=tab.physical,regen=a.regen,castingRegen=a.castingRegen,rotation=rotation,tableData=tab,
        procDamage=procDamage,extraAttacks=mods.extra,absorb=absorb,selfHealing=healing,baseHP=base.hp,baseDefense=base.defense,
        burstHits=base.hp/math.max(1,tab.armoredHit*2),procStats=stats}
end

function P:EvaluateGearLoadout(base,c,goal,level,effects)
    local duration=goal.duration or 60
    local uses=self:GearUseWindows(effects,duration)
    local streams={weapon=1/base.speed,autos=1/base.speed,taken=goal.targets*.5,blocks=0,spells=0,casts=0}
    local last,stability
    for iteration=1,6 do
        local buffs={};local mods={extra=0,mana=0,flatReduction=0,absorb=0,damageEffects={},
            shieldUptime=last and math.min(1,(last.rotation.rates.shield or 0)*10) or 1}
        for i,e in ipairs(effects)do if not e.unknown then
            local rate=e.use and ((uses[i] and uses[i].uses or 0)/duration)
                or self:GearEffectRate(e,streams,base.speed*(1+base.haste/100),duration)
            local uptime=e.use and ((uses[i] and uses[i].active or 0)/duration)
                or (e.duration and e.duration>0 and (e.icd and e.icd>=e.duration and rate*e.duration or 1-math.exp(-rate*e.duration)) or 0)
            uptime=clamp(uptime,0,1)
            if e.stats and next(e.stats) and uptime>0 then
                buffs[#buffs+1]={stats=e.stats,uptime=uptime,windows=e.use and uses[i] and uses[i].windows or nil}
            end
            if e.extra then mods.extra=mods.extra+rate*e.extra end
            if e.mana then mods.mana=mods.mana+rate*e.mana end
            if e.flatReduction then mods.flatReduction=mods.flatReduction+e.flatReduction*uptime end
            if e.absorb then mods.absorb=mods.absorb+rate*e.absorb end
            if e.damage then mods.damageEffects[#mods.damageEffects+1]={effect=e,rate=rate} end
            for _,key in ipairs({"shieldValue","sealCost","judgementDamage","judgementCD","shockCD","shockCrit"})do
                mods[key]=(mods[key] or 0)+(e[key] or 0)
            end
        end end
        local old=last
        local states=self:GearStatStates(buffs,duration);if not states then return end
        last={}
        for _,state in ipairs(states)do
            local a=next(state.stats) and self:GearProjection({stats=state.stats},{stats={}},base,{}) or base
            if not a then return end
            local metrics=self:GearLoadoutState(a,base,c,goal,level,mods,state.stats);if not metrics then return end
            blend(last,metrics,state.weight)
        end
        local rotation,tab=last.rotation,last.tableData
        stability=old and math.abs(old.threat-last.threat)/math.max(.001,last.threat)
        -- Proc effects cannot hear their own damage. Extra attacks hear other
        -- eligible events; damping bounds mutually-triggering expected rates.
        streams={weapon=(streams.weapon+rotation.weaponHits)*.5,autos=rotation.autoHits/math.max(.001,tab.landed),
            taken=tab.takenRate,blocks=tab.blockRate,spells=rotation.spellHits,casts=rotation.casts}
        if iteration>=4 and stability and stability<.0001 then break end
    end
    return last
end

function P:GearGoalWeights(before,after,goal)
    if self.db.gearProfile=="survival" then return {survival=.80,threat=.15,mana=.05,readiness=0} end
    -- Use the worse permanent state. A temporary Defense proc cannot certify
    -- immunity, and crossing the readiness threshold cannot hide its own cost.
    local level=goal.level+(self.db.gearEnemyOffset or 3)
    local function readiness(m)
        local exposure=math.max(0,(5-.04*(m.baseDefense-level*5))/100)
        local defense=1-clamp(exposure/.056,0,1)
        local bulk=clamp(m.burstHits/2,0,1)
        return defense*bulk
    end
    local ready=math.min(readiness(before),readiness(after))
    local threatGoal=self.db.gearProfile=="threat"
    local survival=threatGoal and (.35-.15*ready) or (.60-.25*ready)
    return {survival=survival,threat=.95-survival,mana=.05,readiness=ready}
end
