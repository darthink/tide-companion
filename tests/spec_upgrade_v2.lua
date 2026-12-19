local db = TideCompanionDB
local spot = db.zones.Durotar["Razor Hill"]
assert(db.version == 3 and spot.seconds == 0 and spot.landed == 0 and next(spot.loot) == nil)
assert(spot.species[6289] == 4 and spot.catches == 4) -- nothing old is touched
function GetItemInfo() return "Snapper", "", 1, 1, 1, "", "", 20, "", 1, 100 end
local est = TideNS.Value.Spot(spot)
assert(est.older and est.perHour == nil and est.perCatch == 100) -- 4 caught, 100c each
