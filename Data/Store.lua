-- The only code that writes SavedVariables statistics.
local _, ns = ...
local Store = {}
ns.Store = Store

local RECENT_MAX = 30
local SESSIONS_MAX = 50
local BEST_RATE_AFTER = 600 -- seconds of fishing before a rate can be a record
local db

function Store.Load()
    local data, problem, original = ns.Schema.Load(TideCompanionDB)
    TideCompanionDB, db = original or data, data
    Store.db = db
    if problem then
        ns.Print("could not upgrade your saved statistics. They are unchanged, and nothing from this "
            .. "session will be saved. " .. problem)
    end
end

local function Both(fn)
    fn(db.total)
    fn(db.session)
end

local function Best(key, value)
    if value and value > (db.bests[key] or 0) then
        db.bests[key] = value
    end
end

local function UpdateBests()
    local session = db.session
    Best("catches", session.catches)
    Best("streak", session.bestStreak)
    if session.active >= BEST_RATE_AFTER then
        Best("perHour", session.landed * 3600 / session.active)
    end
end

local function Normalize(spot)
    for _, key in ipairs({ "casts", "catches", "escaped", "notHooked", "seconds", "landed" }) do
        spot[key] = spot[key] or 0
    end
    spot.species, spot.loot = spot.species or {}, spot.loot or {}
    return spot
end

local function Spot(zone, sub)
    db.zones[zone] = db.zones[zone] or {}
    db.zones[zone][sub] = Normalize(db.zones[zone][sub] or {})
    return db.zones[zone][sub]
end

function Store.Scope()
    return db.settings.scope == "total" and db.total or db.session
end

function Store.Set(key, value)
    db.settings[key] = value
    ns.Emit("CHANGED")
end

-- key is "casts", "escaped" or "notHooked".
function Store.Count(key, zone, sub)
    Both(function(stats) stats[key] = stats[key] + 1 end)
    local spot = Spot(zone, sub)
    spot[key] = spot[key] + 1
    if key ~= "casts" then
        Both(function(stats) stats.streak = 0 end)
    end
    ns.Emit("CHANGED")
end

function Store.AddTime(seconds, zone, sub)
    if zone then
        local spot = Spot(zone, sub)
        spot.seconds = spot.seconds + seconds
    end
    Both(function(stats)
        stats.active = stats.active + seconds
        stats.timedActive = stats.timedActive + seconds -- pairs with stats.timed
    end)
    -- No CHANGED here: a cast and its catch report straight after, and the tick refreshes.
end

function Store.BreakStreak()
    Both(function(stats) stats.streak = 0 end)
end

function Store.AddSkill(rank, gained)
    Both(function(stats) stats.skillUps = stats.skillUps + gained end)
    ns.Emit("CHANGED")
end

-- landed is true when the loot came from a cast we counted.
function Store.AddCatch(items, zone, sub, landed)
    local spot = Spot(zone, sub)
    spot.catches = spot.catches + 1
    if landed then
        spot.landed = spot.landed + 1
    end
    Both(function(stats)
        stats.catches = stats.catches + 1
        if landed then
            stats.landed = stats.landed + 1
            stats.streak = stats.streak + 1
            stats.bestStreak = math.max(stats.bestStreak, stats.streak)
        end
    end)
    db.session.zone = zone
    for _, item in ipairs(items) do
        local id = ns.API.ItemID(item.link)
        item.isNew = db.info[id] == nil or nil
        if db.info[id] and db.info[id].quality == nil then db.info[id].quality = item.quality end
        if item.isNew then
            db.info[id] = { link = item.link, first = GetServerTime(), zone = zone, quality = item.quality }
        end
        Both(function(stats)
            stats.items = stats.items + item.count
            stats.species[id] = (stats.species[id] or 0) + item.count
            if landed then -- the basis for value per fishing hour
                stats.timed[id] = (stats.timed[id] or 0) + item.count
            end
        end)
        spot.species[id] = (spot.species[id] or 0) + item.count
        if landed then -- loot from casts we also have the time for
            spot.loot[id] = (spot.loot[id] or 0) + item.count
        end
        table.insert(db.recent, 1, { link = item.link, count = item.count,
            new = item.isNew, time = GetServerTime() })
    end
    while #db.recent > RECENT_MAX do
        table.remove(db.recent)
    end
    UpdateBests()
    ns.Emit("CHANGED")
end

local function Archive()
    local s = db.session
    if s.casts == 0 and s.catches == 0 then
        return
    end
    table.insert(db.sessions, 1, { started = s.started, catches = s.catches, casts = s.casts,
        landed = s.landed, active = s.active, skillUps = s.skillUps, bestStreak = s.bestStreak,
        zone = s.zone, species = s.species })
    while #db.sessions > SESSIONS_MAX do
        table.remove(db.sessions)
    end
end

function Store.NewSession()
    UpdateBests()
    Archive()
    db.session = ns.Schema.NewStats()
    ns.Emit("CHANGED")
end

function Store.Reset(all)
    if all then
        db.total = ns.Schema.NewStats()
        db.recent, db.info, db.zones = {}, {}, {}
        db.sessions, db.bests = {}, {}
        db._backup, db._backupAt = nil, nil
        db.session = ns.Schema.NewStats()
        ns.Emit("CHANGED")
    else
        Store.NewSession()
    end
    ns.Print(all and "all statistics reset." or "session statistics reset.")
end

-- Derived values -------------------------------------------------------------

function Store.PerHour(stats)
    if stats.active < 60 then
        return nil
    end
    return stats.landed * 3600 / stats.active
end

function Store.LandedShare(stats)
    if stats.casts == 0 then
        return nil
    end
    return math.min(1, stats.landed / stats.casts)
end

function Store.Recent(limit)
    local out = {}
    for _, item in ipairs(db.recent) do
        local inScope = db.settings.scope == "total" or (item.time or 0) >= db.session.started
        if inScope and #out < limit then
            out[#out + 1] = item
        end
    end
    return out
end

-- Item IDs from a species table, most caught first.
function Store.Ranked(species)
    local ids = {}
    for id in pairs(species) do
        if db.info[id] then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids, function(a, b)
        if species[a] ~= species[b] then
            return species[a] > species[b]
        end
        return a < b
    end)
    return ids
end

function Store.Spots()
    local spots = {}
    for zone, subs in pairs(db.zones) do
        for sub, spot in pairs(subs) do
            spots[#spots + 1] = { name = sub ~= "" and (sub .. ", " .. zone) or zone, zone = zone, sub = sub,
                data = Normalize(spot) }
        end
    end
    table.sort(spots, function(a, b)
        if a.data.catches ~= b.data.catches then
            return a.data.catches > b.data.catches
        end
        return a.name < b.name
    end)
    return spots
end
