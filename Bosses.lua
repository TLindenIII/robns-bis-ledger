local _, Ledger = ...

-- Instance names from the Forever client and Blizzard's dungeon overview.
-- Loot relationships come from the bundled item catalog, including tier tokens.
local instances = {}
for _, name in ipairs({
    "Alcaz Prison", "Blackfathom Deeps", "Blackmaw Hold", "Blackrock Depths", "Blackrock Spire",
    "City of Dalaran", "Deadmines", "Dire Maul", "Excavation Site: Wetlands", "Gnomeregan",
    "Hall of Thanes", "Krol'dok Stronghold", "Lower Blackrock Spire", "Maraudon", "Ragefire Chasm",
    "Razorfen Downs", "Razorfen Kraul", "Ruins of Lordaeron", "Scarlet Monastery",
    "Scarlet Monastery - Armory", "Scarlet Monastery - Cathedral", "Scarlet Monastery - Graveyard",
    "Scarlet Monastery - Library", "Scholomance", "Shadowfang Keep", "Stormwind Stockades", "Stratholme",
    "Sunken Temple", "The Drowned City", "The Shaper's Terrace", "Uldaman", "Upper Blackrock Spire",
    "Wailing Caverns", "Zul'Farrak", "Demon Fall Canyon", "Karazhan Crypts",
}) do instances[name] = "dungeon" end
for _, name in ipairs({
    "Ahn'Qiraj Ruins", "Ahn'Qiraj Temple", "Blackwing Lair", "Hyjal Summit", "Molten Core", "Naxxramas",
    "Nightmare Grove", "Onyxia's Lair", "Scarlet Enclave", "Storm Cliffs", "The Barrow Deeps",
    "The Crystal Vale", "The Tainted Scar", "Zul'Gurub",
}) do instances[name] = "raid" end

local instanceAliases = {
    ["The Deadmines"] = "Deadmines", ["Stormwind Stockade"] = "Stormwind Stockades",
    ["The Hall of Thanes"] = "Hall of Thanes", ["Excavation Site"] = "Excavation Site: Wetlands",
    ["Shaper's Terrace"] = "The Shaper's Terrace", ["Barrow Deeps"] = "The Barrow Deeps",
    ["Ruins of Ahn'Qiraj"] = "Ahn'Qiraj Ruins", ["Temple of Ahn'Qiraj"] = "Ahn'Qiraj Temple",
    ["Blackrock Spire (Upper)"] = "Upper Blackrock Spire", ["Blackrock Spire (Lower)"] = "Lower Blackrock Spire",
}

