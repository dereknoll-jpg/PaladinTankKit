local _, P = ...
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"
local skin = P.skin
local settingsSkin = {
    recessed={.045,.056,.073},
    control={.077,.094,.118},
    hover={.135,.149,.174},
    selected={.183,.126,.088},
    rim={.47,.32,.20},
    switchOff={.38,.43,.50},
    switchOn={.71,.47,.24},
    knobOn={1,.83,.57},
    knobOff={.73,.78,.84},
}
local valueModes = {
    number={label="Numbers", next="percent"},
    percent={label="Percentages", next="both"},
    both={label="Both", next="off"},
    off={label="Off", next="number"},
}
local buffModes = {
    off={"Off","all"},all={"All buffs","world"},world={"World buffs","flask"},
    flask={"Flasks","consumables"},consumables={"World buffs and flasks","off"},
}
local groupBuffModes=setmetatable({
    consumables={"World buffs and flasks","paladin"},paladin={"Paladin buffs","off"},
},{__index=buffModes})
local debuffModes = {off={"Off","cleanse"},cleanse={"Paladin dispels","all"},all={"All debuffs","off"}}
local unitFramePages={{"frames","Solo"},{"partyFrames","Party"},{"raidFrames","Raid"},{"frameAuras","Auras"}}
local previewLayouts={{"solo","Solo","frames"},{"party","Party","partyFrames"},
    {"20","Raid 20","raidFrames"},{"40","Raid 40","raidFrames"}}
local raidLayouts = {
    auto={label="Automatic", next="20"},
    ["20"]={label="20-player profile (with overflow)", next="40"},
    ["40"]={label="40-player profile", next="auto"},
}
local function label(parent, value, size, r,g,b)
    local t=parent:CreateFontString(nil,"OVERLAY")
    t:SetFont("Fonts\\ARIALN.TTF",size or 12,"")
    t:SetTextColor(r or skin.ivory[1],g or skin.ivory[2],b or skin.ivory[3]); t:SetText(value)
    return t
end
function P:ApplyPanelSkin(frame, fill, edge)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(fill[1],fill[2],fill[3],.98)
    frame:SetBackdropBorderColor(edge[1],edge[2],edge[3],1)
end

local function insideSettings(panel, frame)
    while frame and panel do
        if frame==panel then return true end
        frame=frame:GetParent()
    end
    return false
end

local function surface(parent, layer, name, x, y, sublevel)
    local art=parent:CreateTexture(nil,layer,nil,sublevel)
    art:SetTexture(media..name)
    art:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    art:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-x,y)
    return art
end

function P:StyleQuietButton(button)
    local active=button.selected or button.hovered
    local fill=active and skin.raised or skin.panel
    local edge=button.hovered and skin.brass or button.selected and skin.trim or skin.edge
    if button.settingsGlaze then
        fill=button.selected and settingsSkin.selected or button.hovered and settingsSkin.hover or settingsSkin.control
        edge=button.selected and skin.brass or button.hovered and settingsSkin.rim or skin.edge
        button.settingsGlaze:SetAlpha(button.selected and .92 or button.hovered and .55 or .22)
        button.settingsBevel:SetAlpha(button.selected and .90 or button.hovered and .48 or .18)
    end
    button:SetBackdropColor(fill[1],fill[2],fill[3],.98)
    button:SetBackdropBorderColor(edge[1],edge[2],edge[3],1)
    if button.selectionMark then
        button.selectionMark:SetShown(not not button.selected)
        button.label:SetTextColor(unpack(button.selected and skin.brass or skin.ivory))
    end
end

local function addSelectionMark(button)
    local mark=button:CreateTexture(nil,"ARTWORK")
    mark:SetPoint("TOPLEFT",1,-1);mark:SetPoint("BOTTOMRIGHT",button,"BOTTOMLEFT",3,1)
    mark:SetColorTexture(skin.brass[1],skin.brass[2],skin.brass[3],1)
    mark:Hide()
    button.selectionMark=mark
end

