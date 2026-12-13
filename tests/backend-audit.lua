local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
p:ToggleSettings();p.settings:Hide()
local row=p.toggleRows[1];local before=row.knob.point
p:TickSettings(.1)
check(row.knob.point==before,"Closed settings do not rewrite animated control anchors")
p.settings:Show();p:SelectSettingsPage("gear");p:SelectGearView("options")
local mutations=0
for _,control in ipairs(p.toggleRows)do
    local setPoint=control.knob.SetPoint
    control.knob.SetPoint=function(knob,...)mutations=mutations+1;return setPoint(knob,...)end
end
p:TickSettings(.1)
check(mutations==5,"Only the five visible gear controls animate, not every settings page")
local findNote=p.CurrentBossNote;local queries=0
p.CurrentBossNote=function(self)queries=queries+1;return findNote(self)end
p:Render()
check(queries==1,"A HUD render queries the boss plan once, not separately for activity and notes")
p.CurrentBossNote=findNote
local sentinel={};p.gearCache={sentinel=sentinel};p.gearCacheCount=1
p.events.scripts.OnEvent(p.events,"GET_ITEM_INFO_RECEIVED",999999,true)
check(p.gearCache.sentinel==sentinel and p.gearCacheCount==1,"Unrelated asynchronous item arrivals do not flush complete gear results")
local regenReads,spiritReads=0,0
function GetManaRegen()regenReads=regenReads+1;return 20,5 end
function GetManaRegenFromSpirit()spiritReads=spiritReads+1;return 15,0 end
p:ReadGearCharacterStats({talents={}})
check(regenReads==1 and spiritReads==1,"Both regeneration regimes share each native API result")
print("PASS: "..n.." backend audit call-count checks.")
