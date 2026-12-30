local p=TEST_NS
local function click(button) button.scripts.OnClick(button,"LeftButton") end
local active=1
function GetShapeshiftForm() return active end
UIParent:SetSize(1200,700)

local main=CreateFrame("CheckButton","ActionButton1",UIParent,"SecureActionButtonTemplate")
local endButton=CreateFrame("CheckButton","ActionButton12",UIParent,"SecureActionButtonTemplate")
local extra=CreateFrame("CheckButton","MultiBar7Button1",UIParent,"SecureActionButtonTemplate")
local aura=CreateFrame("CheckButton",nil,UIParent)
local nextAura=CreateFrame("CheckButton","StanceButton2",UIParent)
local pet=CreateFrame("CheckButton","PetActionButton1",UIParent)
StanceBar={actionButtons={aura}}
MainActionBar=CreateFrame("Frame","MainActionBar",UIParent)
MainActionBar.actionButtons={[1]=main,[12]=endButton}
local pager=CreateFrame("Frame",nil,MainActionBar)
pager:SetPoint("RIGHT",MainActionBar,"LEFT",-4,0)
pager:SetAlpha(.8)
MainActionBar.ActionBarPageNumber=pager
local function pageArrow()
    local button=CreateFrame("Button",nil,pager)
    function button:IsEnabled() return not self.disabled end
    function button:Disable() self.disabled=true end
    function button:Enable() self.disabled=false end
    return button
end
pager.UpButton,pager.DownButton=pageArrow(),pageArrow()
local overrides={}
local nextKey="SHIFT-MOUSEWHEELUP"
function GetBindingKey(command)
    if command=="NEXTACTIONPAGE" then return nextKey,"PAD2" end
    if command=="ACTIONPAGE2" then return "SHIFT-2" end
    if command=="JUMP" then return "SPACE" end
end
function SetOverrideBindingClick(owner,priority,key,target,mouse)
    assert(not InCombatLockdown() and owner:GetName()==target and priority and mouse=="LeftButton")
    overrides[key]=target
end
function ClearOverrideBindings(owner)
    assert(not InCombatLockdown() and owner:GetName()=="PaladinTankKitPageLock")
    overrides={}
end
MainActionBar.BorderArt=MainActionBar:CreateTexture()
MainActionBar.BorderArt:SetAlpha(.85)
MainActionBar.Background=CreateFrame("Frame",nil,MainActionBar)
MainActionBar.Background.SetAlpha=function() error("The skin cannot fade a native frame") end
MultiBar7=CreateFrame("Frame","MultiBar7",UIParent)
MultiBar7.BackgroundArt=MultiBar7:CreateTexture()
MultiBar7.BackgroundArt:SetAlpha(.6)
local divider=MultiBar7:CreateTexture()
MultiBar7.HorizontalDividersPool={EnumerateActive=function() return next,{[divider]=true} end}
local stockCaps=CreateFrame("Frame",nil,UIParent)
local leftCap=CreateFrame("Frame",nil,stockCaps)
local rightCap=CreateFrame("Frame",nil,stockCaps)
stockCaps.LeftEndCap,stockCaps.RightEndCap=leftCap,rightCap
leftCap.Texture,rightCap.Texture=leftCap:CreateTexture(),rightCap:CreateTexture()
leftCap.Texture:SetAlpha(.75)
rightCap.Texture:SetAlpha(.4)
leftCap.isVisible,rightCap.isVisible=false,true
local rightHidden=false
Enum=Enum or {}
Enum.EditModeMainActionBarEndCapSetting={Hidden=5}
function rightCap:GetSettingValueBool(key) assert(key==5);return rightHidden end
stockCaps:Hide()
rightCap.Texture:Hide()
MainActionBar.EndCaps=stockCaps
main:SetSize(36,36)
endButton:SetSize(36,36)
extra:SetSize(36,36)
main.GetRect=function() return 80,25,36,36 end
endButton.GetRect=function() return 490,25,36,36 end
extra.GetRect=function() return 600,100,36,36 end
aura.GetRect=function() return 80,70,30,30 end
nextAura.GetRect=function() return 112,70,30,30 end
pet.GetRect=function() return 80,112,30,30 end
local normal=main:CreateTexture()
normal:SetAlpha(.8)
main.GetNormalTexture=function() return normal end
CharacterMicroButton=CreateFrame("Button","CharacterMicroButton",UIParent)
CharacterMicroButton.GetRect=function() return 535,25,36,36 end
KeyRingButton=CreateFrame("Button","KeyRingButton",UIParent)
KeyRingButton.GetRect=function() return 575,25,28,36 end
MainMenuBarBackpackButton=CreateFrame("Button","MainMenuBarBackpackButton",UIParent)
MainMenuBarBackpackButton.GetRect=function() return 605,25,36,36 end
local keyringClick=function() end
KeyRingButton:SetScript("OnClick",keyringClick)
local keyringArt=KeyRingButton:CreateTexture()
keyringArt:SetAlpha(.72)
KeyRingButton.GetNormalTexture=function() return keyringArt end

