local _, Ledger = ...

-- Battleground marks and native rank-badge atlases provide the artwork.
Ledger.battlegrounds = {
    { key = "WSG", name = "Warsong Gulch", map = 489,
        Alliance = { id = 890, name = "Silverwing Sentinels" },
        Horde = { id = 889, name = "Warsong Outriders" } },
    { key = "AB", name = "Arathi Basin", map = 529,
        Alliance = { id = 509, name = "League of Arathor" },
        Horde = { id = 510, name = "The Defilers" } },
    { key = "DI", name = "Darkspear Islands", map = 2997,
        Alliance = { id = 2799, name = "Theramore Expeditionary Force" },
        Horde = { id = 2798, name = "Darkspear Raiders" } },
    { key = "AV", name = "Alterac Valley", map = 30,
        Alliance = { id = 730, name = "Stormpike Guard" },
        Horde = { id = 729, name = "Frostwolf Clan" } },
}

local rankTitles = {
    Alliance = { "Private", "Corporal", "Sergeant", "Master Sergeant", "Sergeant Major", "Knight", "Knight-Lieutenant",
        "Knight-Captain", "Knight-Champion", "Lieutenant Commander", "Commander", "Marshal", "Field Marshal", "Grand Marshal" },
    Horde = { "Scout", "Grunt", "Sergeant", "Senior Sergeant", "First Sergeant", "Stone Guard", "Blood Guard", "Legionnaire",
        "Centurion", "Champion", "Lieutenant General", "General", "Warlord", "High Warlord" },
}
local standingNames = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local reputationThresholds = { [4] = 0, [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }
-- Forever's cumulative Rank Points, also available from the live renown API.
-- https://wowhonor.com/guides/pvp-ranks/
local rankThresholds = { [0] = 0, 750, 1650, 2700, 3900, 5250, 6750, 8400, 10200,
    12150, 14250, 16600, 19100, 21750, 24750 }
local liveRankThresholds

function Ledger.pvpStandingName(level)
    return _G["FACTION_STANDING_LABEL" .. level] or standingNames[level] or "Unknown"
end

function Ledger.pvpRankName(level, faction)
    return level == 0 and "No rank" or rankTitles[faction] and rankTitles[faction][level] or "Rank " .. level
end

function Ledger.currentBattleground(name, mapID)
    for _, bg in ipairs(Ledger.battlegrounds) do
        local localized = Ledger.read(GetRealZoneText, bg.map)
        if bg.map == mapID or bg.name == name or localized and localized ~= "" and localized == name then
            return { name = bg.name, kind = "pvp", battleground = bg, zones = {} }
        end
    end
    return { name = name ~= "" and name or "Battleground", kind = "pvp", zones = {} }
end

local function number(value)
    return Ledger.readable(value) and tonumber(value) or nil
end

function Ledger.pvpThresholds(ranks)
    if not ranks then return reputationThresholds, 4, 8 end
    if not liveRankThresholds and C_MajorFactions and C_MajorFactions.GetTotalReputationForRenownLevel then
        local values = { [0] = 0 }
        for level = 1, 14 do
            local total = number(Ledger.read(C_MajorFactions.GetTotalReputationForRenownLevel, 2800, level))
            if not total or total <= values[level - 1] then break end
            values[level] = total
        end
        if values[14] then liveRankThresholds = values end
    end
    return liveRankThresholds or rankThresholds, 0, 14
end

function Ledger.pvpTotalProgress(p, thresholds, first, last)
    if not p then return nil end
    if p.level < first then return 0 end
    if p.level >= last then return thresholds[last] end
    local start, finish = thresholds[p.level], thresholds[p.level + 1]
    if not start or not finish then return nil end
    return start + math.max(0, math.min(finish - start, p.value or 0))
end

local function progress(level, value, maximum)
    if level == nil then return end
    return { level = level, value = math.max(0, value or 0), maximum = math.max(0, maximum or 0) }
end

local function factionProgress(id)
    local info = Ledger.read(C_Reputation and C_Reputation.GetFactionDataByID, id)
    if type(info) == "table" then
        local level, value = number(info.reaction), number(info.currentStanding)
        local low, high = number(info.currentReactionThreshold), number(info.nextReactionThreshold)
        if level and value and low and high then return progress(level, value - low, high - low) end
    end
    if type(GetFactionInfoByID) == "function" then
        local ok, _, _, level, low, high, value = pcall(GetFactionInfoByID, id)
        if ok and number(level) and number(low) and number(high) and number(value) then
            return progress(number(level), number(value) - number(low), number(high) - number(low))
        end
    end
end

function Ledger.refreshPvPProgress()
    local character = Ledger.db and Ledger.db.characters[Ledger.playerGUID]
    if not character then return end
    local faction = Ledger.read(UnitFactionGroup, "player") or character.faction
    if not rankTitles[faction] then return end
    character.faction = faction
    character.pvpProgress = character.pvpProgress or {}
    local cache = character.pvpProgress
    for _, bg in ipairs(Ledger.battlegrounds) do
        local data = factionProgress(bg[faction].id)
        if data then cache[bg.key] = data end
    end
    -- Forever uses a renown progression for Rank Points, rather than the honor currency.
    local info = Ledger.read(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, 2800)
    if type(info) == "table" then
        local rank = number(info.renownLevel)
        local value, maximum = number(info.renownReputationEarned), number(info.renownLevelThreshold)
        if rank and rank >= 0 and rank <= 14 and value and maximum then cache.honor = progress(rank, value, maximum) end
    end
end

function Ledger.pvpBattlegroundIcon(bg)
    for _, currency in ipairs(Ledger.currencies) do
        if currency.key == bg.key then return Ledger.currencyIcon(currency) end
    end
    return "Interface\\PVPFrame\\Icon-Combat"
end

function Ledger.pvpRankTexture(level, faction)
    local side = faction or "Alliance"
    local atlas = "UI-Character-Info-Honor-Icon-" .. (level > 0 and level or side)
    if Ledger.read(C_Texture and C_Texture.GetAtlasInfo, atlas) then return nil, atlas end
    if level > 0 then return string.format("Interface\\PvPRankBadges\\PvPRank%02d", level) end
    return "Interface\\ICONS\\INV_SideTab_Honor_" .. side .. "_c60"
end

local function rewardIndex(standingItems)
    local result = {}
    for level, ids in pairs(standingItems or {}) do
        for _, id in ipairs(ids) do
            if result[id] == nil or level < result[id] then result[id] = level end
        end
    end
    return result
end

local function rewardGroup(name, levels, data, bg, faction)
    return { name = name, levels = {}, count = 0, index = rewardIndex(levels), progress = data,
        battleground = bg, faction = faction }
end

function Ledger.pvpTargetsForLists(character, selections, instance)
    local data = { reputation = {}, honor = { levels = {}, count = 0 }, choices = {} }
    if not character or instance and instance.kind ~= "pvp" then return data end
    local faction = character.faction
    if not rankTitles[faction] then return data end
    data.faction = faction
    local cache = character.pvpProgress or {}
    local honor = rewardGroup("Honor ranks", Ledger.pvpRankItems[faction], cache.honor)
    data.honor = honor
    local groups = { honor }
    for _, bg in ipairs(Ledger.battlegrounds) do
        local group = rewardGroup(bg.name, Ledger.pvpReputationItems[bg.key][faction], cache[bg.key], bg, bg[faction])
        data.reputation[bg.key] = group
        table.insert(groups, group)
    end
    for _, selection in ipairs(selections) do
        local list = selection.list
        local slotProgress = selection.progress or Ledger.progress(character, list)
        local spec, specIndex = Ledger.listSpec(character, list)
        for _, slot in ipairs(Ledger.slots) do
            local state = slotProgress[slot.key]
            for row, entry in ipairs(state.entries) do
                if not entry.skip and state.ownership[row].count == 0 then
                    for _, group in ipairs(groups) do
                        local level = group.index[entry.id]
                        if level ~= nil then
                            local tier = group.levels[level]
                            if not tier then tier = { items = {}, byItem = {} }; group.levels[level] = tier end
                            if not tier.byItem[Ledger.itemKey(entry)] then group.count = group.count + 1 end
                            Ledger.addLootTarget(tier, entry, slot, list, spec, specIndex)
                        end
                    end
                end
            end
        end
    end
    for _, bg in ipairs(Ledger.battlegrounds) do
        local group = data.reputation[bg.key]
        if group.count > 0 then data.choices[#data.choices + 1] = group end
    end
    if honor.count > 0 then data.choices[#data.choices + 1] = honor end
    return data
end
