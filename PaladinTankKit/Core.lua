local _, PTK = ...

PTK.version = "3.0.3"
-- Forever marking is player-triggered. The retained queue is never armed in this mode.
PTK.assistedMarking = true
PTK.timerKeys = {"seal", "ground", "justice", "holy", "bulwark"}
local freshFeatures={"actionBarArtwork","unitFramePlayer","unitFrameTarget","unitFrameTargetTarget",
    "unitFrameParty","unitFrameRaid","unitFrameBoP","unitFrameFreedom","unitFrameLayOnHands","unitFrameManaRule"}
PTK.defaults = { enabled = true, locked = true, scale = 1, horizon = 30,
    warnings = true, showForbearance = true, idleFade = true, groundDuration = 8,
    autoMark = true, bossNotes = true, effects = true, reducedMotion = false,
    warnFury=true, warnAura=true, warnShield=true, warningSounds=true,
    trackSeal=true, trackGround=true, trackJustice=true, trackHoly=true, trackBulwark=true,
    showIronCreed=true, showSpellBlock=true, showBulwarkActive=true, forbearanceAware=true,
    warnCleanse=true, encounterCues=true, protectionExpiryCue=true, bulwarkFill=true,
    warnMissingShield=true,gearAdvice=true,bisHighlights=true,smartGear=true,gearSetGuard=true,
    gearProfile="balanced",allowLighterArmor=false,farmList=true,bisProfile="budget",preferredAura="devotion",
    metalSkin=true,stateAnimations=true,castBarStyle=false,showDI=true,diAllowRaid=false,diHealersOnly=false,diPreferred="",diPreferredOnly=false,wardrobe=true,
    gearEnemyOffset=3,autoOpenNotes=true,
    actionBarArtwork=false,actionBarHotkeys=true,actionBarMacroNames=true,actionBarEmptySlots=false,actionBarEdgeSnap=true,
    actionBarBackplate=true,actionBarPageLock=false,
    unitFramePlayer=false,unitFrameTarget=false,unitFrameTargetTarget=false,unitFrameParty=false,
    unitFrameArtwork=true,unitFrameSurnames=true,unitFramePlayerCast=true,unitFrameTargetCast=true,unitFrameTargetTargetCast=true,
    snapToGrid=true,unitFramePartyGrouped=true,unitFramePartyActions=true,
    unitFrameRaid=false,unitFrameRaidLayout="auto",unitFrameRaidSort="roster",
    unitFrameRaidScale20=1,unitFrameRaidScale40=1,unitFrameRaidBuffs="off",unitFrameRaidDebuffs="off",unitFrameRaidActions=true,
    unitFrameRaidName=true,unitFrameRaidHealthText="off",unitFrameRaidManaText="off",
    unitFramesLocked=true,unitFrameBoP=false,unitFrameFreedom=false,unitFrameLayOnHands=false,unitFrameHealthText="number",
    unitFrameDivineProtection=false,unitFrameCleanse=false,
    unitFrameBuffs="off",unitFrameDebuffs="off",unitFrameBuffTimers=true,unitFrameAuraLimit=15,
    unitFrameTargetBuffs="off",unitFrameTargetDebuffs="off",unitFrameTargetTargetBuffs="off",unitFrameTargetTargetDebuffs="off",
    unitFramePartyBuffs="off",unitFramePartyDebuffs="off",unitFrameManaRule=false }
