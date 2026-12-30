local _, P = ...
local media = "Interface\\AddOns\\PaladinTankKit\\Media\\"
local microButtons = {"CharacterMicroButton","ProfessionMicroButton","SpellbookMicroButton","TalentMicroButton",
    "LegacyMicroButton","AchievementMicroButton","QuestLogMicroButton","WorldMapMicroButton","SocialsMicroButton",
    "HousingMicroButton","GuildMicroButton","LFDMicroButton","CollectionsMicroButton","EJMicroButton",
    "PVPMicroButton","HelpMicroButton","StoreMicroButton","MainMenuMicroButton"}
local bagButtons = {"KeyRingButton","MainMenuBarBackpackButton","CharacterBag0Slot","CharacterBag1Slot",
    "CharacterBag2Slot","CharacterBag3Slot","CharacterReagentBag0Slot","BagBarExpandToggle"}
local hiddenArt = {}
local place

local function suppress(self,region)
    if not region or type(region.SetAlpha)~="function" then return end
    -- A bar's named fields may resolve to frames on some clients. Never
    -- hide a frame here, since it could own native action buttons.
    if self:Call(region.IsObjectType,region,"Texture")~=true
        and self:Call(region.IsObjectType,region,"FontString")~=true then return end
    local alpha=self:Call(region.GetAlpha,region)
    if not self:Number(alpha) then return end
    if hiddenArt[region]==nil then hiddenArt[region]=alpha end
    if alpha~=0 then region:SetAlpha(0) end
end

local function fadeButton(self,rim)
    local desired=rim.enabled and (rim.hover and .65 or rim.selected and .31 or 0) or 0
    local current=rim.light:GetAlpha()
    if current==desired or not (self.db.effects and self.db.stateAnimations) or self.db.reducedMotion then
        rim.light:SetAlpha(desired)
        self.actionBarFades[rim]=nil
    else
        self.actionBarFades[rim]={from=current,to=desired,elapsed=0,duration=desired>current and .12 or .20}
    end
end

local function paintButton(self,button,utility)
    local rims=self.actionBarRims
    local rim=rims[button]
    if not rim then
        rim=CreateFrame("Frame",nil,UIParent)
        rim:EnableMouse(false)
        rim:SetFrameStrata(button:GetFrameStrata())
        rim:SetFrameLevel(button:GetFrameLevel()+1)
        rim.border=rim:CreateTexture(nil,"ARTWORK")
        rim.border:SetAllPoints()
        rim.border:SetTexture(media.."ActionButtonRim")
        rim.border:SetVertexColor(1,1,1,1)
        rim.backing=rim:CreateTexture(nil,"BACKGROUND")
        rim.backing:SetAllPoints()
        rim.backing:SetTexture(media.."ActionButtonSocket")
        rim.light=rim:CreateTexture(nil,"ARTWORK",nil,1)
        rim.light:SetAllPoints()
        rim.light:SetTexture(media.."ActionButtonLight")
        rim.light:SetAlpha(0)
        rims[button]=rim
    end
    rim.enabled,rim.utility=true,utility
    return rim
end

local function updateSlot(self,button,rim,adjustNative,uiScale)
    local icon=button.icon or button.Icon
    local occupied=rim.utility or not icon
        or (self:Call(icon.IsShown,icon)~=false and self:Call(icon.GetTexture,icon)~=nil)
    local reserved=not rim.utility and self.db.actionBarEmptySlots and button.container
        and button:GetParent()==button.container and not button:IsShown()
    local anchor=reserved and button.container or button
    local shown=anchor:IsVisible() and (occupied or self.db.actionBarEmptySlots)
    local alpha=shown and self:Call(anchor.GetEffectiveAlpha,anchor)
    local scale=shown and self:Call(anchor.GetEffectiveScale,anchor)
    if shown and self:Number(alpha) and alpha>0 and self:Number(scale) and self:Number(uiScale) and uiScale>0 then
        local ok,x,y,w,h=pcall(anchor.GetRect,anchor)
        if ok and self:Number(x) and self:Number(y) and self:Number(w) and self:Number(h) and w>0 and h>0 then
            local ratio=scale/uiScale
            place(rim,x*ratio,y*ratio,w*ratio,h*ratio,alpha)
        else rim:Hide() end
    else
        rim:Hide()
    end
    rim.border:SetShown(not not occupied and not reserved)
    rim.backing:SetShown(not not (reserved or not occupied))
    if adjustNative and not rim.utility then
        local normal=self:Call(button.GetNormalTexture,button)
        if normal~=icon then suppress(self,normal) end
        if not self.db.actionBarHotkeys then suppress(self,button.HotKey) end
        if not self.db.actionBarMacroNames then suppress(self,button.Name) end
    end
