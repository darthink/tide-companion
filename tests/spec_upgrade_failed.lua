-- The saved data is left as it was, so the next login can retry.
assert(TideCompanionDB.version == nil and TideCompanionDB.total.catches == 5)
cast(); loot()
SlashCmdList.TIDECOMPANION("reset all confirm")
assert(TideCompanionDB.version == nil and TideCompanionDB.total.catches == 5)
