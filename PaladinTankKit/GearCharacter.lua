local _,P=...
local function clamp(v,lo,hi)return math.max(lo,math.min(hi,v))end
local function copy(t)local c={};for k,v in pairs(t)do c[k]=v end;return c end
local function stat(item,key)return item.stats[key] or 0 end
local goals={balanced={targets=1,hit=.18,duration=60},survival={targets=1,hit=.25,duration=60},
    threat={targets=3,hit=.10,duration=60}}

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
    local reference=self.gearTalentReference and self.gearTalentReference[name]
    if reference then id=reference.id;maxRank=reference.max end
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
    local bonus=tonumber(text:match("additional%s+([%d%.]+)%s+damage"))
    return {damage=damage+(bonus or 0),baseDamage=damage,bonusDamage=bonus or 0,id=known,known=true}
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
    if not self:Number(c.blockValue) then c.blockValue=self:Call(GetBlockValue) end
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
    local attack=numbers(self,UnitAttackPower,"player")
    if attack and attack[1] then c.attackPower=(attack[1] or 0)+(attack[2] or 0)+(attack[3] or 0) end
    c.spellPower=self:Call(GetSpellBonusDamage,2)
    c.schoolSpellPower={}
    for index,school in ipairs({2,4,8,16,32,64})do
        local value=self:Call(GetSpellBonusDamage,index+1)
        if self:Number(value) then c.schoolSpellPower[school]=value end
    end
    c.rangedCrit=self:Call(GetRangedCritChance)
    local resistance,total=0,0
    for school=2,6 do
        local value=nth(self,UnitResistance,2,"player",school)
        if self:Number(value) then resistance=resistance+value;total=total+1 end
    end
    if total==5 then c.resistance=resistance/5 end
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
    c.exorcist=self:IsKnownSpell(415076)==true
    self:GearLearnedRotation(c)
    if not self:Number(c.rangedCrit) and self:Number(c.crit) then c.rangedCrit=math.max(0,c.crit-2*c.gearTalents.conviction) end
    c.retributionAura=false
    for _,id in ipairs(self.gearSpellGroups.aura)do
        if type(self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id))=="table" then
            c.retributionAura=true
            c.rotation.aura={data=self.gearSpellReference[id],id=id,cost=0}
        end
    end
    -- An active short-lived defense is not assumed to last the whole encounter.
    -- Wait for the ordinary out-of-combat snapshot instead of removing guessed bonuses.
    c.temporaryDefense=false
    for _,id in ipairs({1239570,20925,20927,20928,20929,20132,20131,20130,20129,20128})do
        local aura=self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id)
        if type(aura)=="table" then c.temporaryDefense=true end
    end
    -- Vengeance changes native weapon damage; reconstructing a permanent
    -- baseline while it is active would count its expected value twice.
    for _,id in ipairs({20050,1311033,1311015})do
        if type(self:Call(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id))=="table" then c.temporaryDefense=true end
    end
end

