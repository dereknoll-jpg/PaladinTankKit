local _,P=...

P.gearSlots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CHEST={5},INVTYPE_ROBE={5},
    INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},
    INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_WEAPON={16},
    INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},INVTYPE_RELIC={18}}
local aliases={
    stamina={"ITEM_MOD_STAMINA_SHORT"},strength={"ITEM_MOD_STRENGTH_SHORT"},agility={"ITEM_MOD_AGILITY_SHORT"},
    intellect={"ITEM_MOD_INTELLECT_SHORT"},spirit={"ITEM_MOD_SPIRIT_SHORT"},mp5={"ITEM_MOD_POWER_REGEN0_SHORT","ITEM_MOD_MANA_REGENERATION_SHORT"},
    mana={"ITEM_MOD_MANA_SHORT"},armor={"RESISTANCE0_NAME","ITEM_MOD_ARMOR_SHORT","ITEM_MOD_EXTRA_ARMOR_SHORT"},
    sp={"ITEM_MOD_SPELL_POWER_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE_SHORT"},holy={"ITEM_MOD_HOLY_DAMAGE_SHORT"},
    ap={"ITEM_MOD_ATTACK_POWER_SHORT"},health={"ITEM_MOD_HEALTH_SHORT"},blockValue={"ITEM_MOD_BLOCK_VALUE_SHORT"},
    defense={"ITEM_MOD_DEFENSE_SKILL_SHORT"},dps={"ITEM_MOD_DAMAGE_PER_SECOND_SHORT"}}
local ratings={hit={"ITEM_MOD_HIT_RATING_SHORT",6},meleeHit={"ITEM_MOD_HIT_MELEE_RATING_SHORT",6},
    rangedHit={"ITEM_MOD_HIT_RANGED_RATING_SHORT",7},spellHit={"ITEM_MOD_HIT_SPELL_RATING_SHORT",8},crit={"ITEM_MOD_CRIT_RATING_SHORT",9},
    meleeCrit={"ITEM_MOD_CRIT_MELEE_RATING_SHORT",9},spellCrit={"ITEM_MOD_CRIT_SPELL_RATING_SHORT",11},
    haste={"ITEM_MOD_HASTE_RATING_SHORT",18},dodge={"ITEM_MOD_DODGE_RATING_SHORT",3},
    parry={"ITEM_MOD_PARRY_RATING_SHORT",4},block={"ITEM_MOD_BLOCK_RATING_SHORT",5},
    defense={"ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",2},expertise={"ITEM_MOD_EXPERTISE_RATING_SHORT",24}}
local percentNames={hit={"chance to hit","hit chance"},meleeHit={"melee hit chance"},spellHit={"spell hit chance","spells to hit"},
    crit={"critical strike","crit chance"},haste={"haste","attack speed"},dodge={"dodge"},parry={"parry"},block={"block"},expertise={"dodge and parry","dodged or parried","expertise"}}

function P:ClearGearCache()self.gearCache={};self.gearContext=nil;self.gearCacheCount=0;self.gearSetCounts=nil;self.gearOutfit=nil end

function P:GearTooltipData(link)
    return self:Call(C_TooltipInfo and C_TooltipInfo.GetHyperlink,link)
end

-- Forever's native equip-limit API covers shared categories across slots.
-- The two verified families also work when an item's metadata is loading.
local verifiedCategories={[19325]=722,[21563]=722,[273916]="artisan's tier",[273917]="artisan's tier",
    [273918]="artisan's tier",[273919]="artisan's tier"}
local function englishGearText(self)
    local locale=GetLocale and self:Call(GetLocale) or "enUS"
    return locale=="enUS" or locale=="enGB"
end

