local kit,total=TEST_NS,0
local function check(condition,message)
    assert(condition,message)
    total=total+1
end
local function press(button) button.scripts.OnClick(button,"LeftButton") end
local function toggle(key) press(assert(kit.checks[key],key)) end

SlashCmdList.PALADINTANKKIT("settings")
press(kit.settingsTabs.frames)
for _,key in ipairs({"unitFramePlayer","unitFrameTarget","unitFrameTargetTarget","unitFrameParty","unitFrameRaid"}) do
    toggle(key)
end
check(kit.db.unitFrameArtwork and kit.checks.unitFrameArtwork,"Artwork is enabled by default with a real Settings control")
local artwork=kit.checks.unitFrameArtwork
check(kit.settings:GetWidth()==660 and kit.settings:GetHeight()==540 and artwork.settingsGlaze and artwork.settingsBevel
    and artwork.track.texture:find("SettingsSwitchTrack",1,true) and artwork.knob.texture:find("SettingsSwitchKnob",1,true),
    "The restyled compact Settings window uses its own button, bevel and switch textures")
for _,key in ipairs({"unitFramePlayer","unitFrameTarget","unitFrameTargetTarget"}) do
    local card,cast=kit.checks[key],kit.checks[key.."Cast"]
    check(card:GetParent()==cast:GetParent() and card.point[3]==cast.point[3]
        and card.point[2]+card:GetWidth()<cast.point[2] and cast.point[2]+cast:GetWidth()<=440,
        "The cast option fits alongside its matching frame option, "..key)
end
check(kit.settingsTabs.frames.selectionMark:IsShown() and kit.unitFrameTabs.frames.selectionMark:IsShown(),
    "The active sidebar section and Solo tab both retain a visible selection mark")
kit.db.reducedMotion=true
kit:TickSettings(.016)
check(artwork.knob.point[4]==18,"The enabled artwork switch parks on the right under Reduced Motion")

local function hasArt(card,shown)
    local chassis,clasp=0,false
    for _,texture in ipairs(card.artwork) do
        check(texture:IsShown()==shown,"Artwork visibility follows the preference for "..card.spec.unit)
        if texture.texture:find("UnitArmorChassis",1,true) then chassis=chassis+1 end
        clasp=clasp or texture.texture:find("UnitArmorClasp",1,true)
    end
    check(chassis==3 and (not not clasp)==not card.spec.raid,
        "The forged chassis and its appropriate clasp exist for "..card.spec.unit)
    local left,center,right=unpack(card.armorChassis)
    local _,leftAnchor=center:GetPoint(1)
    local _,rightAnchor=center:GetPoint(2)
    check(leftAnchor==left and rightAnchor==right and left:GetWidth()==right:GetWidth()
        and not center:GetParent():IsMouseEnabled(),
        "Fixed shoulders and stretchable rails sit on a click-through ornament for "..card.spec.unit)
    if shown then check(card.identityStrip.texture:find("UnitArmorNameplate",1,true),"Armor identity plate is visible") end
end

local live=kit.unitFrames
for _,unit in ipairs({"player","target","targettarget","party4","raid40"}) do
    hasArt(live[unit],true)
    check(ClickCastFrames[live[unit]]==true,"Artwork preserves live click registration for "..unit)
end
local player=live.player
local playerX,playerY=player.point[4],player.point[5]
local health,power,name,heal,mana=player.health,player.power,player.nameLabel,player.incomingHeal,player.pendingMana
local width,height=player:GetWidth(),player:GetHeight()

press(kit.unitFrameTabs.frames)
press(kit.soloFramePreviewButton)
local sample=kit.unitFrameSamples.player
hasArt(sample,true)
check(not ClickCastFrames[sample] and kit.settings:IsShown(),"Solo artwork samples remain input-safe while Settings stays open")
toggle("unitFrameArtwork")
check(artwork.knob.point[4]==2,"The disabled artwork switch parks on the left under Reduced Motion")
hasArt(live.player,false);hasArt(live.raid40,false);hasArt(sample,false)
check(player.health==health and player.power==power and player.nameLabel==name
    and player.incomingHeal==heal and player.pendingMana==mana and player:GetWidth()==width and player:GetHeight()==height
    and player.point[4]==playerX and player.point[5]==playerY and ClickCastFrames[player],
    "Disabling artwork preserves unit geometry, labels, prediction surfaces and Clique registration")

press(kit.unitFrameTabs.partyFrames)
press(kit.unitFramePreviewButton)
hasArt(kit.unitFrameSamples.party4,false)
press(kit.unitFrameTabs.raidFrames)
press(kit.raidPreviewButtons["40"])
local raidSample=kit.unitFrameRaidSamples.raid40
hasArt(raidSample,false)
check(kit.unitFramePreviewLayout=="40" and not ClickCastFrames[raidSample],
    "The artwork switch applies to lazily created 40-player samples without registering them with Clique")
toggle("unitFrameArtwork")
hasArt(raidSample,true);hasArt(sample,true);hasArt(live.party4,true)
check(kit.unitFramePreviewLayout=="40" and kit.settings:IsShown(),
    "Changing artwork updates the visible raid preview without closing it or Settings")
press(kit.settingsTabs.gear)
check(kit.settings:GetWidth()==900 and kit.settings:GetHeight()==740 and not kit.unitFrameNav:IsShown(),
    "The Gear page still expands and does not inherit the unit-frame subnavigation")

print("PASS: "..total.." frame artwork, appearance setting and interaction checks.")
