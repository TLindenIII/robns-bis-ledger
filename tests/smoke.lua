local Ledger, widgets = {}, {}
local methods = {}
local function widget(name, parent)
    local result = setmetatable({ name = name, parent = parent, shown = true, width = 1000, height = 720, text = "" }, { __index = methods })
    widgets[#widgets + 1] = result
    if name then _G[name] = result end
    return result
end

function methods:CreateTexture(_, layer, _, sublevel)
    local texture = widget(nil, self)
    texture.layer, texture.sublevel = layer, sublevel
    return texture
end
function methods:CreateMaskTexture() return widget(nil, self) end
function methods:AddMaskTexture(mask) self.mask = mask end
function methods:CreateFontString() return widget(nil, self) end
function methods:SetScript(event, callback) self[event] = callback end
function methods:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetText(value)
    self.text = value
    if self.OnTextChanged then self:OnTextChanged(false) end
end
function methods:GetText() return self.text end
function methods:GetStringWidth() return #(self.text or "") * 7 end
function methods:Show() self.shown = true end
function methods:Hide()
    local wasShown = self.shown
    self.shown = false
    if wasShown and self.OnHide then self:OnHide() end
end
function methods:IsShown() return self.shown end
function methods:SetShown(value) self.shown = value end
function methods:SetTexture(texture) self.texture = texture end
function methods:SetBlendMode(mode) self.blendMode = mode end
function methods:SetVertexColor(...) self.vertexColor = { ... } end
function methods:SetVerticalScroll(value) self.scroll = value end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:UpdateScrollChildRect() self.scrollRectUpdates = (self.scrollRectUpdates or 0) + 1 end
function methods:HasFocus() return false end
function methods:GetFrameLevel() return 1 end
function methods:GetRight() return self.right or self.width end
function methods:GetLeft() return self.left or 0 end
function methods:GetTop() return self.top or self.height end
function methods:GetBottom() return self.bottom or 0 end
function methods:GetEffectiveScale() return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetSnapToPixelGrid(value) self.pixelSnap = value end
function methods:SetTexelSnappingBias(value) self.snapBias = value end
function methods:SetPoint(...) self.point = { ... } end
function methods:SetParent(parent) self.parent = parent end
function SetPortraitTexture(texture, unit) texture.texture = "portrait-" .. unit end
for _, name in ipairs({ "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "ClearAllPoints", "SetFont",
    "SetTextColor", "SetJustifyH", "SetWordWrap", "SetTexCoord", "SetEnabled", "SetAlpha", "SetFontObject", "SetAutoFocus",
    "SetMaxLetters", "ClearFocus", "SetFocus", "HighlightText", "SetColorTexture", "EnableMouse", "EnableMouseWheel", "SetFrameStrata",
    "SetScale", "SetAllPoints", "SetClampedToScreen", "SetMovable", "RegisterForDrag", "SetDesaturated", "SetScrollChild", "StartMoving", "StopMovingOrSizing", "SetFrameLevel", "SetAltArrowKeyMode" }) do
    methods[name] = function() end
end
function methods:SetEnabled(value) self.enabled = value end
function methods:SetTexCoord(...) self.texCoords = { ... } end
function methods:SetDesaturated(value) self.desaturated = value end
function methods:SetAlpha(value) self.alpha = value end
function methods:SetFrameStrata(value) self.strata = value end
function methods:SetNormalTexture(value) self.normalTexture = value end
function methods:SetHighlightTexture(value) self.highlightTexture = value end
function methods:SetBackdropBorderColor(...) self.backdropBorderColor = { ... } end
function methods:SetBackdropColor(...) self.backdropColor = { ... } end
function methods:SetBackdrop(backdrop) self.backdrop = backdrop end
function methods:SetAllPoints(parent) self.allPoints = parent or self.parent end
function methods:SetScale(scale) self.scale = scale end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetTextColor(...) self.textColor = { ... } end
function methods:SetColorTexture(...) self.textureColor = { ... } end
function methods:SetGradient(orientation, bottom, top) self.gradient = { orientation, bottom, top } end
function CreateColor(r, g, b, a) return { r, g, b, a } end
function CreateFrame(kind, name, parent)
    local result = widget(name, parent)
    result.kind = kind
    if kind == "PlayerModel" then
        result.SetCreature = function(self, npc)
            self.display = npc == 990002 and 137726 or npc - 800000
            if self.OnModelLoaded then self:OnModelLoaded() end
        end
        result.GetDisplayInfo = function(self) return self.display end
        result.ClearModel = function(self) self.display = nil end
    end
    return result
end
function SetPortraitTextureFromCreatureDisplayID(texture, display) texture.displayID = display end
UIParent = widget("UIParent")
UIParent:SetWidth(1600)
local pixelFactor = .8
PixelUtil = { GetPixelToUIUnitFactor = function() return pixelFactor end }
local function assertOutline(frame, pixels)
    local expected = pixels * pixelFactor / frame:GetEffectiveScale()
    for _, side in ipairs({ "left", "right", "top", "bottom" }) do
        local line = assert(frame.outline[side])
        local size = (side == "left" or side == "right") and line:GetWidth() or line:GetHeight()
        assert(math.abs(size - expected) < .00001 and line.pixelSnap and line.snapBias == 0, "uneven " .. side .. " border")
        assert(line.textureColor[4] == 1, "invisible " .. side .. " border")
    end
    assert(frame.backdropBorderColor[4] == 0)
end
UISpecialFrames, SlashCmdList = {}, {}
date = os.date
local guid, player = "Player-1-abc", "Eylune"
function UnitGUID() return guid end
function UnitName() return player end
function UnitClass()
    if player == "Alt" then return "Mage", "MAGE" end
    return "Druid", "DRUID"
end
function UnitLevel() return 60 end
function GetRealmName() return "Realm" end
function GetServerTime() return 1797600000 end
function GetInventorySlotInfo() return 1, "slot-icon" end
local cursorX, cursorY = 100, 100
function GetCursorPosition() return cursorX, cursorY end
local instanceName, instanceType, instanceMap = "Eastern Kingdoms", "none", 0
function GetInstanceInfo() return instanceName, instanceType, 0, "", 0, 0, false, instanceMap end
C_Timer = { After = function(_, callback) callback() end }
Enum = { BankType = { Character = 0 }, BagIndex = {} }
NUM_BAG_SLOTS = 4
local items = {
    [100] = { "Top helm", "INVTYPE_HEAD" }, [101] = { "Second helm", "INVTYPE_HEAD" },
    [102] = { "Other helm", "INVTYPE_HEAD" }, [200] = { "Ring", "INVTYPE_FINGER" },
    [201] = { "Another ring", "INVTYPE_FINGER" }, [300] = { "Staff", "INVTYPE_2HWEAPON" },
    [301] = { "Off hand", "INVTYPE_HOLDABLE" }, [400] = { "Bank helm", "INVTYPE_HEAD" },
    [401] = { "Bank count helm", "INVTYPE_HEAD" },
}
local function getID(value) return tonumber(value) or tonumber(tostring(value):match("item:(%d+)")) end
local function link(id, suffix, bonus)
    local fields = { id, 0, 0, 0, 0, 0, suffix or 0, 0, 60, 0, 0, 0, bonus and 1 or 0 }
    if bonus then fields[#fields + 1] = bonus end
    return "|Hitem:" .. table.concat(fields, ":") .. "|h[" .. (items[id] and items[id][1] or ("Item " .. id)) .. "]|h"
end
local bankCounts = { [401] = 1 }
C_Item = {
    GetItemInfoInstant = function(value)
        local id = getID(value)
        if items[id] then return id, "Armor", "", items[id][2], 100000 + id end
    end,
    GetItemInfo = function(value)
        local id = getID(value)
        if items[id] then return items[id][1], link(id), 3 end
    end,
    DoesItemExistByID = function(id) return items[id] ~= nil or Ledger.catalog and Ledger.catalog[id] ~= nil end,
    GetItemIconByID = function(id) return items[id] and 100000 + id end,
    RequestLoadItemDataByID = function() end,
    GetItemCount = function(id, includeBank) return includeBank and (bankCounts[id] or 0) or 0 end,
}
local equipped = { [1] = 101, [16] = 300 }
function GetInventoryItemID(_, slot) return equipped[slot] end
function GetInventoryItemLink(_, slot) return equipped[slot] and link(equipped[slot]) end
local bags = { [0] = { 102, 200 }, [6] = { 400 } }
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 16 or bag == 6 and 98 or bags[bag] and #bags[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot)
        local id = bags[bag] and bags[bag][slot]
        if id then return { itemID = id, hyperlink = link(id), stackCount = 1 } end
    end,
}
C_Bank = { FetchPurchasedBankTabIDs = function() return { 6 } end }

local brokerIcon, brokerLauncher
LibStub = { GetLibrary = function(_, name)
    if name == "LibDataBroker-1.1" then return { NewDataObject = function(_, key, object) return object end } end
    if name == "LibDBIcon-1.0" then return { Register = function(_, key, object) brokerIcon = { key, object.icon }; brokerLauncher = object end } end
end }
for _, file in ipairs({ "Core.lua", "ItemCatalog.lua", "Inventory.lua", "CurrencyData.lua", "Currencies.lua", "EncounterData.lua", "DropRates.lua", "PvPData.lua", "Bosses.lua", "PvP.lua", "IconCandidates.lua", "Search.lua", "UI.lua", "Icons.lua", "Launcher.lua" }) do
    assert(loadfile(file))("BiSLedger", Ledger)
end
local events, launcherEvents, outlineEvents
for _, frame in ipairs(widgets) do
    if frame.events and frame.events.UI_SCALE_CHANGED then outlineEvents = frame end
    if frame.events and frame.events.PLAYER_LOGIN then
        if frame.events.ADDON_LOADED then events = frame else launcherEvents = frame end
    end
end
assert(events)
events:OnEvent("ADDON_LOADED", "BiSLedger")
events:OnEvent("PLAYER_LOGIN")
launcherEvents:OnEvent("PLAYER_LOGIN")
assert(brokerIcon and brokerIcon[1] == "BiSLedger" and brokerIcon[2] == Ledger.logo)
assert(Ledger.playerGUID == guid and Ledger.currentList().label == "Pre-BiS")

local eye = Ledger.searchItems("head", "Rend eye", Ledger.character())
assert(#eye >= 1 and eye[1].id == 12587)
assert(Ledger.searchItems("head", "EYE OF REND", Ledger.character())[1].id == 12587)
assert(#Ledger.searchItems("hands", "Eye of Rend", Ledger.character()) == 0)
local ring = Ledger.searchItems("ring1", "don julios band", Ledger.character())
assert(ring[1].id == 19325 and ring[1].equipType == "INVTYPE_FINGER")
assert(Ledger.searchItems("trinket2", "Behemoth Bones", Ledger.character())[1].id == 280065)
assert(Ledger.searchItems("ranged", "Idol of the Dream", Ledger.character())[1].id == 220606)
assert(Ledger.itemInfo({ id = 12587 }).icon == Ledger.catalog[12587][6], "uncached icon fallback")
assert(Ledger.itemInfo({ id = 12587 }).name == "Eye of Rend", "uncached name fallback")
assert(Ledger.itemInfo({ id = 12587 }).source:find("Rend", 1, true), "item acquisition source missing")
assert(Ledger.itemInfo({ id = 278255, source = "Drop: Vaelorian" }).source == "Vaelorian — Hyjal Summit")
assert(Ledger.itemInfo({ id = 278505, source = "Hyjal Summit" }).source == "Kathris the Haunted — Hyjal Summit")
assert(Ledger.itemInfo({ id = 278947 }).source == "Elder Tangleclaw — The Barrow Deeps")
assert(Ledger.itemInfo({ id = 280976 }).source:find("Kathris the Haunted — Hyjal Summit", 1, true))
assert(Ledger.itemInfo({ id = 278448 }).source == "Nythus the Dreambound — Hyjal Summit")
assert(Ledger.itemInfo({ id = 278945 }).source == "Del'lynar Songwood — The Barrow Deeps")
assert(Ledger.catalogBuild:match("^1%.60%.%d+%.%d+$") and Ledger.catalog[287648] and Ledger.catalog[278948] and Ledger.catalog[286014], "current-build equipment missing")
do
    local character = Ledger.character()
    local savedFaction = character.faction
    local entry = { id = 226790, source = "Vendor: Mokvar — Orgrimmar" }
    character.faction = "Alliance"
    assert(Ledger.itemInfo(entry).source == "Vendor: Deliana — Ironforge", "catalog faction must supersede a saved Horde source")
    local alliance = Ledger.searchItems("shoulders", "Feralheart Epaulets", character)[1]
    assert(alliance.id == 226790 and alliance.source == "Vendor: Deliana — Ironforge")
    character.faction = "Horde"
    assert(Ledger.itemInfo(entry).source == "Vendor: Mokvar — Orgrimmar")
    local horde = Ledger.searchItems("shoulders", "Feralheart Epaulets", character)[1]
    assert(horde.source == "Vendor: Mokvar — Orgrimmar" and alliance.source == "Vendor: Deliana — Ironforge", "search must not cache the wrong character's vendor")
    assert(Ledger.itemInfo({ id = 226799 }, { faction = "Alliance" }).source == "Vendor: Deliana — Ironforge")
    assert(Ledger.itemInfo({ id = 1201 }, { faction = "Horde" }).source == "No Horde vendor recorded")
    character.faction = savedFaction
end
assert(Ledger.isDirectItemInput("https://www.wowhead.com/forever/item=12587"))

local bossSample = { slots = {
    head = { { id = 12587, rank = 1 } }, chest = { { id = 278255, rank = 1 } },
    hands = { { id = 278947, rank = 1 }, { id = 280965, rank = 2 }, { id = 278508, rank = 3, skip = true } },
    ring1 = { { id = 17713, rank = 1 } }, ring2 = { { id = 17713, rank = 1 } },
    main = { { id = 266153, rank = 1 } },
} }
local bossCharacter = { inventory = { carried = { { id = 278255, count = 1, place = "bags" } } } }
local targets = Ledger.bossTargets(bossCharacter, bossSample)
assert(#targets.dungeon == 2 and #targets.raid == 2)
assert(targets.dungeon[1].name == "Maraudon" and targets.dungeon[1].count == 1)
assert(#targets.dungeon[1].bosses[1].items[1].slots == 2, "same missing item in two slots must be listed together")
assert(targets.dungeon[2].bosses[1].name == "Warchief Rend Blackhand")
do
    local measurement = targets.dungeon[2].bosses[1].items[1].dropObservation
    assert(measurement and measurement.samples >= measurement.drops and measurement.npc == "Warchief Rend Blackhand")
    local p, low, high, reliability = Ledger.dropRateSummary({ drops = 2, samples = 14 })
    assert(math.abs(p - 14.2857) < .001 and low > 0 and low < p and high > p and high < 50 and reliability == "Low")
    local _, _, _, moderate = Ledger.dropRateSummary({ drops = 8, samples = 36 })
    local _, _, _, higher = Ledger.dropRateSummary({ drops = 30, samples = 120 })
    assert(moderate == "Moderate" and higher == "Higher")
end
assert(targets.raid[1].name == "Hyjal Summit" and #targets.raid[1].bosses == 1 and targets.raid[1].bosses[1].name == "Nythus the Dreambound")
assert(targets.raid[2].name == "The Barrow Deeps" and targets.raid[2].bosses[1].name == "Elder Tangleclaw")
assert(targets.raid[2].bosses[2].items[1].token, "tier-token gear must appear under its boss")
assert(targets.raid[1].bosses[1].items[1].quest, "legendary quest-start source must be shown")
assert(targets.raid[2].bosses[1].npc == 259904 and targets.raid[2].bosses[2].npc == 259906)
do
    local uncertain = Ledger.bossTargets(bossCharacter, { slots = { ring1 = { { id = 278945, rank = 1 } } } })
    assert(#uncertain.raid == 1 and uncertain.raid[1].name == "The Barrow Deeps")
    assert(uncertain.raid[1].bosses[1].name == "Del'lynar Songwood" and uncertain.raid[1].bosses[1].items[1].entry.id == 278945)
end
local portraitDisplay
Ledger.db.bossPortraits = { [259904] = 137726 }
Ledger.requestBossPortrait(targets.raid[2].bosses[1], {}, function(_, display) portraitDisplay = display end)
assert(portraitDisplay == 145087 and not Ledger.db.bossPortraits[259904], "verified portrait must supersede stale saved display")
Ledger.requestBossPortrait({ npc = 990001 }, {}, function(_, display) portraitDisplay = display end)
assert(portraitDisplay == 190001, "native model must resolve a new creature's display ID")
Ledger.requestBossPortrait({ npc = 990002 }, {}, function(_, display) portraitDisplay = display end)
assert(portraitDisplay == nil and not Ledger.db.bossPortraits[990002], "stale Nythus display must not be accepted for a different creature")
assert(Ledger.encounters["Onyxia's Lair"].Onyxia[3] == 8570)
assert(Ledger.encounters["The Barrow Deeps"]["Khalith the Dreadspinner"][3] == 144154)
assert(Ledger.encounters["The Barrow Deeps"]["Well of Sorrow"][3] == 144287)
local portraitCount = 0
for _, encounters in pairs(Ledger.encounters) do
    for _, metadata in pairs(encounters) do
        if metadata[3] > 0 then portraitCount = portraitCount + 1 else assert(metadata[4], "missing portrait fallback") end
    end
end
assert(portraitCount >= 400, "bundled encounter portrait coverage regressed")
local tagged = { classFile = "DRUID", inventory = {}, lists = {
    [1] = { label = "Feral DPS", tags = { mode = "PvE", spec = "Feral", role = "DPS" }, slots = { hands = { { id = 278947, rank = 1 } } } },
    [2] = { label = "Resto", tags = { mode = "PvE", spec = "Restoration", role = "Heal" }, slots = { hands = { { id = 278947, rank = 1 }, { id = 280965, rank = 2 } } } },
    [3] = { label = "Feral PvP", tags = { mode = "PvP", spec = "Feral", role = "DPS" }, slots = { hands = { { id = 278947, rank = 1 } } } },
    [4] = { label = "Old set", slots = {} },
} }
local allSets = Ledger.sortedLists(tagged)
assert(#allSets == 4 and allSets[1].id == 1 and allSets[4].id == 4, "gear sets with or without legacy labels must remain visible")
local sharedLoot = Ledger.bossTargetsForLists(tagged, allSets)
assert(sharedLoot.raid[1].count == 2 and #sharedLoot.raid[1].bosses[1].items == 1)
assert(#sharedLoot.raid[1].bosses[1].items[1].sets == 3 and sharedLoot.raid[1].bosses[1].items[1].sets[2].label == "Resto", "overlap must keep each gear-set name for the tooltip")
local sharedSpecs = sharedLoot.raid[1].bosses[1].items[1].specs
assert(not sharedSpecs[1] and sharedSpecs[2].name == "Feral" and sharedSpecs[3].name == "Restoration", "each distinct specialization must appear once even with multiple matching sets")
tagged.lists[1].spec = false
assert(not Ledger.listSpec(tagged, tagged.lists[1]) and Ledger.listSpec(tagged, tagged.lists[2]).name == "Restoration", "an explicit clear must override earlier specialization labels")
local trash = Ledger.bossTargets({ inventory = {} }, { slots = { main = { { id = 809, rank = 1 } } } })
assert(trash.dungeon[1].name == "Blackrock Depths" and trash.dungeon[1].bosses[1].name == "Trash / other drops")
local encounterLoot = Ledger.bossTargets({ inventory = {} }, { slots = { hands = {
    { id = 278508, rank = 1 }, { id = 278947, rank = 2 }, { id = 280965, rank = 3 },
}, chest = { { id = 278255, rank = 1 } } } })
assert(encounterLoot.raid[1].bosses[1].name == "Time-Lost Battalion" and encounterLoot.raid[1].bosses[2].name == "Old Gloomlurker", "bosses must be grouped and sorted by encounter order")
assert(not Ledger.currentBossInstance())
instanceName, instanceType, instanceMap = "Localized instance", "raid", 3052
local active = Ledger.currentBossInstance()
local instanceLoot = Ledger.bossTargets(bossCharacter, bossSample, nil, active)
assert(active.name == "The Barrow Deeps" and #instanceLoot.dungeon == 0 and #instanceLoot.raid == 1 and instanceLoot.raid[1].count == 2)
instanceName, instanceType, instanceMap = "Blackrock Spire", "party", 229
active = Ledger.currentBossInstance()
instanceLoot = Ledger.bossTargets(bossCharacter, bossSample, nil, active)
assert(active.zones["Upper Blackrock Spire"] and #instanceLoot.raid == 0 and instanceLoot.dungeon[1].name == "Blackrock Spire")
assert(instanceLoot.dungeon[1].bosses[1].name == "Warchief Rend Blackhand")
instanceName, instanceType, instanceMap = "New dungeon", "party", 99999
instanceLoot = Ledger.bossTargets(bossCharacter, bossSample, nil, Ledger.currentBossInstance())
assert(#instanceLoot.dungeon == 0 and #instanceLoot.raid == 0)
instanceName, instanceType, instanceMap = "Eastern Kingdoms", "none", 0
bossCharacter.inventory.carried[#bossCharacter.inventory.carried + 1] = { id = 12587, count = 1, place = "bags" }
targets = Ledger.bossTargets(bossCharacter, bossSample)
assert(#targets.dungeon == 1, "an instance with no missing items must disappear")

local exact = assert(Ledger.parseItem(link(100, 77, 12727)))
assert(exact.suffix == 77 and exact.bonuses[1] == 12727)
assert(Ledger.matches(exact, Ledger.parseItem(link(100, 77, 12727))))
assert(not Ledger.matches(exact, Ledger.parseItem(link(100, 78, 12727))))
assert(not Ledger.matches(exact, Ledger.parseItem(link(100, 77, 11111))))
assert(Ledger.matches({ id = 100 }, exact))
assert(Ledger.parseItem("https://www.wowhead.com/forever/item=100?bonus=12727").bonuses[1] == 12727)
assert(Ledger.addItem("head", "100"))
assert(Ledger.addItem("head", link(101)))
assert(Ledger.addItem("head", "102"))
assert(not Ledger.addItem("head", "102"))
assert(not Ledger.addItem("head", "200"))
local p, total = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(math.abs(p.head.progress - 2/3) < .00001 and math.abs(total.progress - 2/3) < .00001)
local sample = { slots = { head = Ledger.entries("head"), ring1 = { { id = 200, rank = 1 } } } }
local _, equal = Ledger.progress(Ledger.character(), sample)
assert(equal.targets == 2 and math.abs(equal.progress - 5/6) < .00001, "slots must have equal weight")
local _, empty = Ledger.progress(Ledger.character(), { slots = { head = { { id = 100, rank = 1, skip = true } } } })
assert(empty.targets == 0 and empty.progress == 0)
Ledger.setSkipped("head", 1, true)
p, total = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.best == 2 and p.head.target == 2 and p.head.complete)
assert(p.head.progress == 1 and total.progress == 1, "skip must remove the rank from the target fraction")
assert(p.head.segments[1] == "skip" and p.head.segments[2] == "reached" and p.head.segments[3] == "reached")
assert(Ledger.itemInfo(p.head.entries[2]).icon == 100101)
Ledger.reorderItem("head", 2, 1)
assert(Ledger.entries("head")[1].id == 101)
Ledger.reorderItem("head", 1, 3)
Ledger.setRank("head", 2, 1)
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.entries[1].rank == 1 and p.head.entries[2].rank == 1 and #p.head.segments == 2)
assert(p.head.bestRank == 1 and p.head.complete and p.head.targetRank == 1, "an owned tied option must complete its tier")
assert(p.head.progress == 1)
Ledger.setRank("head", 2, 2)
Ledger.setRank("head", 2, 3)
assert(Ledger.entries("head")[2].id == 101 and Ledger.entries("head")[3].rank == 3)

assert(Ledger.addItem("ring1", "200")); assert(Ledger.addItem("ring2", "200"))
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert((p.ring1.best ~= nil) ~= (p.ring2.best ~= nil), "single copy counted twice")
equipped[12] = 200; events:OnEvent("PLAYER_EQUIPMENT_CHANGED")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.ring1.best and p.ring2.best)
assert(Ledger.addItem("main", "300")); assert(Ledger.addItem("off", "301"))
p, total = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.off.inactive and total.eligible == 16)

assert(Ledger.addItem("head", "400"))
Ledger.setRank("head", 4, 1)
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.segments[1] == "open", "one pursued alternative must keep its tier open")
Ledger.setSkipped("head", 2, true)
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.segments[1] == "skip", "all skipped alternatives must gray the tier")
Ledger.setSkipped("head", 2, false)
Ledger.setRank("head", 2, 4)
assert(Ledger.addItem("head", "401"))
events:OnEvent("BANKFRAME_OPENED")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.ownership[4].bank == 1 and p.head.ownership[5].bankCount == 1)
events:OnEvent("BANKFRAME_CLOSED")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.ownership[4].count == 1)

local bankCache = { bankTabs = { { slots = { { itemLink = link(400), itemCount = 1 }, { itemLink = link(401), itemCount = 1 } } } } }
local cacheCallbacks = {}
Syndicator = {
    API = { GetCharacter = function() return bankCache end, GetCurrentCharacter = function() return "Eylune-Realm" end },
    CallbackRegistry = { RegisterCallback = function(_, event, cb) cacheCallbacks[event] = cb end },
}
events:OnEvent("ADDON_LOADED", "Syndicator")
Ledger.refreshInventory()
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.ownership[4].bank == 1 and p.head.ownership[5].bank == 1 and p.head.ownership[5].bankCount == 0)
assert(Ledger.inventoryStatus(Ledger.character()):find("Baganator", 1, true))
table.remove(bankCache.bankTabs[1].slots, 1)
cacheCallbacks.BagCacheUpdate(nil, "Eylune-Realm")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.head.ownership[4].count == 0, "Syndicator removal did not refresh ownership")

-- Hand of Justice must be recognized with a partial remote cache, even if the
-- item's link has not loaded, and from every purchased Forever bank container.
assert(Ledger.addItem("trinket1", 11815)); assert(Ledger.addItem("trinket2", 11815))
bankCounts[11815] = 1
Ledger.refreshInventory()
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.trinket1.ownership[1].bankCount == 1 and p.trinket2.ownership[1].count == 1, "native count must supplement Baganator's partial bank cache")
assert((p.trinket1.best ~= nil) ~= (p.trinket2.best ~= nil), "one bank trinket must not fill two slots")
bankCache.bankTabs[1].slots[#bankCache.bankTabs[1].slots + 1] = { itemID = 11815, itemCount = 1 }
cacheCallbacks.BagCacheUpdate(nil, "Eylune-Realm")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.trinket1.ownership[1].bank == 1 and p.trinket1.ownership[1].bankCount == 0 and p.trinket1.ownership[1].count == 1, "ID-only cached items must count exactly once")
table.remove(bankCache.bankTabs[1].slots)
bankCounts[11815] = nil
Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_2 = 6, 7
bags[7] = { 11815 }
events:OnEvent("BANKFRAME_OPENED")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.trinket1.ownership[1].bank == 1 and p.trinket1.ownership[1].count == 1, "Forever's second bank container must be scanned despite an incomplete purchased-tab list")
bags[7] = {}
events:OnEvent("BAG_UPDATE", 7)
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.trinket1.ownership[1].count == 0, "bank removal must invalidate ownership")
bankCounts[11815] = 1
events:OnEvent("BANKFRAME_CLOSED")
p = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(p.trinket1.ownership[1].bankCount == 1, "closing the bank must retain the supplemental count after switching back to Baganator")
Ledger.removeItem("trinket1", 1); Ledger.removeItem("trinket2", 1)
bankCounts[11815], bags[7] = nil, nil
Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_2 = nil, nil
Ledger.refreshInventory()

local originalGUID = guid
guid, player = "Player-2-def", "Alt"
Ledger.login()
assert(#Ledger.entries("head") == 0)
assert(Ledger.createList("Other spec"))
assert(Ledger.addItem("head", "102"))
Ledger.selectCharacter(originalGUID)
assert(#Ledger.entries("head") == 5)
assert(Ledger.createList("Feral"))
assert(#Ledger.entries("head") == 0)
Ledger.selectList(1)
assert(#Ledger.entries("head") == 5)
Ledger.selectCharacter(guid)
assert(Ledger.currentList().label == "Other spec" and #Ledger.entries("head") == 1)
assert(Ledger.createList("Drag test"))
local dragTest = Ledger.currentList()
dragTest.slots.head = { {id=100,rank=1}, {id=101,rank=1}, {id=102,rank=2}, {id=400,rank=2}, {id=401,rank=2} }
assert(Ledger.reorderItem("head", 4, 1))
local reordered = Ledger.entries("head")
assert(reordered[1].id == 400 and reordered[1].rank == 1)
assert(reordered[2].id == 100 and reordered[3].id == 101 and reordered[2].rank == reordered[3].rank)
assert(reordered[4].id == 102 and reordered[5].id == 401 and reordered[4].rank == reordered[5].rank)
assert(not Ledger.reorderItem("head", 1, 3), "dropping into an existing tie must not split it")
assert(Ledger.deleteList(Ledger.character().activeList))
assert(Ledger.currentList().label == "Pre-BiS")
assert(Ledger.deleteList(Ledger.character().activeList))
assert(Ledger.currentList().label == "Other spec")
assert(Ledger.deleteList(Ledger.character().activeList))
assert(Ledger.currentList().label == "Pre-BiS" and #Ledger.sortedLists() == 1)

guid, player = originalGUID, "Eylune"
Ledger.login()
Ledger.setSkipped("head", 1, false)
assert(SlashCmdList.BISLEDGER)
BiSLedgerDB.settings.theme = "Light"
Ledger.toggleUI()
assert(BiSLedgerFrame:IsShown())
local actualIcon, visibleTitle, portrait, characterButton, listButton, rankedRow, firstRow, settingsButton, settingsPanel, header, overallRail
local equipment = {}
for _, object in ipairs(widgets) do
    if object.texture == 100101 then actualIcon = true end
    if object.text == "Robn's BiS Ledger" then visibleTitle = true end
    if object.texture == "portrait-player" then portrait = true end
    if object.label and object.label.text == "Eylune" then characterButton = object end
    if object.label and object.label.text == "Pre-BiS" then listButton = object end
    if object.texture == "Interface\\Icons\\INV_Misc_Gear_01" then settingsButton = object.parent end
    if object.text == "Settings" then settingsPanel = object.parent end
    assert(not (object.label and (object.label.text == "Light" or object.label.text == "Dark")), "theme toggle must be removed")
    if object.OnDragStop and object.parent == BiSLedgerFrame and object.skinKind == "header" then header = object end
    if object.width == 330 and object.height == 10 and object.parts then overallRail = object end
    if object.slotName then equipment[object.slotName.text] = object end
    if object.rank and object.entry and object.entry.id == 101 then rankedRow = object end
    if object.rank and object.entry and object.index == 1 then firstRow = object end
end
assert(actualIcon and visibleTitle and not portrait, "gear icons should render without a character portrait")
assertOutline(BiSLedgerFrame, 2)
assertOutline(header, 1)
assertOutline(BiSLedgerBossFrame, 2)
pixelFactor = .55
outlineEvents:OnEvent("DISPLAY_SIZE_CHANGED")
assertOutline(BiSLedgerFrame, 2)
assertOutline(header, 1)
assertOutline(BiSLedgerBossFrame, 2)
pixelFactor = .8
outlineEvents:OnEvent("UI_SCALE_CHANGED")
assert(characterButton and listButton and rankedRow)
assert(characterButton.classIcon.texture == "Interface\\Icons\\classicon_druid" and characterButton.classIcon:IsShown())
assert(characterButton.parent == listButton.parent and listButton.point[3] < characterButton.point[3], "gear selector must sit below character")
for _, dropdown in ipairs({ characterButton, listButton }) do
    assertOutline(dropdown, 1)
    assert(dropdown.outline.right.point[1] == "BOTTOMRIGHT")
end
local specButtons = {}
for _, object in ipairs(widgets) do if object.parent == listButton.parent and object.spec then specButtons[object.spec.name] = object end end
assert(specButtons.Balance and specButtons.Feral and specButtons.Restoration)
for _, control in pairs(specButtons) do assert(control.picture.desaturated and control.outline.right.textureColor[4] == 0 and control.point[3] < listButton.point[3]) end
Ledger.currentList().tags = { spec = "Restoration" }; Ledger.refreshUI()
assert(not specButtons.Restoration.picture.desaturated, "legacy spec must be restored")
specButtons.Restoration:OnClick(); assert(Ledger.currentList().spec == false and specButtons.Restoration.picture.desaturated)
specButtons.Feral:OnClick()
assert(Ledger.currentList().spec == "Feral" and not specButtons.Feral.picture.desaturated and specButtons.Balance.picture.desaturated and specButtons.Restoration.picture.desaturated)
assert(specButtons.Feral.outline.right.textureColor[1] == listButton.outline.right.textureColor[1] and specButtons.Feral.outline.right.textureColor[4] == 1)
local originalListID = Ledger.character().activeList
Ledger.selectList(Ledger.sortedLists()[2].id); Ledger.refreshUI()
assert(specButtons.Feral.picture.desaturated and not Ledger.listSpec(Ledger.character(), Ledger.currentList()), "spec selection must be per gear set")
Ledger.selectList(originalListID); Ledger.refreshUI(); assert(not specButtons.Feral.picture.desaturated)
assert(equipment.Head.point[2] == 14 and equipment.Head.point[3] == -39 and equipment.Head.width == 445)
assert(equipment.Hands.point[2] == 14 and equipment.Hands.point[3] == -231 and equipment.Hands.width == 445)
assert(equipment.Waist.point[2] == 647 and equipment.Waist.point[3] == -39)
assert(BiSLedgerDB.settings.theme == "Dark" and BiSLedgerFrame.backdrop.bgFile:find("WHITE8X8", 1, true))
local gearPanel, detailPanel = equipment.Head.parent, rankedRow.parent.parent.parent
assert(header.skinGradient:IsShown() and header.skinGradient.gradient[1] == "VERTICAL")
assert(gearPanel.skinGradient:IsShown() and detailPanel.skinGradient:IsShown())
assert(gearPanel.backdropColor[1] < detailPanel.backdropColor[1], "Field Ledger must have distinct tan panels")
assert(gearPanel.skinGradient.gradient[2][4] == 1 and detailPanel.skinGradient.gradient[2][4] == 1, "Field Ledger panels must be opaque")
assert(overallRail, "top progress bar missing")
local _, uiTotal = Ledger.progress(Ledger.character(), Ledger.currentList())
assert(uiTotal.earned > math.floor(uiTotal.earned), "test setup must exercise a partial segment")
assert(overallRail.partial and overallRail.partial:IsShown() and overallRail.partial.width > 0 and overallRail.partial.width < overallRail.parts[1].width)
assert(rankedRow:GetWidth() == 1078 and rankedRow.ownership.text == "Equipped")
assert(rankedRow.OnDragStart and rankedRow.item.OnDragStart and rankedRow.grip.OnDragStart and rankedRow.remove and rankedRow.wowhead and rankedRow.skip, "row drag and direct actions must be available")
GameTooltip = { shown = false, SetOwner = function() end, SetHyperlink = function() end,
    AddLine = function() end, Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end }
MouseIsOver = function(frame) return frame == equipment.Head end
equipment.Head:OnEnter(); assert(not GameTooltip.shown)
Ledger.refreshUI(); assert(equipment.Head.hovered, "equipment hover must survive refresh")
equipment.Head.imageButton:OnEnter(); assert(GameTooltip.shown)
equipment.Head.imageButton:OnLeave(); assert(not GameTooltip.shown and equipment.Head.hovered)
equipment.Head.nameButton:OnEnter(); assert(GameTooltip.shown)
MouseIsOver = function() return false end
equipment.Head.nameButton:OnLeave(); assert(not GameTooltip.shown and not equipment.Head.hovered)
assert(rankedRow.item:GetWidth() == 30 and rankedRow.nameButton:GetWidth() < 307)
rankedRow.item:OnEnter(); assert(GameTooltip.shown)
rankedRow.item:OnLeave(); assert(not GameTooltip.shown)
rankedRow.nameButton:OnEnter(); assert(GameTooltip.shown)
rankedRow.nameButton:OnLeave(); assert(not GameTooltip.shown)
GameTooltip, MouseIsOver = nil, nil
local modified, linked
IsModifiedClick = function(action) return modified == action end
HandleModifiedItemClick = function(itemLink) linked = { modified, itemLink }; return true end
for _, action in ipairs({ "CHATLINK", "DRESSUP" }) do
    modified = action
    rankedRow.item:OnClick()
    assert(linked[1] == action and getID(linked[2]) == 101, "modified item click failed")
end
modified = nil
characterButton:OnClick()
local menu
for _, object in ipairs(widgets) do if object.owner == characterButton and object.options then menu = object end end
assert(menu and menu.rows[1].optionIcon.texture == "Interface\\Icons\\classicon_druid" and menu.rows[1].optionIcon:IsShown())
assert(menu.rows[2].optionIcon.texture == "Interface\\Icons\\classicon_mage" and menu.rows[2].optionIcon:IsShown(), "all character menu rows must show their own class")
menu.rows[2]:OnClick()
assert(specButtons.Balance.spec.name == "Arcane" and specButtons.Feral.spec.name == "Fire" and specButtons.Restoration.spec.name == "Frost", "alternate characters must see their class specializations")
characterButton:OnClick(); menu.rows[1]:OnClick()
assert(specButtons.Feral.spec.name == "Feral" and not specButtons.Feral.picture.desaturated)
listButton:OnClick()
assert(menu and menu.point[1] == "TOPLEFT" and menu.point[2] == listButton and menu.point[3] == "BOTTOMLEFT" and menu:GetWidth() == listButton:GetWidth())
for _, option in ipairs(menu.options) do assert(not option.label:find("Import", 1, true)) end
local manageIndex = #Ledger.sortedLists() + 2
assert(menu.options[1].header and menu.rows[1].enabled == false and not menu.rows[1].optionIcon:IsShown())
assert(menu.options[manageIndex].label == "Manage gear sets" and menu.options[manageIndex].header)
assert(menu.options[manageIndex + 1].label == "+ New gear set" and menu.options[manageIndex + 2].label == "Rename gear set" and menu.options[manageIndex + 3].danger)
local function selectMenu(label)
    for index, option in ipairs(menu.options) do if option.label == label then menu.rows[index]:OnClick(); return end end
    error("missing menu option: " .. label)
end
selectMenu("+ New gear set")
local listDialog, confirmDialog, saveList, deleteConfirm, cancelConfirm
for _, object in ipairs(widgets) do
    if object.mode == "new" and object.edit then listDialog = object end
    if object.label and object.label.text == "Save" then saveList = object end
    if object.heading and object.description then confirmDialog = object end
    if object.label and object.label.text == "Delete" then deleteConfirm = object end
end
for _, object in ipairs(widgets) do
    if object.label and object.label.text == "Cancel" and object.parent == deleteConfirm.parent then cancelConfirm = object end
end
listDialog.edit:SetText("Temporary set"); saveList:OnClick()
assert(Ledger.currentList().label == "Temporary set" and #Ledger.entries("head") == 0)
assert(not Ledger.currentList().tags and not listDialog.tagControls)
listButton:OnClick(); selectMenu("Rename gear set")
listDialog.edit:SetText("Renamed set"); saveList:OnClick()
assert(Ledger.currentList().label == "Renamed set")
listButton:OnClick(); selectMenu("Delete gear set")
assert(confirmDialog:IsShown() and Ledger.currentList().label == "Renamed set")
cancelConfirm:OnClick(); assert(Ledger.currentList().label == "Renamed set")
listButton:OnClick(); selectMenu("Delete gear set"); deleteConfirm:OnClick()
assert(Ledger.currentList().label == "Pre-BiS" and #Ledger.entries("head") == 5)
listButton:OnClick()
listButton:OnClick()
rankedRow.rank:OnClick()
assert(menu.owner == rankedRow.rank and menu.options[1].label == "Tie with rank #1")
rankedRow.rank:OnClick()
assert(not menu:IsShown())
assert(firstRow.entry.rank == 1)
firstRow.rank:OnClick()
assert(menu.options[1].label == "Tie with rank #2", "rank one must only offer a tie to an existing other rank")
firstRow.rank:OnClick()
assert(not menu:IsShown(), "clicking the same rank must close the menu")
rankedRow.wowhead:OnClick()
local wowheadURL
for _, object in ipairs(widgets) do if object.text == "https://www.wowhead.com/forever/item=101" then wowheadURL = object end end
assert(wowheadURL, "Wowhead button did not provide item URL")
IsControlKeyDown = function() return true end
wowheadURL:OnKeyDown("C")
assert(not wowheadURL.parent.parent:IsShown(), "Ctrl+C must close the link dialog after native copy")
rankedRow.rank:OnClick()
local tieAction
for index, option in ipairs(menu.options) do if option.label == "Tie with rank #1" then tieAction = menu.rows[index] end end
assert(tieAction); tieAction:OnClick()
assert(Ledger.entries("head")[1].rank == 1 and Ledger.entries("head")[2].rank == 1, "explicit tie action must share the selected rank")
local entries = Ledger.entries("head")
local dragged = entries[2]
local remaining = entries[1]
local third = entries[3]
local scroll = rankedRow.parent.parent
cursorY = scroll:GetTop() - 2.75 * 46
rankedRow:OnDragStart(); rankedRow:OnDragStop()
assert(entries[1] == remaining and entries[2] == third and entries[3] == dragged, "drag must remove an item from its old rank without substituting the neighboring entry")
assert(entries[1].rank == 1 and entries[2].rank == 2 and entries[3].rank == 3)
assert(Ledger.rankBoundary({ {rank=1}, {rank=2}, {rank=2}, {rank=3} }, 1.6) == 2)
assert(Ledger.rankBoundary({ {rank=1}, {rank=2}, {rank=2}, {rank=3} }, 2.7) == 4)
rankedRow.remove:OnClick(); assert(confirmDialog:IsShown() and #entries == 5)
cancelConfirm:OnClick(); assert(#entries == 5)
rankedRow.remove:OnClick(); deleteConfirm:OnClick(); assert(#entries == 4)
assert(Ledger.addItem("head", third.id)); Ledger.refreshUI()
assert(settingsButton and settingsPanel)
settingsButton:OnClick()
assert(settingsPanel:IsShown())
assert(settingsPanel.point[1] == "TOPLEFT" and settingsPanel.point[2] == BiSLedgerFrame and settingsPanel.point[3] == "TOPRIGHT")
BiSLedgerFrame.right = 1450; header:OnDragStop()
assert(settingsPanel.point[1] == "TOPRIGHT" and settingsPanel.point[2] == BiSLedgerFrame, "settings must stay on screen")
BiSLedgerFrame.right = 1000; header:OnDragStop()
assert(settingsPanel.point[1] == "TOPLEFT", "settings must redock to the right")
assert(BiSLedgerDB.settings.theme == "Dark" and BiSLedgerFrame.backdropColor[1] < .2)
assert(listButton.outline.right.textureColor[4] == 1 and specButtons.Feral.outline.right.textureColor[1] == listButton.outline.right.textureColor[1], "dropdown and selected spec borders must follow the theme")
assert(header.skinGradient:IsShown() and gearPanel.skinGradient:IsShown(), "dark theme must retain Field Ledger styling")
assert(BiSLedgerBossFrame.backdropColor[1] == BiSLedgerFrame.backdropColor[1], "side panel must follow theme")
assert(not BiSLedgerDB.settings.themeParts)
settingsButton:OnClick()
local searchBox
for _, object in ipairs(widgets) do if object.OnArrowPressed and object.OnEnterPressed then searchBox = object; break end end
assert(searchBox, "name-search input not found")
local shade, ownedButton
for _, object in ipairs(widgets) do
    if object.allPoints == gearPanel then shade = object end
    if object.label and object.label.text == "Owned" then ownedButton = object end
end
assert(shade and ownedButton)
for id = 500, 506 do items[id] = { "Unranked helm " .. id, "INVTYPE_HEAD" }; bags[0][#bags[0] + 1] = id end
Ledger.refreshInventory()
ownedButton:OnClick()
assert(menu.owner == ownedButton and menu.limit == 5 and menu.point[1] == "TOPLEFT" and menu.point[2] == BiSLedgerFrame and menu.point[3] == "TOPRIGHT" and menu.point[4] == 8)
assert(#menu.options == 7 and menu.rows[5]:IsShown() and not menu.rows[6]:IsShown())
menu:OnMouseWheel(-1); assert(menu.offset == 1)
ownedButton:OnClick()
for id = 500, 506 do table.remove(bags[0]) end
Ledger.refreshInventory()
ownedButton:OnClick(); assert(#menu.options == 1 and menu.options[1].label == "No unranked owned items" and menu:GetHeight() == 36)
ownedButton:OnClick()
searchBox:SetText("Eye of Re")
local foundResult
for _, object in ipairs(widgets) do
    if object.entry and object.entry.id == 12587 and object.resultIndex and object:IsShown() then foundResult = object; break end
end
assert(foundResult, "partial-name autocomplete did not render Eye of Rend")
assert(shade:IsShown() and foundResult.status.text == "", "search must dim equipment and omit the add label")
MouseIsOver = function(frame) return frame == BiSLedgerFrame or frame == foundResult.parent end
BiSLedgerFrame:OnEvent("GLOBAL_MOUSE_DOWN"); assert(searchBox:GetText() == "Eye of Re")
MouseIsOver = function(frame) return frame == BiSLedgerFrame end
BiSLedgerFrame:OnEvent("GLOBAL_MOUSE_DOWN"); assert(searchBox:GetText() == "" and not shade:IsShown() and not foundResult.parent:IsShown())
searchBox:SetText("Eye of Re")
foundResult:OnClick()
assert(Ledger.entries("head")[#Ledger.entries("head")].id == 12587, "search result click did not add item")
assert(not Ledger.addItem("head", 12587), "duplicate search result was added")
searchBox:SetText("Lionheart Helm")
searchBox:OnEnterPressed()
assert(Ledger.entries("head")[#Ledger.entries("head")].id == 12640, "name-search Enter did not add item")
searchBox:SetText("unlikelyzzzzzz")
local countBefore = #Ledger.entries("head")
searchBox:OnEnterPressed()
assert(#Ledger.entries("head") == countBefore, "empty search added an item")
assert(Ledger.addItem("hands", 278947)); assert(Ledger.addItem("hands", 280965))
Ledger.refreshUI()
local bossButton, bossSelector, ledgerGrip, bossGrip, bossScroll, bossTitle, bossShade
for _, object in ipairs(widgets) do
    if object.texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" and object.parent.parent == header then bossButton = object.parent end
    if object.parent == BiSLedgerBossFrame and object.kind == "ScrollFrame" then bossScroll = object end
    if object.text == "Boss Loot" then bossTitle = object end
    if object.normalTexture == "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up" then
        if object.parent == BiSLedgerFrame then ledgerGrip = object
        elseif object.parent == BiSLedgerBossFrame then bossGrip = object end
    end
end
assert(bossButton and bossScroll and bossTitle and ledgerGrip and bossGrip)
for _, object in ipairs(widgets) do if object.allPoints == bossScroll and object.OnMouseDown then bossShade = object end end
assert(bossShade and not bossShade:IsShown())
settingsButton:OnClick(); assert(settingsPanel:IsShown())
bossButton:OnClick(); assert(BiSLedgerBossFrame:IsShown() and not settingsPanel:IsShown())
assert(BiSLedgerBossFrame.point[1] == "TOPLEFT" and BiSLedgerBossFrame.point[2] == BiSLedgerFrame)
assert(BiSLedgerBossFrame:GetHeight() == BiSLedgerFrame:GetHeight() and BiSLedgerBossFrame.point[4] == 0 and BiSLedgerBossFrame.point[5] == 0)
for _, object in ipairs(widgets) do
    if object.parent == BiSLedgerBossFrame and object.label and object.label.text == "Upper Blackrock Spire" then bossSelector = object end
end
assert(bossSelector, "instance selector should list tracked, missing items")
local swap, rewardIcon
for _, object in ipairs(widgets) do
    if object.parent == bossTitle.parent and object.label and object.OnClick then
        if object.picture and object.picture.texture == "Interface\\Icons\\Ability_DualWield" then swap = object end
    end
    if object.parent == bossTitle.parent and object.texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" then rewardIcon = object end
end
assert(swap and not swap:IsShown() and rewardIcon, "attached Boss Loot must show its skull and hide the swap button")
local function selectInstance(name)
    if bossSelector.fullLabel == name then return end
    bossSelector:OnClick()
    for index, option in ipairs(menu.options) do
        if option.label == name then
            assert(option.count and menu.rows[index].count:IsShown() and menu.rows[index].count.point[1] == "RIGHT")
            menu.rows[index]:OnClick(); return
        end
    end
    error("instance option missing: " .. name)
end
bossSelector:OnClick()
assert(menu.owner == bossSelector and menu.parent == BiSLedgerBossFrame and #menu.options == 4)
assert(bossShade:IsShown())
assert(menu.options[1].label == "Dungeons" and menu.options[3].label == "Raids" and menu.options[1].header)
Ledger.refreshUI(); assert(menu:IsShown() and menu.owner == bossSelector and menu.strata == "TOOLTIP", "inventory and item-cache refresh must keep the instance menu open")
menu.rows[4]:OnClick()
assert(not bossShade:IsShown())
local firstBossHeading, secondBossHeading
for _, object in ipairs(widgets) do
    if object.picture and object.label and object.label.text == "Elder Tangleclaw" then firstBossHeading = object end
    if object.picture and object.label and object.label.text == "Ravus and Darlissa" then secondBossHeading = object end
end
assert(bossSelector.label.text == "The Barrow Deeps")
assert(firstBossHeading.picture:GetWidth() == 50 and firstBossHeading.picture.displayID == 145087)
assert(firstBossHeading.ring.texture == "Interface\\AddOns\\BiSLedger\\Media\\PortraitRing" and firstBossHeading.ribbon.point[1] == "LEFT" and firstBossHeading.ribbon.point[2] == 28)
assert(secondBossHeading.picture.displayID == 2834 and firstBossHeading.point[3] - secondBossHeading.point[3] >= 114)
settingsButton:OnClick(); assert(not BiSLedgerBossFrame:IsShown() and settingsPanel:IsShown())
ownedButton:OnClick(); assert(not settingsPanel:IsShown() and menu.owner == ownedButton and menu:IsShown())
ownedButton:OnClick()
bossButton:OnClick(); assert(BiSLedgerBossFrame:IsShown())
ownedButton:OnClick(); assert(not BiSLedgerBossFrame:IsShown() and menu.owner == ownedButton and menu:IsShown())
ownedButton:OnClick()
bossButton:OnClick(); assert(BiSLedgerBossFrame:IsShown() and not settingsPanel:IsShown())
BiSLedgerFrame.right = 1450; header:OnDragStop(); assert(BiSLedgerBossFrame.point[1] == "TOPLEFT" and BiSLedgerBossFrame.point[4] == 0)
BiSLedgerFrame.right = 1000; header:OnDragStop(); assert(BiSLedgerBossFrame.point[1] == "TOPLEFT")
local originalScale = BiSLedgerFrame:GetEffectiveScale()
assert(ledgerGrip:IsShown() and not bossGrip:IsShown())
cursorX, cursorY = 900, 200
ledgerGrip:OnDragStart(); cursorX, cursorY = 730, 310; ledgerGrip:OnDragStop()
local sharedScale = BiSLedgerFrame:GetEffectiveScale()
assert(sharedScale < originalScale and BiSLedgerBossFrame:GetEffectiveScale() == sharedScale and Ledger.db.settings.ledgerScale == sharedScale)
assertOutline(BiSLedgerFrame, 2)
assertOutline(BiSLedgerBossFrame, 2)
assertOutline(header, 1)
assert(ledgerGrip.point[2] == -(BiSLedgerFrame.outlineWidth + 2) and ledgerGrip.point[3] == BiSLedgerFrame.outlineWidth + 2)
brokerLauncher.OnClick(nil, "LeftButton")
assert(not BiSLedgerFrame:IsShown() and not BiSLedgerBossFrame:IsShown())
brokerLauncher.OnClick(nil, "RightButton")
assert(BiSLedgerBossFrame:IsShown() and not BiSLedgerFrame:IsShown() and BiSLedgerBossFrame.point[1] == "CENTER")
assert(bossGrip:IsShown())
local originalBossHeight, originalBossWidth, originalScrollHeight = BiSLedgerBossFrame:GetHeight(), BiSLedgerBossFrame:GetWidth(), bossScroll:GetHeight()
assert(BiSLedgerBossFrame:GetEffectiveScale() == sharedScale)
cursorX, cursorY = 800, 200
bossGrip:OnDragStart(); cursorX, cursorY = 730, 340; bossGrip:OnDragStop()
local savedBossHeight = BiSLedgerBossFrame:GetHeight()
assert(savedBossHeight < originalBossHeight and Ledger.db.settings.bossHeight == savedBossHeight and Ledger.db.settings.ledgerScale == sharedScale)
assert(BiSLedgerBossFrame:GetEffectiveScale() == sharedScale and BiSLedgerBossFrame:GetWidth() == originalBossWidth and bossScroll:GetHeight() < originalScrollHeight)
brokerLauncher.OnClick(nil, "RightButton"); brokerLauncher.OnClick(nil, "RightButton")
assert(BiSLedgerBossFrame:GetHeight() == savedBossHeight and BiSLedgerBossFrame:GetEffectiveScale() == sharedScale)
bags[0][#bags[0] + 1] = 278947; bags[0][#bags[0] + 1] = 280965
Ledger.refreshInventory()
assert(bossSelector.label.text == "Upper Blackrock Spire", "empty raid group must disappear and select an available dungeon")
bossSelector:OnClick(); assert(#menu.options == 1 and not menu.options[1].header); menu.rows[1]:OnClick()
table.remove(bags[0]); table.remove(bags[0]); Ledger.refreshInventory()
selectInstance("The Barrow Deeps"); assert(bossSelector.label.text == "The Barrow Deeps")
bossSelector:OnClick()
instanceName, instanceType, instanceMap = "Blackrock Spire", "party", 229
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(bossTitle.text == "Blackrock Spire" and bossSelector.fullLabel == "Blackrock Spire" and bossSelector:IsShown())
assert(not menu:IsShown() and not bossShade:IsShown() and bossScroll.point[3] == -99)
assert(firstBossHeading.label.text == "Warchief Rend Blackhand" and not secondBossHeading:IsShown())
selectInstance("The Barrow Deeps")
Ledger.refreshInventory()
assert(bossTitle.text == "Boss Loot" and bossSelector.fullLabel == "The Barrow Deeps", "refresh must preserve manual browsing")
brokerLauncher.OnClick(nil, "RightButton"); brokerLauncher.OnClick(nil, "RightButton")
assert(bossSelector.fullLabel == "Blackrock Spire" and firstBossHeading.label.text == "Warchief Rend Blackhand", "reopening defaults to the current instance")
instanceName, instanceType, instanceMap = "Hyjal Summit", "raid", 2981
events:OnEvent("ZONE_CHANGED_NEW_AREA")
local noInstanceLoot
for _, object in ipairs(widgets) do if object.text == "No missing loot in this instance" and object:IsShown() then noInstanceLoot = true end end
assert(bossTitle.text == "Hyjal Summit" and noInstanceLoot and bossSelector:IsShown() and bossSelector.fullLabel == "Hyjal Summit")
selectInstance("The Barrow Deeps")
selectInstance("Hyjal Summit")
assert(bossTitle.text == "Hyjal Summit" and bossSelector.fullLabel == "Hyjal Summit", "the empty current instance remains selectable")
instanceName, instanceType, instanceMap = "Eastern Kingdoms", "none", 0
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(bossTitle.text == "Boss Loot" and bossSelector:IsShown() and bossSelector.label.text == "The Barrow Deeps" and bossScroll.point[3] == -99)
local bossItem
for _, object in ipairs(widgets) do if object.imageButton and object.item and object:IsShown() then bossItem = object; break end end
assert(bossItem, "boss loot needs a hoverable item icon")
GameTooltip = { shown = false, SetOwner = function(self, _, anchor) self.anchor = anchor end, SetHyperlink = function() end,
    AddLine = function() end, Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end }
MouseIsOver = function(frame) return frame == bossItem end
bossItem:OnEnter(); assert(not GameTooltip.shown)
local highlight = bossItem.backdropBorderColor[1]
Ledger.refreshUI(); assert(bossItem.hovered and bossItem.backdropBorderColor[1] == highlight, "hover must survive boss-panel refresh")
bossItem.imageButton:OnEnter(); assert(GameTooltip.shown and GameTooltip.anchor == "ANCHOR_LEFT")
bossItem.imageButton:OnMouseWheel(-1); assert(not GameTooltip.shown)
assert(bossItem.point[2] == 14 and bossItem.width < BiSLedgerBossFrame.width - 26)
do
    local saved = bossItem.item.dropObservation
    local key = "259904:278947"
    local original = Ledger.dropRates[key]
    Ledger.dropRates[key] = { 2, 14, "Test Forever observation" }
    Ledger.refreshUI()
    assert(bossItem.item.entry.id == 278947 and bossItem.rateBadge:IsShown() and bossItem.rateBadge.label.text == "~14.3%")
    GameTooltip.SetText = function(self, title) self.title, self.lines = title, {} end
    GameTooltip.AddLine = function(self, line) self.lines[#self.lines + 1] = line end
    bossItem.rateBadge:OnEnter()
    assert(GameTooltip.title == "Observed Forever drop rate" and GameTooltip.lines[1]:find("2 of 14", 1, true))
    assert(GameTooltip.lines[3] == "Low sample reliability" and GameTooltip.lines[4]:find("Test Forever observation", 1, true))
    bossItem.rateBadge:OnLeave(); assert(not GameTooltip.shown)
    Ledger.dropRates[key] = { 1, 2, "Test Forever observation" }; Ledger.refreshUI()
    local rateLabel = bossItem.rateBadge.label
    assert(rateLabel.text == "~50.0%", "small samples show a percentage")
    local color = rateLabel.textColor
    assert(color[1] == color[2] and color[2] == color[3] and color[1] < 0.8, "low-sample rates are gray")
    bossItem.rateBadge:OnEnter(); assert(GameTooltip.lines[1]:find("1 of 2", 1, true))
    bossItem.rateBadge:OnLeave()
    Ledger.dropRates[key] = { 1, 29, "Test Forever observation" }; Ledger.refreshUI()
    assert(rateLabel.textColor[1] == color[1], "gray applies below 30 observations")
    Ledger.dropRates[key] = { 1, 30, "Test Forever observation" }; Ledger.refreshUI()
    assert(rateLabel.textColor[1] > color[1], "standard brightness starts at 30 observations")
    Ledger.dropRates[key] = { 1, 2500, "Test Forever observation" }; Ledger.refreshUI()
    assert(rateLabel.text == "<0.1%", "a nonzero rate must not round down to zero")
    Ledger.dropRates[key] = nil; Ledger.refreshUI(); assert(not bossItem.rateBadge:IsShown())
    Ledger.dropRates[key] = original; Ledger.refreshUI()
    assert((bossItem.item.dropObservation ~= nil) == (saved ~= nil))
end
GameTooltip = nil
local previousSet = Ledger.character().activeList
local scope
for _, object in ipairs(widgets) do if object.label and object.label.text == "All gear sets" then scope = object end end
assert(scope and scope:IsShown() and scope.parent == BiSLedgerBossFrame and scope.point[1] == "TOPRIGHT")
assert(scope:GetHeight() == bossSelector:GetHeight())
bossSelector:OnClick()
for index, option in ipairs(menu.options) do
    if option.label == "Upper Blackrock Spire" then
        assert(menu.rows[index].label.text:sub(-3) == "..." and menu.rows[index].count.text == "(" .. option.count .. ")", "long instance names must leave room for the loot count")
    end
end
bossSelector:OnClick()
assert(swap:IsShown() and rewardIcon.texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" and bossTitle:GetWidth() >= 175, "standalone Boss Loot header must have room for the title and icon")
local function selectScope(name)
    scope:OnClick()
    assert(menu.point[1] == "TOPRIGHT" and menu.point[2] == scope and bossShade:IsShown() and menu:GetWidth() == scope:GetWidth())
    selectMenu(name)
end
assert(Ledger.createList("Empty boss test")); Ledger.refreshUI()
selectScope("Empty boss test")
assert(not bossSelector:IsShown())
local emptyBossText
for _, object in ipairs(widgets) do if object.text == "No missing boss loot for these gear sets" and object:IsShown() then emptyBossText = true end end
assert(emptyBossText, "empty loot panel message missing")
Ledger.deleteList(Ledger.character().activeList); Ledger.selectList(previousSet); Ledger.refreshUI()
assert(scope.label.text == "All gear sets", "deleted scope must reset")
assert(Ledger.createList("Feral DPS test")); local dpsID = Ledger.character().activeList
assert(Ledger.toggleListSpec("Feral"))
assert(Ledger.addItem("hands", 278947))
assert(Ledger.createList("Resto test")); local healID = Ledger.character().activeList
assert(Ledger.toggleListSpec("Restoration"))
assert(Ledger.addItem("hands", 278947)); assert(Ledger.addItem("hands", 280965))
Ledger.character().bossFilters = { role = { Tank = true } } -- Saved 2.6.0 metadata must not restrict the simplified selector.
Ledger.refreshUI()
if bossSelector.label.text ~= "The Barrow Deeps" then selectInstance("The Barrow Deeps") end
assert(bossSelector.label.text == "The Barrow Deeps")
local sharedRow
for _, object in ipairs(widgets) do if object.imageButton and object.item and object.item.entry.id == 278947 and object:IsShown() then sharedRow = object end end
assert(sharedRow and #sharedRow.item.sets == 3 and not sharedRow.tagBadges, "all sets must share one clean item row")
assert(sharedRow.details.text:find("Hands BiS", 1, true), "a shared item with agreeing ranks must retain the BiS label")
assert(sharedRow.specIcons[1]:IsShown() and sharedRow.specIcons[1].picture.texture == "Interface\\Icons\\Ability_Racial_BearForm")
assert(sharedRow.specIcons[2]:IsShown() and sharedRow.specIcons[2].picture.texture == "Interface\\Icons\\Spell_Nature_HealingTouch" and not sharedRow.specIcons[3]:IsShown(), "two sets sharing Feral must show only one Feral icon")
local function assertSpecTooltip(badge, title, ...)
    GameTooltip = { shown = false, lines = {}, SetOwner = function() end,
        SetText = function(self, value) self.title, self.lines = value, {} end,
        AddLine = function(self, value) self.lines[#self.lines + 1] = value end,
        Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end }
    badge:OnEnter()
    assert(GameTooltip.shown and GameTooltip.title == title and #GameTooltip.lines == select("#", ...))
    for index = 1, select("#", ...) do assert(GameTooltip.lines[index] == select(index, ...)) end
    badge:OnLeave(); assert(not GameTooltip.shown)
    GameTooltip = nil
end
assertSpecTooltip(sharedRow.specIcons[1], "Feral", "Pre-BiS", "Feral DPS test")
assertSpecTooltip(sharedRow.specIcons[2], "Restoration", "Resto test")
scope:OnClick()
for index, option in ipairs(menu.options) do
    if option.label == "Feral DPS test" then assert(menu.rows[index].optionIcon:IsShown() and menu.rows[index].optionIcon.texture == "Interface\\Icons\\Ability_Racial_BearForm" and menu.rows[index].label.text:sub(-3) == "...") end
    if option.label == "Resto test" then assert(menu.rows[index].optionIcon:IsShown() and menu.rows[index].optionIcon.texture == "Interface\\Icons\\Spell_Nature_HealingTouch") end
end
scope:OnClick()
selectScope("Feral DPS test")
assert(#sharedRow.item.sets == 1 and scope.fullLabel == "Feral DPS test")
assert(sharedRow.details.text:find("Hands BiS", 1, true) and sharedRow.item.sets[1].slots[1] == "Hands BiS")
assert(scope.specIcon:IsShown() and scope.specIcon.texture == "Interface\\Icons\\Ability_Racial_BearForm" and not sharedRow.specIcons[1]:IsShown(), "single-set view must show the selected spec only in the dropdown")
BiSLedgerBossFrame:SetHeight(218); Ledger.refreshUI()
assert(bossScroll:GetHeight() == 103)
assert(bossScroll.scrollRectUpdates and bossScroll.scrollRectUpdates > 0)
bossScroll:OnMouseWheel(-1)
assert(bossScroll:GetVerticalScroll() == 0, "one boss and one item fit without scrolling into trailing space")
selectScope("Resto test")
bossScroll:OnMouseWheel(-10)
assert(bossScroll:GetVerticalScroll() == 111, "only actual overflow should be scrollable")
selectScope("Feral DPS test")
assert(bossScroll:GetVerticalScroll() == 0, "shorter loot lists must reset the scroll")
selectScope("Resto test"); bossScroll:OnMouseWheel(-10)
BiSLedgerBossFrame:SetHeight(savedBossHeight); Ledger.refreshUI()
assert(bossScroll:GetVerticalScroll() == 0, "resizing to fit all loot must clear the scroll offset")
selectScope("All gear sets")
assert(not scope.specIcon:IsShown() and sharedRow.specIcons[1]:IsShown() and sharedRow.specIcons[2]:IsShown())
Ledger.deleteList(healID); Ledger.deleteList(dpsID); Ledger.selectList(previousSet); Ledger.refreshUI()
if bossSelector.label.text ~= "Upper Blackrock Spire" then selectInstance("Upper Blackrock Spire") end
bossSelector:OnClick(); assert(menu:IsShown() and menu.parent == BiSLedgerBossFrame)
menu.rows[2]:OnClick()
brokerLauncher.OnClick(nil, "LeftButton")
assert(BiSLedgerFrame:IsShown() and BiSLedgerBossFrame:IsShown() and BiSLedgerBossFrame.point[2] == BiSLedgerFrame)
assert(BiSLedgerFrame:GetEffectiveScale() == sharedScale and BiSLedgerBossFrame:GetEffectiveScale() == sharedScale and not bossGrip:IsShown())
assert(not scope:IsShown() and not swap:IsShown() and bossScroll.point[3] == -99)
for _, object in ipairs(widgets) do
    if object.specIcons and object:IsShown() then assert(not object.specIcons[1]:IsShown(), "docked boss panel must hide specialization icons") end
end
assert(BiSLedgerBossFrame:GetHeight() == BiSLedgerFrame:GetHeight() and Ledger.db.settings.bossHeight == savedBossHeight)
brokerLauncher.OnClick(nil, "LeftButton")
assert(not BiSLedgerFrame:IsShown() and not BiSLedgerBossFrame:IsShown())

-- Both PvP reward paths use current character progress and share items across sets.
function UnitFactionGroup() return "Alliance" end
C_Reputation = { GetFactionDataByID = function(id)
    if id == 730 then return { reaction = 6, currentStanding = 13200, currentReactionThreshold = 9000, nextReactionThreshold = 21000 } end
end }
C_MajorFactions = { GetMajorFactionProgressionInfo = function(id)
    assert(id == 2800); return { renownLevel = 9, renownReputationEarned = 450, renownLevelThreshold = 1000 }
end }
function methods:SetAtlas(atlas) self.atlas = atlas end
C_Texture = { GetAtlasInfo = function(atlas) return atlas:find("UI%-Character%-Info%-Honor%-Icon%-") and {} or nil end }
Ledger.selectCharacter(Ledger.playerGUID)
local pvpCharacter = Ledger.character()
Ledger.refreshPvPProgress()
assert(pvpCharacter.faction == "Alliance" and pvpCharacter.pvpProgress.AV.level == 6 and pvpCharacter.pvpProgress.AV.value == 4200)
assert(pvpCharacter.pvpProgress.honor.level == 9 and pvpCharacter.pvpProgress.honor.maximum == 1000)
do
    local thresholds, first, last = Ledger.pvpThresholds(false)
    assert(thresholds[last] == 42000 and Ledger.pvpTotalProgress(pvpCharacter.pvpProgress.AV, thresholds, first, last) == 13200)
    thresholds, first, last = Ledger.pvpThresholds(true)
    assert(thresholds[last] == 24750 and Ledger.pvpTotalProgress(pvpCharacter.pvpProgress.honor, thresholds, first, last) == 12600)
    assert(Ledger.pvpTotalProgress({ level = 14, value = 0 }, thresholds, first, last) == 24750)
    assert(Ledger.pvpTotalProgress(nil, thresholds, first, last) == nil)
    local reads = 0
    C_MajorFactions.GetTotalReputationForRenownLevel = function(id, rank)
        assert(id == 2800); reads = reads + 1; return thresholds[rank]
    end
    local live = Ledger.pvpThresholds(true)
    assert(live[14] == thresholds[14] and reads == 14)
    assert(Ledger.pvpThresholds(true) == live and reads == 14, "validated rank thresholds should be cached")
end
do
    local currencyTest = Ledger.currencyCost(273397, pvpCharacter)
    assert(currencyTest.honor == 5700 and currencyTest.WSG == 10, "epic armor requires the rare base and the rank seal")
    bankCounts[272834] = 1
    currencyTest = Ledger.currencyCost(273397, pvpCharacter)
    assert(currencyTest.honor == 1200 and not currencyTest.WSG)
    bankCounts[275240] = 1
    assert(next(Ledger.currencyCost(273397, pvpCharacter)) == nil)
    bankCounts[272834], bankCounts[275240] = nil, nil
    C_CurrencyInfo = { GetCurrencyInfo = function(id) return { quantity = id == 3469 and 83 or 6200 } end }
    Ledger.refreshCurrencyBalances()
    assert(pvpCharacter.currencyBalances.reals == 83 and pvpCharacter.currencyBalances.honor == 6200)
    assert(Ledger.createList("Currency test")); local currencyList = pvpCharacter.activeList
    assert(Ledger.addItem("waist", 272398)); assert(Ledger.addItem("waist", 273378))
    Ledger.setRank("waist", 2, 1)
    local needs = Ledger.currencyNeeds(pvpCharacter, Ledger.progress(pvpCharacter, Ledger.currentList()))
    assert(needs.reals.minimum == 0 and needs.reals.maximum == 100 and needs.honor.maximum == 6000)
    Ledger.setSkipped("waist", 2, true)
    needs = Ledger.currencyNeeds(pvpCharacter, Ledger.progress(pvpCharacter, Ledger.currentList()))
    assert(needs.reals.minimum == 100 and needs.reals.maximum == 100 and needs.honor.maximum == 0)
    Ledger.deleteList(currencyList); Ledger.selectList(previousSet)
end
do
    GetMacroIcons = function(out) out[1], out[2] = 132147, 236396 end
    GetMacroItemIcons = function(out) out[1], out[2] = 132147, 123456 end
    local all, relevant = Ledger.macroIconCatalog()
    assert(#all == 3 and #relevant == 2, "the gallery must deduplicate live macro icons and identify named candidates")
end
assert(Ledger.createList("PvP healing test")); local pvpHeal = pvpCharacter.activeList
assert(Ledger.toggleListSpec("Restoration"))
assert(Ledger.addItem("off", 19312)); assert(Ledger.addItem("off", 278157)); assert(Ledger.addItem("main", 272857))
assert(Ledger.addItem("off", 19308))
assert(Ledger.addItem("neck", 19098)); assert(Ledger.addItem("hands", 273399)); assert(Ledger.addItem("head", 273374))
assert(Ledger.createList("PvP second test")); local pvpSecond = pvpCharacter.activeList
assert(Ledger.toggleListSpec("Feral"))
assert(Ledger.addItem("off", 278157)); assert(Ledger.addItem("ring1", 19325))
assert(Ledger.addItem("off", 19312))
assert(Ledger.addItem("wrists", 19587))
assert(Ledger.createList("PvP healing alternate")); local pvpAlternate = pvpCharacter.activeList
assert(Ledger.toggleListSpec("Restoration")); assert(Ledger.addItem("off", 278157))
local pvpTargets = Ledger.pvpTargetsForLists(pvpCharacter, Ledger.sortedLists(pvpCharacter))
assert(pvpTargets.reputation.AV.count == 4 and #pvpTargets.reputation.AV.levels[8].items == 3)
do
    local lei = pvpTargets.reputation.AV.levels[8].byItem[Ledger.itemKey({ id = 19312 })]
    assert(#lei.sets == 2 and #lei.slots == 1 and lei.slots[1] == "Off Hand BiS, #2", "distinct ranks must survive shared-item deduplication")
    assert(lei.sets[1].slots[1] == "Off Hand BiS" and lei.sets[2].slots[1] == "Off Hand #2")
end
assert(pvpTargets.reputation.WSG.count == 1 and pvpTargets.honor.levels[0].items[1].entry.id == 273374)
assert(#pvpTargets.honor.levels[14].items == 2 and #pvpTargets.honor.levels[14].byItem[Ledger.itemKey({ id = 278157 })].sets == 3)
assert(pvpTargets.honor.levels[10].items[1].entry.id == 273399)
do
    local marks = { WSG = 20558, AB = 20559, DI = 274895, AV = 20560 }
    local previous = C_Item.GetItemIconByID
    C_Item.GetItemIconByID = function(id) return id + 100000 end
    for _, bg in ipairs(Ledger.battlegrounds) do assert(Ledger.pvpBattlegroundIcon(bg) == marks[bg.key] + 100000) end
    C_Item.GetItemIconByID = previous
end
instanceName, instanceType, instanceMap = "Localized Alterac", "pvp", 30
assert(Ledger.currentBossInstance().battleground.key == "AV")
brokerLauncher.OnClick(nil, "RightButton")
assert(bossTitle.text == "Alterac Valley" and bossSelector.fullLabel == "Alterac Valley" and scope:IsShown())
assert(rewardIcon.texture == "Interface\\Icons\\Ability_DualWield" and rewardIcon.blendMode == "ADD", "PvP header must use the ledger button's exact swords without the black background")
assert(rewardIcon.texCoords[1] == .08 and rewardIcon.texCoords[2] == 1 - .08 and rewardIcon.texCoords[3] == .08 and rewardIcon.texCoords[4] == 1 - .08, "crop the outer square frame from the swords")
assert(bossTitle.parent and not BiSLedgerFrame:IsShown())
assert(bossSelector.parent == BiSLedgerBossFrame and scope.parent == BiSLedgerBossFrame and scope:GetHeight() == bossSelector:GetHeight())
assert(bossSelector.point[1] == "TOPLEFT" and scope.point[1] == "TOPRIGHT")
assert(BiSLedgerBossFrame:GetWidth() == 342 and BiSLedgerBossFrame:GetHeight() == math.max(savedBossHeight, 298) and not swap:IsShown() and bossGrip:IsShown(), "battleground right-click must open the same narrow, resizable panel")
assert(bossScroll.point[3] == -179)
local function assertRewardOptions(...)
    bossSelector:OnClick()
    assert(menu:IsShown() and menu.owner == bossSelector and bossShade:IsShown())
    local index = 0
    for _, option in ipairs(menu.options) do
        if not option.header then
            index = index + 1
            assert(option.label == select(index, ...) and option.count)
        end
    end
    assert(index == select("#", ...))
    Ledger.refreshUI()
    assert(menu:IsShown(), "PvP dropdown must stay open on refresh, including while in a battleground")
    bossSelector:OnClick()
end
assertRewardOptions("Honor ranks", "Alterac Valley")
local bar
for _, object in ipairs(widgets) do if object.track and object.ticks and object.status then bar = object end end
assert(bar and bar:IsShown() and bar.parent == BiSLedgerBossFrame and bar.point[5] == -99 and bar.label.text == "Stormpike Guard")
assert(bar.status.text:find("Honored", 1, true) and bar.startLabel.text == "Neutral" and bar.endLabel.text == "Exalted")
local repRows, top, bottom, exalted, honored = 0
for _, object in ipairs(widgets) do
    if object.imageButton and object.item and object:IsShown() then
        repRows = repRows + 1
        if object.item.entry.id == 19312 then top = object end
        if object.item.entry.id == 19325 then bottom = object end
    end
    if object.ribbon and object:IsShown() and object.label.text == "Exalted" then exalted = object end
    if object.ribbon and object:IsShown() and object.label.text == "Honored" then honored = object end
end
assert(repRows == 4 and top and bottom and top.point[2] == bottom.point[2] and top.point[2] == 14 and math.abs(top.point[3] - bottom.point[3]) >= top:GetHeight(), "same-standing rewards must be indented, stacked vertically")
assert(exalted and honored and exalted.count.text == "3" and honored.count.text == "1" and honored.point[3] > exalted.point[3])
assert(exalted.picture.texture == Ledger.pvpBattlegroundIcon(Ledger.battlegrounds[4]))
assert(exalted.picture.mask == exalted.portraitMask and exalted.portraitMask.texture == "Interface\\CharacterFrame\\TempPortraitAlphaMask" and exalted.portraitMask:GetWidth() == 50)
assert(top.details.text == "Off Hand BiS, #2" and bottom.details.text == "Ring 1 BiS")
assert(math.abs(bar.fill:GetWidth() / bar.track:GetWidth() - 13200 / 42000) < .001)
assert(math.abs((bar.ticks[5].point[4] - bar.ticks[4].point[4]) / (bar.ticks[2].point[4] - bar.ticks[1].point[4]) - 7) < .001, "rep thresholds must remain proportional")
assert(not bar.ticks[6]:IsShown(), "unused rank ticks must be hidden")
do
    local previousHeight = BiSLedgerBossFrame:GetHeight()
    BiSLedgerBossFrame:SetHeight(298); Ledger.refreshUI()
    assert(bossScroll:GetHeight() == 103)
    bossScroll:OnMouseWheel(-100)
    assert(bossScroll:GetVerticalScroll() > 0 and bar:IsShown() and bar.point[5] == -99)
    local finalOffset = bossScroll:GetVerticalScroll()
    bossScroll:OnMouseWheel(1); assert(bossScroll:GetVerticalScroll() < finalOffset)
    BiSLedgerBossFrame:SetHeight(previousHeight); Ledger.refreshUI()
end
selectInstance("Honor ranks")
assert(rewardIcon.texture == "Interface\\Icons\\Ability_DualWield" and rewardIcon.blendMode == "ADD", "changing reward groups must preserve the PvP header icon")
local sharedPvP, rankWeapon, rankBadge, noRank
for _, object in ipairs(widgets) do
    if object.imageButton and object.item and object:IsShown() then
        if object.item.entry.id == 278157 then sharedPvP = object end
        if object.item.entry.id == 272857 then rankWeapon = object end
    end
    if object.ribbon and object:IsShown() then
        if object.label.text:find("Rank 14", 1, true) then rankBadge = object end
        if object.label.text == "No rank required" then noRank = object end
    end
end
assert(sharedPvP and rankWeapon and rankBadge and noRank and #sharedPvP.item.sets == 3)
assert(not sharedPvP.rateBadge:IsShown(), "a reused reward row must not show a boss observation in PvP")
assert(rankBadge.picture.atlas == "UI-Character-Info-Honor-Icon-14" and rankBadge.count.text == "2")
assert(rankBadge.picture.mask == rankBadge.portraitMask and rankBadge.picture:GetWidth() < rankBadge.portraitMask:GetWidth())
assert(rankWeapon.details.text == "Main Hand BiS" and sharedPvP.item.sets[1].slots[1] == "Off Hand #2" and sharedPvP.item.sets[2].slots[1] == "Off Hand BiS")
assert(sharedPvP.details.text == "Off Hand BiS, #2", "shared ranks must be sorted numerically and displayed once")
assert(noRank.point[3] > rankBadge.point[3], "rank-independent gear must be shown before higher tiers")
assert(sharedPvP.specIcons[1]:IsShown() and sharedPvP.specIcons[2]:IsShown() and not sharedPvP.specIcons[3]:IsShown())
assertSpecTooltip(sharedPvP.specIcons[1], "Feral", "PvP second test")
assertSpecTooltip(sharedPvP.specIcons[2], "Restoration", "PvP healing test", "PvP healing alternate")
assert(math.abs(sharedPvP.point[3] - rankWeapon.point[3]) >= sharedPvP:GetHeight())
assert(bar.startLabel.text == "Rank 0" and bar.endLabel.text == "Rank 14" and bar.ticks[15]:IsShown())
assert(math.abs(bar.fill:GetWidth() / bar.track:GetWidth() - 12600 / 24750) < .001)
assert(math.abs((bar.ticks[15].point[4] - bar.ticks[14].point[4]) / (bar.ticks[2].point[4] - bar.ticks[1].point[4]) - 4) < .001, "Rank Point thresholds must remain proportional")
for _, object in ipairs(widgets) do assert(not (object.parent == BiSLedgerBossFrame and object.thumb), "reward scrollbars must be hidden") end
selectInstance("Alterac Valley"); assert(bossScroll:GetVerticalScroll() == 0)
assert(rewardIcon.texture == "Interface\\Icons\\Ability_DualWield" and rewardIcon.blendMode == "ADD")
instanceName, instanceType, instanceMap = "Warsong Gulch", "pvp", 489
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(bossTitle.text == "Warsong Gulch" and bossSelector.fullLabel == "Warsong Gulch")
assertRewardOptions("Honor ranks", "Warsong Gulch")
selectScope("PvP healing test")
assert(bossSelector.fullLabel == "Honor ranks")
assertRewardOptions("Honor ranks")
selectScope("PvP second test")
assertRewardOptions("Honor ranks", "Warsong Gulch")
Ledger.selectList(pvpSecond); Ledger.setSkipped("off", 1, true); Ledger.refreshUI()
assert(bossSelector.fullLabel == "Warsong Gulch")
assertRewardOptions("Warsong Gulch")
Ledger.setSkipped("off", 1, false); Ledger.refreshUI()
assertRewardOptions("Honor ranks", "Warsong Gulch")
selectScope("All gear sets")
instanceName, instanceType, instanceMap = "Eastern Kingdoms", "none", 0
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(bossSelector:IsShown() and swap:IsShown() and bossTitle.text == "Boss Loot" and BiSLedgerBossFrame:GetWidth() == 342 and not bar:IsShown())
assert(rewardIcon.texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" and rewardIcon.blendMode == "BLEND")
assert(rewardIcon.texCoords[1] == 0 and rewardIcon.texCoords[2] == 1 and rewardIcon.texCoords[3] == 0 and rewardIcon.texCoords[4] == 1)
BiSLedgerBossFrame.left, BiSLedgerBossFrame.top = 120 / BiSLedgerBossFrame:GetEffectiveScale(), 680 / BiSLedgerBossFrame:GetEffectiveScale()
swap:OnClick()
assert(bossTitle.text == "PvP Rewards" and BiSLedgerBossFrame:GetWidth() == 342 and swap:IsShown() and bossGrip:IsShown())
assert(BiSLedgerBossFrame.point[1] == "TOPLEFT" and math.abs(BiSLedgerBossFrame.point[4] * BiSLedgerBossFrame:GetEffectiveScale() - 120) < .001 and math.abs(BiSLedgerBossFrame.point[5] * BiSLedgerBossFrame:GetEffectiveScale() - 680) < .001, "switching to PvP must retain the previous top-left corner")
assertRewardOptions("Honor ranks", "Warsong Gulch", "Alterac Valley")
selectInstance("Alterac Valley")
assert(bossScroll.point[3] == -179 and bossSelector:IsShown() and bar:IsShown())
selectInstance("Honor ranks")
assert(bar.startLabel.text == "Rank 0")
do
    assert(Ledger.createList("Honor only test")); local honorOnly = Ledger.character().activeList
    assert(Ledger.addItem("head", 273374)); Ledger.refreshUI()
    selectScope("Honor only test")
    assert(bossSelector.fullLabel == "Honor ranks"); assertRewardOptions("Honor ranks")
    Ledger.selectList(pvpSecond); Ledger.setSkipped("off", 1, true); Ledger.refreshUI()
    selectScope("PvP second test")
    assertRewardOptions("Warsong Gulch", "Alterac Valley")
    Ledger.setSkipped("off", 1, false); Ledger.deleteList(honorOnly); Ledger.refreshUI()
    selectScope("All gear sets")
end
BiSLedgerBossFrame.left, BiSLedgerBossFrame.top = 160 / BiSLedgerBossFrame:GetEffectiveScale(), 650 / BiSLedgerBossFrame:GetEffectiveScale()
swap:OnClick()
assert(bossTitle.text == "Boss Loot" and not bar:IsShown() and BiSLedgerBossFrame.point[1] == "TOPLEFT" and math.abs(BiSLedgerBossFrame.point[4] * BiSLedgerBossFrame:GetEffectiveScale() - 160) < .001 and math.abs(BiSLedgerBossFrame.point[5] * BiSLedgerBossFrame:GetEffectiveScale() - 650) < .001, "flipping back to Boss Loot must retain the previous top-left corner")
brokerLauncher.OnClick(nil, "RightButton")
Ledger.selectList(previousSet)
UIParent:SetHeight(1400)
brokerLauncher.OnClick(nil, "LeftButton")
local mainPvPButton, bisCostTitle
for _, object in ipairs(widgets) do
    if object.texture == "Interface\\Icons\\Ability_DualWield" and object.parent.parent == header then mainPvPButton = object.parent end
    if object.text == "BiS costs" then bisCostTitle = object end
    if object.wowhead and object.remove then assert(object.wowhead.outline.right and object.remove.outline.right) end
end
assert(mainPvPButton and mainPvPButton:IsShown() and bisCostTitle)
mainPvPButton:OnClick()
assert(BiSLedgerFrame:IsShown() and bossTitle.text == "PvP Rewards" and BiSLedgerBossFrame:GetWidth() == 342 and not scope:IsShown() and not swap:IsShown())
assert(not bar:IsShown() and bossSelector.fullLabel == "No PvP rewards" and bossSelector:GetWidth() == 316)
assert(BiSLedgerBossFrame.point[1] == "TOPLEFT" and BiSLedgerBossFrame.point[2] == BiSLedgerFrame and BiSLedgerBossFrame.point[3] == "TOPRIGHT" and BiSLedgerBossFrame.point[4] == 0 and BiSLedgerBossFrame.point[5] == 0)
assert(BiSLedgerBossFrame:GetEffectiveScale() == BiSLedgerFrame:GetEffectiveScale() and not bossGrip:IsShown() and BiSLedgerBossFrame:GetHeight() == BiSLedgerFrame:GetHeight())
Ledger.selectList(pvpHeal); Ledger.refreshUI()
assert(bar:IsShown() and not scope:IsShown() and bossSelector:GetWidth() == 316)
assertRewardOptions("Honor ranks", "Alterac Valley")
Ledger.selectList(pvpSecond); Ledger.refreshUI()
assert(not scope:IsShown()); assertRewardOptions("Honor ranks", "Warsong Gulch", "Alterac Valley")
Ledger.selectList(pvpAlternate); Ledger.refreshUI()
assert(not scope:IsShown() and bossSelector.fullLabel == "Honor ranks"); assertRewardOptions("Honor ranks")
bossTitle.parent:OnDragStart(); assert(BiSLedgerFrame.moving and not BiSLedgerBossFrame.moving)
bossTitle.parent:OnDragStop(); assert(not BiSLedgerFrame.moving and BiSLedgerBossFrame.point[3] == "TOPRIGHT")
instanceName, instanceType, instanceMap = "Localized Alterac", "pvp", 30
Ledger.selectList(previousSet)
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(bossButton.enabled ~= false and (bossButton.alpha or 1) == 1, "the ledger skull must stay available in a battleground")
bossButton:OnClick()
assert(bossTitle.text == "Boss Loot" and bossSelector:IsShown() and not bar:IsShown() and not scope:IsShown())
selectInstance("The Barrow Deeps")
Ledger.refreshInventory()
assert(bossSelector.fullLabel == "The Barrow Deeps" and firstBossHeading.label.text == "Elder Tangleclaw", "a refresh must preserve attached PvE loot in a battleground")
Ledger.selectList(pvpSecond); Ledger.refreshUI()
assert(bossTitle.text == "Boss Loot" and not bossSelector:IsShown(), "attached Boss Loot must follow the selected gear set")
mainPvPButton:OnClick()
assert(bossTitle.text == "Alterac Valley" and bossSelector.fullLabel == "Alterac Valley" and bar:IsShown())
assertRewardOptions("Honor ranks", "Alterac Valley")
bossButton:OnClick(); assert(bossTitle.text == "Boss Loot" and not bar:IsShown())
bossButton:OnClick(); assert(not BiSLedgerBossFrame:IsShown())
instanceName, instanceType, instanceMap = "Eastern Kingdoms", "none", 0
Ledger.selectList(previousSet)
Ledger.deleteList(pvpSecond); Ledger.deleteList(pvpHeal); Ledger.deleteList(pvpAlternate); Ledger.refreshUI()
bossButton:OnClick()
assert(BiSLedgerFrame:IsShown() and bossTitle.text == "Boss Loot" and BiSLedgerBossFrame:GetWidth() == 342 and BiSLedgerBossFrame.point[2] == BiSLedgerFrame)
assert(not swap:IsShown() and not scope:IsShown() and not bar:IsShown())
do
    local honorChip, balance
    for _, object in ipairs(widgets) do if object.amount and object.label and object.label.text == "Honor" then honorChip = object end end
    assert(honorChip)
    balance = 19999
    C_CurrencyInfo.GetCurrencyInfo = function(id) return { quantity = id == 3469 and 83 or balance } end
    GameTooltip = { shown = false, lines = {}, SetOwner = function() end, SetText = function(self, value) self.title = value; self.lines = {} end,
        AddLine = function(self, value) self.lines[#self.lines + 1] = value end, Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end }
    Ledger.refreshCurrencyBalances(); Ledger.refreshUI()
    honorChip:OnEnter(); assert(not honorChip.OnUpdate and not GameTooltip.shown)
    balance = 20000; Ledger.refreshCurrencyBalances(); Ledger.refreshUI()
    assert(honorChip.warning and honorChip.OnUpdate and honorChip.alpha == 1)
    honorChip:OnUpdate(.6); assert(honorChip.alpha < 1)
    honorChip:OnEnter(); assert(GameTooltip.shown and GameTooltip.lines[1]:gsub(",", ""):find("25000", 1, true) and GameTooltip.lines[2]:find("Buy something", 1, true))
    balance = 19999; Ledger.refreshCurrencyBalances(); Ledger.refreshUI()
    assert(not honorChip.warning and not honorChip.OnUpdate and honorChip.alpha == 1 and not GameTooltip.shown)
    GameTooltip = nil
end
brokerLauncher.OnClick(nil, "LeftButton")
print("BiS Ledger smoke passed: ranks, progress, ownership, vertical PvE/PvP rewards, spec tooltips, currencies, macro icons, resizing, scrolling, themes, launcher, search")