for _,key in ipairs(freshFeatures) do PTK.defaults[key]=true end
PTK.definitions = {
    seal = { label = "Seal", ids = {
        20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293,
        21082, 20162, 20305, 20306, 20307, 20308, 20164,
        20165, 20347, 20348, 20349, 20166, 20356, 20357,
        20375, 20915, 20918, 20919, 20920,
        1311649, 1311656, 20163, 20419, 20421, 20422, 20423},
        icon = "Interface\\Icons\\Spell_Holy_SealOfFury" },
    fury = { label = "Righteous Fury", ids = {25780}, icon = "Interface\\Icons\\Spell_Holy_SealOfFury" },
    ground = { label = "Consecration", ids = {26573, 20116, 20922, 20923, 20924},
        icon = "Interface\\Icons\\Spell_Holy_InnerFire" },
    justice = { label = "Hammer of Justice", ids = {853, 5588, 5589, 10308},
        icon = "Interface\\Icons\\Spell_Holy_SealOfMight" },
    holy = { label = "Holy Shield", ids = {1239570, 20925, 20927, 20928},
        icon = "Interface\\Icons\\Spell_Holy_BlessingOfProtection" },
    bulwark = { label = "Templar's Bulwark", ids = {1311015}, talentOnly = true,
        icon = "Interface\\Icons\\Spell_Holy_PowerWordShield" },
    forbearance = { label = "Forbearance", ids = {25771}, icon = "Interface\\Icons\\Spell_Holy_RemoveCurse" },
}

-- Always test for secrecy BEFORE a nil comparison, boolean test, arithmetic or indexing.
function PTK:Readable(value)
    return not (issecretvalue and issecretvalue(value))
end

function PTK:Call(fn, ...)
    if type(fn) ~= "function" then return nil, false end
    local ok, value = pcall(fn, ...)
    if not ok or not self:Readable(value) then return nil, false end
    return value, true
end

function PTK:Number(value)
    return self:Readable(value) and type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

function PTK:Field(object, key)
    if not self:Readable(object) or type(object) ~= "table" then return nil end
    return self:Call(function() return object[key] end)
end

function PTK:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cfff0c878Paladin TankKit|r  " .. message)
end

