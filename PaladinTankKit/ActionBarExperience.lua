local _, P = ...
local media="Interface\\AddOns\\PaladinTankKit\\Media\\"
local XP_BUBBLES=20
local CAP_TEXCOORD=.125

local function makeBand(view,asset,layer,sublevel)
    local band={pieces={}}
    for index=1,3 do
        local piece=view:CreateTexture(nil,layer,nil,sublevel)
        piece:SetTexture(media..asset)
        piece:Hide()
        band.pieces[index]=piece
    end
    return band
end

local function drawBand(style,band,first,last)
    local width,height=style.width,style.height
    if band.first==first and band.last==last and band.width==width and band.height==height then return end
    band.first,band.last,band.width,band.height=first,last,width,height
    local cap=math.min(height/2,width/2)
    local edges={0,cap,width-cap,width}
    local tex={0,CAP_TEXCOORD,1-CAP_TEXCOORD,1}
    for index,piece in ipairs(band.pieces) do
        local left,right=edges[index],edges[index+1]
        local start,finish=math.max(left,first),math.min(right,last)
        if finish>start then
            local scale=(tex[index+1]-tex[index])/(right-left)
            piece:SetTexCoord(tex[index]+(start-left)*scale,tex[index]+(finish-left)*scale,0,1)
            piece:ClearAllPoints()
            piece:SetPoint("TOPLEFT",style.view,"TOPLEFT",start,0)
            piece:SetPoint("BOTTOMLEFT",style.view,"BOTTOMLEFT",start,0)
            piece:SetWidth(finish-start)
            piece:Show()
        else piece:Hide() end
    end
end

local function nativeBarPosition(self,style)
    local bar=style.xp.StatusBar
    local x,y,ratio=self:LayoutFrameCenter(bar)
    if not x then return end
    local width,height=self:Call(bar.GetWidth,bar),self:Call(bar.GetHeight,bar)
    if self:Number(width) and self:Number(height) and width>0 and height>0 then return x,y,width*ratio,height*ratio end
end

local function position(self,style,x,y)
    local defaultX,defaultY,width,height=nativeBarPosition(self,style)
    if not width then return end
    local canvasX,canvasY=UIParent:GetWidth(),UIParent:GetHeight()
    local maxX,maxY=math.max(0,(canvasX-width)/2-5),math.max(0,(canvasY-height)/2-5)
    if not self:Number(x) or not self:Number(y) then
        local saved=self.db.experienceBarPosition
        if type(saved)=="table" and self:Number(saved.x) and self:Number(saved.y) then x,y=saved.x,saved.y end
    end
    -- A default (unmoved) bar follows WoW even when WoW docks it flush to an edge.
    if self:Number(x) and self:Number(y) then
        x,y=math.max(-maxX,math.min(maxX,x)),math.max(-maxY,math.min(maxY,y))
    else x,y=defaultX,defaultY end
    if x~=style.x or y~=style.y or width~=style.width or height~=style.height then
        style.x,style.y,style.width,style.height=x,y,width,height
        local view=style.view
        view:ClearAllPoints()
        view:SetPoint("CENTER",UIParent,"CENTER",x,y)
        view:SetSize(width,height)
    end
    if style.bubbleWidth~=width then
        style.bubbleWidth=width
        for index,tick in ipairs(style.bubbles) do
            local offset=width*index/XP_BUBBLES
            tick:ClearAllPoints()
            tick:SetPoint("TOPLEFT",style.view,"TOPLEFT",offset,0)
            tick:SetPoint("BOTTOMLEFT",style.view,"BOTTOMLEFT",offset,0)
        end
    end
    drawBand(style,style.track,0,width)
    drawBand(style,style.bezel,0,width)
    return x,y,width,height
end

