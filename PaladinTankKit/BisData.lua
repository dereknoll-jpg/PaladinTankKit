local _,P=...

-- Mobalytics <Progress> Thick, four selected pre-raid setups, checked 2026-12-05.
-- Membership is a guide recommendation, never a simulated upgrade verdict.
-- Exact Forever item IDs; see PROTECTION_RESEARCH.md for sources and caveats.
P.bisProfiles={
    {key="farm",label="Farm (No Gold)",ids={22411,275736,16729,272411,14624,250590,14622,272404,
        14623,14621,22433,17045,22268,272438,18396,19321}},
    {key="realistic",label="Realistic",ids={22411,275736,16729,272411,13168,226985,226990,226971,
        14623,14621,22433,17045,22268,272438,18396,19321,272435}},
    {key="tier05",label="Tier 0.5",ids={226989,275736,226987,272411,226992,226985,226990,226971,
        226988,226991,22339,22433,22268,272438,18396,22336,272435}},
    {key="threat",label="Max Threat & Damage",ids={250599,19426,14552,15421,226992,226985,226990,226971,
        226988,226991,22339,22433,22268,272438,22383,22336,23203}},
}

local catalog={}
for _,profile in ipairs(P.bisProfiles)do
    for _,id in ipairs(profile.ids)do
        catalog[id]=catalog[id] or {}
        catalog[id][#catalog[id]+1]=profile.label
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
    tooltip:AddLine(crest.."|cffffd260PROTECTION BiS - PRE-RAID|r: "..table.concat(profiles," / "),1,.82,.30,true)
end
