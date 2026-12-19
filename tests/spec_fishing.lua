local db = TideCompanionDB

cast(); loot()
now = now + 5
cast(); fire("UI_ERROR_MESSAGE", 1, "away")
now = now + 5
cast(); fire("UI_INFO_MESSAGE", "none") -- older clients send only the message
cast(); -- timed out

assert(db.session.casts == 4 and db.session.landed == 1 and db.session.catches == 1)
assert(db.session.escaped == 1 and db.session.notHooked == 1)
assert(db.session.active == 90, db.session.active) -- four 20s casts and two 5s gaps
local spot = db.zones.Durotar["Razor Hill"]
assert(spot.casts == 4 and spot.catches == 1 and spot.species[6289] == 2)

-- A bandage is not a cast.
channel = "First Aid"
cast()
assert(db.session.casts == 4)
channel = "Fishing"

-- A catch is still counted if LOOT_CLOSED never arrives.
cast(); fire("LOOT_READY"); cast(); fire("LOOT_READY")
assert(db.session.catches == 3)

-- Odd quality values do not break a catch.
quality = false
cast(); loot()
assert(db.session.catches == 4)

-- A message or loot long after a cast ended is not credited to it.
local before = db.session.notHooked
cast(); now = now + 30
fire("UI_ERROR_MESSAGE", 1, "none")
assert(db.session.notHooked == before)
local landed = db.session.landed
loot()
assert(db.session.landed == landed)

-- A message that arrives before the channel stops still counts.
fire("UNIT_SPELLCAST_CHANNEL_START", "player")
fire("UI_ERROR_MESSAGE", 1, "none")
fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
assert(db.session.notHooked == before + 1)
