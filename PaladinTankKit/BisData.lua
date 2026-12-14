local _,P=...

-- Confirmed Forever 1.60.1 records; December 14 wardrobe review.
-- Totals include the selected enchant plan, trained Defense and listed talents.
-- A collection goal, not a universal BiS claim or a forced equip verdict.
-- Sources, totals and tradeoffs: WARDROBE_PLAN.md.
P.bisProfiles={
    {key="budget",label="Dungeon budget",short="Dungeons",defense=436,hit=6.5,enemy=62,targetDefense=435,
        level=60,baseDefense=300,anticipation=5,precision=3,enchantPlan="budget",cost="Dungeons + quests / no AV or Reals",ids={12952,275736,16729,18495,14624,13951,14622,14620,
        14623,14621,11669,13373,11810,20512,18048,12602}},
    {key="hit",label="Pre-raid + AV",short="Pre-raid",defense=441,hit=8.6,enemy=63,targetDefense=440,
        level=60,baseDefense=300,anticipation=5,precision=3,enchantPlan="raid",cost="AV exalted / 250 Reals / summon access",ids={12952,275736,18384,272415,18503,13951,14622,14620,
        22328,14621,19325,13373,272440,20512,18048,19321,272435}},
    {key="allin",label="All-in",defense=440,hit=8.3,enemy=63,targetDefense=440,
        level=60,baseDefense=300,anticipation=5,precision=3,enchantPlan="raid",cost="Tier 0.5 chain / Blacksmithing / AV / 250 Reals",ids={226989,275736,14552,272415,14624,226985,14525,226986,
        22328,226991,19325,13373,272440,20512,22383,12602,272435}},
}

-- Inventory-slot keys. Enhancements replace one another on a slot.
-- These are wishlist suggestions only, never part of raw item upgrade scoring.
P.bisEnchants={
    health={name="Libram of Constitution",short="Constitution",value="+150 Health",itemID=11642,effectID=1503,health=150,source="Libram quest / Burning Steppes"},
    neck={name="Deflection",value="+5 Defense",itemID=249505,effectID=925,defense=5,source="Enchanter"},
    shoulders={name="Chromatic Mantle",short="Dawn Mantle",value="+5 All Resistances",itemID=18182,effectID=2488,optional=true,source="Argent Dawn / exalted"},
    cloak={name="Superior Defense",short="Armor",value="+70 Armor",itemID=16224,effectID=1889,armor=70,source="Enchanter"},
    bracers={name="Superior Deflection",short="Deflection",value="+9 Defense",itemID=249539,effectID=8214,defense=9,source="Enchanter"},
    rugged={name="Rugged Armor Kit",short="Rugged Kit",value="+5 Stamina / +40 Armor",itemID=15564,effectID=8490,stamina=5,armor=40,source="Leatherworker / Auction House"},
    wild={name="Wild Leather Armor Kit",short="Wild Kit",value="+10 Stamina / +4 Defense",itemID=279258,effectID=8719,stamina=10,defense=4,source="Leatherworker / Auction House"},
    shield={name="Greater Stamina",short="Stamina",value="+9 Stamina",itemID=16217,effectID=1886,stamina=9,source="Enchanter"},
    weapon={name="Fiery Weapon",short="Fiery",value="Damage enchant / optional",itemID=11207,effectID=803,optional=true,source="Enchanter",note="Crusader or Lifestealing are alternatives."},
}
P.bisEnchantPlans={
    budget={defense=14,slots={[1]="health",[2]="neck",[3]="shoulders",[15]="cloak",[5]="rugged",[9]="bracers",
        [10]="rugged",[7]="rugged",[8]="rugged",[16]="weapon",[17]="shield"}},
    raid={defense=30,slots={[1]="health",[2]="neck",[3]="shoulders",[15]="cloak",[5]="wild",[9]="bracers",
        [10]="wild",[7]="wild",[8]="wild",[16]="weapon",[17]="shield"}},
}

local catalog={}
for _,profile in ipairs(P.bisProfiles)do
    for _,id in ipairs(profile.ids)do
        catalog[id]=catalog[id] or {}
        catalog[id][#catalog[id]+1]=profile.short or profile.label
    end
end

function P:AddBisTooltip(tooltip,link,itemID)
    if not self.isPaladin or not self.db.enabled or not self.db.bisHighlights or not self:IsForeverNotesClient() then return end
    if tooltip~=GameTooltip and tooltip~=ItemRefTooltip then return end
    if tooltip.ptkBisDone then return end
    -- Static lookup only, including combat. No item/character stat reads or scans.
    if self:Readable(link) and type(link)=="string" then
        itemID=tonumber(link:match("item:(%d+)"))
    end
    if not self:Number(itemID) then return end
    local profiles=catalog[itemID]
    if not profiles then return end
    tooltip.ptkBisDone=true
    local crest=self.db.metalSkin and "|TInterface\\AddOns\\PaladinTankKit\\Media\\AddonIcon:12:12|t " or ""
    tooltip:AddLine(crest.."|cffffd260PROTECTION GOAL: "..table.concat(profiles," / ").."|r",1,.82,.30,true)
end