end

local function hideRow(self,bar)
    for _,key in ipairs({"BorderArt","BackgroundArt","Background"}) do suppress(self,bar[key]) end
    for _,key in ipairs({"HorizontalDividersPool","VerticalDividersPool"}) do
        local pool=bar[key]
        if pool then
            for divider in pool:EnumerateActive() do suppress(self,divider) end
        end
    end
end

local function newConsolePlate()
    local frame=CreateFrame("Frame",nil,UIParent)
    frame:SetFrameStrata("LOW")
    frame:SetFrameLevel(1)
    frame:Hide()
    local left=frame:CreateTexture(nil,"BACKGROUND")
    local middle=frame:CreateTexture(nil,"BACKGROUND")
    local right=frame:CreateTexture(nil,"BACKGROUND")
    for _,piece in ipairs({left,middle,right}) do piece:SetTexture(media.."ActionConsolePlate") end
    left:SetTexCoord(0,.25,0,1)
    middle:SetTexCoord(.25,.75,0,1)
    right:SetTexCoord(.75,1,0,1)
    left:SetPoint("TOPLEFT",frame,"TOPLEFT")
    left:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT")
    right:SetPoint("TOPRIGHT",frame,"TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT")
    left:SetWidth(24);right:SetWidth(24)
    middle:SetPoint("TOPLEFT",left,"TOPRIGHT")
    middle:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT")
    frame.leftShoulder,frame.rightShoulder=left,right
    return frame
end

local function contourShoulder(piece,inset,flip)
    local trimmed=inset>=8
    local width=trimmed and inset/.70 or 24
    if piece.contourWidth==width and piece.contoured==trimmed then return end
    piece.contourWidth,piece.contoured=width,trimmed
    piece:SetWidth(width)
    if trimmed then
        piece:SetTexture(media.."ActionConsoleContour")
        piece:SetTexCoord(flip and 1 or 0,flip and 0 or 1,0,1)
    else
        piece:SetTexture(media.."ActionConsolePlate")
        piece:SetTexCoord(flip and .75 or 0,flip and 1 or .25,0,1)
    end
end

local function newEndcap(flip)
    local frame=CreateFrame("Frame",nil,UIParent)
    frame:SetFrameStrata("LOW")
    frame:SetFrameLevel(2)
    frame:Hide()
    local armor=frame:CreateTexture(nil,"BACKGROUND")
    armor:SetAllPoints(frame)
    armor:SetTexture(media.."ActionBarEndcap")
    if flip then armor:SetTexCoord(1,0,0,1) end
    local icon=frame:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("CENTER",frame,"CENTER",flip and 8 or -8,0)
    icon:SetTexture(media..(flip and "ActionBarSword" or "SettingsBadge"))
    frame.icon=icon
    return frame
end

local function hideEndcap(cap,keepNative)
    if cap.nativeArt and not keepNative then
        cap.nativeArt:SetAlpha(cap.nativeAlpha)
        cap.nativeArt,cap.nativeAlpha=nil,nil
    end
    cap:Hide()
end

place=function(frame,x,y,width,height,alpha)
    if frame.x~=x or frame.y~=y or frame.width~=width or frame.height~=height then
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
        frame:SetSize(width,height)
        frame.x,frame.y,frame.width,frame.height=x,y,width,height
    end
    if frame.artAlpha~=alpha then frame:SetAlpha(alpha);frame.artAlpha=alpha end
    frame:Show()
end

