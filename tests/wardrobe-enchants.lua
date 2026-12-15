local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local reads,links,icons=0,0,0
C_Item.GetItemCount=function()reads=reads+1;return 0 end
C_Item.GetItemIconByID=function(id)icons=icons+1;return id end
function GetInventoryItemLink()links=links+1 end
p:ToggleSettings();p:ToggleWardrobe()
local w=p.wardrobeWindow
check(not w.showEnchants and w.enchantsButton.label.text=="Show enchants","Wardrobe starts with the gear visible")
local expected={{436,6.5,435,62,14,422},{441,8.6,440,63,30,411},{440,8.3,440,63,30,410}}
for index,profile in ipairs(p.bisProfiles)do
    p.db.bisProfile=profile.key;p:RefreshWardrobe(true)
    local e=expected[index]
    check(w.planStats.text=="Completed plan, enchanted: "..e[1].." Defense / "..e[2].."% melee hit","Displayed totals explicitly include enhancements and identify the hit cap")
    check(w.planTarget.text:find(e[3].." Defense",1,true) and w.planTarget.text:find("level "..e[4],1,true),"Dungeon and raid targets use different enemy levels")
    check(w.planRequirements.text:find("Level 60",1,true) and w.planRequirements.text:find("trained Defense 300",1,true)
        and w.planRequirements.text:find("Anticipation 5/5",1,true) and w.planRequirements.text:find("Precision 3/3",1,true),"Full skill and talent assumptions stay visible")
    check(w.planEnchant.text:find("+"..e[5].." Defense",1,true) and w.planEnchant.text:find("without enchants: "..e[6],1,true),"Unenchanted totals cannot masquerade as capped")
end
p.db.bisProfile="budget";p:RefreshWardrobe(true)
local beforeReads,beforeLinks=reads,links
w.enchantsButton.scripts.OnClick()
check(w.showEnchants and w.enchantsButton.label.text=="Show gear","The wardrobe exposes an integrated enhancement view")
check(reads==beforeReads and links==beforeLinks,"Switching views does not rescan bags or equipped gear")
check(w.slots[1].source.text=="+150 Health" and w.slots[1].icon.texture==11642,"Head health suggestion uses its own enhancement artwork")
check(w.slots[2].source.text=="+5 Defense *" and w.slots[6].source.text=="+9 Defense *","Required neck and bracer effects are marked")
check(w.slots[5].enchant.effectID==8490 and not w.slots[5].source.text:find("*",1,true),"The budget chest uses the Stamina/armor kit without claiming extra Defense")
local goal=w.slots[1].itemID
local collected=p.db.bisCollected[goal]
w.slots[1].scripts.OnClick(w.slots[1])
check(p.db.bisCollected[goal]==collected,"An enchant click never changes the gear checklist")
local lines={};GameTooltip.AddLine=function(_,text)lines[#lines+1]=text end
w.slots[2].scripts.OnEnter(w.slots[2])
check(GameTooltip.text=="Deflection" and lines[1]=="+5 Defense" and #lines==3,"Required enchant hover is three short lines")
check(lines[3]=="Required for listed Defense.","The cap requirement is stated on the effect")
p.db.bisProfile="hit";p:RefreshWardrobe(true)
for _,index in ipairs({5,7,9,10})do
    check(w.slots[index].enchant.effectID==8719 and w.slots[index].source.text:find("+4 Defense",1,true),"All four raid kits are visible in their proper slots")
end
check(not w.slots[11].enchant and w.slots[11].source.text=="","No ring enchant is invented")
check(w.slots[15].enchant.optional and not w.slots[15].enchant.defense,"The weapon suggestion is optional and not required for a cap")
beforeReads,beforeLinks=reads,links;local beforeIcons=icons
COMBAT=true;w.enchantsButton.scripts.OnClick();w.enchantsButton.scripts.OnClick()
check(reads==beforeReads and links==beforeLinks and icons==beforeIcons,"Combat view changes use cached data without item or inventory reads")
COMBAT=false;w.enchantsButton.scripts.OnClick()
check(not w.showEnchants and w.slots[1].label.text=="Gyth's Skull","Returning to gear restores the revised goal cards")
-- Collection feedback should survive every motion opt-out and never replay on opening.
local function setCollected(profile,done)
    for _,id in ipairs(profile.ids) do p.db.bisCollected[id]=true end
    if not done then p.db.bisCollected[profile.ids[1]]=nil end
end
local function frameAfter(seconds)
    NOW=NOW+seconds;w.scripts.OnUpdate(w,seconds)
end
local profile=p:FarmProfile()
p.db.effects=true;p.db.stateAnimations=true;p.db.reducedMotion=false
setCollected(profile,false);p:RefreshWardrobe(false)
setCollected(profile,true);p:RefreshWardrobe(false)
check(w.progress.text:find("Plan complete",1,true) and w.glintStarted,"Observed completion shows the static crest and starts one glint")
local started=w.glintStarted
frameAfter(.2);check(w.completionGlint.alpha>0,"The completion glint changes opacity without moving the crest")
p:RefreshWardrobe(false);check(w.glintStarted==started,"A repeated ownership refresh cannot restart the glint")
frameAfter(.25);check(not w.glintStarted and w.completionGlint.alpha==0,"The one-shot glint ends")
w.scripts.OnShow(w);check(not w.glintStarted,"Reopening a complete plan cannot replay it")
for _,choice in ipairs({{"reducedMotion",true},{"effects",false},{"stateAnimations",false}}) do
    local field=choice[1];local previous=p.db[field];p.db[field]=choice[2]
    w.glintStarted=NOW;frameAfter(.1)
    check(not w.glintStarted and w.completionGlint.alpha==0 and w.completionCrest.alpha==1,
        "The static completion crest remains visible with "..field.."="..tostring(choice[2]))
    p.db[field]=previous
end
p.db.bisProfile="allin";setCollected(p:FarmProfile(),true);p:RefreshWardrobe(false)
check(not w.glintStarted and w.progress.text:find("Plan complete",1,true),"Changing to an already complete plan is static")
p.db.farmList=false;w.enchantsButton.scripts.OnClick()
check(not w.slots[1].itemID and not w.slots[1].enchant and not w.model:IsShown(),"Disabling the wardrobe clears both gear and enhancement content")
check(#p.timerKeys==5 and #p.statusSpecs==5 and #MARKS==0 and #SENT_CHAT==0,"Enhancement planning adds no combat icons or game actions")
print("PASS: "..n.." wardrobe enhancement and cap-clarity checks.")
