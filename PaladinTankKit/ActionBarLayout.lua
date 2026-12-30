local _, P = ...

local bars={
    {name="MainActionBar",prefix="ActionButton",title="Bar 1",y=108},
    {name="MultiBarBottomLeft",title="Bar 2",y=154},
    {name="MultiBarBottomRight",title="Bar 3",y=200},
    {name="MultiBarRight",title="Bar 4",edge="RIGHT",columns=2},
    {name="MultiBarLeft",title="Bar 5",edge="LEFT",columns=2},
    {name="MultiBar5",title="Bar 6",y=246},
    {name="MultiBar6",title="Bar 7",y=292},
    {name="MultiBar7",title="Bar 8",y=338},
    {name="StanceBar",prefix="StanceButton",title="Paladin auras",y=52,size=31},
}
P.customActionBarDefinitions=bars
P.actionBarExperienceIndex=#bars+1
local visibilityRules={
    always="[petbattle] hide; show",
    combat="[petbattle] hide; [combat] show; hide",
    peaceful="[petbattle][combat] hide; show",
}
local limits={count={1,12},columns={1,12},size={20,64},spacing={0,20},opacity={20,100}}

local function nativeBar(index)
    local spec=bars[index]
    return _G[spec.name] or (index==1 and MainMenuBar) or (index==9 and ShapeshiftBarFrame)
end

function P:ActionBarVisibilitySetting(index)
    if index>1 and index<9 then return "PROXY_SHOW_ACTIONBAR_"..index end
end

local function nativeButton(stock,spec,index)
    return stock.actionButtons and stock.actionButtons[index] or _G[(spec.prefix or spec.name.."Button")..index]
end

local function nativeCount(self,index,stock)
    local count=index==9 and self:Call(GetNumShapeshiftForms) or stock and stock.numButtonsShowable
    return self:Number(count) and math.max(0,math.min(12,count)) or 12
end

function P:CustomActionBarOptions(index)
    local spec=bars[index]
    if type(self.db.customActionBarLayouts)~="table" then self.db.customActionBarLayouts={} end
    local layouts=self.db.customActionBarLayouts
    if type(layouts[spec.name])~="table" then layouts[spec.name]={} end
    return layouts[spec.name]
end

function P:CustomActionBarValue(index,key)
    local cfg=self:CustomActionBarOptions(index)
    local spec=bars[index]
    if key=="shown" then
        if cfg.shown==false then return false end
        local setting=self:ActionBarVisibilitySetting(index)
        if setting then
            local visible=self:Call(Settings and Settings.GetValue,setting)
            if type(visible)=="boolean" then return visible end
            local stock=nativeBar(index)
            if cfg.shown==nil and stock then return stock:IsShown() end
        end
        return true
    end
    if key=="visibility" then return visibilityRules[cfg.visibility] and cfg.visibility or "always" end
    local range=limits[key]
    if range then
        local value=cfg[key]
        if not self:Number(value) then
            local stock=nativeBar(index)
            local count=nativeCount(self,index,stock)
            local rows=stock and stock.numRows
            local columns=spec.columns or count
            if self:Number(rows) and rows>0 then
                columns=stock.isHorizontal==false and rows or math.ceil(count/rows)
            end
            local button=stock and nativeButton(stock,spec,1)
            local width=button and self:Call(button.GetWidth,button)
            local scale=stock and self:Call(stock.GetEffectiveScale,stock)
            local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent)
            local size=self:Number(width) and self:Number(scale) and self:Number(uiScale) and uiScale>0
                and width*scale/uiScale or spec.size or 39
            local spacing=stock and stock.buttonPadding
            value=({count=count,columns=columns,size=size,spacing=spacing or 3,opacity=100})[key]
        end
        return math.floor(math.max(range[1],math.min(range[2],value))+.5)
    end
    return cfg[key]~=false
end

local function points(frame)
    local saved={}
    local count=frame.GetNumPoints and frame:GetNumPoints() or (frame:GetPoint() and 1 or 0)
    for index=1,count do
        local point,relative,target,x,y=frame:GetPoint(index)
        saved[index]={point,relative,target,x,y}
    end
    return saved
end

local function remember(frame)
    return {parent=frame:GetParent(),points=points(frame),scale=frame:GetScale()}
end

