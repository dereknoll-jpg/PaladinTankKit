local addonName, PTK = ...
BINDING_HEADER_PALADINTANKKIT = "Paladin TankKit"
_G["BINDING_NAME_CLICK PaladinTankKitSkull:Mark"] = "Skull on selected target (secure)"
_G["BINDING_NAME_CLICK PaladinTankKitCross:Mark"] = "X on selected target (secure)"
_G["BINDING_NAME_CLICK PaladinTankKitRescue:LeftButton"] = "Emergency Divine Intervention (eligible party)"
function PaladinTankKit_Mark(icon) PTK:Mark(icon) end
function PaladinTankKit_Pull() PTK:SmartMarkPull() end

local events = CreateFrame("Frame")
PTK.events = events
local auraEvents = {UNIT_AURA=true, UNIT_SPELLCAST_SUCCEEDED=true, SPELLS_CHANGED=true,
    UNIT_ABSORB_AMOUNT_CHANGED=true,
    PLAYER_TALENT_UPDATE=true, PLAYER_ENTERING_WORLD=true, PLAYER_DEAD=true, PLAYER_ALIVE=true,
    PLAYER_UNGHOST=true, PLAYER_MOUNT_DISPLAY_CHANGED=true, UPDATE_SHAPESHIFT_FORM=true,
    UPDATE_SHAPESHIFT_FORMS=true}
events:RegisterEvent("ADDON_LOADED")

local function restoreUnitFrames(self)
    self:InitializeUnitFrames()
    self:WatchBlizzardUnitFrames()
    self:RefreshUnitFrames()
end

local function scheduleUnitFrameRestore(self)
    self.unitLayoutPending=true
    if self.unitLayoutQueued or InCombatLockdown() or not (self.isPaladin and self.frame) then return end
    if not (C_Timer and C_Timer.After) then
        restoreUnitFrames(self);self.unitLayoutPending=nil
        return
    end
    self.unitLayoutQueued=true
    local function apply(retry)
        if InCombatLockdown() then self.unitLayoutQueued=nil;return end
        local ok,err=pcall(restoreUnitFrames,self)
        if retry then
            -- Reconcile again after native visibility, Edit Mode and Clique have
            -- finished their own world-entry callbacks.
            C_Timer.After(.4,function() apply(false) end)
        else
            self.unitLayoutQueued=nil
            self.unitLayoutPending=not ok or nil
            if not ok and geterrorhandler then geterrorhandler()(err) end
        end
    end
    C_Timer.After(0,function() apply(true) end)
end

local layoutLifecycle=CreateFrame("Frame")
layoutLifecycle:RegisterEvent("PLAYER_ENTERING_WORLD")
layoutLifecycle:RegisterEvent("PLAYER_REGEN_ENABLED")
layoutLifecycle:RegisterEvent("PLAYER_LOGOUT")
layoutLifecycle:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGOUT" then
        if PTK.db and PTK.frame then
            PTK:FinishHUDDrag()
            PTK:FinishUnitFrameDrag()
            PTK:SetActionBarsUnlocked(false)
        end
    elseif event=="PLAYER_ENTERING_WORLD" or PTK.unitLayoutPending then
        scheduleUnitFrameRestore(PTK)
    end
end)

function PTK:AuraPollInterval(now)
    now=now or GetTime()
    if (self.sealPending and now<self.sealPending.untilTime)
        or (self.lastHolyCast and now-self.lastHolyCast<3) then return .2 end
    return InCombatLockdown() and .5 or 1
end

