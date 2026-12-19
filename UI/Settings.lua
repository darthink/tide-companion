local _, ns = ...
local UI, Store = ns.UI, ns.Store

local ROW = 25
local COLUMN = 214

-- Each section: a heading and its options. Left column first, then right.
local LEFT = {
    { "ALERTS", {
        { "lureReminder", "Lure has run out" },
        { "bagWarning", "Bags nearly full" },
        { "rareAlert", "Rare catches" },
    } },
    { "CHAT AND TOOLTIPS", {
        { "announce", "Print every catch" },
        { "tooltipCounts", "Counts in item tooltips" },
    } },
    { "PRICES", {
        { "useAuctionator", "Use Auctionator prices" },
    } },
}

local RIGHT = {
    { "MINI TRACKER", {
        { "tracker", "Show with a pole equipped" },
        { "locked", "Lock in place" },
    } },
    { "TRACKER SHOWS", {
        { "miniCatches", "Catches" },
        { "miniRate", "Per hour" },
        { "miniSkill", "Fishing level" },
        { "miniLanded", "Landed %" },
        { "miniLure", "Lure time" },
        { "miniBags", "Free bag slots" },
        { "miniIcon", "Last catch icon" },
        { "miniValue", "Haul value" },
        { "miniAutoLoot", "Auto loot off warning" },
    } },
}

UI.AddPage("Settings", function(page)
    local boxes = {}

    local function Heading(text, x, y)
        local label = UI.Label(page, "GameFontHighlightSmall", UI.color.muted)
        label:SetPoint("TOPLEFT", x, y)
        label:SetText(text)
        local line = page:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(unpack(UI.color.line))
        line:SetPoint("TOPLEFT", x, y - 14)
        line:SetSize(COLUMN - 14, 1)
    end

    local function Box(option, x, y)
        local key = option[1]
        local box = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        box:SetSize(24, 24)
        box:SetPoint("TOPLEFT", x, y)
        local text = UI.Label(box)
        text:SetPoint("LEFT", box, "RIGHT", 4, 1)
        text:SetText(option[2])
        box:SetScript("OnClick", function(self)
            Store.Set(key, self:GetChecked() and true or false)
        end)
        boxes[key] = box
    end

    -- Lays sections down a column; returns the y just below the last one.
    local function Column(sections, x)
        local y = 0
        for _, section in ipairs(sections) do
            Heading(section[1], x, y)
            y = y - 20
            for _, option in ipairs(section[2]) do
                Box(option, x - 4, y)
                y = y - ROW
            end
            y = y - 10
        end
        return y
    end

    Column(LEFT, 0)
    Column(RIGHT, COLUMN + 4)

    Heading("DATA", 0, -252)
    local session = UI.Button(page, 100, 26, "Reset session", function() Store.Reset(false) end)
    session:SetPoint("TOPLEFT", 0, -276)

    local armed = false
    local all
    all = UI.Button(page, 104, 26, "Reset all", function()
        if armed then
            Store.Reset(true)
        end
        armed = not armed
        all.text:SetText(armed and "Click to confirm" or "Reset all")
    end)
    all:SetPoint("LEFT", session, "RIGHT", 6, 0)
    page:SetScript("OnHide", function()
        armed = false
        all.text:SetText("Reset all")
    end)

    page.Update = function()
        for key, box in pairs(boxes) do
            box:SetChecked(Store.db.settings[key])
        end
    end
end)
