local _, Ledger = ...

local ui
local selectedSlot = "head"
local progress, summary
local WIDTH, HEIGHT = 1120, 730
local BOSS_WIDTH, BOSS_HEIGHT = 342, HEIGHT
local PVP_PROGRESS_HEIGHT = 80
local BOSS_MIN_HEIGHT = 218
local BOSS_SET_WIDTH = 135
local REWARD_CONTROL_HEIGHT = 27
local BOSS_ITEM_INDENT = 14
local BOSS_ICON = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local LOOT_ICON = "Interface\\Icons\\INV_Misc_TreasureChest_01"
local PVP_ICON = "Interface\\Icons\\Ability_DualWield"
local PVP_TRACK_HEIGHT = 10
local HONOR_WARNING, HONOR_CAP = 20000, 25000
local PORTRAIT_RING = "Interface\\AddOns\\BiSLedger\\Media\\PortraitRing"
local unpack = unpack or table.unpack
local colors = {
    base = { .105, .085, .070, 1 }, panel = { .145, .118, .096, 1 }, raised = { .205, .166, .127, 1 },
    edge = { .42, .33, .23, 1 }, gold = { .94, .79, .54, 1 }, muted = { .76, .69, .58, 1 },
    white = { .95, .90, .81, 1 }, gray = { .64, .64, .64, 1 }, green = { .52, .80, .61, 1 }, open = { .36, .29, .21, 1 },
    skip = { .46, .44, .42, 1 }, inactive = { .21, .18, .15, 1 }, selected = { .31, .25, .16, 1 },
    owned = { .16, .29, .21, 1 }, red = { .94, .58, .49, 1 }, link = { .64, .83, .69, 1 },
    header = { .16, .095, .06, 1 }, headerText = { 1, .88, .68, 1 }, headerMuted = { .92, .82, .65, 1 },
    headerProgress = { .66, .89, .68, 1 }, headerOpen = { .38, .28, .18, 1 },
    primaryFill = { .18, .36, .25, 1 }, primaryInk = { 1, .96, .84, 1 }, clear = { 0, 0, 0, 0 },
}
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local segmentColors = { reached = colors.green, open = colors.open, skip = colors.skip, inactive = colors.inactive }
local headerSegments = { reached = colors.headerProgress, open = colors.headerOpen, skip = colors.skip, inactive = colors.headerOpen }
local flatBackdrop = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, tileEdge = false }

local outlinedFrames = setmetatable({}, { __mode = "k" })

-- Physical pixels keep the four edges equally thick even at fractional UI scales.
local function sizeOutline(frame)
    local factor = PixelUtil and PixelUtil.GetPixelToUIUnitFactor and PixelUtil.GetPixelToUIUnitFactor()
    local scale = frame:GetEffectiveScale()
    local pixel = factor and factor > 0 and factor < math.huge and scale and scale > 0 and factor / scale or 1
    local thickness = frame.outlinePixels * pixel
    if frame.outlineWidth == thickness then return end
    frame.outlineWidth = thickness
    frame.outline.left:SetWidth(thickness)
    frame.outline.right:SetWidth(thickness)
    frame.outline.top:SetHeight(thickness)
    frame.outline.bottom:SetHeight(thickness)
    if frame.resizeGrip then
        local inset = thickness + 2
        frame.resizeGrip:ClearAllPoints()
        frame.resizeGrip:SetPoint("BOTTOMRIGHT", -inset, inset)
    end
end

local function refreshOutlines()
    for frame in pairs(outlinedFrames) do sizeOutline(frame) end
end

local function tintBorder(frame, color)
    if frame.outline then
        frame:SetBackdropBorderColor(0, 0, 0, 0)
        sizeOutline(frame)
        for _, line in pairs(frame.outline) do
            line:SetColorTexture(unpack(color))
            if line.SetTexelSnappingBias then line:SetTexelSnappingBias(0) end
            if line.SetSnapToPixelGrid then line:SetSnapToPixelGrid(true) end
        end
    else frame:SetBackdropBorderColor(unpack(color)) end
end

local function outline(frame, pixels)
    if frame.outline then return end
    frame.outline = {}
    frame.outlinePixels = pixels or 1
    outlinedFrames[frame] = true
    local edges = {
        { name = "left", first = "TOPLEFT", last = "BOTTOMLEFT" },
        { name = "right", first = "TOPRIGHT", last = "BOTTOMRIGHT" },
        { name = "top", first = "TOPLEFT", last = "TOPRIGHT" },
        { name = "bottom", first = "BOTTOMLEFT", last = "BOTTOMRIGHT" },
    }
    for _, edge in ipairs(edges) do
        local line = frame:CreateTexture(nil, "OVERLAY", nil, 2)
        line:SetPoint(edge.first, frame, edge.first)
        line:SetPoint(edge.last, frame, edge.last)
        frame.outline[edge.name] = line
    end
end

local outlineEvents = CreateFrame("Frame")
outlineEvents:RegisterEvent("UI_SCALE_CHANGED")
outlineEvents:RegisterEvent("DISPLAY_SIZE_CHANGED")
outlineEvents:SetScript("OnEvent", refreshOutlines)

function Ledger.outlineWindow(frame, color)
    frame.themeBorder = color
    outline(frame, 2)
    tintBorder(frame, color)
end

local function enterHover(frame)
    frame.hovered = true
    tintBorder(frame, colors.gold)
end

local function leaveHover(frame)
    if MouseIsOver and MouseIsOver(frame) then return end
    frame.hovered = nil
    tintBorder(frame, frame.themeBorder or colors.edge)
end

local function paintFieldGradient(frame, bg, kind)
    if (kind ~= "header" and kind ~= "paper") or not CreateColor then return end
    if not frame.skinGradient then
        local gradient = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
        gradient:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
        gradient:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
        gradient:SetColorTexture(1, 1, 1, 1)
        frame.skinGradient = gradient
    end
    local gradient = frame.skinGradient
    if not gradient.SetGradient then gradient:Hide(); return end
    local function tone(red, green, blue)
        return CreateColor(math.max(0, math.min(1, bg[1] + red)), math.max(0, math.min(1, bg[2] + green)),
            math.max(0, math.min(1, bg[3] + blue)), 1)
    end
    if kind == "header" then
        gradient:SetGradient("VERTICAL", tone(-.015, -.015, -.015), tone(.10, .075, .04))
    else
        gradient:SetGradient("VERTICAL", tone(-.018, -.025, -.025), tone(.025, .020, .016))
    end
    gradient:Show()
end

local function paint(frame, background, border)
    frame.themeBackground = background or colors.panel
    frame.themeBorder = border or colors.edge
    if frame.skinBackdrop ~= flatBackdrop then
        frame.skinBackdrop = flatBackdrop
        frame:SetBackdrop(flatBackdrop)
    end
    frame:SetBackdropColor(unpack(frame.themeBackground))
    paintFieldGradient(frame, frame.themeBackground, frame.skinKind)
    outline(frame, frame.skinKind == "outer" and 2 or 1)
    tintBorder(frame, frame.hovered and colors.gold or frame.themeBorder)
end

local function tintText(label, color)
    label:SetTextColor(unpack(color))
end

local function tintTexture(texture, color)
    texture:SetColorTexture(unpack(color))
end

local function panel(parent, background, skinKind)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame.skinKind = skinKind or "panel"
    paint(frame, background)
    return frame
end

local function text(parent, size, color, justify)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(FONT, size)
    tintText(label, color or colors.white)
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    return label
end

local function fitText(label, value, width)
    label:SetText(value)
    local measure = label.GetUnboundedStringWidth or label.GetStringWidth
    if not measure or measure(label) <= width then return end
    local length = #value
    while length > 0 do
        -- Remove one UTF-8 character at a time so localized names remain valid.
        while length > 1 and value:byte(length) >= 128 and value:byte(length) <= 191 do length = length - 1 end
        length = length - 1
        label:SetText(value:sub(1, length) .. "...")
        if measure(label) <= width then return end
    end
end

local function place(label, parent, x, y, width, height)
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if width then label:SetWidth(width) end
    if height then label:SetHeight(height) end
end

