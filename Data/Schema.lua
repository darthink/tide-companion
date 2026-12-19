-- SavedVariables layout and upgrades.
local _, ns = ...
local Schema = { VERSION = 3, BACKUP_DAYS = 7 }
ns.Schema = Schema

local SETTINGS = { announce = false, lureReminder = true, bagWarning = true, rareAlert = true,
    tooltipCounts = true, tracker = true, locked = false, scope = "session",
    spotSort = "hour", spotHideSmall = false,
    miniCatches = true, miniRate = true, miniLanded = false, miniSkill = true, miniLure = true,
    miniBags = true, miniAutoLoot = false, miniIcon = true, miniValue = false, useAuctionator = true }

function Schema.NewStats()
    return { catches = 0, items = 0, casts = 0, landed = 0, escaped = 0, notHooked = 0,
        active = 0, species = {}, timed = {}, timedActive = 0, skillUps = 0, streak = 0, bestStreak = 0,
        started = GetServerTime() }
end

local function Copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for k, v in pairs(value) do
        out[k] = Copy(v)
    end
    return out
end

-- [n] upgrades a version n-1 table in place.
local migrations = {
    -- 0.1 and 0.2 had no version number and kept settings at the top level.
    [2] = function(db)
        db.settings = db.settings or {}
        for key in pairs(SETTINGS) do
            if db[key] ~= nil then
                db.settings[key], db[key] = db[key], nil
            end
        end
        for _, key in ipairs({ "windowPosition", "trackerPosition" }) do
            db.settings[key], db[key] = db[key], nil
        end

        local recent = {}
        for _, item in ipairs(db.recent or {}) do
            if ns.API.ItemID(item.link) then
                recent[#recent + 1] = item
            end
        end
        db.recent = recent

        local seed = not db.info -- 0.1 kept no per-species history
        db.info = db.info or {}
        for _, key in ipairs({ "total", "session" }) do
            local stats = db[key]
            if stats then
                -- Old cast counts included other channels, so they start again.
                stats.casts, stats.landed, stats.escaped, stats.notHooked = 0, 0, 0, 0
            end
        end
        if seed then
            db.total = db.total or Schema.NewStats()
            db.total.species = db.total.species or {}
            for _, item in ipairs(recent) do
                local id = ns.API.ItemID(item.link)
                db.info[id] = db.info[id] or { link = item.link }
                db.total.species[id] = (db.total.species[id] or 0) + (item.count or 1)
            end
        end
    end,
}

-- Spots gain fishing time and tracked loot. Older spots start those from zero, so
-- value per hour only ever uses loot that has a matching time.
migrations[3] = function(db)
    for _, subs in pairs(db.zones or {}) do
        for _, spot in pairs(subs) do
            spot.seconds, spot.landed, spot.loot = spot.seconds or 0, spot.landed or 0, spot.loot or {}
        end
    end
end

local function Fill(db)
    db.settings = db.settings or {}
    for key, value in pairs(SETTINGS) do
        if db.settings[key] == nil then db.settings[key] = value end
    end
    for _, key in ipairs({ "total", "session" }) do
        db[key] = db[key] or {}
        for field, value in pairs(Schema.NewStats()) do
            if db[key][field] == nil then db[key][field] = value end
        end
    end
    for _, key in ipairs({ "recent", "info", "zones", "sessions", "bests" }) do
        db[key] = db[key] or {}
    end
    db.version = Schema.VERSION
    return db
end

-- Returns a usable table. If an upgrade fails, that table is temporary and the
-- error and the untouched original are returned too.
function Schema.Load(saved)
    if type(saved) ~= "table" or next(saved) == nil then
        return Fill({})
    end
    local version = saved.version or 1
    if version >= Schema.VERSION then
        if saved._backup and GetServerTime() - (saved._backupAt or 0) > Schema.BACKUP_DAYS * 86400 then
            saved._backup, saved._backupAt = nil, nil
        end
        return Fill(saved)
    end
    local backup = Copy(saved)
    backup._backup = nil
    local ok, result = pcall(function()
        for v = version + 1, Schema.VERSION do
            migrations[v](saved)
        end
        return Fill(saved)
    end)
    if ok then
        result._backup, result._backupAt = backup, GetServerTime()
        return result
    end
    return Fill({}), tostring(result), backup
end
