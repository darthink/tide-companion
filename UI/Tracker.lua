local _, ns = ...
local UI, Store = ns.UI, ns.Store

local MIN_WIDTH, BAR_HEIGHT = 240, 8

local tracker

local function Coins(copper)
    if GetCoinTextureString then
        local ok, text = pcall(GetCoinTextureString, copper, 12)
        if ok and text then
            return text
        end
    end
    return ns.Value.Money(copper)
end

local haul = { dirty = true }

local function HaulValue()
    if haul.dirty then
        local vendor, auction = ns.Value.Of(Store.db.session.species)
        haul.value, haul.source, haul.dirty = auction or vendor, auction and "auction" or "vendor", false
    end
    return haul.value, haul.source
end

local function Width(label)
    local width = label:GetStringWidth() or 0
    return width
end

-- Lays the rows out top to bottom, closing the gap left by anything switched off.
local function Update()
    if not tracker then
        return
    end
    local settings = Store.db.settings
    local show = settings.tracker and ns.API.HasPole()
    tracker:SetShown(show)
    if not show then
        return
    end

    -- Locked: clicks pass through, but hovering still works where the client allows.
    if tracker.SetMouseClickEnabled then
        tracker:EnableMouse(true)
        tracker:SetMouseClickEnabled(not settings.locked)
    else
        tracker:EnableMouse(not settings.locked)
    end
    tracker.icon:EnableMouse(not settings.locked)

    local session = Store.db.session
    local last = Store.db.recent[1]
    UI.SetItem(tracker.icon, last and last.link)
    if not last then
        tracker.icon.icon:SetTexture("Interface\\Icons\\Trade_Fishing")
        tracker.icon.icon:Show()
    end
    tracker.icon:SetShown(settings.miniIcon)

    local left = settings.miniIcon and 58 or 10
    local y, widest = -8, 0

    -- Headline: a big catch count, with the rate at the right.
    local rate = settings.miniRate and Store.PerHour(session)
    local catches = settings.miniCatches
    tracker.count:SetShown(catches)
    tracker.unit:SetShown(catches)
    tracker.rate:SetShown(rate and true or false)
    if catches or rate then
        tracker.count:SetText(session.catches)
        tracker.unit:SetText(session.catches == 1 and "catch" or "catches")
        tracker.rate:SetText(rate and string.format("%.0f/hr", rate) or "")
        tracker.count:ClearAllPoints()
        tracker.count:SetPoint("TOPLEFT", left, y)
        tracker.rate:ClearAllPoints()
        tracker.rate:SetPoint("TOPRIGHT", -10, y - 4)
        widest = Width(tracker.count) + Width(tracker.unit) + Width(tracker.rate) + 24
        y = y - 24
    end

    -- Fishing skill as a progress bar.
    local rank, max = ns.API.FishingSkill()
    local skill = settings.miniSkill and rank and type(max) == "number" and max > 0
    tracker.skill:SetShown(skill and true or false)
    if skill then
        tracker.skill:ClearAllPoints()
        tracker.skill:SetPoint("TOPLEFT", left, y - 2)
        tracker.skill.text:SetText(rank .. "/" .. max)
        y = y - 18
    end

    local parts = {}
    local function Add(text)
        if text and text ~= "" then
            parts[#parts + 1] = text
        end
    end
    Add(settings.miniLure and UI.LureText())
    Add(settings.miniBags and UI.BagText())
    Add(settings.miniValue and Coins((HaulValue())))
    local landed = settings.miniLanded and Store.LandedShare(session)
    Add(landed and string.format("%.0f%% landed", landed * 100))
    Add(settings.miniAutoLoot and UI.AutoLootText())
    tracker.footer:SetShown(#parts > 0)
    if #parts > 0 then
        tracker.footer:SetText(table.concat(parts, "    "))
        tracker.footer:ClearAllPoints()
        tracker.footer:SetPoint("TOPLEFT", left, y - 2)
        widest = math.max(widest, Width(tracker.footer))
        y = y - 18
    end

    local width = math.max(settings.miniIcon and MIN_WIDTH or MIN_WIDTH - 48, left + widest + 12)
    tracker:SetSize(width, math.max(settings.miniIcon and 58 or 28, 8 - y))
    if skill then
        local barWidth = width - left - 62 -- leaves room for "300/300"
        tracker.skill:SetSize(barWidth, BAR_HEIGHT)
        tracker.skill.fill:SetWidth(math.max(1, barWidth * math.min(1, rank / max)))
        tracker.skill.fill:SetShown(rank > 0)
    end
end

-- Everything that does not need to be on screen all the time.
local function ShowDetails(self)
    local session = Store.db.session
    local function Line(label, value)
        GameTooltip:AddDoubleLine(label, value, 0.49, 0.61, 0.71, 0.91, 0.96, 0.99)
    end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("This session", 0.22, 0.74, 0.97)
    Line("Catches", session.catches)
    local landed = Store.LandedShare(session)
    Line("Landed", landed and string.format("%.0f%%", landed * 100) or "-")
    Line("Streak", session.streak .. " (best " .. session.bestStreak .. ")")
    local value, source = HaulValue()
    Line("Haul (" .. source .. ")", Coins(value))
    local rank, max, bonus = ns.API.FishingSkill()
    if rank then
        Line("Fishing skill", rank .. (max and ("/" .. max) or ""))
        if type(bonus) == "number" and bonus > 0 then
            Line("Pole and lure bonus", "+" .. bonus)
        end
        Line("Skill points gained", session.skillUps)
    end
    if not Store.db.settings.locked then
        GameTooltip:AddLine("Right-click to open. Drag to move.", 0.49, 0.61, 0.71)
    end
    GameTooltip:Show()
end

local function OnClick(_, button)
    if button == "RightButton" then
        UI.ToggleWindow()
    end
end

ns.On("LOADED", function()
    tracker = CreateFrame("Frame", "TideCompanionTracker", UIParent)
    tracker:SetSize(MIN_WIDTH, 68)
    UI.Movable(tracker, "trackerPosition", { "TOP", 0, -140 }, function()
        return not Store.db.settings.locked
    end)
    UI.Fill(tracker, UI.color.bg)

    local accent = tracker:CreateTexture(nil, "ARTWORK")
    accent:SetColorTexture(unpack(UI.color.aqua))
    accent:SetPoint("TOPLEFT")
    accent:SetPoint("TOPRIGHT")
    accent:SetHeight(2)

    tracker.icon = UI.ItemButton(tracker, 42)
    tracker.icon:SetPoint("LEFT", 8, 0)
    tracker.icon:SetScript("OnMouseUp", OnClick)

    tracker.count = UI.Label(tracker, "GameFontNormalHuge", UI.color.aqua)
    tracker.unit = UI.Label(tracker, "GameFontHighlightSmall", UI.color.muted)
    tracker.unit:SetPoint("BOTTOMLEFT", tracker.count, "BOTTOMRIGHT", 5, 2)
    tracker.rate = UI.Label(tracker)

    tracker.skill = UI.Panel(tracker, 120, BAR_HEIGHT)
    tracker.skill.fill = tracker.skill:CreateTexture(nil, "ARTWORK")
    tracker.skill.fill:SetPoint("TOPLEFT")
    tracker.skill.fill:SetPoint("BOTTOMLEFT")
    tracker.skill.fill:SetColorTexture(unpack(UI.color.aqua))
    tracker.skill.text = UI.Label(tracker.skill, "GameFontHighlightSmall")
    tracker.skill.text:SetPoint("LEFT", tracker.skill, "RIGHT", 8, 0)

    tracker.footer = UI.Label(tracker, "GameFontHighlightSmall", UI.color.muted)

    tracker:SetScript("OnMouseUp", OnClick)
    tracker:SetScript("OnEnter", ShowDetails)
    tracker:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tracker:Hide()
    Update()
end)

ns.On("CHANGED", function()
    haul.dirty = true
    Update()
end)
ns.On("TICK", Update)
