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
queries=0
for _=1,30 do
    NOW=NOW+1/60
    p.events.scripts.OnUpdate(p.events,1/60)
end
check(queries>=2 and queries<=3,"Thirty animation ticks reuse periodic boss identity lookups")
GROUP,RAID,INSTANCE_KIND,INSTANCE_ID=true,false,"party",36
UNITS.target={name="Cookie",guid="Creature-0-1-36-1-645-abc",hostile=true,dead=false}
local cooldownCalls=0
local refreshCooldowns=p.RefreshUsedCooldowns
p.RefreshUsedCooldowns=function(self,...)cooldownCalls=cooldownCalls+1;return refreshCooldowns(self,...)end
p.lastCooldownRefresh=nil
p.events.scripts.OnEvent(p.events,"PLAYER_TARGET_CHANGED")
check(cooldownCalls==1,"A game event refreshes used cooldowns once before the HUD render")
p.RefreshUsedCooldowns=refreshCooldowns
check(p.noteBody.text:find("Cookie"),"Target changes repaint the correct boss plan immediately")
local writes=0
local writeText=p.noteBody.SetText
p.noteBody.SetText=function(self,...)writes=writes+1;return writeText(self,...)end
p:Render(true,NOW)
check(writes==0 and p.noteBody.text:find("Cookie"),"A subsequent animation tick keeps the event snapshot without rewriting text")
p.noteBody.SetText=writeText
UNITS.target={name="Edwin VanCleef",guid="Creature-0-1-36-1-639-abc",hostile=true,dead=false}
p:Command("notes")
check(MESSAGES[#MESSAGES]:find("Edwin VanCleef"),"Explicit note lookup reads the current boss during the animation cache window")
p:Render()
check(p.noteBody.text:find("Edwin VanCleef"),"Direct HUD rendering updates the visible plan during the same cache window")
p.CurrentBossNote=findNote
local player=CreateFrame("Frame",nil,UIParent)
player.enabled=true
p:CreateManaRuleBar(player)
local originalFrames=p.unitFrames
p.unitFrames={player=player}
local visibilityWrites=0
local showBar=player.manaRuleBar.SetShown
player.manaRuleBar.SetShown=function(self,...)visibilityWrites=visibilityWrites+1;return showBar(self,...)end
for _=1,10 do p:RenderManaRule(NOW) end
check(visibilityWrites==0,"Idle five-second-rule bars do not receive repeated visibility writes")
p.unitFrames=originalFrames
local sentinel={};p.gearCache={sentinel=sentinel};p.gearCacheCount=1
p.events.scripts.OnEvent(p.events,"GET_ITEM_INFO_RECEIVED",999999,true)
check(p.gearCache.sentinel==sentinel and p.gearCacheCount==1,"Unrelated asynchronous item arrivals do not flush complete gear results")
local regenReads,spiritReads=0,0
function GetManaRegen()regenReads=regenReads+1;return 20,5 end
function GetManaRegenFromSpirit()spiritReads=spiritReads+1;return 15,0 end
p:ReadGearCharacterStats({talents={}})
check(regenReads==1 and spiritReads==1,"Both regeneration regimes share each native API result")
print("PASS: "..n.." backend audit call-count checks.")