local function tooltipLimit(self,item)
    -- Other locales use localized family labels. Wait for the native category
    -- instead of treating an unrecognized translated line as unrestricted.
    if not englishGearText(self) then return nil,nil,false end
    local lines=self:Field(self:GearTooltipData(item.link),"lines")
    if type(lines)~="table" or #lines==0 then return nil,nil,false end
    for _,line in ipairs(lines)do
        local value=self:Field(line,"leftText")
        if type(value)=="string" then
            value=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
            local name,count=value:match("^unique%-equipped:%s*(.-)%s*%((%d+)%)")
            if name then return name,tonumber(count),true end
            name=value:match("^unique%-equipped:%s*(.+)$")
            if name then return name,1,true end
            if value=="unique-equipped" or value=="unique" then return "item:"..item.id,1,true end
        end
    end
    return nil,nil,true
end

function P:GearEquipLimit(item)
    if item.limitRead then return item.limitCategory,item.limitMax,true end
    local category,maximum
    local info=C_Item and C_Item.GetItemUniquenessByID
    if type(info)=="function" then
        local ok,unique,name,count,id=pcall(info,item.link)
        if ok and self:Readable(unique) and type(unique)=="boolean" then
            if self:Readable(name) and type(name)=="string" and name~="" then item.limitName=name:lower() end
            if self:Number(id) and id>0 then category=id
            elseif item.limitName then category=item.limitName
            elseif unique then category="item:"..item.id end
            maximum=self:Number(count) and count>0 and count or 1
            item.limitRead=true
        end
    end
    if not category and C_Item and type(C_Item.GetItemUniqueness)=="function" then
        local ok,id,count=pcall(C_Item.GetItemUniqueness,item.link)
        if ok and self:Number(id) then
            if id>0 then category=id end
            maximum=self:Number(count) and count>0 and count or 1
            item.limitRead=true
        end
    end
    if verifiedCategories[item.id] then
        category=verifiedCategories[item.id]
        maximum=1
    elseif not category and not item.limitRead then
        category,maximum,item.limitRead=tooltipLimit(self,item)
        if not item.limitRead and (type(info)=="function" or (C_Item and C_Item.GetItemUniqueness)
            or not englishGearText(self)) then
            return nil,nil,false
        end
    end
    if category then item.limitRead=true end
    item.limitCategory,item.limitMax=category,maximum or 1
    return category,item.limitMax,true
end

function P:GearLimitMatches(candidate,equipped)
    local a,b=candidate.limitCategory,equipped.limitCategory
    if not a or not b then return false end
    if type(a)==type(b) then return a==b end
    -- A cold native record can leave one item with just a localized tooltip
    -- name. Match the second representation, or wait until it is available.
    local numeric=type(a)=="number" and candidate or equipped
    local name=type(a)=="string" and a or b
    if name:match("^item:%d+$") then return candidate.id==equipped.id end
    numeric.limitName=numeric.limitName or tooltipLimit(self,numeric)
    if not numeric.limitName then return nil end
    return numeric.limitName==name
end

-- Outfit effects and set counts need identity, not a second complete stat
-- comparison for every unrelated item (librams commonly have no raw stats).
function P:ReadGearIdentity(link)
    if not self:Readable(link) or type(link)~="string" then return end
    local id=tonumber(link:match("item:(%d+)"));if not id then return end
    local cached=self.gearCache and self.gearCache[link]
    if cached then return cached end
    local item={id=id,link=link,enchantID=tonumber(link:match("item:%d+:(%d+)")) or 0,setID=self.gearSetItems[id]}
    local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(fn)=="function" then
        local ok,name,_,_,_,_,_,_,_,loc,_,_,classID,subclass,_,_,setID=pcall(fn,link)
        if ok then
            if self:Readable(name) and type(name)=="string" then item.name=name end
            if self:Readable(loc) and type(loc)=="string" then item.equipLoc=loc end
            if self:Number(classID) then item.classID=classID end
            if self:Number(subclass) then item.subclass=subclass end
            if self:Number(setID) and setID>0 then item.setID=setID end
        end
    end
    return item
end