local function getBounds(self,buttons,uiScale)
    local left,bottom,right,top,alpha
    for _,button in ipairs(buttons) do
        if button:IsVisible() and type(button.GetRect)=="function" then
            local visible=self:Call(button.GetEffectiveAlpha,button) or 1
            local scale=self:Call(button.GetEffectiveScale,button)
            local ok,x,y,w,h=pcall(button.GetRect,button)
            if ok and visible>0 and self:Number(scale) and self:Number(x) and self:Number(y)
                and self:Number(w) and self:Number(h) and w>0 and h>0 then
                local ratio=scale/uiScale
                x,y,w,h=x*ratio,y*ratio,w*ratio,h*ratio
                left=math.min(left or x,x)
                bottom=math.min(bottom or y,y)
                right=math.max(right or x+w,x+w)
                top=math.max(top or y+h,y+h)
                alpha=math.max(alpha or 0,visible)
            end
        end
    end
    return left,bottom,right,top,alpha
end

local function endcapHidden(self,native)
    local setting=Enum and Enum.EditModeMainActionBarEndCapSetting
    return native and (native.isVisible==false or setting and setting.Hidden~=nil
        and self:Call(native.GetSettingValueBool,native,setting.Hidden)==true)
end

local function positionConsole(self,uiScale,left,bottom,right,top,alpha,screenWidth)
    local panel=self.actionBarConsole
    if not panel then return end
    if not self.db.actionBarBackplate then panel:Hide();return end
    local deckTop=top
    local upperLeft,upperRight
    local x,y,w,h=self:ExperienceBarGeometry()
    if x then
        local px,py=UIParent:GetCenter()
        local xpLeft,xpRight=px+x-w/2,px+x+w/2
        local xpBottom,xpTop=py+y-h/2,py+y+h/2
        if xpLeft<right and xpRight>left and xpBottom>=bottom-10 and xpBottom<=deckTop+20 then
            deckTop=math.max(deckTop,xpTop)
        end
    end
    -- Only rows adjoining the dock join the plate. Independently moved side
    -- bars keep their own footprint and never stretch the console across HUD space.
    local adjoining={}
    for _,row in ipairs(self.actionBarConsoleRows) do
        local rowLeft,rowBottom,rowRight,rowTop=getBounds(self,row,uiScale)
        if rowLeft and rowLeft<right and rowRight>left and rowBottom>=bottom and rowTop<=top+134 then
            adjoining[#adjoining+1]={rowLeft,rowBottom,rowRight,rowTop}
        end
    end
    for _=1,2 do
        for _,bounds in ipairs(adjoining) do
            local rowLeft,rowBottom,rowRight,rowTop=unpack(bounds)
            if rowBottom<=deckTop+14 then
                deckTop=math.max(deckTop,rowTop)
                if rowTop>top+12 then
                    upperLeft=math.min(upperLeft or rowLeft,rowLeft)
                    upperRight=math.max(upperRight or rowRight,rowRight)
                end
            end
        end
    end
    local x0,x1=math.max(1,left-12),math.min(screenWidth-1,right+12)
    local y0=math.max(1,bottom-6)
    if x1-x0<48 then panel:Hide();return end
    local maxInset=math.min(70,(x1-x0)*.16)
    local insetLeft=upperLeft and math.max(0,math.min(maxInset,upperLeft-7-x0)) or 0
    local insetRight=upperRight and math.max(0,math.min(maxInset,x1-upperRight-7)) or 0
    contourShoulder(panel.leftShoulder,insetLeft,false)
    contourShoulder(panel.rightShoulder,insetRight,true)
    place(panel,x0,y0,x1-x0,deckTop-y0+7,alpha or 1)
end

function P:PositionActionBarArtwork()
    local caps=self.actionBarEndcapFrames
    if not caps then return end
    local inCombat=InCombatLockdown()
    local main=MainActionBar or MainMenuBar
    local record=self.customActionBars and self.customActionBars[1]
    if not (self.db.enabled and self.db.actionBarArtwork and main)
        or main.hideBarArt==true or self:Call(main.IsVisible,main)==false
        or (record and record.active and (record.rule=="hide" or not record.host:IsVisible()))
        or self:Call(InputUtil and InputUtil.IsGamepadUIEnabled)==true
        or self:Call(UnitHasVehicleUI,"player")==true
        or self:Call(C_ActionBar and C_ActionBar.HasOverrideActionBar or HasOverrideActionBar)==true
        or self:Call(C_PetBattles and C_PetBattles.IsInBattle)==true then
        if self.actionBarConsole then self.actionBarConsole:Hide() end
        hideEndcap(caps[1],inCombat);hideEndcap(caps[2],inCombat);return
    end
    local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent)
    local screenWidth,screenHeight=self:Call(UIParent.GetWidth,UIParent),self:Call(UIParent.GetHeight,UIParent)
    if not self:Number(uiScale) or uiScale<=0 or not self:Number(screenWidth) or not self:Number(screenHeight) then return end
    local left,bottom,right,top,alpha=getBounds(self,self.actionBarMainButtons or {},uiScale)
    -- A single occupied slot can be all that is currently drawn. The full
    -- native/custom layout is still the reference for the ornaments.
    if not left or right-left<120 then
        local x,y,w,h=self:CustomActionBarGeometry(1)
        if x then
            local px,py=UIParent:GetCenter()
            left,bottom,right,top=px+x-w/2,py+y-h/2,px+x+w/2,py+y+h/2
        end
    end
    if not left then
        if self.actionBarConsole then self.actionBarConsole:Hide() end
        hideEndcap(caps[1],inCombat);hideEndcap(caps[2],inCombat);return
    end
    local height=math.min(80,top-bottom+28)
    local shoulder=math.min(20,(top-bottom)*.45)
    for _,buttons in ipairs(self.actionBarUtilityButtons) do
        local x,y,edge,high=getBounds(self,buttons,uiScale)
        if x and high>bottom and y<top and x<=right+26 and edge>=left-26 then
            left,right=math.min(left,x),math.max(right,edge)
        end
    end

    positionConsole(self,uiScale,left,bottom,right,top,alpha,screenWidth)
    local stock=main.EndCaps
    for index,cap in ipairs(caps) do
        local key=index==1 and "LeftEndCap" or "RightEndCap"
        local native=(stock and stock[key]) or (MainMenuBarArtFrame and MainMenuBarArtFrame[key])
        local art=native and (native.Texture or (native.SetTexture and native))
        if cap.nativeArt and cap.nativeArt~=art then hideEndcap(cap,inCombat) end
        if endcapHidden(self,native) then
            hideEndcap(cap,inCombat)
        else
            local room=index==1 and left or screenWidth-right
            local compact=room+shoulder<48
            local capHeight=compact and math.min(58,height) or height
            local width=compact and 52 or math.min(96,height*1.18,room+shoulder)
            local iconSize=math.floor(math.min(capHeight*.84,width*.72))
            if cap.iconSize~=iconSize then cap.icon:SetSize(iconSize,iconSize);cap.iconSize=iconSize end
            local x=index==1 and left-width+shoulder or right-shoulder
            local y=compact and top-6 or bottom-3
            if not inCombat and art and not cap.nativeArt then
                local original=self:Call(art.GetAlpha,art)
                if self:Number(original) then cap.nativeArt,cap.nativeAlpha=art,original end
            end
            if not inCombat and cap.nativeArt and self:Call(cap.nativeArt.GetAlpha,cap.nativeArt)~=0 then
                cap.nativeArt:SetAlpha(0)
            end
            place(cap,math.max(2,math.min(screenWidth-width-2,x)),math.max(0,math.min(screenHeight-capHeight,y)),
                width,capHeight,alpha or 1)
        end
    end