function PTK:InitializeDB()
    if type(PaladinTankKitDB) ~= "table" then PaladinTankKitDB = {} end
    self.db = PaladinTankKitDB
    if next(self.db) then
        -- Older profiles treated missing options as off, including saves from before action-bar skinning.
        for _,key in ipairs(freshFeatures) do
            if self.db[key]==nil then self.db[key]=false end
        end
    else
        self:InitializeStarterProfile()
    end
    if self.db.unitFrameCastDefaultsMigrated~=true then
        -- Earlier builds wrote their off defaults even if the user never
        -- touched the controls. Apply the new defaults once to those saves.
        self.db.unitFrameTargetCast=true
        self.db.unitFrameTargetTargetCast=true
        self.db.unitFrameCastDefaultsMigrated=true
    end
    if type(self.db.unitFrameRaidBuffs)=="boolean" then
        self.db.unitFrameRaidBuffs=self.db.unitFrameRaidBuffs and "all" or "off"
    end
    if self.db.unitFrameRaidDebuffs==nil then self.db.unitFrameRaidDebuffs=self.db.unitFrameDebuffs end
    for _, group in ipairs({"Target","TargetTarget","Party"}) do
        local buffKey,debuffKey="unitFrame"..group.."Buffs","unitFrame"..group.."Debuffs"
        if self.db[buffKey]==nil then
            self.db[buffKey]=self.db.unitFrameBuffs
            if group=="Party" and self.db[buffKey]=="all" and self.db.unitFrameHidePartyBuffs then
                self.db[buffKey]="consumables"
            end
        end
        if self.db[debuffKey]==nil then self.db[debuffKey]=self.db.unitFrameDebuffs end
    end
    if not self.db.unitFrameAuraRowsMigrated then
        if self.db.unitFrameAuraLimit==5 then self.db.unitFrameAuraLimit=self.defaults.unitFrameAuraLimit end
        self.db.unitFrameAuraRowsMigrated=true
    end
    for key, value in pairs(self.defaults) do
        if type(self.db[key]) ~= type(value) then self.db[key] = value end
    end
    for _, key in ipairs({"scale", "horizon", "groundDuration"}) do
        if not self:Number(self.db[key]) then self.db[key] = self.defaults[key] end
    end
    self.db.scale = math.max(0.75, math.min(1.5, self.db.scale))
    if self.db.horizon ~= 15 and self.db.horizon ~= 30 and self.db.horizon ~= 60 then self.db.horizon = 30 end
    self.db.groundDuration = math.max(4, math.min(20, self.db.groundDuration))
    if not self:Number(self.db.gearEnemyOffset) then self.db.gearEnemyOffset=3 end
    self.db.gearEnemyOffset=math.max(0,math.min(3,math.floor(self.db.gearEnemyOffset)))
    if not ({balanced=true,survival=true,threat=true})[self.db.gearProfile] then self.db.gearProfile="balanced" end
    if not ({budget=true,hit=true,allin=true})[self.db.bisProfile] then self.db.bisProfile="budget" end
    if not ({devotion=true,retribution=true,fire=true,frost=true,shadow=true})[self.db.preferredAura] then self.db.preferredAura="devotion" end
    if type(self.db.bisCollected)~="table" then self.db.bisCollected={} end
    if type(self.db.observedDurations)~="table" then self.db.observedDurations={} end
    if type(self.db.unitFramePositions)~="table" then self.db.unitFramePositions={} end
    if self.db.unitFrameRaidLayout~="20" and self.db.unitFrameRaidLayout~="40" then self.db.unitFrameRaidLayout="auto" end
    if self.db.unitFrameRaidSort~="role" then self.db.unitFrameRaidSort="roster" end
    if type(self.db.unitFrameRaidPositions)~="table" then self.db.unitFrameRaidPositions={} end
    for _, layout in ipairs({"20","40"}) do
        if type(self.db.unitFrameRaidPositions[layout])~="table" then self.db.unitFrameRaidPositions[layout]={} end
    end
    for _, key in ipairs({"unitFrameRaidScale20","unitFrameRaidScale40"}) do
        local scale=self.db[key]
        self.db[key]=self:Number(scale) and math.max(.60,math.min(1.50,scale)) or self.defaults[key]
    end
    local valueModes={off=true,number=true,percent=true,both=true}
    for _, key in ipairs({"unitFrameHealthText","unitFrameRaidHealthText","unitFrameRaidManaText"}) do
        if not valueModes[self.db[key]] then self.db[key]=self.defaults[key] end
    end
    local buffModes={off=true,all=true,world=true,flask=true,consumables=true}
    for _, key in ipairs({"unitFrameBuffs","unitFrameTargetBuffs","unitFrameTargetTargetBuffs","unitFramePartyBuffs"}) do
        if not buffModes[self.db[key]] and not (key=="unitFramePartyBuffs" and self.db[key]=="paladin") then
            self.db[key]="off"
        end
    end
    if not buffModes[self.db.unitFrameRaidBuffs] and self.db.unitFrameRaidBuffs~="paladin" then self.db.unitFrameRaidBuffs="off" end
    local debuffModes={off=true,all=true,cleanse=true}
    for _, key in ipairs({"unitFrameDebuffs","unitFrameTargetDebuffs","unitFrameTargetTargetDebuffs","unitFramePartyDebuffs","unitFrameRaidDebuffs"}) do
        if not debuffModes[self.db[key]] then self.db[key]="off" end
    end
    local auraLimit=self.db.unitFrameAuraLimit
    self.db.unitFrameAuraLimit=self:Number(auraLimit) and math.max(1,math.min(20,math.floor(auraLimit))) or self.defaults.unitFrameAuraLimit
    self.memory, self.spells, self.byID, self.byName = {}, {}, {}, {}
    self.used, self.cooldownTimers, self.readyUntil = {}, {}, {}
end

function PTK:DiscoverSpells()
    self.spells, self.byID, self.byName = {}, {}, {}
    for key, def in pairs(self.definitions) do
        local spell = { name = def.label, icon = def.icon, known = false, names = {}, ids = def.ids }
        for _, id in ipairs(def.ids) do
            self.byID[id] = key
            local info = self:SpellInfo(id)
            if type(info) == "table" then
                if self:Readable(info.name) and type(info.name) == "string" then
                    spell.names[info.name] = true
                    self.byName[info.name] = key
                    spell.name = info.name
                end
                local known = self:IsKnownSpell(id)
                if known == true then
                    spell.known, spell.id = true, id
                    if self:Readable(info.iconID) and info.iconID then spell.icon = info.iconID end
                end
            end
        end
        self.spells[key] = spell
        if def.talentOnly and not spell.known then
            self.used[key], self.cooldownTimers[key], self.readyUntil[key] = nil, nil, nil
        end
    end
    self.spells.seal.name = "Seal"
    if self.activeSeal then self:SelectSeal(self.activeSeal.id, self.activeSeal.name) end
    self:RefreshTimerKnowledge()
    self:DiscoverProtection()