local function button(parent, caption, width, height, callback)
    local frame = CreateFrame("Button", nil, parent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame.skinKind = "button"
    paint(frame, colors.raised)
    frame.label = text(frame, 12, colors.white, "CENTER")
    frame.label:SetPoint("LEFT", frame, "LEFT", 4, 0)
    frame.label:SetPoint("RIGHT", frame, "RIGHT", -4, 0)
    frame.label:SetText(caption)
    frame:SetScript("OnClick", callback)
    frame:SetScript("OnEnter", enterHover)
    frame:SetScript("OnLeave", leaveHover)
    frame:SetScript("OnHide", function(self)
        self.hovered = nil
        tintBorder(self, self.themeBorder or colors.edge)
    end)
    return frame
end

local function closeButton(parent, size, callback)
    return button(parent, "X", size, size, callback)
end

local function dropdownArrow(control)
    local arrows = {}
    for i = 1, 4 do
        local arrow = control:CreateTexture(nil, "ARTWORK")
        local width = 9 - i * 2
        arrow:SetSize(width, 1)
        arrow:SetPoint("RIGHT", control, "RIGHT", -10 - (8 - width) / 2, 3 - i)
        tintTexture(arrow, colors.muted)
        arrows[i] = arrow
    end
    return arrows
end

local function icon(parent, size)
    local image = parent:CreateTexture(nil, "ARTWORK")
    image:SetSize(size, size)
    image:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    return image
end

local function setClassIcon(image, classFile)
    local known = type(classFile) == "string" and classFile ~= ""
    image:SetShown(known)
    if known then image:SetTexture("Interface\\Icons\\classicon_" .. classFile:lower()) end
end

local function renderSpecSelector(character, list)
    local options, selected = Ledger.specOptions(character), Ledger.listSpec(character, list)
    for index, control in ipairs(ui.specButtons) do
        local option = options[index]
        control.spec = option
        control:SetShown(option ~= nil)
        if option then
            local active = option == selected
            control.picture:SetTexture(option.icon)
            control.picture:SetDesaturated(not active)
            control.picture:SetAlpha(active and 1 or .65)
            paint(control, colors.clear, active and colors.edge or colors.clear)
        end
    end
end

local function editable(parent, width, height)
    local holder = panel(parent, colors.base)
    holder:SetSize(width, height)
    local field = CreateFrame("EditBox", nil, holder)
    field:SetPoint("TOPLEFT", 7, -3)
    field:SetPoint("BOTTOMRIGHT", -7, 3)
    field:SetFontObject(GameFontHighlight)
    tintText(field, colors.white)
    field:SetAutoFocus(false)
    field:SetMaxLetters(255)
    field:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return holder, field
end

local function createRail(parent, width, height, palette)
    local rail = CreateFrame("Frame", nil, parent)
    rail:SetSize(width, height)
    rail.parts, rail.width = {}, width
    rail.height = height
    rail.palette = palette or segmentColors
    return rail
end

local function renderRail(rail, segments, earned)
    local count = math.max(#segments, 1)
    local gap = count > 18 and 1 or 3
    -- Never draw a negative-width segment if a long custom list exceeds the rail.
    if rail.width / count <= gap then gap = 0 end
    local width = (rail.width - gap * (count - 1)) / count
    if rail.partial then rail.partial:Hide() end
    for i = 1, count do
        local part = rail.parts[i]
        if not part then
            part = rail:CreateTexture(nil, "ARTWORK")
            rail.parts[i] = part
        end
        local kind = segments[count - i + 1] or "inactive"
        local fraction = earned and math.max(0, math.min(1, earned - i + 1)) or 0
        if earned and #segments > 0 then kind = fraction == 1 and "reached" or "open" end
        part:ClearAllPoints()
        part:SetPoint("LEFT", rail, "LEFT", (i - 1) * (width + gap), 0)
        part:SetSize(width, rail.height)
        tintTexture(part, rail.palette[kind] or rail.palette.inactive)
        part:Show()
        if fraction > 0 and fraction < 1 then
            if not rail.partial then rail.partial = rail:CreateTexture(nil, "OVERLAY") end
            rail.partial:ClearAllPoints()
            rail.partial:SetPoint("LEFT", part, "LEFT", 0, 0)
            rail.partial:SetSize(width * fraction, rail.height)
            tintTexture(rail.partial, rail.palette.reached)
            rail.partial:Show()
        end
    end
    for i = count + 1, #rail.parts do rail.parts[i]:Hide() end
end

local function showTooltip(owner, entry, anchor, character)
    if not entry or not GameTooltip then return end
    local info = Ledger.itemInfo(entry, character)
    local link = type(info.link) == "number" and ("item:" .. info.link) or info.link
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    if not link or not pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:SetText(info.name) end
    if entry.rank then GameTooltip:AddLine("Rank #" .. entry.rank, 1, .82, .35) end
    if entry.guideRank then GameTooltip:AddLine("Guide rank: " .. entry.guideRank, 1, .82, .35) end
    GameTooltip:AddLine(info.source or "Acquisition source not recorded", 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
end

local function linkItem(entry)
    if not entry or not IsModifiedClick then return end
    local chat, dress = IsModifiedClick("CHATLINK"), IsModifiedClick("DRESSUP")
    if not chat and not dress then return end
    local link = Ledger.itemInfo(entry).link
    if type(link) ~= "string" then return end
    if link:find("|Hitem:", 1, true) and HandleModifiedItemClick and HandleModifiedItemClick(link) then return end
    if dress and DressUpItemLink then DressUpItemLink(link)
    elseif chat and link:find("|Hitem:", 1, true) then
        local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
        if insert then insert(link) end
    end
end

local function setItemName(label, info)
    label:SetText(info.name)
    local quality = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
    if quality then label:SetTextColor(quality.r, quality.g, quality.b)
    else tintText(label, colors.white) end
end

local function showMessage(message, isError)
    if not ui or not ui.message then return end
    ui.message:SetText(message or "")
    tintText(ui.message, isError and colors.red or colors.green)
    if not ui.notice then return end
    local generation = (ui.noticeGeneration or 0) + 1
    ui.noticeGeneration = generation
    ui.notice:SetShown(message ~= nil and message ~= "")
    if message and message ~= "" and C_Timer and C_Timer.After then
        C_Timer.After(3, function() if ui.noticeGeneration == generation then ui.notice:Hide() end end)
    end
end

local SEARCH_ROWS = 7

local function closeMenu()
    if ui and ui.menu then ui.menu:Hide(); ui.menu.owner = nil end
    if ui and ui.bossShade then ui.bossShade:Hide() end
end

local function cancelDrag()
    if not ui or not ui.drag then return end
    ui.drag.row:SetAlpha(1)
    ui.drag = nil
    ui.dropLine:Hide()
    ui.scroll:SetScript("OnUpdate", nil)
end

local function cancelSearch()
    if not ui or not ui.searchPanel then return end
    ui.searchGeneration = (ui.searchGeneration or 0) + 1
    ui.searchResults, ui.searchQuery, ui.searchOffset, ui.searchIndex = {}, nil, 0, nil
    ui.searchPanel:Hide()
    if ui.searchShade then ui.searchShade:Hide() end
    if GameTooltip then GameTooltip:Hide() end
end

local function dismissSearch()
    cancelSearch()
    if ui.itemEdit then
        ui.itemEdit:ClearFocus()
        if ui.itemEdit:GetText() ~= "" then ui.itemEdit:SetText("") end
    end
end

local function activeSlot(key)
    cancelDrag()
    selectedSlot = key
    closeMenu()
    dismissSearch()
    ui.scroll:SetVerticalScroll(0)
    showMessage("")
    Ledger.refreshUI()
end

local function refreshAfterEdit(message)
    showMessage(message or "")
    if Ledger.selectedGUID == Ledger.playerGUID then Ledger.refreshInventory() else Ledger.refreshUI() end
end

local function addEntry(value, metadata)
    local success, errorMessage = Ledger.addItem(selectedSlot, value, metadata)
    if not success then showMessage(errorMessage, true); return end
    dismissSearch()
    refreshAfterEdit("Added to ranked list.")
end

local function chooseSearchResult(index)
    local candidate = ui.searchResults and ui.searchResults[index]
    if not candidate then return end
    local rank = Ledger.searchCandidateRank(selectedSlot, candidate)
    if rank then showMessage("Already ranked #" .. rank .. " in this slot.", true); return end
    addEntry(candidate.value, candidate)
end

local function renderSearchResults()
    if not ui.searchPanel or not ui.searchPanel:IsShown() then return end
    local results, offset = ui.searchResults or {}, ui.searchOffset or 0
    local total = #results
    local maximum = math.max(0, total - SEARCH_ROWS)
    offset = math.min(maximum, math.max(0, offset))
    ui.searchOffset = offset
    local slot = Ledger.bySlot[selectedSlot]
    ui.searchHeading:SetText("Search " .. slot.label .. " gear")
    ui.searchCount:SetText(total == 0 and "0 matches" or string.format("%d-%d of %d", offset + 1, math.min(offset + SEARCH_ROWS, total), total))
    ui.searchEmpty:SetShown(total == 0)
    ui.searchPanel:SetHeight(total == 0 and 91 or 36 + math.min(SEARCH_ROWS, total) * 33)
    local records = Ledger.records(Ledger.character())
    for index, row in ipairs(ui.searchRows) do
        local resultIndex = offset + index
        local candidate = results[resultIndex]
        if not candidate then row:Hide()
        else
            local entry = Ledger.parseItem(candidate.value)
            entry.name, entry.equipType, entry.source = candidate.name, candidate.equipType, candidate.source
            row.entry, row.resultIndex = entry, resultIndex
            local info = Ledger.itemInfo(entry)
            row.picture:SetTexture(info.icon)
            setItemName(row.itemName, info)
            local details = candidate.itemLevel > 0 and ("Item level " .. candidate.itemLevel) or "Gear"
            if candidate.requiredLevel > 0 then details = details .. "  |  Req " .. candidate.requiredLevel end
            if info.source then details = details .. "  |  " .. info.source
            elseif candidate.obtainable == false then details = details .. "  |  Availability unconfirmed" end
            row.details:SetText(details)
            local ranked = Ledger.searchCandidateRank(selectedSlot, candidate)
            local owned = Ledger.ownership(entry, records).count > 0
            row.status:SetText(ranked and "Rank #" .. ranked or owned and "Owned" or "")
            tintText(row.status, ranked and colors.muted or owned and colors.green or colors.gold)
            row.borderColor = resultIndex == ui.searchIndex and colors.gold or colors.edge
            paint(row, resultIndex == ui.searchIndex and colors.selected or colors.panel, row.borderColor)
            row:Show()
        end
    end
end

local function runSearch(value)
    value = Ledger.trim(value)
    if Ledger.isDirectItemInput(value) or #Ledger.normalizeName(value) < 2 then cancelSearch(); return end
    ui.searchQuery = value
    ui.searchResults = Ledger.searchItems(selectedSlot, value, Ledger.character())
    ui.searchOffset = 0
    ui.searchIndex = #ui.searchResults > 0 and 1 or nil
    if ui.searchShade then ui.searchShade:Show() end
    ui.searchPanel:Show()
    renderSearchResults()
end

local function queueSearch(value)
    if not ui.searchPanel then return end
    if Ledger.isDirectItemInput(value) or #Ledger.normalizeName(value) < 2 then cancelSearch(); return end
    if ui.searchShade then ui.searchShade:Show() end
    -- Ignore the result of a debounced query once the player changes the field or slot.
    ui.searchGeneration = (ui.searchGeneration or 0) + 1
    local generation = ui.searchGeneration
    if ui.searchQuery ~= Ledger.trim(value) then ui.searchPanel:Hide() end
    local function perform()
        if ui.frame:IsShown() and generation == ui.searchGeneration and ui.itemEdit:GetText() == value then runSearch(value) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.12, perform) else perform() end
end

local function changeSearchOffset(delta)
    local total = #(ui.searchResults or {})
    ui.searchOffset = math.max(0, math.min(math.max(0, total - SEARCH_ROWS), (ui.searchOffset or 0) + delta))
    if ui.searchIndex and (ui.searchIndex <= ui.searchOffset or ui.searchIndex > ui.searchOffset + SEARCH_ROWS) then
        ui.searchIndex = ui.searchOffset + 1
    end
    renderSearchResults()
end

local function moveSearchSelection(delta)
    if not ui.searchPanel:IsShown() or #(ui.searchResults or {}) == 0 then return end
    ui.searchIndex = math.max(1, math.min(#ui.searchResults, (ui.searchIndex or 1) + delta))
    if ui.searchIndex <= ui.searchOffset then ui.searchOffset = ui.searchIndex - 1 end
    if ui.searchIndex > ui.searchOffset + SEARCH_ROWS then ui.searchOffset = ui.searchIndex - SEARCH_ROWS end
    renderSearchResults()
end

local function submitItemInput(value)
    if Ledger.isDirectItemInput(value) then addEntry(value); return end
    if #Ledger.normalizeName(value) < 2 then showMessage("Type at least two characters to search by name.", true); return end
    if ui.searchQuery ~= Ledger.trim(value) or not ui.searchPanel:IsShown() then runSearch(value) end
    if ui.searchIndex then chooseSearchResult(ui.searchIndex)
    else showMessage("No matching gear. Try another name.", true) end
end

local function makeSearchPanel(parent, anchor)
    local popup = panel(parent, colors.base, "outer")
    popup:SetSize(389, 267)
    popup:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 5)
    popup:SetFrameLevel(parent:GetFrameLevel() + 30)
    popup:EnableMouse(true)
    popup:EnableMouseWheel(true)
    popup:SetScript("OnMouseWheel", function(_, delta) changeSearchOffset(-delta * 3) end)
    ui.searchPanel, ui.searchRows, ui.searchResults = popup, {}, {}
    ui.searchHeading = text(popup, 13, colors.gold); place(ui.searchHeading, popup, 8, -7, 220, 17)
    ui.searchCount = text(popup, 11, colors.muted, "RIGHT"); place(ui.searchCount, popup, 242, -9, 108, 15)
    local close = button(popup, "X", 24, 22, dismissSearch); close:SetPoint("TOPRIGHT", -5, -4)
    for index = 1, SEARCH_ROWS do
        local row = button(popup, "", 377, 32, function(self) chooseSearchResult(self.resultIndex) end)
        row.label:Hide()
        row:SetPoint("TOPLEFT", 6, -30 - (index - 1) * 33)
        row.picture = icon(row, 27); row.picture:SetPoint("LEFT", 4, 0)
        row.itemName = text(row, 12, colors.white); place(row.itemName, row, 37, -2, 246, 14)
        row.details = text(row, 10, colors.muted); place(row.details, row, 37, -16, 258, 13)
        row.status = text(row, 10, colors.gold, "RIGHT"); place(row.status, row, 287, -7, 83, 17)
        row:EnableMouseWheel(true); row:SetScript("OnMouseWheel", function(_, delta) changeSearchOffset(-delta * 3) end)
        row:SetScript("OnEnter", function(self)
            tintBorder(self, colors.gold)
            showTooltip(self, self.entry)
        end)
        row:SetScript("OnLeave", function(self)
            tintBorder(self, self.borderColor or colors.edge)
            if GameTooltip then GameTooltip:Hide() end
        end)
        ui.searchRows[index] = row
    end
    ui.searchEmpty = text(popup, 13, colors.muted, "CENTER")
    place(ui.searchEmpty, popup, 9, -32, 371, 50); ui.searchEmpty:SetWordWrap(true)
    ui.searchEmpty:SetText("No items in this slot match your search. Try a shorter name.")
    popup:Hide()
end

local MENU_ROWS = 9
local function redrawMenu()
    local menu = ui.menu
    local start, options, limit = menu.offset, menu.options, menu.limit
    for index, row in ipairs(menu.rows) do
        local option = index <= limit and options[start + index]
        row.option = option
        if option then
            row:SetWidth(menu:GetWidth() - 10)
            row:SetEnabled(not option.header)
            local iconColumn = option.classFile or option.iconColumn
            local left, right = iconColumn and 29 or 6, option.count ~= nil and 42 or 5
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", left, 0)
            row.label:SetPoint("RIGHT", -right, 0)
            row.label:SetFont(FONT, option.header and 11 or 12)
            fitText(row.label, (option.header or iconColumn) and option.label or (option.selected and "*  " or "   ") .. option.label, row:GetWidth() - left - right)
            if option.count ~= nil then
                if not row.count then
                    row.count = text(row, 11, colors.muted, "RIGHT")
                    row.count:SetWidth(36); row.count:SetPoint("RIGHT", -5, 0)
                end
                row.count:SetText("(" .. option.count .. ")"); row.count:Show()
                tintText(row.count, option.selected and colors.gold or colors.white)
            elseif row.count then row.count:Hide() end
            if option.classFile or option.spec then
                if not row.optionIcon then row.optionIcon = icon(row, 18); row.optionIcon:SetPoint("LEFT", 6, 0) end
                if option.classFile then setClassIcon(row.optionIcon, option.classFile)
                else row.optionIcon:SetTexture(option.spec.icon); row.optionIcon:Show() end
            elseif row.optionIcon then row.optionIcon:Hide() end
            tintText(row.label, option.danger and colors.red or (option.header or option.selected) and colors.gold or colors.white)
            paint(row, option.header and colors.base or option.selected and colors.selected or colors.raised,
                option.header and colors.clear or option.selected and colors.gold or colors.edge)
            row:Show()
        else row:Hide() end
    end
    menu.footer:SetText(#options > limit and (start + 1 .. "-" .. math.min(start + limit, #options) .. " / " .. #options .. "   Scroll") or "")
    menu:SetHeight(10 + math.min(limit, #options) * 26 + (#options > limit and 17 or 0))
end

local function scrollMenu(delta)
    local menu = ui.menu
    menu.offset = math.max(0, math.min(math.max(0, #menu.options - menu.limit), menu.offset + delta))
    redrawMenu()
end

local function openMenu(owner, options, above, minimumWidth, rightAligned, side, limit)
    if ui.menu and ui.menu:IsShown() and ui.menu.owner == owner then closeMenu(); return end
    dismissSearch()
    local bossMenu = owner == ui.bossSelector or owner == ui.bossScope
    local menuParent = bossMenu and ui.bossPanel or ui.frame
    if not ui.menu then
        local menu = panel(menuParent, colors.base, "outer")
        menu:SetFrameStrata("TOOLTIP")
        menu:SetFrameLevel(ui.frame:GetFrameLevel() + 100)
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true); menu:EnableMouseWheel(true)
        menu:SetScript("OnMouseWheel", function(_, delta) scrollMenu(-delta) end)
        menu.rows = {}
        for index = 1, MENU_ROWS do
            local row = button(menu, "", 180, 24, function(self)
                local option = self.option
                if not option or option.header then return end
                closeMenu()
                if option.callback then option.callback() end
            end)
            row:SetPoint("TOPLEFT", 5, -5 - (index - 1) * 26)
            row.label:SetJustifyH("LEFT")
            row:EnableMouseWheel(true); row:SetScript("OnMouseWheel", function(_, delta) scrollMenu(-delta) end)
            menu.rows[index] = row
        end
        menu.footer = text(menu, 10, colors.muted, "CENTER")
        menu.footer:SetPoint("BOTTOM", 0, 4)
        ui.menu = menu
    end
    local menu = ui.menu
    menu:SetParent(menuParent)
    menu:SetFrameLevel(menuParent:GetFrameLevel() + 100)
    menu.owner, menu.options, menu.offset, menu.limit = owner, options, 0, limit or MENU_ROWS
    menu:ClearAllPoints()
    menu:SetWidth(math.max(owner:GetWidth(), minimumWidth or 174))
    if side then menu:SetPoint("TOPLEFT", ui.frame, "TOPRIGHT", 8, owner:GetTop() - ui.frame:GetTop())
    elseif above and rightAligned then menu:SetPoint("BOTTOMRIGHT", owner, "TOPRIGHT", 0, 3)
    elseif above then menu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 3)
    elseif rightAligned then menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -3)
    else menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -3) end
    redrawMenu()
    menu:Show()
    if ui.bossShade then ui.bossShade:SetShown(bossMenu) end
end

local function relativeScale(frame)
    return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

local function fittedScale(value, width, height)
    local maximum = math.min((UIParent:GetWidth() - 16) / width, (UIParent:GetHeight() - 16) / height)
    return math.max(math.min(.4, maximum), math.min(tonumber(value) or 1, maximum))
end

local function rootPosition(frame)
    local scale = relativeScale(frame)
    local left, top = frame:GetLeft(), frame:GetTop()
    return left and left * scale - (UIParent:GetLeft() or 0), top and top * scale - (UIParent:GetBottom() or 0)
end

local function placeScaled(frame, scale, left, top, totalWidth, totalHeight)
    local width = (totalWidth or frame:GetWidth()) * scale
    local height = (totalHeight or frame:GetHeight()) * scale
    local rootWidth, rootHeight = UIParent:GetWidth(), UIParent:GetHeight()
    left = math.max(0, math.min(rootWidth - width, left or (rootWidth - width) / 2))
    top = math.max(height, math.min(rootHeight, top or (rootHeight + height) / 2))
    frame:SetScale(scale)
    refreshOutlines()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / scale, top / scale)
end

local function dockRewards()
    local boss, frame = ui.bossPanel, ui.frame
    boss:SetClampedToScreen(false)
    boss:SetScale(relativeScale(frame))
    refreshOutlines()
    boss:ClearAllPoints()
    boss:SetHeight(HEIGHT)
    boss:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
    ui.bossHeightGrip:Hide()
end

local function rewardDocked()
    return ui.bossPanel:IsShown() and not ui.bossStandalone
end

local function attachedBounds()
    return WIDTH + BOSS_WIDTH, HEIGHT
end

local function positionSidePanel(sidePanel)
    local frame = ui.frame
    if sidePanel == ui.bossPanel then
        local left, top = rootPosition(frame)
        local width, height = attachedBounds()
        local scale = fittedScale(relativeScale(frame), width, height)
        placeScaled(frame, scale, left, top, width, height)
        dockRewards()
        return
    end
    local right = frame:GetRight()
    local scale = relativeScale(frame)
    local rootRight = UIParent:GetRight() or UIParent:GetWidth()
    sidePanel:ClearAllPoints()
    if not right or (right + sidePanel:GetWidth() + 8) * scale <= rootRight then
        sidePanel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0)
    else
        sidePanel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -68)
    end
end

local function updateScaleDrag(grip)
    local drag = grip.scaleDrag
    if not drag then return end
    local x, y = GetCursorPosition()
    local rootScale = UIParent:GetEffectiveScale()
    local dx, dy = x / rootScale - drag.x, drag.y - y / rootScale
    local change = (dx * drag.width + dy * drag.height) / (drag.width ^ 2 + drag.height ^ 2)
    local scale = fittedScale(drag.scale + change, drag.totalWidth, drag.totalHeight)
    placeScaled(drag.frame, scale, drag.left, drag.top, drag.totalWidth, drag.totalHeight)
    Ledger.db.settings.ledgerScale = scale
    if drag.docked then dockRewards() end
    if drag.frame == ui.frame and ui.settings:IsShown() then positionSidePanel(ui.settings) end
end

local function stopScaleDrag(grip)
    if grip.scaleDrag then updateScaleDrag(grip) end
    grip.scaleDrag = nil
    grip:SetScript("OnUpdate", nil)
end

local function createScaleGrip(frame)
    local grip = CreateFrame("Button", nil, frame)
    frame.resizeGrip = grip
    local inset = frame.outlineWidth + 2
    grip:SetSize(18, 18); grip:SetPoint("BOTTOMRIGHT", -inset, inset); grip:SetFrameLevel(frame:GetFrameLevel() + 25)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function(self)
        closeMenu(); cancelSearch()
        local x, y = GetCursorPosition()
        local rootScale = UIParent:GetEffectiveScale()
        local left, top = rootPosition(frame)
        local docked = rewardDocked()
        local width, height = frame:GetWidth(), frame:GetHeight()
        local totalWidth, totalHeight = width, height
        if docked then totalWidth, totalHeight = attachedBounds() end
        self.scaleDrag = { frame = frame, x = x / rootScale, y = y / rootScale, left = left, top = top,
            scale = relativeScale(frame), width = width, height = height,
            totalWidth = totalWidth, totalHeight = totalHeight, docked = docked }
        self:SetScript("OnUpdate", updateScaleDrag)
    end)
    grip:SetScript("OnDragStop", stopScaleDrag)
    grip:SetScript("OnMouseUp", stopScaleDrag)
    grip:SetScript("OnHide", function(self) self.scaleDrag = nil; self:SetScript("OnUpdate", nil) end)
    grip:SetScript("OnEnter", function(self)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT"); GameTooltip:SetText("Drag to scale"); GameTooltip:Show() end
    end)
    grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return grip
end

local function showSettings()
    closeMenu()
    cancelSearch()
    if ui.settings:IsShown() then ui.settings:Hide()
    else
        if ui.bossPanel:IsShown() then ui.bossPanel:Hide() end
        positionSidePanel(ui.settings); ui.settings:Show()
    end
end

local function bossScrollTo(value)
    local height = ui.bossScroll:GetHeight()
    local maximum = math.max(0, (ui.bossRowsHeight or 0) - height)
    value = math.max(0, math.min(maximum, value))
    ui.bossScroll:SetVerticalScroll(value)
end

local function layoutBossScroll()
    local top = 62
    local width = ui.bossPanel:GetWidth() - 26
    if ui.bossSelector:IsShown() then
        ui.bossSelector:SetWidth(width - (ui.bossScope:IsShown() and BOSS_SET_WIDTH + 6 or 0))
        ui.bossSelector:ClearAllPoints(); ui.bossSelector:SetPoint("TOPLEFT", 13, -top)
    end
    if ui.bossSelector:IsShown() or ui.bossScope:IsShown() then top = top + 37 end
    if ui.pvpProgress:IsShown() then
        ui.pvpProgress:ClearAllPoints(); ui.pvpProgress:SetPoint("TOPLEFT", ui.bossPanel, "TOPLEFT", 13, -top)
        top = top + PVP_PROGRESS_HEIGHT
    end
    ui.bossSelector.label:SetFont(FONT, ui.bossScope:IsShown() and 11 or 12)
    fitText(ui.bossSelector.label, ui.bossSelector.fullLabel or "", ui.bossSelector:GetWidth() - 24)
    fitText(ui.bossScope.label, ui.bossScope.fullLabel or "All gear sets", ui.bossScope:GetWidth() - (ui.bossScope.specIcon:IsShown() and 45 or 24))
    local height = math.max(1, ui.bossPanel:GetHeight() - top - 16)
    ui.bossScroll:ClearAllPoints(); ui.bossScroll:SetPoint("TOPLEFT", 13, -top)
    ui.bossScroll:SetSize(width, height)
    ui.bossShade:ClearAllPoints()
    if ui.pvpProgress:IsShown() then
        ui.bossShade:SetPoint("TOPLEFT", ui.pvpProgress, "TOPLEFT")
        ui.bossShade:SetPoint("BOTTOMRIGHT", ui.bossScroll, "BOTTOMRIGHT")
    else ui.bossShade:SetAllPoints(ui.bossScroll) end
    ui.bossContent:SetWidth(width)
    ui.bossContent:SetHeight(math.max(height, ui.bossRowsHeight or 0))
    if ui.bossScroll.UpdateScrollChildRect then ui.bossScroll:UpdateScrollChildRect() end
    ui.bossEmpty:ClearAllPoints(); place(ui.bossEmpty, ui.bossPanel, 25, -top - 20, width - 24, 70)
    bossScrollTo(ui.bossScroll:GetVerticalScroll())
end

local function fittedBossHeight(value, scale)
    local maximum = math.max(1, (UIParent:GetHeight() - 16) / scale)
    local minimum = BOSS_MIN_HEIGHT + (ui.rewardMode == "pvp" and PVP_PROGRESS_HEIGHT or 0)
    return math.max(math.min(minimum, maximum), math.min(tonumber(value) or BOSS_HEIGHT, maximum))
end

local function createBossHeightGrip(frame)
    local grip = CreateFrame("Button", nil, frame)
    frame.resizeGrip = grip
    local inset = frame.outlineWidth + 2
    grip:SetSize(18, 18); grip:SetPoint("BOTTOMRIGHT", -inset, inset); grip:SetFrameLevel(frame:GetFrameLevel() + 25)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:RegisterForDrag("LeftButton")
    local function update(self)
        local drag = self.heightDrag
        if not drag then return end
        local _, y = GetCursorPosition()
        local change = (drag.y - y) / UIParent:GetEffectiveScale() / drag.scale
        local height = fittedBossHeight(drag.height + change, drag.scale)
        frame:SetHeight(height)
        placeScaled(frame, drag.scale, drag.left, drag.top)
        Ledger.db.settings.bossHeight = height
        layoutBossScroll()
    end
    local function stop(self)
        if self.heightDrag then update(self) end
        self.heightDrag = nil; self:SetScript("OnUpdate", nil)
    end
    grip:SetScript("OnDragStart", function(self)
        closeMenu()
        local _, y = GetCursorPosition()
        local left, top = rootPosition(frame)
        self.heightDrag = { y = y, left = left, top = top, scale = relativeScale(frame), height = frame:GetHeight() }
        self:SetScript("OnUpdate", update)
    end)
    grip:SetScript("OnDragStop", stop); grip:SetScript("OnMouseUp", stop)
    grip:SetScript("OnHide", function(self) self.heightDrag = nil; self:SetScript("OnUpdate", nil) end)
    grip:SetScript("OnEnter", function(self)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT"); GameTooltip:SetText("Drag to change height"); GameTooltip:Show() end
    end)
    grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return grip
end

local function scrollBossList(_, delta)
    closeMenu()
    if GameTooltip then GameTooltip:Hide() end
    bossScrollTo(ui.bossScroll:GetVerticalScroll() - delta * 61)
end

local function makeBossItem(parent)
    local width = BOSS_WIDTH - 26 - BOSS_ITEM_INDENT
    local row = button(parent, "", width, 39, function(self) linkItem(self.item.entry) end)
    row.label:Hide()
    local imageButton = CreateFrame("Button", nil, row)
    imageButton:SetSize(30, 30); imageButton:SetPoint("LEFT", 5, 0)
    row.picture = icon(imageButton, 30); row.picture:SetPoint("CENTER")
    row.imageButton = imageButton
    row.name = text(row, 12, colors.white); place(row.name, row, 42, -4, width - 49, 16)
    row.details = text(row, 10, colors.muted); place(row.details, row, 42, -20, width - 49, 15)
    local rate = CreateFrame("Button", nil, row)
    rate:SetSize(65, 15); rate:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 2); rate:Hide()
    rate.label = text(rate, 11, colors.muted, "RIGHT"); rate.label:SetAllPoints(rate)
    rate:SetScript("OnEnter", function(self)
        enterHover(row)
        local observation = row.item.dropObservation
        if not GameTooltip or not observation then return end
        local percentage, low, high, reliability = Ledger.dropRateSummary(observation)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(observation.token and "Observed tier-token drop rate" or "Observed Forever drop rate")
        GameTooltip:AddLine(string.format("%.1f%% (%d of %d observed loots)", percentage, observation.drops, observation.samples), 1, .82, .35, true)
        GameTooltip:AddLine(string.format("95%% confidence interval: %.1f%%–%.1f%%", low, high), 1, 1, 1, true)
        GameTooltip:AddLine(reliability .. " sample reliability", 1, 1, 1)
        GameTooltip:AddLine(observation.npc .. " · " .. observation.source, .76, .69, .58, true)
        GameTooltip:Show()
    end)
    rate:SetScript("OnLeave", function() leaveHover(row); if GameTooltip then GameTooltip:Hide() end end)
    rate:SetScript("OnClick", function() linkItem(row.item.entry) end)
    rate:EnableMouseWheel(true); rate:SetScript("OnMouseWheel", scrollBossList)
    row.rateBadge = rate
    row.specIcons = {}
    for index = 1, 3 do
        local badge = CreateFrame("Button", nil, row)
        badge:SetSize(18, 18); badge:Hide()
        badge.picture = icon(badge, 18); badge.picture:SetPoint("CENTER")
        badge:SetScript("OnEnter", function(self)
            enterHover(row)
            if not GameTooltip or not self.spec then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.spec.name)
            for _, gearSet in ipairs(row.item.sets) do
                if gearSet.specIndex == self.specIndex then GameTooltip:AddLine(gearSet.label, 1, .82, .35, true) end
            end
            GameTooltip:Show()
        end)
        badge:SetScript("OnLeave", function()
            leaveHover(row)
            if GameTooltip then GameTooltip:Hide() end
        end)
        badge:SetScript("OnClick", function() linkItem(row.item.entry) end)
        badge:EnableMouseWheel(true); badge:SetScript("OnMouseWheel", scrollBossList)
        row.specIcons[index] = badge
    end
    imageButton:SetScript("OnEnter", function(self)
        enterHover(row)
        showTooltip(self, row.item.entry, "ANCHOR_LEFT", ui.rewardCharacter)
        if GameTooltip then
            if ui.bossStandalone then
                for _, gearSet in ipairs(row.item.sets) do
                    GameTooltip:AddLine((gearSet.label or "Gear set") .. " - " .. table.concat(gearSet.slots, " / "), 1, .82, .35, true)
                end
            else GameTooltip:AddLine(table.concat(row.item.slots, " / "), 1, .82, .35, true) end
            GameTooltip:Show()
        end
    end)
    imageButton:SetScript("OnLeave", function()
        leaveHover(row)
        if GameTooltip then GameTooltip:Hide() end
    end)
    imageButton:SetScript("OnClick", function() linkItem(row.item.entry) end)
    row:EnableMouseWheel(true); row:SetScript("OnMouseWheel", scrollBossList)
    imageButton:EnableMouseWheel(true); imageButton:SetScript("OnMouseWheel", scrollBossList)
    return row
