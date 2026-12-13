local _,P=...
local function clamp(v,lo,hi)return math.max(lo,math.min(hi,v))end
local function copy(t)local c={};for k,v in pairs(t)do c[k]=v end;return c end
local function stat(item,key)return item.stats[key] or 0 end
local goals={balanced={survival=.60,threat=.30,mana=.10,targets=1,hit=.18},
    survival={survival=.85,threat=.10,mana=.05,targets=1,hit=.25},
    threat={survival=.30,threat=.55,mana=.15,targets=3,hit=.10}}

-- Native return values must be checked individually before any arithmetic.
local function numbers(p,fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g=pcall(fn,...)
    if not ok then return end
    local values={}
    for i,v in pairs({a,b,c,d,e,f,g})do if p:Number(v) then values[i]=v end end
    return values
end
local function nth(p,fn,index,...)
    local values=numbers(p,fn,...);return values and values[index]
end
function P:GearTalent(context,name,id,maxRank)
    local ranks=context.talents or {}
    local info=self:SpellInfo(id)
    local localized=info and info.name
    local rank=(type(localized)=="string" and ranks[localized:lower()]) or ranks[name] or 0
    return self:Number(rank) and clamp(rank,0,maxRank) or 0
end
function P:SpiritManaRate(spirit)
    return math.min(math.max(0,spirit),50)/4+math.max(0,spirit-50)/8
end

-- Read current displayed damage, including the client's rank/talent/buff math.
-- Only the differential SP coefficient is applied to the replacement piece.
function P:GearSpellDamage(ids,context)
    local known
    for _,id in ipairs(ids)do if self:IsKnownSpell(id)==true then known=id end end
    if not known then return {damage=0,known=false} end
    local text=self:Call(C_Spell and C_Spell.GetSpellDescription,known)
    if type(text)~="string" then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub(",",""):lower()
    local damage=tonumber(text:match("([%d%.]+)%s+holy damage"))
    local _,finish=text:find("[%d%.]+%s+holy damage")
    local low,high=(finish and text:sub(1,finish) or ""):match("([%d%.]+)%s+to%s+([%d%.]+)%s+holy damage")
    if low and high then damage=(tonumber(low)+tonumber(high))/2 end
    if not damage or damage<=0 then return end
    return {damage=damage,known=true}
end

function P:ReadGearCharacterStats(c)
    c.hp=self:Call(UnitHealthMax,"player")
    c.armor=nth(self,UnitArmor,2,"player")
    c.mana=self:Call(UnitPowerMax,"player",0)
    c.strength=nth(self,UnitStat,2,"player",1)
    c.agility=nth(self,UnitStat,2,"player",2)
    c.stamina=nth(self,UnitStat,2,"player",3)
    c.intellect=nth(self,UnitStat,2,"player",4)
    c.spirit=nth(self,UnitStat,2,"player",5)
    c.dodge=self:Call(GetDodgeChance);c.parry=self:Call(GetParryChance)
    c.block=self:Call(GetBlockChance);c.blockValue=self:Call(GetShieldBlock)
    c.crit=self:Call(GetCritChance);c.spellCrit=self:Call(GetSpellCritChance,2)
    c.haste=self:Call(GetMeleeHaste)
    if not self:Number(c.haste) then c.haste=self:Call(GetHaste) end
    local regen=numbers(self,GetManaRegen)
    c.regen=regen and regen[1];c.castingRegen=regen and regen[2]
    local spiritRegen=numbers(self,GetManaRegenFromSpirit)
    c.spiritRegen=spiritRegen and spiritRegen[1];c.spiritCasting=spiritRegen and spiritRegen[2]
    c.dodgeFromAgility=self:Call(GetDodgeChanceFromAttribute)
    c.critFromAgility=self:Call(GetCritChanceFromAgility,"player")
    if not self:Number(c.critFromAgility) and self:Number(c.agility) then
        c.critFromAgility=self:Call(GetCritChanceFromStat,2,c.agility)
    end
    c.critFromIntellect=self:Call(GetSpellCritChanceFromIntellect,"player")
    if not self:Number(c.critFromIntellect) and self:Number(c.intellect) then
        c.critFromIntellect=self:Call(GetCritChanceFromStat,4,c.intellect)
    end
    c.speed=nth(self,UnitAttackSpeed,1,"player")
    local damage=numbers(self,UnitDamage,"player")
    if damage and damage[1] and damage[2] and self:Number(c.speed) and c.speed>0 then
        c.weaponDPS=(damage[1]+damage[2])/(2*c.speed)
        c.damageMultiplier=damage[7]
    end
    c.hasShield=self:Call(C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield)
    if type(c.hasShield)~="boolean" then c.hasShield=self:Call(IsEquippedItemType,"Shields") end
    c.strengthMultiplier=1+.02*self:GearTalent(c,"divine strength",20262,5)
    c.intellectMultiplier=1+.02*self:GearTalent(c,"divine intellect",20257,5)
    c.armorMultiplier=1+.02*self:GearTalent(c,"toughness",20143,5)
    c.shieldTalent=self:GearTalent(c,"shield specialization",20150,2)
    c.blockMultiplier=1+.15*c.shieldTalent
    c.reverence=.15*self:GearTalent(c,"reverence",1310899,2)
    c.sealMultiplier=1+.03*self:GearTalent(c,"improved seals",20224,5)
    -- The all-threat multiplier cancels in a before/after ratio. Holy's
    -- additional multiplier does not cancel relative to white damage.
    c.holyThreatMultiplier=self:IsKnownSpell(25780)==true and 1.9 or 1
    c.primaryMultiplier=1
    for _,id in ipairs({20217,25898})do
        local aura=self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id)
        if type(aura)=="table" then c.primaryMultiplier=1.1 end
    end
    c.groundDamage=self:GearSpellDamage(self.definitions.ground.ids,c)
    c.holyDamage=self:GearSpellDamage(self.definitions.holy.ids,c)
    c.furyDamage=self:GearSpellDamage({1311649,1311656,20163,20419,20421,20422,20423},c)
    -- An active short-lived defense is not assumed to last the whole encounter.
    -- Wait for the ordinary out-of-combat snapshot instead of removing guessed bonuses.
    c.temporaryDefense=false
    for _,id in ipairs({1239570,20925,20927,20928,20929,20132,20131,20130,20129,20128})do
        local aura=self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id)
        if type(aura)=="table" then c.temporaryDefense=true end
    end
