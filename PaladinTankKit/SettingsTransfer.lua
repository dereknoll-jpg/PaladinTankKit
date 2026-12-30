local _, P = ...
local prefix, maxLength = "PTK1:", 65535
-- The shared starter preset uses the same format and validation as a player export.
P.starterSettingsString=[=[PTK1:actionBarArtwork=1;actionBarBackplate=1;actionBarEdgeSnap=1;actionBarEmptySlots=0;actionBarHotkeys=1;actionBarMacroNames=1;actionBarPageLock=0;allowLighterArmor=0;autoMark=1;autoOpenNotes=1;bisHighlights=1;bisProfile=627564676574;bossNotes=1;bulwarkFill=1;castBarStyle=1;customActionBarLayouts.MainActionBar.shown=1;customActionBarLayouts.MainActionBar.visibility=616c77617973;customActionBarLayouts.MultiBar7.shown=0;customActionBarLayouts.MultiBarBottomLeft.shown=1;customActionBarLayouts.MultiBarBottomRight.shown=1;customActionBarLayouts.StanceBar.shown=1;diAllowRaid=0;diHealersOnly=0;diPreferred=;diPreferredOnly=0;effects=1;enabled=1;encounterCues=1;farmList=1;forbearanceAware=1;gearAdvice=1;gearEnemyOffset=3;gearProfile=62616c616e636564;gearSetGuard=1;groundDuration=8;horizon=30;idleFade=1;locked=1;metalSkin=1;nativeBars.PROXY_SHOW_ACTIONBAR_2=1;nativeBars.PROXY_SHOW_ACTIONBAR_3=1;nativeBars.PROXY_SHOW_ACTIONBAR_4=1;nativeBars.PROXY_SHOW_ACTIONBAR_5=0;nativeBars.PROXY_SHOW_ACTIONBAR_6=0;nativeBars.PROXY_SHOW_ACTIONBAR_7=0;nativeBars.PROXY_SHOW_ACTIONBAR_8=1;position.space=5549506172656e74;position.x=7.4998779296875;position.y=-178.6666564941406;preferredAura=6465766f74696f6e;protectionExpiryCue=1;reducedMotion=1;scale=1;showBulwarkActive=1;showDI=1;showForbearance=1;showIronCreed=1;showSpellBlock=1;smartGear=1;snapToGrid=1;stateAnimations=1;trackBulwark=1;trackGround=1;trackJustice=1;trackHoly=1;trackSeal=1;unitFrameArtwork=1;unitFrameAuraLimit=8;unitFrameBoP=0;unitFrameBuffTimers=1;unitFrameBuffs=6f6666;unitFrameDebuffs=636c65616e7365;unitFrameFreedom=0;unitFrameHealthText=626f7468;unitFrameLayOnHands=0;unitFrameManaRule=1;unitFrameParty=1;unitFramePartyActions=1;unitFramePartyBuffs=70616c6164696e;unitFramePartyDebuffs=636c65616e7365;unitFramePartyGrouped=1;unitFramePartyPosition.space=5549506172656e74;unitFramePartyPosition.x=0;unitFramePartyPosition.y=-360;unitFramePlayer=1;unitFramePlayerCast=1;unitFramePositions.party1.scale=1;unitFramePositions.party1.x=-309.166259765625;unitFramePositions.party1.y=-377.99981689453131;unitFramePositions.party2.scale=1;unitFramePositions.party2.x=-115.333251953125;unitFramePositions.party2.y=-380.49972534179688;unitFramePositions.party3.scale=1;unitFramePositions.party3.x=81.83349609375;unitFramePositions.party3.y=-380.49957275390631;unitFramePositions.party4.scale=1;unitFramePositions.party4.x=284.83349609375;unitFramePositions.party4.y=-380.49986267089838;unitFramePositions.targettarget.scale=1;unitFramePositions.targettarget.x=421.667236328125;unitFramePositions.targettarget.y=-61.49969482421875;unitFrameRaid=1;unitFrameRaidActions=0;unitFrameRaidBuffs=6f6666;unitFrameRaidDebuffs=636c65616e7365;unitFrameRaidHealthText=6f6666;unitFrameRaidLayout=6175746f;unitFrameRaidManaText=6f6666;unitFrameRaidName=1;unitFrameRaidPositions.20.anchor.scale=1;unitFrameRaidPositions.20.anchor.x=-1185.333251953125;unitFrameRaidPositions.20.anchor.y=74.500189904123658;unitFrameRaidPositions.40.anchor.scale=1;unitFrameRaidPositions.40.anchor.x=-1185.333251953125;unitFrameRaidPositions.40.anchor.y=128.16685800999369;unitFrameRaidScale20=1;unitFrameRaidScale40=1;unitFrameRaidSort=726f6c65;unitFrameSurnames=0;unitFrameTarget=1;unitFrameTargetBuffs=616c6c;unitFrameTargetCast=1;unitFrameTargetDebuffs=636c65616e7365;unitFrameTargetTarget=1;unitFrameTargetTargetBuffs=6f6666;unitFrameTargetTargetCast=1;unitFrameTargetTargetDebuffs=636c65616e7365;unitFramesLocked=1;wardrobe=1;warnAura=1;warnCleanse=1;warnFury=1;warnMissingShield=1;warnShield=1;warningSounds=1;warnings=1]=]
local layouts={"position","unitFramePartyPosition","unitFramePositions","unitFrameRaidPositions",
    "customActionBarLayouts","experienceBarPosition"}
