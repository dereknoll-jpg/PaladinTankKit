local _, P = ...
local width, height = 116, 34
local columns, rows = 4, 5
local headerHeight = 20
local columnGap,rowGap,blockGap=4,2,5
local gridWidth=columns*width+(columns-1)*columnGap
local roleOrder={TANK=1,HEALER=2,DAMAGER=3,NONE=4}
P.raidFrameSpecs={}
for index=1,40 do
    P.raidFrameSpecs[index]={unit="raid"..index, option="unitFrameRaid",
        width=width, height=height, side=-1, raid=index}
end

local sampleNames={"Aurelia","Wren","Ash","Cinder","Briar","Stormcaller","Sentinel","Runesmith","Tracker"}
local sampleClasses={"PALADIN","PRIEST","MAGE","ROGUE","DRUID","SHAMAN","WARRIOR","WARLOCK","HUNTER"}
local sampleRaces={"Human","Dwarf","Gnome","Human","Night Elf","Tauren","Orc","Undead","Night Elf"}
local sampleRoles={"TANK","HEALER","DAMAGER","DAMAGER","HEALER","NONE","TANK","DAMAGER","DAMAGER"}
local deadSampleRoles={[6]="TANK",[10]="HEALER",[11]="DAMAGER",[27]="DAMAGER"}
local manaClasses={PALADIN=true,PRIEST=true,MAGE=true,DRUID=true,SHAMAN=true,WARLOCK=true,HUNTER=true}
local function sampleRole(index)
    return deadSampleRoles[index] or sampleRoles[(index-1)%#sampleRoles+1]
end
local function raidAssignment(index)
    return select(10,GetRaidRosterInfo(index))
end

function P:GetRaidUnitRole(unit)
    local role=self:Call(UnitGroupRolesAssigned,unit)
    if roleOrder[role] and role~="NONE" then return role end
    local index=tonumber(unit:match("^raid(%d+)$"))
    if index and type(GetRaidRosterInfo)=="function" and self:Call(raidAssignment,index)=="MAINTANK" then
        return "TANK"
    end
    return "NONE"
end

function P:RaidFrameSample(index)
    local offset=(index-1)%#sampleNames+1
    local class=sampleClasses[offset]
    local healthMax=2700+index*83
    local manaMax=manaClasses[class] and 1800+index*59 or 0
    local dead=deadSampleRoles[index]~=nil
    return {
        name=sampleNames[offset]..(index>#sampleNames and " "..(math.floor((index-1)/#sampleNames)+1) or ""),
        class=class, race=sampleRaces[offset], level=60,
        role=sampleRole(index), leader=index==1, assistant=index==5 or index==17, selected=index==3,
        status=dead and "Dead" or nil,
        healthMax=healthMax, health=dead and 0 or math.floor(healthMax*(.33+(index*19)%67/100)),
        manaMax=manaMax, mana=math.floor(manaMax*(.35+(index*11)%63/100)),
        dispel=index%8==2 and "Magic" or index%11==3 and "Poison" or nil,
    }
end

function P:EffectiveRaidFrameLayout()
    local preference=self.db.unitFrameRaidLayout
    if preference=="20" or preference=="40" then return preference end
    if self:Call(IsInRaid)==true then
        local count=self:Call(GetNumGroupMembers)
        if (self:Number(count) and count>20) or self:Call(UnitExists,"raid21")==true then return "40" end
    end
    return "20"
end

function P:RaidFramePositions(layout, create)
    local saved=self.db.unitFrameRaidPositions
    local positions=type(saved)=="table" and saved[layout]
    if type(positions)=="table" then return positions end
    if not create then return end
    if type(saved)~="table" then saved={}; self.db.unitFrameRaidPositions=saved end
    positions={}
    saved[layout]=positions
    return positions
end

function P:HasRaidFrameReplacement()
    if not self.db or not self.db.enabled or not self.db.unitFrameRaid then return false end
    local frames=self.unitFrames
    if not frames then return false end
    for _, spec in ipairs(self.raidFrameSpecs) do
        local frame=frames[spec.unit]
        if not frame or not frame.liveConfigured then return false end
    end
    return true
end

local function pair(self, saved)
    return type(saved)=="table" and self:Number(saved.x) and self:Number(saved.y)
end

local function rolePositions(self, frames, layout, sample, saved)
    local buckets={{},{},{},{},{}}
    local sampleSize=sample and tonumber(layout) or 0
    for index,spec in ipairs(self.raidFrameSpecs) do
        if frames[spec.unit] and not pair(self,saved and saved[spec.unit]) then
            local priority=5
            if sample then
                if index<=sampleSize then priority=roleOrder[sampleRole(index)] end
            elseif self:Call(UnitExists,spec.unit)==true then
                priority=roleOrder[self:GetRaidUnitRole(spec.unit)]
            end
            local bucket=buckets[priority]
            bucket[#bucket+1]=spec.unit
        end
    end
    local placed,count={},0
    -- Raid token order within each bucket is preserved. Missing members still
    -- have prepositioned secure cards if the roster grows during lockdown.
    for _,bucket in ipairs(buckets) do
        for _,unit in ipairs(bucket) do
            count=count+1
            placed[unit]=count
        end
    end
    return placed
end

function P:LayoutRaidFrames(frames, layout, handle, position, dockedOnly)
    if not frames or not frames.raid1 or InCombatLockdown() then return end
    local screenWidth=self:Call(UIParent.GetWidth,UIParent)
    local screenHeight=self:Call(UIParent.GetHeight,UIParent)
    if not self:Number(screenWidth) or screenWidth<120 then screenWidth=1024 end
    if not self:Number(screenHeight) or screenHeight<120 then screenHeight=768 end
    local hasActions=self.db.unitFrameRaidActions
    local actionRoom=hasActions and 22 or 0
    local auraRoom=self:UnitFrameAuraClearance(P.raidFrameSpecs[1])
    local pitch=height+rowGap+actionRoom+auraRoom
    -- Fit the second block as well. All 40 native slots are ready if the
    -- roster expands while the 20-layout's protected positions are locked.
    local extent=headerHeight+10*pitch+blockGap
    local requested=self.db[layout=="40" and "unitFrameRaidScale40" or "unitFrameRaidScale20"]
    requested=self:Number(requested) and math.max(.6,math.min(1.5,requested)) or 1
    local saved=self:RaidFramePositions(layout)
    local anchor=saved and saved.anchor
    local savedAnchor=pair(self,anchor)
    local drag=self.unitFrameDrag
    local movingGrid=drag and drag.frame==handle
    local fit=math.min((screenWidth-24)/gridWidth,(screenHeight-30)/extent)
    if savedAnchor then
        local horizontal=(screenWidth/2-math.abs(anchor.x)-10)/(gridWidth/2)
        local above=(screenHeight/2-anchor.y-8)/(headerHeight/2)
        local below=(screenHeight/2+anchor.y-8)/(extent-headerHeight/2)
        local anchoredFit=math.min(horizontal,above,below)
        if anchoredFit>=.43 then fit=math.min(fit,anchoredFit) end
    end
    local scale=math.max(.43,math.min(requested,fit))
    local minX=-screenWidth/2+gridWidth*scale/2+10
    local maxX=screenWidth/2-gridWidth*scale/2-10
    local minY=-screenHeight/2+(extent-headerHeight/2)*scale+8
    local maxY=screenHeight/2-headerHeight*scale/2-8
    local x=savedAnchor and anchor.x or minX+14
    local y=savedAnchor and anchor.y or screenHeight/2-156-headerHeight*scale/2
    if movingGrid then x,y=drag.currentX or x,drag.currentY or y end
    x=math.max(minX,math.min(maxX,x))
    y=math.max(minY,math.min(maxY,y))
    if movingGrid then
        drag.appliedX,drag.appliedY=x,y
        drag.minX,drag.maxX,drag.minY,drag.maxY=minX,maxX,minY,maxY
    end
    if handle then
        handle.raidLayout=layout
        position(handle,x,y,scale)
    end
    local roleOrderByUnit
    if self.db.unitFrameRaidSort=="role" then
        roleOrderByUnit=movingGrid and drag.roleOrder or rolePositions(self,frames,layout,handle and handle.isSample,saved)
        if movingGrid then drag.roleOrder=roleOrderByUnit end
    end
    for index,spec in ipairs(self.raidFrameSpecs) do
        local frame=frames[spec.unit]
        if frame and (not drag or drag.frame~=frame) then
            local slot=saved and saved[spec.unit]
            if pair(self,slot) then
                if not dockedOnly then
                    position(frame,slot.x,slot.y,scale)
                end
            else
                local sequence=roleOrderByUnit and roleOrderByUnit[spec.unit] or index
                local block=math.floor((sequence-1)/(columns*rows))
                local group=math.floor((sequence-1)%(columns*rows)/rows)
                local row=(sequence-1)%rows
                local offsetX=(group-(columns-1)/2)*(width+columnGap)
                local offsetY=-headerHeight/2-auraRoom-height/2-3-row*pitch-block*(rows*pitch+blockGap)
                position(frame,x+offsetX*scale,y+offsetY*scale,scale)
            end
            frame.raidLayout=layout
        end
    end
end

function P:CreateRaidFrameHandle(sample)
    local handle=self:QuietButton(UIParent,sample and "Raid sample layout" or "Raid frames",gridWidth,headerHeight)
    handle:SetFrameStrata("MEDIUM")
    handle:SetClampedToScreen(true)
    handle:RegisterForDrag("LeftButton")
    handle.isSample=sample
    handle.isRaidHandle=true
    handle:SetScript("OnDragStart",function() self:StartUnitFrameDrag(handle) end)
    handle:SetScript("OnDragStop",function() self:FinishUnitFrameDrag() end)
    handle:Hide()
    return handle
end
