local db = TideCompanionDB
local Value = TideNS.Value
function GetItemInfo() return "Snapper", "", 1, 1, 1, "", "", 20, "", 1, 100 end

-- Time goes to the spot of the cast, including the pause before the next cast.
zoneName, subName = "Durotar", "Razor Hill"
cast(20); loot(); now = now + 5
subName = "Sen'jin Village"
cast(20); loot(); loot() -- second loot() is ignored: same catch
local hill, village = db.zones.Durotar["Razor Hill"], db.zones.Durotar["Sen'jin Village"]
assert(hill.seconds == 20 and hill.landed == 1 and hill.loot[6289] == 2, hill.seconds)
assert(village.seconds == 25 and village.landed == 1) -- 5s pause + 20s channel

-- Value per hour needs a minute of time; 600s or 25 catches makes it steady.
subName = "Razor Hill"
for i = 1, 3 do cast(20); loot() end -- 4 landed, 20 + 60 + 3 pauses of 0 = 80s
local est = Value.Spot(hill)
assert(est.small and math.floor(est.perHour) == math.floor(hill.loot[6289] * 100 * 3600 / hill.seconds))
assert(est.perCatch == hill.loot[6289] * 100 / hill.landed)

-- The page lists, sorts, filters and shows the breakdown without error.
SlashCmdList.TIDECOMPANION("")
local window
for _, f in ipairs(frames) do if f.tabs then window = f end end
local tab = window.tabs[4]
assert(#window.tabs == 5)
tab.scripts.OnClick(tab)
GameTooltip.AddDoubleLine = function() end
for _, key in ipairs({ "catch", "count", "hour" }) do
    TideNS.Store.Set("spotSort", key)
end
TideNS.Store.Set("spotHideSmall", true)
TideNS.Store.Set("spotHideSmall", false)
for _, f in ipairs(frames) do if f.scripts.OnEnter and f.spot then f.scripts.OnEnter(f) end end

-- Both per-hour figures exist, and the main one is the vendor figure without auction prices.
local e = Value.Spot(hill)
assert(e.vendorPerHour == e.perHour and e.auctionPerHour == nil and e.timedCatches == hill.landed)
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 300 end } } }
e = Value.Spot(hill)
assert(e.auctionPerHour == e.perHour and e.auctionPerHour > e.vendorPerHour)
