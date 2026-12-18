local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function event(name,...)p.events.scripts.OnEvent(p.events,name,...)end
local counts,reads={},0
C_Item.GetItemCount=function(id)reads=reads+1;return counts[id] or 0 end
function GetInventoryItemLink(_,slot)if slot==16 then return "item:18048"end end
for _,profile in ipairs(p.bisProfiles)do
    for _,id in ipairs(profile.ids)do check(p.bisItems[id] and p.bisItems[id][2]~="","Every profile item has a display name and source")end
end
event("BAG_UPDATE_DELAYED");check(reads==0,"Closed settings never scan checklist inventory")
p:ToggleSettings();p:SelectSettingsPage("gear");p:SelectGearView("collection")
check(p.db.bisCollected[18048] and reads==16,"Opening Farm scans only its selected 16-piece setup and detects equipped gear")
local first=p.farmRows[1];local before=reads
first.scripts.OnClick(first)
check(p.db.bisCollected[first.itemID] and reads==before,"Checking a piece only repaints cached data")
first.scripts.OnClick(first)
check(not p.db.bisCollected[first.itemID],"Manual uncheck is possible")
p.farmNext.scripts.OnClick(p.farmNext)
check(p.farmPage==2 and reads==before,"Pagination performs no inventory scan")
counts[12952]=1;event("BAG_UPDATE_DELAYED")
check(p.db.bisCollected[12952],"Bag updates discover newly owned revised pieces while the page is visible")
p:SelectSettingsPage("general");before=reads;event("BAG_UPDATE_DELAYED")
check(reads==before,"Other settings pages do not trigger farm scans")
p:SelectSettingsPage("gear");p.farmProfileButton.scripts.OnClick(p.farmProfileButton)
check(p.db.bisProfile=="hit" and p.farmPage==1,"Selecting the next gear plan resets pagination")
COMBAT=true;before=reads;counts[275736]=1;event("BAG_UPDATE_DELAYED")
check(reads==before and not p.db.bisCollected[275736] and p.farmStatus.text:find("after combat",1,true),"Combat retains the snapshot and states when it will refresh")
COMBAT=false;event("PLAYER_REGEN_ENABLED")
check(p.db.bisCollected[275736] and reads>before,"Queued ownership refreshes after combat")
counts[19321]=SECRET;p.db.bisCollected[19321]=nil;event("BAG_UPDATE_DELAYED")
check(not p.db.bisCollected[19321],"Secret item counts never check off missing gear")
p.db.farmList=false;before=reads;event("BAG_UPDATE_DELAYED")
check(reads==before and not p.farmRows[1]:IsShown(),"Farm-list switch hides content and stops scans")
p.db.farmList=true;BUILD_VERSION="1.60.2";p:RefreshFarmList()
check(not p.farmRows[1]:IsShown(),"Farm data is gated to the supported Forever version")
BUILD_VERSION="1.60.1";p:RefreshFarmList();p.farmPage=3;p:RefreshFarmListDisplay()
check(p.farmRows[5].itemID and not p.farmRows[6]:IsShown(),"The revised 17-piece plan ends with five rows")
before=reads;p:TickSettings(.016);p:TickSettings(.016);p:Render()
check(reads==before,"Animation ticks never rescan inventory")
check(#MARKS==0 and #SENT_CHAT==0,"Farm list has no marking or chat side effects")
print("PASS: "..n.." farm-list coverage, ownership and event-efficiency checks.")