end

function P:GearProjection(item,current,c,setDelta)
    local a=copy(c)
    local function delta(key)return stat(item,key)-stat(current,key)+(setDelta[key] or 0)end
    local strength=delta("strength")*c.strengthMultiplier*c.primaryMultiplier
    local agility=delta("agility")*c.primaryMultiplier
    local intellect=delta("intellect")*c.intellectMultiplier*c.primaryMultiplier
    a.hp=c.hp+delta("stamina")*c.primaryMultiplier*c.hpPerStamina+delta("health")
    a.armor=math.max(0,c.armor+delta("armor")*c.armorMultiplier+2*agility)
    a.mana=math.max(1,c.mana+15*intellect+delta("mana"))
    a.spirit=math.max(0,c.spirit+delta("spirit")*c.primaryMultiplier)
    local spiritBase=self:SpiritManaRate(c.spirit)
    -- Native Spirit-only rates capture current regeneration modifiers. The
    -- verified Forever curve supplies the before/after slope, including 50 Spirit.
    local spiritScale=spiritBase>0 and c.spiritRegen/spiritBase or 1
    local spiritChange=(self:SpiritManaRate(a.spirit)-spiritBase)*spiritScale
    a.regen=math.max(0,c.regen+spiritChange+delta("mp5")/5)
    a.castingRegen=math.max(0,c.castingRegen+spiritChange*c.spiritShare+delta("mp5")/5)
    a.defense=c.defense+delta("defense")
    local defenseChance=.04*delta("defense")
    a.dodge=c.dodge+delta("dodge")+defenseChance+agility*c.dodgePerAgility
    a.parry=c.parry+delta("parry")+defenseChance
    a.block=c.hasShield and c.block+delta("block")+defenseChance or 0
    a.blockValue=c.hasShield and math.max(0,c.blockValue+(delta("blockValue")+strength/20)*c.blockMultiplier) or 0
    a.crit=c.crit+delta("crit")+delta("meleeCrit")+agility*c.critPerAgility
    a.spellCrit=c.spellCrit+delta("crit")+delta("spellCrit")+intellect*c.critPerIntellect
    a.meleeHit=c.meleeHit+delta("hit")+delta("meleeHit")
    a.spellHit=c.spellHit+delta("hit")+delta("spellHit")
    a.expertise=c.expertise+delta("expertise")
    a.haste=math.max(-90,c.haste+delta("haste"))
    a.speed=c.speed*(1+c.haste/100)/(1+a.haste/100)
    local weapon=item.equipLoc=="INVTYPE_WEAPON" or item.equipLoc=="INVTYPE_WEAPONMAINHAND"
    if weapon then
        if not self:Number(item.speed) or not self:Number(current.speed) or item.speed<=0 or current.speed<=0 then return end
        if stat(item,"dps")<=0 or stat(current,"dps")<=0 then return end
        a.speed=a.speed*item.speed/current.speed
    end
    a.weaponDPS=math.max(0,c.weaponDPS+((delta("ap")+2*strength)/14
        +(weapon and delta("dps") or 0))*(1+c.haste/100)*c.damageMultiplier)*(1+a.haste/100)/(1+c.haste/100)
    a.spellDelta=delta("sp")+delta("holy")
    return a
