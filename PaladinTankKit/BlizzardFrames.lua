local _, P = ...

function P:RefreshBlizzardUnitFrames()
    if not self.isPaladin or not self.db or InCombatLockdown() then return end
    local enabled = self.db.enabled
    local wantsHidden = {}
    local function suppress(frame, wanted)
        if frame and wanted then wantsHidden[frame] = true end
    end

    if enabled then
        local frames = self.unitFrames or {}
        local function replacement(unit, option)
            return self.db[option] and frames[unit] and frames[unit].liveConfigured
        end
        local target = _G.TargetFrame
        local player=replacement("player","unitFramePlayer")
        suppress(_G.PlayerFrame, player)
        suppress(_G.PlayerCastingBarFrame, player and self.db.unitFramePlayerCast==false)
        suppress(_G.BuffFrame, player and self.db.unitFrameBuffs=="all")
        suppress(_G.DebuffFrame, player and self.db.unitFrameDebuffs~="off")
        suppress(target, replacement("target","unitFrameTarget"))
        suppress(_G.TargetFrameToT or (target and target.totFrame), replacement("targettarget","unitFrameTargetTarget"))
        -- CompactPartyFrame is Blizzard's raid-style layout for a normal party.
        local party = replacement("party1","unitFrameParty") and replacement("party2","unitFrameParty")
            and replacement("party3","unitFrameParty") and replacement("party4","unitFrameParty")
        suppress(_G.PartyFrame, party)
        suppress(_G.CompactPartyFrame, party)
        -- Park the raid container once the secure replacements are ready so
        -- a party-to-raid conversion in combat cannot show both raid grids.
        suppress(_G.CompactRaidFrameContainer, self:HasRaidFrameReplacement())
    end

    local parents = self.blizzardFrameParents
    if not parents and next(wantsHidden) == nil then
        self:RefreshPlayerCastBarStyle()
        return
    end
    if not parents then
        parents = {}
        self.blizzardFrameParents = parents
        self.blizzardFrameSink = CreateFrame("Frame", nil, UIParent)
        self.blizzardFrameSink:Hide()
    end
    local sink = self.blizzardFrameSink

    -- Keep Blizzard's own events, visibility and Edit Mode settings. Parking a
    -- frame under a hidden parent suppresses its mouse input as well as its art.
    for frame, record in pairs(parents) do
        if not wantsHidden[frame] then
            if frame:GetParent() ~= sink or pcall(frame.SetParent,frame,record.parent) then parents[frame] = nil end
        end
    end
    for frame in pairs(wantsHidden) do
        local parent = frame:GetParent()
        if parent ~= sink and (not frame.IsForbidden or not frame:IsForbidden()) then
            if pcall(frame.SetParent,frame,sink) then parents[frame] = {parent=parent} end
        end
    end
    self:RefreshPlayerCastBarStyle()
end

function P:WatchBlizzardUnitFrames()
    if self.blizzardFrameEvents or not self.isPaladin then return end
    local events = CreateFrame("Frame", nil, UIParent)
    self.blizzardFrameEvents = events
    for _, event in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
        "GROUP_ROSTER_UPDATE", "EDIT_MODE_LAYOUTS_UPDATED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function() self:RefreshBlizzardUnitFrames() end)
    self:RefreshBlizzardUnitFrames()
end