function P:GearProjection(item,current,c,setDelta)
    local a=copy(c)
    local function delta(key)return stat(item,key)-stat(current,key)+(setDelta[key] or 0)end
    local strength=delta("strength")*c.strengthMultiplier*c.primaryMultiplier
    local agility=delta("agility")*c.primaryMultiplier
    local intellect=delta("intellect")*c.intellectMultiplier*c.primaryMultiplier
    a.strength=c.strength+strength;a.agility=c.agility+agility
    a.stamina=c.stamina+delta("stamina")*c.primaryMultiplier;a.intellect=c.intellect+intellect
    a.hp=c.hp+delta("stamina")*c.primaryMultiplier*c.hpPerStamina+delta("health")
    a.armor=math.max(0,c.armor+delta("armor")*c.armorMultiplier+2*agility)
    a.mana=math.max(1,c.mana+15*intellect+delta("mana"))
    a.spirit=math.max(0,c.spirit+delta("spirit")*c.primaryMultiplier)
    a.resistance=math.max(0,(c.resistance or 0)+delta("resist"))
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
    a.rangedCrit=(c.rangedCrit or c.crit)+delta("crit")+delta("meleeCrit")+agility*c.critPerAgility
    a.meleeHit=c.meleeHit+delta("hit")+delta("meleeHit")
    a.rangedHit=(c.rangedHit or c.meleeHit)+delta("hit")+delta("rangedHit")
    a.spellHit=c.spellHit+delta("hit")+delta("spellHit")
    a.expertise=c.expertise+delta("expertise")
    a.haste=math.max(-90,c.haste+delta("haste"))
    a.speed=c.speed*(1+c.haste/100)/(1+a.haste/100)
    local weapon=item.equipLoc=="INVTYPE_WEAPON" or item.equipLoc=="INVTYPE_WEAPONMAINHAND"
    if weapon then
        if not self:Number(item.speed) or not self:Number(current.speed) or item.speed<=0 or current.speed<=0 then return end
        if (not item.empty and stat(item,"dps")<=0) or stat(current,"dps")<=0 then return end
        a.speed=a.speed*item.speed/current.speed
    end
    a.weaponDPS=math.max(0,c.weaponDPS+((delta("ap")+2*strength)/14
        +(weapon and delta("dps") or 0))*(1+c.haste/100)*c.damageMultiplier)*(1+a.haste/100)/(1+c.haste/100)
    a.attackPower=(c.attackPower or 0)+delta("ap")+2*strength
    a.spellDelta=(c.spellDelta or 0)+delta("sp")+delta("holy")+.12*((c.gearTalents or {}).champion or 0)*intellect
    a.genericSpellDelta=(c.genericSpellDelta or 0)+delta("sp")+.12*((c.gearTalents or {}).champion or 0)*intellect
    return a
end

-- Analytical reference encounter, not a raid simulator. Every assumption is in
-- GEAR_MODEL.md. Both pieces face identical hits based on the original snapshot.
function P:GearMetrics(a,c,goal,level,effects)
    return self:EvaluateGearLoadout(a,c,goal,level,effects or {})
end

local function goalRatio(after,before,weights)
    return (after.survival/before.survival)^weights.survival
        * (after.threat/before.threat)^weights.threat * (after.mana/before.mana)^weights.mana
end

local minGain=.000001
local function pieceUpgradePercent(self,candidate,current,c,goal,level,before,weights,gain)
    -- Strip item power while keeping the original swing speed and weapon/shield
    -- setup. Bare hands or removing the ability to block would change the role.
    local neutral={empty=true,stats={},equipLoc=candidate.equipLoc,speed=current.speed}
    local setDelta,unmeasurable=self:CharacterGearSetDelta(neutral,current,c)
    if not setDelta or unmeasurable then return end
    local state=self:GearProjection(neutral,current,c,setDelta)
    if not state then return end
    local _,effects=self:GearSwapEffects(neutral,current,c)
    local baseline=self:GearMetrics(state,c,goal,level,effects)
    if not baseline then return end
    -- Normalize all three outcomes to the equipped outfit. The old piece
    -- contributes 1 - baseline; the swap adds gain to that contribution.
    local oldValue=1-goalRatio(baseline,before,weights)
    if not self:Number(oldValue) or oldValue<=minGain then return end
    local percent=100*gain/oldValue
    if self:Number(percent) then return percent end
end

