local db = TideCompanionDB
assert(db.version == 3 and db.settings.scope == "total" and db.settings.trackerPosition[4] == 2)
assert(db.total.catches == 7 and db.total.species[6289] == 7 and db.info[6289].first == 1)