local function updateXPProgress(self,style)
    if not style.width then return end
    local current,maximum
    if type(style.xp.GetLevelData)=="function" then
        local ok,xp,cap=pcall(style.xp.GetLevelData,style.xp)
        if ok and self:Number(xp) and self:Number(cap) then current,maximum=xp,cap end
    end
    if current==nil then
        current=self:Call(UnitXP,"player")
        maximum=self:Call(UnitXPMax,"player")
    end
    if not self:Number(current) or not self:Number(maximum) or maximum<=0 then
        drawBand(style,style.earned,0,0)
        drawBand(style,style.rested,0,0)
        style.label:SetText("");style.bank=nil;return
    end
    current=math.max(0,math.min(maximum,current))
    local start=style.width*current/maximum
    drawBand(style,style.earned,0,start)
    style.label:SetFormattedText("XP %d / %d  (%.1f%%)",current,maximum,100*current/maximum)
    local bank=self:Call(GetXPExhaustion)
    style.bank=(self:Number(bank) and bank>0) and bank or nil
    local length=style.bank and style.width*math.min(bank,maximum-current)/maximum or 0
    drawBand(style,style.rested,start,math.min(style.width,start+length))
end

local function hideTooltip(style)
    style.label:Hide()
    if GameTooltip and GameTooltip:IsOwned(style.view) then GameTooltip:Hide() end
end

local function releaseNative(style)
    if style.nativeAlpha~=nil then
        style.xp:SetAlpha(style.nativeAlpha)
        style.nativeAlpha=nil
    end
    if style.nativeMouse~=nil then
        style.xp:EnableMouse(style.nativeMouse)
        style.nativeMouse=nil
    end
    for region,alpha in pairs(style.trim) do region:SetAlpha(alpha);style.trim[region]=nil end
end

local function hideNative(self,style)
    local xp,container=style.xp,style.container
    local alpha=self:Call(xp.GetAlpha,xp)
    if self:Number(alpha) then
        if style.nativeAlpha==nil then style.nativeAlpha=alpha end
        if alpha~=0 then xp:SetAlpha(0) end
    end
    if style.nativeMouse==nil and type(xp.IsMouseEnabled)=="function" then
        style.nativeMouse=xp:IsMouseEnabled()
        xp:EnableMouse(false)
    end
    local function trim(region)
        if not region then return end
        local current=self:Call(region.GetAlpha,region)
        if not self:Number(current) then return end
        if style.trim[region]==nil then style.trim[region]=current end
        if current~=0 then region:SetAlpha(0) end
    end
    trim(container.BarFrameTexture)
    if container.HorizontalDividersPool then
        for divider in container.HorizontalDividersPool:EnumerateActive() do trim(divider) end
    end
end

local function updateSelected(self,style)
    local xp,container=style.xp,style.container
    local selected=self.db.enabled and self.db.actionBarArtwork and container:GetShownBar()==xp and xp:IsVisible()
    local inCombat=InCombatLockdown()
    if selected then
        local x,y=style.dragX,style.dragY
        if (not inCombat or style.nativeAlpha~=nil) and position(self,style,x,y) then
            if not inCombat then hideNative(self,style) end
            updateXPProgress(self,style)
            style.view:Show()
            return
        end
    end
    if not inCombat then releaseNative(style) end
    hideTooltip(style)
    style.view:Hide()
end

function P:UpdateExperienceBarArt()
    for _,style in pairs(self.experienceBarStyles or {}) do
        local wasVisible=style.view:IsVisible()
        updateSelected(self,style)
        if wasVisible~=style.view:IsVisible() then self:RefreshActionBarUnlock() end
    end
end

function P:ExperienceBarGeometry()
    for _,style in pairs(self.experienceBarStyles or {}) do
        if style.view:IsVisible() then return style.x,style.y,style.width,style.height,{},style end
    end
end

function P:PlaceExperienceBar(x,y,save)
    local _,_,_,_,_,style=self:ExperienceBarGeometry()
    if InCombatLockdown() or not style then return end
    x,y=position(self,style,x,y)
    if not x then return end
    if save then
        self.db.experienceBarPosition={x=x,y=y}
        style.dragX,style.dragY=nil,nil
    else
        style.dragX,style.dragY=x,y
    end
    updateXPProgress(self,style)
    return x,y
end

