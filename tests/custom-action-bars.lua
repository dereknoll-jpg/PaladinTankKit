local p=TEST_NS
local function makeBar(name,prefix)
    local stock=CreateFrame("Frame",name,UIParent)
    stock.actionButtons={}
    for i=1,12 do
        local container=CreateFrame("Frame",nil,stock)
        local button=CreateFrame("CheckButton",prefix..i,container,"SecureActionButtonTemplate")
        button:SetSize(45,45)
        button:SetPoint("CENTER",container,"CENTER",1,0)
        button:SetAttribute("action",i)
        button.HotKey=button:CreateFontString()
        button.Name=button:CreateFontString()
        stock.actionButtons[i]=button
    end
    return stock
end
local stock=makeBar("MainActionBar","ActionButton")
local extra=makeBar("MultiBarBottomLeft","MultiBarBottomLeftButton")
local aura=makeBar("StanceBar","StanceButton")
-- The native Aura Bar can also parent multiple buttons directly to the bar.
aura.GetRect=function() return 80,36,70,28 end
for index=1,6 do
    local stance=aura.actionButtons[index]
    local x=(index-1)*42
    stance:SetParent(aura)
    stance:SetSize(28,28)
    stance:SetPoint("LEFT",aura,"LEFT",x,0)
    stance.GetRect=function() return 80+x,36,28,28 end
end
local hidden=makeBar("MultiBar7","MultiBar7Button")
local nativeBars={PROXY_SHOW_ACTIONBAR_2=extra,PROXY_SHOW_ACTIONBAR_8=hidden}
Settings={GetValue=function(setting)
    if nativeBars[setting] then return nativeBars[setting]:IsShown() end
end,SetValue=function(setting,value)
    assert(not InCombatLockdown(),"Native visibility must be set outside combat")
    nativeBars[setting]:SetShown(value)
end}
function GetNumShapeshiftForms() return 6 end
UIParent:SetSize(1400,800)
local button=stock.actionButtons[1]
local parent=button:GetParent()
local auraParent=aura.actionButtons[1]:GetParent()
local hiddenParent=hidden.actionButtons[1]:GetParent()
local handler=button.scripts.OnClick
local point={button:GetPoint()}
p:ToggleSettings()
p:SelectSettingsPage("actionBars")
p.db.customActionBarLayouts={
    MainActionBar={hotkeys=false,macros=false,empty=true,backplate=true,shown=true,visibility="always",opacity=100},
    MultiBarBottomLeft={shown=true}, StanceBar={shown=true}, MultiBar7={shown=false},
}
p.checks.actionBarArtwork.scripts.OnClick()
local bar=p.customActionBars[1]
local other=p.customActionBars[2]
local auras=p.customActionBars[9]
assert(bar.available and other.available and auras.available and not bar.active and not other.active and not auras.active)
assert(aura.actionButtons[1]:GetParent()==auraParent and not auras.host and hidden:IsShown()
    and hidden.actionButtons[1]:GetParent()==hiddenParent and not p.customActionBars[8].host,
    "Loading the skin leaves WoW visibility alone when an existing profile disagrees")
assert(button.HotKey:GetAlpha()==1 and button.Name:GetAlpha()==1 and not p.db.actionBarEmptySlots,
    "Old per-bar display flags do not move a bar or override the global toggles")
assert(button:GetParent()==parent and button:GetScale()==1 and button.point[4]==point[4],
    "Enabling the skin leaves the player's existing Blizzard positions and sizes alone")
button.GetRect=function() return 145,180,45,45 end
stock.actionButtons[2].GetRect=function() return 196,180,45,45 end
local sx,sy,sw,sh,slots=p:CustomActionBarGeometry(1)
assert(sx==-207 and sy==-97.5 and sw==96 and sh==45 and slots[2].x==51)
stock.actionButtons[2].GetRect=function() return 205,180,45,45 end
local _,_,changedWidth=p:CustomActionBarGeometry(1)
assert(changedWidth==105 and button:GetParent()==parent, "WoW Edit Mode still owns untouched bars")
assert(button.scripts.OnClick==handler and button:GetAttribute("action")==1)
p:SetCustomActionBarValue(1,"count",8)
assert(bar.active and button:GetParent()==bar.buttons[1].cell)
assert(button:GetParent():GetParent()==bar.host and bar.host:GetParent()==stock,
    "Customized buttons stay in their native secure ancestry")
p:SetCustomActionBarValue(1,"columns",4)
p:SetCustomActionBarValue(1,"size",30)
p:SetCustomActionBarValue(1,"spacing",4)
p:SetCustomActionBarValue(1,"opacity",70)
button:Hide()
p.checks.actionBarHotkeys.scripts.OnClick()
p.checks.actionBarMacroNames.scripts.OnClick()
p.checks.actionBarEmptySlots.scripts.OnClick()
p:SetCustomActionBarValue(1,"visibility","combat")
assert(bar.host:GetWidth()==132 and bar.host:GetHeight()==64 and bar.host:GetAlpha()==.7)
assert(button:GetScale()==30/45 and button.HotKey:GetAlpha()==0 and button.Name:GetAlpha()==0)
assert(bar.buttons[1].socket:IsShown() and not bar.buttons[9].cell:IsShown())
button:Show()
assert(bar.host.stateDrivers.visibility=="[petbattle] hide; [combat] show; hide")
p:SetCustomActionBarValue(2,"shown",false)
assert(not other.host and not extra:IsShown())
p:Command("bars")
local editor=p.actionBarUnlock
assert(editor:IsShown() and not p.settings:IsShown() and editor.grid:IsShown())
local one,two,auraMover=editor.movers[1],editor.movers[2],editor.movers[9]
assert(one:IsVisible() and two:IsVisible() and auraMover:IsVisible())
assert(two.grip.label.text=="Bar 2 (hidden)" and two.preview[1]:IsShown(),
    "Hidden bars can be arranged with visible slot previews")
