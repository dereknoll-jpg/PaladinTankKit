local _,P=...
local skin=P.skin
-- Exact Forever records. Full sources and scope are in PROTECTION_RESEARCH.md.
P.bisItems={
    [12952]={"Gyth's Skull","Upper Blackrock Spire - Gyth"},
    [13951]={"Vigorsteel Vambraces","Scholomance - Darkmaster Gandling"},
    [13373]={"Band of Flesh","Stratholme - Ramstein the Gorger"},
    [18384]={"Bile-etched Spaulders","Dire Maul West - Immol'thar"},
    [272415]={"Stalwart Cloak","Booty Bay - Pix Xizzix (75 Reals)"},
    [18503]={"Kromcrush's Chestplate","Dire Maul North - Captain Kromcrush"},
    [14525]={"Boneclenched Gauntlets","Scholomance - Ras Frostwhisper"},
    [226986]={"Soulforge Waistguard","Tier 0.5 - Just Compensation"},
    [18048]={"Mastersmith's Hammer","Upper Blackrock Spire - Goraluk Anvilcrack"},
    [22328]={"Legplates of Vigilance","Stratholme - Jarien / Sothos (summon)"},
    [272409]={"Ring of Awareness","Booty Bay - Pix Xizzix (75 Reals)"},
    [19325]={"Don Julio's Band","Alterac Valley - exalted reputation"},
    [272440]={"Defender's Grip Stabilizer","Booty Bay - Pix Xizzix (125 Reals)"},
    [250583]={"Warder's Wristguards","Blacksmithing - self-crafted (BoP)"},
    [11746]={"Golem Skull Helm","Blackrock Depths - Magmus"},
    [13955]={"Stoneform Shoulders","Scholomance - Kirtonos the Herald (summon)"},
    [18495]={"Redoubt Cloak","Dire Maul North - Tribute"},
    [18351]={"Magically Sealed Bracers","Dire Maul West - Magister Kalendris"},
    [14620]={"Deathbone Girdle","Scholomance - final-room bosses"},
    [18315]={"Ring of Demonic Potency","Dire Maul East - Alzzin the Wildshaper"},
    [11669]={"Naglering","Blackrock Depths - Golem Lord Argelmach"},
    [11810]={"Force of Will","Blackrock Depths - General Angerforge"},
    [20512]={"Sanctified Orb","Paladin quest - Forging the Mightstone"},
    [12602]={"Draconian Deflector","Upper Blackrock Spire - General Drakkisath"},
    [22411]={"Helm of the Executioner","Stratholme - Baron Rivendare"},
    [275736]={"Horn of Ve'han","Mount Hyjal - Work Well Done"},
    [16729]={"Lightforge Spaulders","Upper Blackrock Spire - The Beast"},
    [272411]={"Arcanoweave Cloak","Booty Bay - Pix Xizzix (75 Reals)"},
    [14624]={"Deathbone Chestplate","Scholomance - final-room bosses"},
    [250590]={"Blessed Plate Bracers","Blacksmithing - Blessed Plate"},
    [14622]={"Deathbone Gauntlets","Scholomance - final-room bosses"},
    [272404]={"Vindicator's Belt","Booty Bay - Pix Xizzix (Reals)"},
    [14623]={"Deathbone Legguards","Scholomance - final-room bosses"},
    [14621]={"Deathbone Sabatons","Scholomance - final-room bosses"},
    [22433]={"Don Mauricio's Band of Domination","Scholomance - Darkmaster Gandling"},
    [17045]={"Blood of the Martyr","Stratholme - Aurius' Reckoning"},
    [22268]={"Draconic Infused Emblem","Upper Blackrock Spire - General Drakkisath"},
    [272438]={"Weakness Analyzer","Booty Bay - Pix Xizzix (125 Reals)"},
    [18396]={"Mind Carver","Dire Maul West - Prince Tortheldrin"},
    [19321]={"The Immovable Object","Alterac Valley - exalted reputation"},
    [13168]={"Plate of the Shaman King","Lower Blackrock Spire - Highlord Omokk"},
    [226985]={"Soulforge Wristguards","Tier 0.5 - An Earnest Proposition"},
    [226990]={"Soulforge Handguards","Tier 0.5 - Just Compensation"},
    [226971]={"Soulforge Belt","Tier 0.5 - Just Compensation"},
    [272435]={"Libram of Law","Booty Bay - Pix Xizzix (50 Reals)"},
    [226989]={"Soulforge Faceguard","Tier 0.5 - Saving the Best for Last"},
    [226987]={"Soulforge Pauldrons","Tier 0.5 - Anthion's Parting Words"},
    [226992]={"Soulforge Chestguards","Tier 0.5 - Saving the Best for Last"},
    [226988]={"Soulforge Legguards","Tier 0.5 - Anthion's Parting Words"},
    [226991]={"Soulforge Sabatons","Tier 0.5 - Anthion's Parting Words"},
    [22339]={"Rune Band of Wizardry","Upper Blackrock Spire - Lord Valthalak"},
    [22336]={"Draconian Aegis of the Legion","Upper Blackrock Spire - Lord Valthalak"},
    [250599]={"Stalwart Helm","Blacksmithing"},
    [19426]={"Orb of the Darkmoon","Darkmoon Faire"},
    [14552]={"Stockade Pauldrons","World drop / Auction House"},
    [15421]={"Shroud of the Exile","Western Plaguelands - In Dreams"},
    [22383]={"Sageblade","Blacksmithing"},
    [23203]={"Libram of Fervor","World drop / Auction House"},
}

