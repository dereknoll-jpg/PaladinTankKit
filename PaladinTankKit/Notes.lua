local _, PTK = ...
local skin = PTK.skin
local bossUnits = {"target", "boss1", "boss2", "boss3", "boss4", "boss5"}

local function paintNoteBody(self, body, name)
    if self.noteBodySource==body and self.noteBodyName==name then return end
    self.noteBodySource,self.noteBodyName=body,name
    local text=body:gsub("^Plan:%s*",""):gsub("{skull}","Skull"):gsub("{cross}","Cross")
    self.noteBody:SetText(name and (text.."  |  "..name) or text)
end

function PTK:CurrentBossNote()
    if not self.db.enabled or not self.db.bossNotes then return nil end
    if self.preview then return self:PreviewSample().note end
    if not self:IsForeverNotesClient() then return nil end
    local instanceID, kind = self:Instance()
    if kind ~= "party" then return nil end
    for _, unit in ipairs(bossUnits) do
        if self:Call(UnitExists, unit) == true and self:Call(UnitIsDeadOrGhost, unit) == false then
            local _, npcID, name = self:UnitIdentity(unit)
            if not name then name=self:Call(UnitName,unit) end
            local e = self:CatalogEntry(instanceID, npcID, name)
            if e and e.boss and e.note then return self:BossPlan(e) end
        end
    end
    local r = self.marking and self:ActiveMarkBoss()
    if r and r.entry.note and r.unit then return self:BossPlan(r.entry) end
    if self.encounterState then return self.encounterState.plan end
end

function PTK:BossNoteMessage(note)
    return "[TankKit] " .. note.name .. ": " .. note.note
end

function PTK:ShowBossNoteInChat()
    local note = self:CurrentBossNote()
    if note then self:Print(note.name .. ": " .. note.note)
    else self:Print("Target a supported dungeon boss to see its notes.") end
end

function PTK:ShareBossNote()
    if self.preview then self:Print("Preview notes stay private."); return end
    local note = self:CurrentBossNote()
    if not note then self:Print("No supported boss selected."); return end
    if not IsInGroup() or IsInRaid() then self:Print("Join a dungeon party to share boss notes."); return end
    if self.lastNoteShare and GetTime() - self.lastNoteShare < 15 then
        self:Print("Please wait before sharing another boss note."); return
    end
    local message = self:BossNoteMessage(note)
    if #message > 255 then self:Print("That boss note is too long to share."); return end
    local channel = "PARTY"
    local ok = type(SendChatMessage) == "function" and pcall(SendChatMessage, message, channel)
    if ok then self.lastNoteShare = GetTime()
    else self:Print("WoW could not send that note.") end
end

function PTK:CreateNotesUI()
    local button = self:QuietButton(self.frame,"Notes",60,22,function()
        if self.preview then
            local scene=self:PreviewSample();scene.noteClosed=not scene.noteClosed;self:RenderNotes();return
        end
        if self.encounterCue and self.dismissedCue~=self.encounterCue.key and not self.notesOpen then
            self.dismissedCue=self.encounterCue.key
        else self.notesOpen=not self.notesOpen end
        self:RenderNotes()
    end)
    self.notesButton = button
    local layout = self.layout
    button:SetPoint("CENTER", self.frame, "TOPLEFT", layout.start+layout.length+layout.rescueOffset, 27)
    local card = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    self.notesCard = card
    card:SetSize(720, 28); card:SetPoint("TOP", self.frame, "BOTTOM", 0, -8)
    card:SetClampedToScreen(true)
    card:EnableMouse(true)
    self:ApplyPanelSkin(card,skin.shell,skin.trim)
    self.noteBody = card:CreateFontString(nil, "OVERLAY")
    self.noteBody:SetFont(STANDARD_TEXT_FONT, 11, "")
    self.noteBody:SetPoint("LEFT", 10, 0); self.noteBody:SetWidth(591)
    self.noteBody:SetJustifyH("LEFT"); self.noteBody:SetWordWrap(false); self.noteBody:SetMaxLines(1)
    self.noteBody:SetTextColor(unpack(skin.ivory))
    card:SetScript("OnEnter", function()
        local note = self:CurrentBossNote()
        if not note then return end
        GameTooltip:SetOwner(card, "ANCHOR_TOP")
        GameTooltip:SetText(note.name, 0.94, 0.78, 0.47)
        GameTooltip:AddLine(note.note:gsub("{skull}", "Skull"):gsub("{cross}", "Cross"), 0.87, 0.87, 0.86, true)
        local confidence = note.confidence=="forever-wowhead" and "Forever 1.60.1"
            or "Unverified — use your group's plan."
        GameTooltip:AddLine(confidence, 0.55, 0.58, 0.61, true)
        GameTooltip:Show()
    end)
    card:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local share = self:QuietButton(card,"Share party",72,20,function() self:ShareBossNote() end)
    share:SetPoint("RIGHT", -29, 0); self.noteShareButton=share
    local close = self:QuietButton(card,"x",20,20,function()
        if self.preview then
            self:PreviewSample().noteClosed=true;self:RenderNotes();return
        end
        self.notesOpen=false;self.dismissedCue=self.encounterCue and self.encounterCue.key;self:RenderNotes()
    end)
    self.noteCloseButton=close
    close:SetPoint("RIGHT", -5, 0)
    button:Hide(); card:Hide()
end

function PTK:RenderNotes(note,provided)
    if not provided then note=self:CurrentBossNote() end
    if self.preview then
        self.notesButton:SetShown(note~=nil);self.notesCard:SetShown(note~=nil and not self:PreviewSample().noteClosed)
        self.notesCard:ClearAllPoints();self.notesCard:SetPoint("TOP",self.frame,"BOTTOM",0,-8)
        self.notesCard:SetAlpha(1);self.noteShareButton.label:SetText("Preview")
        self.noteShareButton.glow:SetAlpha(0)
        if note then paintNoteBody(self,note.note) end
        return
    end
    if note ~= self.displayedNote then
        self.notesOpen = not not (note and self.db.autoOpenNotes and not self.preview)
        self.displayedNote = note;self.dismissedCue=nil
        self.noteProgress = 0; self.notesCard:Hide()
    end
    self.notesButton:SetShown(note ~= nil)
    local cue=self.db.encounterCues and self.encounterCue
    if not cue then self.dismissedCue=nil end
    local showCue=note and cue and cue.plan==note and cue.key~=self.dismissedCue
    self:AnimateNotes(note ~= nil and (self.notesOpen or showCue), GetTime())
    self.noteShareButton.label:SetText("Share party")
    self.noteShareButton.glow:SetAlpha(self.db.effects and note and .10 or 0)
    if note then
        local body=showCue and cue.text or note.note
        paintNoteBody(self,body,note.name)
    end
end