function P:CharacterGearUpgrade(candidate,current,context,measurePiece)
    if not context then return nil,"stats" end
    if context.temporaryDefense then return nil,"buff" end
    local c=copy(context)
    for _,key in ipairs({"hp","armor","mana","strength","agility","stamina","intellect","spirit","hpPerStamina",
        "defense","dodge","parry","block","crit","spellCrit","haste","regen","castingRegen","speed","weaponDPS",
        "meleeHit","spellHit","expertise","strengthMultiplier","intellectMultiplier","armorMultiplier","blockMultiplier",
        "reverence","sealMultiplier","shieldTalent","level","primaryMultiplier","damageMultiplier"})do if not self:Number(c[key]) then return nil,"stats" end end
    if c.hp<=0 or c.mana<=0 or c.speed<=0 or c.hpPerStamina<=0 or type(c.hasShield)~="boolean" then return nil,"stats" end
    if c.hasShield and not self:Number(c.blockValue) then return nil,"stats" end
    if not c.hasShield then c.blockValue=0 end
    if not c.rotation and (not c.groundDamage or not c.holyDamage or not c.furyDamage) then return end
    if c.rotation and (not self:Number(c.spellPower) or (c.rotation.strike and not self:Number(c.attackPower))) then return nil,"stats" end
    if c.at and c.rotation and (c.rotation.judgement or c.rotation.wrath or c.rotation.swift) and not self:Number(c.rangedHit) then
        return nil,"stats"
    end
    if c.rotation and c.rotation.unresolvedCost then return nil,"spell" end
    c.gearTalents=c.gearTalents or self:GearCurrentTalents(c)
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
    local measurablePiece=(stat(current,"agility")==0 or (c.dodgePerAgility and c.critPerAgility))
        and (stat(current,"intellect")==0 or c.critPerIntellect)
    c.dodgePerAgility=c.dodgePerAgility or 0;c.critPerAgility=c.critPerAgility or 0;c.critPerIntellect=c.critPerIntellect or 0
    if not self:Number(c.spiritRegen) then
        c.spiritRegen=math.max(0,(c.regen-c.castingRegen)/math.max(.001,1-c.reverence))
    end
    c.spiritShare=self:Number(c.spiritCasting) and c.spiritRegen>0 and clamp(c.spiritCasting/c.spiritRegen,0,1) or c.reverence
    local setDelta,protected=self:CharacterGearSetDelta(candidate,current,c)
    if not setDelta then return end
    local required=math.max(candidate.required or 0,candidate.classID==4 and candidate.subclass==4 and 40 or 0)
    local level=math.max(c.level,math.min(60,required))
    local goal=copy(goals[self.db.gearProfile] or goals.balanced);goal.level=level
    local beforeEffects,afterEffects,unrated=self:GearSwapEffects(candidate,current,c)
    if c.activeGearProc then return nil,"buff" end
    -- A missing effect model does not cancel the real stat/rotation comparison.
    -- Keep coverage information internal; the player sees the calculated verdict.
    local after=self:GearProjection(candidate,current,c,setDelta)
    if not after then return end
    local beforeMetrics=self:GearMetrics(c,c,goal,level,beforeEffects)
    local afterMetrics=self:GearMetrics(after,c,goal,level,afterEffects)
    if not beforeMetrics or not afterMetrics then return end
    local weights=self:GearGoalWeights(beforeMetrics,afterMetrics,goal)
    local ratio=goalRatio(afterMetrics,beforeMetrics,weights)
    if not self:Number(ratio) then return end
    local gain=ratio-1
    local cap=(level+(self.db.gearEnemyOffset or 3))*5+125
    local unsafe=self.db.gearProfile~="threat" and ((c.defense>=cap and after.defense<cap)
        or (beforeMetrics.burstHits>=2 and afterMetrics.burstHits<2))
    local yes=not unsafe and gain>minGain
    local piecePercent
    if measurePiece and yes and measurablePiece and not current.empty then
        piecePercent=pieceUpgradePercent(self,candidate,current,c,goal,level,beforeMetrics,weights,gain)
    end
    local overallPercent=math.max(0,gain*100)
    return {yes=yes,percent=overallPercent,overallPercent=overallPercent,piecePercent=piecePercent,
        gain=gain,newScore=ratio,oldScore=1,safetyGuard=unsafe,
        estimatedEffects=unrated or protected or false,
        requiresLevel=required>c.level and required<=60 and required or nil,before=beforeMetrics,after=afterMetrics,weights=weights}
end
