local _, Ledger = ...

Ledger.currencies = {
    { key = "reals", name = "Undermine Reals", short = "Reals", currency = 3469, item = 226404, icon = "Interface\\Icons\\INV_Misc_Coin_16" },
    { key = "WSG", name = "Warsong Gulch Marks", short = "WSG", item = 20558, icon = "Interface\\Icons\\INV_Misc_Rune_07" },
    { key = "AB", name = "Arathi Basin Marks", short = "AB", item = 20559, icon = "Interface\\Icons\\INV_Jewelry_Amulet_07" },
    { key = "DI", name = "Darkspear Islands Marks", short = "DI", item = 274895, icon = "Interface\\Icons\\INV_Misc_Rune_14" },
    { key = "AV", name = "Alterac Valley Marks", short = "AV", item = 20560, icon = "Interface\\Icons\\INV_Jewelry_Necklace_21" },
    { key = "honor", name = "Honor Points", short = "Honor", currency = 1792, icon = "Interface\\PVPFrame\\PVP-Currency-Alliance" },
}

local function liveCurrencyInfo(currency)
    return Ledger.read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, currency.currency)
end

function Ledger.currencyIcon(currency, character)
    if currency.key == "honor" then
        local faction = character and character.faction or Ledger.read(UnitFactionGroup, "player")
        return "Interface\\PVPFrame\\PVP-Currency-" .. (faction == "Horde" and "Horde" or "Alliance")
    end
    local texture = currency.item and Ledger.read(C_Item and C_Item.GetItemIconByID, currency.item)
    return texture and texture ~= 0 and texture or currency.icon
end

local function itemCount(character, itemID)
    if character == Ledger.db.characters[Ledger.playerGUID] then
        local count = Ledger.read(C_Item and C_Item.GetItemCount, itemID, true, false, false, false)
        if type(count) == "number" then
            return math.max(count, Ledger.ownership({ id = itemID }, Ledger.records(character)).count)
        end
    end
    return Ledger.ownership({ id = itemID }, Ledger.records(character)).count
end

function Ledger.refreshCurrencyBalances()
    local character = Ledger.db and Ledger.db.characters[Ledger.playerGUID]
    if not character then return end
    character.currencyBalances = character.currencyBalances or {}
    for _, currency in ipairs(Ledger.currencies) do
        local amount
        if currency.currency then
            local info = liveCurrencyInfo(currency)
            if type(info) == "table" and Ledger.readable(info.quantity) then amount = tonumber(info.quantity) end
        else
            amount = itemCount(character, currency.item)
        end
        if amount ~= nil then character.currencyBalances[currency.key] = amount end
    end
end

function Ledger.currencyBalance(character, currency)
    local cached = character.currencyBalances and character.currencyBalances[currency.key]
    if cached ~= nil then return cached end
    if not currency.currency and character.inventory then return itemCount(character, currency.item) end
end

function Ledger.currencyCost(itemID, character)
    local price = Ledger.currencyPrices[itemID]
    local upgrade = Ledger.currencyUpgrades[itemID]
    if not upgrade then return price end
    local costs = {}
    -- An epic PvP piece consumes its corresponding rare piece and a seal.
    if itemCount(character, upgrade[1]) == 0 then
        for key, amount in pairs(Ledger.currencyPrices[upgrade[1]] or {}) do costs[key] = amount end
    end
    if itemCount(character, upgrade[2]) == 0 then
        for key, amount in pairs(price or {}) do costs[key] = (costs[key] or 0) + amount end
    end
    return costs
end

function Ledger.currencyNeeds(character, slotProgress)
    local totals = {}
    for _, currency in ipairs(Ledger.currencies) do totals[currency.key] = { minimum = 0, maximum = 0 } end
    for _, slot in ipairs(Ledger.slots) do
        local state = slotProgress[slot.key]
        if state.target and not state.complete and not state.inactive then
            local options = {}
            for _, entry in ipairs(state.entries) do
                if not entry.skip and entry.rank == state.targetRank then options[#options + 1] = Ledger.currencyCost(entry.id, character) or {} end
            end
            for _, currency in ipairs(Ledger.currencies) do
                local low, high
                for _, cost in ipairs(options) do
                    local amount = cost[currency.key] or 0
                    low = math.min(low or amount, amount); high = math.max(high or amount, amount)
                end
                local total = totals[currency.key]
                total.minimum = total.minimum + (low or 0); total.maximum = total.maximum + (high or 0)
            end
        end
    end
    return totals
end
