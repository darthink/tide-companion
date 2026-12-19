-- Loading, sessions and slash commands.
local ADDON_NAME, ns = ...
local API, Store, UI = ns.API, ns.Store, ns.UI

local NEW_SESSION_AFTER = 600

ns.OnGame("ADDON_LOADED", function(name)
    if name == ADDON_NAME then
        Store.Load()
        ns.Emit("LOADED")
        if not Store.db.welcomed then
            Store.db.welcomed = true
            ns.Print("loaded. Type /tide to open it. The mini tracker appears while a fishing pole is equipped.")
        end
    end
end)

ns.OnGame("PLAYER_ENTERING_WORLD", function(isLogin, isReload)
    local db = Store.db
    if not db then
        return
    end
    -- Clients without the login flags fall back to the time since last seen.
    local unknown = isLogin == nil and isReload == nil
    if isLogin or (unknown and GetServerTime() - (db.lastSeen or 0) > NEW_SESSION_AFTER) then
        Store.NewSession()
    end
    ns.Emit("CHANGED")
end)

ns.On("TICK", function()
    if Store.db then
        Store.db.lastSeen = GetServerTime()
    end
end)

local function PrintStats()
    for _, entry in ipairs({ { "Session", Store.db.session }, { "All time", Store.db.total } }) do
        local label, stats = entry[1], entry[2]
        ns.Print(string.format("%s: %s, %s, %d got away, %d not hooked, %d other",
            label, UI.Plural(stats.catches, "catch", "catches"), UI.Plural(stats.casts, "cast"), stats.escaped, stats.notHooked, ns.OtherMisses(stats)))
    end
    ns.Print(UI.LureText())
end

SLASH_TIDECOMPANION1 = "/tide"
SLASH_TIDECOMPANION2 = "/tidec"
SlashCmdList["TIDECOMPANION"] = function(msg)
    if not Store.db then
        return
    end
    local command, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command == "" then
        UI.ToggleWindow()
    elseif command == "stats" then
        PrintStats()
    elseif command == "reset" and rest == "" then
        Store.Reset(false)
    elseif command == "reset" and rest == "all confirm" then
        Store.Reset(true)
    elseif command == "reset" and rest == "all" then
        ns.Print("this erases your collection and zone history. Type /tide reset all confirm.")
    elseif command == "mini" then
        Store.Set("tracker", not Store.db.settings.tracker)
        ns.Print("mini tracker " .. (Store.db.settings.tracker and "on (shows with a pole equipped)." or "off."))
    elseif command == "test" then
        local rank, max = API.FishingSkill()
        ns.Print("fishing skill: " .. (rank and (rank .. "/" .. tostring(max)) or "not found"))
        ns.Print("loaded. " .. UI.LureText() .. ". " .. UI.BagText() .. ". Fishing loot detection: "
            .. (API.hasFishingLoot and "available" or "not available"))
    else
        ns.Print("/tide (window), /tide mini, /tide stats, /tide reset [all], /tide test")
    end
end
