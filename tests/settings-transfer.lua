local p=TEST_NS
for _,key in ipairs({"actionBarArtwork","unitFrameArtwork","unitFramePlayer","unitFrameTarget","unitFrameTargetTarget",
    "unitFrameParty","unitFrameRaid","unitFramePartyActions","unitFrameManaRule","showDI","reducedMotion","castBarStyle"}) do
    assert(p.db[key]==true,key.." is on for fresh profiles")
end
assert(not p.db.unitFrameBoP and not p.db.unitFrameFreedom and not p.db.unitFrameLayOnHands and not p.db.unitFrameRaidActions)
assert(p.db.unitFrameDivineProtection==false and p.db.unitFrameCleanse==false)
assert(p.db.unitFrameRaidSort=="role" and p.db.unitFrameAuraLimit==8 and p.db.unitFramePartyPosition.y==-360)
assert(p.db.unitFrameRaidPositions["20"].anchor.x<-1185 and p.db.customActionBarLayouts.MultiBar7.shown==false)
local native={PROXY_SHOW_ACTIONBAR_2=false}
Settings={GetValue=function(key) return native[key] end,SetValue=function(key,value) native[key]=value end}
assert(p.db.starterNativeBars and not p:ApplyStarterBarVisibility() and not native.PROXY_SHOW_ACTIONBAR_2)
for index=3,8 do native["PROXY_SHOW_ACTIONBAR_"..index]=false end
native.PROXY_SHOW_ACTIONBAR_8=true
COMBAT=true
assert(not p:ApplyStarterBarVisibility() and not native.PROXY_SHOW_ACTIONBAR_2)
COMBAT=false
p.events.scripts.OnEvent(p.events,"PLAYER_REGEN_ENABLED")
assert(not p.db.starterNativeBars and native.PROXY_SHOW_ACTIONBAR_2 and not native.PROXY_SHOW_ACTIONBAR_8)
assert(p:CustomActionBarValue(8,"shown")==false,"The starter preset keeps Bar 8 hidden through WoW's toggle")
local starterFields={}
for key,value in p.starterSettingsString:gmatch("([%w_.]+)=([^;]*)") do starterFields[key]=value end
starterFields["nativeBars.PROXY_SHOW_ACTIONBAR_8"]="0"
starterFields.unitFrameDivineProtection,starterFields.unitFrameCleanse="0","0"
for key,value in p:ExportSettingsString():gmatch("([%w_.]+)=([^;]*)") do
    local expected=starterFields[key]
    -- The mock and WoW can format the same floating-point coordinate with different final digits.
    assert(value==expected or (expected and key:match("%.[xy]$") and tonumber(value)==tonumber(expected)),key)
    starterFields[key]=nil
end
assert(not next(starterFields),"The fresh profile exports every field from the supplied preset")
local oldWidth,oldHeight=UIParent:GetWidth(),UIParent:GetHeight()
UIParent:SetSize(1280,720)
for _,layout in ipairs({"20","40"}) do
    p:LayoutRaidFrames({},layout,{},function(_,x,y,scale)
        local halfGrid=(116*4+4*3)*scale/2
        assert(x-halfGrid>=-640 and x+halfGrid<=640 and math.abs(y)<=360,
            "The preset raid anchor fits a narrower screen")
    end)
end
UIParent:SetSize(oldWidth,oldHeight)
native.PROXY_SHOW_ACTIONBAR_2=false
assert(not p:ApplyStarterBarVisibility() and not native.PROXY_SHOW_ACTIONBAR_2,"Native bar defaults are only applied once")

p.db.actionBarArtwork=false
p.db.unitFrameParty=false
p.db.unitFrameDivineProtection,p.db.unitFrameCleanse=true,true
p.db.diPreferred="Test Player;= ©"
p.db.position=nil
p.db.customActionBarLayouts={MainActionBar={x=72.25,y=-93,count=8,shown=false}}
p.db.experienceBarPosition={x=0,y=-220}
p.db.unitFrameRaidPositions["40"].raid40={x=26,y=-78,scale=.8}
local exported=p:ExportSettingsString()
assert(exported==p:ExportSettingsString())
p.db.unitFrameParty=true
p.db.actionBarArtwork=true
p.db.position={x=130,y=0,space="UIParent"}
p.db.bisCollected[1234]=true
native.PROXY_SHOW_ACTIONBAR_2=true
native.PROXY_SHOW_ACTIONBAR_3=false
assert(not p:ImportSettingsString(exported..";enabled=0") and p.db.enabled)
assert(not p:ImportSettingsString(exported:gsub("experienceBarPosition.x=0;","")))
COMBAT=true
assert(not p:ImportSettingsString(exported) and native.PROXY_SHOW_ACTIONBAR_2)
COMBAT=false
local setValue=Settings.SetValue
Settings.SetValue=function(key,value)
    if key=="PROXY_SHOW_ACTIONBAR_2" then error("Fixture: native setting unavailable") end
    setValue(key,value)
end
assert(not p:ImportSettingsString(exported) and not native.PROXY_SHOW_ACTIONBAR_3 and p.db.actionBarArtwork)
Settings.SetValue=setValue
assert(p:ImportSettingsString("  "..exported.."\n"))
assert(not p.db.actionBarArtwork and not p.db.unitFrameParty and p.db.diPreferred=="Test Player;= ©")
assert(p.db.customActionBarLayouts.MainActionBar.x==72.25 and p.db.customActionBarLayouts.MainActionBar.shown==false)
assert(p.db.experienceBarPosition.y==-220 and p.db.unitFrameRaidPositions["40"].raid40.scale==.8)
assert(not native.PROXY_SHOW_ACTIONBAR_2 and native.PROXY_SHOW_ACTIONBAR_3)
assert(p.db.position==nil and p.db.bisCollected[1234])
assert(p:ExportSettingsString()==exported)
assert(p.db.unitFrameDivineProtection and p.db.unitFrameCleanse)
local oldExport=exported:gsub(";unitFrameDivineProtection=1",""):gsub(";unitFrameCleanse=1","")
assert(p:ImportSettingsString(oldExport) and p.db.unitFrameDivineProtection==false and p.db.unitFrameCleanse==false,
    "Older settings strings keep both newer emergency actions off")
print("PASS: fresh settings, transfer round trip, native visibility, malformed input and combat safeguards.")