local xp=CreateFrame("Frame",nil,UIParent)
xp:EnableMouse(true)
xp:SetAlpha(.9)
xp.StatusBar=CreateFrame("StatusBar",nil,xp)
xp.StatusBar:SetSize(400,14)
xp.StatusBar.GetCenter=function() return 400,96 end
local restedBank=200
function UnitXP() return 500 end
function UnitXPMax() return 1000 end
function GetXPExhaustion() return restedBank end
xp.UpdateTick=function() end
local xpFill=xp.StatusBar:GetStatusBarTexture()
xp.UpdateStatusBarTextures=function(_,rested)
    xpFill:SetTexture(rested and "native-rested" or "native-xp")
end
local rep=CreateFrame("Frame",nil,UIParent)
local shown=xp
local xpTrim=CreateFrame("Frame",nil,UIParent)
xpTrim:SetAlpha(.75)
local container={bars={xp,rep},BarFrameTexture=xpTrim,GetShownBar=function() return shown end,
    ApplyPendingBarToShow=function() end}
StatusTrackingBarManager={barContainers={container}}
StatusTrackingBarInfo={BarsEnum={Experience=1,Reputation=2}}
xp:UpdateStatusBarTextures(false)
main:SetPoint("BOTTOM",UIParent,"BOTTOM",0,10)
main:SetAttribute("action",1)
main.HotKey=main:CreateFontString()
main.HotKey:SetText("F")
main.HotKey:Hide()
main.Name=main:CreateFontString()
main.cooldown=CreateFrame("Cooldown",nil,main)
main.glow=CreateFrame("Frame",nil,main)
extra.HotKey=extra:CreateFontString()
extra.HotKey:SetAlpha(.7)
extra.Name=extra:CreateFontString()
local originalClick=main.scripts.OnClick
local originalPoint=main.point
local original={main.HotKey,main.cooldown,main.glow}

p:ToggleSettings()
p:SelectSettingsPage("actionBars")
p:RefreshActionBarArtwork()
assert(not p.actionBarRims[main] and not p.actionBarRims[extra] and not p.actionBarRims[aura])
assert(not p.checks.extraBarArtwork and not p.checks.auraBarArtwork and not p.checks.menuBarArtwork
    and not p.checks.experienceBarArtwork and not p.actionBarStateButtons)
click(p.checks.actionBarArtwork)
local mainRim=p.actionBarRims[main]
local extraRim=p.actionBarRims[extra]
local auraRim=p.actionBarRims[aura]
local otherRim=p.actionBarRims[nextAura]
assert(mainRim:IsShown() and extraRim:IsShown() and auraRim:IsShown() and p.actionBarRims[pet]:IsShown())
assert(mainRim.border.vertexColor[1]==1 and mainRim.border.vertexColor[4]==1 and extraRim.border.vertexColor[4]==1)
assert(mainRim:GetParent()==UIParent and mainRim:GetParent()~=main and not mainRim:IsMouseEnabled()
    and not main.scripts.OnEnter, "The skin has its own frames and leaves the native hover script alone")
