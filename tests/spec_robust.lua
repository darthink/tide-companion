-- Older or partial saved data must not break any screen.
local db = TideCompanionDB
assert(db._backup == nil, "an old upgrade backup is dropped")
GetItemInfo = nil
SlashCmdList.TIDECOMPANION("")
local window
for _, f in ipairs(frames) do if f.tabs then window = f end end
for _, tab in ipairs(window.tabs) do tab.scripts.OnClick(tab) end
cast(); loot() -- a spot with missing counters still takes a catch
local spot = db.zones.Durotar["Razor Hill"]
assert(spot.casts == 1 and spot.catches == 4 and spot.escaped == 0 and spot.landed == 1)
fire("GET_ITEM_INFO_RECEIVED"); tick() -- refreshes once when item data arrives
assert(db.welcomed == true)
