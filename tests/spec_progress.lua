local db = TideCompanionDB
local Store, Value = TideNS.Store, TideNS.Value
function GetItemInfo() return "Snapper", "", 1, 1, 1, "", "", 20, "", 1, 25 end

-- Streaks: two catches, then a miss; a silent timeout also breaks one.
cast(); loot(); cast(); loot()
assert(db.session.streak == 2 and db.bests.streak == 2 and db.bests.catches == 2)
cast(); fire("UI_ERROR_MESSAGE", 1, "away")
assert(db.session.streak == 0 and db.session.bestStreak == 2)
cast(); loot(); cast(); now = now + 30; cast()
assert(db.session.streak == 0)

-- Skill-ups count from the first level seen.
local rank = 50
function GetNumSkillLines() return 1 end
function GetSkillLineInfo() return "Fishing", false, false, rank, 0, 0, 150 end
tick(); rank = 52; tick()
assert(db.session.skillUps == 2 and db.total.skillUps == 2)

-- Value: vendor alone, then with Auctionator.
local vendor, auction = Value.Of(db.session.species)
assert(vendor == 6 * 25 and auction == nil, vendor)
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id) assert(type(caller) == "string"); return 100 end,
    GetAuctionAgeByItemID = function() return 3 end,
} } }
local _, priced, age = Value.Of(db.session.species)
assert(priced == 600 and age == 3)
Store.Set("useAuctionator", false)
assert(select(2, Value.Of(db.session.species)) == nil)
Store.Set("useAuctionator", true)
assert(Value.Money(12345) == "1g 23s" and Value.Money(205) == "2s 5c" and Value.Money(7) == "7c")

-- History: reset archives the session; empty sessions are not kept.
SlashCmdList.TIDECOMPANION("")
SlashCmdList.TIDECOMPANION("reset")
SlashCmdList.TIDECOMPANION("reset")
assert(#db.sessions == 1 and db.sessions[1].catches == 3 and db.sessions[1].skillUps == 2)
local window
for _, f in ipairs(frames) do if f.tabs then window = f end end
for _, tab in ipairs(window.tabs) do tab.scripts.OnClick(tab) end
Store.Set("miniValue", true); tick()
SlashCmdList.TIDECOMPANION("reset all confirm")
assert(#db.sessions == 0 and next(db.bests) == nil)
