local _, ns = ...
local UI, Store = ns.UI, ns.Store

local COLUMNS, ROWS = 8, 6

UI.AddPage("Collection", function(page)
    local summary = UI.Label(page, nil, UI.color.muted)
    summary:SetPoint("TOPLEFT", 0, 0)

    local help = UI.Button(page, 18, 18, "?", nil)
    help:SetPoint("TOPRIGHT", 0, 2)
    help:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Collection")
        GameTooltip:AddLine("Border: item rarity", 0.91, 0.96, 0.99)
        GameTooltip:AddLine("Corner square: mastery (all-time catches)", 0.91, 0.96, 0.99)
        for i = #UI.mastery, 1, -1 do
            local tier = UI.mastery[i]
            GameTooltip:AddDoubleLine(tier.name, tier.at, tier.color[1], tier.color[2], tier.color[3], 0.49, 0.61, 0.71)
        end
        GameTooltip:Show()
    end)
    help:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local slots = {}
    for i = 1, COLUMNS * ROWS do
        local slot = UI.ItemButton(page, 46)
        slot:SetPoint("TOPLEFT", ((i - 1) % COLUMNS) * 54.5, -24 - math.floor((i - 1) / COLUMNS) * 54)
        UI.Fill(slot, UI.color.panel)
        slots[i] = slot
    end

    local offset = UI.Scroll(page)

    page.Update = function()
        local species = Store.Scope().species
        local ids = Store.Ranked(species)
        local maxOffset = math.ceil(#ids / COLUMNS) - ROWS
        local first = offset(maxOffset) * COLUMNS
        summary:SetText(#ids .. " species" .. (maxOffset > 0 and "  (scroll for more)" or ""))
        for i, slot in ipairs(slots) do
            local id = ids[first + i]
            UI.SetItem(slot, id and Store.db.info[id].link, id and species[id])
            local info = id and Store.db.info[id]
            if info and info.quality == nil then
                info.quality = ns.API.ItemQuality(info.link) -- older entries never stored it
            end
            UI.SetBorder(slot, info and UI.QualityColor(info.quality))
            local tier = id and UI.Mastery(Store.db.total.species[id] or 0) -- always all time
            UI.SetPip(slot, tier and tier.color)
        end
    end
end)