function PTK:Command(message)
    local cmd, argument = (message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if not self.isPaladin then self:Print("This toolkit is for Paladins."); return end
    if cmd == "on" or cmd == "off" then
        if self.db.showDI and InCombatLockdown() then self:Print("Change emergency-button visibility outside combat.");return end
        self.db.enabled = cmd == "on"; self:ResetMarking(); self:RecoverCooldowns(); self:UpdatePermissionAlert()
        self:RefreshRescue();self:RefreshUnitFrames();self:RefreshBlizzardUnitFrames()
        self:RefreshPlayerCastBarStyle()
        self:RefreshActionBarArtwork()
        self:RefreshWardrobe(false)
    elseif cmd=="wardrobe" then self:ToggleWardrobe();return
    elseif cmd=="bars" then self:SetActionBarsUnlocked(not self.actionBarsUnlocked);return
    elseif cmd == "auto" then self.db.autoMark = not self.db.autoMark; self:ResetMarking()
    elseif cmd == "pull" then self:SmartMarkPull(); return
    elseif cmd == "resume" then
        if self.assistedMarking then self:ResetMarking();self:Print("Assisted marking ready. Select a target and use Skull/X.");return end
        if self.markingBlocked then self:Print(self.markingBlocked);return end
        self:ResetMarking(); self:Print("Auto marking reset; existing marks remain respected.")
    elseif cmd == "notes" then self:ShowBossNoteInChat(); return
    elseif cmd == "share" then self:ShareBossNote(); return
    elseif cmd == "unlock" or cmd == "lock" then self.db.locked = cmd == "lock"
    elseif cmd == "preview" then self:TogglePreview(); return
    elseif cmd == "version" then self:Print("Loaded version "..self.version);return
    elseif cmd == "restore" then self:RestoreTimers();return
    elseif cmd == "markstatus" then self:PrintMarkingStatus();return
    elseif cmd == "reset" then self:FinishHUDDrag(true);self.db.position = nil; self.db.scale = 1; self:Position()
    elseif cmd == "ground" then
        local seconds = tonumber(argument)
        if not seconds or seconds < 4 or seconds > 20 then self:Print("Use /ptk ground 4-20 (seconds)."); return end
        self.db.groundDuration = seconds; self:Print("Ground-effect estimate: " .. seconds .. " seconds.")
    elseif cmd == "help" then
        self:Print("/ptk settings | on | off | auto | pull | resume | notes | share")
        self:Print("/ptk bars | unlock | lock | preview | restore | reset | ground 8")
        self:Print("Bind secure Skull/X under Paladin TankKit, or use WoW's native Raid Targeting bindings.")
    else self:ToggleSettings() end
    self:SyncSettings(); self:Render()
end

events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" or (event=="PLAYER_REGEN_ENABLED" and PTK.waitingForStartup) then
        if event=="ADDON_LOADED" and ... ~= addonName then return end
        events:UnregisterEvent("ADDON_LOADED")
        if InCombatLockdown() then
            PTK.waitingForStartup=true
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        local returningFromCombat = PTK.waitingForStartup
        if returningFromCombat then events:UnregisterEvent("PLAYER_REGEN_ENABLED") end
        PTK.waitingForStartup=nil
        local _, class = UnitClass("player")
        PTK.isPaladin = class == "PALADIN"
        PTK:InitializeDB()
        SLASH_PALADINTANKKIT1, SLASH_PALADINTANKKIT2 = "/ptk", "/paladintankkit"
        SlashCmdList.PALADINTANKKIT = function(message) PTK:Command(message) end
        if not PTK.isPaladin then return end
        PTK:ResetMarking(); PTK:DiscoverSpells(); PTK:InstallCastObservers(); PTK:RecoverCooldowns(); PTK:RefreshAuras(); PTK:CreateUI()
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "UNIT_AURA", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START",
            "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
            "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "UPDATE_BINDINGS",
            "SPELLS_CHANGED", "SPELL_UPDATE_COOLDOWN", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
            "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_MOUNT_DISPLAY_CHANGED",
            "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "RAID_TARGET_UPDATE",
            "PLAYER_ROLES_ASSIGNED", "ROLE_CHANGED_INFORM",
            "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_DIED"}) do events:RegisterEvent(name) end
        for _, name in ipairs({"UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_TALENT_UPDATE"}) do events:RegisterEvent(name) end
        local animationElapsed, markingElapsed, encounterElapsed = 0, 0, 0
        events:SetScript("OnUpdate", function(_, elapsed)
            if not PTK.db.enabled then return end
            local now=GetTime()
            animationElapsed = animationElapsed + elapsed
            markingElapsed = markingElapsed + elapsed
            encounterElapsed = encounterElapsed + elapsed
            if markingElapsed >= 0.35 then PTK:UpdateMarkAdvice(); markingElapsed = 0 end
            if not PTK.lastAuraRefresh or now-PTK.lastAuraRefresh>=PTK:AuraPollInterval(now) then PTK:RefreshAuras() end
            if encounterElapsed>=.2 then PTK:UpdateEncounterCue();encounterElapsed=0 end
            if animationElapsed >= 1/60 then PTK:Render(true,now); animationElapsed = 0 end
        end)
        for _,name in ipairs({"GET_ITEM_INFO_RECEIVED","PLAYER_LEVEL_UP","UNIT_STATS","UNIT_MAXHEALTH","BAG_UPDATE_DELAYED","BANKFRAME_CLOSED",
            "UNIT_MAXPOWER","UNIT_ATTACK_POWER","UNIT_DAMAGE","COMBAT_RATING_UPDATE","UNIT_CONNECTION","UNIT_FLAGS","UNIT_NAME_UPDATE"})do events:RegisterEvent(name) end
        PTK:InstallGearTooltips()
        PTK:UpdatePermissionAlert(); PTK:Render()
        PTK:Print("Loaded "..PTK.version..". /ptk for settings; bind Skull in WoW's Key Bindings.")
        if returningFromCombat then
            PTK:ApplyStarterBarVisibility()
            scheduleUnitFrameRestore(PTK);PTK:RefreshPlayerCastBarStyle();PTK:RefreshActionBarArtwork()
        end
        return
    end
    if not PTK.isPaladin or not PTK.db then return end
    local appliedStarterBars=(event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED")
        and PTK:ApplyStarterBarVisibility()
    if event=="PLAYER_ENTERING_WORLD" or event=="UPDATE_SHAPESHIFT_FORMS"
        or event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED"
        or appliedStarterBars or (event=="PLAYER_REGEN_ENABLED" and PTK.actionBarArtworkPending) then
        PTK:RefreshActionBarArtwork()
    elseif event=="UPDATE_BINDINGS" then
        PTK:RefreshActionBarPaging()
    elseif event=="UPDATE_SHAPESHIFT_FORM" then
        PTK:RefreshAuraBarAccent()
    end
    if event=="PLAYER_REGEN_ENABLED" and PTK.rescueCreatePending then PTK:CreateRescue() end
    if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ROLES_ASSIGNED" or event=="ROLE_CHANGED_INFORM" or event=="PLAYER_ENTERING_WORLD" or event=="SPELLS_CHANGED"
        or event=="PLAYER_TALENT_UPDATE" or event=="PLAYER_REGEN_ENABLED" or event=="UNIT_CONNECTION" or event=="UNIT_NAME_UPDATE" then PTK:RefreshRescue() end
    if event=="UNIT_FLAGS" or event=="UNIT_CONNECTION" or event=="UNIT_NAME_UPDATE" then PTK.rescueStateAt=nil;return end
    if event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_LEVEL_UP"
        or event=="PLAYER_ENTERING_WORLD" or event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE" then PTK:ClearGearCache() end
    if event=="PLAYER_EQUIPMENT_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="BANKFRAME_CLOSED"
        or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then PTK.bisOwnership=nil end
    if event=="PLAYER_EQUIPMENT_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="BANKFRAME_CLOSED"
        or event=="PLAYER_REGEN_ENABLED" then PTK:RefreshFarmList();PTK:RefreshWardrobe(true) end
    if event=="GET_ITEM_INFO_RECEIVED" and PTK.wardrobeWindow and PTK.wardrobeWindow:IsShown() then
        local id=...
        if PTK:Number(id) then for _,row in ipairs(PTK.wardrobeWindow.slots)do
            if row.itemID==id or (type(row.equippedLink)=="string" and tonumber(row.equippedLink:match("item:(%d+)"))==id) then PTK:RefreshWardrobe(false);break end
        end end
    end
    if event=="BAG_UPDATE_DELAYED" or event=="BANKFRAME_CLOSED" then return end
    if event=="COMBAT_RATING_UPDATE" then PTK.gearContext=nil;return end
    if event=="UNIT_STATS" or event=="UNIT_MAXHEALTH" or event=="UNIT_MAXPOWER" or event=="UNIT_ATTACK_POWER" or event=="UNIT_DAMAGE" then
        local unit=...
        if PTK:Readable(unit) and unit=="player" then PTK.gearContext=nil end
        return
    end
    if event=="GET_ITEM_INFO_RECEIVED" then PTK.gearOutfit=nil;PTK.gearSetCounts=nil;PTK.gearContext=nil;return end
    if event=="PLAYER_LEVEL_UP" then return end
    if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
        PTK:MarkActionBlocked(...);PTK:Render();return
    end
    if event == "UNIT_SPELLCAST_SENT" then
        local unit, targetName, guid, spellID = ...
        PTK:RememberCastRequest(unit,guid,spellID,targetName)
        return
    elseif event == "UNIT_SPELLCAST_START" then
        PTK:RememberCastRequest(...)
        return
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit=...
        -- Encounter cues poll enemy casts independently. Only player successes
        -- need an immediate refresh of the player's timers and aura snapshot.
        if not PTK:Readable(unit) or unit~="player" then return end
        PTK:SuccessfulCast(...)
    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
        PTK:CancelCast(...)
        return
    elseif event == "UNIT_AURA" or event=="UNIT_ABSORB_AMOUNT_CHANGED" then
        local unit = ...
        if not PTK:Readable(unit) or unit ~= "player" then return end
        PTK.gearContext=nil
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        if InCombatLockdown() then PTK.spellKnowledgeDirty=true;return end
        PTK:DiscoverSpells()
        for _, key in ipairs({"ground", "justice", "holy", "bulwark"}) do PTK[key .. "Tile"].icon:SetTexture(PTK.spells[key].icon) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if PTK.actionBarsUnlocked then PTK:SetActionBarsUnlocked(false) end
        if PTK.draggingHUD then PTK.pendingDragStop=true end
        PTK.preview = false; PTK:SyncSettings()
    elseif event == "PLAYER_REGEN_ENABLED" then
        PTK.gearContext=nil
        if PTK.pendingPosition or PTK.pendingDragStop then PTK:Position() end
        PTK:ResetMarking()
        if PTK.spellKnowledgeDirty then PTK.spellKnowledgeDirty=nil;PTK:DiscoverSpells() end
        PTK:RecoverCooldowns();PTK:RefreshAuras()
    elseif event == "UNIT_DIED" then
        PTK:MarkUnitDied(...)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_DEAD" then
        PTK.memory, PTK.ground, PTK.preview = {}, nil, false
        PTK:ClearUsedTimers()
        PTK:ResetMarking()
        PTK:DiscoverSpells(); PTK:RecoverCooldowns(); PTK:SyncSettings()
    end
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then PTK:UpdatePermissionAlert() end
    if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ROLES_ASSIGNED" or event=="ROLE_CHANGED_INFORM" then PTK:RefreshTankBuffs() end
    if event == "SPELL_UPDATE_COOLDOWN" or event == "SPELLS_CHANGED" then PTK:RecoverCooldowns() end
    -- Target/nameplate/marker changes must not invalidate the player's buff snapshot.
    if auraEvents[event] then PTK:RefreshAuras()
    elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "PLAYER_EQUIPMENT_CHANGED" then PTK:RefreshShieldState() end
    PTK:UpdateMarkAdvice();PTK:UpdateEncounterCue();PTK:RefreshUsedCooldowns(); PTK:Render()
    if event == "PLAYER_ENTERING_WORLD" then
        -- Secure frames and click routing need the live player UI. The core HUD
        -- is already running when the unit-frame replacements are applied.
        scheduleUnitFrameRestore(PTK)
        PTK:RefreshPlayerCastBarStyle()
    end
end)