local function restore(frame,saved)
    if frame:GetParent()~=saved.parent then frame:SetParent(saved.parent) end
    frame:SetScale(saved.scale)
    frame:ClearAllPoints()
    for _,point in ipairs(saved.points) do frame:SetPoint(unpack(point,1,5)) end
end

local function attach(record,index,button)
    local entry=record.buttons[index]
    if not entry then
        local cell=CreateFrame("Frame",nil,record.host)
        local socket=cell:CreateTexture(nil,"BACKGROUND")
        socket:SetAllPoints()
        socket:SetTexture("Interface\\AddOns\\PaladinTankKit\\Media\\ActionButtonSocket")
        entry={cell=cell,socket=socket}
        record.buttons[index]=entry
    end
    if entry.button~=button then
        if entry.button and entry.original then restore(entry.button,entry.original) end
        entry.button,entry.original=button,nil
    end
    if not entry.original then
        entry.original=remember(button)
        -- Keep the native bar in the secure parent chain. Its buttons retain
        -- action/page attributes, event registration, drag handlers and names.
        button:SetParent(entry.cell)
        button:ClearAllPoints()
        button:SetPoint("CENTER",entry.cell,"CENTER")
    end
    return entry
end

local function release(record)
    if not record.active then return end
    record.active=false
    if record.rule then UnregisterStateDriver(record.host,"visibility");record.rule=nil end
    for _,entry in pairs(record.buttons) do
        local button=entry.button
        if entry.original then
            restore(button,entry.original)
            entry.original=nil
        end
    end
    record.host:Hide()
end

local function movementLimits(width,height)
    return math.max(0,(UIParent:GetWidth()-width)/2-5),math.max(0,(UIParent:GetHeight()-height)/2-5)
end

local function stockGeometry(self,index,record)
    local stock,spec=record.stock,bars[index]
    local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent)
    local px,py=UIParent:GetCenter()
    local left,right,top,bottom
    local slots={}
    record.stockRects=record.stockRects or {}
    local count=nativeCount(self,index,stock)
    for slot=1,count do
        local button=nativeButton(stock,spec,slot)
        local entry=record.buttons[slot]
        local adopted=entry and entry.button==button and entry.original
        local frame=button
        if adopted then
            local parent=entry.original.parent
            -- A stock slot wrapper can still follow Edit Mode. A directly
            -- parented button keeps the rect captured before adoption.
            frame=parent~=stock and parent==button.container and parent or nil
        end
        local rect=adopted and record.stockRects[slot]
        if frame and frame.GetRect and self:Number(px) and self:Number(py) and self:Number(uiScale) and uiScale>0 then
            local ok,x,y,w,h=pcall(frame.GetRect,frame)
            local scale=self:Call(frame.GetEffectiveScale,frame)
            if ok and self:Number(x) and self:Number(y) and self:Number(w) and self:Number(h)
                and self:Number(scale) and w>0 and h>0 then
                local ratio=scale/uiScale
                rect={x=x*ratio,y=y*ratio,w=w*ratio,h=h*ratio,button=button}
                record.stockRects[slot]=rect
            end
        end
        if rect and rect.button==button then
            local x,y,w,h=rect.x-px,rect.y-py,rect.w,rect.h
            slots[slot]={x=x,y=y+h,w=w,h=h,button=button}
            left,right=math.min(left or x,x),math.max(right or x+w,x+w)
            top,bottom=math.max(top or y+h,y+h),math.min(bottom or y,y)
        end
    end
    if left then
        for _,slot in pairs(slots) do slot.x,slot.y=slot.x-left,slot.y-top end
        return (left+right)/2,(top+bottom)/2,right-left,top-bottom,slots
    end
    -- Hidden Blizzard bars can have no resolved button anchors yet. Give
    -- those bars an unlock preview without moving or showing their buttons.
    local size=self:CustomActionBarValue(index,"size")
    local gap=self:CustomActionBarValue(index,"spacing")
    local columns=math.min(math.max(count,1),self:CustomActionBarValue(index,"columns"))
    local pitch=size+gap
    local width,height=columns*pitch-gap,math.max(1,math.ceil(count/columns))*pitch-gap
    local screenWidth,screenHeight=UIParent:GetWidth(),UIParent:GetHeight()
    for slot=1,count do
        slots[slot]={x=((slot-1)%columns)*pitch,y=-math.floor((slot-1)/columns)*pitch,
            w=size,h=size,button=nativeButton(stock,spec,slot)}
    end
    local x,y=self:LayoutFrameCenter(stock)
    if not x or not stock:IsVisible() then
        x=spec.edge and (screenWidth/2-width/2-20)*(spec.edge=="RIGHT" and 1 or -1) or 0
        y=spec.edge and -100 or spec.y-screenHeight/2+height/2
    end
    return x,y,width,height,slots
