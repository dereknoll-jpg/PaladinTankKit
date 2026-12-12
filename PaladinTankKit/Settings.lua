local _, P = ...
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"
local function label(parent, value, size, r,g,b)
    local t=parent:CreateFontString(nil,"OVERLAY")
    t:SetFont("Fonts\\ARIALN.TTF",size or 12,"")
    t:SetTextColor(r or .86,g or .85,b or .80); t:SetText(value)
    return t
end
local function backdrop(frame, r,g,b,a, border)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(r,g,b,a)
    frame:SetBackdropBorderColor(.52,.43,.27,border or .22)
end

function P:QuietButton(parent, value, width, height, callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(width,height); backdrop(b,.055,.064,.074,.97)
    b.label=label(b,value,12); b.label:SetPoint("CENTER")
    b.glow=b:CreateTexture(nil,"BACKGROUND",nil,-1)
    b.glow:SetTexture(media.."Halo"); b.glow:SetBlendMode("ADD")
    b.glow:SetPoint("CENTER"); b.glow:SetSize(width+22,height+28); b.glow:SetVertexColor(.95,.77,.42); b.glow:SetAlpha(0)
    b:SetScript("OnEnter",function() b.hovered=true; b:SetBackdropBorderColor(.85,.68,.36,.65); b.glow:SetAlpha(.12) end)
    b:SetScript("OnLeave",function() b.hovered=false; b:SetBackdropBorderColor(.52,.43,.27,b.selected and .65 or .22); b.glow:SetAlpha(b.selected and .08 or 0) end)
    b:SetScript("OnClick",callback)
    return b
end

function P:SelectSettingsPage(key)
    self.settingsPage=key
    for name,page in pairs(self.settingsPages) do page:SetShown(name==key) end
    for name,b in pairs(self.settingsTabs) do
        b.selected=name==key
        b:SetBackdropColor(b.selected and .12 or .055,b.selected and .115 or .064,b.selected and .085 or .074,.97)
        b:SetBackdropBorderColor(.70,.56,.31,b.selected and .65 or .15)
        b.label:SetTextColor(b.selected and .96 or .63,b.selected and .81 or .66,b.selected and .55 or .66)
        b.glow:SetAlpha(b.selected and .08 or 0)
    end
    if key=="farm" then self:RefreshFarmList() end
end

function P:ToggleSettings()
    if self.settings then self.settings:SetShown(not self.settings:IsShown()); self:SyncSettings();self:RefreshFarmList();return end
    local panel=CreateFrame("Frame","PaladinTankKitSettings",UIParent,"BackdropTemplate")
    self.settings=panel
    panel:SetSize(660,540); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true); panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",panel.StartMoving); panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
    backdrop(panel,.030,.039,.052,.99,.50)
    local halo=panel:CreateTexture(nil,"BACKGROUND",nil,-8)
    halo:SetTexture(media.."Halo"); halo:SetBlendMode("ADD"); halo:SetVertexColor(.95,.75,.38)
    halo:SetPoint("TOPLEFT",-65,75); halo:SetSize(380,240); halo:SetAlpha(.13)
    local logo=panel:CreateTexture(nil,"ARTWORK")
    logo:SetTexture(media.."AddonIcon"); logo:SetSize(56,56); logo:SetPoint("TOPLEFT",22,-20)
    label(panel,"PALADIN TANKKIT",23,.96,.83,.60):SetPoint("TOPLEFT",94,-24)
    label(panel,"MARK. TRACK. PROTECT.",10,.55,.59,.60):SetPoint("TOPLEFT",95,-54)
    local close=self:QuietButton(panel,"x",26,26,function() panel:Hide() end); close:SetPoint("TOPRIGHT",-18,-18)
    local rule=panel:CreateTexture(nil,"ARTWORK")
    rule:SetTexture(media.."Rail"); rule:SetVertexColor(.84,.67,.36,.35); rule:SetSize(616,1); rule:SetPoint("TOPLEFT",22,-94)
    self.settingsPages,self.settingsTabs,self.checks,self.toggleRows={},{},{},{}
    local function page(key,title,description)
        local f=CreateFrame("Frame",nil,panel); f:SetSize(440,364); f:SetPoint("TOPLEFT",194,-116)
        label(f,title,19,.92,.88,.78):SetPoint("TOPLEFT",0,0)
        label(f,description,11,.55,.60,.63):SetPoint("TOPLEFT",0,-27)
        self.settingsPages[key]=f; return f
    end
    local general=page("general","Ready when you are.","Quiet reminders. No extra bars.")
    local timers=page("timers","Your abilities, one timeline.","Middle-click an icon to hide it. Re-enable it below.")
    self.restoreTimersButton=self:QuietButton(timers,"Restore all",98,24,function()self:RestoreTimers()end)
    self.restoreTimersButton:SetPoint("TOPRIGHT",0,0)
    local protection=page("protection","Active protection.","Fixed icons above the rail. Middle-click to hide.")
    local emergency=page("emergency","A last line of light.","A deliberate emergency click. Never an automatic cast.")
    self.restoreProtectionButton=self:QuietButton(protection,"Restore all",98,24,function()self:RestoreTimers()end)
    self.restoreProtectionButton:SetPoint("TOPRIGHT",0,0)
    local marking=page("marking","You choose the pull.","Select a target, then use Skull or X. Mouseover only scouts.")
    local gear=page("gear","A clear upgrade answer.","Simple verdicts. Gold highlights for listed pre-raid BiS.")
    local farm=page("farm","Your next piece.","Level 60 pre-raid lists. Progress guide recommendations.")
    local appearance=page("appearance","A little light.","Soft edges and fluid motion, at your preferred scale.")
    for i,tab in ipairs({{"general","Overview"},{"timers","Ability timers"},{"protection","Protection"},{"emergency","Emergency DI"},{"marking","Dungeon marking"},{"gear","Gear advice"},{"farm","BiS farm list"},{"appearance","Appearance"}}) do
        local key=tab[1]
        local b=self:QuietButton(panel,tab[2],150,36,function() self:SelectSettingsPage(key) end)
        b:SetPoint("TOPLEFT",22,-116-(i-1)*39); self.settingsTabs[key]=b
    end
    label(panel,"PALADIN ONLY",9,.40,.45,.47):SetPoint("TOPLEFT",28,-435)
    label(panel,"/ptk help",11,.61,.57,.46):SetPoint("TOPLEFT",28,-450)
    local function toggle(parent,index,key,title,hint)
        local compact=parent~=timers
        local row=self:QuietButton(parent,"",440,compact and 34 or 44,function()
            if InCombatLockdown() and (key=="showDI" or key=="diHealersOnly" or key=="diPreferredOnly"
                or (key=="enabled" and self.db.showDI)) then self:Print("Change emergency-button settings outside combat.");return end
            self.db[key]=not self.db[key]
            if key=="showDI" or key=="diHealersOnly" or key=="diPreferredOnly" or key=="enabled" then self:RefreshRescue() end
            if key=="autoMark" or key=="enabled" then self:ResetMarking() end
            if key=="smartGear" or key=="gearSetGuard" then self:ClearGearCache() end
            if key=="farmList" then self:RefreshFarmList() end
            if key=="farmList" or key=="enabled" then self:RefreshWardrobe(false) end
            self:SyncSettings(); self:Render()
        end)
        row.settingsPage=parent
        row:SetPoint("TOPLEFT",0,-53-(index-1)*(compact and 38 or 48)); row.label:Hide()
        label(row,title,compact and 12 or 13):SetPoint("TOPLEFT",12,compact and -4 or -7)
        label(row,hint,compact and 9 or 10,.49,.55,.58):SetPoint("TOPLEFT",12,compact and -20 or -25)
        row.track=row:CreateTexture(nil,"ARTWORK"); row.track:SetTexture(media.."IconFace")
        row.track:SetSize(32,16); row.track:SetPoint("RIGHT",-13,0)
        row.knob=row:CreateTexture(nil,"OVERLAY"); row.knob:SetTexture(media.."IconFace"); row.knob:SetSize(12,12)
        self.checks[key]=row
        row.option=key;self.toggleRows[#self.toggleRows+1]=row
        return row
    end
    toggle(emergency,1,"showDI","DI emergency rescue","Fixed SOS button and keybinding. Off by default.")
    toggle(emergency,2,"diHealersOnly","Healer role only","Off: all four resurrection classes, regardless of role.")
    toggle(emergency,3,"diPreferredOnly","Preferred recipient only","Use only your selected recipient, without fallbacks.")
    self.diPreferredButton=self:QuietButton(emergency,"Preferred: automatic",440,28,function()
        if InCombatLockdown() then self:Print("Change emergency recipients outside combat.");return end
        local only,preferred=self.db.diPreferredOnly,self.db.diPreferred
        self.db.diPreferredOnly=false;self.db.diPreferred=""
        local list=self:BuildRescueCandidates();self.db.diPreferredOnly=only;self.db.diPreferred=preferred
        local nextName=""
        for i,entry in ipairs(list or {})do if self.db.diPreferred==entry.identity then nextName=list[i+1] and list[i+1].identity or "";break end end
        if self.db.diPreferred=="" then nextName=list and list[1] and list[1].identity or "" end
        self.db.diPreferred=nextName;self:RefreshRescue();self:SyncSettings()
    end);self.diPreferredButton:SetPoint("TOPLEFT",0,-180)
    label(emergency,"Living party members only. No raids or self-targeting.\nHealers first; preferred recipient takes priority.\nRecipients are prepared before combat.\n\nSpell rules still enforce range, line of sight and reagent.\nClass / level eligibility cannot prove trained resurrection.\nRight-click SOS for settings; bind it in WoW Key Bindings.\nNo current-target fallback. No automatic cast.",11,.60,.65,.68):SetPoint("TOPLEFT",0,-224)
    self.diCheckButton=self:QuietButton(emergency,"Check recipients (no cast)",220,24,function()self:CheckRescueRecipients()end)
    self.diCheckButton:SetPoint("BOTTOMLEFT",0,0)
    toggle(general,1,"enabled","Tank mode","Enable the toolkit on this Paladin.")
    toggle(general,2,"warnings","Reminders","Master switch for buff, shield and cleanse reminders.")
    toggle(general,3,"warnFury","Righteous Fury","Assigned tank: flashing missing-buff reminder.")
    toggle(general,4,"warnAura","Chosen tank aura","Accepts another group Paladin's equal/higher rank.")
    toggle(general,5,"warnShield","Equipped shield","Warn at 20% durability or below.")
    toggle(general,6,"warningSounds","Dungeon alert sound","One sound per missing tank-buff episode.")
    toggle(general,7,"warnMissingShield","Missing shield","Assigned tank: equip-shield reminder.")
    self.auraChoiceButton=self:QuietButton(general,"",440,26,function()
        local keys={"devotion","retribution","fire","frost","shadow"}
        for index,key in ipairs(keys)do if self.db.preferredAura==key then self.db.preferredAura=keys[index%#keys+1];break end end
        self.buffAlertEpisodes=nil;self:RefreshTankBuffs();self:SyncSettings();self:Render()
    end);self.auraChoiceButton:SetPoint("TOPLEFT",0,-329)
    for i,option in ipairs({{"trackSeal","Active Seal","Uses Blizzard's actual buff expiration."},
        {"trackGround","Consecration","Ground-effect estimate, then remaining cooldown."},
        {"trackJustice","Hammer of Justice","Cooldown after use; clears after readiness."},
        {"trackHoly","Holy Shield","Actual buff duration, including early removal."},
        {"trackBulwark","Templar's Bulwark","Only when talented and a cooldown is active."},
        {"showForbearance","Forbearance","A fixed protection badge only while active."}}) do toggle(timers,i,option[1],option[2],option[3]) end
    for i,option in ipairs({{"showIronCreed","Iron Creed","Holy Strike protection; observed buff only."},
        {"showSpellBlock","Spell block","Shieldsworn's observed spell-block window."},
        {"showBulwarkActive","Bulwark active shield","Separate from its cooldown on the rail."},
        {"showForbearance","Forbearance badge","Shows above the rail while active."},
        {"forbearanceAware","Forbearance awareness","Flag Bulwark; list affected learned defensives."},
        {"warnCleanse","Personal cleanse","Quiet reminder for a removable personal debuff."},
        {"protectionExpiryCue","Protection expiration","Amber edge in the final 2 seconds; no extra sound."},
        {"bulwarkFill","Bulwark absorb fill","Readable absorb, relative to this cast's observed peak."}}) do
        -- Forbearance already has a visibility switch on Ability timers.
        toggle(protection,i,option[1],option[2],option[3])
    end
    toggle(marking,1,"autoMark","Priority glow","Subtle advice for your selected dungeon elite. No auto marks.")
    toggle(marking,2,"bossNotes","Boss notes","Boss plan ribbon, with one-click Share party.")
    toggle(marking,3,"encounterCues","Encounter cues","Private, observed events from Forever sources.")
    toggle(marking,4,"autoOpenNotes","Open boss plans","Show the plan when a supported boss is selected.")
    label(marking,"SELECT  >  MARK  >  FOCUS",11,.85,.70,.43):SetPoint("TOPLEFT",12,-212)
    local explanation=label(marking,"Click Skull or X to mark your selected target.\nShift-click Skull: X. Ctrl-click either: clear.\nBind these secure actions under Paladin TankKit.\n\nWoW Key Bindings > Raid Targeting also works.\nGroup permissions apply. No automatic promotion.\nPriority glow is dungeon-only, for readable elites.",12,.63,.68,.70)
    explanation:SetPoint("TOPLEFT",12,-234); explanation:SetJustifyH("LEFT")
    local resume=self:QuietButton(marking,"Marking help",150,30,function() self:Print(select(2,self:MarkingStatus())) end); resume:SetPoint("TOPLEFT",12,-332)
    toggle(gear,1,"gearAdvice","Protection gear advice","Recommendations against what you are actually wearing.")
    toggle(gear,2,"smartGear","Player-based comparisons","Your health, armor, shield, talents and mana regeneration.")
    toggle(gear,3,"gearSetGuard","Protect set bonuses","Deathbone / Soulforge stats; preserve proc breakpoints.")
    toggle(gear,4,"allowLighterArmor","Allow lighter armor swaps","Off: avoid cloth / leather swaps from heavier tank armor.")
    toggle(gear,5,"bisHighlights","Gold pre-raid BiS highlights","Farm, Realistic, Tier 0.5 and Max Threat setups.")
    self.gearProfileButton=self:QuietButton(gear,"",440,28,function()
        local keys={"balanced","survival","threat"}
        for index,key in ipairs(keys)do if self.db.gearProfile==key then self.db.gearProfile=keys[index%#keys+1];break end end
        self:ClearGearCache();self:SyncSettings()
    end);self.gearProfileButton:SetPoint("TOPLEFT",0,-251)
    self.gearEnemyButton=self:QuietButton(gear,"",250,28,function()
        self.db.gearEnemyOffset=(self.db.gearEnemyOffset+1)%4;self:ClearGearCache();self:SyncSettings()
    end);self.gearEnemyButton:SetPoint("TOPLEFT",0,-285)
    label(gear,"Percent estimates your chosen goal, not exact combat performance.\nReference: 60s fight + 10s recovery; 80% physical damage.\nOff: legacy item weights. Gold: listed pre-raid BiS.",10,.55,.60,.63):SetPoint("TOPLEFT",0,-324)
    self:CreateFarmSettings(farm,label,toggle)
    for i,option in ipairs({{"effects","Light effects","Soft halos, face lighting and feathered trails."},
        {"reducedMotion","Reduced motion","Keep the light. Remove pulses and travel effects."},
        {"idleFade","Fade while idle","Keep the HUD quiet between pulls."},
        {"locked","Lock HUD position","Unlock to drag the HUD anchor."},
        {"metalSkin","Illuminated metal","Warm bevels, inner light and mounted Skull / X."},
        {"stateAnimations","State transitions","One arrival sweep and a gentle expiration pulse."}}) do toggle(appearance,i,option[1],option[2],option[3]) end
    local minus=self:QuietButton(appearance,"-",30,28,function() self:SetScale(self.db.scale-.05) end); minus:SetPoint("TOPLEFT",12,-295)
    self.scaleLabel=label(appearance,"",12); self.scaleLabel:SetPoint("TOPLEFT",51,-303)
    local plus=self:QuietButton(appearance,"+",30,28,function() self:SetScale(self.db.scale+.05) end); plus:SetPoint("TOPLEFT",132,-295)
    self.horizonButton=self:QuietButton(appearance,"",180,28,function()
        self.db.horizon=self.db.horizon==15 and 30 or (self.db.horizon==30 and 60 or 15)
        self:SyncSettings(); self:Render()
    end); self.horizonButton:SetPoint("TOPLEFT",182,-295)
    local reset=self:QuietButton(appearance,"Reset position",150,28,function() self:FinishHUDDrag(true);self.db.position=nil; self:Position() end); reset:SetPoint("TOPLEFT",12,-333)
    local footer=panel:CreateTexture(nil,"ARTWORK"); footer:SetTexture(media.."Rail"); footer:SetSize(616,1); footer:SetPoint("TOPLEFT",22,-483); footer:SetVertexColor(.84,.67,.36,.22)
    self.settingsStatus=label(panel,"",10,.55,.59,.60); self.settingsStatus:SetPoint("BOTTOMLEFT",24,22)
    self.previewButton=self:QuietButton(panel,"Preview HUD",126,30,function() self:TogglePreview() end); self.previewButton:SetPoint("BOTTOMRIGHT",-22,14)
    self.moveButton=self:QuietButton(panel,"Move HUD",106,30,function() self.db.locked=not self.db.locked; self:SyncSettings(); self:Render() end); self.moveButton:SetPoint("BOTTOMRIGHT",-158,14)
    panel:SetScript("OnUpdate",function(_,elapsed) self:TickSettings(elapsed) end)
    tinsert(UISpecialFrames,"PaladinTankKitSettings")
    self:SelectSettingsPage("general"); self:SyncSettings()
end

function P:TickSettings(elapsed)
    if not self.settings or not self.settings:IsShown() then return end
    for _,row in ipairs(self.toggleRows or {}) do
        if row.settingsPage:IsShown() then
        local key=row.option
        local target=self.db[key] and 1 or 0
        row.position=(not self.db.effects or self.db.reducedMotion) and target or ((row.position or target)+(target-(row.position or target))*(1-math.exp(-20*math.min(elapsed or .016,.1))))
        row.track:SetVertexColor(.88,.72,.43,.12+row.position*.23)
        row.knob:ClearAllPoints(); row.knob:SetPoint("LEFT",row.track,"LEFT",2+row.position*16,0)
        row.knob:SetVertexColor(.48+row.position*.47,.53+row.position*.26,.56-row.position*.06)
        end
    end
end

function P:SyncSettings()
    if not self.settings then return end
    self.scaleLabel:SetText(math.floor(self.db.scale*100+.5).."% scale")
    self.horizonButton.label:SetText(self.db.horizon.." second timeline")
    self.gearEnemyButton.label:SetText("Compare vs enemy level +"..self.db.gearEnemyOffset)
    self.gearProfileButton.label:SetText("Goal: "..self.gearProfiles[self.db.gearProfile].label..(not self.db.smartGear and " (smart comparisons off)" or ""))
    self.auraChoiceButton.label:SetText("Preferred: "..self:PreferredAura().name)
    self.previewButton.label:SetText(self.preview and "End preview" or "Preview HUD")
    self.moveButton.label:SetText(self.db.locked and "Move HUD" or "Lock HUD")
    self.diPreferredButton.label:SetText("Preferred: "..(self.db.diPreferred~="" and self.db.diPreferred or "automatic"))
    local status=self:MarkingStatus()
    self.settingsStatus:SetText("v"..self.version.."  /  Marking: "..status.."  /  /ptk markstatus")
    self:TickSettings(.016)
end
