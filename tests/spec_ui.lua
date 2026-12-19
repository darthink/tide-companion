local db = TideCompanionDB
cast(); loot()
SlashCmdList.TIDECOMPANION("")
local window
for _, f in ipairs(frames) do if f.tabs then window = f end end
assert(#window.tabs == 5 and window.tabs[4].page ~= nil)
for _, tab in ipairs(window.tabs) do
    tab.scripts.OnClick(tab)
    if tab.page.scripts.OnMouseWheel then tab.page.scripts.OnMouseWheel(tab.page, -1) end
end
window.scope.scripts.OnClick()
assert(db.settings.scope == "total")
lure = true; tick(); lure = false; tick()
SlashCmdList.TIDECOMPANION("mini")
SlashCmdList.TIDECOMPANION("stats")
SlashCmdList.TIDECOMPANION("reset all")
assert(db.total.catches == 1, "reset all needs confirm")
SlashCmdList.TIDECOMPANION("reset all confirm")
assert(db.total.catches == 0 and next(db.info) == nil and next(db.zones) == nil)
tick()

-- Tracker contents follow the settings, and fishing level reads either API shape.
local tracker
for _, f in ipairs(frames) do if f.footer then tracker = f end end
TideNS.Store.Set("tracker", true)
function GetNumSkillLines() return 1 end
function GetSkillLineInfo() return "Fishing", false, false, 87, 0, 25, 150 end
tick()
assert(tracker.skill.text.value == "87/150" and tracker.skill.shown)
TideNS.Store.Set("miniSkill", false)
assert(not tracker.skill.shown)
function GetProfessions() return nil, nil, nil, 4 end
function GetProfessionInfo() return "Fishing", 1, 90, 150, 1, 0, 356, 0 end
TideNS.Store.Set("miniSkill", true)
assert(tracker.skill.text.value == "90/150")
GameTooltip.AddDoubleLine = function() end
tracker.scripts.OnEnter(tracker)
for _, key in ipairs({ "miniCatches", "miniRate", "miniSkill", "miniLure", "miniBags", "miniIcon" }) do
    TideNS.Store.Set(key, false)
end

-- Mastery tiers and what is next.
local UI = TideNS.UI
assert(UI.Mastery(49) == nil and select(2, UI.Mastery(49)).name == "Bronze")
assert(UI.Mastery(50).name == "Bronze" and select(2, UI.Mastery(50)).name == "Silver")
assert(UI.Mastery(1000).name == "Platinum" and UI.Mastery(2000).name == "Diamond")
assert(select(2, UI.Mastery(5000)) == nil)
assert(UI.QualityColor(2) and UI.QualityColor(nil) == nil and UI.QualityColor("x") == nil)
