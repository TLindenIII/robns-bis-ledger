local name, Ledger = ...

Ledger.name = name
Ledger.title = "Robn's BiS Ledger"
Ledger.version = 1
Ledger.logo = "Interface\\AddOns\\BiSLedger\\Media\\Logo"
Ledger.slots = {
    { key = "head", label = "Head", api = "HeadSlot", id = 1, types = { INVTYPE_HEAD = true } },
    { key = "neck", label = "Neck", api = "NeckSlot", id = 2, types = { INVTYPE_NECK = true } },
    { key = "shoulders", label = "Shoulders", api = "ShoulderSlot", id = 3, types = { INVTYPE_SHOULDER = true } },
    { key = "back", label = "Back", api = "BackSlot", id = 15, types = { INVTYPE_CLOAK = true } },
    { key = "chest", label = "Chest", api = "ChestSlot", id = 5, types = { INVTYPE_CHEST = true, INVTYPE_ROBE = true } },
    { key = "wrists", label = "Wrists", api = "WristSlot", id = 9, types = { INVTYPE_WRIST = true } },
    { key = "hands", label = "Hands", api = "HandsSlot", id = 10, types = { INVTYPE_HAND = true } },
    { key = "waist", label = "Waist", api = "WaistSlot", id = 6, types = { INVTYPE_WAIST = true } },
    { key = "legs", label = "Legs", api = "LegsSlot", id = 7, types = { INVTYPE_LEGS = true } },
    { key = "feet", label = "Feet", api = "FeetSlot", id = 8, types = { INVTYPE_FEET = true } },
    { key = "ring1", label = "Ring 1", api = "Finger0Slot", id = 11, types = { INVTYPE_FINGER = true } },
    { key = "ring2", label = "Ring 2", api = "Finger1Slot", id = 12, types = { INVTYPE_FINGER = true } },
    { key = "trinket1", label = "Trinket 1", api = "Trinket0Slot", id = 13, types = { INVTYPE_TRINKET = true } },
    { key = "trinket2", label = "Trinket 2", api = "Trinket1Slot", id = 14, types = { INVTYPE_TRINKET = true } },
    { key = "main", label = "Main Hand", api = "MainHandSlot", id = 16,
        types = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_2HWEAPON = true } },
    { key = "off", label = "Off Hand", api = "SecondaryHandSlot", id = 17,
        types = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_HOLDABLE = true, INVTYPE_SHIELD = true } },
    { key = "ranged", label = "Ranged / Relic", api = "RangedSlot", id = 18,
        types = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true } },
}
Ledger.bySlot = {}
for _, slot in ipairs(Ledger.slots) do Ledger.bySlot[slot.key] = slot end

local function spec(name, texture)
    return { name = name, icon = "Interface\\Icons\\" .. texture }
end

local classSpecs = {
    DRUID = { spec("Balance", "Spell_Nature_StarFall"), spec("Feral", "Ability_Racial_BearForm"), spec("Restoration", "Spell_Nature_HealingTouch") },
    HUNTER = { spec("Beast Mastery", "Ability_Hunter_BeastTaming"), spec("Marksmanship", "Ability_Marksmanship"), spec("Survival", "Ability_Hunter_SwiftStrike") },
    MAGE = { spec("Arcane", "Spell_Holy_MagicalSentry"), spec("Fire", "Spell_Fire_FireBolt02"), spec("Frost", "Spell_Frost_FrostBolt02") },
    PALADIN = { spec("Holy", "Spell_Holy_HolyBolt"), spec("Protection", "Spell_Holy_DevotionAura"), spec("Retribution", "Spell_Holy_AuraOfLight") },
    PRIEST = { spec("Discipline", "Spell_Holy_WordFortitude"), spec("Holy", "Spell_Holy_HolyBolt"), spec("Shadow", "Spell_Shadow_ShadowWordPain") },
    ROGUE = { spec("Assassination", "Ability_Rogue_Eviscerate"), spec("Combat", "Ability_BackStab"), spec("Subtlety", "Ability_Stealth") },
    SHAMAN = { spec("Elemental", "Spell_Nature_Lightning"), spec("Enhancement", "Spell_Nature_LightningShield"), spec("Restoration", "Spell_Nature_MagicImmunity") },
    WARLOCK = { spec("Affliction", "Spell_Shadow_DeathCoil"), spec("Demonology", "Spell_Shadow_Metamorphosis"), spec("Destruction", "Spell_Shadow_RainOfFire") },
    WARRIOR = { spec("Arms", "Ability_Warrior_SavageBlow"), spec("Fury", "Ability_Warrior_InnerRage"), spec("Protection", "INV_Shield_06") },
}