end

function P:CustomActionBarGeometry(index)
    if index==self.actionBarExperienceIndex then return self:ExperienceBarGeometry() end
    local record=self.customActionBars and self.customActionBars[index]
    if not record or not record.available then return end
    if not record.active then return stockGeometry(self,index,record) end
    local x,y,ratio=self:LayoutFrameCenter(record.host)
    if not x then return end
    local slots={}
    for index,entry in pairs(record.buttons) do
        local cell=entry.cell
        if cell:IsShown() then
            local _,_,_,dx,dy=cell:GetPoint()
            slots[index]={x=dx*ratio,y=dy*ratio,w=cell:GetWidth()*ratio,h=cell:GetHeight()*ratio,button=entry.button}
        end
    end
    return x,y,record.host:GetWidth()*ratio,record.host:GetHeight()*ratio,slots
end

local function position(self,record,index,width,height,stockX,stockY)
    local host=record.host
    local cfg=self:CustomActionBarOptions(index)
    local screenWidth,screenHeight=UIParent:GetWidth(),UIParent:GetHeight()
    host:ClearAllPoints()
    if self:Number(screenWidth) and self:Number(screenHeight) then
        local halfX,halfY=movementLimits(width,height)
        local x=math.max(-halfX,math.min(halfX,self:Number(cfg.x) and cfg.x or stockX))
        local y=math.max(-halfY,math.min(halfY,self:Number(cfg.y) and cfg.y or stockY))
        host:SetPoint("CENTER",UIParent,"CENTER",x,y)
    end
end

local function hasLayoutOverrides(self,index,cfg)
    if cfg.x~=nil or cfg.y~=nil or cfg.count~=nil or cfg.columns~=nil or cfg.size~=nil or cfg.spacing~=nil
        or (visibilityRules[cfg.visibility] and cfg.visibility~="always")
        or (self:Number(cfg.opacity) and cfg.opacity~=100) then return true end
    -- Older settings saved explicit "shown" values for otherwise unchanged bars.
    -- Leave those buttons in Blizzard's containers, including the protected Aura Bar.
    if cfg.shown~=false then return false end
    local setting=self:ActionBarVisibilitySetting(index)
    return not setting or self:Call(Settings and Settings.GetValue,setting)~=false
end

