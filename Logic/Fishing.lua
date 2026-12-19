-- Follows each cast from the channel starting to a catch or a miss.
local _, ns = ...
local API, Store = ns.API, ns.Store

local MAX_GAP = 30 -- a longer pause between casts is not fishing time
local MAX_CHANNEL = 60
local RESULT_WINDOW = 5 -- loot or a miss message can follow the channel by this much

local cast -- the latest counted cast
local channelStart, lastStop
local lootCounted = false

local function Pending()
    return cast ~= nil and not cast.resolved
        and (channelStart ~= nil or GetTime() - (cast.stopped or 0) <= RESULT_WINDOW)
end

ns.OnGame("UNIT_SPELLCAST_CHANNEL_START", function(unit)
    if unit ~= "player" or not API.IsFishingChannel() then
        return
    end
    local now = GetTime()
    local zone, sub = API.Place()
    if lastStop and now - lastStop <= MAX_GAP then
        Store.AddTime(now - lastStop, zone, sub) -- the pause belongs to the next cast
    end
    channelStart, lastStop = now, nil
    lootCounted = false
    if cast and not cast.resolved then
        Store.BreakStreak()
    end
    cast = { zone = zone, sub = sub, resolved = false }
    Store.Count("casts", zone, sub)
end)

ns.OnGame("UNIT_SPELLCAST_CHANNEL_STOP", function(unit)
    if unit ~= "player" or not channelStart then
        return
    end
    lastStop = GetTime()
    cast.stopped = lastStop
    Store.AddTime(math.min(MAX_CHANNEL, lastStop - channelStart), cast and cast.zone, cast and cast.sub)
    channelStart = nil
end)

local function Loot()
    if lootCounted or not API.IsFishingLoot() then
        return
    end
    local items = API.LootItems()
    if #items == 0 then
        return
    end
    lootCounted = true
    local landed = Pending()
    local zone, sub
    if landed then
        cast.resolved = true
        zone, sub = cast.zone, cast.sub
    else
        zone, sub = API.Place()
    end
    Store.AddCatch(items, zone, sub, landed)
    ns.Emit("CAUGHT", items)
end

ns.OnGame("LOOT_READY", Loot)
ns.OnGame("LOOT_OPENED", Loot)
ns.OnGame("LOOT_CLOSED", function() lootCounted = false end)

-- The game reports a miss as an on-screen message. Newer clients send
-- (type, message); older ones send only the message.
local function Message(first, second)
    local message = type(second) == "string" and second or first
    pcall(function()
        local key = (ERR_FISH_ESCAPED and message == ERR_FISH_ESCAPED and "escaped")
            or (ERR_FISH_NOT_HOOKED and message == ERR_FISH_NOT_HOOKED and "notHooked")
        if key and Pending() then
            cast.resolved = true
            Store.Count(key, cast.zone, cast.sub)
        end
    end)
end

ns.OnGame("UI_ERROR_MESSAGE", Message)
ns.OnGame("UI_INFO_MESSAGE", Message)

-- Casts with no catch and no message: timed out or interrupted.
function ns.OtherMisses(stats)
    local pending = Pending() and 1 or 0
    return math.max(0, stats.casts - stats.landed - stats.escaped - stats.notHooked - pending)
end
