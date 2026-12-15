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
    self.settings:SetSize(key=="gear" and 900 or 660,key=="gear" and 740 or 540)
    if self.settingsFooter then self.settingsFooter:SetWidth(key=="gear" and 856 or 616) end
    if key=="gear" then self:SelectGearView(self.gearView or "wardrobe")
    elseif self.wardrobeWindow then self.wardrobeWindow:Hide() end
end

function P:SelectGearView(view)
    self.gearView=view
    self.gearOptions:SetShown(view=="options")
    if view=="wardrobe" then
        if not self.wardrobeWindow then self:CreateWardrobe() end
        self.wardrobeWindow:Show();self.wardrobeWindow.openedAt=GetTime();self:RefreshWardrobe(true)
    elseif self.wardrobeWindow then self.wardrobeWindow:Hide() end
end

function P:ToggleSettings()
    if self.settings then
        local opening=not self.settings:IsShown()
        self.settings:SetShown(opening)
        if opening then self.gearView="wardrobe";self:SelectSettingsPage("gear") end
        self:SyncSettings();return
    end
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
    local emergency=page("emergency","Emergency rescue","One click to protect a living resurrection-class ally.")
    self.restoreProtectionButton=self:QuietButton(protection,"Restore all",98,24,function()self:RestoreTimers()end)
    self.restoreProtectionButton:SetPoint("TOPRIGHT",0,0)
    local marking=page("marking","Marking & bosses","Select a target, then click Skull or X.")
    local gearPage=page("gear","Your Paladin","Gear goals and collection progress.")
    gearPage:SetSize(680,560)
    local gear=CreateFrame("Frame",nil,gearPage);gear:SetSize(440,364);gear:SetPoint("TOPLEFT",0,-52)
    self.gearOptions=gear
    self.gearWardrobeTab=self:QuietButton(gearPage,"Wardrobe",110,25,function()self:SelectGearView("wardrobe")end)
    self.gearWardrobeTab:SetPoint("TOPRIGHT",-120,0)
    self.gearOptionsTab=self:QuietButton(gearPage,"Options",110,25,function()self:SelectGearView("options")end)
    self.gearOptionsTab:SetPoint("TOPRIGHT",0,0)
    local farm=page("farm","Collection","Track your pre-raid gear.")
    local appearance=page("appearance","A little light.","Soft edges and fluid motion, at your preferred scale.")
    for i,tab in ipairs({{"gear","Wardrobe"},{"farm","Collection"},{"general","Reminders"},{"timers","Ability timers"},{"protection","Protection"},{"emergency","Emergency DI"},{"marking","Marking & bosses"},{"appearance","Appearance"}}) do
        local key=tab[1]
        local b=self:QuietButton(panel,tab[2],150,36,function() self:SelectSettingsPage(key) end)
        b:SetPoint("TOPLEFT",22,-116-(i-1)*39); self.settingsTabs[key]=b
    end
    label(panel,"PALADIN ONLY",9,.40,.45,.47):SetPoint("TOPLEFT",28,-435)
    label(panel,"/ptk help",11,.61,.57,.46):SetPoint("TOPLEFT",28,-450)
    local function toggle(parent,index,key,title,hint)
        local compact=parent~=timers
        local row=self:QuietButton(parent,"",440,compact and 34 or 44,function()
            if InCombatLockdown() and (key=="showDI" or key=="diAllowRaid" or key=="diHealersOnly" or key=="diPreferredOnly"
                or (key=="enabled" and self.db.showDI)) then self:Print("Change emergency-button settings outside combat.");return end
            self.db[key]=not self.db[key]
            if key=="showDI" or key=="diAllowRaid" or key=="diHealersOnly" or key=="diPreferredOnly" or key=="enabled" then self:RefreshRescue() end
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
    toggle(emergency,1,"showDI","DI emergency rescue","Show the SOS button.")
    toggle(emergency,2,"diHealersOnly","Healer role only","Limit recipients to assigned healers.")
    toggle(emergency,3,"diPreferredOnly","Preferred recipient only","Use only your selected recipient, without fallbacks.")
    toggle(emergency,4,"diAllowRaid","Allow DI in raids","Include eligible raid members.")
    self.diPreferredButton=self:QuietButton(emergency,"Preferred: automatic",440,28,function()
        if InCombatLockdown() then self:Print("Change emergency recipients outside combat.");return end
        local only,preferred=self.db.diPreferredOnly,self.db.diPreferred
        self.db.diPreferredOnly=false;self.db.diPreferred=""
        local list=self:BuildRescueCandidates();self.db.diPreferredOnly=only;self.db.diPreferred=preferred
        local nextName=""
        for i,entry in ipairs(list or {})do if self.db.diPreferred==entry.identity then nextName=list[i+1] and list[i+1].identity or "";break end end
        if self.db.diPreferred=="" then nextName=list and list[1] and list[1].identity or "" end
        self.db.diPreferred=nextName;self:RefreshRescue();self:SyncSettings()
    end);self.diPreferredButton:SetPoint("TOPLEFT",0,-212)
    label(emergency,"Sacrifices your life to protect an ally.\nRequires a living eligible ally, range and a reagent.\nCheck recipients before the pull.",11,.60,.65,.68):SetPoint("TOPLEFT",0,-252)
    self.diCheckButton=self:QuietButton(emergency,"Check recipients (no cast)",220,24,function()self:CheckRescueRecipients()end)
    self.diCheckButton:SetPoint("BOTTOMLEFT",0,0)
    toggle(general,1,"enabled","Tank mode","Enable the toolkit on this Paladin.")
    toggle(general,2,"warnings","Reminders","Show missing buffs and cleanse reminders.")
    toggle(general,3,"warnFury","Righteous Fury","Flash when missing while assigned tank.")
    toggle(general,4,"warnAura","Chosen tank aura","Accept another Paladin's equal or stronger aura.")
    toggle(general,5,"warnShield","Equipped shield","Warn at 20% durability or below.")
    toggle(general,6,"warningSounds","Dungeon alert sound","Sound when a tank buff is missing.")
    toggle(general,7,"warnMissingShield","Missing shield","Assigned tank: equip-shield reminder.")
    self.auraChoiceButton=self:QuietButton(general,"",440,26,function()
        local keys={"devotion","retribution","fire","frost","shadow"}
        for index,key in ipairs(keys)do if self.db.preferredAura==key then self.db.preferredAura=keys[index%#keys+1];break end end
        self.buffAlertEpisodes=nil;self:RefreshTankBuffs();self:SyncSettings();self:Render()
    end);self.auraChoiceButton:SetPoint("TOPLEFT",0,-329)
    for i,option in ipairs({{"trackSeal","Active Seal","Time remaining on your Seal."},
        {"trackGround","Consecration","Duration and cooldown."},
        {"trackJustice","Hammer of Justice","Cooldown after use."},
        {"trackHoly","Holy Shield","Time remaining on Holy Shield."},
        {"trackBulwark","Templar's Bulwark","Cooldown after use."},
        {"showForbearance","Forbearance","Show while active."}}) do toggle(timers,i,option[1],option[2],option[3]) end
    for i,option in ipairs({{"showIronCreed","Iron Creed","Show Holy Strike's protection."},
        {"showSpellBlock","Spell block","Show Shieldsworn's active window."},
        {"showBulwarkActive","Bulwark active shield","Show the active absorb shield."},
        {"showForbearance","Forbearance badge","Shows above the rail while active."},
        {"forbearanceAware","Forbearance awareness","Flag unavailable defensive abilities."},
        {"warnCleanse","Personal cleanse","Remind you to cleanse yourself."},
        {"protectionExpiryCue","Protection expiration","Amber glow in the last two seconds."},
        {"bulwarkFill","Bulwark absorb fill","Show remaining absorb as a fill."}}) do
        -- Forbearance already has a visibility switch on Ability timers.
        toggle(protection,i,option[1],option[2],option[3])
    end
    toggle(marking,1,"autoMark","Priority glow","Highlight priority dungeon targets.")
    toggle(marking,2,"bossNotes","Boss notes","Boss plan ribbon, with one-click Share party.")
    toggle(marking,3,"encounterCues","Encounter cues","Show private encounter reminders.")
    toggle(marking,4,"autoOpenNotes","Open boss plans","Show the plan when a supported boss is selected.")
    label(marking,"SELECT  >  MARK  >  FOCUS",11,.85,.70,.43):SetPoint("TOPLEFT",12,-212)
    local explanation=label(marking,"Click Skull or X to mark your target.\nShift-click Skull: X. Ctrl-click: clear.\nAssign keys in WoW Key Bindings.\n\nRequires permission to mark.",12,.63,.68,.70)
    explanation:SetPoint("TOPLEFT",12,-234); explanation:SetJustifyH("LEFT")
    local resume=self:QuietButton(marking,"Marking help",150,30,function() self:Print(select(2,self:MarkingStatus())) end); resume:SetPoint("TOPLEFT",12,-332)
    toggle(gear,1,"gearAdvice","Protection gear advice","Show upgrade recommendations.")
    toggle(gear,2,"smartGear","Use character stats","Compare using your stats and talents.")
    toggle(gear,3,"gearSetGuard","Include set bonuses","Count set bonuses in gear advice.")
    toggle(gear,4,"allowLighterArmor","Allow lighter armor swaps","Allow a lower armor type.")
    toggle(gear,5,"bisHighlights","Gold pre-raid goals","Highlight pieces from the three gear plans.")
    self.gearProfileButton=self:QuietButton(gear,"",440,28,function()
        local keys={"balanced","survival","threat"}
        for index,key in ipairs(keys)do if self.db.gearProfile==key then self.db.gearProfile=keys[index%#keys+1];break end end
        self:ClearGearCache();self:SyncSettings()
    end);self.gearProfileButton:SetPoint("TOPLEFT",0,-251)
    self.gearEnemyButton=self:QuietButton(gear,"",250,28,function()
        self.db.gearEnemyOffset=(self.db.gearEnemyOffset+1)%4;self:ClearGearCache();self:SyncSettings()
    end);self.gearEnemyButton:SetPoint("TOPLEFT",0,-285)
    self.gearScoreHint=label(gear,"",10,.55,.60,.63)
    self.gearScoreHint:SetPoint("TOPLEFT",0,-324)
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
    self.previewSceneButton=self:QuietButton(appearance,"",205,28,function()
        if InCombatLockdown() then return end
        self.previewScene=(self.previewScene or 1)%#self.previewScenes+1
        if self.preview then self.previewStart=GetTime();self.previewSample=nil end
        self:SyncSettings();self:Render()
    end)
    self.previewSceneButton:SetPoint("TOPLEFT",182,-333)
    local reset=self:QuietButton(appearance,"Reset position",150,28,function() self:FinishHUDDrag(true);self.db.position=nil; self:Position() end); reset:SetPoint("TOPLEFT",12,-333)
    local footer=panel:CreateTexture(nil,"ARTWORK"); footer:SetTexture(media.."Rail"); footer:SetSize(616,1); footer:SetPoint("BOTTOMLEFT",22,57); footer:SetVertexColor(.84,.67,.36,.22)
    self.settingsFooter=footer
    self.settingsStatus=label(panel,"",10,.55,.59,.60); self.settingsStatus:SetPoint("BOTTOMLEFT",24,22)
    self.previewButton=self:QuietButton(panel,"Preview HUD",126,30,function() self:TogglePreview() end); self.previewButton:SetPoint("BOTTOMRIGHT",-22,14)
    self.moveButton=self:QuietButton(panel,"Move HUD",106,30,function() self.db.locked=not self.db.locked; self:SyncSettings(); self:Render() end); self.moveButton:SetPoint("BOTTOMRIGHT",-158,14)
    panel:SetScript("OnUpdate",function(_,elapsed) self:TickSettings(elapsed) end)
    tinsert(UISpecialFrames,"PaladinTankKitSettings")
    self.gearView="wardrobe";self:SelectSettingsPage("gear"); self:SyncSettings()
end

function P:TickSettings(elapsed)
    if not self.settings or not self.settings:IsShown() then return end
    for _,row in ipairs(self.toggleRows or {}) do
        if row.settingsPage:IsShown() and (row.settingsPage~=self.gearOptions or self.settingsPage=="gear") then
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
    self.gearScoreHint:SetText((self.db.smartGear and "Percent: combined change in survival, threat and mana." or
        "Percent: change in the weighted item score.").."\nGold: collection goal.")
    self.gearEnemyButton.label:SetText("Compare vs enemy level +"..self.db.gearEnemyOffset)
    self.gearProfileButton.label:SetText("Goal: "..self.gearProfiles[self.db.gearProfile].label..(not self.db.smartGear and " (smart comparisons off)" or ""))
    self.auraChoiceButton.label:SetText("Preferred: "..self:PreferredAura().name)
    self.previewSceneButton.label:SetText("Scene: "..self.previewScenes[self.previewScene or 1])
    self.previewButton.label:SetText(self.preview and "End preview" or "Preview HUD")
    self.moveButton.label:SetText(self.db.locked and "Move HUD" or "Lock HUD")
    self.diPreferredButton.label:SetText("Preferred: "..(self.db.diPreferred~="" and self.db.diPreferred or "automatic"))
    local status=self:MarkingStatus()
    self.settingsStatus:SetText("v"..self.version.."  /  Marking: "..status.."  /  /ptk markstatus")
    self:TickSettings(.016)
end