-- GetInstanceInfo reports the map rather than individual wings. Map IDs
-- also let the English catalog work on clients with localized zone names.
local instanceMaps = {
    [33] = "Shadowfang Keep", [34] = "Stormwind Stockades", [36] = "Deadmines", [43] = "Wailing Caverns",
    [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps", [70] = "Uldaman", [90] = "Gnomeregan",
    [109] = "Sunken Temple", [129] = "Razorfen Downs", [189] = "Scarlet Monastery", [209] = "Zul'Farrak",
    [229] = "Blackrock Spire", [230] = "Blackrock Depths", [249] = "Onyxia's Lair", [289] = "Scholomance",
    [309] = "Zul'Gurub", [329] = "Stratholme", [349] = "Maraudon", [389] = "Ragefire Chasm",
    [409] = "Molten Core", [429] = "Dire Maul", [469] = "Blackwing Lair", [509] = "Ahn'Qiraj Ruins",
    [531] = "Ahn'Qiraj Temple", [533] = "Naxxramas",
    [2959] = "City of Dalaran", [2970] = "The Drowned City", [2974] = "Blackmaw Hold", [2981] = "Hyjal Summit",
    [2994] = "Alcaz Prison", [2998] = "Excavation Site: Wetlands", [2999] = "Ruins of Lordaeron",
    [3001] = "The Shaper's Terrace", [3039] = "Krol'dok Stronghold", [3052] = "The Barrow Deeps", [3065] = "Hall of Thanes",
}
local runtimeAliases = { ["The Stockade"] = "Stormwind Stockades", ["Alcaz Island"] = "Alcaz Prison", ["Timbermaw Hold"] = "Blackmaw Hold" }
local sharedInstances = {
    ["Blackrock Spire"] = { "Lower Blackrock Spire", "Upper Blackrock Spire", "Blackrock Spire" },
    ["Scarlet Monastery"] = { "Scarlet Monastery - Graveyard", "Scarlet Monastery - Library", "Scarlet Monastery - Armory", "Scarlet Monastery - Cathedral", "Scarlet Monastery" },
}
local bossAliases = {
    ["The Barrow Deeps"] = { ["Darlissa"] = "Ravus and Darlissa", ["Ravus"] = "Ravus and Darlissa" },
    ["Hyjal Summit"] = { ["Bandalar"] = "Bandalar, Summit Guardian", ["Time-Lost Battalion Controller"] = "Time-Lost Battalion",
        ["Basaltus"] = "Time-Lost Battalion", ["Vaelorian"] = "Time-Lost Battalion", ["Valdrus Blackthorne"] = "The Wild King", ["Nythus"] = "Nythus the Dreambound" },
    ["Deadmines"] = { ["Sneed's Shredder"] = "Sneed" },
    ["Molten Core"] = { ["Cache of the Firelord"] = "Majordomo Executus (cache)" },
    ["Dire Maul"] = { ["Gordok Tribute"] = "King Gordok (tribute)" },
    ["Naxxramas"] = { ["Four Horsemen Chest"] = "The Four Horsemen" },
    ["The Drowned City"] = { ["Deathless Marrow"] = "Deathless Guardians" },
}

-- Some legacy drops are marked simply "Drop" in the catalog. These are
-- recognized encounter/rare bosses even when their NPC classification is absent.
local additionalBosses = {
    ["Blackrock Depths"] = { "Anger'rel", "Panzor the Invincible", "Verek", "Ribbly Screwspigot", "The Seven" },
    ["Gnomeregan"] = { "Dark Iron Ambassador" },
    ["Lower Blackrock Spire"] = { "Bannok Grimaxe", "Crystal Fang", "Ghok Bashguud", "Spirestone Lord Magus", "Spirestone Battle Lord" },
    ["Maraudon"] = { "Meshlok the Harvester" },
    ["Razorfen Kraul"] = { "Blind Hunter", "Earthcaller Halmgar" },
    ["Scarlet Monastery - Cathedral"] = { "Scarlet Commander Mograine" },
    ["Scarlet Monastery - Graveyard"] = { "Ironspine", "Fallen Champion", "Azshir the Sleepless" },
    ["Scholomance"] = { "Doctor Theolen Krastinov", "Lorekeeper Polkelt", "Instructor Malicia", "The Ravenian", "Lady Illucia Barov" },
    ["Shadowfang Keep"] = { "Deathsworn Captain" },
    ["Stormwind Stockades"] = { "Bruegal Ironknuckle" },
    ["Sunken Temple"] = { "Zolo", "Gasher", "Loro", "Hazzas", "Mijan", "Dreamscythe", "Weaver" },
    ["Uldaman"] = { "Baelog", 'Eric "The Swift"', "Olaf" },
    ["Upper Blackrock Spire"] = { "Goraluk Anvilcrack", "Jed Runewatcher" },
    ["Wailing Caverns"] = { "Deviate Faerie Dragon" },
    ["Zul'Farrak"] = { "Sandarr Dunereaver", "Sergeant Bly", "Dustwraith", "Zerillis", "Ruuzlu" },
    ["Ahn'Qiraj Ruins"] = { "Colonel Zerran", "Captain Tuubid", "Captain Xurrem" },
}

local function zoneName(value)
    value = Ledger.trim(value):gsub("’", "'")
    if instanceAliases[value] then return instanceAliases[value] end
    value = value:gsub("%s+%b()$", "")
    value = instanceAliases[value] or value
    return instances[value] and value or nil
end

function Ledger.currentBossInstance()
    if type(GetInstanceInfo) ~= "function" then return end
    local ok, name, instanceType, _, _, _, _, _, mapID = pcall(GetInstanceInfo)
    if not ok or not Ledger.readable(instanceType) then return end
    name = Ledger.readable(name) and Ledger.trim(name) or ""
    if instanceType == "pvp" then
        return Ledger.currentBattleground and Ledger.currentBattleground(name, Ledger.readable(mapID) and mapID or nil)
    end
    if instanceType ~= "party" and instanceType ~= "raid" then return end
    local canonical = zoneName(runtimeAliases[name] or name)
    if not canonical and Ledger.readable(mapID) then canonical = instanceMaps[mapID] end
    local kind = instances[canonical] or (instanceType == "raid" and "raid" or "dungeon")
    local zones = {}
    if canonical then
        for index, zone in ipairs(sharedInstances[canonical] or { canonical }) do zones[zone] = index end
    end
    return { name = canonical or (name ~= "" and name or "Current instance"), kind = kind, zones = zones }
end

local function encounterName(zone, name)
    local aliases = bossAliases[zone]
    return aliases and aliases[name] or name
end

local function sourceParts(source)
    local result = {}
    if not source then return result end
    local token = source:find("tier token", 1, true) ~= nil
    for part in (source .. " / "):gmatch("(.-) / ") do
        part = part:gsub("%s+%(%+%d+ more%)$", "")
        local name, location = part:match("^(.-) — (.+)$")
        local zone = location and zoneName(location)
        local kind = name and name:match("^(%a+): ")
        if zone and (not kind or kind == "Drop" or kind == "Chest") then
            name = kind and name:sub(#kind + 3) or name
            result[#result + 1] = { zone = zone, name = encounterName(zone, name), rawName = name, kind = kind,
                token = token }
        elseif part:find("boss unconfirmed", 1, true) then
            zone = zoneName(part:gsub("^Drop: ", ""))
            if zone then result[#result + 1] = { zone = zone, name = "Boss unconfirmed", kind = "unknown" } end
        else
            local starter, questZone = part:match("^Legendary questline — starts with .- from (.-), (.+)$")
            zone = questZone and zoneName(questZone)
            if zone then result[#result + 1] = { zone = zone, name = encounterName(zone, starter), quest = true } end
        end
    end
    return result
end

local function dropObservation(source, entry)
    if source.quest or source.kind == "unknown" then return end
    local encounters = Ledger.encounters[source.zone] or {}
    local metadata = encounters[source.rawName] or encounters[source.name]
    local npc = metadata and metadata[2]
    local tokenID = source.token and Ledger.tierTokenItems and Ledger.tierTokenItems[entry.id]
    if source.token and not tokenID then return end
    local itemID = tokenID or entry.id
    local measured = npc and Ledger.dropRates and Ledger.dropRates[npc .. ":" .. itemID]
    if measured then
        return { drops = measured[1], samples = measured[2], source = measured[3], npc = source.rawName or source.name, token = tokenID }
    end
end

function Ledger.dropRateSummary(observation)
    local n, drops = observation.samples, observation.drops
    local p = drops / n
    local z = 1.96
    local denominator = 1 + z * z / n
    local center = (p + z * z / (2 * n)) / denominator
    local margin = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / denominator
    return p * 100, math.max(0, center - margin) * 100, math.min(1, center + margin) * 100,
        n < 30 and "Low" or n < 100 and "Moderate" or "Higher"
end

local knownBosses
local function encounterIndex()
    if knownBosses then return knownBosses end
    knownBosses = {}
    local function mark(zone, name)
        knownBosses[zone] = knownBosses[zone] or {}
        knownBosses[zone][name] = true
    end
    for _, record in pairs(Ledger.catalog) do
        for _, source in ipairs(sourceParts(record[8])) do
            if not source.kind or source.kind == "Chest" then mark(source.zone, source.name) end
        end
    end
    for zone, names in pairs(additionalBosses) do
        for _, name in ipairs(names) do mark(zone, name) end
    end
    for zone, encounters in pairs(Ledger.encounters or {}) do
        for name in pairs(encounters) do mark(zone, encounterName(zone, name)) end
    end
    return knownBosses
end

local function sourceGroup(source, index)
    if source.name == "Trash mobs" or source.name == "Raid Trash" or source.name == "Trash" then return "Trash / other drops" end
    if not source.kind or source.kind == "Chest" or source.kind == "unknown" then return source.name end
    if index[source.zone] and index[source.zone][source.name] then return source.name end
    return "Trash / other drops"
end

local function sortByName(a, b) return a.name:lower() < b.name:lower() end
local special = { ["Trash / other drops"] = 2, ["Shared boss loot"] = 1, ["Boss unconfirmed"] = 3 }

local function lootRankLabel(rank)
    return rank == 1 and "BiS" or "#" .. rank
end

-- Both encounter drops and PvP rewards share the same item/gear-set accounting.
function Ledger.addLootTarget(group, entry, slot, list, spec, specIndex)
    local key = Ledger.itemKey(entry)
    local rankedSlot = slot.label .. " " .. lootRankLabel(entry.rank)
    local item = group.byItem[key]
    if not item then
        item = { entry = entry, slots = {}, slotKeys = {}, sets = {}, bySet = {}, specs = {} }
        group.byItem[key] = item
        table.insert(group.items, item)
    end
    local sharedSlot = item.slotKeys[slot.key]
    if not sharedSlot then
        sharedSlot = { index = #item.slots + 1, ranks = {} }
        item.slotKeys[slot.key] = sharedSlot
    end
    if not sharedSlot.ranks[entry.rank] then
        sharedSlot.ranks[entry.rank] = true
        local ranks = {}
        for rank in pairs(sharedSlot.ranks) do ranks[#ranks + 1] = rank end
        table.sort(ranks)
        for index, rank in ipairs(ranks) do ranks[index] = lootRankLabel(rank) end
        item.slots[sharedSlot.index] = slot.label .. " " .. table.concat(ranks, ", ")
    end
    local gearSet = item.bySet[list]
    if not gearSet then
        gearSet = { label = list.label, slots = {}, slotKeys = {}, specIndex = spec and specIndex }
        item.bySet[list] = gearSet
        table.insert(item.sets, gearSet)
        if spec then item.specs[specIndex] = spec end
    end
    if not gearSet.slotKeys[slot.key] then
        gearSet.slots[#gearSet.slots + 1] = rankedSlot
        gearSet.slotKeys[slot.key] = true
    end
    return item
end

local function collectBossTargets(character, selections, instance, browseInstances)
    local result = { dungeon = {}, raid = {} }
    if not character or instance and instance.kind == "pvp" then return result end
    local index = encounterIndex()
    local zones = {}
    local function getZone(name, kind)
        local zone = zones[name]
        if not zone then
            zone = { name = name, bosses = {}, groups = {}, items = {}, count = 0 }
            zones[name] = zone
            table.insert(result[kind], zone)
        end
        return zone
    end
    if instance and browseInstances then getZone(instance.name, instance.kind) end
    for _, selection in ipairs(selections) do
        local list = selection.list
        local slotProgress = selection.progress or Ledger.progress(character, list)
        local spec, specIndex = Ledger.listSpec(character, list)
        for _, slot in ipairs(Ledger.slots) do
            local state = slotProgress[slot.key]
            for row, entry in ipairs(state.entries) do
                if not entry.skip and state.ownership[row].count == 0 then
                    local itemKey = Ledger.itemKey(entry)
                    for _, source in ipairs(sourceParts(Ledger.itemInfo(entry, character).source)) do
                        local wing = instance and instance.zones[source.zone]
                        if wing or not instance or browseInstances then
                            local zone = wing and getZone(instance.name, instance.kind) or getZone(source.zone, instances[source.zone])
                            local name = sourceGroup(source, index)
                            local boss = zone.groups[name]
                            if not boss then
                                local encounters = Ledger.encounters and Ledger.encounters[source.zone]
                                local metadata = encounters and encounters[name]
                                boss = { name = name, items = {}, byItem = {}, order = ((wing or 1) - 1) * 1000 + (metadata and metadata[1] or 999),
                                    npc = metadata and metadata[2], display = metadata and metadata[3], icon = metadata and metadata[4] }
                                zone.groups[name] = boss
                                table.insert(zone.bosses, boss)
                            end
                            local existing = boss.byItem[itemKey]
                            local item = Ledger.addLootTarget(boss, entry, slot, list, spec, specIndex)
                            if not existing then item.token, item.quest = source.token, source.quest end
                            local observed = dropObservation(source, entry)
                            if observed and (not item.dropObservation or observed.samples > item.dropObservation.samples) then item.dropObservation = observed end
                            if not zone.items[itemKey] then zone.items[itemKey] = true; zone.count = zone.count + 1 end
                        end
                    end
                end
            end
        end
    end
    for _, group in pairs(result) do
        table.sort(group, sortByName)
        for _, zone in ipairs(group) do
            table.sort(zone.bosses, function(a, b)
                local aa, bb = special[a.name] or 0, special[b.name] or 0
                if aa ~= bb then return aa < bb end
                if a.order ~= b.order then return a.order < b.order end
                return sortByName(a, b)
            end)
        end
    end
    return result
end

function Ledger.bossTargets(character, list, slotProgress, instance)
    local selections = list and { { list = list, progress = slotProgress } } or {}
    return collectBossTargets(character, selections, instance)
end

function Ledger.bossTargetsForLists(character, selections, instance, browseInstances)
    return collectBossTargets(character, selections, instance, browseInstances)
end

function Ledger.bossFallbackIcon(boss)
    local name = boss.name
    if name == "Trash / other drops" then return "Interface\\Icons\\INV_Misc_MonsterClaw_01" end
    if name == "Shared boss loot" or name:find("(cache)", 1, true) then return "Interface\\Icons\\INV_Misc_TreasureChest_01" end
    return "Interface\\Icons\\" .. (boss.icon or "INV_Misc_QuestionMark")
end

-- Keep the client model associated with one creature ID. In particular,
-- ClearModel can leave the previous display ID readable until a new model loads.
local portraitModels, pendingPortraits, portraitQueue, failedPortraits = {}, {}, {}, {}
local displayOwners
local function portraitCache()
    if not displayOwners then
        if Ledger.db.bossPortraitsVersion ~= 3 or type(Ledger.db.bossPortraits) ~= "table" then
            Ledger.db.bossPortraits = {}
            Ledger.db.bossPortraitsVersion = 3
        end
        displayOwners = {}
        for _, encounters in pairs(Ledger.encounters or {}) do
            for _, metadata in pairs(encounters) do
                if metadata[2] > 0 and metadata[3] > 0 then displayOwners[metadata[3]] = metadata[2] end
            end
        end
        for npc, display in pairs(Ledger.db.bossPortraits) do displayOwners[display] = displayOwners[display] or npc end
    end
    return Ledger.db.bossPortraits
end

local function loadNextPortrait()
    local npc = portraitQueue[1]
    if not npc then return end
    local model = portraitModels[npc]
    if model == nil then
        local ok, created = pcall(CreateFrame, "PlayerModel", nil, UIParent)
        model = ok and created and created.SetCreature and created.GetDisplayInfo and created.ClearModel and created or false
        portraitModels[npc] = model
        if model then
            model:SetSize(1, 1)
            model:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 10, -10)
            model:Hide()
        end
    end
    local function finish(display)
        if display then
            portraitCache()[npc] = display
            displayOwners[display] = npc
        else failedPortraits[npc] = Ledger.time() end
        for owner, callback in pairs(pendingPortraits[npc]) do callback(owner, display) end
        pendingPortraits[npc] = nil
        table.remove(portraitQueue, 1)
        if model then
            pcall(model.SetScript, model, "OnModelLoaded", nil)
            model:Hide()
            model:ClearModel()
        end
        loadNextPortrait()
    end
    if not model then finish(nil); return end
    model:ClearModel()
    local loaded = false
    local hasLoadEvent = pcall(model.SetScript, model, "OnModelLoaded", function() loaded = true end)
    local _, oldDisplay = pcall(model.GetDisplayInfo, model)
    model:Show()
    local ok = pcall(model.SetCreature, model, npc)
    if not ok then finish(nil); return end
    local attempts = 0
    local function check()
        local readable, display = pcall(model.GetDisplayInfo, model)
        local fresh = hasLoadEvent and loaded or not hasLoadEvent and display ~= oldDisplay
        if fresh and readable and Ledger.readable(display) and type(display) == "number" and display > 0 then
            local owner = displayOwners[display]
            if not owner or owner == npc then finish(display); return end
            -- A display belonging to a different known creature is not proof
            -- that this requested creature loaded. Keep its fallback instead.
        end
        attempts = attempts + 1
        if attempts >= 12 then finish(nil) else C_Timer.After(.25, check) end
    end
    C_Timer.After(.1, check)
end

function Ledger.requestBossPortrait(boss, owner, callback)
    if not boss.npc or boss.npc <= 0 or not SetPortraitTextureFromCreatureDisplayID then return end
    local cache = portraitCache()
    if boss.display and boss.display > 0 then callback(owner, boss.display); return end
    local npc = boss.npc
    local display = cache[npc]
    if display and displayOwners[display] == npc then callback(owner, display); return end
    if failedPortraits[npc] and Ledger.time() - failedPortraits[npc] < 60 then return end
    if pendingPortraits[npc] then pendingPortraits[npc][owner] = callback; return end
    pendingPortraits[npc] = { [owner] = callback }
    portraitQueue[#portraitQueue + 1] = npc
    if #portraitQueue == 1 then loadNextPortrait() end
end