end

local function renderBossSpecs(row, item)
    local observation = item.dropObservation
    row.rateBadge:SetShown(observation ~= nil)
    if observation then
        local percentage, _, _, reliability = Ledger.dropRateSummary(observation)
        local caption = percentage < .05 and "<0.1%" or string.format("~%.1f%%", percentage)
        row.rateBadge.label:SetText(caption)
        tintText(row.rateBadge.label, reliability == "Low" and colors.gray or reliability == "Higher" and colors.green or colors.white)
    end
    local count = 0
    if ui.bossAllSets then
        for index = 1, #row.specIcons do
            local spec = item.specs[index]
            if spec then
                count = count + 1
                local badge = row.specIcons[count]
                badge.spec, badge.specIndex = spec, index
                badge.picture:SetTexture(spec.icon)
            end
        end
    end
    for index, badge in ipairs(row.specIcons) do
        badge:SetShown(index <= count)
        if index <= count then
            badge:ClearAllPoints()
            badge:SetPoint(observation and "TOPRIGHT" or "RIGHT", row, observation and "TOPRIGHT" or "RIGHT", -6 - (count - index) * 21, observation and -2 or 0)
        else badge.spec, badge.specIndex = nil, nil end
    end
    local fullWidth = row:GetWidth() - 49
    local width = fullWidth - (count > 0 and count * 21 + 4 or 0)
    row.name:SetWidth(width); row.details:SetWidth(observation and fullWidth - row.rateBadge:GetWidth() - 4 or width)
