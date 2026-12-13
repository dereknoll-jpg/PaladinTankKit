local _,P=...

-- Three non-raid plans: budget, affordable hit cap with AV, and all-in crafting.
-- Totals assume level 60, trained Defense, 5/5 Anticipation and 3/3 Precision.
-- A collection goal, not a universal BiS claim or a forced equip verdict.
-- Sources, totals and tradeoffs: RAID_ENTRY_RESEARCH.md.
P.bisProfiles={
    {key="budget",label="Budget",defense=440,hit=5.3,cost="Dungeons + quests",ids={11746,275736,13955,18495,14624,18351,14622,14620,
        14623,14621,18315,11669,11810,20512,18048,12602}},
    {key="hit",label="Hit-capped + AV",short="Hit cap",defense=440,hit=8.8,cost="AV + 200 Reals",ids={22411,275736,13955,18495,14624,18351,14622,14620,
        22328,14621,272409,19325,272440,20512,18048,12602}},
    {key="allin",label="All-in",defense=441,hit=8,cost="Gold / Blacksmithing / AV / 250 Reals",ids={250599,19426,14552,18495,14624,250583,14622,14620,
        22328,14621,272409,19325,272440,20512,22383,12602,272435}},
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
    tooltip:AddLine(crest.."|cffffd260PRE-RAID GOAL: "..table.concat(profiles," / ").."|r",1,.82,.30,true)
end
