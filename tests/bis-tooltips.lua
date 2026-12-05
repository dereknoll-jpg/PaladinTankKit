local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local callback
TooltipDataProcessor={AddTooltipPostCall=function(_,fn)callback=fn end};Enum={TooltipDataType={Item=0}}
GameTooltip.lines={}
function GameTooltip:AddLine(line,r,g,b,wrap)self.lines[#self.lines+1]={text=line,r=r,g=g,b=b,wrap=wrap}end
function GameTooltip:HookScript(name,fn)self.scripts[name]=fn end
local reads=0
function p:ReadGearItem()reads=reads+1;return nil end
p.gearHooksInstalled=nil;p:InstallGearTooltips()
local function hover(link,id)
    GameTooltip.lines={};GameTooltip.scripts.OnTooltipCleared(GameTooltip)
    callback(GameTooltip,{hyperlink=link,id=id})
    return GameTooltip.lines[1] and GameTooltip.lines[1].text or ""
end
local counts={16,17,17,17};local unique={};local memberships=0
for i,profile in ipairs(p.bisProfiles)do
    check(#profile.ids==counts[i],"Every requested setup has its verified number of items")
    local seen={}
    for _,id in ipairs(profile.ids)do
        check(not seen[id],"No duplicate item in a setup");seen[id]=true;unique[id]=true;memberships=memberships+1
        check(hover("item:"..id):find(profile.label,1,true),"Every listed ID shows its own setup label")
    end
end
local total=0;for _ in pairs(unique)do total=total+1 end
check(total==34 and memberships==67,"Catalog covers 34 exact items and 67 profile memberships")
check(hover("item:272438"):find("Farm (No Gold) / Realistic / Tier 0.5 / Max Threat & Damage",1,true),"Shared items show all applicable categories on one appended line")
check(#GameTooltip.lines==1 and GameTooltip.lines[1].r==1 and GameTooltip.lines[1].g==.82 and GameTooltip.lines[1].wrap,"BiS adds one gold, wrapping line")
local before=#GameTooltip.lines;callback(GameTooltip,{hyperlink="item:272438"})
check(#GameTooltip.lines==before,"Repeated native callbacks never duplicate the badge")
check(hover("|cff0070dd|Hitem:226971:0:0:0:0:0:0:0:60|h[Soulforge Belt]|h|r"):find("Realistic",1,true),"Full item links retain exact Forever variant identity")
check(hover("item:226986")=="","A differently named Soulforge waist variant is not silently substituted")
check(hover("item:22086")=="","Classic same-name belt is not mislabeled as the selected Forever variant")
check(hover("item:272437")=="","Method's alternative trinket is not mislabeled as a Progress-profile member")
check(hover(nil,250599):find("Max Threat & Damage",1,true),"Native tooltip item ID works before a full link is cached")
check(hover("item:999999",250599)=="","An explicit link takes precedence over a stale numeric ID")
check(hover(SECRET,SECRET)=="","Unreadable IDs and links produce no secret operations or invented label")
p.db.gearAdvice=false;reads=0
check(hover("item:22411"):find("Farm",1,true) and reads==0,"BiS works independently of comparison data and its display switch")
p.db.bisHighlights=false;check(hover("item:22411")=="","Gold highlights can be disabled")
p.db.bisHighlights=true;COMBAT=true;reads=0
check(hover("item:22411"):find("Farm",1,true) and reads==0,"Combat uses only the static lookup, without reading item stats")
COMBAT=false;BUILD_VERSION="1.60.2";check(hover("item:22411")=="","Catalog is gated to Forever 1.60.1")
BUILD_VERSION="1.60.1";p.isPaladin=false;check(hover("item:22411")=="","Other classes get no Paladin badge")
p.isPaladin=true;p.db.enabled=false;check(hover("item:22411")=="","Master disable suppresses BiS")
p.db.enabled=true
local other={AddLine=function()error("Unapproved tooltip modified")end};p:AddBisTooltip(other,"item:22411")
check(true,"Unrelated tooltips are untouched")
p:ToggleSettings();p:SelectSettingsPage("gear")
check(p.checks.bisHighlights and p.settingsPages.gear:IsShown(),"Gear page exposes the independent BiS toggle")
check(#MARKS==0 and #SENT_CHAT==0,"BiS never changes marking, equips or party chat")
print("PASS: "..n.." pre-raid BiS catalog and tooltip checks.")