function P:FarmProfile()
    for _,profile in ipairs(self.bisProfiles)do if profile.key==self.db.bisProfile then return profile end end
    return self.bisProfiles[1]
end

function P:RefreshFarmList()
    if not self.farmRows or not self.settings or not self.settings:IsShown()
        or self.settingsPage~="gear" or self.gearView~="collection" or not self.isPaladin then return end
    local enabled=self.db.enabled and self.db.farmList and self:IsForeverNotesClient()
    local profile=self:FarmProfile()
    if enabled and not self.farmDisplayOnly and not InCombatLockdown() then
        self:RefreshBisOwnership()
    end
    self.farmProfileButton.label:SetText(profile.label)
    local pages=math.ceil(#profile.ids/6)
    self.farmPage=math.max(1,math.min(pages,self.farmPage or 1))
    local collected=0
    for _,id in ipairs(profile.ids)do if self.db.bisCollected[id]==true then collected=collected+1 end end
    self.farmStatus:SetText(not enabled and "Farm list is off." or
        (collected.." / "..#profile.ids.." collected  -  "..self.farmPage.." / "..pages..
        (InCombatLockdown() and "  -  updates after combat" or "")))
    for index,row in ipairs(self.farmRows)do
        local id=enabled and profile.ids[(self.farmPage-1)*6+index] or nil
        local entry=id and self.bisItems[id]
        row.itemID=id;row:SetShown(entry~=nil)
        if entry then
            local complete=self.db.bisCollected[id]==true
            row.label:SetText((complete and "[+] " or "[ ] ")..entry[1])
            if complete then row.label:SetTextColor(.49,.79,.60)
            else row.label:SetTextColor(unpack(skin.brass)) end
            row.source:SetText(entry[2])
        end
    end
    self.farmPrev:SetShown(enabled);self.farmNext:SetShown(enabled);self.farmProfileButton:SetShown(enabled)
end

function P:CreateFarmSettings(page,label,toggle)
    toggle(page,1,"farmList","Personal farm list","Track a pre-raid setup. Click a piece to check it off.")
    self.farmProfileButton=self:QuietButton(page,"",440,26,function()
        for index,profile in ipairs(self.bisProfiles)do
            if profile.key==self.db.bisProfile then
                self.db.bisProfile=self.bisProfiles[index%#self.bisProfiles+1].key;break
            end
        end
        self.farmPage=1;self:RefreshFarmList()
    end)
    self.farmProfileButton:SetPoint("TOPLEFT",0,-96)
    self.farmRows={}
    for index=1,6 do
        local row=self:QuietButton(page,"",440,31,function(button)
            local id=button.itemID
            if id then self.db.bisCollected[id]=not self.db.bisCollected[id];self:RefreshFarmListDisplay() end
        end)
        row:SetPoint("TOPLEFT",0,-128-(index-1)*33)
        row.label:ClearAllPoints();row.label:SetPoint("TOPLEFT",9,-3);row.label:SetWidth(420)
        row.label:SetWordWrap(false);row.label:SetMaxLines(1)
        row.source=label(row,"",10,unpack(skin.muted));row.source:SetPoint("TOPLEFT",30,-18)
        row.source:SetWidth(400);row.source:SetWordWrap(false);row.source:SetMaxLines(1)
        row:SetScript("OnEnter",function(button)
            if not button.itemID then return end
            button.hovered=true;self:StyleQuietButton(button)
            local item=self.bisItems[button.itemID]
            GameTooltip:SetOwner(button,"ANCHOR_TOP");GameTooltip:SetText(item[1],1,.82,.3)
            GameTooltip:AddLine(item[2],.8,.8,.8,true)
            GameTooltip:AddLine("Click to mark collected.",.6,.65,.65,true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function(button)
            button.hovered=false;self:StyleQuietButton(button);GameTooltip:Hide()
        end)
        self.farmRows[index]=row
    end
    self.farmStatus=label(page,"",11,unpack(skin.muted));self.farmStatus:SetPoint("TOPLEFT",0,-337)
    self.farmPrev=self:QuietButton(page,"<",27,22,function()self.farmPage=(self.farmPage or 1)-1;self:RefreshFarmListDisplay()end)
    self.farmPrev:SetPoint("TOPRIGHT",-31,-332)
    self.farmNext=self:QuietButton(page,">",27,22,function()self.farmPage=(self.farmPage or 1)+1;self:RefreshFarmListDisplay()end)
    self.farmNext:SetPoint("TOPRIGHT",0,-332)
end

function P:RefreshFarmListDisplay()
    -- Repaint clicks/page changes from the saved snapshot, without scanning.
    local blocked=self.farmDisplayOnly;self.farmDisplayOnly=true
    self:RefreshFarmList();self.farmDisplayOnly=blocked
end
