local _, Ledger = ...
local gallery
local COLUMNS, ROWS, CELL = 14, 7, 48
local PAGE_SIZE = COLUMNS * ROWS

local function iconID(value)
    if type(value) == "number" then return value > 0 and value or nil end
    if type(value) ~= "string" then return nil end
    local id = Ledger.read(GetFileIDFromPath, value)
    return tonumber(value) or (type(id) == "number" and id > 0 and id) or value
end

function Ledger.macroIconCatalog()
    local candidates, named = {}, {}
    for _, entry in ipairs(Ledger.iconCandidates) do candidates[entry[1]] = entry; named[entry[2]:lower()] = entry end
    local all, relevant, seen = {}, {}, {}
    for _, api in pairs({ GetMacroIcons, GetMacroItemIcons, GetLooseMacroIcons, GetLooseMacroItemIcons }) do
        local values = {}
        local ok, result = pcall(api, values)
        if ok then
            if type(result) == "table" then values = result end
            for _, value in pairs(values) do
                local id = iconID(value)
                local candidate = candidates[id]
                if not candidate and type(id) == "string" then
                    candidate = named[(id:match("[^/\\]+$") or id):lower():gsub("%.blp$", "")]
                    if candidate then id = candidate[1] end
                end
                if id and not seen[id] then
                    seen[id] = true
                    local entry = { id = id, name = candidate and candidate[2] or tostring(id), category = candidate and candidate[3] }
                    all[#all + 1] = entry
                    if candidate then relevant[#relevant + 1] = entry end
                end
            end
        end
    end
    local function sort(a, b) return a.name:lower() < b.name:lower() end
    table.sort(all, sort); table.sort(relevant, sort)
    return all, relevant
end

local function refreshGallery(reset)
    local frame = gallery
    if reset then frame.page = 1 end
    local query = frame.search:GetText():lower()
    local source = frame.showAll and frame.all or frame.relevant
    local matches = {}
    for _, entry in ipairs(source) do
        if query == "" or entry.name:lower():find(query, 1, true) or tostring(entry.id):find(query, 1, true) or (entry.category and entry.category:lower():find(query, 1, true)) then
            matches[#matches + 1] = entry
        end
    end
    local pages = math.max(1, math.ceil(#matches / PAGE_SIZE))
    frame.page = math.max(1, math.min(frame.page, pages))
    for index, cell in ipairs(frame.cells) do
        local entry = matches[(frame.page - 1) * PAGE_SIZE + index]
        cell.entry = entry
        if entry then cell.picture:SetTexture(entry.id); cell:Show() else cell:Hide() end
    end
    frame.count:SetText(string.format("%d icons · Page %d / %d", #matches, frame.page, pages))
    frame.mode:SetText(frame.showAll and "Show PvP / boss candidates" or "Show all macro icons")
    frame.previous:SetEnabled(frame.page > 1); frame.next:SetEnabled(frame.page < pages)
end

local function makeGallery()
    local frame = CreateFrame("Frame", "BiSLedgerIconGallery", UIParent, "BackdropTemplate")
    frame:SetSize(710, 490); frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true)
    frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    frame:SetBackdropColor(.105, .085, .07, 1)
    Ledger.outlineWindow(frame, { .94, .79, .54, 1 })
    if UISpecialFrames then table.insert(UISpecialFrames, frame:GetName()) end
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -12); title:SetText(Ledger.title .. " Icon Catalogue")
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -3, -3)
    frame.search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate"); frame.search:SetSize(300, 26)
    frame.search:SetPoint("TOPLEFT", 22, -42); frame.search:SetAutoFocus(false)
    frame.search:SetScript("OnTextChanged", function() refreshGallery(true) end)
    frame.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.mode = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate"); frame.mode:SetSize(225, 26); frame.mode:SetPoint("LEFT", frame.search, "RIGHT", 15, 0)
    frame.mode:SetScript("OnClick", function() frame.showAll = not frame.showAll; refreshGallery(true) end)
    frame.cells = {}
    for index = 1, PAGE_SIZE do
        local cell = CreateFrame("Button", nil, frame)
        cell:SetSize(CELL - 4, CELL - 4); cell:SetPoint("TOPLEFT", 18 + ((index - 1) % COLUMNS) * CELL, -82 - math.floor((index - 1) / COLUMNS) * CELL)
        cell.picture = cell:CreateTexture(nil, "ARTWORK"); cell.picture:SetAllPoints(); cell.picture:SetTexCoord(.06, .94, .06, .94)
        cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        cell:SetScript("OnEnter", function(self)
            if not GameTooltip or not self.entry then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.entry.name)
            GameTooltip:AddLine("File ID: " .. tostring(self.entry.id), 1, 1, 1)
            if self.entry.category then GameTooltip:AddLine(self.entry.category, .94, .79, .54) end
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        cell:SetScript("OnClick", function(self)
            if self.entry then frame.selection:SetText(tostring(self.entry.id) .. " — " .. self.entry.name); frame.selection:SetFocus(); frame.selection:HighlightText() end
        end)
        frame.cells[index] = cell
    end
    frame.previous = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate"); frame.previous:SetSize(84, 24); frame.previous:SetPoint("BOTTOMLEFT", 18, 39); frame.previous:SetText("Previous")
    frame.next = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate"); frame.next:SetSize(84, 24); frame.next:SetPoint("BOTTOMRIGHT", -18, 39); frame.next:SetText("Next")
    frame.previous:SetScript("OnClick", function() frame.page = frame.page - 1; refreshGallery() end)
    frame.next:SetScript("OnClick", function() frame.page = frame.page + 1; refreshGallery() end)
    frame.count = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"); frame.count:SetPoint("BOTTOM", 0, 44)
    frame.selection = CreateFrame("EditBox", nil, frame, "InputBoxTemplate"); frame.selection:SetSize(650, 25)
    frame.selection:SetPoint("BOTTOM", 0, 8); frame.selection:SetAutoFocus(false); frame.selection:SetText("Click an icon to select its ID and name for copying")
    frame.selection:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame:EnableMouseWheel(true); frame:SetScript("OnMouseWheel", function(_, delta) frame.page = frame.page - delta; refreshGallery() end)
    frame.page = 1; frame:Hide()
    return frame
end

function Ledger.toggleIconGallery()
    if not gallery then gallery = makeGallery() end
    if gallery:IsShown() then gallery:Hide(); return end
    gallery.all, gallery.relevant = Ledger.macroIconCatalog()
    gallery.showAll = #gallery.relevant == 0
    gallery:Show(); refreshGallery(true)
end

SLASH_BISLEDGERICONS1 = "/bisicons"
SlashCmdList.BISLEDGERICONS = Ledger.toggleIconGallery
