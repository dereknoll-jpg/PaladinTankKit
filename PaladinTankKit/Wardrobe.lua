local _,P=...
local media="Interface\\AddOns\\PaladinTankKit\\Media\\"
local slots={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18}
local names={"Head","Neck","Shoulders","Back","Chest","Wrists","Hands","Waist","Legs","Feet","Ring 1","Ring 2","Trinket 1","Trinket 2","Weapon","Shield","Libram"}
local function label(parent,value,size,r,g,b)
    local f=parent:CreateFontString(nil,"OVERLAY");f:SetFont(STANDARD_TEXT_FONT,size or 11,"")
    f:SetTextColor(r or .88,g or .83,b or .68);f:SetText(value);return f
end

function P:RefreshBisOwnership()
    if InCombatLockdown() then return end
    local cache=self.bisOwnership
    if not cache then
        cache={owned={},links={},profiles={}}
        for slot=1,18 do
            local link=self:Call(GetInventoryItemLink,"player",slot)
            cache.links[slot]=link
            local id=type(link)=="string" and tonumber(link:match("item:(%d+)"))
            if id then cache.owned[id]=true end
        end
        self.bisOwnership=cache
    end
    local profile=self:FarmProfile()
    if not cache.profiles[profile.key] then
        local complete=true
        for _,id in ipairs(profile.ids)do
            local count=self:Call(C_Item and C_Item.GetItemCount or GetItemCount,id,true)
            if self:Number(count) and count>0 then cache.owned[id]=true end
            if not self:Number(count) then complete=false end
        end
        cache.profiles[profile.key]=complete or nil
    end
    local owned=cache.owned
    for id in pairs(owned)do if self.bisItems[id] then self.db.bisCollected[id]=true end end
    return owned,cache.links
end

