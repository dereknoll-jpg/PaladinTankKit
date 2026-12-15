local _,P=...
local function clamp(x,lo,hi)return math.max(lo,math.min(hi,x))end
local talentInfo={holyShield={"holy shield",20925,1},shieldsworn={"shieldsworn",1328544,1},
    redoubt={"redoubt",20127,5},reckoning={"reckoning",20177,5},ironCreed={"iron creed",1311034,3},
    improvedRF={"improved righteous fury",20468,3},improvedJudgement={"improved judgement",25956,2},
    benediction={"benediction",20111,5},holyConduit={"holy conduit",1237268,2},
    consecratedGround={"consecrated ground",1310906,2},sanctifiedJudgement={"sanctified judgement",1311074,3},
    sacredArbiter={"sacred arbiter",1311087,1},champion={"champion of the light",1311093,5},
    vengeance={"vengeance",20049,3},conviction={"conviction",20121,3},
    divinePrecision={"divine precision",1310904,2},swift={"swift judgement",1310994,1},
    bulwark={"templar's bulwark",1311015,1},sacredDuty={"sacred duty",1224697,2},
    holyShock={"holy shock",20473,1},purifyingPower={"purifying power",429144,2}}

function P:GearCurrentTalents(c)
    local result={}
    for key,info in pairs(talentInfo)do result[key]=self:GearTalent(c,info[1],info[2],info[3]) end
    return result
end

function P:GearEffectValue(e,level)
    return (e.base or 0)+(e.ppl or 0)*math.max(0,math.min(level,e.max>0 and e.max or level)-(e.level or 0))
end

function P:GearLearnedRotation(c)
    local r={};local t=self:GearCurrentTalents(c);c.gearTalents=t
    for key,ids in pairs(self.gearSpellGroups)do
        local id
        for _,value in ipairs(ids)do if self:IsKnownSpell(value)==true then id=value end end
        local data=id and self.gearSpellReference[id]
        if data then
            local cost,modified
            local function read(fn,identifier)
                if modified or not identifier then return end
                local costs=self:Call(fn,identifier)
                if type(costs)=="table" then for _,entry in ipairs(costs)do
                    local kind=self:Field(entry,"type");local value=self:Field(entry,"cost")
                    if kind==0 and self:Number(value) and value>=0 then cost=value;modified=true;return end
                end end
            end
            read(C_Spell and C_Spell.GetSpellPowerCost,id)
            if not modified then local info=self:SpellInfo(id);read(C_Spell and C_Spell.GetSpellPowerCost,info and info.name) end
            read(GetSpellPowerCost,id)
            local fallback=data.cost or 0
            local unresolved=(data.costPct or 0)>0 and not modified and not self:Number(c.baseMana)
            if (data.costPct or 0)>0 and self:Number(c.baseMana) then fallback=c.baseMana*data.costPct/100 end
            r[key]={data=data,id=id,cost=cost or fallback,nativeCost=modified,unresolvedCost=unresolved}
        end
    end
    -- The active-tank reference uses Fury when trained, otherwise Righteousness.
    -- It never invents an unlearned seal, talent spell or future rank.
    r.seal=r.fury or r.righteous;r.sealKind=r.fury and "fury" or "righteous"
    if t.holyShield==0 then r.shield=nil end
    if t.holyShock==0 then r.shock=nil end
    -- Unused seal variants, auras and ineligible spells cannot disable advice.
    for _,key in ipairs({"seal","strike","ground","shield","shock","wrath"})do
        if r[key] and r[key].unresolvedCost then r.unresolvedCost=true end
    end
    if r.seal and r.judgement and r.judgement.unresolvedCost then r.unresolvedCost=true end
    if (c.targetUndead or c.exorcist) and r.exorcism and r.exorcism.unresolvedCost then r.unresolvedCost=true end
    if t.swift>0 and r.swift and r.swift.unresolvedCost then r.unresolvedCost=true end
    c.rotation=r