function P:ReadGearItem(link)
    if not self:Readable(link) or type(link)~="string" or not link:find("item:",1,true) then return end
    self.gearCache=self.gearCache or {}
    if self.gearCache[link] then return self.gearCache[link] end
    -- Compare intrinsic gear. Native readers differ on including enchants;
    -- canonicalizing the link removes their stats, procs and warnings alike.
    local enchant=tonumber(link:match("item:%d+:(%d+)")) or 0
    if enchant>0 then
        local plain=link:gsub("(item:%d+:)%d+",function(prefix)return prefix.."0"end,1)
        local base,reason=self:ReadGearItem(plain);if not base then return nil,reason end
        local item={};for key,value in pairs(base)do item[key]=value end
        item.link=link;item.enchantID=enchant
        if not item.partial and not item.pendingWeapon then self.gearCache[link]=item;self.gearCacheCount=(self.gearCacheCount or 0)+1 end
        return item
    end
    local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(fn)~="function" then return end
    local ok,name,_,_,_,required,_,_,_,equipLoc,_,_,classID,subclass,_,_,setID=pcall(fn,link)
    if not ok or not self:Readable(name) or not self:Readable(equipLoc) then return end
    if type(name)~="string" then
        local instant=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
        if type(instant)=="function" then
            local loaded,_,_,_,slot=pcall(instant,link)
            if loaded and self:Readable(slot) and type(slot)=="string" and self.gearSlots[slot] then return nil,"pending" end
        end
        return
    end
    if type(equipLoc)~="string" or not self.gearSlots[equipLoc] then return end
    local raw=self:Call(C_Item and C_Item.GetItemStats or GetItemStats,link)
    if type(raw)~="table" then
        self:Call(C_Item and C_Item.RequestLoadItemDataByID,tonumber(link:match("item:(%d+)")))
        return nil,"pending"
    end
    local item={link=link,id=tonumber(link:match("item:(%d+)")),name=name,equipLoc=equipLoc,stats={},warnings={},
        enchantID=tonumber(link:match("item:%d+:(%d+)")) or 0,
        setID=self:Number(setID) and setID>0 and setID or nil,
        required=self:Number(required) and required or nil,classID=self:Number(classID) and classID or nil,
        subclass=self:Number(subclass) and subclass or nil}
    -- No required-level field is normal for quest rewards. Optional item
    -- metadata and an equip spell do not make ordinary armor unscoreable.
    for key,keys in pairs(aliases)do
        item.stats[key]=0
        for _,token in ipairs(keys)do
            local value,readable=self:Field(raw,token)
            if not readable then item.partial=true;break
            elseif value~=nil then
                if self:Number(value) then item.stats[key]=value else item.partial=true end
                break
            end
        end
    end
    -- The native character baseline averages Fire, Nature, Frost, Shadow and
    -- Arcane. Use the same units for the marginal item contribution.
    item.stats.resist=0
    local schools={"FIRE","NATURE","FROST","SHADOW","ARCANE"}
    for index,schoolName in ipairs(schools) do
        local resistance,readable=self:Field(raw,"RESISTANCE"..(index+1).."_NAME")
        if readable and resistance==nil then
            resistance,readable=self:Field(raw,"ITEM_MOD_"..schoolName.."_RESISTANCE_SHORT")
        end
        if not readable or (resistance~=nil and not self:Number(resistance)) then item.partial=true
        elseif resistance then item.stats.resist=item.stats.resist+resistance/5 end
    end
    local lines=self:Field(self:GearTooltipData(link),"lines")
    item.tooltipReady=type(lines)=="table" and #lines>0
    local percents={}
    local displayedArmor,displayedBonusArmor,displayedBlock,displayedBonusBlock
    local english=englishGearText(self)
    if type(lines)=="table" then
        for _,line in ipairs(lines)do
            local right=self:Field(line,"rightText")
            if english and type(right)=="string" then item.speed=tonumber(right:lower():match("speed%s+([%d%.]+)")) or item.speed end
            local value=self:Field(line,"leftText")
            if type(value)=="string" then
                value=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
                if english and value:find("^classes:") and not value:find("paladin",1,true) then item.unusable=true end
                local displayedDPS=english and tonumber(value:match("([%d%.]+)%s+damage per second"))
                if displayedDPS and item.stats.dps==0 then item.stats.dps=displayedDPS end
                local number=tonumber(value:match("([%d%.]+)%%"))
                -- Never parse set/proc/temporary bonuses as permanent item stats.
                local conditional=value:find("set:",1,true) or value:find("use:",1,true) or value:find("chance on",1,true)
                    or value:find(" for %d+ sec") or value:find("when ",1,true) or value:find("stack",1,true)
                if conditional then item.effects=true;item.special=true end
                local effectLine=value:find("^equip:") or value:find("^use:") or value:find("^chance on hit:")
                if effectLine and conditional and not value:find("set:",1,true)
                    and not self.gearEffectReference[item.id] then item.unratedEffect=true end
                -- Forever's displayed +Defense is skill, not a rating requiring
                -- a nonzero character rating-to-bonus ratio. Never sum aliases.
                if english and not conditional then
                    local defense=tonumber(value:match("^equip:%s*increased defense%s*%+(%d+)"))
                    if defense then percents.defense=defense end
                    local base=tonumber(value:match("^(%d+)%s+armor$"))
                    local bonus=tonumber(value:match("^%+(%d+)%s+armor$"))
                    if base then displayedArmor=base end
                    if bonus then displayedBonusArmor=(displayedBonusArmor or 0)+bonus end
                    local block=tonumber(value:match("^(%d+)%s+block$"))
                    if block then displayedBlock=block end
                    local bonusBlock=tonumber(value:match("^equip: increases the block value of your shield by (%d+)"))
                    if bonusBlock then displayedBonusBlock=bonusBlock end
                    local mp5=tonumber(value:match("^equip: restores (%d+) mana per 5 sec"))
                    if mp5 then item.stats.mp5=mp5 end
                end
                if english then item.speed=tonumber(value:match("speed%s+([%d%.]+)")) or item.speed end
                if english and number and not conditional then
                    local kind
                    if value:find("healing spell",1,true) and value:find("critical",1,true) then kind="healingCrit"
                    elseif value:find("spell",1,true) and value:find("critical",1,true) then kind="spellCrit"
                    elseif value:find("melee",1,true) and value:find("critical",1,true) then kind="meleeCrit"
                    elseif value:find("spell",1,true) and (value:find("hit",1,true)) then kind="spellHit"
                    elseif value:find("ranged",1,true) and value:find("hit",1,true) then kind="rangedHit"
                    elseif value:find("melee",1,true) and value:find("hit",1,true) then kind="meleeHit"
                    elseif value:find("dodge and parry",1,true) then kind="expertise"
                    else
                        for _,key in ipairs({"hit","expertise","dodge","parry","block","crit","haste"})do
                            for _,phrase in ipairs(percentNames[key])do if value:find(phrase,1,true) then kind=key;break end end
                            if kind then break end
                        end
                    end
                    if kind=="block" and value:find("value",1,true) then kind=nil;item.partial=true end
                    if kind then percents[kind]=(percents[kind] or 0)+number end
                end
                if value:find("equip:",1,true) then item.effects=true end
            end
        end
    end
    -- Native tooltips can split intrinsic and extra armor (188 Armor, +80 Armor).
    -- Use their displayed total when both are present; raw stat aliases may
    -- already include the bonus and must never be summed with it again.
    if displayedArmor and displayedBonusArmor then item.stats.armor=displayedArmor+displayedBonusArmor end
    if displayedBlock then item.stats.blockValue=displayedBonusBlock and displayedBlock+displayedBonusBlock
        or math.max(item.stats.blockValue,displayedBlock)
    elseif displayedBonusBlock then item.stats.blockValue=math.max(item.stats.blockValue,displayedBonusBlock) end
    for key,definition in pairs(ratings)do
        local rawValue,readable=self:Field(raw,definition[1])
        if not readable then item.partial=true end
        if (key=="meleeCrit" or key=="spellCrit") and self:Field(raw,"ITEM_MOD_CRIT_RATING_SHORT")~=nil then rawValue=nil end
        if (key=="hit" or key=="meleeHit" or key=="rangedHit" or key=="spellHit") and (percents.hit or percents.meleeHit or percents.rangedHit or percents.spellHit)
            and percents[key]==nil then rawValue=nil end
        if (key=="meleeHit" or key=="rangedHit" or key=="spellHit") and self:Field(raw,"ITEM_MOD_HIT_RATING_SHORT")~=nil then rawValue=nil end
        if percents[key]~=nil then item.stats[key]=percents[key]
        elseif rawValue~=nil then
            local rating=self:Call(GetCombatRating,definition[2])
            local bonus=self:Call(GetCombatRatingBonus,definition[2])
            -- Native level conversion, never retail rating constants. Expertise
            -- can be returned in skill units; require explicit percentage text.
            if key~="expertise" and self:Number(rawValue) and self:Number(rating) and rating>0 and self:Number(bonus) and bonus>0 then
                item.stats[key]=(item.stats[key] or 0)+rawValue*bonus/rating
            elseif self:Number(rawValue) and rawValue==0 then item.stats[key]=item.stats[key] or 0
            else item.partial=true;item.warnings[#item.warnings+1]="Unresolved "..key.." rating" end
        else item.stats[key]=item.stats[key] or 0 end
    end
    if percents.expertise then item.stats.expertise=percents.expertise end
    local weapon=equipLoc=="INVTYPE_WEAPON" or equipLoc=="INVTYPE_WEAPONMAINHAND"
    if weapon and (not self:Number(item.speed) or item.speed<=0 or item.stats.dps<=0) then item.pendingWeapon=true end
    if not next(raw) then item.partial=true end
    if self.gearCacheCount and self.gearCacheCount>150 then self.gearCache={};self.gearCacheCount=0 end
    -- Tooltip/stat data may arrive on different frames. Do not retain a partial
    -- read forever when a later hover could resolve it.
    if not item.partial and not item.pendingWeapon then self.gearCache[link]=item;self.gearCacheCount=(self.gearCacheCount or 0)+1 end
    return item
end

local function nativeHit(self,modifier,rating)
    local flat=self:Call(modifier)
    if not self:Number(flat) then return end
    if type(GetCombatRatingBonus)~="function" then return flat end
    local bonus=self:Call(GetCombatRatingBonus,rating)
    if self:Number(bonus) then return flat+bonus end
end

function P:GearCharacter()
    -- Gear advice never reads combat-secret character values or adds polling.
    if InCombatLockdown() then return end
    local now=GetTime()
    if self.gearContext and now-self.gearContext.at<.5 then return self.gearContext end
    local context={at=now,level=self:Call(UnitLevel,"player"),
        hpPerStamina=self:Call(UnitHPPerStamina,"player"),
        meleeHit=nativeHit(self,GetHitModifier,CR_HIT_MELEE or 6),
        rangedHit=nativeHit(self,GetRangedHitModifier,CR_HIT_RANGED or 7),
        spellHit=nativeHit(self,GetSpellHitModifier,CR_HIT_SPELL or 8)}
    -- Skill units must never be fed into percentage caps.
    if type(GetExpertisePercent)=="function" then
        local ok,mh=pcall(GetExpertisePercent)
        if ok and self:Number(mh) then context.expertise=mh end
    end
    context.furyKnown=false
    for _,id in ipairs({1311649,1311656,20163,20419,20421,20422,20423})do
        if self:IsKnownSpell(id)==true then context.furyKnown=true;break end
    end
    context.spellBlockKnown=self.protectionTalentKnown and self.protectionTalentKnown.block==true
    context.talents=self.talentRanks or {}
    if type(UnitDefenseSkill or UnitDefense)=="function" then
        local ok,base,bonus=pcall(UnitDefenseSkill or UnitDefense,"player")
        if ok and self:Number(base) and self:Number(bonus) then context.defense=base+bonus end
    end
    for _,key in ipairs({"level","hpPerStamina","meleeHit","spellHit","expertise"})do
        if not self:Number(context[key]) then context[key]=nil end
    end
    if self.db.smartGear then self:ReadGearCharacterStats(context) end
    self.gearContext=context
    return context
end