assert(MainActionBar.BorderArt:GetAlpha()==0 and MultiBar7.BackgroundArt:GetAlpha()==0
    and normal:GetAlpha()==0 and divider:GetAlpha()==0, "The single switch removes stock row art on all bars")
assert(p.actionBarConsole:IsShown() and p.actionBarConsole:GetWidth()>560,
    "One console joins the main row, Character menu and bags")
local console=p.actionBarConsole
assert(console.leftShoulder:GetWidth()==24 and console.rightShoulder:GetWidth()==24)
extra.GetRect=function() return 122,73,36,36 end
p:PositionActionBarArtwork()
assert(console.leftShoulder:GetWidth()>24 and console.rightShoulder:GetWidth()>24
    and console.leftShoulder.texture:find("ActionConsoleContour",1,true),
    "A nearby inset upper row pulls in the cap shoulders")
extra.GetRect=nil
p:PositionActionBarArtwork()
assert(console.leftShoulder:GetWidth()==24 and console.rightShoulder:GetWidth()==24,
    "A detached or hidden upper row restores the regular console edge")
click(p.checks.actionBarBackplate)
assert(not p.actionBarConsole:IsShown() and mainRim:IsShown())
click(p.checks.actionBarBackplate)
assert(p.actionBarConsole:IsShown())
assert(pager:GetAlpha()==.8 and pager.UpButton:IsEnabled() and not next(overrides))
click(p.checks.actionBarPageLock)
assert(pager:GetAlpha()==0 and not pager.UpButton:IsEnabled() and not pager.DownButton:IsEnabled()
    and overrides[nextKey] and overrides.PAD2 and overrides["SHIFT-2"] and not overrides.SPACE)
local oldKey=nextKey
nextKey="CTRL-MOUSEWHEELUP"
p.events.scripts.OnEvent(p.events,"UPDATE_BINDINGS")
assert(not overrides[oldKey] and overrides[nextKey], "The lock tracks changes to page bindings")
click(p.checks.actionBarPageLock)
assert(pager:GetAlpha()==.8 and pager.UpButton:IsEnabled() and pager.DownButton:IsEnabled() and not next(overrides))
local caps=p.actionBarEndcapFrames
assert(not caps[1]:IsShown() and caps[2]:IsShown() and caps[2].x>600,
    "The player-hidden cap stays hidden, and a normally enabled cap renders even if native fit hides its frame and texture")
assert(leftCap.Texture:GetAlpha()==.75 and rightCap.Texture:GetAlpha()==0)
assert(caps[1].icon.texture:find("SettingsBadge",1,true) and caps[2].icon.texture:find("ActionBarSword",1,true))
leftCap.isVisible=true
rightHidden=true
p:PositionActionBarArtwork()
assert(caps[1]:IsShown() and not caps[2]:IsShown() and rightCap.Texture:GetAlpha()==.4)
rightHidden=false
UIParent:SetWidth(645)
p:PositionActionBarArtwork()
assert(caps[2]:IsShown() and caps[2].x+caps[2]:GetWidth()<=645, "The tight dock keeps the ornament inside the screen")
endButton:Hide()
p:PositionActionBarArtwork()
assert(caps[1]:IsShown() and caps[2]:IsShown(), "A narrow occupied subset still gets the ornament")
MainActionBar:Hide()
p:PositionActionBarArtwork()
assert(not caps[1]:IsShown() and not caps[2]:IsShown())
MainActionBar:Show()
InputUtil={IsGamepadUIEnabled=function() return true end}
p:PositionActionBarArtwork()
assert(not caps[1]:IsShown() and not caps[2]:IsShown(), "Native gamepad UI suppresses ornaments")
InputUtil=nil
endButton:Show()
UIParent:SetWidth(1200)
assert(p.actionBarRims[CharacterMicroButton]:IsShown() and p.actionBarRims[KeyRingButton]:IsShown()
    and p.actionBarRims[MainMenuBarBackpackButton]:IsShown())
