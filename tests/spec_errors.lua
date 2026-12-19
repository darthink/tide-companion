-- One broken listener must not stop alerts or counting.
local reported, alerted = 0, false
function geterrorhandler() return function() reported = reported + 1 end end
RaidWarningFrame, ChatTypeInfo = {}, { RAID_WARNING = {} }
function RaidNotice_AddMessage() alerted = true end
TideNS.On("CHANGED", function() error("broken view") end)
cast(); loot()
assert(TideCompanionDB.session.catches == 1 and alerted and reported > 0)
