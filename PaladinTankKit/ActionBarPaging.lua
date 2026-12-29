local _, P = ...
local pagingBindings={"NEXTACTIONPAGE","PREVIOUSACTIONPAGE"}
for page=1,10 do pagingBindings[#pagingBindings+1]="ACTIONPAGE"..page end

local function restoreArrows(state)
    if state.alpha~=nil then
        state.pager:SetAlpha(state.alpha)
        for button,enabled in pairs(state.arrows) do
            if enabled then button:Enable() else button:Disable() end
        end
        state.alpha,state.arrows=nil,nil
    end
end

local function restorePoints(pager,points)
    pager:ClearAllPoints()
    for _,point in ipairs(points) do pager:SetPoint(unpack(point,1,5)) end
end

local function restorePager(state)
    local pager=state.pager
    if not pager then return end
    restoreArrows(state)
    if state.anchor then restorePoints(pager,state.points) end
    state.pager,state.points,state.anchor,state.tucked=nil,nil,nil,nil
end

local function anchorPager(self,state,pager,host)
    local x=host and self:LayoutFrameCenter(host)
    local screenWidth=UIParent:GetWidth()
    local tucked=x and self:Number(screenWidth) and x+(screenWidth-host:GetWidth())/2<24 or false
    if state.anchor==host and state.tucked==tucked then return end
    if not state.anchor and not host then return end
    if host then
        if not state.anchor then
            state.points={}
            for index=1,pager:GetNumPoints() do state.points[index]={pager:GetPoint(index)} end
        end
        pager:ClearAllPoints()
        if tucked then pager:SetPoint("BOTTOMLEFT",host,"TOPLEFT",0,5)
        else pager:SetPoint("RIGHT",host,"LEFT",-5,0) end
    else
        restorePoints(pager,state.points)
    end
    state.anchor,state.tucked=host,tucked
end

function P:PositionActionBarPager()
    local state=self.actionBarPaging
    if not state or not state.pager or InCombatLockdown() then return end
    local record=self.customActionBars and self.customActionBars[1]
    anchorPager(self,state,state.pager,record and record.active and record.host or nil)
end

function P:RefreshActionBarPaging()
    if InCombatLockdown() then self.actionBarArtworkPending=true;return end
    local state=self.actionBarPaging or {}
    if state.updating then return end
    self.actionBarPaging=state
    local enabled=self.db.enabled and self.db.actionBarArtwork
    local main=MainActionBar or MainMenuBar
    local pager=enabled and main and main.ActionBarPageNumber
    local locked=enabled and self.db.actionBarPageLock
    if state.pager~=pager then restorePager(state) end
    if pager then
        if not state.pager then
            state.pager=pager
        end
        self:PositionActionBarPager()
        if locked then
            if state.alpha==nil then
                state.alpha=pager:GetAlpha()
                state.arrows={}
                for _,key in ipairs({"UpButton","DownButton"}) do
                    local button=pager[key]
                    if button and button.IsEnabled then
                        state.arrows[button]=button:IsEnabled()
                        button:Disable()
                    end
                end
            end
            pager:SetAlpha(0)
        else
            restoreArrows(state)
        end
    end
    state.updating=true
    if state.blocker and ClearOverrideBindings then ClearOverrideBindings(state.blocker) end
    if locked and GetBindingKey and SetOverrideBindingClick then
        if not state.blocker then
            state.blocker=CreateFrame("Button","PaladinTankKitPageLock",UIParent,"SecureActionButtonTemplate")
            state.blocker:RegisterForClicks("AnyDown","AnyUp")
        end
        for _,binding in ipairs(pagingBindings) do
            for _,key in ipairs({GetBindingKey(binding)}) do
                SetOverrideBindingClick(state.blocker,true,key,state.blocker:GetName(),"LeftButton")
            end
        end
    end
    state.updating=nil
end