assert(KeyRingButton.scripts.OnClick==keyringClick and keyringArt:GetAlpha()==.72)
assert(main.scripts.OnClick==originalClick and main.point==originalPoint and main.attributes.action==1)
assert(main.HotKey==original[1] and not main.HotKey:IsShown() and main.HotKey.text=="F"
    and main.cooldown==original[2] and main.cooldown:IsShown() and main.glow==original[3] and main.glow:IsShown())
p.db.reducedMotion=true
click(p.checks.actionBarHotkeys)
click(p.checks.actionBarMacroNames)
assert(main.HotKey:GetAlpha()==0 and extra.HotKey:GetAlpha()==0 and main.Name:GetAlpha()==0 and extra.Name:GetAlpha()==0)
assert(auraRim.light:GetAlpha()==.31 and otherRim.light:GetAlpha()==0)
local hover=true
function main:IsMouseOver() return hover end
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.06)
assert(mainRim.light:GetAlpha()==.65, "Reduced Motion keeps a static hover cue")
hover=false
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.06)
assert(mainRim.light:GetAlpha()==0)
p.db.reducedMotion=false
hover=true
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.06)
assert(mainRim.light:GetAlpha()>0 and mainRim.light:GetAlpha()<.65)
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.07)
assert(mainRim.light:GetAlpha()==.65)
p.db.reducedMotion=true

COMBAT=true
hover=false
xp.SetAlpha=function() error("XP must not edit native alpha in combat") end
xp.EnableMouse=function() error("XP must not edit the native mouse target in combat") end
container:ApplyPendingBarToShow()
p.actionBarLayoutDriver.scripts.OnUpdate(p.actionBarLayoutDriver,.25)
assert(main:IsVisible() and extra:IsVisible() and aura:IsVisible(), "Native bar buttons remain visible in combat")
active=2
p.events.scripts.OnEvent(p.events,"UPDATE_SHAPESHIFT_FORM")
assert(otherRim.light:GetAlpha()==.31 and auraRim.light:GetAlpha()==0)
click(p.checks.actionBarArtwork)
assert(p.actionBarArtworkPending and mainRim:IsShown(), "Artwork changes defer during combat")
COMBAT=false
xp.SetAlpha=nil
xp.EnableMouse=nil
p.events.scripts.OnEvent(p.events,"PLAYER_REGEN_ENABLED")
assert(not p.actionBarArtworkPending and not mainRim:IsShown() and not auraRim:IsShown())
assert(MainActionBar.BorderArt:GetAlpha()==.85 and MultiBar7.BackgroundArt:GetAlpha()==.6
    and normal:GetAlpha()==.8 and leftCap.Texture:GetAlpha()==.75 and rightCap.Texture:GetAlpha()==.4)
assert(extra.HotKey:GetAlpha()==.7 and extra.Name:GetAlpha()==1)
assert(xp:GetAlpha()==.9 and xp:IsMouseEnabled())
click(p.checks.actionBarArtwork)
assert(xpFill.texture=="native-xp" and xpTrim:GetAlpha()==0 and xp:GetAlpha()==0 and not xp:IsMouseEnabled())
xp:UpdateStatusBarTextures(true)
local style=p.experienceBarStyles[xp]
assert(style.view:IsShown() and not style.label:IsShown())
assert(xpFill.texture=="native-rested" and style.earned.last==200 and style.rested.pieces[2]:IsShown()
    and style.rested.last-style.rested.first==80 and style.track.pieces[2].texture:find("ExperienceTrack$",1))
assert(style.rested.pieces[2].points[1][1]=="TOPLEFT" and style.rested.pieces[2].points[2][1]=="BOTTOMLEFT",
    "The rested texture stays aligned inside the bezel without changing progress geometry")
