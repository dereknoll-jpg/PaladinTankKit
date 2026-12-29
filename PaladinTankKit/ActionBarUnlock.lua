local _, P = ...
local media="Interface\\AddOns\\PaladinTankKit\\Media\\"
local rulerSpacing=32
local gripWidth,gripHeight=108,23
local magnetDistance,stackGap=12,8

local function center(frame,x,y)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",x,y)
end

local function updateGrid(self,editor)
    editor.snap.label:SetText(self.db.snapToGrid and "Grid: On" or "Grid: Off")
    editor.grid:SetShown(not not self.db.snapToGrid)
    if not self.db.snapToGrid then return end
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if not self:Number(width) or not self:Number(height) or editor.gridWidth==width and editor.gridHeight==height then return end
    editor.gridWidth,editor.gridHeight=width,height
    local used=0
    for axis,limit in ipairs({width,height}) do
        local count=math.floor(limit/(2*rulerSpacing))
        for index=-count,count do
            used=used+1
            local line=editor.lines[used]
            if not line then
                line=editor.grid:CreateTexture(nil,"BACKGROUND")
                editor.lines[used]=line
            end
            local offset=index*rulerSpacing
            line:ClearAllPoints()
            line:SetPoint("CENTER",editor.grid,"CENTER",axis==1 and offset or 0,axis==2 and offset or 0)
            line:SetSize(axis==1 and 1 or width,axis==2 and 1 or height)
            line:SetColorTexture(.74,.64,.49,index==0 and .19 or .075)
            line:Show()
        end
    end
    for index=used+1,#editor.lines do editor.lines[index]:Hide() end
end

function P:ActionBarEdgeSnap(index,x,y,width,height,neighbors)
    if not self.db.actionBarEdgeSnap or not self:Number(x) or not self:Number(y) then return end
    local halfW,halfH=width/2,height/2
    local maxX=math.max(0,(UIParent:GetWidth()-width)/2-5)
    local maxY=math.max(0,(UIParent:GetHeight()-height)/2-5)
    local bestX,bestY=magnetDistance,magnetDistance
    local snapX,snapY,lineX,lineY
    local function considerX(target,line)
        local distance=math.abs(x-target)
        if distance<=bestX and math.abs(target)<=maxX then
            bestX,snapX,lineX=distance,target,line
        end
    end
    local function considerY(target,line)
        local distance=math.abs(y-target)
        if distance<=bestY and math.abs(target)<=maxY then
            bestY,snapY,lineY=distance,target,line
        end
    end
    for other=1,self.actionBarExperienceIndex do
        local neighbor=neighbors[other]
        local bounds=other~=index and neighbor and neighbor.bounds
        if bounds then
            local nx,ny,nw,nh=unpack(bounds)
            local left,right,bottom,top=nx-nw/2,nx+nw/2,ny-nh/2,ny+nh/2
            local horizontalGap=math.abs(x-nx)-halfW-nw/2
            local verticalGap=math.abs(y-ny)-halfH-nh/2
            if verticalGap<=magnetDistance*3 then
                considerX(left+halfW,left)
                considerX(right-halfW,right)
            end
            if horizontalGap<=magnetDistance*3 then
                considerY(top-halfH,top)
                considerY(bottom+halfH,bottom)
            end
            if verticalGap<=magnetDistance then
                considerX(right+stackGap+halfW,right+stackGap/2)
                considerX(left-stackGap-halfW,left-stackGap/2)
            end
            if horizontalGap<=magnetDistance then
                considerY(top+stackGap+halfH,top+stackGap/2)
                considerY(bottom-stackGap-halfH,bottom-stackGap/2)
            end
        end
    end
    return snapX,snapY,lineX,lineY
end

local function placeDrag(self,mover,save)
    local x,y=self:LayoutFrameCenter(mover)
    local editor=self.actionBarUnlock
    local edgeX,edgeY,lineX,lineY=self:ActionBarEdgeSnap(mover.barIndex,x,y,mover:GetWidth(),mover:GetHeight(),editor.movers)
    self:PlaceUnlockedActionBar(mover.barIndex,x,y,save,edgeX,edgeY)
    for index,value in pairs({lineX,lineY}) do
        local guide=editor.guides[index]
        guide:ClearAllPoints()
        guide:SetPoint("CENTER",editor,"CENTER",index==1 and value or 0,index==2 and value or 0)
        guide:SetSize(index==1 and 1 or UIParent:GetWidth(),index==2 and 1 or UIParent:GetHeight())
    end
    editor.guides[1]:SetShown(not save and lineX~=nil)
    editor.guides[2]:SetShown(not save and lineY~=nil)
