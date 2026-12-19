local _, ns = ...
local UI, Store = ns.UI, ns.Store

local ROWS = 7

UI.AddPage("History", function(page)
    local bests = {}
    for i, caption in ipairs({ "best per hour", "most catches", "longest streak" }) do
        local tile = UI.Panel(page, 136, 62)
        tile:SetPoint("TOPLEFT", (i - 1) * 146, 0)
        tile.value = UI.Label(tile, "GameFontNormalLarge", UI.color.aqua)
        tile.value:SetPoint("TOP", 0, -12)
        local text = UI.Label(tile, "GameFontHighlightSmall", UI.color.muted)
        text:SetPoint("BOTTOM", 0, 10)
        text:SetText(caption)
        bests[i] = tile
    end

    local summary = UI.Label(page, "GameFontHighlightSmall", UI.color.muted)
    summary:SetPoint("TOPLEFT", 0, -74)

    local rows = {}
    for i = 1, ROWS do
        local row = UI.Panel(page, 428, 40)
        row:SetPoint("TOPLEFT", 0, -92 - (i - 1) * 44)
        row.top = UI.Label(row)
        row.top:SetPoint("TOPLEFT", 8, -6)
        row.bottom = UI.Label(row, "GameFontHighlightSmall", UI.color.muted)
        row.bottom:SetPoint("BOTTOMLEFT", 8, 6)
        row.worth = UI.Label(row, "GameFontHighlightSmall")
        row.worth:SetPoint("RIGHT", -8, 0)
        rows[i] = row
    end

    local offset = UI.Scroll(page)

    page.Update = function()
        local db = Store.db
        local best = db.bests
        bests[1].value:SetText(best.perHour and string.format("%.0f", best.perHour) or "-")
        bests[2].value:SetText(best.catches or 0)
        bests[3].value:SetText(best.streak or 0)

        local maxOffset = #db.sessions - ROWS
        local first = offset(maxOffset)
        summary:SetText(#db.sessions == 0 and "Past sessions appear here after you log out or reset."
            or ("PAST SESSIONS" .. (maxOffset > 0 and "  (scroll for more)" or "")))
        for i, row in ipairs(rows) do
            local s = db.sessions[first + i]
            row:SetShown(s ~= nil)
            if s then
                row.top:SetText(date("%d %b %H:%M", s.started or 0) .. (s.zone and ("  " .. s.zone) or ""))
                s.active, s.landed, s.skillUps = s.active or 0, s.landed or 0, s.skillUps or 0
                local rate = Store.PerHour(s)
                row.bottom:SetText(string.format("%s   %s   %d min%s%s", UI.Plural(s.catches or 0, "catch", "catches"),
                    UI.Plural(s.casts or 0, "cast"),
                    math.floor(s.active / 60), rate and string.format("   %.0f/hr", rate) or "",
                    s.skillUps > 0 and ("   +" .. s.skillUps .. " skill") or ""))
                local vendor, auction = ns.Value.Of(s.species or {})
                row.worth:SetText(ns.Value.Money(auction or vendor))
            end
        end
    end
end)