assert(style.rested.pieces[2].point[4]==200 and #style.bubbles==19 and style.bubbles[19].point[4]==380)
assert(style.track.pieces[1]:GetWidth()==7 and style.track.pieces[3]:GetWidth()==7,
    "The end caps are sized from the height of the bar")
assert(style.bezel.pieces[1].texture:find("ExperienceBezel$",1) and style.bezel.pieces[1]:GetWidth()==7
    and style.bezel.pieces[2]:GetWidth()==386 and style.bezel.pieces[3]:GetWidth()==7,
    "The riveted bezel spans the rail and keeps both cap widths fixed")
style.view.scripts.OnEnter(style.view)
assert(style.label:IsShown() and style.label.text=="XP 500 / 1000  (50.0%)" and GameTooltip:IsOwned(style.view))
style.view.scripts.OnLeave(style.view)
assert(not style.label:IsShown() and not GameTooltip:IsShown())
xp.StatusBar:SetWidth(500)
restedBank=900
p.experienceBarEvents.scripts.OnEvent(p.experienceBarEvents,"PLAYER_XP_UPDATE","player")
assert(style.rested.last-style.rested.first==250 and style.rested.pieces[3]:GetWidth()==7 and style.bubbles[19].point[4]==475,
    "Rested XP reaching the level cap uses the rounded right segment")
assert(style.bezel.pieces[2]:GetWidth()==486 and style.bezel.pieces[3]:GetWidth()==7)
restedBank=0
xp:UpdateTick()
assert(not style.rested.pieces[1]:IsShown() and not style.rested.pieces[2]:IsShown()
    and not style.rested.pieces[3]:IsShown())
function UnitXP() return 29492 end
function UnitXPMax() return 167100 end
restedBank=167100
p.experienceBarEvents.scripts.OnEvent(p.experienceBarEvents,"PLAYER_XP_UPDATE","player")
assert(math.abs(style.earned.last-500*29492/167100)<.001 and style.earned.last<100)
assert(style.label.text=="XP 29492 / 167100  (17.6%)")
function UnitXP() return 100 end
xp:UpdateTick()
assert(style.earned.pieces[1]:IsShown() and not style.earned.pieces[2]:IsShown()
    and not style.earned.pieces[3]:IsShown(), "Very low XP clips within the left cap")
p:Command("bars")
local editor=p.actionBarUnlock
local xpMover=editor.movers[p.actionBarExperienceIndex]
assert(xpMover:IsShown() and xpMover.grip.label.text=="Experience")
p.db.actionBarEdgeSnap=false
xpMover.GetCenter=function() return 444,174 end
xpMover.scripts.OnDragStart()
editor.scripts.OnUpdate(editor,.04)
assert(style.view.point[4]==48 and style.view.point[5]==-128 and not p.db.experienceBarPosition,
    "XP moves with the shared snap algorithm, then saves only on drag end")
xpMover.scripts.OnDragStop()
assert(p.db.experienceBarPosition.x==48 and p.db.experienceBarPosition.y==-128)
p:Command("bars")
p:RefreshActionBarArtwork()
assert(style.view.point[4]==48 and style.view.point[5]==-128 and xp:GetAlpha()==0 and not style.label:IsShown())
style.view.scripts.OnEnter(style.view)
assert(style.label:IsShown(), "Details respond to hover at the new view")
style.view.scripts.OnLeave(style.view)
p:ResetExperienceBarPosition()
assert(not p.db.experienceBarPosition and style.view.point[4]==0 and style.view.point[5]==-204)
shown=rep
container:ApplyPendingBarToShow()
assert(xpTrim:GetAlpha()==.75 and rep:GetAlpha()==1 and not style.view:IsShown(),
    "Reputation retains its native trim when XP is not selected")
click(p.checks.actionBarArtwork)
assert(xpFill.texture=="native-rested" and not style.view:IsShown() and xp:GetAlpha()==.9 and xp:IsMouseEnabled())
print("PASS: unified skin, native state and endcaps, XP hover, and shared XP movement.")