end

function PTK:Cooldown(key)
    local spell = self.spells[key]
    if not spell or not spell.known then return nil end
    local remaining, start, duration = self:ReadCooldown(spell.id)
    if remaining and remaining > 0 then return remaining, start, duration end
    -- A learned rank can differ from the ID used by the server's cooldown family.
    for _, id in ipairs(spell.ids) do
        if id ~= spell.id and self:IsKnownSpell(id) == true then
            local other, otherStart, otherDuration = self:ReadCooldown(id)
            if other and other > 0 then return other, otherStart, otherDuration end
        end
    end
    return remaining, start, duration
end

function PTK:Mark(icon)
    if self.assistedMarking then
        self:Print("Use the Skull/X buttons or WoW Key Bindings > Raid Targeting. Slash commands cannot apply secure marks."); return
    end
    if not self.isPaladin or not self.db or not self.db.enabled then return end
    if icon ~= 0 and icon ~= 7 and icon ~= 8 then return end
    local issue = self:MarkPermissionIssue()
    if issue then self:Print(issue); return end
    local unit
    for _, candidate in ipairs({"mouseover", "target"}) do
        local exists = self:Call(UnitExists, candidate)
        local hostile = self:Call(UnitCanAttack, "player", candidate)
        local dead = self:Call(UnitIsDeadOrGhost, candidate)
        if exists == true and hostile == true and dead == false and (icon == 0 or self:IsEliteEnemy(candidate)) then
            unit = candidate; break
        end
    end
    if not unit then self:Print("Mouse over or target a living elite enemy first."); return end
    if self.markingBlocked then self:Print(self.markingBlocked);return end
    local current, readable = self:ReadRaidMark(unit)
    if not readable then self:Print("That enemy's mark is currently unavailable."); return end
    if current == icon then
        if icon ~= 0 then self:NoteManualMark(unit, icon) end
        return
    end
    if icon == 0 and current == nil then return end
    self.markAttempt=true
    local ok = pcall(SetRaidTarget, unit, icon)
    self.markAttempt=nil
    if self.markingBlocked then return end
    if not ok then self:Print("WoW could not apply that mark.")
    else
        self:NoteManualMark(unit, icon)
        if self.QueueMarkFeedback then self:QueueMarkFeedback(unit, icon, current == 7 and icon == 8) end
    end
end

function PTK:FormatTime(seconds, estimated)
    if seconds <= 0 then return "" end
    local rounded = math.max(1,math.ceil(seconds-0.000001))
    local text = rounded >= 60 and string.format("%d:%02d", math.floor(rounded/60), rounded%60) or tostring(rounded)
    return (estimated and "~" or "") .. text
end

function PTK:Fraction(expires, now)
    return math.max(0, math.min(1, (expires - now) / self.db.horizon))
end

function PTK:Warnings()
    if not self.db.warnings or UnitIsDeadOrGhost("player") or IsMounted() then return "" end
    local shield = self.db.warnShield and self.shieldWarning or nil
    if self:MissingShield() then shield="Equip shield" end
    if not IsInGroup() and self:Call(UnitCanAttack, "player", "target") ~= true then return shield or "" end
    local missing = {}
    local status=self:TankBuffStatus()
    if status and status.fury=="missing" then missing[#missing+1]="Righteous Fury" end
    if status and status.devotion=="missing" then missing[#missing+1]=self:PreferredAura().name end
    local buffs = #missing > 0 and ("Missing: " .. table.concat(missing, " / ")) or ""
    return shield and (shield .. (buffs ~= "" and (" / " .. buffs) or "")) or buffs
end