function P:QuietButton(parent, value, width, height, callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(width,height); self:ApplyPanelSkin(b,skin.panel,skin.edge)
    b.label=label(b,value,12); b.label:SetPoint("CENTER")
    if insideSettings(self.settings,parent) then
        b.settingsGlaze=surface(b,"BACKGROUND","SettingsGlaze",1,1,1)
        b.settingsBevel=b:CreateTexture(nil,"ARTWORK")
        b.settingsBevel:SetTexture(media.."AgedGoldEdge")
        b.settingsBevel:SetPoint("TOPLEFT",b,"TOPLEFT",1,0)
        b.settingsBevel:SetPoint("TOPRIGHT",b,"TOPRIGHT",-1,0)
        b.settingsBevel:SetHeight(1)
        self:StyleQuietButton(b)
    end
    b.glow=b:CreateTexture(nil,"BACKGROUND",nil,-1)
    b.glow:SetTexture(media.."Halo"); b.glow:SetBlendMode("ADD")
    b.glow:SetAllPoints(); b.glow:SetVertexColor(unpack(skin.brass)); b.glow:SetAlpha(0)
    b:SetScript("OnEnter",function() b.hovered=true; self:StyleQuietButton(b) end)
    b:SetScript("OnLeave",function() b.hovered=false; self:StyleQuietButton(b) end)
    b:SetScript("OnClick",callback)
    return b
end

function P:SelectSettingsPage(key)
    self.settingsPage=key
    local unitPage=self.unitFrameTabs[key]~=nil
    if unitPage then self.unitFramePage=key end
    self.unitFrameNav:SetShown(unitPage)
    self.unitFramePreviewShortcut:SetShown(unitPage)
    self.moveButton:SetShown(not unitPage)
    self.previewButton:SetShown(not unitPage)
    for name,button in pairs(self.unitFrameTabs) do
        button.selected=name==key
        self:StyleQuietButton(button)
    end
    for name,page in pairs(self.settingsPages) do page:SetShown(name==key) end
    for name,b in pairs(self.settingsTabs) do
        b.selected=name==key or (name=="frames" and unitPage)
        self:StyleQuietButton(b)
    end
    self.settings:SetSize(key=="gear" and 900 or 660,key=="gear" and 740 or 540)
    if self.settingsFooter then self.settingsFooter:SetWidth(key=="gear" and 856 or 616) end
    if key=="gear" then self:SelectGearView(self.gearView or "wardrobe")
    elseif self.wardrobeWindow then self.wardrobeWindow:Hide() end
end

function P:CreateUnitFramePreviewToolbar()
    local toolbar=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    self.unitFramePreviewToolbar=toolbar
    toolbar:SetSize(534,76)
    toolbar:SetPoint("TOP",UIParent,"TOP",0,-36)
    toolbar:SetFrameStrata("DIALOG")
    toolbar:SetClampedToScreen(true)
    toolbar:EnableMouse(true)
    self:ApplyPanelSkin(toolbar,skin.shell,settingsSkin.rim)
    self.unitFramePreviewHint=label(toolbar,"",12,unpack(skin.ivory))
    self.unitFramePreviewHint:SetPoint("TOPLEFT",12,-10)

    self.unitFrameLayoutButtons={}
    for index,entry in ipairs(previewLayouts) do
        local layout=entry[1]
        local button=self:QuietButton(toolbar,entry[2],60,26,function() self:SetUnitFramePreview(true,layout) end)
        button:SetPoint("BOTTOMLEFT",12+(index-1)*64,9)
        addSelectionMark(button)
        self.unitFrameLayoutButtons[layout]=button
    end
    self.unitFramePreviewSnap=self:QuietButton(toolbar,"",76,26,function()
        self.db.snapToGrid=not self.db.snapToGrid
        self:SyncUnitFramePreviewToolbar()
        self:SyncSettings()
    end)
    self.unitFramePreviewSnap:SetPoint("BOTTOMLEFT",268,9)
    local reset=self:QuietButton(toolbar,"Reset",51,26,function()
        if not InCombatLockdown() then self:ResetUnitFramePositions(self.unitFramePreviewLayout) end
    end)
    reset:SetPoint("BOTTOMLEFT",348,9)
    self.unitFramePreviewSettings=self:QuietButton(toolbar,"",76,26,function()
        if self.settings and self.settings:IsShown() then self.settings:Hide();return end
        self:ToggleSettings()
        for _,entry in ipairs(previewLayouts) do
            if entry[1]==self.unitFramePreviewLayout then self:SelectSettingsPage(entry[3]);break end
        end
        self:SyncSettings()
    end)
    self.unitFramePreviewSettings:SetPoint("BOTTOMLEFT",403,9)
    local exit=self:QuietButton(toolbar,"Done",43,26,function() self:SetUnitFramePreview(false) end)
    exit:SetPoint("BOTTOMLEFT",483,9)
    self.unitFramePreviewExit=exit
end

function P:SyncUnitFramePreviewToolbar()
    if not self.unitFramePreviewToolbar or not self.unitFramePreview then return end
    local layout=self.unitFramePreviewLayout
    for key,button in pairs(self.unitFrameLayoutButtons) do
        button.selected=key==layout
        self:StyleQuietButton(button)
    end
    local hint=tonumber(layout) and "Drag the raid header to move the grid, or drag a card."
        or layout=="party" and self.db.unitFramePartyGrouped and "Drag any party card to move the linked row."
        or "Drag a sample card to move it."
    self.unitFramePreviewHint:SetText(hint.." Positions save when you drop.")
    self.unitFramePreviewSnap.label:SetText(self.db.snapToGrid and "Snap: On" or "Snap: Off")
    self.unitFramePreviewSettings.label:SetText(self.settings and self.settings:IsShown() and "Hide settings" or "Settings")
end

function P:SelectGearView(view)
    self.gearView=view
    for key,button in pairs(self.gearTabs) do
        button.selected=view==key
        self:StyleQuietButton(button)
    end
    self.gearOptions:SetShown(view=="options")
    self.gearCollection:SetShown(view=="collection")
    if view=="wardrobe" then
        if not self.wardrobeWindow then self:CreateWardrobe() end
        self.wardrobeWindow:Show();self.wardrobeWindow.openedAt=GetTime();self:RefreshWardrobe(true)
    elseif self.wardrobeWindow then self.wardrobeWindow:Hide() end
    if view=="collection" then self:RefreshFarmList() end
end

function P:ToggleSettings()
    if self.settings then
        local opening=not self.settings:IsShown()
        self.settings:SetShown(opening)
        if opening then self:SelectSettingsPage(self.settingsPage or "appearance") end
        self:SyncSettings();return
    end
    local panel=CreateFrame("Frame","PaladinTankKitSettings",UIParent,"BackdropTemplate")
    self.settings=panel
    panel:SetSize(660,540); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true); panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",panel.StartMoving)
    panel:SetScript("OnDragStop",function(window)
        window:StopMovingOrSizing()
        if not self.db.snapToGrid then return end
        local x,y,scale=self:LayoutFrameCenter(window)
        if x then
            x,y=self:SnapLayoutPoint(x,y)
            window:ClearAllPoints()
            window:SetPoint("CENTER",UIParent,"CENTER",x/scale,y/scale)
        end
    end)
    self:ApplyPanelSkin(panel,skin.shell,settingsSkin.rim)
    local body=panel:CreateTexture(nil,"BACKGROUND")
    body:SetPoint("TOPLEFT",panel,"TOPLEFT",184,-103)
    body:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-12,47)
    body:SetColorTexture(.063,.078,.10,1)
    local sidebar=panel:CreateTexture(nil,"BACKGROUND",nil,1)
    sidebar:SetPoint("TOPLEFT",panel,"TOPLEFT",12,-103)
    sidebar:SetPoint("BOTTOMRIGHT",panel,"BOTTOMLEFT",180,47)
    sidebar:SetColorTexture(settingsSkin.recessed[1],settingsSkin.recessed[2],settingsSkin.recessed[3],1)
    local header=panel:CreateTexture(nil,"BACKGROUND")
    header:SetPoint("TOPLEFT",1,-1);header:SetPoint("BOTTOMRIGHT",panel,"TOPRIGHT",-1,-94)
    header:SetColorTexture(skin.panel[1],skin.panel[2],skin.panel[3],1)
    local headerGlaze=panel:CreateTexture(nil,"BACKGROUND",nil,2)
    headerGlaze:SetTexture(media.."SettingsGlaze")
    headerGlaze:SetPoint("TOPLEFT",panel,"TOPLEFT",1,-1)
    headerGlaze:SetPoint("BOTTOMRIGHT",panel,"TOPRIGHT",-1,-94)
    headerGlaze:SetAlpha(.96)
    local logo=panel:CreateTexture(nil,"ARTWORK")
    logo:SetTexture(media.."SettingsBadge"); logo:SetSize(66,66); logo:SetPoint("TOPLEFT",19,-14)
    label(panel,"Paladin TankKit",26,unpack(skin.ivory)):SetPoint("TOPLEFT",94,-25)
    label(panel,"Protection Paladin",12,unpack(skin.brass)):SetPoint("TOPLEFT",95,-56)
    local close=self:QuietButton(panel,"Close",60,28,function() panel:Hide() end); close:SetPoint("TOPRIGHT",-18,-18)
    local rule=panel:CreateTexture(nil,"ARTWORK")
    rule:SetTexture(media.."AgedGoldEdge")
    rule:SetPoint("TOPLEFT",22,-93);rule:SetPoint("BOTTOMRIGHT",panel,"TOPRIGHT",-22,-95)
    self.settingsPages,self.settingsTabs,self.checks,self.toggleRows={},{},{},{}
    local function page(key,title,description)
        local f=CreateFrame("Frame",nil,panel); f:SetSize(440,364); f:SetPoint("TOPLEFT",194,-116)
        label(f,title,21,unpack(skin.ivory)):SetPoint("TOPLEFT",0,0)
        label(f,description,12,unpack(skin.muted)):SetPoint("TOPLEFT",0,-27)
        self.settingsPages[key]=f; return f
    end
    local general=page("general","Tank reminders","Manage buff, shield and cleanse alerts.")
    local timers=page("timers","Ability timers","Middle-click a HUD icon to hide it. Re-enable it here.")
    self.restoreTimersButton=self:QuietButton(timers,"Restore all",98,24,function()self:RestoreTimers()end)
    self.restoreTimersButton:SetPoint("TOPRIGHT",0,0)
    local protection=page("protection","Active protection","Manage the icons above the timeline.")
    local emergency=page("emergency","Emergency rescue","One click to protect a living resurrection-class ally.")
    self.restoreProtectionButton=self:QuietButton(protection,"Restore all",98,24,function()self:RestoreTimers()end)
    self.restoreProtectionButton:SetPoint("TOPRIGHT",0,0)
    local marking=page("marking","Marking & bosses","Select a target, then click Skull or X.")
    local gearPage=page("gear","Gear","Gear goals and collection progress.")
    gearPage:SetSize(680,560)
    local gear=CreateFrame("Frame",nil,gearPage);gear:SetSize(440,364);gear:SetPoint("TOPLEFT",0,-52)
    self.gearOptions=gear
    local farm=CreateFrame("Frame",nil,gearPage);farm:SetSize(440,364);farm:SetPoint("TOPLEFT",0,-22)
    self.gearCollection=farm
    self.gearTabs={}
    for index,tab in ipairs({{"wardrobe","Wardrobe"},{"collection","Collection"},{"options","Gear options"}}) do
        local key=tab[1]
        local button=self:QuietButton(gearPage,tab[2],106,25,function() self:SelectGearView(key) end)
        button:SetPoint("TOPRIGHT",(index-3)*114,0)
        addSelectionMark(button)
        self.gearTabs[key]=button
    end
    local function unitPage(key,title,description)
        local content=page(key,title,description)
        content:ClearAllPoints()
        content:SetPoint("TOPLEFT",194,-155)
        return content
    end
    local frames=unitPage("frames","Solo frames","Hover over a card for character details, health and mana.")
    local partyFrames=unitPage("partyFrames","Party frames","Move the linked row together or ungroup it to place cards individually.")
    local raidFrames=unitPage("raidFrames","Raid frames","Preview and position either raid layout while solo.")
    local frameAuras=unitPage("frameAuras","Unit frame auras","Buff rows show the shortest remaining effects first.")
    self.unitFrameNav=CreateFrame("Frame",nil,panel)
    self.unitFrameNav:SetSize(440,27);self.unitFrameNav:SetPoint("TOPLEFT",194,-114)
    self.unitFrameTabs={}
    for index,tab in ipairs(unitFramePages) do
        local key=tab[1]
        local button=self:QuietButton(self.unitFrameNav,tab[2],106,27,function() self:SelectSettingsPage(key) end)
        button:SetPoint("TOPLEFT",(index-1)*111,0)
        addSelectionMark(button)
        self.unitFrameTabs[key]=button
    end
    local appearance=page("appearance","HUD appearance","Adjust scale, timeline length and motion.")
    local actionBars=page("actionBars","Action bars","Configure eight action bars and the paladin aura bar.")
    local barLayout=CreateFrame("Frame",nil,actionBars)
    local barAppearance=CreateFrame("Frame",nil,actionBars)
    barLayout:SetAllPoints(actionBars)
    barAppearance:SetAllPoints(actionBars)
    self.actionBarEditorIndex=1
    self.actionBarViews={}
    for index,entry in ipairs({{"layout","Layout",barLayout},{"artwork","Artwork",barAppearance}}) do
        local key=entry[1]
        local tab=self:QuietButton(actionBars,entry[2],79,25,function()
            self.actionBarView=key
            self:SyncSettings()
        end)
        tab:SetPoint("TOPRIGHT",(index-2)*85,0)
        addSelectionMark(tab)
        self.actionBarViews[key]={button=tab,frame=entry[3]}
    end
    local transfer=page("transfer","Settings transfer","Copy your TankKit preferences and layout to another character.")
    local profileBox=CreateFrame("EditBox",nil,transfer,"InputBoxTemplate")
    profileBox:SetSize(416,30)
    profileBox:SetPoint("TOPLEFT",8,-102)
    profileBox:SetAutoFocus(false)
    profileBox:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    local transferStatus=label(transfer,"",12,unpack(skin.ivory))
    transferStatus:SetPoint("TOPLEFT",0,-192)
    label(transfer,"Export, then Ctrl+C to copy. Paste a string here to import.",12,unpack(skin.muted)):SetPoint("TOPLEFT",0,-68)
    label(transfer,"Import replaces your TankKit settings and reloads the UI.",12,unpack(skin.muted)):SetPoint("TOPLEFT",0,-218)
    label(transfer,"WoW Edit Mode layouts and keybinds are shared through WoW.",12,unpack(skin.muted)):SetPoint("TOPLEFT",0,-240)
    self:QuietButton(transfer,"Export settings",132,28,function()
        profileBox:SetText(self:ExportSettingsString())
        profileBox:SetFocus()
        profileBox:HighlightText()
        transferStatus:SetText("Settings selected for copying.")
    end):SetPoint("TOPLEFT",0,-149)
    self:QuietButton(transfer,"Import and reload",146,28,function()
        local ok,message=self:ImportSettingsString(profileBox:GetText())
        if ok then ReloadUI() else transferStatus:SetText(message) end
    end):SetPoint("TOPLEFT",146,-149)
    for i,tab in ipairs({{"appearance","Appearance"},{"frames","Unit frames"},{"actionBars","Action bars"},{"general","Reminders"},{"gear","Gear"},{"timers","Ability timers"},{"protection","Protection"},{"emergency","Emergency DI"},{"marking","Marking & bosses"},{"transfer","Settings transfer"}}) do
        local key=tab[1]
        local b=self:QuietButton(panel,tab[2],150,32,function()
            self:SelectSettingsPage(key=="frames" and (self.unitFramePage or key) or key)
        end)
        b.label:ClearAllPoints();b.label:SetPoint("LEFT",14,0)
        addSelectionMark(b)
        b:SetPoint("TOPLEFT",22,-116-(i-1)*36); self.settingsTabs[key]=b
    end
    local function toggle(parent,index,key,title,hint,width)
        local compact=parent~=timers
        local height=width and 28 or parent==frames and 27 or parent==appearance and 31 or compact and 34 or 44
        local row=self:QuietButton(parent,"",width or 440,height,function()
            if InCombatLockdown() and (key=="showDI" or key=="diAllowRaid" or key=="diHealersOnly" or key=="diPreferredOnly"
                or (key=="enabled" and self.db.showDI)) then self:Print("Change emergency-button settings outside combat.");return end
            self.db[key]=not self.db[key]
            if key=="showDI" or key=="diAllowRaid" or key=="diHealersOnly" or key=="diPreferredOnly" or key=="enabled" then self:RefreshRescue() end
            if key=="unitFrameArtwork" then
                self:RefreshUnitFrameArtwork()
            elseif key=="unitFrameSurnames" then
                self:RefreshUnitFrameText()
            elseif parent==frames or parent==partyFrames or parent==frameAuras or parent==raidFrames or key=="enabled" then
                self:RefreshUnitFrames()
                self:RefreshBlizzardUnitFrames()
                if InCombatLockdown() then self:Print("Unit frame changes apply after combat.") end
            end
            if key=="autoMark" or key=="enabled" then self:ResetMarking() end
            if key=="smartGear" or key=="gearSetGuard" then self:ClearGearCache() end
            if key=="farmList" then self:RefreshFarmList() end
            if key=="farmList" or key=="enabled" then self:RefreshWardrobe(false) end
            if key=="unitFramePlayerCast" or key=="castBarStyle" or key=="enabled" then self:RefreshPlayerCastBarStyle() end
            if parent==barLayout or parent==barAppearance or key=="enabled" then
                self:RefreshActionBarArtwork()
                if InCombatLockdown() then self:Print("Action bar artwork changes apply after combat.") end
            end
            self:SyncSettings(); self:Render()
        end)
        row.settingsPage=parent
        row:SetPoint("TOPLEFT",0,-53-(index-1)*(height+4)); row.label:Hide()
        local titleText=label(row,title,compact and 12 or 13)
        if hint then
            titleText:SetPoint("TOPLEFT",12,compact and -4 or -7)
            label(row,hint,compact and 10 or 11,unpack(skin.muted)):SetPoint("TOPLEFT",12,parent==frames and -16 or compact and -20 or -25)
        else titleText:SetPoint("LEFT",12,0) end
        row.track=row:CreateTexture(nil,"ARTWORK"); row.track:SetTexture(media.."SettingsSwitchTrack")
        row.track:SetSize(32,16); row.track:SetPoint("RIGHT",-13,0)
        row.knob=row:CreateTexture(nil,"OVERLAY"); row.knob:SetTexture(media.."SettingsSwitchKnob"); row.knob:SetSize(12,12)
        self.checks[key]=row
        row.option=key;self.toggleRows[#self.toggleRows+1]=row
        return row
    end
    toggle(barLayout,1,"actionBarArtwork","Skin WoW action bars","Apply TankKit artwork to every bar, including the experience bar.")
    local function barButton(text,width,x,y,onClick)
        local button=self:QuietButton(barLayout,text,width,27,onClick)
        button:SetPoint("TOPLEFT",x,y)
        return button
    end
    local function selectBar(delta)
        self.actionBarEditorIndex=(self.actionBarEditorIndex-1+delta)%#self.customActionBarDefinitions+1
        self:SyncSettings()
    end
    barButton("<",31,0,-94,function() selectBar(-1) end)
    barButton(">",31,186,-94,function() selectBar(1) end)
    self.actionBarName=label(barLayout,"",14,unpack(skin.ivory))
    self.actionBarName:SetPoint("TOP",barLayout,"TOPLEFT",108,-100)
    self.actionBarSliders={}
    for index,entry in ipairs({{"count","Buttons",1},{"columns","Columns",1},{"size","Button size",2},
        {"spacing","Spacing",1},{"opacity","Opacity",10}}) do
        local key,title,step=unpack(entry)
        local y=-130-(index-1)*33
        label(barLayout,title,12,unpack(skin.muted)):SetPoint("TOPLEFT",4,y-6)
        local function adjust(delta)
            local selection=self.actionBarEditorIndex
            self:SetCustomActionBarValue(selection,key,self:CustomActionBarValue(selection,key)+delta*step)
        end
        barButton("-",29,113,y,function() adjust(-1) end)
        local readout=label(barLayout,"",12,unpack(skin.ivory))
        readout:SetPoint("TOP",barLayout,"TOPLEFT",164,y-7)
        self.actionBarSliders[key]=readout
        barButton("+",29,189,y,function() adjust(1) end)
    end
    self.actionBarUnlockButton=barButton("Unlock all bars",206,234,-94,function()
        self:SetActionBarsUnlocked(not self.actionBarsUnlocked)
    end)
    barButton("Use WoW layout",206,234,-127,function() self:ResetCustomActionBar(self.actionBarEditorIndex) end)
    barButton("Reset XP position",206,234,-160,function() self:ResetExperienceBarPosition() end)
    toggle(barAppearance,1,"actionBarHotkeys","Show keybinds","Apply to all skinned bars.")
    toggle(barAppearance,2,"actionBarMacroNames","Show macro names","Apply to all skinned bars.")
    toggle(barAppearance,3,"actionBarEmptySlots","Show empty sockets","Apply to all skinned bars.")
    toggle(barAppearance,4,"actionBarBackplate","Armor backplate","Join nearby action rows, the menu, and the XP track.")
    toggle(barAppearance,5,"actionBarPageLock","Lock action pages","Hide the arrows and block manual page shortcuts.")
    for row,entry in ipairs({{"unitFramePlayer","Player","Player cast bar"},
        {"unitFrameTarget","Target","Target cast bar"},
        {"unitFrameTargetTarget","Target of target","Target-of-target cast bar"}}) do
        local offset=-53-(row-1)*31
        local card=toggle(frames,row,entry[1],entry[2],nil,216)
        local cast=toggle(frames,row,entry[1].."Cast",entry[3],nil,216)
        card:ClearAllPoints();card:SetPoint("TOPLEFT",0,offset)
        cast:ClearAllPoints();cast:SetPoint("TOPLEFT",224,offset)
    end
    for index,entry in ipairs({
        {"unitFrameBoP","Blessing of Protection"},
        {"unitFrameFreedom","Blessing of Freedom"},
        {"unitFrameLayOnHands","Lay on Hands"},
        {"unitFrameDivineProtection","Divine Protection / Shield","Player frame only"},
        {"unitFrameCleanse","Purify / Cleanse","Uses your trained spell"},
    }) do
        local row=toggle(frames,4,entry[1],entry[2],entry[3],216)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT",index<=3 and 0 or 224,-146-((index-1)%3)*31)
    end
    local lock=toggle(frames,7,"unitFramesLocked","Lock unit frames",nil,216)
    lock:ClearAllPoints();lock:SetPoint("TOPLEFT",0,-239)
    local artwork=toggle(frames,7,"unitFrameArtwork","Armor frame artwork",nil,216)
    artwork:ClearAllPoints();artwork:SetPoint("TOPLEFT",224,-239)
    local manaRule=toggle(frames,8,"unitFrameManaRule","Five-second rule","Show the mana recovery countdown.",216)
    manaRule:ClearAllPoints();manaRule:SetPoint("TOPLEFT",0,-270)
    local surnames=toggle(frames,8,"unitFrameSurnames","Show last names","On all TankKit unit frames.",216)
    surnames:ClearAllPoints();surnames:SetPoint("TOPLEFT",224,-270)
    toggle(partyFrames,1,"unitFrameParty","Party frames","Show your party members while in a party.")
    toggle(partyFrames,2,"unitFramePartyGrouped","Group party cards","Move the four linked cards together.")
    toggle(partyFrames,3,"unitFramePartyActions","Emergency buttons","Show group actions, including Purify / Cleanse when enabled.")
    local function previewButton(parent,layout,width)
        return self:QuietButton(parent,"",width,28,function()
            self:ToggleUnitFramePreview(layout)
        end)
    end
    self.soloFramePreviewButton=previewButton(frames,"solo",124)
    self.soloFramePreviewButton:SetPoint("TOPLEFT",0,-306)
    self.unitFramePreviewButton=previewButton(partyFrames,"party",124)
    self.unitFramePreviewButton:SetPoint("TOPLEFT",0,-221)
    local partyDock=self:QuietButton(partyFrames,"Dock party frames",146,28,function()
        if InCombatLockdown() then self:Print("Dock party frames outside combat.");return end
        self:ResetUnitFramePositions("party")
    end)
    partyDock:SetPoint("TOPRIGHT",0,-221)
    self.unitFrameValueButton=self:QuietButton(frames,"",174,28,function()
        self.db.unitFrameHealthText=valueModes[self.db.unitFrameHealthText].next
        self:RefreshUnitFrameText()
        self:SyncSettings()
    end)
    self.unitFrameValueButton:SetPoint("TOPLEFT",132,-306)
    local dock=self:QuietButton(frames,"Dock all frames",126,28,function()
        if InCombatLockdown() then self:Print("Dock unit frames outside combat.");return end
        self:ResetUnitFramePositions()
    end)
    dock:SetPoint("TOPRIGHT",0,-306)
    local function raidToggle(row,column,key,title)
        local button=toggle(raidFrames,row,key,title,nil,216)
        button:ClearAllPoints();button:SetPoint("TOPLEFT",column*224,-53-(row-1)*34)
    end
    raidToggle(1,0,"unitFrameRaid","Enable raid frames")
    raidToggle(1,1,"unitFrameRaidName","Player names")
    raidToggle(2,0,"unitFrameRaidActions","Emergency buttons")
    local function refreshRaidSettings()
        self:RefreshUnitFrames()
        self:SyncSettings()
        if InCombatLockdown() then self:Print("Raid layout changes apply after combat.") end
    end
    self.raidLayoutButton=self:QuietButton(raidFrames,"",252,30,function()
        self.db.unitFrameRaidLayout=raidLayouts[self.db.unitFrameRaidLayout].next
        refreshRaidSettings()
    end)
    self.raidLayoutButton:SetPoint("TOPLEFT",0,-121)
    self.raidSortButton=self:QuietButton(raidFrames,"",180,30,function()
        self.db.unitFrameRaidSort=self.db.unitFrameRaidSort=="role" and "roster" or "role"
        refreshRaidSettings()
    end)
    self.raidSortButton:SetPoint("TOPRIGHT",0,-121)
    self.raidPreviewButtons={}
    self.raidScaleLabels={}
    for index, layout in ipairs({"20","40"}) do
        local offset=-231-(index-1)*34
        local preview=previewButton(raidFrames,layout,144)
        preview:SetPoint("TOPLEFT",0,offset)
        self.raidPreviewButtons[layout]=preview
        local reset=self:QuietButton(raidFrames,"Reset "..layout.."-player positions",141,28,function()
            if InCombatLockdown() then self:Print("Reset raid positions outside combat.");return end
            self:ResetUnitFramePositions(layout)
        end)
        reset:SetPoint("TOPRIGHT",0,offset)
        local scaleKey="unitFrameRaidScale"..layout
        local function changeScale(delta)
            local percent=math.floor(self.db[scaleKey]*10+.5)+delta
            self.db[scaleKey]=math.max(6,math.min(15,percent))/10
            refreshRaidSettings()
        end
        local smaller=self:QuietButton(raidFrames,"-",30,26,function() changeScale(-1) end)
        smaller:SetPoint("TOPLEFT",154,offset-1)
        local readout=label(raidFrames,"",12,unpack(skin.ivory))
        readout:SetPoint("TOP",raidFrames,"TOPLEFT",221,offset-6)
        self.raidScaleLabels[layout]=readout
        local larger=self:QuietButton(raidFrames,"+",30,26,function() changeScale(1) end)
        larger:SetPoint("TOPLEFT",258,offset-1)
    end
    label(raidFrames,"Drag the raid header to move the grid, or drag a card on its own.",12,unpack(skin.muted)):SetPoint("TOPLEFT",0,-305)
    self.raidValueButtons={}
    for index,resource in ipairs({"Health","Mana"}) do
        local key="unitFrameRaid"..resource.."Text"
        local button=self:QuietButton(raidFrames,"",216,28,function()
            self.db[key]=valueModes[self.db[key]].next
            refreshRaidSettings()
        end)
        button:SetPoint("TOPLEFT",(index-1)*224,-156)
        self.raidValueButtons[resource]=button
    end
    self.raidDebuffMode=self:QuietButton(raidFrames,"",440,28,function()
        self.db.unitFrameRaidDebuffs=debuffModes[self.db.unitFrameRaidDebuffs][2]
        refreshRaidSettings()
    end)
    self.raidDebuffMode:SetPoint("TOPLEFT",0,-191)
    self.auraModeButtons={}
    local function auraMode(parent,key,modes,title,x,y)
        local button=self:QuietButton(parent,"",216,28,function()
            self.db[key]=modes[self.db[key]][2]
            self:RefreshUnitFrames();self:SyncSettings()
        end)
        button:SetPoint("TOPLEFT",x,y)
        self.auraModeButtons[key]={button=button,modes=modes,title=title}
    end
    auraMode(partyFrames,"unitFramePartyBuffs",groupBuffModes,"Buffs",0,-173)
    auraMode(raidFrames,"unitFrameRaidBuffs",groupBuffModes,"Buffs",224,-87)
    auraMode(partyFrames,"unitFramePartyDebuffs",debuffModes,"Debuffs",224,-173)
    for index,entry in ipairs({{"","Player"},{"Target","Target"},{"TargetTarget","Target of target"}}) do
        local key,title=entry[1],entry[2]
        local offset=-53-(index-1)*34
        auraMode(frameAuras,"unitFrame"..key.."Buffs",buffModes,title.." buffs",0,offset)
        auraMode(frameAuras,"unitFrame"..key.."Debuffs",debuffModes,title.." debuffs",224,offset)
    end
    local buffTimers=toggle(frameAuras,1,"unitFrameBuffTimers","Buff countdowns","Show time left on Solo and Party buffs.")
    buffTimers:ClearAllPoints();buffTimers:SetPoint("TOPLEFT",0,-164)
    label(frameAuras,"Buff limit per card",13):SetPoint("TOPLEFT",0,-224)
    local function changeLimit(delta)
        self.db.unitFrameAuraLimit=math.max(1,math.min(20,self.db.unitFrameAuraLimit+delta))
        self:RefreshUnitFrames();self:SyncSettings()
    end
    local fewer=self:QuietButton(frameAuras,"-",30,28,function() changeLimit(-1) end)
    fewer:SetPoint("TOPLEFT",148,-217)
    self.frameAuraLimit=label(frameAuras,"",13);self.frameAuraLimit:SetPoint("TOPLEFT",193,-224)
    local more=self:QuietButton(frameAuras,"+",30,28,function() changeLimit(1) end)
    more:SetPoint("TOPLEFT",223,-217)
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
        {"stateAnimations","State transitions","One arrival sweep and a gentle expiration pulse."},
        {"castBarStyle","Style Blizzard player cast bar","Apply the TankKit look when using the Blizzard player frame."}}) do toggle(appearance,i,option[1],option[2],option[3]) end
    local gridSnap=toggle(appearance,1,"snapToGrid","Snap to grid",nil,130)
    gridSnap:ClearAllPoints();gridSnap:SetPoint("TOPLEFT",142,-333)
    local minus=self:QuietButton(appearance,"-",30,28,function() self:SetScale(self.db.scale-.05) end); minus:SetPoint("TOPLEFT",12,-299)
    self.scaleLabel=label(appearance,"",12); self.scaleLabel:SetPoint("TOPLEFT",51,-307)
    local plus=self:QuietButton(appearance,"+",30,28,function() self:SetScale(self.db.scale+.05) end); plus:SetPoint("TOPLEFT",132,-299)
    self.horizonButton=self:QuietButton(appearance,"",180,28,function()
        self.db.horizon=self.db.horizon==15 and 30 or (self.db.horizon==30 and 60 or 15)
        self:SyncSettings(); self:Render()
    end); self.horizonButton:SetPoint("TOPLEFT",182,-299)
    self.previewSceneButton=self:QuietButton(appearance,"",158,28,function()
        if InCombatLockdown() then return end
        self.previewScene=(self.previewScene or 1)%#self.previewScenes+1
        if self.preview then self.previewStart=GetTime();self.previewSample=nil end
        self:SyncSettings();self:Render()
    end)
    self.previewSceneButton:SetPoint("TOPLEFT",282,-333)
    local reset=self:QuietButton(appearance,"Reset position",120,28,function() self:FinishHUDDrag(true);self.db.position=nil; self:Position() end); reset:SetPoint("TOPLEFT",12,-333)
    local footer=panel:CreateTexture(nil,"ARTWORK")
    footer:SetTexture(media.."AgedGoldEdge")
    footer:SetAlpha(.66)
    footer:SetSize(616,2);footer:SetPoint("BOTTOMLEFT",22,50)
    self.settingsFooter=footer
    self.settingsStatus=label(panel,"",11,unpack(skin.muted)); self.settingsStatus:SetPoint("BOTTOMLEFT",24,22)
    self.previewButton=self:QuietButton(panel,"Preview HUD",126,30,function() self:TogglePreview() end); self.previewButton:SetPoint("BOTTOMRIGHT",-22,14)
    self.moveButton=self:QuietButton(panel,"Move HUD",106,30,function() self.db.locked=not self.db.locked; self:SyncSettings(); self:Render() end); self.moveButton:SetPoint("BOTTOMRIGHT",-158,14)
    self.unitFramePreviewShortcut=self:QuietButton(panel,"",146,30,function()
        if self.unitFramePreview then panel:Hide();return end
        local layout=self.settingsPage=="partyFrames" and "party"
            or self.settingsPage=="raidFrames" and self:EffectiveRaidFrameLayout() or "solo"
        self:ToggleUnitFramePreview(layout)
    end)
    self.unitFramePreviewShortcut:SetPoint("BOTTOMRIGHT",-22,14)
    panel:SetScript("OnShow",function() self:SyncUnitFramePreviewToolbar() end)
    panel:SetScript("OnHide",function() self:SyncUnitFramePreviewToolbar() end)
    panel:SetScript("OnUpdate",function(_,elapsed) self:TickSettings(elapsed) end)
    tinsert(UISpecialFrames,"PaladinTankKitSettings")
    self.gearView="wardrobe";self:SelectSettingsPage("appearance"); self:SyncSettings()