end

local function effect(data,kind,aura)
    for _,e in ipairs(data and data.effects or {})do
        if (not kind or e.type==kind) and (not aura or e.aura==aura) then return e end
    end
end
function P:GearRotationDamage(a,c,goal,tableData,mods)
    local r=c.rotation or {};local t=c.gearTalents or {};local duration=goal.duration or 60
    local land,spellLand=tableData.landed,tableData.holySpellLand
    local crit=clamp(a.crit/100,0,1);local spellCrit=clamp(a.spellCrit/100,0,1)
    local sp=(c.spellPower or 0)+(a.spellDelta or 0)
    local rf=c.holyThreatMultiplier or 1;local baseSpeed=a.speed*(1+a.haste/100)
    local whiteMean=a.weaponDPS*a.speed
    local normalized=whiteMean+(a.attackPower or 0)/14*(2.4-baseSpeed)*(c.damageMultiplier or 1)
    local result={damage=0,threat=0,manaSpent=0,casts=0,spellHits=0,strikeHits=0,sealHits=0,seal=0,
        holyShield=0,ground=0,judgement=0,strike=0,shock=0,exorcism=0,wrath=0,aura=0}
    local function holy(name,damage,threat)
        result[name]=result[name]+damage;result.damage=result.damage+damage
        result.threat=result.threat+damage*rf*(threat or 1)
    end
    local mana=(a.mana/duration+a.castingRegen+tableData.blockMana+(mods.mana or 0))
    local globals=1/1.5
    local rates={};local function allocate(key,cd,gcd,discount)
        local ability=r[key];if not ability or (key=="shield" and not c.hasShield) then rates[key]=0;return 0 end
        local rate=(1+math.floor((duration-.001)/math.max(.5,cd)))/duration
        if gcd>0 then rate=math.min(rate,globals/gcd) end
        local cost=ability.cost
        if not ability.nativeCost then cost=cost*(1-.02*(t.benediction or 0))
            if key=="ground" or key=="exorcism" or key=="wrath" then cost=cost*(1-.2*(t.holyConduit or 0)) end
        end
        if key=="upkeep" and ability.nativeCost then cost=cost/(1+(c.nativeSealCostModifier or 0)) end
        cost=math.max(0,cost*(discount or 1))
        if (key=="judgement" or key=="swift") and r.seal then
            local rank=t.sanctifiedJudgement or 0
            local sealCost=r.seal.cost*(1+(mods.sealCost or 0))
            if not r.seal.nativeCost then sealCost=sealCost*(1-.02*(t.benediction or 0)) end
            cost=cost-sealCost*(rank/3)*(.2*rank)
        end
        if cost>0 then rate=math.min(rate,math.max(0,mana)/cost) end
        mana=math.max(0,mana-rate*cost);globals=math.max(0,globals-rate*gcd)
        result.manaSpent=result.manaSpent+rate*cost
        result.casts=result.casts+rate;rates[key]=rate;return rate
    end
    -- Reserve upkeep; Judgement does not consume or refresh the seal in Forever.
    if r.seal then r.seal.cost=r.seal.cost or 0;r.upkeep=r.seal end
    local sealRate=allocate("upkeep",30,1,1+(mods.sealCost or 0))
    local sealUptime=r.seal and math.min(1,sealRate*30) or 0
    local function ground()return allocate("ground",8,1)end
    if goal.targets>1 then ground() end
    local shieldRate=allocate("shield",10,1)
    if goal.targets==1 then allocate("shock",math.max(1,(r.shock and r.shock.data.cd or 30)+(mods.shockCD or 0)),1) end
    local judgeCD=math.max(1,10-(t.improvedJudgement or 0)+(mods.judgementCD or 0))
    if r.seal then allocate("judgement",judgeCD,0) end
    if r.seal and (t.swift or 0)>0 then allocate("swift",math.max(1,r.swift and r.swift.data.cd or 60),0) end
    if goal.targets>1 then allocate("shock",math.max(1,(r.shock and r.shock.data.cd or 30)+(mods.shockCD or 0)),1) end
    local strikeRate=allocate("strike",10-4*(t.shieldsworn or 0),1)
    if goal.targets==1 then ground() end
    if c.targetUndead or c.exorcist then allocate("exorcism",15*(1-({0,.17,.33})[(t.purifyingPower or 0)+1]),1) end
    -- Reference final 20% execute window; cast time also consumes available globals.
    if r.wrath then allocate("wrath",30,1.0) end
    local groundCoverage=math.min(1,(rates.ground or 0)*8)
    local holyBonus=1+.05*(t.consecratedGround or 0)*groundCoverage
    local rangedLand=1-(tableData.rangedMiss or tableData.meleeMiss)
    result.rates=rates;result.shieldUptime=math.min(1,shieldRate*10)*tableData.shieldChargeUptime
    result.spellBlockUptime=c.hasShield and math.min(1,strikeRate*6)*(t.shieldsworn or 0) or 0
    local function value(e)return e and self:GearEffectValue(e,c.level) or 0 end
    local function damage(data,kind)
        local e=effect(data,kind or "E_SCHOOL_DAMAGE");return value(e)+(e and e.sp or 0)*sp
    end
    local autos=1/a.speed+(mods.extra or 0)+tableData.reckoning
    local whiteCrit=math.min(crit,math.max(0,land-tableData.glance))
    local whiteOutcome=math.max(0,land-whiteCrit-tableData.glance)+2*whiteCrit+tableData.glance*tableData.glanceMultiplier
    local white=a.weaponDPS*a.speed*autos*tableData.enemyPhysical*whiteOutcome
    result.damage=white;result.threat=white;result.autoHits=autos*land
    local sealDamage,judgeDamage=0,0
    if r.seal then
        local s=r.seal.data
        if r.sealKind=="fury" then
            local hit=self.gearSpellReference[s.refs[1]]
            sealDamage=damage(hit)
            local judge=s.effects[3] and self.gearSpellReference[s.effects[3].base]
            judgeDamage=damage(judge)
        else
            local judge=s.effects[2] and self.gearSpellReference[s.effects[2].base]
            local perHit=judge and judge.effects[2]
            sealDamage=value(perHit)/100*baseSpeed*(.85-.17*math.max(0,2-baseSpeed))+.1*sp
            judgeDamage=damage(judge)
        end
        sealDamage=sealDamage*(c.sealMultiplier or 1)
        judgeDamage=judgeDamage*(c.sealMultiplier or 1)
    elseif c.furyDamage and c.furyDamage.known then
        -- Explicit fixture/legacy snapshots retain their native damage anchor.
        sealDamage=c.furyDamage.damage+.1*(a.spellDelta or 0)*(c.sealMultiplier or 1);sealUptime=1
    end
    result.sealHits=result.autoHits*sealUptime
    local sealDPS=result.sealHits*math.max(0,sealDamage)*(1+crit)*holyBonus
    result.seal=sealDPS;result.damage=result.damage+sealDPS;result.threat=result.threat+sealDPS*rf
    result.furyAbsorb=c.hasShield and (r.sealKind=="fury" or not c.rotation) and sealDPS or 0
    local judgeCrit=clamp((a.rangedCrit or a.crit)/100,0,1)
    local judges=(rates.judgement or 0)+(rates.swift or 0)
    holy("judgement",judges*judgeDamage*rangedLand*(1+judgeCrit)*holyBonus*(1+(mods.judgementDamage or 0)))
    if r.strike then
        local d=r.strike.data;local flat=effect(d,"E_NORMALIZED_WEAPON_DMG");local percent=value(effect(d,"E_WEAPON_PERCENT_DAMAGE"))/100
        local amount=(value(flat)+normalized+(flat and flat.sp or 0)*sp)*percent*(1+.20*(t.sacredArbiter or 0))
        result.strikeHits=strikeRate*land
        holy("strike",strikeRate*math.max(0,amount)*(land+math.min(crit,land))*holyBonus,1+.10*(t.ironCreed or 0))
    end
    if r.ground then
        local tick=self.gearSpellReference[r.ground.data.refs[1]]
        if tick then
            local base,bonus=tick.effects[1],tick.effects[2]
            local count=goal.targets
            local amount=(value(base)+(base.sp or 0)*sp)*count+(value(bonus)+(bonus.sp or 0)*sp)*math.min(4,count)
            holy("ground",(rates.ground or 0)*8*math.max(0,amount)*spellLand*(1+.5*spellCrit)*(1+.05*(t.consecratedGround or 0)))
        end
    elseif c.groundDamage and c.groundDamage.known then
        holy("ground",math.max(0,c.groundDamage.damage+.336*(a.spellDelta or 0))/8*goal.targets*spellLand*(1+.5*spellCrit))
    end
    local shieldDamage
    if r.shield then local e=effect(r.shield.data,nil,"A_PROC_TRIGGER_DAMAGE");shieldDamage=value(e)+(e and e.sp or 0)*sp
    elseif not c.rotation and c.holyDamage and c.holyDamage.known then shieldDamage=c.holyDamage.damage+.08*(a.spellDelta or 0) end
    if shieldDamage and c.hasShield then
        local blocks=tableData.hsBlockRate
        if not c.rotation then blocks=math.min(.4,tableData.blockRate) end
        -- Ordinary block damage cannot crit. Shieldsworn's separate strike can.
        holy("holyShield",blocks*shieldDamage*spellLand*holyBonus,1.2)
        holy("holyShield",result.strikeHits*(t.shieldsworn or 0)*result.shieldUptime*shieldDamage*spellLand*(1+.5*spellCrit)*holyBonus,1.2)
    end
    if r.shock then
        local hit=self.gearSpellReference[r.shock.data.refs[1]]
        holy("shock",(rates.shock or 0)*damage(hit)*spellLand*(1+.5*clamp(spellCrit+(mods.shockCrit or 0)/100,0,1))*holyBonus)
    end
    if r.exorcism and (c.targetUndead or c.exorcist) then holy("exorcism",(rates.exorcism or 0)*damage(r.exorcism.data)*spellLand*(1+.5*spellCrit)*holyBonus) end
    if r.wrath then holy("wrath",(rates.wrath or 0)*damage(r.wrath.data)*rangedLand*(1+judgeCrit)*holyBonus) end
    if r.aura and c.retributionAura then
        local e=effect(r.aura.data,nil,"A_DAMAGE_SHIELD")
        holy("aura",tableData.takenRate*(value(e)+(e and e.sp or 0)*sp)*holyBonus)
    end
    result.spellHits=judges*rangedLand+result.strikeHits*(t.shieldsworn or 0)*spellLand
        +(rates.ground or 0)*goal.targets*spellLand+(rates.shock or 0)*spellLand+(rates.exorcism or 0)*spellLand
    result.weaponHits=result.autoHits+result.sealHits+result.strikeHits
    result.availableMana=math.max(0,mana)*duration
    result.ironUptime=math.min(1,strikeRate*6)
    local critRate=(result.autoHits+result.sealHits+result.strikeHits)*crit
        +judges*rangedLand*judgeCrit+(rates.shock or 0)*spellLand*spellCrit
    local stacks=math.min(5,critRate*30)*(1-math.exp(-critRate*math.min(30,duration*.5)))
    local vengeance=1+.01*(t.vengeance or 0)*stacks
    result.damage=result.damage*vengeance;result.threat=result.threat*vengeance
    result.vengeance=vengeance
    return result
end
