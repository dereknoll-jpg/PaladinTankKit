local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function mob(name,id)return {guid="Creature-0-1-36-1-"..id.."-abc",name=name,hostile=true,dead=false}end
local function render()p:UpdateEncounterCue();p:Render()end
GROUP,RAID,COMBAT,INSTANCE_KIND,INSTANCE_ID=true,false,false,"party",36
UNITS={target=mob("Edwin VanCleef",639)};p.db.effects=false
render()
check(p.notesOpen and p.notesCard:IsShown(),"Targeting a supported boss opens its plan by default, before combat")
check(p.noteShareButton.label.text=="Share party" and p.noteBody.text:find("Blackguards"),"The visible plan identifies the encounter and explicit party-share action")
check(#SENT_CHAT==0,"Opening a boss plan never automatically posts chat")
p.noteCloseButton.scripts.OnClick();render()
check(not p.notesCard:IsShown(),"Closing a plan remains respected on subsequent frames")
UNITS.target=mob("Cookie",645);render()
check(p.notesCard:IsShown() and p.noteBody.text:find("Cookie"),"Selecting a different supported boss opens its own plan")
NOW=NOW+20;INSTANCE_GROUP=true;p.noteShareButton.scripts.OnClick()
check(#SENT_CHAT==1 and SENT_CHAT[1][2]=="PARTY","Share party uses PARTY even when the instance-group flag is set")
p.noteShareButton.scripts.OnClick();check(#SENT_CHAT==1,"Share action remains rate-limited")
UNITS.target=mob("Edwin VanCleef",639);UNITS.target.guid=SECRET;render()
check(p.notesCard:IsShown() and p:CurrentBossNote().name=="Edwin VanCleef","A readable boss name can reveal a static plan without a readable GUID")
check(p.encounterCue==nil,"Name-only static notes never manufacture identity-dependent live cues")
UNITS.target=mob("Unknown boss",999999);render()
check(not p.notesCard:IsShown() and not p.notesButton:IsShown(),"Unsupported targets receive no invented notes")
p.db.autoOpenNotes=false;UNITS.target=mob("Edwin VanCleef",639);render()
check(not p.notesOpen and not p.notesCard:IsShown() and p.notesButton:IsShown(),"Automatic plan opening can be disabled independently")
p.notesButton.scripts.OnClick();render();check(p.notesCard:IsShown(),"Manual opening still works with auto-open disabled")
p.db.bossNotes=false;render();check(not p.notesCard:IsShown(),"Boss notes master switch suppresses the expanded plan")
p.db.bossNotes=true;p.db.autoOpenNotes=true;p.preview=true;p.previewStart=NOW;render()
check(not p.notesOpen,"Preview does not auto-open a real boss plan")
NOW=NOW+20;p:ShareBossNote();check(#SENT_CHAT==1,"Preview never posts its sample plan")
p.preview=false;INSTANCE_KIND="raid";RAID=true;render()
check(not p.notesCard:IsShown(),"Dungeon plans remain disabled in raids")
check(#MARKS==0,"More discoverable notes never apply markers")
print("PASS: "..n.." boss-plan discovery, independent settings and party-share checks.")