function Ledger.specOptions(character)
    return classSpecs[character and character.classFile] or {}
end

function Ledger.listSpec(character, list)
    if not list then return end
    local name = list.spec
    -- Earlier versions stored a specialization alongside the other gear-set labels.
    -- An explicit false is a cleared selection and takes precedence over old data.
    if name == nil and type(list.tags) == "table" then name = list.tags.spec end
    for index, option in ipairs(Ledger.specOptions(character)) do
        if option.name == name then return option, index end
    end
end

function Ledger.toggleListSpec(name)
    local character, list = Ledger.character(), Ledger.currentList()
    if not list then return end
    for _, option in ipairs(Ledger.specOptions(character)) do
        if option.name == name then
            local current = Ledger.listSpec(character, list)
            if current == option then list.spec = false else list.spec = name end
            return true
        end
    end
end

function Ledger.readable(value)
    return not (issecretvalue and issecretvalue(value))
end

function Ledger.read(callback, ...)
    if type(callback) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(callback, ...)
    if not ok or not Ledger.readable(a) then return nil end
    return a, Ledger.readable(b) and b or nil, Ledger.readable(c) and c or nil,
        Ledger.readable(d) and d or nil, Ledger.readable(e) and e or nil
end

function Ledger.trim(value)
    return type(value) == "string" and value:match("^%s*(.-)%s*$") or ""
end

function Ledger.time()
    return Ledger.read(GetServerTime) or Ledger.read(time) or 0
end

local function newList(label)
    return { label = label, slots = {} }
end

function Ledger.initialize()
    if type(BiSLedgerDB) ~= "table" then BiSLedgerDB = {} end
    if type(BiSLedgerDB.characters) ~= "table" then BiSLedgerDB.characters = {} end
    if type(BiSLedgerDB.settings) ~= "table" then BiSLedgerDB.settings = {} end
    BiSLedgerDB.version = Ledger.version
    Ledger.db = BiSLedgerDB
end

function Ledger.login()
    if not Ledger.db then Ledger.initialize() end
    local guid = Ledger.read(UnitGUID, "player")
    local player = Ledger.read(UnitName, "player")
    if type(guid) ~= "string" or type(player) ~= "string" then return end
    local character = Ledger.db.characters[guid]
    if type(character) ~= "table" then
        character = { lists = { [1] = newList("Pre-BiS") }, nextList = 2, activeList = 1 }
        Ledger.db.characters[guid] = character
    end
    character.name = player
    character.realm = Ledger.read(GetRealmName) or character.realm or ""
    character.class, character.classFile = Ledger.read(UnitClass, "player")
    character.faction = Ledger.read(UnitFactionGroup, "player") or character.faction
    character.level = Ledger.read(UnitLevel, "player") or character.level
    character.lastSeen = Ledger.time()
    character.lists = character.lists or { [1] = newList("Pre-BiS") }
    character.nextList = character.nextList or 2
    if not character.lists[character.activeList] then
        character.activeList = next(character.lists)
        if not character.activeList then
            character.activeList = character.nextList
            character.lists[character.nextList] = newList("Pre-BiS")
            character.nextList = character.nextList + 1
        end
    end
    Ledger.playerGUID = guid
    Ledger.selectedGUID = guid
    return character