end

-- Analytical reference encounter, not a raid simulator. Every assumption is in
-- GEAR_MODEL.md. Both pieces face identical hits based on the original snapshot.
function P:GearMetrics(a,c,goal,level)
    local offset=self.db.gearEnemyOffset or 3
    local reduction=self:Call(C_PaperDollInfo and C_PaperDollInfo.GetArmorEffectiveness,a.armor,level+offset)
    if not self:Number(reduction) or reduction<0 or reduction>1 then return end
    reduction=math.min(.75,reduction)
    local defense=a.defense-(level+offset)*5
    local miss=clamp((5+.04*defense)/100,0,1)
    local dodge=clamp((a.dodge-.2*offset)/100,0,1-miss)
    local parry=clamp((a.parry-.2*offset)/100,0,1-miss-dodge)
    local block=c.hasShield and clamp((a.block-.2*offset)/100,0,1-miss-dodge-parry) or 0
    local crit=clamp((5-.04*defense)/100,0,1-miss-dodge-parry-block)
    local hit=c.hp*goal.hit*(1-reduction)
    local physical=(1-miss-dodge-parry+crit)*hit-block*math.min(hit,a.blockValue)
    -- 80% physical / 20% magic. No invented uptime for Shieldsworn, Holy Shield,
    -- Redoubt, Fury absorbs, resistance procs or healer throughput.
    local damage=.8*physical/(c.hp*goal.hit)+.2
    local survival=math.max(1,a.hp)/math.max(.01,damage)
    local caps=({{5,4},{5.5,6},{6,11},{8,17}})[offset+1]
    local meleeMiss=math.max(0,caps[1]-a.meleeHit)/100
    local avoided=math.max(0,5+.5*offset-a.expertise)/100+math.max(0,(offset==3 and 14 or 5+.5*offset)-a.expertise)/100
    local landed=clamp(1-meleeMiss-avoided,0,1)
    local spellLand=clamp(1-math.max(0,caps[2]-a.spellHit)/100,0,1)
    local meleeCrit=clamp(a.crit/100,0,landed)
    local spellCrit=clamp(a.spellCrit/100,0,1)
    local threat=a.weaponDPS*.6*(landed+meleeCrit)
    local holyThreat=self:Number(c.holyThreatMultiplier) and c.holyThreatMultiplier or 1
    local sp=a.spellDelta or 0
    if c.groundDamage.known then threat=threat+holyThreat*math.max(0,c.groundDamage.damage+.336*sp)/8*goal.targets*spellLand*(1+.5*spellCrit) end
    if c.furyDamage.known then threat=threat+holyThreat*math.max(0,c.furyDamage.damage+.1*sp*c.sealMultiplier)/a.speed
        *clamp(1-meleeMiss,0,1)*(1+meleeCrit) end
    if c.holyDamage.known and c.hasShield then
        local blocksPerSecond=math.min(.4,goal.targets*.5*block)
        threat=threat+holyThreat*1.2*math.max(0,c.holyDamage.damage+.08*sp)*blocksPerSecond*spellLand*(1+.5*spellCrit)
    end
    local procs=goal.targets*.5*block*.5*c.shieldTalent
    local blockMana=c.hasShield and a.mana*.04*procs/(1+3*procs) or 0
    -- Sixty seconds spending mana and ten seconds of recovery. No overheal,
    -- consumables or assumed mana-on-hit returns are credited.
    local mana=a.mana+60*(a.castingRegen+blockMana)+10*a.regen
    return {survival=survival,threat=math.max(.001,threat),mana=mana,block=block,
        blockMana=blockMana,physical=physical,regen=a.regen,castingRegen=a.castingRegen,crit=crit}
