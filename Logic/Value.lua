-- What a catch is worth, to a vendor and at Auctionator's last scanned prices.
local _, ns = ...
local API, Store = ns.API, ns.Store
local Value = {}
ns.Value = Value

local function Vendor(id)
    local info = Store.db.info[id]
    if not info then
        return 0
    end
    if not info.sell then
        info.sell = API.SellPrice(info.link)
    end
    return info.sell or 0
end

local function UseAuction()
    return Store.db.settings.useAuctionator and API.HasAuctionator()
end

-- One item: vendor copper, auction copper (nil if unpriced) and its age in days.
function Value.Item(id)
    local vendor = Vendor(id)
    local price, age
    if UseAuction() then
        price, age = API.AuctionPrice(id)
    end
    return vendor, price, age
end

-- Returns vendor copper and auction copper for a species table. Auction is nil
-- when there is nothing to base it on; unpriced items count at vendor value.
-- The third result is the age in days of the oldest price used.
function Value.Of(species)
    local vendor, auction, priced, oldest = 0, 0, false, nil
    for id, count in pairs(species) do
        local sell, price, age = Value.Item(id)
        vendor = vendor + sell * count
        if price then
            priced = true
            if age and age > (oldest or -1) then
                oldest = age
            end
        end
        auction = auction + (price or sell) * count
    end
    return vendor, priced and auction or nil, oldest
end

-- Below this a spot's numbers are a hint, not a result.
Value.SMALL_CATCHES, Value.SMALL_SECONDS = 25, 600

-- What one fishing spot is worth, from its own catches and fishing time.
function Value.Spot(spot)
    local landed = spot.landed or 0
    local loot = landed > 0 and spot.loot or spot.species
    local catches = landed > 0 and landed or spot.catches
    if catches == 0 then
        return nil
    end
    local vendor, auction, age = Value.Of(loot)
    local total = auction or vendor
    local seconds = spot.seconds or 0
    local result = { perCatch = total / catches, auction = auction ~= nil, age = age, loot = loot,
        catches = catches, timedCatches = landed, seconds = seconds, older = landed == 0, vendorPerCatch = vendor / catches }
    if landed > 0 and seconds >= 60 then
        result.perHour = total * 3600 / seconds
        result.vendorPerHour = vendor * 3600 / seconds
        result.auctionPerHour = auction and auction * 3600 / seconds or nil
    end
    result.small = landed < Value.SMALL_CATCHES or seconds < Value.SMALL_SECONDS
    return result
end

-- Item IDs by the value they brought in, best first.
function Value.Ranked(loot)
    local ids = {}
    local worth = {}
    for id, count in pairs(loot) do
        if Store.db.info[id] then
            local vendor, price = Value.Item(id)
            worth[id] = (price or vendor) * count
            ids[#ids + 1] = id
        end
    end
    table.sort(ids, function(x, y)
        if worth[x] ~= worth[y] then
            return worth[x] > worth[y]
        end
        return x < y
    end)
    return ids
end

function Value.PerHour(copper, active)
    if not copper or active < 60 then
        return nil
    end
    return math.floor(copper * 3600 / active)
end

function Value.Money(copper)
    copper = math.floor(copper)
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if gold > 0 then
        return string.format("%dg %ds", gold, silver)
    elseif silver > 0 then
        return string.format("%ds %dc", silver, rest)
    end
    return rest .. "c"
end

-- Item details can arrive after the first look; refresh once when they do.
local arrived = false
ns.OnGame("GET_ITEM_INFO_RECEIVED", function() arrived = true end)
ns.On("TICK", function()
    if arrived then
        arrived = false
        ns.Emit("CHANGED")
    end
end)
