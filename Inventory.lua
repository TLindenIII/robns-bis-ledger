local _, Ledger = ...

local bankOpen = false
local refreshPending = false
local itemRefreshPending = false

local function addRecord(records, id, link, place, equipSlot, count)
    local entry = Ledger.parseItem(link) or Ledger.parseItem(id)
    if not entry then return end
    entry.place, entry.equipSlot = place, equipSlot
    entry.count = type(count) == "number" and math.max(1, count) or 1
    records[#records + 1] = entry
end

local function scanContainer(bag, records, place)
    if not C_Container then return false end
    local slots = Ledger.read(C_Container.GetContainerNumSlots, bag)
    if type(slots) ~= "number" or slots < 0 then return false end
    for slot = 1, slots do
        local info = Ledger.read(C_Container.GetContainerItemInfo, bag, slot)
        local id, link, count
        if type(info) == "table" then
            if Ledger.readable(info.itemID) then id = info.itemID end
            if Ledger.readable(info.hyperlink) then link = info.hyperlink end
            if Ledger.readable(info.stackCount) then count = info.stackCount end
        end
        id = id or Ledger.read(C_Container.GetContainerItemID, bag, slot)
        link = link or Ledger.read(C_Container.GetContainerItemLink, bag, slot)
        addRecord(records, id, link, place, nil, count)
    end
    return true, slots
end

local function scanBank(snapshot)
    if not bankOpen or not C_Container then return end
    local bankType = Enum and Enum.BankType and Enum.BankType.Character or 0
    local ids, required, seen = {}, {}, {}
    local function include(id, purchased)
        if type(id) ~= "number" then return end
        if not seen[id] then ids[#ids + 1] = id; seen[id] = true end
        if purchased then required[id] = true end
    end
    local purchasedIDs = Ledger.read(C_Bank and C_Bank.FetchPurchasedBankTabIDs, bankType)
    if type(purchasedIDs) == "table" then
        for _, id in ipairs(purchasedIDs) do include(id, true) end
    end
    local purchasedData = Ledger.read(C_Bank and C_Bank.FetchPurchasedBankTabData, bankType)
    if type(purchasedData) == "table" then
        for _, tab in ipairs(purchasedData) do if type(tab) == "table" then include(tab.ID, true) end end
    end
    local bankIndex = Enum and Enum.BagIndex
    if C_Bank and bankIndex and bankIndex.CharacterBankTab_1 then
        -- Forever exposes up to nine individual character-bank containers.
        -- Probe them even while the purchased-tab list is still being populated.
        for i = 1, 9 do include(bankIndex["CharacterBankTab_" .. i]) end
    elseif #ids == 0 and bankIndex and bankIndex.Bank then
        -- The classic bank container is still available on some Forever builds.
        include(bankIndex.Bank, true)
        for i = 1, 12 do
            include(bankIndex["BankBag_" .. i])
        end
    end
    local records, scanned = {}, 0
    for _, id in ipairs(ids) do
        local complete, slots = scanContainer(id, records, "bank")
        if required[id] and (not complete or slots == 0) then return end
        if complete then scanned = scanned + slots end
    end
    -- A temporarily unavailable bank must not wipe the last successful snapshot.
    if scanned > 0 then
        snapshot.bank, snapshot.bankAt, snapshot.bankSource = records, Ledger.time(), "native"
        return true
    end
end

-- Baganator's remote bank window is backed by Syndicator's character cache.
-- Copy the bank's physical slots, preserving item-link variants and stack counts.
function Ledger.refreshCachedBank(character)
    local api = Syndicator and Syndicator.API
    if not character or not api or not api.GetCharacter then return end
    if api.IsBagEventPending and Ledger.read(api.IsBagEventPending) then return end
    local current = Ledger.db and Ledger.db.characters[Ledger.playerGUID] == character
    if current and bankOpen and character.inventory and character.inventory.bankSource == "native" then return end
    local key = current and Ledger.read(api.GetCurrentCharacter) or character.syndicatorKey
    if not key and not current and api.GetAllCharacters then
        for _, candidate in ipairs(Ledger.read(api.GetAllCharacters) or {}) do
            local info = Ledger.read(api.GetCharacter, candidate)
            local details = info and info.details
            local name = character.name or ""
            local prefix = candidate:sub(1, #name + 1)
            local nameMatches = details and (details.character == name or prefix == name .. "-" or prefix == name .. " ")
            local realmMatches = details and (not character.realm or character.realm == "" or details.realm == character.realm)
            if nameMatches and realmMatches then
                if key then return end
                key = candidate
            end
        end
    end
    if not key then return end
    local data = Ledger.read(api.GetCharacter, key)
    if type(data) ~= "table" then return end
    character.syndicatorKey = key
    local records, known = {}, false
    local function scanSlots(slots)
        if type(slots) ~= "table" then return end
        known = true
        for _, item in pairs(slots) do
            if type(item) == "table" then
                addRecord(records, item.itemID, item.itemLink, "bank", nil, item.itemCount)
            end
        end
    end
    if type(data.bankTabs) == "table" and next(data.bankTabs) then
        for _, tab in pairs(data.bankTabs) do if type(tab) == "table" then scanSlots(tab.slots) end end
    elseif type(data.bank) == "table" then
        for _, bag in pairs(data.bank) do scanSlots(bag) end
    end
    if known then
        local snapshot = character.inventory or {}
        snapshot.bank, snapshot.bankSource, snapshot.bankCounts = records, "Baganator", {}
        snapshot.bankAt = snapshot.bankAt or Ledger.time()
        character.inventory = snapshot
        return true
    end
end

local function scanBankCounts(character, snapshot)
    snapshot.bankCounts = {}
    if not C_Item or not C_Item.GetItemCount then return end
    local ids, scanned = {}, {}
    for _, list in pairs(character.lists) do
        for _, entries in pairs(list.slots) do
            for _, entry in ipairs(entries) do ids[entry.id] = true end
        end
    end
    for _, record in ipairs(snapshot.bank or {}) do
        scanned[record.id] = (scanned[record.id] or 0) + record.count
    end
    -- The native count can identify ranked items missing from a partial bank
    -- snapshot, including the remote cache used by Baganator.
    for id in pairs(ids) do
        local withoutBank = Ledger.read(C_Item.GetItemCount, id, false, false, false, false)
        local withBank = Ledger.read(C_Item.GetItemCount, id, true, false, false, false)
        if type(withoutBank) == "number" and type(withBank) == "number" then
            local difference = math.max(0, withBank - withoutBank)
            if difference > (scanned[id] or 0) then
                addRecord(snapshot.bankCounts, id, nil, "bank count", nil, difference - (scanned[id] or 0))
            end
        end
    end
end

function Ledger.refreshInventory()
    local character = Ledger.db and Ledger.db.characters[Ledger.playerGUID]
    if not character then return end
    local snapshot = character.inventory or {}
    local records = {}
    for _, slot in ipairs(Ledger.slots) do
        local id = Ledger.read(GetInventoryItemID, "player", slot.id)
        local link = Ledger.read(GetInventoryItemLink, "player", slot.id)
        addRecord(records, id, link, "equipped", slot.id)
    end
    local bagSlots = NUM_BAG_SLOTS or 4
    local carriedComplete = true
    for bag = 0, bagSlots do
        local accessible, slots = scanContainer(bag, records, "bags")
        if not accessible or (bag == 0 and slots == 0) then carriedComplete = false end
    end
    local reagentBag = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
    if reagentBag and reagentBag > bagSlots and (NUM_TOTAL_EQUIPPED_BAG_SLOTS or bagSlots) >= reagentBag then
        scanContainer(reagentBag, records, "bags")
    end
    if carriedComplete or not snapshot.carried then snapshot.carried, snapshot.at = records, Ledger.time() end
    character.inventory = snapshot
    if not scanBank(snapshot) then Ledger.refreshCachedBank(character) end
    scanBankCounts(character, snapshot)
    character.inventory = snapshot
    character.lastSeen = snapshot.at
    character.level = Ledger.read(UnitLevel, "player") or character.level
    if Ledger.refreshCurrencyBalances then Ledger.refreshCurrencyBalances() end
    if Ledger.refreshUI then Ledger.refreshUI() end
end

function Ledger.records(character)
    local snapshot = character and character.inventory or {}
    local records = {}
    for _, collection in ipairs({ snapshot.carried or {}, snapshot.bank or {}, snapshot.bankCounts or {} }) do
        for _, record in ipairs(collection) do records[#records + 1] = record end
    end
    return records
end

function Ledger.ownership(entry, records)
    local owned = { count = 0, equipped = 0, bags = 0, bank = 0, bankCount = 0 }
    for _, record in ipairs(records) do
        if Ledger.matches(entry, record) then
            local count = record.count or 1
            owned.count = owned.count + count
            if record.place == "equipped" then owned.equipped = owned.equipped + count
            elseif record.place == "bags" then owned.bags = owned.bags + count
            elseif record.place == "bank count" then owned.bankCount = owned.bankCount + count
            else owned.bank = owned.bank + count end
        end
    end
    return owned
end

local function bestRank(entries, records)
    for index, entry in ipairs(entries) do
        if Ledger.ownership(entry, records).count > 0 then return index end
    end
end

local function targetIndex(entries, assigned)
    for index, entry in ipairs(entries) do
        if not entry.skip or index == assigned then
            if assigned and entries[assigned].rank == entry.rank then return assigned end
            return index
        end
    end
end

local function rankOf(entries, index)
    return index and entries[index] and entries[index].rank
end

local function pursuedRanks(entries, assigned)
    local pursued, total, reached = {}, 0, 0
    local best = rankOf(entries, assigned)
    for index, entry in ipairs(entries) do
        local rank = entry.rank
        if (not entry.skip or index == assigned) and not pursued[rank] then
            pursued[rank] = true
            total = total + 1
            if best and rank >= best then reached = reached + 1 end
        end
    end
    return pursued, total > 0 and reached / total or 0
end

-- A physical item can only cover one of two ring, trinket or weapon slots.
-- Pick the assignment that covers the most slots and personal targets first.
local function pairChoices(entries, records)
    local choices = { {} }
    local progressByRank = {}
    for recordIndex, record in ipairs(records) do
        for index, entry in ipairs(entries) do
            if Ledger.matches(entry, record) then
                if progressByRank[entry.rank] == nil then
                    local _, fraction = pursuedRanks(entries, index)
                    progressByRank[entry.rank] = fraction
                end
                choices[#choices + 1] = { index = index, record = recordIndex, progress = progressByRank[entry.rank] }
                break
            end
        end
    end
    return choices
end

local function pairScore(a, b, left, right, records, slotA, slotB)
    local filled = (a.index and 1 or 0) + (b.index and 1 or 0)
    local goals = (a.index and rankOf(left, a.index) == rankOf(left, targetIndex(left, a.index)) and 1 or 0)
        + (b.index and rankOf(right, b.index) == rankOf(right, targetIndex(right, b.index)) and 1 or 0)
    local quality = (a.progress or 0) + (b.progress or 0)
    local equipped = (a.record and records[a.record].equipSlot == slotA and 1 or 0)
        + (b.record and records[b.record].equipSlot == slotB and 1 or 0)
    return filled * 1000 + goals * 100 + quality * 10 + equipped
end

local function pairRanks(left, right, records, slotA, slotB)
    local bestA, bestB, score = {}, {}, -1
    local leftChoices, rightChoices = pairChoices(left, records), pairChoices(right, records)
    for _, a in ipairs(leftChoices) do
        for _, b in ipairs(rightChoices) do
            if not a.record or not b.record or a.record ~= b.record or (records[a.record].count or 1) >= 2 then
                local value = pairScore(a, b, left, right, records, slotA, slotB)
                if value > score then bestA, bestB, score = a, b, value end
            end
        end
    end
    return bestA.index, bestB.index
end

function Ledger.progress(character, list)
    local records, slots = Ledger.records(character), {}
    local summary = { reached = 0, targets = 0, tracked = 0, owned = 0, eligible = #Ledger.slots, progress = 0, earned = 0 }
    local entries = list.slots
    local ranks = {}
    for _, definition in ipairs(Ledger.slots) do
        local items = entries[definition.key] or {}
        Ledger.normalizeRanks(items)
        ranks[definition.key] = bestRank(items, records)
    end
    ranks.ring1, ranks.ring2 = pairRanks(entries.ring1 or {}, entries.ring2 or {}, records, 11, 12)
    ranks.trinket1, ranks.trinket2 = pairRanks(entries.trinket1 or {}, entries.trinket2 or {}, records, 13, 14)
    local main = entries.main or {}
    local target = main[targetIndex(main, ranks.main) or 0]
    local twoHanded
    if target then
        twoHanded = Ledger.itemInfo(target).equipType == "INVTYPE_2HWEAPON"
    else
        for _, record in ipairs(records) do
            if record.equipSlot == 16 then twoHanded = Ledger.itemInfo(record).equipType == "INVTYPE_2HWEAPON"; break end
        end
    end
    if not twoHanded then ranks.main, ranks.off = pairRanks(main, entries.off or {}, records, 16, 17) end
    for _, definition in ipairs(Ledger.slots) do
        local key = definition.key
        local items = entries[key] or {}
        local best = ranks[key]
        local target = targetIndex(items, best)
        local bestRankValue, targetRankValue = rankOf(items, best), rankOf(items, target)
        local rankCount = rankOf(items, #items) or 0
        local inactive = key == "off" and twoHanded or false
        local state = { entries = items, best = best, target = target, inactive = inactive, rankCount = rankCount,
            bestRank = bestRankValue, targetRank = targetRankValue, targetOptions = 0,
            complete = not inactive and bestRankValue ~= nil and bestRankValue == targetRankValue, allSkipped = #items > 0 and not target,
            segments = {}, ownership = {} }
        local pursued, fraction = pursuedRanks(items, best)
        for index, entry in ipairs(items) do
            state.ownership[index] = Ledger.ownership(entry, records)
            if (not entry.skip or index == best) and entry.rank == targetRankValue then state.targetOptions = state.targetOptions + 1 end
        end
        for rank = 1, rankCount do
            state.segments[rank] = inactive and "inactive" or bestRankValue and rank >= bestRankValue and "reached" or not pursued[rank] and "skip" or "open"
        end
        state.progress = not inactive and fraction or 0
        slots[key] = state
        if inactive then summary.eligible = summary.eligible - 1
        else
            if #items > 0 then summary.tracked = summary.tracked + 1 end
            if target then
                summary.targets = summary.targets + 1
                summary.earned = summary.earned + state.progress
            end
            if best then summary.owned = summary.owned + 1 end
            if state.complete then summary.reached = summary.reached + 1 end
        end
    end
    if summary.targets > 0 then summary.progress = summary.earned / summary.targets end
    return slots, summary
end

function Ledger.inventoryStatus(character)
    local inventory = character and character.inventory
    if not inventory or not inventory.at then
        return inventory and inventory.bankSource == "Baganator" and "Baganator bank cache | equipment and bags not scanned" or "Inventory not scanned yet"
    end
    if character ~= Ledger.db.characters[Ledger.playerGUID] then
        return "Last seen " .. date("%b %d %H:%M", inventory.at) .. (inventory.bankSource == "Baganator" and " | Baganator bank cache" or inventory.bankAt and " | bank cached" or " | bank not visited")
    end
    if bankOpen and inventory.bankSource == "native" then return "Equipment, bags and bank live" end
    if inventory.bankSource == "Baganator" then return "Equipment and bags live | Baganator bank cache" end
    if inventory.bankAt then return "Equipment and bags live | bank cached " .. date("%b %d", inventory.bankAt) end
    return "Equipment and bags live | visit bank for a full scan"
end

local function scheduleRefresh()
    if refreshPending then return end
    refreshPending = true
    local function perform()
        refreshPending = false
        Ledger.refreshInventory()
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.1, perform) else perform() end
end

local function scheduleItemRefresh()
    if itemRefreshPending then return end
    itemRefreshPending = true
    local function perform()
        itemRefreshPending = false
        if Ledger.refreshUI then Ledger.refreshUI() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.1, perform) else perform() end
end

local syndicatorRegistered
local function registerSyndicator()
    local registry = Syndicator and Syndicator.CallbackRegistry
    if syndicatorRegistered or not registry or not registry.RegisterCallback then return end
    syndicatorRegistered = true
    registry:RegisterCallback("Ready", function() scheduleRefresh() end, Ledger)
    registry:RegisterCallback("BagCacheUpdate", function(_, characterKey)
        local selected = Ledger.character()
        if selected and selected.syndicatorKey == characterKey and Ledger.selectedGUID ~= Ledger.playerGUID then
            Ledger.refreshCachedBank(selected)
            if Ledger.refreshUI then Ledger.refreshUI() end
        end
        scheduleRefresh()
    end, Ledger)
end

local frame = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE", "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE", "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED",
    "BANK_TABS_CHANGED", "BANK_TAB_SETTINGS_UPDATED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "ITEM_COUNT_CHANGED",
    "ITEM_DATA_LOAD_RESULT", "GET_ITEM_INFO_RECEIVED", "UNIT_PORTRAIT_UPDATE", "PLAYER_TARGET_CHANGED",
    "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "HONOR_XP_UPDATE", "CURRENCY_DISPLAY_UPDATE" }) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == Ledger.name then Ledger.initialize() end
        if arg == Ledger.name or arg == "Syndicator" then registerSyndicator() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" and not Ledger.playerGUID then
        Ledger.login()
        registerSyndicator()
        if Ledger.refreshPvPProgress then Ledger.refreshPvPProgress() end
        scheduleRefresh()
    elseif event == "PLAYER_ENTERING_WORLD" then
        if Ledger.refreshPvPProgress then Ledger.refreshPvPProgress() end
        scheduleRefresh()
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
        scheduleRefresh()
    elseif event == "BANKFRAME_CLOSED" then
        local character = Ledger.db and Ledger.db.characters[Ledger.playerGUID]
        if character and character.inventory then scanBank(character.inventory) end
        bankOpen = false
        scheduleRefresh()
    elseif event == "BAG_UPDATE" then
        if bankOpen then scheduleRefresh() end
    elseif event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED" or event == "PLAYER_TARGET_CHANGED" then
        scheduleItemRefresh()
    elseif event == "UNIT_PORTRAIT_UPDATE" then
        if arg == "player" then scheduleItemRefresh() end
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        if Ledger.refreshCurrencyBalances then Ledger.refreshCurrencyBalances() end
        scheduleItemRefresh()
    elseif event == "UPDATE_FACTION" or event == "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" or event == "HONOR_XP_UPDATE" then
        if Ledger.refreshPvPProgress then Ledger.refreshPvPProgress() end
        if Ledger.refreshCurrencyBalances then Ledger.refreshCurrencyBalances() end
        scheduleItemRefresh()
    else
        scheduleRefresh()
    end
end)