end

local function startDrag(self,mover)
    if not self.actionBarsUnlocked or self.actionBarDrag or InCombatLockdown() then return end
    self.actionBarDrag={mover=mover,elapsed=0}
    mover:StartMoving()
end

function P:FinishUnlockedActionBarDrag()
    local drag=self.actionBarDrag
    if not drag then return end
    self.actionBarDrag=nil
    local mover=drag.mover
    mover:StopMovingOrSizing()
    self.actionBarUnlock.guides[1]:Hide()
    self.actionBarUnlock.guides[2]:Hide()
    if InCombatLockdown() then self.actionBarArtworkPending=true;return end
    placeDrag(self,mover,true)
    self:RefreshActionBarUnlock()
end

local function createMover(self,editor,index)
    local mover=CreateFrame("Frame",nil,editor,"BackdropTemplate")
    mover.barIndex=index
    self:ApplyPanelSkin(mover,P.skin.shell,P.skin.brass)
    mover:SetClampedToScreen(true)
    mover:SetMovable(true)
    mover:EnableMouse(true)
    mover.grip=self:QuietButton(mover,"",gripWidth,gripHeight,function() end)
    mover.grip:SetFrameLevel(editor.controls:GetFrameLevel()-1)
    for _,handle in ipairs({mover,mover.grip}) do
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart",function() startDrag(self,mover) end)
        handle:SetScript("OnDragStop",function() self:FinishUnlockedActionBarDrag() end)
    end
    mover.preview={}
    editor.movers[index]=mover
    return mover
end

local function updateHiddenSlots(self,mover,slots,hidden)
    for index=1,12 do
        local slot=slots[index]
        local tile=mover.preview[index]
        if hidden and slot then
            if not tile then
                tile=CreateFrame("Frame",nil,mover)
                tile.back=tile:CreateTexture(nil,"BACKGROUND")
                tile.back:SetAllPoints()
                tile.back:SetTexture(media.."ActionButtonSocket")
                tile.icon=tile:CreateTexture(nil,"ARTWORK")
                tile.icon:SetPoint("TOPLEFT",2,-2)
                tile.icon:SetPoint("BOTTOMRIGHT",-2,2)
                mover.preview[index]=tile
            end
            local button=slot.button
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT",mover,"TOPLEFT",slot.x,slot.y)
            tile:SetSize(slot.w,slot.h)
            local icon=button and (button.icon or button.Icon)
            local texture=icon and self:Call(icon.GetTexture,icon)
            tile.icon:SetTexture(texture)
            tile.icon:SetAlpha(.65)
            tile:Show()
        elseif tile then tile:Hide() end
    end
end

