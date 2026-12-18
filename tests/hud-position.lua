local p,n=TEST_NS,0
local function check(value,message)assert(value,message);n=n+1 end
local function near(a,b)return math.abs(a-b)<.000001 end
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
check(p.db.snapToGrid==true,"HUD and unit frame drops snap by default")
p.db.snapToGrid=false
local f=p.frame
local uiScale,width,height=.8,1920,1080
local screenX,screenY=960,540
local pointWrites,scaleWrites,stopWrites=0,0,0
-- Native-style geometry: GetCenter uses the receiver's effective scale;
-- SetPoint offsets use the anchored frame's scale. Track physical pixels
-- independently so a bad save/restore can actually move the mocked frame.
function UIParent:GetEffectiveScale()return uiScale end
function UIParent:GetCenter()return width/(2*uiScale),height/(2*uiScale) end
function f:GetScale()return self.scale or 1 end
function f:GetEffectiveScale()return self:GetScale()*uiScale end
function f:GetCenter()return screenX/self:GetEffectiveScale(),screenY/self:GetEffectiveScale() end
function f:ClearAllPoints()assert(not COMBAT);self.point=nil end
local function applyPoint(self)
    if self.point then
        screenX=width/2+self.point[4]*self:GetEffectiveScale()
        screenY=height/2+self.point[5]*self:GetEffectiveScale()
    end
end
function f:SetPoint(...)
    assert(not COMBAT,"HUD anchor mutation in combat")
    pointWrites=pointWrites+1;self.point={...};applyPoint(self)
end
function f:SetScale(value)
    assert(not COMBAT,"HUD scale mutation in combat")
    scaleWrites=scaleWrites+1;self.scale=value;applyPoint(self)
end
function f:StartMoving()assert(not COMBAT);self.moving=true;self.point=nil end
function f:StopMovingOrSizing()assert(not COMBAT);self.moving=false;stopWrites=stopWrites+1 end
local function drag(x,y)
    p:Command("unlock");p.anchor.scripts.OnDragStart()
    screenX,screenY=x,y
    p.anchor.scripts.OnDragStop()
    p:Command("lock")
end
COMBAT=false;p:SetScale(1.25)
drag(720,360)
COMBAT=true;event("PLAYER_REGEN_DISABLED")
event("UNIT_DIED","Creature-0-0-0-0-99999-0")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(near(screenX,720) and near(screenY,360),"Scaled HUD stays at the dragged position when the last mob dies and combat ends")
for _,resolution in ipairs({{1920,1080},{2560,1440}})do
    width,height=resolution[1],resolution[2]
    for _,scale in ipairs({.64,.8,1})do
        uiScale=scale
        for _,hudScale in ipairs({.75,1,1.25,1.5})do
            p.db.position=nil;p:SetScale(hudScale)
            for _,fraction in ipairs({.35,.5,.65})do
                local x,y=width*fraction,height*fraction
                drag(x,y)
                check(p.db.locked and near(screenX,x) and near(screenY,y),"Dragging and locking preserve physical position across HUD/UI scales")
                local saved=p.db.position
                p.db.position={x=saved.x,y=saved.y,space=saved.space}
                screenX,screenY=-999,-999;f.point=nil;p:Position()
                check(near(screenX,x) and near(screenY,y),"Saved coordinates restore without scale-related movement")
                local writes,scales=pointWrites,scaleWrites
                COMBAT=true;event("PLAYER_REGEN_DISABLED")
                event("UNIT_DIED","Creature-0-0-0-0-99999-0")
                check(pointWrites==writes and scaleWrites==scales,"Mob death never writes the protected HUD anchor")
                COMBAT=false;event("PLAYER_REGEN_ENABLED")
                check(near(screenX,x) and near(screenY,y) and pointWrites==writes and scaleWrites==scales,
                    "Combat end leaves an unchanged locked HUD alone")
            end
        end
    end
end

-- Preserve legacy saves in their existing coordinate interpretation.
width,height,uiScale=1920,1080,.8
p.db.scale=1.25;p.db.position={x=-100,y=-35};p:Position()
check(near(screenX,860) and near(screenY,505),"Unversioned saved positions do not unexpectedly migrate")
local untouched=p.db.position
p.anchor.scripts.OnDragStart();p.anchor.scripts.OnDragStop()
check(p.db.position==untouched and not p.draggingHUD,"A locked/non-started drag cannot overwrite the saved position")

-- Starting combat while dragging must defer protected mutations, not lose the
-- new location or let an old saved anchor replace it when combat ends.
p:Command("unlock");p.anchor.scripts.OnDragStart();screenX,screenY=700,400
local stops,writes,scales=stopWrites,pointWrites,scaleWrites
COMBAT=true;event("PLAYER_REGEN_DISABLED");p.anchor.scripts.OnDragStop();p:Command("lock")
check(p.pendingDragStop and p.draggingHUD and stopWrites==stops and pointWrites==writes and scaleWrites==scales,
    "Interrupted dragging and locking defer every protected layout mutation")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(not f.moving and not p.draggingHUD and not p.pendingDragStop and near(screenX,700) and near(screenY,400),
    "Deferred drag completion saves the actual location after combat")
