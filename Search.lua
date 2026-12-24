local _, Ledger = ...

local byType

function Ledger.normalizeName(name)
    local normalized = Ledger.trim(name):lower():gsub("’", "'"):gsub("'", ""):gsub("[^%w]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return normalized
end

function Ledger.isDirectItemInput(value)
    value = Ledger.trim(value)
    return value:match("^%d+$") or value:match("^item[:=]") or value:find("|Hitem:", 1, true)
        or value:match("wowhead%.com/[^%s]*item=%d+")
end

local function catalogIndex()
    if byType then return byType end
    byType = {}
    for id, item in pairs(Ledger.catalog or {}) do
        local equipType = item[2]
        local entries = byType[equipType] or {}
        byType[equipType] = entries
        entries[#entries + 1] = {
            id = id, value = id, name = item[1], equipType = equipType,
            normalized = Ledger.normalizeName(item[1]), quality = item[3], itemLevel = item[4],
            requiredLevel = item[5], icon = item[6], obtainable = item[7],
            source = item[8],
        }
    end
    return byType
end

local function matchScore(name, query, words)
    if name == query then return 1 end
    if name:sub(1, #query) == query then return 2 end
    if name:find(query, 1, true) then return 3 end
    for _, word in ipairs(words) do
        if not name:find(word, 1, true) then return nil end
    end
    return 4
end

local function ownedCandidate(record, character)
    local info = Ledger.itemInfo(record, character)
    local catalog = Ledger.catalog and Ledger.catalog[record.id]
    return {
        id = record.id, value = Ledger.itemQuery(record), name = info.name, equipType = info.equipType,
        normalized = Ledger.normalizeName(info.name), quality = info.quality or 1,
        itemLevel = catalog and catalog[4] or 0, requiredLevel = catalog and catalog[5] or 0,
        icon = info.icon, obtainable = true, ownedVariant = true, source = info.source,
    }
end

-- Search the offline gear index without requesting item data from the server.
-- A character's observed item links supplement the index with new or variant names.
function Ledger.searchItems(slot, query, character)
    local definition = Ledger.bySlot[slot]
    local originalQuery = query
    query = Ledger.normalizeName(query)
    if not definition or #query < 2 then return {} end
    local words = {}
    for word in query:gmatch("%S+") do words[#words + 1] = word end
    local index, results, seen = catalogIndex(), {}, {}

    local function consider(candidate)
        local score = matchScore(candidate.normalized, query, words)
        if not score then return end
        local parsed = Ledger.parseItem(candidate.value)
        local key = parsed and Ledger.itemKey(parsed) or tostring(candidate.id)
        if seen[key] then return end
        seen[key] = true
        results[#results + 1] = { candidate = candidate, score = score }
    end

    for equipType in pairs(definition.types) do
        for _, candidate in ipairs(index[equipType] or {}) do consider(candidate) end
    end

    if Ledger.records then
        for _, record in ipairs(Ledger.records(character)) do
            local item = Ledger.catalog and Ledger.catalog[record.id]
            local linkedName = record.link and record.link:match("|h%[(.-)%]|h")
            if not item or linkedName and Ledger.normalizeName(linkedName) ~= Ledger.normalizeName(item[1]) then
                local candidate = ownedCandidate(record, character)
                if candidate.equipType and definition.types[candidate.equipType] then consider(candidate) end
            end
        end
    end

    -- A newly discovered item may already be known to the live game cache before
    -- the downloaded index is refreshed. Exact cached names are a final fallback.
    local cached = Ledger.parseItem(originalQuery)
    if cached and not (Ledger.catalog and Ledger.catalog[cached.id]) then
        local candidate = ownedCandidate(cached, character)
        if candidate.equipType and definition.types[candidate.equipType] then consider(candidate) end
    end

    table.sort(results, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        local x, y = a.candidate, b.candidate
        if x.normalized ~= y.normalized then return x.normalized < y.normalized end
        if x.itemLevel ~= y.itemLevel then return x.itemLevel > y.itemLevel end
        if x.id ~= y.id then return x.id < y.id end
        return tostring(x.value) < tostring(y.value)
    end)
    for i, match in ipairs(results) do
        local candidate = match.candidate
        local source = Ledger.itemSource(candidate, character)
        if candidate.source ~= source then
            local copy = {}
            for key, value in pairs(candidate) do copy[key] = value end
            copy.source = source
            candidate = copy
        end
        results[i] = candidate
    end
    return results
end

function Ledger.searchCandidateRank(slot, candidate)
    local parsed = Ledger.parseItem(candidate.value)
    if not parsed then return nil end
    local key = Ledger.itemKey(parsed)
    for _, entry in ipairs(Ledger.entries(slot)) do
        if Ledger.itemKey(entry) == key then return entry.rank end
    end
end
