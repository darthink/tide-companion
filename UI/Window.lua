local _, ns = ...
local UI, Store = ns.UI, ns.Store

local pages = {} -- filled by the page files, in tab order
local window

function UI.AddPage(name, build)
    pages[#pages + 1] = { name = name, build = build }
end

local function Refresh()
    if window and window:IsShown() then
        window.scope.text:SetText(Store.db.settings.scope == "total" and "All time" or "Session")
        window.tabs[window.selected].page.Update()
    end
end

local function Select(index)
    for i, tab in ipairs(window.tabs) do
        tab.page:SetShown(i == index)
        tab.underline:SetShown(i == index)
    end
    window.selected = index
    Refresh()
end

local function Create()
    window = CreateFrame("Frame", "TideCompanionFrame", UIParent)
    window:SetSize(460, 500)
    window:SetFrameStrata("DIALOG")
    UI.Movable(window, "windowPosition", { "CENTER" })
    UI.Fill(window, UI.color.bg)

    local title = UI.Label(window, "GameFontNormalLarge", UI.color.aqua)
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("Tide Companion")

    local close = UI.Button(window, 24, 24, "X", function() window:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -8)

    window.scope = UI.Button(window, 90, 24, "", function()
        Store.Set("scope", Store.db.settings.scope == "total" and "session" or "total")
    end)
    window.scope:SetPoint("TOPRIGHT", -40, -8)

    local line = window:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(unpack(UI.color.line))
    line:SetPoint("TOPLEFT", 16, -72)
    line:SetSize(428, 1)

    window.tabs = {}
    local tabWidth = math.floor((428 - 4 * (#pages - 1)) / #pages)
    for i, entry in ipairs(pages) do
        local tab = UI.Button(window, tabWidth, 26, entry.name, function() Select(i) end)
        tab:SetPoint("TOPLEFT", 16 + (i - 1) * (tabWidth + 4), -44)
        tab.underline = tab:CreateTexture(nil, "ARTWORK")
        tab.underline:SetColorTexture(unpack(UI.color.aqua))
        tab.underline:SetPoint("BOTTOMLEFT")
        tab.underline:SetPoint("BOTTOMRIGHT")
        tab.underline:SetHeight(2)
        tab.page = CreateFrame("Frame", nil, window)
        tab.page:SetPoint("TOPLEFT", 16, -84)
        tab.page:SetPoint("BOTTOMRIGHT", -16, 14)
        entry.build(tab.page)
        window.tabs[i] = tab
    end

    tinsert(UISpecialFrames, "TideCompanionFrame") -- Escape closes it
    window:Hide()
    Select(1)
end

function UI.ToggleWindow()
    if not window then
        Create()
    end
    window:SetShown(not window:IsShown())
    Refresh()
end

ns.On("CHANGED", Refresh)
ns.On("TICK", function()
    if window and window:IsShown() then
        local page = window.tabs[window.selected].page
        if page.Tick then page.Tick() end
    end
end)
