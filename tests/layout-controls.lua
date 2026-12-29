local p=TEST_NS
local function click(button) button.scripts.OnClick(button,"LeftButton") end
ClickCastFrames={}

p:ToggleSettings()
p:SelectSettingsPage("frames")
click(p.unitFramePreviewShortcut)
assert(p.unitFramePreviewLayout=="solo" and p.unitFrameLayoutButtons.solo.selected)
assert(p.unitFramePreviewToolbar:IsShown() and p.unitFrameSamples.player:IsShown())
click(p.unitFramePreviewShortcut)
assert(not p.settings:IsShown() and p.unitFramePreviewToolbar:IsVisible(), "The toolbar remains usable with settings hidden")

click(p.unitFrameLayoutButtons.party)
assert(p.unitFrameSamples.party4:IsShown() and p.unitFrameLayoutButtons.party.selected)
local snap=p.db.snapToGrid
click(p.unitFramePreviewSnap)
assert(p.db.snapToGrid~=snap)
click(p.unitFrameLayoutButtons["40"])
assert(p.unitFrameRaidSamples.raid40:IsShown() and not p.unitFrameSamples.party4:IsShown())
click(p.unitFrameLayoutButtons["20"])
assert(not p.unitFrameRaidSamples.raid40:IsShown() and p.unitFrameRaidSamples.raid20:IsShown())
click(p.unitFramePreviewSettings)
assert(p.settings:IsShown() and p.settingsPage=="raidFrames", "Open the settings for the selected preview")
local solo,party={x=10,y=20},{x=30,y=40}
p.db.unitFramePositions={player=solo,party1=party}
p.db.unitFramePartyPosition={x=40,y=50}
p:ResetUnitFramePositions("solo")
assert(not p.db.unitFramePositions.player and p.db.unitFramePositions.party1==party and p.db.unitFramePartyPosition)
assert(not ClickCastFrames[p.unitFrameSamples.player], "Sample cards never register with Clique")

COMBAT=true
p.unitFrameEvents.scripts.OnEvent(p.unitFrameEvents,"PLAYER_REGEN_DISABLED")
assert(not p.unitFramePreview and not p.unitFramePreviewToolbar:IsShown(), "Combat closes the preview and toolbar")
COMBAT=false
print("PASS: layout switching, snap, scoped resets and preview dismissal.")