end

local function bossPortrait(heading, boss)
    local key = boss.npc and boss.npc > 0 and boss.npc or boss.name
    if heading.portraitKey ~= key then
        heading.portraitKey, heading.portraitReady = key, false
        heading.picture:SetTexture(Ledger.bossFallbackIcon(boss))
    end
    if heading.portraitReady then return end
    if not boss.display or boss.display == 0 then
        local guid = Ledger.read(UnitGUID, "target")
        local npc = guid and Ledger.read(C_CreatureInfo and C_CreatureInfo.GetCreatureID, guid)
        if npc and npc == boss.npc and SetPortraitTexture then pcall(SetPortraitTexture, heading.picture, "target") end
    end
    Ledger.requestBossPortrait(boss, heading, function(owner, display)
        if owner.portraitKey == key and display then
            owner.portraitReady = pcall(SetPortraitTextureFromCreatureDisplayID, owner.picture, display)
        end
    end)
end

local function setLootTitle(title, texture)
    ui.bossTitle:SetText(title)
    local width = ui.bossPanel:GetWidth() - 99 - (ui.bossSwap:IsShown() and 33 or 0)
    ui.bossTitle:SetWidth(width)
    ui.bossTitle:SetFont(FONT, width < 125 and 13 or width < 175 and 16 or 19)
    ui.bossTitle:SetWordWrap(width < 175)
    ui.bossHeaderIcon:SetTexture(texture or LOOT_ICON)
    local pvp = texture == PVP_ICON
    -- Crop the icon's baked-in frame and blend its black background into the header.
    local inset = pvp and .08 or 0
    ui.bossHeaderIcon:SetTexCoord(inset, 1 - inset, inset, 1 - inset)
    ui.bossHeaderIcon:SetBlendMode(pvp and "ADD" or "BLEND")
end

local function pointsText(points)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(points) or tostring(points)
end

local function pvpProgressText(group, ranks, thresholds, first, last)
    local p = group.progress
    if not p then return "Progress unavailable" end
    if ranks then
        local total = Ledger.pvpTotalProgress(p, thresholds, first, last)
        return "Rank " .. p.level .. (total and (" · " .. pointsText(total) .. " / " .. pointsText(thresholds[last]) .. " RP") or "")
    end
    local name = Ledger.pvpStandingName(p.level)
    if p.level >= last then return name end
    return name .. (p.maximum > 0 and (" · " .. pointsText(p.value) .. " / " .. pointsText(p.maximum)) or "")
end

local function pvpRankImage(image, rank, faction)
    local texture, atlas = Ledger.pvpRankTexture(rank, faction)
    if atlas and image.SetAtlas then image:SetAtlas(atlas)
    else image:SetTexture(texture or LOOT_ICON); image:SetTexCoord(0, 1, 0, 1) end
end

local function makeLootHeading()
    local heading = CreateFrame("Frame", nil, ui.bossContent)
    heading:SetSize(BOSS_WIDTH - 26, 36)
    heading.ribbon = panel(heading, colors.raised)
    heading.ribbon:SetSize(BOSS_WIDTH - 26 - 28, 36); heading.ribbon:SetPoint("LEFT", 28, 0)
    local portrait = CreateFrame("Frame", nil, heading)
    portrait:SetSize(60, 60); portrait:SetPoint("LEFT", -2, 0); portrait:SetFrameLevel(heading.ribbon:GetFrameLevel() + 1)
    heading.picture = icon(portrait, 50); heading.picture:SetPoint("CENTER"); heading.picture:SetTexCoord(0, 1, 0, 1)
    heading.portraitMask = portrait:CreateMaskTexture()
    heading.portraitMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    heading.portraitMask:SetSize(50, 50); heading.portraitMask:SetPoint("CENTER")
    heading.picture:AddMaskTexture(heading.portraitMask)
    heading.ring = portrait:CreateTexture(nil, "OVERLAY"); heading.ring:SetAllPoints(portrait); heading.ring:SetTexture(PORTRAIT_RING)
    heading.label = text(heading.ribbon, 12, colors.gold); place(heading.label, heading.ribbon, 34, -9, BOSS_WIDTH - 135, 18)
    heading.count = text(heading.ribbon, 11, colors.muted, "RIGHT"); place(heading.count, heading.ribbon, BOSS_WIDTH - 98, -9, 35, 17)
    return heading
end