end

function P:TickSettings(elapsed)
    if not self.settings or not self.settings:IsShown() then return end
    for _,row in ipairs(self.toggleRows or {}) do
        if row.settingsPage:IsVisible() then
            local target=self.db[row.option] and 1 or 0
            local immediate=not self.db.effects or self.db.reducedMotion or not self.db.stateAnimations
            local position=row.position or target
            if immediate or math.abs(position-target)<.002 then position=target
            else position=position+(target-position)*(1-math.exp(-25*math.min(elapsed or .016,.1))) end
            if row.position~=position then
                row.position=position
                row.knob:SetPoint("LEFT",row.track,"LEFT",2+position*16,0)
            end
            if row.switchTarget~=target then
                row.switchTarget=target
                row.track:SetVertexColor(unpack(target==1 and settingsSkin.switchOn or settingsSkin.switchOff))
                row.knob:SetVertexColor(unpack(target==1 and settingsSkin.knobOn or settingsSkin.knobOff))
            end
        end
    end
end

function P:SyncSettings()
    if not self.settings then return end
    self.actionBarUnlockButton.label:SetText(self.actionBarsUnlocked and "Lock action bars" or "Unlock all bars")
    local activeBar=self.actionBarEditorIndex
    self.actionBarName:SetText(self.customActionBarDefinitions[activeBar].title)
    for key,view in pairs(self.actionBarViews) do
        local selected=key==(self.actionBarView or "layout")
        view.frame:SetShown(selected)
        view.button.selected=selected
        self:StyleQuietButton(view.button)
    end
    for key,readout in pairs(self.actionBarSliders) do
        readout:SetText(tostring(self:CustomActionBarValue(activeBar,key))..(key=="opacity" and "%" or ""))
    end
    self.scaleLabel:SetText(math.floor(self.db.scale*100+.5).."% scale")
    self.horizonButton.label:SetText(self.db.horizon.." second timeline")
    self.gearScoreHint:SetText((self.db.smartGear and "Percent: combined change in survival, threat and mana." or
        "Percent: change in the weighted item score.").."\nGold: collection goal.")
    self.gearEnemyButton.label:SetText("Compare vs enemy level +"..self.db.gearEnemyOffset)
    self.gearProfileButton.label:SetText("Goal: "..self.gearProfiles[self.db.gearProfile].label..(not self.db.smartGear and " (smart comparisons off)" or ""))
    self.auraChoiceButton.label:SetText("Preferred: "..self:PreferredAura().name)
    self.previewSceneButton.label:SetText("Scene: "..self.previewScenes[self.previewScene or 1])
    self.previewButton.label:SetText(self.preview and "End preview" or "Preview HUD")
    local previewLayout=self.unitFramePreview and self.unitFramePreviewLayout
    self.unitFramePreviewShortcut.label:SetText(previewLayout and "Hide settings to move" or "Preview and position")
    self:SyncUnitFramePreviewToolbar()
    self.soloFramePreviewButton.label:SetText(previewLayout=="solo" and "End solo preview" or "Preview solo")
    self.unitFramePreviewButton.label:SetText(previewLayout=="party" and "End party preview" or "Preview party")
    self.raidLayoutButton.label:SetText("Live layout: "..raidLayouts[self.db.unitFrameRaidLayout].label)
    self.raidSortButton.label:SetText(self.db.unitFrameRaidSort=="role" and "Sort by role" or "Sort by roster")
    for layout,button in pairs(self.raidPreviewButtons) do
        local action=previewLayout==layout and "End " or "Preview "
        button.label:SetText(action..layout.."-player layout")
        self.raidScaleLabels[layout]:SetText(math.floor(self.db["unitFrameRaidScale"..layout]*100+.5).."% scale")
    end
    self.raidDebuffMode.label:SetText("Debuffs in cards: "..debuffModes[self.db.unitFrameRaidDebuffs][1])
    for resource,button in pairs(self.raidValueButtons) do
        local key="unitFrameRaid"..resource.."Text"
        button.label:SetText(resource.." values: "..valueModes[self.db[key]].label)
    end
    self.unitFrameValueButton.label:SetText("Values: "..valueModes[self.db.unitFrameHealthText].label)
    for key,choice in pairs(self.auraModeButtons) do
        choice.button.label:SetText(choice.title..": "..choice.modes[self.db[key]][1])
    end
    self.frameAuraLimit:SetText(tostring(self.db.unitFrameAuraLimit))
    self.moveButton.label:SetText(self.db.locked and "Move HUD" or "Lock HUD")
    self.diPreferredButton.label:SetText("Preferred: "..(self.db.diPreferred~="" and self.db.diPreferred or "automatic"))
    local status=self:MarkingStatus()
    self.settingsStatus:SetText("v"..self.version.."  /  Marking: "..status.."  /  /ptk markstatus")
    self:TickSettings(.016)
end