function P:ResetExperienceBarPosition()
    if InCombatLockdown() then self:Print("Reset action bars outside combat.");return end
    self.db.experienceBarPosition=nil
    self:RefreshExperienceBarArtwork()
    self:RefreshActionBarUnlock()
end

local function createSkin(self,container,xp)
    -- Parent independently so the original XP frame can remain in Blizzard's
    -- layout while its fill, frame and mouse hotspot disappear.
    local view=CreateFrame("Frame",nil,UIParent)
    view:SetFrameStrata("MEDIUM")
    view:SetFrameLevel(xp.StatusBar:GetFrameLevel()+1)
    view:EnableMouse(true)
    view:Hide()
    local style={view=view,container=container,xp=xp,trim={},bubbles={}}
    style.track=makeBand(view,"ExperienceTrack","BACKGROUND",0)
    style.earned=makeBand(view,"ExperienceFill","ARTWORK",-2)
    style.rested=makeBand(view,"RestedExperienceFill","ARTWORK",-3)
    style.bezel=makeBand(view,"ExperienceBezel","OVERLAY",-1)
    style.label=view:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    style.label:SetPoint("CENTER",view,"CENTER",0,0)
    style.label:SetShadowOffset(1,-1)
    style.label:Hide()
    for index=1,XP_BUBBLES-1 do
        local tick=view:CreateTexture(nil,"OVERLAY",nil,-2)
        tick:SetTexture(media.."ExperienceDivider")
        tick:SetWidth(1)
        style.bubbles[index]=tick
    end
    view:SetScript("OnEnter",function()
        if not self.actionBarsUnlocked then
            style.label:Show()
            if GameTooltip and style.bank then
                GameTooltip:SetOwner(view,"ANCHOR_TOP")
                GameTooltip:SetText(string.format("Rested XP reserve: %d",style.bank))
                GameTooltip:Show()
            end
        end
    end)
    view:SetScript("OnLeave",function() hideTooltip(style) end)
    view:SetScript("OnHide",function() hideTooltip(style) end)
    for _,method in ipairs({"Update","UpdateStatusBarTextures","UpdateTick"}) do
        if type(xp[method])=="function" then
            hooksecurefunc(xp,method,function() if view:IsShown() then updateXPProgress(self,style) end end)
        end
    end
    for _,method in ipairs({"ApplyPendingBarToShow","UpdateDividers"}) do
        if type(container[method])=="function" then
            hooksecurefunc(container,method,function()
                -- Its divider pool may have reused a hidden divider for a
                -- track other than XP before this callback runs.
                if not InCombatLockdown() then
                    for region,alpha in pairs(style.trim) do region:SetAlpha(alpha);style.trim[region]=nil end
                end
                self:UpdateExperienceBarArt()
            end)
        end
    end
    return style
end

function P:RefreshExperienceBarArtwork()
    local manager,info=StatusTrackingBarManager,StatusTrackingBarInfo
    local containers=manager and manager.barContainers
    local indices=info and info.BarsEnum
    if not containers or not indices then return end
    self.experienceBarStyles=self.experienceBarStyles or {}
    for _,container in ipairs(containers) do
        local xp=container.bars and container.bars[indices.Experience]
        if xp and xp.StatusBar and type(container.GetShownBar)=="function" then
            local style=self.experienceBarStyles[xp]
            if not style and self.db.enabled and self.db.actionBarArtwork then
                style=createSkin(self,container,xp)
                self.experienceBarStyles[xp]=style
            end
            if style then style.dragX,style.dragY=nil,nil end
        end
    end
    self:UpdateExperienceBarArt()
    if next(self.experienceBarStyles) and not self.experienceBarEvents then
        local events=CreateFrame("Frame")
        self.experienceBarEvents=events
        for _,name in ipairs({"PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","UPDATE_EXHAUSTION","PLAYER_ENTERING_WORLD"}) do
            events:RegisterEvent(name)
        end
        events:SetScript("OnEvent",function(_,event,unit)
            if event=="PLAYER_XP_UPDATE" and unit and unit~="player" then return end
            self:UpdateExperienceBarArt()
        end)
    end
end
