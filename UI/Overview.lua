local _, ns = ...
local UI, Store = ns.UI, ns.Store

local ROWS = 6

UI.AddPage("Overview", function(page)
    local tiles = {}
    for i, caption in ipairs({ "catches", "per fishing hour", "landed" }) do
        local tile = UI.Panel(page, 136, 70)
        tile:SetPoint("TOPLEFT", (i - 1) * 146, 0)
        tile.value = UI.Label(tile, "GameFontNormalHuge", UI.color.aqua)
        tile.value:SetPoint("TOP", 0, -14)
        local text = UI.Label(tile, "GameFontHighlightSmall", UI.color.muted)
        text:SetPoint("BOTTOM", 0, 10)
        text:SetText(caption)
        tiles[i] = tile
    end

    local misses = UI.Label(page)
    misses:SetPoint("TOPLEFT", 0, -82)

    local track = UI.Panel(page, 428, 8)
    track:SetPoint("TOPLEFT", 0, -102)
    local bar = track:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("BOTTOMLEFT")
    bar:SetColorTexture(unpack(UI.color.aqua))

    local heading = UI.Label(page, "GameFontHighlightSmall", UI.color.muted)
    heading:SetPoint("TOPLEFT", 0, -124)
    heading:SetText("LATEST CATCHES")

    local skill = UI.Label(page, "GameFontHighlightSmall", UI.color.aqua)
    skill:SetPoint("TOPRIGHT", 0, -124)

    local empty = UI.Label(page, nil, UI.color.muted)
    empty:SetPoint("TOPLEFT", 0, -148)
    empty:SetText("Nothing yet. Cast a line.")

    local rows = {}
    for i = 1, ROWS do
        local row = UI.Panel(page, 428, 32)
        row:SetPoint("TOPLEFT", 0, -140 - (i - 1) * 36)
        row.button = UI.ItemButton(row, 28)
        row.button:SetPoint("LEFT", 2, 0)
        row.name = UI.Label(row)
        row.name:SetPoint("LEFT", 40, 0)
        row.count = UI.Label(row)
        row.count:SetPoint("RIGHT", -10, 0)
        rows[i] = row
    end

    local status = UI.Label(page, nil, UI.color.muted)
    status:SetPoint("BOTTOMLEFT", 0, 0)

    local worth = UI.Label(page, "GameFontHighlightSmall")
    worth:SetPoint("BOTTOMLEFT", 0, 22)

    local function Worth(label, copper, rate)
        return label .. " " .. ns.Value.Money(copper)
            .. (rate and (" (" .. ns.Value.Money(rate) .. "/hr)") or "")
    end

    local function ShowWorth()
        local stats = Store.Scope()
        local vendor, auction, age = ns.Value.Of(stats.species)
        local timedVendor, timedAuction = ns.Value.Of(stats.timed)
        local text = Worth("Vendor", vendor, ns.Value.PerHour(timedVendor, stats.timedActive))
        if auction then
            text = text .. "    " .. Worth("Auction", auction,
                ns.Value.PerHour(timedAuction or timedVendor, stats.timedActive))
            if age and age > 0 then
                text = text .. "  " .. age .. "d old"
            end
        end
        worth:SetText(text)
    end

    local function ShowMisses()
        local stats = Store.Scope()
        misses:SetText(string.format("Casts %d    Got away %d    Not hooked %d    Other %d",
            stats.casts, stats.escaped, stats.notHooked, ns.OtherMisses(stats)))
    end

    page.Tick = function()
        ShowMisses()
        local gained = Store.Scope().skillUps
        local text = UI.SkillText()
        if gained > 0 and text ~= "" then
            text = text .. "  |cff4ade80+" .. gained .. " gained|r"
        end
        skill:SetText(text)
        status:SetText(UI.LureText() .. "     " .. UI.BagText() .. "     " .. UI.AutoLootText())
    end

    page.Update = function()
        local stats = Store.Scope()
        local rate, landed = Store.PerHour(stats), Store.LandedShare(stats)
        tiles[1].value:SetText(stats.catches)
        tiles[2].value:SetText(rate and string.format("%.0f", rate) or "-")
        tiles[3].value:SetText(landed and string.format("%.0f%%", landed * 100) or "-")
        bar:SetWidth(math.max(1, 428 * (landed or 0)))
        bar:SetShown((landed or 0) > 0)
        local recent = Store.Recent(ROWS)
        empty:SetShown(#recent == 0)
        for i, row in ipairs(rows) do
            local item = recent[i]
            row:SetShown(item ~= nil)
            if item then
                UI.SetItem(row.button, item.link)
                row.name:SetText(item.link .. (item.new and "  |cff4ade80NEW!|r" or ""))
                row.count:SetText(item.count > 1 and ("x" .. item.count) or "")
            end
        end
        ShowWorth()
        page.Tick()
    end
end)
