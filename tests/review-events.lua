local p=TEST_NS
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
assert(p.events.events.PLAYER_REGEN_ENABLED,"Combat initialization must keep its recovery event")
assert(not p.skull and not p.rescueButton,"Wait for combat to end before building secure controls")
COMBAT=false
event("PLAYER_REGEN_ENABLED")
assert(p.events.scripts.OnUpdate and p.frame,"First combat exit starts the update driver and HUD")
for _,button in ipairs({p.skull,p.cross,p.rescueButton}) do
    button.scripts.OnClick(button,"LeftButton",false)
    assert(button.templateClicks==1,"A secure click reaches the inherited dispatcher exactly once")
end
assert(#MARKS==0,"The inert dispatcher never performs a game action")
local counts={}
for _,name in ipairs({"RefreshAuras","Render","UpdateEncounterCue"}) do
    local original=p[name]
    counts[name]=0
    p[name]=function(self,...)
        counts[name]=counts[name]+1
        return original(self,...)
    end
end
for i=1,100 do event("UNIT_SPELLCAST_SUCCEEDED","party1","cast"..i,20271) end
assert(counts.RefreshAuras==0 and counts.Render==0 and counts.UpdateEncounterCue==0,
    "Party casts must leave the player aura, HUD and encounter paths idle")
event("UNIT_SPELLCAST_SUCCEEDED","player","player-cast",20271)
assert(counts.RefreshAuras>0 or counts.Render>0,"Player casts still update the tracker")
print("PASS: combat initialization, secure dispatch and foreign cast isolation")
