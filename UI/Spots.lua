local _, ns = ...
local UI, Store = ns.UI, ns.Store

local ROWS, ICONS = 5, 8
local SORTS = {
    { key = "hour", label = "Gold per hour" },
    { key = "catch", label = "Per catch" },
    { key = "count", label = "Most catches" },
}
local AMBER = { 0.98, 0.75, 0.14 }

local function Compare(sort)
    return function(a, b)
        local x, y = a.est, b.est
        if sort == "count" then
            if a.data.catches ~= b.data.catches then return a.data.catches > b.data.catches end
        elseif sort == "hour" and (x.perHour ~= nil or y.perHour ~= nil) then
            if (x.perHour ~= nil) ~= (y.perHour ~= nil) then return x.perHour ~= nil end
            if x.perHour ~= y.perHour then return x.perHour > y.perHour end
        end
        if sort ~= "count" and x.perCatch ~= y.perCatch then return x.perCatch > y.perCatch end
        return a.name < b.name
    end
end

-- Spots with something to rank, in the chosen order.
local function Listing()
    local settings = Store.db.settings
    local out = {}
    for _, spot in ipairs(Store.Spots()) do
        spot.est = ns.Value.Spot(spot.data)
        if spot.est and not (settings.spotHideSmall and spot.est.small) then
            out[#out + 1] = spot
        end
    end
    table.sort(out, Compare(settings.spotSort))
    return out
end

local function Duration(seconds)
    local minutes = math.floor(seconds / 60)
    return minutes >= 60 and string.format("%dh %dm", math.floor(minutes / 60), minutes % 60) or (minutes .. "m")
end

local function ShowBreakdown(row)
    local spot = row.spot
    if not spot then
        return
    end
    local est, Money = spot.est, ns.Value.Money
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(spot.name, 0.22, 0.74, 0.97)
    if est.vendorPerHour then
        GameTooltip:AddDoubleLine("Per hour, vendor", Money(est.vendorPerHour), 0.49, 0.61, 0.71, 0.91, 0.96, 0.99)
        GameTooltip:AddDoubleLine("Per hour, auction", est.auctionPerHour and Money(est.auctionPerHour) or "no prices",
            0.49, 0.61, 0.71, 0.91, 0.96, 0.99)
    end
    GameTooltip:AddLine(est.auction and "The big number uses auction prices where Auctionator has one, otherwise vendor."
        or "The big number uses vendor prices (no Auctionator price).", 0.49, 0.61, 0.71, true)
    GameTooltip:AddLine(UI.Plural(spot.data.catches, "catch", "catches") .. " here in total; "
        .. UI.Plural(est.timedCatches, "catch", "catches") .. " had timing.", 0.49, 0.61, 0.71)
    if est.older then
        GameTooltip:AddLine("From earlier catches with no timing: no gold per hour yet.", unpack(AMBER))
    elseif est.small then
        GameTooltip:AddLine("Early estimate: fish here longer for a steadier number.", unpack(AMBER))
    end
    if est.age and est.age > 7 then
        GameTooltip:AddLine("Some prices are " .. est.age .. " days old.", unpack(AMBER))
    end
    local loot = est.loot
    for n, id in ipairs(ns.Value.Ranked(loot)) do
        if n > 10 then break end
        local vendor, price = ns.Value.Item(id)
        GameTooltip:AddDoubleLine(Store.db.info[id].link,
            string.format("%.0f%%   %s each", loot[id] * 100 / est.catches, Money(price or vendor)))
    end
    GameTooltip:Show()
end

UI.AddPage("Spots", function(page)
    local summary = UI.Label(page, nil, UI.color.muted)
    summary:SetPoint("TOPLEFT", 0, -4)

    local hide = UI.Button(page, 118, 22, "", function()
        Store.Set("spotHideSmall", not Store.db.settings.spotHideSmall)
    end)
    hide:SetPoint("TOPRIGHT", 0, 0)
    local sort = UI.Button(page, 110, 22, "", function()
        local current = 1
        for i, option in ipairs(SORTS) do
            if option.key == Store.db.settings.spotSort then current = i end
        end
        Store.Set("spotSort", SORTS[current % #SORTS + 1].key)
    end)
    sort:SetPoint("RIGHT", hide, "LEFT", -6, 0)

    local rows = {}
    for i = 1, ROWS do
        local row = UI.Panel(page, 428, 68)
        row:SetPoint("TOPLEFT", 0, -28 - (i - 1) * 74)
        row:EnableMouse(true)
        row:SetScript("OnEnter", ShowBreakdown)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.name = UI.Label(row)
        row.name:SetPoint("TOPLEFT", 8, -7)
        row.name:SetWidth(200)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row.value = UI.Label(row, "GameFontNormalLarge", UI.color.aqua)
        row.value:SetPoint("TOPRIGHT", -8, -6)
        row.tag = UI.Label(row, "GameFontHighlightSmall", AMBER)
        row.tag:SetPoint("BOTTOMRIGHT", row.value, "BOTTOMLEFT", -8, 2)
        row.tag:SetText("early estimate")
        row.perCatch = UI.Label(row, "GameFontHighlightSmall")
        row.perCatch:SetPoint("TOPRIGHT", -8, -26)
        row.facts = UI.Label(row, "GameFontHighlightSmall", UI.color.muted)
        row.facts:SetPoint("BOTTOMRIGHT", -8, 7)
        row.icons = {}
        for n = 1, ICONS do
            local icon = UI.ItemButton(row, 30)
            icon:SetPoint("BOTTOMLEFT", 8 + (n - 1) * 34, 7)
            row.icons[n] = icon
        end
        rows[i] = row
    end

    local empty = UI.Label(page, nil, UI.color.muted)
    empty:SetPoint("TOPLEFT", 0, -40)
    empty:SetWidth(428)
    empty:SetJustifyH("LEFT")

    local offset = UI.Scroll(page)

    page.Update = function()
        local settings = Store.db.settings
        for _, option in ipairs(SORTS) do
            if option.key == settings.spotSort then sort.text:SetText(option.label) end
        end
        hide.text:SetText(settings.spotHideSmall and "Small: hidden" or "Small: shown")

        local spots = Listing()
        local maxOffset = #spots - ROWS
        local first = offset(maxOffset)
        summary:SetText(#spots > 0 and (UI.Plural(#spots, "spot") .. (maxOffset > 0 and "  (scroll)" or "")) or "")
        local any = next(Store.db.zones) ~= nil
        empty:SetShown(#spots == 0)
        empty:SetText(any and "No spots match. Turn small spots back on to see them."
            or "No spots yet. Fish anywhere and each spot's value appears here.")

        for i, row in ipairs(rows) do
            local spot = spots[first + i]
            row.spot = spot
            row:SetShown(spot ~= nil)
            if spot then
                local est = spot.est
                row.name:SetText(spot.name)
                row.tag:SetShown(est.perHour ~= nil and est.small)
                if est.perHour then
                    row.value:SetText(ns.Value.Money(est.perHour) .. "/hr")
                else
                    row.value:SetText("-")
                end
                row.perCatch:SetText(ns.Value.Money(est.perCatch) .. " per catch" .. (est.auction and "" or "  (vendor)"))
                -- Only catches with timing count toward the rate, so say those.
                row.facts:SetText(est.older and UI.Plural(spot.data.catches, "catch", "catches")
                    or (UI.Plural(est.timedCatches, "catch", "catches") .. " in " .. Duration(est.seconds)))
                local ids = ns.Value.Ranked(est.loot)
                for n, icon in ipairs(row.icons) do
                    local id = ids[n]
                    icon:SetShown(id ~= nil)
                    if id then
                        UI.SetItem(icon, Store.db.info[id].link, est.loot[id])
                    end
                end
            end
        end
    end
end)
