local db = TideCompanionDB
assert(db.version == 3 and db._backup.total.casts == 9)
assert(db.settings.announce == true and db.announce == nil)
assert(db.total.catches == 5 and db.total.casts == 0)
assert(db.total.species[6289] == 2 and #db.recent == 1)