p:Position();check(near(screenX,700) and near(screenY,400),"The interrupted drag also survives a later saved-position restore")

p:Command("unlock");p.anchor.scripts.OnDragStart();screenX,screenY=1100,650
COMBAT=true;event("PLAYER_REGEN_DISABLED")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(not f.moving and not p.draggingHUD and near(screenX,1100) and near(screenY,650),
    "Combat interruption is recovered even if OnDragStop never arrives")

p.anchor.scripts.OnDragStart();screenX,screenY=900,440;p:Command("lock")
check(not f.moving and not p.draggingHUD and near(screenX,900) and near(screenY,440),
    "Locking during an active drag saves and stops it before hiding the handle")

drag(800,420)
writes,scales=pointWrites,scaleWrites
COMBAT=true;event("PLAYER_REGEN_DISABLED");p:SetScale(.9)
check(p.pendingPosition and pointWrites==writes and scaleWrites==scales,"Combat scale changes remain queued")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(not p.pendingPosition and near(f.scale,.9) and near(screenX,800) and near(screenY,420),
    "A queued scale change resizes the HUD without moving its saved center")

p:Command("unlock");p.anchor.scripts.OnDragStart();screenX,screenY=600,300
COMBAT=true;event("PLAYER_REGEN_DISABLED");p:Command("reset")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(p.db.position==nil and p.db.scale==1 and not f.moving and near(screenX,960) and near(screenY,416),
    "Explicit reset wins over an interrupted drag and restores the default anchor")

drag(900,450);local saved=p.db.position
local center=f.GetCenter
function f:GetCenter()return SECRET,SECRET end
check(not p:SaveHUDPosition() and p.db.position==saved,"Secret coordinates cannot corrupt the saved position")
function f:GetCenter()return nil,nil end
check(not p:SaveHUDPosition() and p.db.position==saved,"Unavailable layout coordinates leave the saved position intact")
f.GetCenter=center
p.db.position={x=100,y=-50,space="UIParent"};uiScale=.7;width,height=2560,1440;p:Position()
check(near(screenX,1350) and near(screenY,685),"UIParent-relative offsets restore with a different global UI scale")
width,height=3840,2160;p:Position()
check(near(screenX,1990) and near(screenY,1045),"Resolution changes retain the logical offset from screen center")

width,height,uiScale=1920,1080,1
p.db.snapToGrid=true
p.db.unitFramePlayer,p.db.unitFrameTarget,p.db.unitFrameTargetTarget=true,true,true
p.db.position={x=-100,y=80,space="UIParent"}
p.db.unitFramePositions={
    player={x=-211,y=205,scale=.88},
    target={x=132,y=56,scale=1},
    targettarget={x=150,y=-64,scale=.9},
    party1={x=58,y=154,scale=1},
}
p.db.unitFrameRaidPositions["40"].anchor={x=-300,y=250}
p:Position()
p:RefreshUnitFrames()
drag(width/2-4,height/2+4)
check(p.db.position.x==-8 and p.db.position.y==8 and near(screenX,width/2-8) and near(screenY,height/2+8),
    "HUD snap uses an eight-unit grid with ties away from zero")
local moved=p.db.unitFramePositions
check(moved.player.x==-119 and moved.player.y==133 and near(moved.player.scale,.88)
    and moved.target.x==224 and moved.target.y==-16
    and moved.targettarget.x==242 and moved.targettarget.y==-136,
    "Moving the HUD translates all three enabled manually placed Solo cards by the same snapped delta")
check(moved.party1.x==58 and p.db.unitFrameRaidPositions["40"].anchor.x==-300,
    "HUD movement leaves separate party and raid positions alone")
p:Position()
check(near(screenX,width/2-8) and near(screenY,height/2+8)
    and p.db.unitFramePositions.target.x==224,"Reloading the stored centers retains their shared grid movement")

p.db.unitFramePositions={}
p.db.idleFade=true
p.db.bossNotes=false
p:Position()
local player,target=p.unitFrames.player,p.unitFrames.target
target:Show()
check(player.docked and target.docked and player:IsShown() and target:IsShown(),
    "The idle HUD scenario has visible, docked Player and Target frames")
GROUP,RAID=false,false
p.auras,p.protection={},{}
p.ground,p.personalCleanse=nil,nil
p.hudAlpha=1
for _=1,90 do
    NOW=NOW+1/60
    p:Render()
end
check(f.alpha<.28 and f.alpha>=.25 and player:IsShown() and target:IsShown(),
    "Visible Player and Target frames do not prevent the idle HUD from fading")
print("PASS: "..n.." HUD position checks.")