function P:RefreshWardrobe(scan)
    local window=self.wardrobeWindow
    if not window or not window:IsShown() or not self.settings:IsShown() or self.settingsPage~="gear" then return end
    local enabled=self.db.enabled and self.db.farmList and self:IsForeverNotesClient()
    local profile=self:FarmProfile()
    if enabled and scan and not InCombatLockdown() then
        local _,links=self:RefreshBisOwnership();window.equippedLinks=links
    end
    window.profile.label:SetText(profile.label)
    local enchants=self.bisEnchantPlans[profile.enchantPlan]
    local enchantView=window.showEnchants==true
    window.enchantsButton.label:SetText(enchantView and "Show gear" or "Show enchants")
    window.planStats:SetText("With enchants: "..profile.defense.." Defense / "..profile.hit.."% melee hit")
    window.planTarget:SetText("Target: "..profile.targetDefense.." Defense"..(profile.enemy==63 and " / 8% melee hit" or "").." vs level "..profile.enemy)
    window.planRequirements:SetText("Level "..profile.level.." / trained Defense "..profile.baseDefense.." / Anticipation "..profile.anticipation.."/5 / Precision "..profile.precision.."/3")
    window.planEnchant:SetText("* Required enchants: +"..enchants.defense.." Defense / without enchants: "..(profile.defense-enchants.defense).." Defense")
    window.planCost:SetText(profile.cost)
    local total=0
    window.icons=window.icons or {}
    for index,row in ipairs(window.slots)do
        local id=enabled and profile.ids[index] or nil
        local entry=id and self.bisItems[id]
        row.itemID=id
        row.enchant=enabled and enchantView and self.bisEnchants[enchants.slots[slots[index]]] or nil
        row.enchantView=enchantView
        local owned=id and self.db.bisCollected[id]==true
        if owned then total=total+1 end
        if enabled and enchantView then
            row.label:SetText(names[index]..": "..(row.enchant and (row.enchant.short or row.enchant.name) or "No enchant"))
            row.label:SetTextColor(row.enchant and .95 or .48,row.enchant and .79 or .53,row.enchant and .42 or .56)
            row.source:SetText(row.enchant and (row.enchant.value..(row.enchant.defense and " *" or "")) or "")
        else
            row.label:SetText(entry and entry[1] or names[index]..": no listed piece")
            row.label:SetTextColor(owned and .45 or .95,owned and .85 or .79,owned and .62 or .42)
            row.source:SetText(entry and ((owned and "Collected  /  " or "Goal  /  ")..names[index]) or "")
        end
        local iconID=enchantView and row.enchant and row.enchant.itemID or not enchantView and id
        if not InCombatLockdown() then
            local equipped=window.equippedLinks and window.equippedLinks[slots[index]]
            row.equippedLink=equipped
            row.equippedName=type(equipped)=="string" and self:Call(C_Item and C_Item.GetItemInfo or GetItemInfo,equipped) or nil
            if iconID and not window.icons[iconID] then
                window.icons[iconID]=self:Call(C_Item and C_Item.GetItemIconByID or GetItemIcon,iconID)
            end
        end
        row.icon:SetTexture((iconID and window.icons[iconID]) or (enchantView and "Interface\\Icons\\INV_Enchant_EssenceMagicLarge" or "Interface\\Icons\\INV_Misc_QuestionMark"))
    end
    window.progress:SetText(not enabled and "Enable the farm list in /ptk." or (total.." / "..#profile.ids.." gear collected"..(InCombatLockdown() and "  •  snapshot" or "")))
    window.modelButton.label:SetText(self.db.wardrobe and "Character: on" or "Character: off")
    window.model:SetShown(self.db.wardrobe and enabled)
    if self.db.wardrobe and enabled and scan and not InCombatLockdown() and type(window.model.SetUnit)=="function" then
        pcall(window.model.SetUnit,window.model,"player")
        if type(window.model.SetRotation)=="function" then pcall(window.model.SetRotation,window.model,.25) end
    end
end

function P:CreateWardrobe()
    local window=CreateFrame("Frame","PaladinTankKitWardrobe",self.settingsPages.gear,"BackdropTemplate")
    self.wardrobeWindow=window
    window:SetSize(820,600);window:SetScale(.8);window:SetPoint("TOPLEFT",0,-60)
    window:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    window:SetBackdropColor(.025,.033,.046,.99);window:SetBackdropBorderColor(.55,.43,.24,.65)
    local crest=window:CreateTexture(nil,"BACKGROUND");crest:SetTexture(media.."AddonIcon");crest:SetSize(285,285);crest:SetPoint("CENTER",0,-5);crest:SetAlpha(.08)
    label(window,"THE PROTECTION WARDROBE",20,.95,.81,.50):SetPoint("TOPLEFT",24,-22)
    label(window,"Your Paladin. Your next upgrades.",11,.58,.64,.68):SetPoint("TOPLEFT",25,-49)
    window.profile=self:QuietButton(window,"",230,26,function()
        for index,profile in ipairs(self.bisProfiles)do if profile.key==self.db.bisProfile then self.db.bisProfile=self.bisProfiles[index%#self.bisProfiles+1].key;break end end
        self:RefreshWardrobe(true);self:RefreshFarmList()
    end);window.profile:SetPoint("TOPLEFT",20,-76)
    window.modelButton=self:QuietButton(window,"",150,26,function()self.db.wardrobe=not self.db.wardrobe;self:RefreshWardrobe(true)end)
    window.modelButton:SetPoint("TOPRIGHT",-20,-76)
    window.enchantsButton=self:QuietButton(window,"",150,26,function()
        window.showEnchants=not window.showEnchants;GameTooltip:Hide();self:RefreshWardrobe(false)
    end);window.enchantsButton:SetPoint("TOP",0,-76)
    window.progress=label(window,"",10,.68,.74,.73);window.progress:SetPoint("BOTTOM",0,6)
    window.model=CreateFrame("PlayerModel",nil,window);window.model:SetSize(310,365);window.model:SetPoint("TOP",0,-122)
    window.planStats=label(window,"",11,.95,.81,.50);window.planStats:SetPoint("TOP",0,-496)
    window.planTarget=label(window,"",10,.74,.78,.79);window.planTarget:SetPoint("TOP",0,-514)
    window.planRequirements=label(window,"",10,.74,.78,.79);window.planRequirements:SetPoint("TOP",0,-534)
    window.planEnchant=label(window,"",10,.95,.75,.42);window.planEnchant:SetPoint("TOP",0,-552)
    window.planCost=label(window,"",10,.58,.64,.68);window.planCost:SetPoint("TOP",0,-570)
    window.slots={}
    for index=1,#slots do
        local row=self:QuietButton(window,"",210,41,function(button)
            if button.itemID and not button.enchantView then self.db.bisCollected[button.itemID]=not self.db.bisCollected[button.itemID];self:RefreshWardrobe(false);self:RefreshFarmListDisplay() end
        end)
        local right=index>8
        row:SetPoint("TOPLEFT",right and 590 or 20,-115-((right and index-9 or index-1)*46))
        row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetSize(32,32);row.icon:SetPoint("LEFT",4,0)
        row.label:ClearAllPoints();row.label:SetPoint("TOPLEFT",43,-5);row.label:SetWidth(162);row.label:SetWordWrap(false);row.label:SetMaxLines(1)
        row.source=label(row,"",9,.55,.61,.64);row.source:SetPoint("TOPLEFT",43,-25);row.source:SetWidth(162);row.source:SetWordWrap(false);row.source:SetMaxLines(1)
        row:SetScript("OnEnter",function(button)
            button.hovered=true
            if not self.db.effects or self.db.reducedMotion or not self.db.stateAnimations then button.glow:SetAlpha(self.db.effects and .12 or 0) end
            local entry=button.itemID and self.bisItems[button.itemID]
            GameTooltip:SetOwner(button,"ANCHOR_TOP")
            if button.enchantView then
                local enchant=button.enchant
                GameTooltip:SetText(enchant and enchant.name or names[index],1,.81,.4)
                if enchant then
                    GameTooltip:AddLine(enchant.value,.88,.88,.83,true)
                    GameTooltip:AddLine(enchant.source,.65,.70,.74,true)
                    if enchant.defense then GameTooltip:AddLine("Required for listed Defense.",1,.78,.4,true) end
                    if enchant.note then GameTooltip:AddLine(enchant.note,.65,.70,.74,true) end
                else GameTooltip:AddLine("No enchant for this slot.",.65,.70,.74,true) end
                GameTooltip:Show();return
            end
            local native=false
            if entry and type(GameTooltip.SetHyperlink)=="function" then native=pcall(GameTooltip.SetHyperlink,GameTooltip,"item:"..button.itemID) end
            if not native then GameTooltip:SetText(entry and entry[1] or names[index],1,.81,.4) end
            if entry then GameTooltip:AddLine(entry[2],.8,.8,.8,true) end
            GameTooltip:AddLine("Equipped: "..(button.equippedName or "None / data unavailable"),.6,.75,.85,true)
            GameTooltip:AddLine("Click to mark collected.",.6,.65,.7,true);GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function(button)
            button.hovered=false
            if not self.db.effects or self.db.reducedMotion or not self.db.stateAnimations then button.glow:SetAlpha(0) end
            GameTooltip:Hide()
        end)
        window.slots[index]=row
    end
    window:SetScript("OnShow",function()window.openedAt=GetTime();self:RefreshWardrobe(true)end)
    window:SetScript("OnUpdate",function(_,elapsed)
        if not self.db.effects or self.db.reducedMotion or not self.db.stateAnimations then
            window:SetAlpha(1)
            for _,row in ipairs(window.slots)do row.glow:SetAlpha(self.db.effects and row.hovered and .12 or 0) end
            return
        end
        window:SetAlpha(math.min(1,.5+(GetTime()-(window.openedAt or GetTime()))*3))
        for _,row in ipairs(window.slots)do
            local target=row.hovered and .12 or 0
            row.wardrobeGlow=(row.wardrobeGlow or 0)+(target-(row.wardrobeGlow or 0))*(1-math.exp(-14*math.min(elapsed,.1)))
            row.glow:SetAlpha(row.wardrobeGlow)
        end
    end)
end

function P:ToggleWardrobe()
    if not self.db.enabled or not self.db.farmList or not self:IsForeverNotesClient() then self:Print("Enable the BiS farm list to open the wardrobe.");return end
    if not self.settings then self:ToggleSettings() end
    self.settings:Show();self:SelectSettingsPage("gear");self:SelectGearView("wardrobe")
end