end

function P:RefreshAuraBarAccent()
    if not self.auraBarRimsByIndex then return end
    local active=self:Call(GetShapeshiftForm)
    for index,rim in pairs(self.auraBarRimsByIndex) do
        local selected=index==active
        if rim.selected~=selected then
            rim.selected=selected
            fadeButton(self,rim)
        end
    end
end

function P:RefreshActionBarArtwork()
    if InCombatLockdown() then self.actionBarArtworkPending=true;return end
    self.actionBarArtworkPending=nil
    self.actionBarRims=self.actionBarRims or {}
    self.actionBarFades={}
    for _,rim in pairs(self.actionBarRims) do
        rim.enabled,rim.hover,rim.selected=false,false,false
        rim:Hide();rim.light:SetAlpha(0)
    end
    for region,alpha in pairs(hiddenArt) do region:SetAlpha(alpha);hiddenArt[region]=nil end
    self.auraBarRimsByIndex=nil
    for _,cap in ipairs(self.actionBarEndcapFrames or {}) do hideEndcap(cap) end
    self:RefreshCustomActionBars()
    self:RefreshActionBarPaging()
    self:RefreshExperienceBarArtwork()

    local enabled=self.db.enabled and self.db.actionBarArtwork
    if enabled then
        local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent)
        self.actionBarMainButtons={}
        self.actionBarConsoleRows={}
        self.auraBarRimsByIndex={}
        local function row(bar,prefix,count,aura,collect)
            if bar then
                hideRow(self,bar)
            end
            for index=1,count do
                local button=(bar and bar.actionButtons and bar.actionButtons[index]) or _G[prefix..index]
                if button then
                    local rim=paintButton(self,button,false)
                    updateSlot(self,button,rim,true,uiScale)
                    if collect then collect[#collect+1]=button end
                    if aura then self.auraBarRimsByIndex[index]=rim end
                end
            end
        end
        for _,spec in ipairs(self.customActionBarDefinitions) do
            local main=spec.name=="MainActionBar"
            local aura=spec.name=="StanceBar"
            local collected=main and self.actionBarMainButtons or (not aura and {})
            row(_G[spec.name] or (main and MainMenuBar) or (aura and ShapeshiftBarFrame),
                spec.prefix or spec.name.."Button",aura and 20 or 12,aura,collected)
            if collected and not main then self.actionBarConsoleRows[#self.actionBarConsoleRows+1]=collected end
        end
        row(PetActionBar,"PetActionButton",10)
        row(PossessActionBar,"PossessButton",2)
        local function utility(bar,names)
            if bar then
                hideRow(self,bar)
            end
            local buttons={}
            for _,name in ipairs(names) do
                local button=_G[name]
                if button then
                    buttons[#buttons+1]=button
                    updateSlot(self,button,paintButton(self,button,true),true,uiScale)
                end
            end
            return buttons
        end
        self.actionBarUtilityButtons={utility(MicroMenu,microButtons),utility(BagsBar,bagButtons)}
        if MainMenuBarArtFrame then
            hideRow(self,MainMenuBarArtFrame)
        end
        if not self.actionBarEndcapFrames then self.actionBarEndcapFrames={newEndcap(false),newEndcap(true)} end
        if self.db.actionBarBackplate and not self.actionBarConsole then self.actionBarConsole=newConsolePlate() end
        self:RefreshAuraBarAccent()
    end
    if not enabled and self.actionBarConsole then self.actionBarConsole:Hide() end
    if enabled and not self.actionBarLayoutDriver then
        local driver=CreateFrame("Frame",nil,UIParent)
        local elapsed,hoverElapsed=0,0
        driver:SetScript("OnUpdate",function(_,dt)
            local animated=self.db.effects and self.db.stateAnimations and not self.db.reducedMotion
            hoverElapsed=hoverElapsed+dt
            if hoverElapsed>=.05 then
                hoverElapsed=0
                for button,rim in pairs(self.actionBarRims) do
                    local hover=rim.enabled and rim:IsShown() and self:Call(button.IsMouseOver,button)==true
                    if hover~=rim.hover then rim.hover=hover;fadeButton(self,rim) end
                end
            end
            for rim,fade in pairs(self.actionBarFades) do
                fade.elapsed=fade.elapsed+dt
                local amount=animated and math.min(1,fade.elapsed/fade.duration) or 1
                rim.light:SetAlpha(fade.from+(fade.to-fade.from)*amount)
                if amount==1 then self.actionBarFades[rim]=nil end
            end
            elapsed=elapsed+dt
            if elapsed>=.2 then
                elapsed=0
                local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent)
                for button,rim in pairs(self.actionBarRims) do
                    if rim.enabled then updateSlot(self,button,rim,false,uiScale) end
                end
                self:PositionActionBarArtwork()
                self:UpdateExperienceBarArt()
            end
        end)
        self.actionBarLayoutDriver=driver
    end
    if self.actionBarLayoutDriver then self.actionBarLayoutDriver:SetShown(not not enabled) end
    if enabled then self:PositionActionBarArtwork() end
    self:RefreshActionBarUnlock()
end
