local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function refresh()p:RefreshAuras();return p:Warnings()end
HELPFUL={{spellId=25780,name="Righteous Fury",expirationTime=0}}
PALADIN_FORMS={{active=true,spellID=7294}};KNOWN[7294]=true
p.db.preferredAura="retribution"
check(refresh()=="","Chosen Retribution is accepted as intentional")
PALADIN_FORMS[1].active=false
check(refresh()=="Missing: Retribution Aura","Missing reminder uses the chosen aura name")
UNITS.party1={guid="Paladin-other",class="PALADIN"};KNOWN[10299]=true
HELPFUL[2]={spellId=10299,name="Retribution Aura",sourceUnit="party1",expirationTime=0}
check(refresh()=="","Equal-rank received Retribution prevents overlapping")
HELPFUL[2].spellId=7294
check(refresh()=="Missing: Retribution Aura","Lower rank cannot cover the chosen assignment")
HELPFUL[2].spellId=10301
check(refresh()=="","Higher rank covers the assignment")
HELPFUL[2].sourceUnit=SECRET
check(refresh()=="" and p.devotionState.status=="unknown","Hidden coverage never fabricates a missing warning")
for _,key in ipairs({"fire","frost","shadow"})do
    local def=p.auraChoices[key];p.db.preferredAura=key;KNOWN[def.ids[1]]=true
    PALADIN_FORMS={{active=true,spellID=def.ids[1]}};HELPFUL[2]=nil
    check(refresh()=="","Chosen resistance aura is accepted")
    PALADIN_FORMS[1].active=false
    check(refresh()=="Missing: "..def.name,"Resistance reminder follows the actual selected school")
    HELPFUL[2]={spellId=def.ids[3],name=def.name,sourceUnit="party1",expirationTime=0}
    check(refresh()=="","Higher-rank group resistance aura is accepted")
end
p.db.warnAura=false;HELPFUL[2]=nil
check(refresh()=="","Aura policy can be disabled independently")
p.db.warnAura=true;p.db.preferredAura="devotion";KNOWN[465]=true
check(refresh()=="Missing: Devotion Aura","Switching choices does not carry another aura's coverage")
p:ToggleSettings();local old=p.db.preferredAura
p.auraChoiceButton.scripts.OnClick(p.auraChoiceButton)
check(p.db.preferredAura~=old and p.auraChoiceButton.label.text:find("Retribution",1,true),"Settings cycle and show the preferred aura")
check(#p.timerKeys==5 and #MARKS==0 and #SENT_CHAT==0,"Aura assignments add no timer icons or party messages")
print("PASS: "..n.." chosen-aura and rank-aware group-coverage checks.")