local function placeGrip(mover,x,y,width,height,screenWidth,screenHeight,used)
    local half=math.max(0,(screenWidth-gripWidth)/2-5)
    local gripX=math.max(-half,math.min(half,x-width/2+gripWidth/2))
    local halfY=(screenHeight-gripHeight)/2-5
    local base=math.min(halfY,y+height/2+gripHeight/2+3)
    local gripY=base
    local direction=base>0 and -1 or 1
    for step=0,#used do
        local candidate=base+direction*step*(gripHeight+3)
        local available=math.abs(candidate)<=halfY
        for _,other in ipairs(used) do
            if math.abs(gripX-other.x)<gripWidth+3 and math.abs(candidate-other.y)<gripHeight+3 then
                available=false;break
            end
        end
        if available then gripY=candidate;break end
    end
    used[#used+1]={x=gripX,y=gripY}
    mover.grip:ClearAllPoints()
    mover.grip:SetPoint("CENTER",mover,"CENTER",gripX-x,gripY-y)
end

function P:RefreshActionBarUnlock()
    if not self.actionBarsUnlocked then return end
    if not self.db.enabled or not self.db.actionBarArtwork or InCombatLockdown() then
        self:SetActionBarsUnlocked(false)
        return
    end
    local editor=self.actionBarUnlock
    updateGrid(self,editor)
    if self.actionBarDrag then return end
    local used={}
    local screenWidth,screenHeight=UIParent:GetWidth(),UIParent:GetHeight()
    for index=1,self.actionBarExperienceIndex do
        local spec=self.customActionBarDefinitions[index]
        local record=self.customActionBars and self.customActionBars[index]
        local mover=editor.movers[index]
        local x,y,width,height,slots=self:CustomActionBarGeometry(index)
        if x then
            mover=mover or createMover(self,editor,index)
            local hidden=false
            if record then
                local target=record.active and record.host or record.stock
                hidden=not target:IsVisible() or (record.active and record.rule=="hide")
                    or self:CustomActionBarValue(index,"visibility")=="combat"
            end
            mover.bounds={x,y,width,height}
            mover.grip.label:SetText((spec and spec.title or "Experience")..(hidden and " (hidden)" or ""))
            mover:SetBackdropColor(.05,.07,.10,hidden and .72 or .10)
            mover:SetBackdropBorderColor(.77,.61,.35,hidden and .52 or .90)
            mover:SetSize(width,height)
            center(mover,x,y)
            placeGrip(mover,x,y,width,height,screenWidth,screenHeight,used)
            updateHiddenSlots(self,mover,slots,hidden)
            mover:Show()
        elseif mover then mover.bounds=nil;mover:Hide() end
    end
end

local function createEditor(self)
    local editor=CreateFrame("Frame","PaladinTankKitBarUnlock",UIParent)
    editor:SetAllPoints(UIParent)
    editor:SetFrameStrata("DIALOG")
    editor:Hide()
    editor.movers,editor.lines={},{}
    editor.grid=CreateFrame("Frame",nil,editor)
    editor.grid:SetAllPoints()
    editor.guides={}
    for index=1,2 do
        local guide=editor:CreateTexture(nil,"OVERLAY")
        guide:SetColorTexture(.93,.73,.38,.62)
        guide:Hide()
        editor.guides[index]=guide
    end
    local controls=CreateFrame("Frame",nil,editor,"BackdropTemplate")
    controls:SetSize(446,40)
    controls:SetPoint("TOP",UIParent,"TOP",0,-44)
    controls:SetFrameStrata("FULLSCREEN_DIALOG")
    controls:SetFrameLevel(30)
    self:ApplyPanelSkin(controls,P.skin.shell,P.skin.brass)
    editor.controls=controls
    local info=controls:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    info:SetPoint("LEFT",12,0)
    info:SetText("Drag any bar")
    editor.snap=self:QuietButton(controls,"",89,26,function()
        self.db.snapToGrid=not self.db.snapToGrid
        updateGrid(self,editor)
        self:SyncSettings()
    end)
    editor.snap:SetPoint("RIGHT",-206,0)
    editor.edgeSnap=self:QuietButton(controls,"",89,26,function()
        self.db.actionBarEdgeSnap=not self.db.actionBarEdgeSnap
        editor.edgeSnap.label:SetText(self.db.actionBarEdgeSnap and "Edges: On" or "Edges: Off")
    end)
    editor.edgeSnap.label:SetText(self.db.actionBarEdgeSnap and "Edges: On" or "Edges: Off")
    editor.edgeSnap:SetPoint("RIGHT",-108,0)
    local lock=self:QuietButton(controls,"Lock bars",91,26,function() self:SetActionBarsUnlocked(false) end)
    lock:SetPoint("RIGHT",-9,0)
    editor:SetScript("OnHide",function()
        if self.actionBarsUnlocked then self:SetActionBarsUnlocked(false) end
    end)
    editor:SetScript("OnUpdate",function(_,elapsed)
        local drag=self.actionBarDrag
        if not drag or InCombatLockdown() then return end
        drag.elapsed=drag.elapsed+elapsed
        if drag.elapsed<.035 then return end
        drag.elapsed=0
        placeDrag(self,drag.mover,false)
    end)
    tinsert(UISpecialFrames,"PaladinTankKitBarUnlock")
    return editor
end

function P:SetActionBarsUnlocked(unlocked)
    if unlocked then
        if self.actionBarsUnlocked then return end
        if InCombatLockdown() then self:Print("Unlock action bars outside combat.");return end
        if not self.db.enabled or not self.db.actionBarArtwork then
            self:Print("Enable Skin WoW action bars in TankKit settings first.");return
        end
        if not self.actionBarUnlock then self.actionBarUnlock=createEditor(self) end
        self.actionBarsUnlocked=true
        if self.settings then self.settings:Hide() end
        self.actionBarUnlock:Show()
        self:RefreshActionBarUnlock()
    else
        if not self.actionBarsUnlocked then return end
        self.actionBarsUnlocked=nil
        self:FinishUnlockedActionBarDrag()
        self.actionBarUnlock:Hide()
    end
    self:SyncSettings()
end