end

function Ledger.character()
    return Ledger.db and Ledger.db.characters[Ledger.selectedGUID]
end

function Ledger.currentList()
    local character = Ledger.character()
    return character and character.lists[character.activeList]
end

function Ledger.selectCharacter(guid)
    if Ledger.db and Ledger.db.characters[guid] then Ledger.selectedGUID = guid end
end

function Ledger.selectList(id)
    local character = Ledger.character()
    if character and character.lists[id] then character.activeList = id end
end

function Ledger.sortedCharacters()
    local characters = {}
    for guid, character in pairs(Ledger.db.characters) do
        characters[#characters + 1] = { guid = guid, character = character }
    end
    table.sort(characters, function(a, b)
        if a.guid == Ledger.playerGUID then return b.guid ~= Ledger.playerGUID end
        if b.guid == Ledger.playerGUID then return false end
        return (a.character.name or "") .. (a.character.realm or "") < (b.character.name or "") .. (b.character.realm or "")
    end)
    return characters
end

function Ledger.sortedLists(character)
    local lists = {}
    character = character or Ledger.character()
    if not character then return lists end
    for id, list in pairs(character.lists) do lists[#lists + 1] = { id = id, label = list.label, list = list } end
    table.sort(lists, function(a, b) return a.id < b.id end)
    return lists
end

function Ledger.createList(label)
    local character = Ledger.character()
    label = Ledger.trim(label)
    if not character or label == "" then return nil, "Enter a list name." end
    for _, list in pairs(character.lists) do
        if list.label:lower() == label:lower() then return nil, "That list name is already in use." end
    end
    local id = character.nextList
    while character.lists[id] do id = id + 1 end
    character.nextList = id + 1
    character.lists[id] = newList(label)
    character.activeList = id
    return true
end

function Ledger.renameList(label)
    local character, list = Ledger.character(), Ledger.currentList()
    label = Ledger.trim(label)
    if label == "" or not list then return nil, "Enter a list name." end
    for _, other in pairs(character.lists) do
        if other ~= list and other.label:lower() == label:lower() then return nil, "That list name is already in use." end
    end
    list.label = label
    return true
end

function Ledger.deleteList(id)
    local character = Ledger.character()
    if not character or not character.lists[id] then return end
    character.lists[id] = nil
    if character.activeList == id then
        local remaining = Ledger.sortedLists()
        if remaining[1] then Ledger.selectList(remaining[1].id)
        else Ledger.createList("Pre-BiS") end
    end
    return true
end

-- Existing lists used the array index as the rank. Upgrade them without
-- changing their ordering, then keep explicit ranks consecutive.
function Ledger.normalizeRanks(entries)
    local previous, rank = nil, 0
    for index, entry in ipairs(entries) do
        local original = tonumber(entry.rank) or index
        if original ~= previous then rank = rank + 1; previous = original end
        entry.rank = rank
    end
    return rank
end

function Ledger.entries(slot)
    local list = Ledger.currentList()
    if not list then return {} end
    list.slots[slot] = list.slots[slot] or {}
    local entries = list.slots[slot]
    Ledger.normalizeRanks(entries)
    return entries
end

-- Compare the item ID and, when explicitly specified, suffix and bonus IDs.
-- Enchants, gems, character level and instance IDs are deliberately ignored.
function Ledger.parseItem(value)
    if not Ledger.readable(value) then return nil end
    if type(value) == "number" then
        if value > 0 and value == math.floor(value) then return { id = value } end
        return nil
    end
    if type(value) ~= "string" then return nil end
    value = Ledger.trim(value)
    if value:match("^%d+$") then return Ledger.parseItem(tonumber(value)) end
    local payload = value:match("|Hitem:([^|]+)|h") or value:match("^item:([%d:%-]+)$")
    if payload then
        local fields = {}
        for field in (payload .. ":"):gmatch("(.-):") do fields[#fields + 1] = field end
        local entry = Ledger.parseItem(tonumber(fields[1]))
        if not entry then return nil end
        entry.link = value
        local suffix = tonumber(fields[7])
        if suffix and suffix ~= 0 then entry.suffix = suffix end
        local count = math.min(tonumber(fields[13]) or 0, 64)
        if count > 0 then
            entry.bonuses = {}
            for i = 1, count do
                local bonus = tonumber(fields[13 + i])
                if bonus and bonus > 0 then entry.bonuses[#entry.bonuses + 1] = bonus end
            end
            table.sort(entry.bonuses)
            if #entry.bonuses == 0 then entry.bonuses = nil end
        end
        return entry
    end
    local id = value:match("wowhead%.com/[^%s]*item=(%d+)") or value:match("^item=(%d+)")
    if id then
        local entry = Ledger.parseItem(tonumber(id))
        local bonuses = value:match("[?&]bonus=([%d:]+)")
        if entry and bonuses then
            entry.bonuses = {}
            for bonus in bonuses:gmatch("%d+") do entry.bonuses[#entry.bonuses + 1] = tonumber(bonus) end
            table.sort(entry.bonuses)
        end
        return entry
    end
    local resolved = Ledger.read(C_Item and C_Item.GetItemInfoInstant, value)
    if resolved then return Ledger.parseItem(resolved) end
end

function Ledger.itemKey(entry)
    local bonuses = entry.bonuses and table.concat(entry.bonuses, ",") or ""
    return tostring(entry.id) .. ":" .. tostring(entry.suffix or 0) .. ":" .. bonuses
end

function Ledger.matches(entry, record)
    if entry.id ~= record.id then return false end
    if entry.suffix and entry.suffix ~= record.suffix then return false end
    if entry.bonuses then
        for _, required in ipairs(entry.bonuses) do
            local present = false
            for _, bonus in ipairs(record.bonuses or {}) do if bonus == required then present = true; break end end
            if not present then return false end
        end
    end
    return true
end

function Ledger.itemQuery(entry)
    if entry.link then return entry.link end
    if not entry.suffix and not entry.bonuses then return entry.id end
    local fields = { entry.id, 0, 0, 0, 0, 0, entry.suffix or 0, 0, 0, 0, 0, 0, #(entry.bonuses or {}) }
    for _, bonus in ipairs(entry.bonuses or {}) do fields[#fields + 1] = bonus end
    return "item:" .. table.concat(fields, ":")
end

function Ledger.itemSource(entry, character)
    local catalogItem = Ledger.catalog and Ledger.catalog[entry.id]
    character = character or Ledger.character()
    local faction = character and character.faction
    local variants = catalogItem and catalogItem[9]
    if variants and faction and variants[faction] then return variants[faction] end
    return catalogItem and catalogItem[8] or Ledger.trim(entry.source) ~= "" and entry.source or nil
end

local requested = {}
function Ledger.itemInfo(entry, character)
    local query = Ledger.itemQuery(entry)
    local _, _, _, equipType, icon = Ledger.read(C_Item and C_Item.GetItemInfoInstant, query)
    local itemName, link, quality = Ledger.read(C_Item and C_Item.GetItemInfo, query)
    local catalogItem = Ledger.catalog and Ledger.catalog[entry.id]
    if not itemName and not requested[entry.id] then
        requested[entry.id] = true
        Ledger.read(C_Item and C_Item.RequestLoadItemDataByID, entry.id)
    end
    icon = icon or Ledger.read(C_Item and C_Item.GetItemIconByID, entry.id)
    if icon == 0 then icon = nil end
    local linkedName = entry.link and entry.link:match("|h%[(.-)%]|h")
    local tooltipLink = entry.link and entry.link:find("|Hitem:", 1, true) and entry.link or link or Ledger.itemQuery(entry)
    return {
        name = linkedName or itemName or entry.name or catalogItem and catalogItem[1] or ("Item " .. entry.id),
        link = tooltipLink,
        equipType = equipType or entry.equipType or catalogItem and catalogItem[2],
        icon = icon or catalogItem and catalogItem[6] ~= 0 and catalogItem[6] or "Interface\\Icons\\INV_Misc_QuestionMark",
        quality = quality or catalogItem and catalogItem[3],
        source = Ledger.itemSource(entry, character),
    }
end

function Ledger.addItem(slot, value, metadata)
    local definition = Ledger.bySlot[slot]
    local entry = Ledger.parseItem(value)
    if not definition or not entry then return nil, "Enter an item ID, item link, or Wowhead item URL." end
    if Ledger.read(C_Item and C_Item.DoesItemExistByID, entry.id) == false then
        return nil, "That item ID is unavailable in this client."
    end
    if metadata then
        entry.name, entry.source, entry.guideRank = metadata.name, metadata.source, metadata.guideRank
        entry.equipType, entry.recommended = metadata.equipType, metadata.recommended
    end
    local info = Ledger.itemInfo(entry)
    if info.equipType and not definition.types[info.equipType] then return nil, "That item does not fit " .. definition.label .. "." end
    entry.equipType = info.equipType or entry.equipType
    local entries = Ledger.entries(slot)
    for _, existing in ipairs(entries) do
        if Ledger.itemKey(existing) == Ledger.itemKey(entry) then return nil, "That item is already ranked in this slot." end
    end
    entry.rank = (entries[#entries] and entries[#entries].rank or 0) + 1
    entries[#entries + 1] = entry
    return true
end

-- Select a gap between rank groups from a fractional row position.
function Ledger.rankBoundary(entries, position)
    local count = #entries
    if position <= 0 then return 1 end
    if position >= count then return count + 1 end
    local first, last = math.floor(position) + 1, math.floor(position) + 1
    local rank = entries[first].rank
    while first > 1 and entries[first - 1].rank == rank do first = first - 1 end
    while last < count and entries[last + 1].rank == rank do last = last + 1 end
    return position < (first - 1 + last) / 2 and first or last + 1
end

function Ledger.reorderItem(slot, index, boundary)
    local entries = Ledger.entries(slot)
    local entry = entries[index]
    if not entry or not boundary or boundary < 1 or boundary > #entries + 1 then return end
    -- Never insert into another tied group. The moved item gets its own rank.
    local before, after = entries[boundary - 1], entries[boundary]
    if before and after and before.rank == after.rank then return end
    local tied = (entries[index - 1] and entries[index - 1].rank == entry.rank)
        or (entries[index + 1] and entries[index + 1].rank == entry.rank)
    if not tied and (boundary == index or boundary == index + 1) then return end
    table.remove(entries, index)
    if boundary > index then boundary = boundary - 1 end
    entry.rank = 0
    table.insert(entries, boundary, entry)
    Ledger.normalizeRanks(entries)
    return true
end

function Ledger.setRank(slot, index, rank)
    local entries = Ledger.entries(slot)
    local entry = entries[index]
    local count = entries[#entries] and entries[#entries].rank or 0
    rank = tonumber(rank)
    if not entry or not rank or rank < 1 or rank > count + 1 or rank ~= math.floor(rank) or entry.rank == rank then return end
    table.remove(entries, index)
    entry.rank = rank
    local position = #entries + 1
    for i, candidate in ipairs(entries) do
        if candidate.rank > rank then position = i; break end
    end
    table.insert(entries, position, entry)
    Ledger.normalizeRanks(entries)
end

function Ledger.removeItem(slot, index)
    local entries = Ledger.entries(slot)
    if entries[index] then table.remove(entries, index); Ledger.normalizeRanks(entries) end
end

function Ledger.setSkipped(slot, index, skipped)
    local entry = Ledger.entries(slot)[index]
    if entry then entry.skip = not not skipped end
end

function Ledger.slotIcon(slot)
    local definition = Ledger.bySlot[slot]
    local _, texture = Ledger.read(GetInventorySlotInfo, definition.api)
    return texture or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Empty"
end