function P:RefreshCustomActionBars()
    if InCombatLockdown() then self.actionBarArtworkPending=true;return end
    self.customActionBars=self.customActionBars or {}
    for index,spec in ipairs(bars) do
        local stock=nativeBar(index)
        local record=self.customActionBars[index]
        local first=stock and nativeButton(stock,spec,1)
        local enabled=self.db.enabled and self.db.actionBarArtwork
        -- The stock button container has no paging attributes. Keep the
        -- original bar in the secure parent chain when moving the button.
        if record and record.stock~=stock then release(record);record=nil;self.customActionBars[index]=nil end
        local available=enabled and stock and first and type(stock.GetEffectiveScale)=="function"
        if available and not record then
            record={stock=stock,buttons={}}
            self.customActionBars[index]=record
        end
        if record then record.available=not not available end
        if not available or not hasLayoutOverrides(self,index,self:CustomActionBarOptions(index)) then
            if record then release(record) end
        else
            if not record.host then
                record.host=CreateFrame("Frame",nil,stock,"SecureHandlerStateTemplate")
                record.host.ignoreInLayout=true
            end
            local host=record.host
            local stockX,stockY,stockWidth,stockHeight,stockSlots=stockGeometry(self,index,record)
            local stockScale=self:Call(stock.GetEffectiveScale,stock) or 1
            local uiScale=self:Call(UIParent.GetEffectiveScale,UIParent) or 1
            host:SetScale(uiScale/stockScale)
            host:SetAlpha(self:CustomActionBarValue(index,"opacity")/100)
            local count=self:CustomActionBarValue(index,"count")
            if index==9 then
                count=math.min(count,self:Call(GetNumShapeshiftForms) or count)
            end
            local size=self:CustomActionBarValue(index,"size")
            local spacing=self:CustomActionBarValue(index,"spacing")
            local columns=math.min(math.max(1,count),self:CustomActionBarValue(index,"columns"))
            local pitch=size+spacing
            local width=columns*pitch-spacing
            local height=math.max(1,math.ceil(count/columns))*pitch-spacing
            local cfg=self:CustomActionBarOptions(index)
            local keepGrid=not (cfg.count or cfg.columns or cfg.size or cfg.spacing)
            if keepGrid then width,height=stockWidth,stockHeight end
            host:SetSize(width,height)
            position(self,record,index,width,height,stockX,stockY)
            for slot=1,12 do
                local button=nativeButton(stock,spec,slot)
                if button then
                    local entry=attach(record,slot,button)
                    local cell=entry.cell
                    local original=keepGrid and stockSlots[slot]
                    local cellWidth,cellHeight=size,size
                    local x,y=((slot-1)%columns)*pitch,-math.floor((slot-1)/columns)*pitch
                    if original then cellWidth,cellHeight,x,y=original.w,original.h,original.x,original.y end
                    cell:SetSize(cellWidth,cellHeight)
                    cell:ClearAllPoints()
                    cell:SetPoint("TOPLEFT",host,"TOPLEFT",x,y)
                    cell:SetShown(slot<=count and (not keepGrid or original~=nil))
                    entry.socket:SetShown(self.db.actionBarEmptySlots and not button:IsShown())
                    local widthAtUnitScale=button:GetWidth()
                    if widthAtUnitScale>0 then button:SetScale(cellWidth/widthAtUnitScale) end
                end
            end
            record.active=true
            local rule=(count>0 and self:CustomActionBarValue(index,"shown"))
                and visibilityRules[self:CustomActionBarValue(index,"visibility")] or "hide"
            if rule~=record.rule then
                if record.rule then UnregisterStateDriver(host,"visibility") end
                RegisterStateDriver(host,"visibility",rule)
                record.rule=rule
            end
        end
    end
end

function P:SetCustomActionBarValue(index,key,value)
    if InCombatLockdown() then self:Print("Change action bar layouts outside combat.");return end
    local cfg=self:CustomActionBarOptions(index)
    local range=limits[key]
    if range then value=math.max(range[1],math.min(range[2],value)) end
    cfg[key]=value
    local setting=key=="shown" and value and self:ActionBarVisibilitySetting(index)
    if setting and self:Call(Settings and Settings.GetValue,setting)==false then
        if type(Settings.SetValue)=="function" then Settings.SetValue(setting,true) end
    end
    self:RefreshActionBarArtwork()
    self:SyncSettings()
end

function P:ResetCustomActionBar(index)
    if InCombatLockdown() then self:Print("Reset action bars outside combat.");return end
    self:CustomActionBarOptions(index)
    self.db.customActionBarLayouts[bars[index].name]=nil
    self:RefreshActionBarArtwork()
    self:SyncSettings()
end

function P:PlaceUnlockedActionBar(index,x,y,save,edgeX,edgeY)
    if InCombatLockdown() then return end
    local isXP=index==self.actionBarExperienceIndex
    local record=self.customActionBars and self.customActionBars[index]
    if (not isXP and (not record or not record.available)) or not self:Number(x) or not self:Number(y) then return end
    local _,_,width,height=self:CustomActionBarGeometry(index)
    if not width then return end
    local halfX,halfY=movementLimits(width,height)
    x,y=self:SnapLayoutPoint(x,y,-halfX,halfX,-halfY,halfY)
    x,y=edgeX or x,edgeY or y
    x=math.max(-halfX,math.min(halfX,x))
    y=math.max(-halfY,math.min(halfY,y))
    if isXP then return self:PlaceExperienceBar(x,y,save) end
    if save then
        local cfg=self:CustomActionBarOptions(index)
        cfg.x,cfg.y=x,y
        if not record.active then self:RefreshActionBarArtwork();return x,y end
    end
    if record.active then
        local host=record.host
        local point,anchor,relative,oldX,oldY=host:GetPoint()
        if point~="CENTER" or anchor~=UIParent or relative~="CENTER" or oldX~=x or oldY~=y then
            host:ClearAllPoints()
            host:SetPoint("CENTER",UIParent,"CENTER",x,y)
            if index==1 then self:PositionActionBarPager() end
            self:PositionActionBarArtwork()
        end
    end
    return x,y
end