end

function P:CharacterGearUpgrade(candidate,current,context)
    if not context or context.temporaryDefense then return end
    local c=copy(context)
    for _,key in ipairs({"hp","armor","mana","strength","agility","stamina","intellect","spirit","hpPerStamina",
        "defense","dodge","parry","block","crit","spellCrit","haste","regen","castingRegen","speed","weaponDPS",
        "meleeHit","spellHit","expertise","strengthMultiplier","intellectMultiplier","armorMultiplier","blockMultiplier",
        "reverence","sealMultiplier","shieldTalent","level","primaryMultiplier","damageMultiplier"})do if not self:Number(c[key]) then return end end
    if c.hp<=0 or c.mana<=0 or c.speed<=0 or c.hpPerStamina<=0 or type(c.hasShield)~="boolean" then return end
    if c.hasShield and not self:Number(c.blockValue) then return end
    if not c.hasShield then c.blockValue=0 end
    if not c.groundDamage or not c.holyDamage or not c.furyDamage then return end
    local function perPoint(total,attribute)
        if self:Number(total) and attribute>0 then return math.max(0,total/attribute) end
    end
    c.dodgePerAgility=perPoint(c.dodgeFromAgility,c.agility)
    c.critPerAgility=perPoint(c.critFromAgility,c.agility)
    c.critPerIntellect=perPoint(c.critFromIntellect,c.intellect)
    local agilityDelta=stat(candidate,"agility")-stat(current,"agility")
    local intellectDelta=stat(candidate,"intellect")-stat(current,"intellect")
    if agilityDelta~=0 and (not c.dodgePerAgility or not c.critPerAgility) then return end
    if intellectDelta~=0 and not c.critPerIntellect then return end
    c.dodgePerAgility=c.dodgePerAgility or 0;c.critPerAgility=c.critPerAgility or 0;c.critPerIntellect=c.critPerIntellect or 0
    if not self:Number(c.spiritRegen) then
        c.spiritRegen=math.max(0,(c.regen-c.castingRegen)/math.max(.001,1-c.reverence))
    end
    c.spiritShare=self:Number(c.spiritCasting) and c.spiritRegen>0 and clamp(c.spiritCasting/c.spiritRegen,0,1) or c.reverence
    local setDelta,protected=self:CharacterGearSetDelta(candidate,current,c)
    if not setDelta then return end
    -- Resist distribution and encounter schools are not simulated. Preserve an
    -- existing resistance set breakpoint instead of pretending its value is zero.
    if (setDelta.resist or 0)<0 then protected=true end
    local required=math.max(candidate.required or 0,candidate.classID==4 and candidate.subclass==4 and 40 or 0)
    local level=math.max(c.level,math.min(60,required))
    local goal=goals[self.db.gearProfile] or goals.balanced
    local after=self:GearProjection(candidate,current,c,setDelta)
    if not after then return end
    local beforeMetrics=self:GearMetrics(c,c,goal,level)
    local afterMetrics=self:GearMetrics(after,c,goal,level)
    if not beforeMetrics or not afterMetrics then return end
    local ratio=1
    for _,key in ipairs({"survival","threat","mana"})do ratio=ratio*(afterMetrics[key]/beforeMetrics[key])^goal[key] end
    if not self:Number(ratio) then return end
    local gain=ratio-1
    return {yes=not protected and gain>.000001,percent=math.max(0,gain*100),gain=gain,newScore=ratio,oldScore=1,
        requiresLevel=required>c.level and required<=60 and required or nil,before=beforeMetrics,after=afterMetrics}
end