local function renderLootGroups(groups, renderHeading, resetScroll)
    local headers, rows, y, contentBottom = 0, 0, 12, 0
    for _, group in ipairs(groups) do
        headers = headers + 1
        local heading = ui.bossHeaders[headers]
        if not heading then heading = makeLootHeading(); ui.bossHeaders[headers] = heading end
        heading:ClearAllPoints(); heading:SetPoint("TOPLEFT", 0, -y)
        heading.picture:SetSize(50, 50)
        heading.ring:SetVertexColor(unpack(colors.gold)); tintText(heading.label, colors.gold)
        fitText(heading.label, group.name, heading.label:GetWidth())
        heading.count:SetText(tostring(#group.items)); heading:Show()
        renderHeading(heading, group)
        y = y + 49
        for _, item in ipairs(group.items) do
            rows = rows + 1
            local row = ui.bossRows[rows]
            if not row then row = makeBossItem(ui.bossContent); ui.bossRows[rows] = row end
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", BOSS_ITEM_INDENT, -y); row.item = item
            local info = Ledger.itemInfo(item.entry, ui.rewardCharacter)
            row.picture:SetTexture(info.icon); setItemName(row.name, info)
            row.details:SetText(table.concat(item.slots, " / ") .. (item.token and "  -  Tier token" or item.quest and "  -  Quest start" or ""))
            renderBossSpecs(row, item)
            paint(row, colors.panel, colors.clear); row:Show()
            contentBottom = y + row:GetHeight()
            y = contentBottom + 2
        end
        y = y + 24
    end
    for i = headers + 1, #ui.bossHeaders do ui.bossHeaders[i]:Hide() end
    for i = rows + 1, #ui.bossRows do ui.bossRows[i]:Hide() end
    -- Only content through the final item is scrollable.
    ui.bossRowsHeight = contentBottom
    layoutBossScroll()
    bossScrollTo(resetScroll and 0 or ui.bossScroll:GetVerticalScroll())
end

local function drawPvPPanel(group, resetScroll)
    local active, faction = ui.bossInstance, ui.pvpData.faction
    setLootTitle(active and active.name or "PvP Rewards", PVP_ICON)
    ui.bossEmpty:SetShown(not group)
    ui.bossEmpty:SetText(ui.bossStandalone and "No missing PvP rewards for these gear sets" or "No missing PvP rewards in this gear set")
    local bar = ui.pvpProgress
    bar:SetShown(group ~= nil)
    if not group then
        renderLootGroups({}, nil, resetScroll)
        return
    end

    local ranks = not group.battleground
    local thresholds, first, last = Ledger.pvpThresholds(ranks)
    local p = group.progress
    local earned = Ledger.pvpTotalProgress(p, thresholds, first, last)
    local maximum = thresholds[last]
    local width = bar.track:GetWidth()
    local fillWidth = earned and earned / maximum * width or 0
    fitText(bar.label, ranks and (p and Ledger.pvpRankName(p.level, faction) or "Honor ranks") or group.faction.name, bar.label:GetWidth())
    bar.status:SetText(pvpProgressText(group, ranks, thresholds, first, last))
    bar.startLabel:SetText(ranks and "Rank 0" or Ledger.pvpStandingName(first))
    bar.endLabel:SetText(ranks and "Rank 14" or Ledger.pvpStandingName(last))
    bar.fill:SetWidth(math.max(1, fillWidth)); bar.fill:SetShown(fillWidth > 0)
    bar.marker:ClearAllPoints(); bar.marker:SetPoint("TOPLEFT", bar.track, "TOPLEFT", fillWidth - 2, 2)
    bar.marker:SetShown(earned ~= nil and p.level >= first)
    bar.tooltipTitle = ranks and "Rank Points" or "Reputation toward Exalted"
    bar.tooltipText = earned and (pointsText(earned) .. " / " .. pointsText(maximum)) or "Progress unavailable"

    local groups = {}
    for level = first, last do
        local tick = bar.ticks[level - first + 1]
        tick:ClearAllPoints(); tick:SetPoint("TOPLEFT", bar.track, "TOPLEFT", thresholds[level] / maximum * width, 2)
        local current = p and p.level == level
        local reached = earned and earned >= thresholds[level]
        tintTexture(tick, current and colors.gold or reached and colors.green or colors.muted)
        tick:Show()
        local tier = group.levels[level]
        if tier and #tier.items > 0 then
            local name = ranks and (level == 0 and "No rank required" or ("Rank " .. level .. " · " .. Ledger.pvpRankName(level, faction))) or Ledger.pvpStandingName(level)
            groups[#groups + 1] = { name = name, items = tier.items, level = level }
        end
    end
    for index = last - first + 2, #bar.ticks do bar.ticks[index]:Hide() end

    renderLootGroups(groups, function(heading, tier)
        -- An earlier asynchronous boss portrait request must not replace a PvP badge.
        heading.portraitKey, heading.portraitReady = nil, false
        if ranks then
            heading.picture:SetSize(42, 42)
            pvpRankImage(heading.picture, tier.level, faction)
        else
            heading.picture:SetTexture(Ledger.pvpBattlegroundIcon(group.battleground)); heading.picture:SetTexCoord(.06, .94, .06, .94)
        end
        local current = p and p.level == tier.level
        local reached = earned and earned >= thresholds[tier.level]
        local color = current and colors.gold or reached and colors.green or colors.muted
        heading.ring:SetVertexColor(unpack(color))
        tintText(heading.label, color)
    end, resetScroll)
end

local function bossZone(zones, name)
    for _, zone in ipairs(zones) do
        if zone.name == name then return zone end
    end
end

local function drawBossPanel(resetScroll)
    local active = ui.bossInstance
    local pvpMode = ui.rewardMode == "pvp"
    local kind
    if pvpMode then
        if active then kind = ui.bossActiveKind or "pvp" else kind = ui.pvpKind end
        if not kind or #ui.bossData[kind] == 0 then kind = #ui.bossData.pvp > 0 and "pvp" or "honor" end
        if active then ui.bossActiveKind = kind else ui.pvpKind = kind end
    else kind = active and active.kind or ui.bossKind end
    ui.bossSwap:SetShown(ui.bossStandalone and not active)
    ui.bossSwap.picture:SetTexture(pvpMode and BOSS_ICON or PVP_ICON)

    local zones = ui.bossData[kind]
    local selected
    if not active then
        selected = bossZone(zones, ui.bossSelected[kind])
        if not selected then selected = zones[1]; resetScroll = true end
        ui.bossSelected[kind] = selected and selected.name or nil
    elseif ui.bossStandalone and not pvpMode then
        local name = ui.bossBrowseName or active.name
        selected = bossZone(ui.bossData.dungeon, name) or bossZone(ui.bossData.raid, name)
        if not selected then
            ui.bossBrowseName = nil
            selected = bossZone(zones, active.name)
            resetScroll = true
        end
    else
        selected = zones[1]
    end
    ui.selectedRewardGroup = selected
    ui.bossSelector.fullLabel = selected and selected.name or (pvpMode and "No PvP rewards" or "")
    local showSelector = pvpMode or (selected ~= nil and (not active or ui.bossStandalone))
    local canSelect = showSelector and selected ~= nil
    ui.bossSelector:SetShown(showSelector); ui.bossSelector:SetEnabled(canSelect)
    for _, arrow in ipairs(ui.bossSelector.arrows) do arrow:SetShown(canSelect) end
    paint(ui.bossSelector, canSelect and colors.raised or colors.panel, canSelect and colors.edge or colors.clear)
    if pvpMode then
        drawPvPPanel(selected, resetScroll)
    else
        ui.pvpProgress:Hide()
        local current = active and (not selected or selected.name == active.name)
        setLootTitle(current and active.name or "Boss Loot", BOSS_ICON)
        ui.bossEmpty:SetShown(not selected or #selected.bosses == 0)
        ui.bossEmpty:SetText(current and "No missing loot in this instance" or ui.bossStandalone and "No missing boss loot for these gear sets" or "No missing boss loot in this gear set")
        renderLootGroups(selected and selected.bosses or {}, bossPortrait, resetScroll)
    end
end

local function bossInstanceOptions()
    local options = {}
    local pvpMode = ui.rewardMode == "pvp"
    local categories = pvpMode and { "honor", "pvp" } or { "dungeon", "raid" }
    local grouped = not pvpMode and #ui.bossData.dungeon > 0 and #ui.bossData.raid > 0
    for _, kind in ipairs(categories) do
        local category = kind
        if grouped then options[#options + 1] = { label = kind == "dungeon" and "Dungeons" or "Raids", header = true }
        elseif pvpMode and kind == "pvp" and #ui.bossData.pvp > 0 and #ui.bossData.honor > 0 then
            options[#options + 1] = { label = "Battlegrounds", header = true }
        end
        for _, zone in ipairs(ui.bossData[kind]) do
            local name = zone.name
            options[#options + 1] = { label = name, count = zone.count, selected = zone == ui.selectedRewardGroup,
                callback = function()
                    if ui.bossInstance then
                        if pvpMode then ui.bossActiveKind = category else ui.bossBrowseName = name end
                    else
                        if pvpMode then ui.pvpKind = category else ui.bossKind = category end
                        ui.bossSelected[category] = name
                    end
                    drawBossPanel(true)
                end }
        end
    end
    return options
end

local function configureRewardPanel(mode)
    local boss = ui.bossPanel
    local left, top
    if ui.bossStandalone and boss:IsShown() then left, top = rootPosition(boss) end
    ui.rewardMode = mode
    ui.bossRowsHeight = 0; bossScrollTo(0)
    if not ui.bossStandalone then
        positionSidePanel(boss)
    else
        local scale = fittedScale(Ledger.db.settings.ledgerScale, WIDTH, BOSS_HEIGHT)
        boss:SetHeight(fittedBossHeight(Ledger.db.settings.bossHeight, scale))
        boss:SetClampedToScreen(true)
        if left and top then placeScaled(boss, scale, left, top)
        else
            boss:SetScale(scale)
            refreshOutlines()
            boss:ClearAllPoints(); boss:SetPoint("CENTER", UIParent, "CENTER")
        end
        ui.bossHeightGrip:Show()
    end
end

local function rewardContext(instance, requestedMode)
    if not instance then return requestedMode or ui.outsideRewardMode or "boss" end
    if instance.kind ~= "pvp" then return "boss", instance end
    -- The ledger's skull opens the full PvE list even inside a battleground.
    if requestedMode == "boss" and ui.frame:IsShown() then return "boss" end
    return "pvp", instance
end

local function refreshBossPanel(character, list)
    local previousInstance = ui.bossInstance and ui.bossInstance.name
    local requestedMode = not ui.bossStandalone and ui.rewardMode or nil
    local wantedMode, active = rewardContext(Ledger.currentBossInstance(), requestedMode)
    ui.bossInstance = active
    local instanceChanged = previousInstance ~= (active and active.name)
    if instanceChanged then ui.bossBrowseName = nil end
    local modeChanged = wantedMode ~= ui.rewardMode
    if modeChanged then closeMenu(); configureRewardPanel(wantedMode) end
    local showScope = ui.bossStandalone
    ui.bossScope:SetShown(showScope)
    ui.bossAllSets = false
    local context = list
    local selections = { { list = list, progress = progress } }
    if showScope then
        character = Ledger.db.characters[Ledger.playerGUID] or character
        if character.bossSetScope and not character.lists[character.bossSetScope] then character.bossSetScope = nil end
        local selected = character.bossSetScope and character.lists[character.bossSetScope]
        context = selected or character
        ui.bossAllSets = not selected
        local spec = Ledger.listSpec(character, selected)
        ui.bossScope.fullLabel = selected and selected.label or "All gear sets"
        ui.bossScope.specIcon:SetShown(spec ~= nil)
        if spec then ui.bossScope.specIcon:SetTexture(spec.icon) end
        ui.bossScope.label:ClearAllPoints()
        ui.bossScope.label:SetPoint("LEFT", spec and 27 or 6, 0); ui.bossScope.label:SetPoint("RIGHT", -18, 0)
        selections = selected and { { list = selected } } or Ledger.sortedLists(character)
    end
    Ledger.refreshPvPProgress()
    ui.rewardCharacter = character
    ui.bossData = Ledger.bossTargetsForLists(character, selections, ui.bossInstance, ui.bossStandalone)
    ui.pvpData = Ledger.pvpTargetsForLists(character, selections, ui.bossInstance)
    ui.bossData.pvp, ui.bossData.honor = {}, {}
    for _, group in ipairs(ui.pvpData.choices) do
        if group.battleground then
            if not active or active.battleground == group.battleground then table.insert(ui.bossData.pvp, group) end
        else
            ui.bossData.honor[1] = group
        end
    end
    local changed = ui.bossContext ~= context or ui.bossContextStandalone ~= ui.bossStandalone
    local previousKind, previousPvP = ui.bossKind, ui.pvpKind
    if not active then
        if not ui.bossKind or #ui.bossData[ui.bossKind] == 0 then ui.bossKind = #ui.bossData.dungeon > 0 and "dungeon" or "raid" end
        if not ui.pvpKind or #ui.bossData[ui.pvpKind] == 0 then ui.pvpKind = #ui.bossData.pvp > 0 and "pvp" or "honor" end
    end
    ui.bossContext, ui.bossContextStandalone = context, ui.bossStandalone
    if changed or instanceChanged then ui.bossActiveKind = nil end
    drawBossPanel(changed or instanceChanged or modeChanged or previousKind ~= ui.bossKind or previousPvP ~= ui.pvpKind)
    local menu = ui.menu
    if menu and menu.owner == ui.bossScope and menu:IsShown() and not showScope then closeMenu() end
    if menu and menu.owner == ui.bossSelector and menu:IsShown() then
        if changed or instanceChanged or modeChanged or not ui.bossSelector:IsShown() or not ui.selectedRewardGroup then closeMenu()
        else
            menu.options = bossInstanceOptions()
            menu.offset = math.min(menu.offset, math.max(0, #menu.options - menu.limit))
            redrawMenu()
        end
    end
end

local function showBossInstances(owner)
    if not ui.selectedRewardGroup or not owner:IsShown() then return end
    local options = bossInstanceOptions()
    if #options > 0 then openMenu(owner, options, false, owner:GetWidth()) end
end

local function showBossSets(owner)
    local character = Ledger.db.characters[Ledger.playerGUID] or Ledger.character()
    local function setScope(id)
        character.bossSetScope = id
        Ledger.refreshUI()
    end
    local options = { { label = "All gear sets", iconColumn = true, selected = not character.bossSetScope, callback = function() setScope(nil) end } }
    for _, selection in ipairs(Ledger.sortedLists(character)) do
        local id = selection.id
        options[#options + 1] = { label = selection.label, spec = Ledger.listSpec(character, selection.list), iconColumn = true, selected = character.bossSetScope == id, callback = function() setScope(id) end }
    end
    openMenu(owner, options, false, owner:GetWidth(), true)
end

local function createBossPanel()
    local boss = CreateFrame("Frame", "BiSLedgerBossFrame", UIParent, "BackdropTemplate")
    boss.skinKind = "outer"; paint(boss, colors.base, colors.gold)
    boss:SetSize(BOSS_WIDTH, BOSS_HEIGHT); boss:SetFrameStrata("FULLSCREEN_DIALOG")
    boss:SetFrameLevel(ui.frame:GetFrameLevel() + 50); boss:SetClampedToScreen(true); boss:SetMovable(true); boss:EnableMouse(true)
    boss:SetPoint("CENTER"); boss:Hide()
    ui.bossPanel, ui.bossHeaders, ui.bossRows, ui.bossSelected = boss, {}, {}, {}
    if UISpecialFrames then table.insert(UISpecialFrames, "BiSLedgerBossFrame") end
    boss:SetScript("OnHide", function()
        if ui.menu and (ui.menu.owner == ui.bossSelector or ui.menu.owner == ui.bossScope) then closeMenu() end
        if GameTooltip then GameTooltip:Hide() end
    end)

    local header = panel(boss, colors.header, "header")
    header:SetSize(BOSS_WIDTH - 12, 49); header:SetPoint("TOPLEFT", 6, -6); header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if ui.bossStandalone then boss:StartMoving() else ui.frame:StartMoving() end
    end)
    header:SetScript("OnDragStop", function()
        if ui.bossStandalone then boss:StopMovingOrSizing()
        else ui.frame:StopMovingOrSizing(); positionSidePanel(boss) end
    end)
    ui.bossHeaderIcon = icon(header, 29); ui.bossHeaderIcon:SetPoint("LEFT", 9, 0); ui.bossHeaderIcon:SetTexture(BOSS_ICON); ui.bossHeaderIcon:SetTexCoord(0, 1, 0, 1)
    ui.bossTitle = text(header, 19, colors.headerText); place(ui.bossTitle, header, 48, -7, BOSS_WIDTH - 99, 35); ui.bossTitle:SetText("Boss Loot")
    local close = closeButton(header, 27, function() boss:Hide() end); close:SetPoint("RIGHT", -8, 0)
    paint(close, colors.header, colors.edge); tintText(close.label, colors.headerText)
    ui.bossSwap = button(header, "", 27, 27, function() Ledger.toggleRewardPanel(ui.rewardMode == "pvp" and "boss" or "pvp") end)
    ui.bossSwap:SetPoint("RIGHT", close, "LEFT", -6, 0); ui.bossSwap.label:Hide()
    paint(ui.bossSwap, colors.header, colors.edge)
    ui.bossSwap.picture = icon(ui.bossSwap, 21); ui.bossSwap.picture:SetPoint("CENTER"); ui.bossSwap.picture:SetTexCoord(0, 1, 0, 1)
    ui.bossSwap:SetScript("OnEnter", function(self)
        enterHover(self)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(ui.rewardMode == "pvp" and "Boss Loot" or "PvP Rewards"); GameTooltip:Show() end
    end)
    ui.bossSwap:SetScript("OnLeave", function(self) leaveHover(self); if GameTooltip then GameTooltip:Hide() end end)
    ui.bossScope = button(boss, "All gear sets", BOSS_SET_WIDTH, REWARD_CONTROL_HEIGHT, showBossSets)
    ui.bossScope:SetPoint("TOPRIGHT", boss, "TOPRIGHT", -13, -62); dropdownArrow(ui.bossScope)
    ui.bossScope.specIcon = icon(ui.bossScope, 18); ui.bossScope.specIcon:SetPoint("LEFT", 5, 0); ui.bossScope.specIcon:Hide()
    ui.bossScope.label:ClearAllPoints(); ui.bossScope.label:SetPoint("LEFT", 6, 0); ui.bossScope.label:SetPoint("RIGHT", -18, 0)
    ui.bossScope.label:SetFont(FONT, 11); ui.bossScope:Hide()
    ui.bossSelector = button(boss, "", BOSS_WIDTH - 26, REWARD_CONTROL_HEIGHT, showBossInstances)
    ui.bossSelector:SetPoint("TOPLEFT", 13, -61); ui.bossSelector.arrows = dropdownArrow(ui.bossSelector)
    ui.bossSelector.label:ClearAllPoints(); ui.bossSelector.label:SetPoint("LEFT", 6, 0); ui.bossSelector.label:SetPoint("RIGHT", -18, 0)
    ui.bossScroll = CreateFrame("ScrollFrame", nil, boss)
    ui.bossScroll:SetPoint("TOPLEFT", 13, -99); ui.bossScroll:SetSize(BOSS_WIDTH - 26, BOSS_HEIGHT - 115)
    ui.bossScroll:EnableMouseWheel(true)
    ui.bossScroll:SetScript("OnMouseWheel", scrollBossList)
    ui.bossContent = CreateFrame("Frame", nil, ui.bossScroll); ui.bossContent:SetSize(BOSS_WIDTH - 26, BOSS_HEIGHT - 115)
    ui.bossScroll:SetScrollChild(ui.bossContent)
    local bar = CreateFrame("Frame", nil, boss)
    ui.pvpProgress = bar
    bar:SetSize(BOSS_WIDTH - 26, PVP_PROGRESS_HEIGHT); bar:Hide()
    bar.label = text(bar, 14, colors.gold); place(bar.label, bar, 4, -2, BOSS_WIDTH - 34, 20)
    bar.status = text(bar, 11, colors.muted); place(bar.status, bar, 4, -24, BOSS_WIDTH - 34, 16)
    bar.track = bar:CreateTexture(nil, "BACKGROUND"); bar.track:SetPoint("TOPLEFT", 8, -48)
    bar.track:SetSize(BOSS_WIDTH - 42, PVP_TRACK_HEIGHT); tintTexture(bar.track, colors.open)
    bar.fill = bar:CreateTexture(nil, "ARTWORK"); bar.fill:SetPoint("TOPLEFT", bar.track, "TOPLEFT"); bar.fill:SetHeight(PVP_TRACK_HEIGHT)
    tintTexture(bar.fill, colors.green)
    bar.ticks = {}
    for index = 1, 15 do
        local tick = bar:CreateTexture(nil, "OVERLAY", nil, 1)
        tick:SetSize(1, PVP_TRACK_HEIGHT + 4); tick:Hide(); bar.ticks[index] = tick
    end
    bar.marker = bar:CreateTexture(nil, "OVERLAY", nil, 2)
    bar.marker:SetSize(4, PVP_TRACK_HEIGHT + 4); tintTexture(bar.marker, colors.gold)
    bar.startLabel = text(bar, 10, colors.muted); place(bar.startLabel, bar, 8, -61, 130, 14)
    bar.endLabel = text(bar, 10, colors.muted, "RIGHT"); place(bar.endLabel, bar, BOSS_WIDTH - 164, -61, 130, 14)
    bar:EnableMouse(true); bar:EnableMouseWheel(true); bar:SetScript("OnMouseWheel", scrollBossList)
    bar:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.tooltipTitle)
            GameTooltip:AddLine(self.tooltipText, 1, .82, .35); GameTooltip:Show()
        end
    end)
    bar:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    ui.bossEmpty = text(boss, 12, colors.muted, "CENTER"); place(ui.bossEmpty, boss, 25, -119, BOSS_WIDTH - 50, 70); ui.bossEmpty:SetWordWrap(true)
    ui.bossShade = CreateFrame("Frame", nil, boss)
    ui.bossShade:SetAllPoints(ui.bossScroll); ui.bossShade:SetFrameLevel(boss:GetFrameLevel() + 70); ui.bossShade:EnableMouse(true)
    local shade = ui.bossShade:CreateTexture(nil, "OVERLAY"); shade:SetAllPoints(); shade:SetColorTexture(0, 0, 0, .35)
    ui.bossShade:SetScript("OnMouseDown", closeMenu); ui.bossShade:Hide()
    ui.bossHeightGrip = createBossHeightGrip(boss); ui.bossHeightGrip:Hide()
end

local function explainProgress(rail)
    rail:EnableMouse(true)
    rail:SetScript("OnEnter", function(owner)
        if not GameTooltip then return end
        GameTooltip:SetOwner(owner, "ANCHOR_TOP")
        GameTooltip:SetText("Overall progress")
        GameTooltip:AddLine("Each active slot contributes equally. Its contribution is the share of pursued ranks you have reached with your best owned item.", 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine("Tied alternatives count as one rank. Skipped ranks are excluded from the calculation.", 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine("Untracked or entirely skipped slots and an unused off hand are excluded.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    rail:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function showCharacters(owner)
    local options = {}
    for _, option in ipairs(Ledger.sortedCharacters()) do
        local guid, character = option.guid, option.character
        local caption = character.name .. (character.realm ~= "" and (" - " .. character.realm) or "")
        options[#options + 1] = { label = caption, classFile = character.classFile, selected = Ledger.selectedGUID == guid, callback = function()
            Ledger.selectCharacter(guid)
            if guid == Ledger.playerGUID then Ledger.refreshInventory() else Ledger.refreshCachedBank(character) end
            activeSlot("head")
        end }
    end
    openMenu(owner, options, false, 220)
end

local function showListDialog(mode)
    local dialog = ui.dialog
    dialog.mode = mode
    dialog.heading:SetText(mode == "rename" and "Rename gear set" or "Create gear set")
    dialog.edit:SetText(mode == "rename" and Ledger.currentList().label or "")
    dialog.error:SetText("")
    dialog:Show()
    dialog.edit:SetFocus()
    dialog.edit:HighlightText()
end

local function acceptListDialog()
    local dialog = ui.dialog
    local success, message
    if dialog.mode == "rename" then success, message = Ledger.renameList(dialog.edit:GetText())
    else success, message = Ledger.createList(dialog.edit:GetText()) end
    if not success then dialog.error:SetText(message); return end
    dialog:Hide()
    dialog.edit:ClearFocus()
    activeSlot("head")
    refreshAfterEdit()
end

local function showConfirmation(title, message, callback)
    closeMenu()
    local confirm = ui.confirm
    confirm.heading:SetText(title)
    confirm.description:SetText(message)
    confirm.callback = callback
    confirm:Show()
end

local function showLists(owner)
    local character = Ledger.character()
    local options = { { label = "Gear sets", header = true } }
    for _, option in ipairs(Ledger.sortedLists(character)) do
        local id = option.id
        options[#options + 1] = { label = option.label, selected = character.activeList == id, callback = function()
            Ledger.selectList(id); activeSlot("head")
        end }
    end
    options[#options + 1] = { label = "Manage gear sets", header = true }
    options[#options + 1] = { label = "+ New gear set", callback = function() showListDialog("new") end }
    options[#options + 1] = { label = "Rename gear set", callback = function() showListDialog("rename") end }
    options[#options + 1] = { label = "Delete gear set", danger = true, callback = function()
        local id, list = character.activeList, Ledger.currentList()
        showConfirmation("Delete gear set?", 'Delete "' .. list.label .. '" and all its ranked items?', function()
            if Ledger.character() == character and character.lists[id] == list then
                Ledger.deleteList(id); activeSlot("head"); refreshAfterEdit()
            end
        end)
    end }
    openMenu(owner, options, false, owner:GetWidth())
end

local function showOwnedItems(owner)
    if ui.settings:IsShown() then ui.settings:Hide() end
    if ui.bossPanel:IsShown() then ui.bossPanel:Hide() end
    local character, slot = Ledger.character(), Ledger.bySlot[selectedSlot]
    local candidates, seen, rankedEntries = {}, {}, Ledger.entries(selectedSlot)
    for _, record in ipairs(Ledger.records(character)) do
        local key, info = Ledger.itemKey(record), Ledger.itemInfo(record)
        local alreadyRanked
        for _, entry in ipairs(rankedEntries) do
            if Ledger.matches(entry, record) then alreadyRanked = true; break end
        end
        if not alreadyRanked and not seen[key] and slot.types[info.equipType] then
            seen[key] = true
            candidates[#candidates + 1] = { record = record, info = info }
        end
    end
    table.sort(candidates, function(a, b) return a.info.name < b.info.name end)
    local options = {}
    for _, option in ipairs(candidates) do
        local selected = option.record
        options[#options + 1] = { label = option.info.name, callback = function() addEntry(Ledger.itemQuery(selected)) end }
    end
    if #options == 0 then options[1] = { label = "No unranked owned items" } end
    openMenu(owner, options, false, 285, false, true, 5)
end

local function showRankMenu(owner, row)
    local options, entries = {}, Ledger.entries(selectedSlot)
    local rankCount = entries[#entries] and entries[#entries].rank or 0
    local tied = 0
    for _, entry in ipairs(entries) do if entry.rank == row.entry.rank then tied = tied + 1 end end
    for rank = 1, rankCount do
        local choice = rank
        if choice ~= row.entry.rank then
            options[#options + 1] = { label = "Tie with rank #" .. choice, callback = function()
                Ledger.setRank(selectedSlot, row.index, choice)
                Ledger.refreshUI()
            end }
        end
    end
    if row.entry.rank < rankCount or tied > 1 then
        options[#options + 1] = { label = "Move to new lowest rank", callback = function()
            Ledger.setRank(selectedSlot, row.index, rankCount + 1); Ledger.refreshUI()
        end }
    end
    if #options == 0 then options[1] = { label = "Only ranked item" } end
    openMenu(owner, options, true, 190)
end

local function showWowhead(entry)
    closeMenu()
    local url = "https://www.wowhead.com/forever/item=" .. entry.id
    if entry.bonuses and #entry.bonuses > 0 then url = url .. "?bonus=" .. table.concat(entry.bonuses, ":") end
    ui.linkDialog.generation = (ui.linkDialog.generation or 0) + 1
    ui.linkDialog.edit:SetText(url)
    ui.linkDialog:Show()
    ui.linkDialog.edit:SetFocus()
    ui.linkDialog.edit:HighlightText()
end

local function confirmRemove(row)
    local entry, slot, list = row.entry, selectedSlot, Ledger.currentList()
    showConfirmation("Remove ranked item?", 'Remove "' .. Ledger.itemInfo(entry).name .. '" from this gear set?', function()
        if Ledger.currentList() ~= list then return end
        for index, candidate in ipairs(Ledger.entries(slot)) do
            if candidate == entry then Ledger.removeItem(slot, index); refreshAfterEdit(); return end
        end
    end)
end

local function makeSlot(parent, definition, x, y, width)
    local control = button(parent, "", width, 31, function() activeSlot(definition.key) end)
    control.label:Hide()
    control:SetPoint("TOPLEFT", x, y)
    control.imageButton = CreateFrame("Button", nil, control)
    control.imageButton:SetSize(26, 26); control.imageButton:SetPoint("LEFT", 6, 0)
    control.image = icon(control.imageButton, 26)
    control.image:SetPoint("CENTER")
    control.slotName = text(control, 11, colors.gold)
    local labelWidth = width < 400 and 74 or 85
    local nameX = 41 + labelWidth
    local meterWidth = width < 400 and 64 or 82
    place(control.slotName, control, 41, -7, labelWidth, 17)
    control:EnableMouse(true)
    local nameWidth = width - nameX - meterWidth - 16
    control.nameButton = CreateFrame("Button", nil, control)
    control.nameButton:SetSize(nameWidth, 17); control.nameButton:SetPoint("TOPLEFT", nameX, -7)
    control.nameWidth = nameWidth
    control.ownedName = text(control.nameButton, 12, colors.white)
    place(control.ownedName, control.nameButton, 0, 0, nameWidth, 17)
    control.rail = createRail(control, meterWidth, 7)
    control.rail:SetPoint("RIGHT", -7, 0)
    local line = control:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT", 4, 0); line:SetPoint("BOTTOMRIGHT", -4, 0); line:SetHeight(1)
    tintTexture(line, colors.edge)
    control.slotName:SetText(definition.label)
    local function itemHover(target, entryForTooltip)
        target:SetScript("OnEnter", function(self)
            enterHover(control)
            local entry = entryForTooltip()
            if entry then showTooltip(self, entry) end
        end)
        target:SetScript("OnLeave", function()
            leaveHover(control)
            if GameTooltip then GameTooltip:Hide() end
        end)
        target:SetScript("OnClick", function() activeSlot(definition.key) end)
    end
    itemHover(control.imageButton, function() return control.entry end)
    itemHover(control.nameButton, function() return control.ownedEntry end)
    return control
end

local ROW_WIDTH, ROW_HEIGHT, ROW_STEP = 1078, 44, 46
local function scrollTo(value)
    local maximum = math.max(0, ui.scrollContent:GetHeight() - ui.scroll:GetHeight())
    ui.scroll:SetVerticalScroll(math.min(maximum, math.max(0, value)))
end

local function updateDrag(elapsed)
    local drag = ui.drag
    if not drag then return end
    local scroll = ui.scroll
    local x, y = GetCursorPosition()
    local scale = scroll:GetEffectiveScale()
    x, y = x / scale, y / scale
    local left, right, top, bottom = scroll:GetLeft(), scroll:GetRight(), scroll:GetTop(), scroll:GetBottom()
    if not left or not right or not top or not bottom or x < left or x > right or y < bottom or y > top then
        drag.boundary = nil; ui.dropLine:Hide(); return
    end
    if elapsed > 0 then
        if y > top - 20 then scrollTo(scroll:GetVerticalScroll() - elapsed * 230)
        elseif y < bottom + 20 then scrollTo(scroll:GetVerticalScroll() + elapsed * 230) end
    end
    local position = (top - y + scroll:GetVerticalScroll()) / ROW_STEP
    drag.boundary = Ledger.rankBoundary(drag.entries, position)
    local offset = math.min((drag.boundary - 1) * ROW_STEP, #drag.entries * ROW_STEP - 2)
    ui.dropLine:ClearAllPoints()
    ui.dropLine:SetPoint("TOPLEFT", ui.scrollContent, "TOPLEFT", 2, -offset)
    ui.dropLine:Show()
end

local function startRowDrag(row)
    if not row.entry or (IsModifiedClick and (IsModifiedClick("CHATLINK") or IsModifiedClick("DRESSUP"))) then return end
    cancelDrag(); closeMenu(); cancelSearch()
    ui.drag = { row = row, entry = row.entry, index = row.index, slot = selectedSlot,
        list = Ledger.currentList(), entries = Ledger.entries(selectedSlot) }
    row:SetAlpha(.45)
    ui.scroll:SetScript("OnUpdate", function(_, elapsed) updateDrag(elapsed) end)
    updateDrag(0)
end

local function stopRowDrag()
    local drag = ui.drag
    if not drag then return end
    updateDrag(0)
    cancelDrag()
    if drag.boundary and Ledger.currentList() == drag.list and selectedSlot == drag.slot
        and drag.entries[drag.index] == drag.entry then
        Ledger.reorderItem(drag.slot, drag.index, drag.boundary)
        Ledger.refreshUI()
    end
end

local function makeRow(parent)
    local row = panel(parent, colors.clear)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    row:EnableMouse(true)
    local function draggable(control)
        control:RegisterForDrag("LeftButton")
        control:SetScript("OnDragStart", function() startRowDrag(row) end)
        control:SetScript("OnDragStop", stopRowDrag)
    end
    draggable(row)
    row.rank = button(row, "#1", 38, 25, function(owner) showRankMenu(owner, row) end)
    row.rank:SetPoint("TOPLEFT", 25, -9)
    tintText(row.rank.label, colors.gold)
    row.grip = CreateFrame("Button", nil, row)
    row.grip:SetSize(24, ROW_HEIGHT); row.grip:SetPoint("LEFT", 0, 0)
    draggable(row.grip)
    row.grip:SetScript("OnEnter", function(self)
        if not GameTooltip or ui.drag then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Drag to reorder")
        GameTooltip:AddLine("Click a rank to tie alternatives.", 1, 1, 1)
        GameTooltip:Show()
    end)
    row.grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    for x = 0, 1 do
        for y = 0, 2 do
            local dot = row.grip:CreateTexture(nil, "ARTWORK")
            dot:SetSize(2, 2); dot:SetPoint("CENTER", -3 + x * 5, 5 - y * 5)
            tintTexture(dot, colors.muted)
        end
    end
    row.item = CreateFrame("Button", nil, row)
    row.item:SetPoint("LEFT", 74, 0)
    row.item:SetSize(30, 30)
    draggable(row.item)
    row.picture = icon(row.item, 30)
    row.picture:SetPoint("CENTER")
    row.nameButton = CreateFrame("Button", nil, row)
    row.nameButton:SetPoint("LEFT", 113, 0); row.nameButton:SetSize(307, 20)
    draggable(row.nameButton)
    row.itemName = text(row.nameButton, 13, colors.white)
    place(row.itemName, row.nameButton, 0, 0, 307, 20)
    row.source = text(row, 11, colors.muted)
    place(row.source, row, 431, -5, 355, 34); row.source:SetWordWrap(true)
    row.cost = text(row, 10, colors.gold); place(row.cost, row, 431, -23, 355, 16)
    for _, target in ipairs({ row.item, row.nameButton }) do
        target:SetScript("OnEnter", function(self) showTooltip(self, row.entry) end)
        target:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        target:SetScript("OnClick", function() linkItem(row.entry) end)
    end
    row.ownership = text(row, 11, colors.muted)
    place(row.ownership, row, 796, -13, 108, 17)
    row.target = text(row, 10, colors.gold)
    place(row.target, row, 796, -5, 108, 13); row.target:SetText("Target")
    row.skip = button(row, "Skip", 56, 23, function()
        closeMenu(); Ledger.setSkipped(selectedSlot, row.index, not row.entry.skip); Ledger.refreshUI()
    end)
    row.skip:SetPoint("RIGHT", -115, 0)
    row.wowhead = button(row, "Wowhead", 75, 26, function() showWowhead(row.entry) end)
    row.wowhead:SetPoint("RIGHT", -34, 0)
    tintText(row.wowhead.label, colors.link)
    row.remove = button(row, "X", 25, 26, function() confirmRemove(row) end)
    row.remove:SetPoint("RIGHT", -5, 0)
    tintText(row.remove.label, colors.red)
    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT", 2, 0); line:SetPoint("BOTTOMRIGHT", -2, 0); line:SetHeight(1); tintTexture(line, colors.edge)
    return row
end

local function ownershipText(owned)
    if owned.count == 0 then return "Not yet owned" end
    local parts = {}
    if owned.equipped > 0 then parts[#parts + 1] = "Equipped" end
    if owned.bags > 0 then parts[#parts + 1] = "Bags" end
    if owned.bank > 0 or owned.bankCount > 0 then parts[#parts + 1] = "Bank" end
    return table.concat(parts, " | ")
end

local function renderRows(state)
    local count = #state.entries
    for index, entry in ipairs(state.entries) do
        local row = ui.rows[index]
        if not row then row = makeRow(ui.scrollContent); ui.rows[index] = row end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_STEP)
        row.entry, row.index = entry, index
        local item = Ledger.itemInfo(entry)
        row.picture:SetTexture(item.icon)
        row.rank.label:SetText("#" .. entry.rank)
        setItemName(row.itemName, item)
        if row.itemName.GetStringWidth then row.nameButton:SetWidth(math.max(1, math.min(307, row.itemName:GetStringWidth()))) end
        row.source:SetText(item.source or "Acquisition source not recorded")
        local owned = state.ownership[index]
        local isTarget = not state.inactive and state.targetRank == entry.rank and (not entry.skip or index == state.best)
        local character = Ledger.character()
        local costs = Ledger.currencyCost(entry.id, character)
        local costLabels = {}
        for _, currency in ipairs(Ledger.currencies) do
            local amount = costs and costs[currency.key]
            if amount and amount > 0 then
                costLabels[#costLabels + 1] = "|T" .. Ledger.currencyIcon(currency, character) .. ":13:13|t " .. pointsText(amount)
            end
        end
        local showCost = #costLabels > 0 and (owned.count == 0 or isTarget and not state.complete)
        row.cost:SetText(table.concat(costLabels, "     ")); row.cost:SetShown(showCost)
        row.source:SetHeight(showCost and 16 or 34); row.source:SetWordWrap(not showCost)
        row.target:SetShown(isTarget)
        row.ownership:ClearAllPoints()
        row.ownership:SetPoint("TOPLEFT", row, "TOPLEFT", 796, isTarget and -21 or -13)
        row.ownership:SetText(entry.skip and owned.count == 0 and "Skipped" or ownershipText(owned))
        tintText(row.ownership, owned.count > 0 and colors.green or colors.muted)
        if entry.skip and owned.count == 0 then tintText(row.itemName, colors.muted) end
        paint(row, owned.count > 0 and colors.owned or entry.skip and colors.inactive or colors.clear, colors.clear)
        row.skip.label:SetText(entry.skip and "Include" or "Skip")
        row:Show()
    end
    for index = count + 1, #ui.rows do ui.rows[index]:Hide() end
    ui.empty:SetShown(count == 0)
    local before = ui.scroll:GetVerticalScroll()
    ui.scrollContent:SetHeight(math.max(ui.scroll:GetHeight(), count * ROW_STEP))
    scrollTo(before)
end

local function flashHonor(chip, elapsed)
    chip.flashElapsed = (chip.flashElapsed + elapsed) % 1
    chip:SetAlpha(chip.flashElapsed < .5 and 1 or .4)
end

local function updateHonorWarning(chip, active)
    if chip.warning == active then return end
    chip.warning, chip.flashElapsed = active, 0
    chip:SetAlpha(1)
    chip:SetScript("OnUpdate", active and flashHonor or nil)
    if not active and chip.warningTooltip then
        if GameTooltip then GameTooltip:Hide() end
        chip.warningTooltip = nil
    end
end

local function renderCurrencyFooter(character)
    local totals = Ledger.currencyNeeds(character, progress)
    for index, currency in ipairs(Ledger.currencies) do
        local chip = ui.currencyChips[index]
        local balance = Ledger.currencyBalance(character, currency)
        local total = totals[currency.key]
        local required = pointsText(total.minimum)
        if total.minimum ~= total.maximum then required = required .. "–" .. pointsText(total.maximum) end
        chip.picture:SetTexture(Ledger.currencyIcon(currency, character)); chip.picture:SetTexCoord(0, 1, 0, 1)
        chip.amount:SetText((balance ~= nil and pointsText(balance) or "?") .. " / " .. required)
        local warning = currency.key == "honor" and type(balance) == "number" and balance >= HONOR_WARNING
        if currency.key == "honor" then updateHonorWarning(chip, warning) end
        tintText(chip.amount, warning and colors.red or total.maximum == 0 and colors.muted or balance and balance >= total.maximum and colors.green or colors.gold)
    end
end

local function renderSlot(definition)
    local state, control = progress[definition.key], ui.slots[definition.key]
    local entry = state.entries[state.best or 0]
    control.entry = entry
    control.ownedEntry = not state.inactive and entry or nil
    control.slotName:SetText(definition.key == "ranged" and (Ledger.character().classFile == "DRUID" and "Idol" or "Ranged / Relic") or definition.label)
    if state.inactive then
        control.ownedName:SetText("2H weapon target")
        control.image:SetTexture(Ledger.slotIcon(definition.key))
        control.image:SetDesaturated(true)
        control.entry = nil
    elseif entry then
        local info = Ledger.itemInfo(entry)
        control.image:SetTexture(info.icon)
        control.image:SetDesaturated(false)
        control.ownedName:SetText(info.name)
    else
        local target = state.entries[state.target or 0]
        control.image:SetTexture(target and Ledger.itemInfo(target).icon or Ledger.slotIcon(definition.key))
        control.image:SetDesaturated(true)
        control.ownedName:SetText(#state.entries > 0 and "No ranked gear owned" or "Add items")
        control.entry = target
    end
    tintText(control.ownedName, state.complete and colors.green or entry and colors.white or colors.muted)
    if control.ownedName.GetStringWidth then
        control.nameButton:SetWidth(math.max(1, math.min(control.nameWidth, control.ownedName:GetStringWidth())))
    end
    control.borderColor = selectedSlot == definition.key and colors.gold or colors.clear
    paint(control, selectedSlot == definition.key and colors.selected or colors.clear, control.borderColor)
    renderRail(control.rail, state.inactive and {} or state.segments)
end

function Ledger.refreshUI()
    if not ui or (not ui.frame:IsShown() and not ui.bossPanel:IsShown()) then return end
    local character, list = Ledger.character(), Ledger.currentList()
    if not character or not list then return end
    progress, summary = Ledger.progress(character, list)
    if ui.bossPanel:IsShown() then refreshBossPanel(character, list) end
    if not ui.frame:IsShown() then return end
    renderCurrencyFooter(character)
    local instance = Ledger.currentBossInstance()
    local pvpAvailable = not instance or instance.kind == "pvp"
    ui.pvpButton:SetEnabled(pvpAvailable)
    ui.pvpButton:SetAlpha(pvpAvailable and 1 or 0.38)
    ui.character.label:SetText(character.name .. (Ledger.selectedGUID == Ledger.playerGUID and "" or " (alt)"))
    setClassIcon(ui.character.classIcon, character.classFile)
    fitText(ui.list.label, list.label, ui.list:GetWidth() - 24)
    renderSpecSelector(character, list)
    ui.overall:SetText(math.floor(summary.progress * 100 + .5) .. "%")
    local segments = {}
    for index = 1, summary.targets do segments[index] = "open" end
    renderRail(ui.overallRail, segments, summary.earned)
    for _, definition in ipairs(Ledger.slots) do renderSlot(definition) end
    local state = progress[selectedSlot]
    local name = selectedSlot == "ranged" and Ledger.character().classFile == "DRUID" and "Idol" or Ledger.bySlot[selectedSlot].label
    ui.detailTitle:SetText(name)
    ui.detailCount:SetText(state.inactive and "Off hand inactive" or state.complete and "Target reached" or state.allSkipped and "All skipped" or "")
    tintText(ui.detailCount, state.complete and colors.green or colors.muted)
    renderRows(state)
    renderSearchResults()
end

local function makeUI()
    local frame = CreateFrame("Frame", "BiSLedgerFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame.skinKind = "outer"
    paint(frame, colors.base, colors.gold)
    frame:Hide()
    ui = { frame = frame, slots = {}, rows = {} }
    if UISpecialFrames then table.insert(UISpecialFrames, "BiSLedgerFrame") end

    local header = panel(frame, colors.header, "header")
    header:SetSize(WIDTH - 14, 61)
    header:SetPoint("TOPLEFT", 7, -6)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        if ui.settings:IsShown() then positionSidePanel(ui.settings) end
        if rewardDocked() then positionSidePanel(ui.bossPanel) end
    end)
    local brand = icon(header, 57); brand:SetPoint("LEFT", 8, 0); brand:SetTexCoord(0, 1, 0, 1)
    brand:SetTexture(Ledger.logo)
    local heading = text(header, 25, colors.headerText); place(heading, header, 73, -16, 310, 30); heading:SetText(Ledger.title)
    ui.overall = text(header, 27, colors.headerProgress); place(ui.overall, header, 410, -6, 102, 30)
    local overallLabel = text(header, 11, colors.headerMuted); place(overallLabel, header, 410, -37, 112, 15); overallLabel:SetText("Overall progress")
    ui.overallRail = createRail(header, 330, 10, headerSegments); ui.overallRail:SetPoint("LEFT", 530, 0)
    explainProgress(ui.overallRail)
    local close = closeButton(header, 30, function() frame:Hide() end); close:SetPoint("TOPRIGHT", -11, -15)
    paint(close, colors.header, colors.edge); tintText(close.label, colors.headerText)
    local settingsButton = button(header, "", 30, 30, showSettings); settingsButton:SetPoint("TOPRIGHT", -47, -15)
    paint(settingsButton, colors.header, colors.edge)
    settingsButton.label:Hide()
    local cog = icon(settingsButton, 20); cog:SetPoint("CENTER")
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("common-icon-settings") then
        cog:SetAtlas("common-icon-settings")
    else cog:SetTexture("Interface\\Icons\\INV_Misc_Gear_01") end
    local bossButton = button(header, "", 30, 30, function() Ledger.toggleBossPanel() end)
    bossButton:SetPoint("TOPRIGHT", -83, -15); paint(bossButton, colors.header, colors.edge); bossButton.label:Hide()
    local bossIcon = icon(bossButton, 22); bossIcon:SetPoint("CENTER"); bossIcon:SetTexture(BOSS_ICON); bossIcon:SetTexCoord(0, 1, 0, 1)
    bossButton:SetScript("OnEnter", function(self)
        tintBorder(self, colors.gold)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Boss Loot"); GameTooltip:Show() end
    end)
    bossButton:SetScript("OnLeave", function(self)
        tintBorder(self, self.themeBorder or colors.edge)
        if GameTooltip then GameTooltip:Hide() end
    end)
    local pvpButton = button(header, "", 30, 30, function() Ledger.toggleRewardPanel("pvp") end)
    ui.pvpButton = pvpButton
    pvpButton:SetPoint("TOPRIGHT", -119, -15); paint(pvpButton, colors.header, colors.edge); pvpButton.label:Hide()
    local pvpIcon = icon(pvpButton, 22); pvpIcon:SetPoint("CENTER"); pvpIcon:SetTexture(PVP_ICON); pvpIcon:SetTexCoord(0, 1, 0, 1)
    pvpButton:SetScript("OnEnter", function(self)
        enterHover(self)
        if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("PvP Rewards"); GameTooltip:Show() end
    end)
    pvpButton:SetScript("OnLeave", function(self) leaveHover(self); if GameTooltip then GameTooltip:Hide() end end)
    ui.settings = panel(frame, colors.base, "outer")
    ui.settings:SetSize(288, 52)
    ui.settings:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0)
    ui.settings:SetFrameStrata("FULLSCREEN_DIALOG"); ui.settings:SetFrameLevel(frame:GetFrameLevel() + 50)
    ui.settings:EnableMouse(true); ui.settings:Hide()
    local settingsClose = closeButton(ui.settings, 26, function() closeMenu(); ui.settings:Hide() end)
    settingsClose:SetPoint("TOPRIGHT", -12, -10)
    local settingsTitle = text(ui.settings, 19, colors.gold); place(settingsTitle, ui.settings, 15, -12, 220, 24); settingsTitle:SetText("Settings")
    createBossPanel()

    local equipment = panel(frame, colors.base, "paper")
    equipment:SetPoint("TOPLEFT", 7, -72); equipment:SetSize(1106, 324)
    ui.searchShade = CreateFrame("Frame", nil, equipment)
    ui.searchShade:SetAllPoints(equipment); ui.searchShade:SetFrameLevel(equipment:GetFrameLevel() + 10)
    local shade = ui.searchShade:CreateTexture(nil, "OVERLAY"); shade:SetAllPoints(); shade:SetColorTexture(0, 0, 0, .18)
    ui.searchShade:Hide()
    local equipmentTitle = text(equipment, 19, colors.gold)
    place(equipmentTitle, equipment, 14, -9, 180, 24); equipmentTitle:SetText("Equipment")
    local function legend(x, color, caption)
        local swatch = equipment:CreateTexture(nil, "ARTWORK"); swatch:SetSize(12, 8); swatch:SetPoint("TOPLEFT", x, -15); tintTexture(swatch, color)
        local label = text(equipment, 11, colors.muted); label:SetPoint("LEFT", swatch, "RIGHT", 4, 0); label:SetText(caption)
    end
    legend(798, colors.green, "Reached")
    legend(901, colors.open, "Upgrade")
    legend(1001, colors.skip, "Skipped")
    for index, definition in ipairs(Ledger.slots) do
        local x, y, width
        if index <= 7 then x, y, width = 14, -39 - (index - 1) * 32, 445
        elseif index <= 14 then x, y, width = 647, -39 - (index - 8) * 32, 445
        else x, y, width = 14 + (index - 15) * 361, -278, 350 end
        ui.slots[definition.key] = makeSlot(equipment, definition, x, y, width)
    end
    local center = CreateFrame("Frame", nil, equipment); center:SetPoint("TOPLEFT", 472, -86); center:SetSize(162, 164)
    local charLabel = text(center, 11, colors.muted); place(charLabel, center, 6, 0, 150, 17); charLabel:SetText("Character")
    ui.character = button(center, "Character", 150, 33, showCharacters); ui.character:SetPoint("TOPLEFT", 6, -20)
    ui.character.classIcon = icon(ui.character, 21); ui.character.classIcon:SetPoint("LEFT", 7, 0)
    ui.character.label:ClearAllPoints(); ui.character.label:SetPoint("LEFT", 34, 0); ui.character.label:SetPoint("RIGHT", -20, 0); ui.character.label:SetJustifyH("LEFT")
    local setLabel = text(center, 11, colors.muted); place(setLabel, center, 6, -64, 150, 17); setLabel:SetText("Gear set")
    ui.list = button(center, "Pre-BiS", 150, 33, showLists); ui.list:SetPoint("TOPLEFT", 6, -84)
    ui.list.label:ClearAllPoints(); ui.list.label:SetPoint("LEFT", 6, 0); ui.list.label:SetPoint("RIGHT", -18, 0)
    dropdownArrow(ui.character); dropdownArrow(ui.list)
    ui.specButtons = {}
    for index = 1, 3 do
        local control = button(center, "", 32, 32, function(self)
            if self.spec and Ledger.toggleListSpec(self.spec.name) then Ledger.refreshUI() end
        end)
        control:SetPoint("TOPLEFT", 27 + (index - 1) * 38, -126); control.label:Hide()
        control.picture = icon(control, 28); control.picture:SetPoint("CENTER")
        control:SetScript("OnEnter", function(self)
            enterHover(self)
            if GameTooltip and self.spec then
                GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.spec.name)
                GameTooltip:AddLine("Assign to this gear set, or click again to clear.", 1, 1, 1, true); GameTooltip:Show()
            end
        end)
        control:SetScript("OnLeave", function(self) leaveHover(self); if GameTooltip then GameTooltip:Hide() end end)
        ui.specButtons[index] = control
    end
    local divider = equipment:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", 14, -270); divider:SetPoint("TOPRIGHT", -14, -270); divider:SetHeight(1); tintTexture(divider, colors.edge)

    local detail = panel(frame, colors.panel, "paper"); detail:SetPoint("TOPLEFT", 7, -402); detail:SetSize(1106, 320)
    ui.detailTitle = text(detail, 22, colors.gold); place(ui.detailTitle, detail, 14, -12, 145, 29)
    ui.detailCount = text(detail, 12, colors.muted); place(ui.detailCount, detail, 165, -18, 300, 19)
    local function column(caption, x, width)
        local label = text(detail, 11, colors.muted); place(label, detail, x, -50, width, 16); label:SetText(caption)
    end
    column("Rank", 39, 42); column("Item", 88, 340)
    column("Source", 445, 355); column("Status", 810, 100)
    local tableRule = detail:CreateTexture(nil, "ARTWORK")
    tableRule:SetPoint("TOPLEFT", 14, -68); tableRule:SetPoint("TOPRIGHT", -14, -68); tableRule:SetHeight(1); tintTexture(tableRule, colors.edge)

    ui.scroll = CreateFrame("ScrollFrame", nil, detail)
    ui.scroll:SetPoint("TOPLEFT", 14, -69); ui.scroll:SetSize(ROW_WIDTH, 208)
    ui.scroll:EnableMouseWheel(true)
    ui.scroll:SetScript("OnMouseWheel", function(self, delta) closeMenu(); scrollTo(self:GetVerticalScroll() - delta * ROW_STEP) end)
    ui.scrollContent = CreateFrame("Frame", nil, ui.scroll); ui.scrollContent:SetSize(ROW_WIDTH, 208)
    ui.scroll:SetScrollChild(ui.scrollContent)
    ui.dropLine = CreateFrame("Frame", nil, ui.scrollContent)
    ui.dropLine:SetSize(ROW_WIDTH - 4, 2); ui.dropLine:SetFrameLevel(ui.scrollContent:GetFrameLevel() + 8)
    local dropTexture = ui.dropLine:CreateTexture(nil, "ARTWORK")
    dropTexture:SetAllPoints(); tintTexture(dropTexture, colors.green); ui.dropLine:Hide()
    ui.empty = text(ui.scrollContent, 12, colors.muted, "CENTER")
    place(ui.empty, ui.scrollContent, 10, -66, ROW_WIDTH - 20, 50); ui.empty:SetWordWrap(true)
    ui.empty:SetText("No ranked items yet. Search for gear by name to add options.")
    ui.currencyFooter = panel(detail, colors.raised)
    ui.currencyFooter:SetSize(ROW_WIDTH, 29); ui.currencyFooter:SetPoint("BOTTOMLEFT", 14, 7)
    local currencyTitle = text(ui.currencyFooter, 11, colors.gold); place(currencyTitle, ui.currencyFooter, 8, -7, 114, 16); currencyTitle:SetText("BiS costs")
    ui.currencyChips = {}
    local chipWidth = (ROW_WIDTH - 123) / #Ledger.currencies
    for index, currency in ipairs(Ledger.currencies) do
        local definition = currency
        local chip = CreateFrame("Frame", nil, ui.currencyFooter)
        chip:SetSize(chipWidth, 28); chip:SetPoint("LEFT", 123 + (index - 1) * chipWidth, 0)
        chip.picture = icon(chip, 16); chip.picture:SetPoint("LEFT", 0, 0)
        chip.label = text(chip, 9, colors.muted); place(chip.label, chip, 21, -1, chipWidth - 23, 12); chip.label:SetText(currency.short)
        chip.amount = text(chip, 11, colors.gold); place(chip.amount, chip, 21, -13, chipWidth - 23, 14)
        chip:EnableMouse(true)
        chip:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            if definition.key == "honor" then
                if not self.warning then return end
                GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Honor cap approaching")
                GameTooltip:AddLine("You can only hold " .. pointsText(HONOR_CAP) .. " Honor.", 1, .82, .35, true)
                GameTooltip:AddLine("Buy something before earning more Honor.", 1, 1, 1, true)
                self.warningTooltip = true; GameTooltip:Show()
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(definition.name)
            GameTooltip:AddLine(self.amount:GetText(), .94, .79, .54)
            GameTooltip:AddLine("Owned / needed for the selected gear set's unowned target ranks.", 1, 1, 1, true)
            GameTooltip:AddLine("Equal-ranked alternatives show a cost range where their currency requirements differ.", .9, .8, .6, true)
            GameTooltip:Show()
        end)
        chip:SetScript("OnLeave", function(self)
            if definition.key ~= "honor" or self.warningTooltip then if GameTooltip then GameTooltip:Hide() end end
            self.warningTooltip = nil
        end)
        ui.currencyChips[index] = chip
    end

    local holder, itemEdit = editable(detail, 260, 32); holder:SetPoint("TOPLEFT", 650, -10); ui.itemEdit = itemEdit
    local placeholder = text(holder, 12, colors.muted); place(placeholder, holder, 7, -8, 246, 17); placeholder:SetText("Search gear by name...")
    makeSearchPanel(detail, holder)
    itemEdit:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
        showMessage("")
        queueSearch(self:GetText())
    end)
    itemEdit:SetScript("OnEditFocusGained", function(self) placeholder:Hide(); queueSearch(self:GetText()) end)
    itemEdit:SetScript("OnEditFocusLost", function(self) placeholder:SetShown(self:GetText() == "") end)
    itemEdit:SetScript("OnEnterPressed", function(self) submitItemInput(self:GetText()) end)
    itemEdit:SetScript("OnEscapePressed", dismissSearch)
    itemEdit:SetScript("OnArrowPressed", function(_, key)
        if key == "UP" then moveSearchSelection(-1) elseif key == "DOWN" then moveSearchSelection(1) end
    end)
    if itemEdit.SetAltArrowKeyMode then itemEdit:SetAltArrowKeyMode(false) end
    local function receiveItem()
        local kind, id, link = Ledger.read(GetCursorInfo)
        if kind == "item" and id then itemEdit:SetText(link or tostring(id)); if ClearCursor then ClearCursor() end end
    end
    itemEdit:SetScript("OnReceiveDrag", receiveItem)
    holder:EnableMouse(true); holder:SetScript("OnReceiveDrag", receiveItem)
    local add = button(detail, "Add item", 86, 32, function() submitItemInput(itemEdit:GetText()) end); add:SetPoint("TOPLEFT", 916, -10); paint(add, colors.primaryFill, colors.edge); tintText(add.label, colors.primaryInk)
    local ownedButton = button(detail, "Owned", 84, 32, showOwnedItems); ownedButton:SetPoint("TOPLEFT", 1008, -10)
    frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
    frame:SetScript("OnEvent", function()
        if not frame:IsShown() or not MouseIsOver then return end
        local insideLedger = MouseIsOver(frame) or (ui.settings:IsShown() and MouseIsOver(ui.settings))
            or (ui.bossPanel:IsShown() and MouseIsOver(ui.bossPanel))
        if not insideLedger then return end
        if MouseIsOver(holder) or MouseIsOver(add) or (ui.searchPanel:IsShown() and MouseIsOver(ui.searchPanel)) then return end
        if itemEdit:GetText() ~= "" or ui.searchPanel:IsShown() then dismissSearch() end
    end)
    ui.notice = panel(frame, colors.raised, "outer"); ui.notice:SetSize(330, 45); ui.notice:SetPoint("BOTTOMRIGHT", -15, 14)
    ui.notice:SetFrameStrata("FULLSCREEN_DIALOG"); ui.notice:SetFrameLevel(frame:GetFrameLevel() + 70); ui.notice:Hide()
    ui.message = text(ui.notice, 12, colors.green, "CENTER"); place(ui.message, ui.notice, 10, -5, 310, 35); ui.message:SetWordWrap(true)
    frame:SetScript("OnHide", function()
        cancelDrag(); dismissSearch(); closeMenu(); ui.settings:Hide(); ui.notice:Hide()
        if not ui.bossStandalone then ui.bossPanel:Hide() end
        if ui.linkDialog then ui.linkDialog:Hide(); ui.linkDialog.edit:ClearFocus() end
        if ui.confirm then ui.confirm:Hide(); ui.confirm.callback = nil end
        if ui.dialog then ui.dialog:Hide(); ui.dialog.edit:ClearFocus() end
    end)

    ui.dialog = panel(frame, colors.raised, "outer"); ui.dialog:SetSize(330, 137); ui.dialog:SetPoint("CENTER"); ui.dialog:SetFrameStrata("FULLSCREEN_DIALOG"); ui.dialog:Hide()
    ui.dialog.heading = text(ui.dialog, 16, colors.gold); place(ui.dialog.heading, ui.dialog, 12, -12, 305, 21)
    local dialogHolder, dialogEdit = editable(ui.dialog, 306, 29); dialogHolder:SetPoint("TOPLEFT", 12, -38); ui.dialog.edit = dialogEdit
    dialogEdit:SetMaxLetters(50)
    dialogEdit:SetScript("OnEnterPressed", acceptListDialog)
    dialogEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); ui.dialog:Hide() end)
    ui.dialog.error = text(ui.dialog, 11, colors.red); place(ui.dialog.error, ui.dialog, 12, -71, 306, 16)
    local ok = button(ui.dialog, "Save", 94, 27, acceptListDialog); ok:SetPoint("BOTTOMRIGHT", -12, 10)
    local cancel = button(ui.dialog, "Cancel", 94, 27, function() dialogEdit:ClearFocus(); ui.dialog:Hide() end); cancel:SetPoint("RIGHT", ok, "LEFT", -7, 0)

    local confirm = CreateFrame("Frame", nil, frame)
    confirm:SetAllPoints(frame); confirm:SetFrameStrata("FULLSCREEN_DIALOG"); confirm:SetFrameLevel(frame:GetFrameLevel() + 120)
    confirm:EnableMouse(true)
    local dim = confirm:CreateTexture(nil, "BACKGROUND"); dim:SetAllPoints(); dim:SetColorTexture(0, 0, 0, .45)
    local confirmation = panel(confirm, colors.raised, "outer"); confirmation:SetSize(370, 142); confirmation:SetPoint("CENTER")
    confirm.heading = text(confirmation, 16, colors.gold); place(confirm.heading, confirmation, 12, -12, 346, 22)
    confirm.description = text(confirmation, 12, colors.white); place(confirm.description, confirmation, 12, -40, 346, 59); confirm.description:SetWordWrap(true)
    local function dismissConfirmation() confirm:Hide(); confirm.callback = nil end
    local delete = button(confirmation, "Delete", 94, 27, function()
        local callback = confirm.callback
        dismissConfirmation()
        if callback then callback() end
    end)
    delete:SetPoint("BOTTOMRIGHT", -12, 10); tintText(delete.label, colors.red)
    local cancelDelete = button(confirmation, "Cancel", 94, 27, dismissConfirmation); cancelDelete:SetPoint("RIGHT", delete, "LEFT", -7, 0)
    confirm:Hide(); ui.confirm = confirm

    ui.linkDialog = panel(frame, colors.raised, "outer"); ui.linkDialog:SetSize(455, 116); ui.linkDialog:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -13, 13); ui.linkDialog:SetFrameStrata("FULLSCREEN_DIALOG"); ui.linkDialog:Hide()
    local linkTitle = text(ui.linkDialog, 16, colors.gold); place(linkTitle, ui.linkDialog, 12, -10, 430, 20); linkTitle:SetText("Wowhead item link")
    local linkHolder, linkEdit = editable(ui.linkDialog, 431, 29); linkHolder:SetPoint("TOPLEFT", 12, -36); ui.linkDialog.edit = linkEdit
    local linkHelp = text(ui.linkDialog, 11, colors.muted); place(linkHelp, ui.linkDialog, 12, -75, 323, 15); linkHelp:SetText("Press Ctrl+C to copy the selected link.")
    local function closeLink() linkEdit:ClearFocus(); ui.linkDialog:Hide() end
    linkEdit:SetScript("OnEscapePressed", closeLink)
    linkEdit:SetScript("OnKeyDown", function(_, key)
        if key ~= "C" or not IsControlKeyDown or not IsControlKeyDown() then return end
        local generation = ui.linkDialog.generation
        -- Keep the selection focused until the client's native copy has finished.
        C_Timer.After(0, function()
            if ui.linkDialog:IsShown() and ui.linkDialog.generation == generation then
                closeLink(); showMessage("Wowhead link copied.")
            end
        end)
    end)
    local done = button(ui.linkDialog, "Close", 91, 27, closeLink); done:SetPoint("BOTTOMRIGHT", -12, 10)
    ui.ledgerScaleGrip = createScaleGrip(frame)

    -- Hooks leave the game's normal link handling untouched. Only the visible,
    -- focused item input accepts a copy of the clicked hyperlink.
    local function copyLink(link)
        if frame:IsShown() and itemEdit:HasFocus() and Ledger.parseItem(link) then itemEdit:SetText(link) end
    end
    if hooksecurefunc then
        if type(HandleModifiedItemClick) == "function" then
            hooksecurefunc("HandleModifiedItemClick", function(link)
                if IsModifiedClick and IsModifiedClick("CHATLINK") then copyLink(link) end
            end)
        end
        if type(ChatEdit_InsertLink) == "function" then hooksecurefunc("ChatEdit_InsertLink", copyLink) end
    end
    return frame
end

local function ensureUI()
    if not Ledger.playerGUID and not Ledger.login() then return end
    if not ui then
        local settings = Ledger.db.settings
        settings.layoutVersion, settings.theme, settings.themeParts = 2, "Dark", nil
        makeUI()
    end
    return true
end

function Ledger.toggleRewardPanel(mode)
    if not ensureUI() then return end
    closeMenu(); cancelSearch(); ui.settings:Hide()
    local boss = ui.bossPanel
    local instance = Ledger.currentBossInstance()
    mode = rewardContext(instance, mode)
    if not instance then ui.outsideRewardMode = mode end
    if boss:IsShown() and ui.rewardMode == mode then boss:Hide(); return end
    ui.bossStandalone = not ui.frame:IsShown()
    ui.bossBrowseName = nil
    configureRewardPanel(mode)
    boss:Show()
    Ledger.refreshInventory()
    Ledger.refreshUI()
end

function Ledger.toggleBossPanel() Ledger.toggleRewardPanel("boss") end
function Ledger.togglePvPPanel() Ledger.toggleRewardPanel("pvp") end

function Ledger.toggleUI()
    if not ensureUI() then return end
    if ui.frame:IsShown() then ui.frame:Hide(); return end
    local left, top = rootPosition(ui.frame)
    local scale = fittedScale(Ledger.db.settings.ledgerScale, WIDTH, HEIGHT)
    placeScaled(ui.frame, scale, left, top)
    ui.frame:Show()
    if ui.bossPanel:IsShown() then
        ui.bossStandalone = false
        configureRewardPanel(ui.rewardMode)
    end
    Ledger.refreshInventory()
    Ledger.refreshUI()
end

SLASH_BISLEDGER1 = "/bisledger"
SLASH_BISLEDGER2 = "/bis"
SlashCmdList.BISLEDGER = Ledger.toggleUI