assert(not other.host and not extra:IsShown(), "Unlocking never shows or adopts the protected hidden bar")
assert(one.grip.point[5]~=two.grip.point[5], "Coincident bars get separate grips")
local neighbors={[1]={bounds={100,0,132,64}},[2]={bounds={107,74,100,64}}}
local ex,ey=p:ActionBarEdgeSnap(2,86,74,100,64,neighbors)
assert(ex==84 and ey==72, "Nearby left edges align and rows stack with an 8-pixel gap")
p.db.snapToGrid=false
local edgeOnlyX,edgeOnlyY=p:ActionBarEdgeSnap(2,113,74,100,64,neighbors)
assert(edgeOnlyX==116 and edgeOnlyY==72, "The edge magnet is independent of grid snap")
p.db.snapToGrid=true
editor.edgeSnap.scripts.OnClick()
assert(not p.db.actionBarEdgeSnap and not p:ActionBarEdgeSnap(2,113,74,100,64,neighbors))
one.GetCenter=function() return 443,275 end
one.grip.scripts.OnDragStart()
editor.scripts.OnUpdate(editor,.04)
assert(bar.host.point[4]==40 and bar.host.point[5]==-24 and not p:CustomActionBarOptions(1).x)
one.grip.scripts.OnDragStop()
assert(p:CustomActionBarOptions(1).x==40 and p:CustomActionBarOptions(1).y==-24 and editor:IsShown())
two.GetCenter=function() return 447,317 end
editor.snap.scripts.OnClick()
assert(not p.db.snapToGrid and not editor.grid:IsShown())
two.scripts.OnDragStart()
two.scripts.OnDragStop()
assert(p:CustomActionBarOptions(2).x==47 and p:CustomActionBarOptions(2).y==17 and editor:IsShown())
assert(p:CustomActionBarOptions(1).x==40 and other.host.stateDrivers.visibility=="hide")
assert(not auras.active, "An untouched aura bar can be previewed without moving it")
auraMover.GetCenter=function() return 335,125 end
auraMover.scripts.OnDragStart()
editor.scripts.OnUpdate(editor,.04)
assert(not auras.active, "An untouched bar remains native until the drop is committed")
auraMover.scripts.OnDragStop()
assert(auras.active and p:CustomActionBarOptions(9).x==-65)
p:RefreshActionBarArtwork()
assert(auras.buttons[1].cell.point[4]==0 and auras.buttons[2].cell.point[4]==42
    and auras.buttons[2].cell:GetWidth()==28,
    "Refreshing a moved Aura Bar preserves individual native slot geometry for buttons with a shared parent")
one.GetCenter=function() return 500,400 end
one.scripts.OnDragStart()
editor.scripts.OnUpdate(editor,.04)
assert(bar.host.point[4]==100)
COMBAT=true
p.events.scripts.OnEvent(p.events,"PLAYER_REGEN_DISABLED")
local hotkeyAlpha=button.HotKey.SetAlpha
button.HotKey.SetAlpha=function() error("Native hotkey artwork was rewritten in combat") end
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.21)
button.HotKey.SetAlpha=hotkeyAlpha
assert(not editor:IsShown() and not p.actionBarDrag and not p.actionBarsUnlocked
    and p:CustomActionBarOptions(1).x==40, "Combat closes unlock mode and discards an unfinished drag")
p:SetCustomActionBarValue(1,"size",50)
assert(bar.host:GetWidth()==132, "The editor cannot move or resize secure bars in combat")
COMBAT=false
p.events.scripts.OnEvent(p.events,"PLAYER_REGEN_ENABLED")
assert(bar.host.point[4]==40 and bar.host.point[5]==-24, "The last saved position is restored after combat")
p:Command("bars")
assert(editor:IsShown())
p:Command("bars")
assert(not editor:IsShown() and not p.actionBarsUnlocked)
p:ResetCustomActionBar(9)
assert(not auras.active and auras.available and not p:CustomActionBarOptions(9).x,
    "Use WoW layout restores the selected bar without turning off its skin")
p.db.actionBarArtwork=false
p:RefreshActionBarArtwork()
assert(not bar.active and button:GetParent()==parent and button:GetScale()==1)
local restored={button:GetPoint()}
assert(restored[2]==point[2] and restored[4]==point[4] and button.scripts.OnClick==handler)
assert(button.HotKey:GetAlpha()==1 and button.Name:GetAlpha()==1 and not bar.host:IsShown())
print("PASS: reversible custom grids, per-bar control, native action identities and combat-safe settings.")