local coordinates={-100000,100000}
local barFields={x=coordinates,y=coordinates,count={1,12},columns={1,12},size={20,64},
    spacing={0,20},opacity={20,100},shown="boolean",visibility="string"}

local function schema(self)
    local fields={}
    local function add(path,kind,range,required)
        local keys={}
        for key in path:gmatch("[^.]+") do keys[#keys+1]=key end
        fields[path]={keys=keys,kind=kind,range=range,required=required}
    end
    local function position(path,extra)
        add(path..".x","number",coordinates)
        add(path..".y","number",coordinates)
        if extra then add(path.."."..extra,extra=="scale" and "number" or "string",
            extra=="scale" and {.60,1.50} or nil) end
    end
    for key,value in pairs(self.defaults) do
        local required=key~="unitFrameDivineProtection" and key~="unitFrameCleanse"
        add(key,type(value),nil,required)
    end
    position("position","space")
    position("unitFramePartyPosition","space")
    position("experienceBarPosition")
    for _,unit in ipairs({"player","target","targettarget","party1","party2","party3","party4"}) do
        position("unitFramePositions."..unit,"scale")
    end
    for _,layout in ipairs({"20","40"}) do
        local path="unitFrameRaidPositions."..layout.."."
        position(path.."anchor","scale")
        for index=1,40 do position(path.."raid"..index,"scale") end
    end
    for index,spec in ipairs(self.customActionBarDefinitions) do
        for field,rule in pairs(barFields) do
            add("customActionBarLayouts."..spec.name.."."..field,type(rule)=="table" and "number" or rule,
                type(rule)=="table" and rule or nil)
        end
        local setting=self:ActionBarVisibilitySetting(index)
        if setting then add("nativeBars."..setting,"boolean") end
    end
    return fields
end

local function get(root,keys)
    for _,key in ipairs(keys) do
        if type(root)~="table" then return end
        root=root[key]
    end
    return root
end

local function put(root,keys,value)
    for index=1,#keys-1 do
        local key=keys[index]
        if not root[key] then root[key]={} end
        root=root[key]
    end
    root[keys[#keys]]=value
end

local function valid(self,path,field,value)
    if type(value)~=field.kind then return false end
    if field.kind=="number" then
        local range=field.range
        return self:Number(value) and (not range or value>=range[1] and value<=range[2])
    end
    if field.kind=="string" then
        if path:match("%.visibility$") then return value=="always" or value=="combat" or value=="peaceful" end
        if path:match("%.space$") then return value=="UIParent" end
        return #value<=1024 and not value:find("%c")
    end
    return true
end

local function encode(value,kind)
    if kind=="boolean" then return value and "1" or "0" end
    if kind=="number" then return string.format("%.17g",value) end
    return (value:gsub(".",function(char) return string.format("%02x",char:byte()) end))
end

local function decode(value,kind)
    if kind=="boolean" then
        if value=="1" then return true elseif value=="0" then return false end
    elseif kind=="number" then
        if value:match("^[%d%.eE+%-]+$") then return tonumber(value) end
    elseif #value%2==0 and not value:find("[^%x]") then
        return (value:gsub("%x%x",function(pair) return string.char(tonumber(pair,16)) end))
    end
end

function P:ExportSettingsString()
    local parts={}
    for path,field in pairs(schema(self)) do
        local keys=field.keys
        local value
        if keys[1]=="nativeBars" then value=self:Call(Settings and Settings.GetValue,keys[2])
        else value=get(self.db,keys) end
        if valid(self,path,field,value) then parts[#parts+1]=path.."="..encode(value,field.kind)
        elseif field.required then parts[#parts+1]=path.."="..encode(self.defaults[path],field.kind) end
    end
    table.sort(parts)
    return prefix..table.concat(parts,";")
end

local function readProfile(self,input)
    if type(input)~="string" or #input>maxLength then return end
    local body=input:match("^%s*"..prefix.."(.-)%s*$")
    if not body or body=="" or body:sub(1,1)==";" or body:sub(-1)==";" or body:find(";;",1,true) then return end
    local fields,seen,profile=schema(self),{},{}
    for item in body:gmatch("[^;]+") do
        local path,raw=item:match("^([%w_.]+)=(.*)$")
        local field=fields[path]
        if not field or seen[path] then return end
        local value=decode(raw,field.kind)
        if not valid(self,path,field,value) then return end
        seen[path]=true
        put(profile,field.keys,value)
    end
    for path,field in pairs(fields) do
        if field.required and not seen[path] then return end
        if path:match("%.x$") then
            local y=path:sub(1,-2).."y"
            if seen[path]~=seen[y] then return end
        end
    end
    return profile
end

local function applyNativeBars(self,bars)
    local previous={}
    for setting,wanted in pairs(bars or {}) do
        local current=self:Call(Settings and Settings.GetValue,setting)
        if type(current)~="boolean" then return false end
        if current~=wanted then previous[setting]=current end
    end
    if not next(previous) then return true end
    if type(Settings.SetValue)~="function" then return false end
    local attempted={}
    for setting,current in pairs(previous) do
        attempted[setting]=current
        local ok=pcall(Settings.SetValue,setting,bars[setting])
        if not ok or self:Call(Settings.GetValue,setting)~=bars[setting] then
            for key,old in pairs(attempted) do pcall(Settings.SetValue,key,old) end
            return false
        end
    end
    return true
end

local function copyProfile(self,profile)
    for key,default in pairs(self.defaults) do
        local value=profile[key]
        if value==nil then value=default end
        self.db[key]=value
    end
    for _,key in ipairs(layouts) do self.db[key]=profile[key] end
end

local function resolveProfileVisibility(self,profile)
    local bars,custom=profile.nativeBars,profile.customActionBarLayouts
    if not (bars and custom) then return end
    for index,spec in ipairs(self.customActionBarDefinitions) do
        local setting,layout=self:ActionBarVisibilitySetting(index),custom[spec.name]
        if setting and layout and layout.shown==false and bars[setting]~=nil then bars[setting]=false end
    end
end

function P:InitializeStarterProfile()
    local profile=readProfile(self,self.starterSettingsString)
    if not profile then return end
    resolveProfileVisibility(self,profile)
    copyProfile(self,profile)
    self.db.starterNativeBars=profile.nativeBars
end

function P:ApplyStarterBarVisibility()
    local bars=self.db.starterNativeBars
    if not bars or InCombatLockdown() or not applyNativeBars(self,bars) then return false end
    self.db.starterNativeBars=nil
    return true
end

function P:ImportSettingsString(input)
    if InCombatLockdown() then return false,"Import settings outside combat." end
    local profile=readProfile(self,input)
    if not profile then return false,"This settings string is incomplete, invalid, or from another version." end
    resolveProfileVisibility(self,profile)
    if not applyNativeBars(self,profile.nativeBars) then return false,"WoW could not apply the action bar visibility settings." end

    self:FinishHUDDrag(true)
    self:FinishUnitFrameDrag(true)
    self:SetActionBarsUnlocked(false)
    self.db.starterNativeBars=nil
    copyProfile(self,profile)
    return true
end
