local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local reads,links=0,0
function GetInventoryItemLink(_,slot)links=links+1;if slot==1 then return "item:11746"end end
C_Item.GetItemCount=function(id)reads=reads+1;return id==275736 and 1 or 0 end
C_Item.GetItemInfo=function()return "Equipped Helm"end
C_Item.GetItemIconByID=function(id)return id end
p:ToggleSettings()
check(p.settingsPage=="appearance" and p.settingsTabs.appearance.point[3]>p.settingsTabs.frames.point[3]
    and p.settingsTabs.frames.point[3]>p.settingsTabs.general.point[3]
    and p.settingsTabs.general.point[3]>p.settingsTabs.gear.point[3] and not p.settingsTabs.farm,
    "Settings opens to Appearance, with Unit frames, Reminders and Gear next")
p:SelectSettingsPage("gear");p.gearTabs.collection.scripts.OnClick()
check(p.gearCollection:IsVisible() and not p.wardrobeWindow:IsVisible(),"Collection lives under the shared Gear tab")
local beforeReads,beforeLinks=reads,links
p:ToggleWardrobe()
check(p.wardrobeWindow:IsShown() and #p.wardrobeWindow.slots==17,"Wardrobe opens with all equipment positions")
check(p.wardrobeWindow.parent==p.settingsPages.gear and p.settingsPage=="gear" and p.settings:IsShown(),"Wardrobe is embedded in Gear advice, not a separate window")
check(not p.wardrobeWindow.scripts.OnDragStart,"Embedded wardrobe has no independent drag surface")
check(reads==beforeReads and links==beforeLinks,"Opening wardrobe shares the farm ownership/equipment snapshot")
check(p.wardrobeWindow.slots[1].itemID==12952 and p.wardrobeWindow.slots[1].equippedName=="Equipped Helm","Revised goal and equipped item remain distinct")
check(p.wardrobeWindow.slots[1].icon.texture==12952,"Native item artwork is shown")
local tooltipLink
GameTooltip.SetHyperlink=function(_,link)tooltipLink=link end
p.wardrobeWindow.slots[1].scripts.OnEnter(p.wardrobeWindow.slots[1])
check(tooltipLink=="item:12952","Goal hover uses the native item tooltip so the existing upgrade hooks can participate")
check(p.wardrobeWindow.progress.text:find("1 / 16",1,true),"An equipped item outside the revised plan does not count as collected goal gear")
local row=p.wardrobeWindow.slots[3]
row.scripts.OnClick(row)
check(p.db.bisCollected[row.itemID] and reads==beforeReads and links==beforeLinks,"Manual collection changes repaint without scanning")
for _,profile in ipairs(p.bisProfiles)do
    p.db.bisProfile=profile.key;p:RefreshWardrobe(true)
    for index,id in ipairs(profile.ids)do check(p.wardrobeWindow.slots[index].itemID==id,"All profile goals map to the correct slot")end
end
p.wardrobeWindow.modelButton.scripts.OnClick()
check(not p.db.wardrobe and not p.wardrobeWindow.model:IsShown(),"Character model is optional")
beforeReads,beforeLinks=reads,links
COMBAT=true;p.bisOwnership=nil;p:RefreshWardrobe(true)
check(reads==beforeReads and links==beforeLinks and p.wardrobeWindow.progress.text:find("snapshot",1,true),"Combat uses saved wardrobe data without inventory reads")
COMBAT=false
p.db.effects=false;p.wardrobeWindow.scripts.OnUpdate(p.wardrobeWindow,.1)
check(p.wardrobeWindow.alpha==1,"Effects-off leaves the wardrobe fully readable")
row.hovered=true;row.glow:SetAlpha(.5);p.wardrobeWindow.scripts.OnUpdate(p.wardrobeWindow,.1)
check(row.glow.alpha==0,"Effects-off also clears hover lighting")
p.db.effects=true;p.db.reducedMotion=true;p.wardrobeWindow.scripts.OnUpdate(p.wardrobeWindow,.1)
check(p.wardrobeWindow.alpha==1,"Reduced Motion disables entrance motion")
p.wardrobeWindow:Hide();beforeReads,beforeLinks=reads,links;p:RefreshWardrobe(true)
check(reads==beforeReads and links==beforeLinks,"Closed wardrobe never scans inventory")
p:ToggleWardrobe();p:SelectGearView("options")
check(p.gearOptions:IsShown() and not p.wardrobeWindow:IsShown(),"Gear options and wardrobe share the same section without overlap")
p:SelectSettingsPage("general")
check(not p.wardrobeWindow:IsShown() and p.settings.width==660,"Leaving Gear advice restores the compact settings layout")
p.settings:Hide();p:ToggleSettings()
check(p.settingsPage=="general" and not p.wardrobeWindow:IsShown(),"Reopening returns to the last settings page")
p:ToggleWardrobe()
check(p.settingsPage=="gear" and p.gearView=="wardrobe" and p.wardrobeWindow:IsShown(),"Direct Wardrobe command still opens the embedded wardrobe")
check(#p.bisProfiles==3 and p:FarmProfile().key=="allin","Three gear plans retain the chosen profile when the wardrobe reopens")
p.db.farmList=false;p:RefreshWardrobe(false);p:ToggleWardrobe()
check(not p.wardrobeWindow.model:IsShown() and not p.wardrobeWindow.slots[1].itemID,"The farm-list switch clears goals and the character preview")
check(#p.timerKeys==5 and #p.statusSpecs==5 and #MARKS==0 and #SENT_CHAT==0,"Wardrobe adds no combat tracker, marker or chat traffic")
print("PASS: "..n.." wardrobe and shared-inventory checks.")
