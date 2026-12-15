local p,n=TEST_NS,0
local function check(value,message)assert(value,message);n=n+1 end
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
local function snapshot(values)
    local copy={}
    for k,v in pairs(values) do copy[k]=v end
    return copy
end
local function same(a,b)
    for k,v in pairs(a) do if b[k]~=v then return false end end
    for k,v in pairs(b) do if a[k]~=v then return false end end
    return true
end
p:ToggleSettings()
p:SelectSettingsPage("appearance")
local rescue=p.rescueButton
local rail=p.layout
local railEnd=rail.start+rail.length
local dockLeft=rescue.point[4]-rescue.width/2
check(rescue.point[2]==p.frame and rescue.point[3]=="TOPLEFT" and rescue.point[5]==rail.y
    and dockLeft-rescue.bridge.width==railEnd and rescue.point[4]+rescue.width/2<=rail.width,
    "DI dock joins the rail and stays inside the HUD")
check(p.notesButton.point[4]==rescue.point[4] and p.notesButton.point[5]-p.notesButton.height/2>rail.y+rescue.height/2,
    "Boss Notes stays separate from the DI dock")
local target=UNITS.target
local tracked=snapshot(p.used)
-- Use a harmless sentinel instead of casting a spell.
rescue:SetAttribute("macrotext1","/stopmacro")
local controls={rescue,p.skull,p.cross}
local attrs={}
for i,button in ipairs(controls) do attrs[i]=snapshot(button.attributes) end
local function unchanged()
    check(UNITS.target==target and same(tracked,p.used),"Preview must not change the target or real used-spell tracking")
    for i,button in ipairs(controls) do
        check(same(button.attributes,attrs[i]) and not button.templateClicks,"Preview never invokes or retargets a protected action")
    end
    check(#SENT_CHAT==0 and #MARKS==0,"Simulated cues have no chat or marker side effects")
end
p.notesOpen=true;p.dismissedCue="live-note-state"
p:Command("preview")
local liveState={guid="real-guid"};p.encounterState=liveState
local signatures={}
for i=1,4 do
    local scene=p.previewScene or 1
    check(scene==i and p.preview,"Appearance cycles through all four advertised scenarios")
    p:Render()
    local parts={}
    for _,key in ipairs(p.timerKeys)do
        local tile=p[key.."Tile"]
        parts[#parts+1]=tile:IsShown() and (tile.count.text or "") or "-"
    end
    parts[#parts+1]=p.previewRescue.label.text or ""
    local signature=table.concat(parts,"|")
    check(not signatures[signature],"Each scene must illustrate a distinct player-visible scenario")
    signatures[signature]=true
    check(p.previewRescue:IsShown() and not p.previewRescue.protected and p.previewRescue.mouse,"Mock DI intercepts pointer input without a secure action")
    check(not p.previewRescue:GetAttribute("type1") and not p.previewRescue:GetAttribute("macrotext1"),"No action is bound to the preview control")
    check(p.previewRescue.point[2]==rescue and p.previewRescue.width==rescue.width
        and rescue.dock.alpha==0 and rescue.bridge.alpha==0,"Preview covers the real dock without drawing it twice")
    if i==2 or i==3 then
        local nearest=math.huge
        for _,x in pairs(p.timerPositions) do nearest=math.min(nearest,x) end
        check(nearest==rail.start and p.nowLabel.point[1]=="BOTTOM" and p.nowLabel.point[5]>rail.y+p.groundTile.height/2,
            "A crowded countdown at the origin cannot overlap the zero tick above the icons")
    end
    if i==4 then check(p.previewRescue.label.text:lower():find("unavailable",1,true),"DI unavailable has a text label") end
    local expectedRatio=({1,.5,.1})[i]
    local absorb=p.statusTiles.absorb
    if expectedRatio then
        check(absorb:IsShown() and absorb.absorbFraction==expectedRatio,"Boss, overlap and expiry show full, half and nearly depleted shields")
    else
        check(not absorb:IsShown(),"DI-only scene cannot leak a shield from the previous sample")
    end
    local labels={}
    for _,key in ipairs(p.timerKeys)do labels[key]=p[key.."Tile"].count.text end
    NOW=NOW+12;p:Render()
    for _,key in ipairs(p.timerKeys)do check(labels[key]==p[key.."Tile"].count.text,"Sample stays deterministic as the wall clock advances") end
    if i==1 then
        p.noteCloseButton.scripts.OnClick();p.notesButton.scripts.OnClick()
        check(p.notesOpen==true and p.dismissedCue=="live-note-state","Preview note controls leave the live plan and dismissals untouched")
    end
    p:UpdateEncounterCue()
    check(p.encounterState==liveState,"Simulated scene updates retain the live encounter history")
    p:ShareBossNote()
    unchanged()
    p.previewSceneButton.scripts.OnClick(p.previewSceneButton,"LeftButton")
end
check(p.previewScene==1,"Scene cycle wraps after the fourth sample")
p.encounterState=nil
p:Command("preview")
check(not p.preview and not p.previewRescue:IsShown(),"Ending preview returns to live controls")
p:Command("preview")
COMBAT=true;event("PLAYER_REGEN_DISABLED")
check(not p.preview and not p.previewRescue:IsShown(),"Entering combat clears the entire simulated layout")
COMBAT=false;event("PLAYER_REGEN_ENABLED")

-- Check worded, stationary DI states independently of secure action selection.
local current={ready=false,reason="No eligible living group member"}
local status=p.RescueStatus
p.RescueStatus=function()return current end
local point=snapshot(rescue.point)
p.db.effects=true;p.db.stateAnimations=true;p.db.reducedMotion=false
p:RenderRescue(NOW)
check(rescue.label.text=="DI unavailable","Unavailable DI is expressed in words")
current={ready=true,name="Healer",reason="Ready"};NOW=NOW+.1;p:RenderRescue(NOW)
check(rescue.label.text=="DI ready","Eligible DI is expressed in words")
NOW=NOW+2;p:RenderRescue(NOW);local idle=rescue.glow.alpha
NOW=NOW+.3;p:RenderRescue(NOW)
check(rescue.glow.alpha==idle and same(point,rescue.point),"Ready DI settles and stays in the same place")
p.db.reducedMotion=true
current.ready=false;p:RenderRescue(NOW);current.ready=true;p:RenderRescue(NOW)
local steady=rescue.glow.alpha;NOW=NOW+.2;p:RenderRescue(NOW)
check(rescue.glow.alpha==steady and rescue.label.text=="DI ready","Reduced motion preserves words without a pulse")
p.RescueStatus=status

p:SetScale(.75)
p.db.reducedMotion=true;p.db.effects=false;p.db.showBulwarkActive=true;p.db.bulwarkFill=true
local tile=p.statusTiles.absorb
for _,amount in ipairs({1000,500,100}) do
    p.protection.absorb={active=true,amount=amount,capacity=1000,expires=NOW+8}
    p:Render()
    check(tile.absorbTick:IsShown() and math.abs(tile.absorbFraction-amount/1000)<.001,"Known capacity shows a static halfway reference across fill values")
    check(tile.absorbTick.height*.75>=1 and tile.absorbTick.width<tile.width,"Notch remains bounded and legible at minimum scale")
    if amount==100 then
        check(tile.absorbEdge:IsShown() and tile.absorbEdge.height*.75>=1 and tile.absorbEdge.point[5]==1,
            "Low absorb keeps a visible cap at minimum scale with light effects disabled")
    end
end
for _,aura in ipairs({{active=true,amount=500},{active=true,estimated=true,amount=500,capacity=1000},{active=true,amount=0,capacity=1000}})do
    aura.expires=NOW+8;p.protection.absorb=aura;p:Render()
    check(not tile.absorbTick:IsShown() and not tile.absorbEdge:IsShown(),
        "Unknown, estimated and depleted shields cannot claim a visible reference")
end

p:SelectSettingsPage("gear");p:ToggleWardrobe()
local w=p.wardrobeWindow
for _,row in ipairs(w.slots)do
    check(row.label.wrap and row.label.maxLines==2,"Wardrobe titles accommodate two lines")
    check(row.source.maxLines==1 and row.source.point[1]:find("BOTTOM",1,true),"Slot metadata has a separate bottom line")
end
local sum=0
for i=1,4 do sum=sum+w.sealSegments[i].total end
check(sum==#p:FarmProfile().ids,"Four collection segments cover the selected outfit exactly once")
local profile=p:FarmProfile()
for _,id in ipairs(profile.ids) do p.db.bisCollected[id]=nil end
for _,slot in ipairs({1,2,13,15}) do p.db.bisCollected[profile.ids[slot]]=true end
p:RefreshWardrobe(false)
for i=1,4 do check(w.sealSegments[i].count==1,"Each category counts only its own gear") end
w.enchantsButton.scripts.OnClick()
for i=1,4 do check(w.sealSegments[i].count==1,"Enchant view cannot affect collection progress") end
print("PASS: "..n.." HUD preview, collection layout and Bulwark accessibility checks.")
