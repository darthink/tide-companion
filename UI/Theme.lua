-- Palette and small widget builders shared by every view.
local _, ns = ...
local UI = {}
ns.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8X8"

UI.color = {
    bg = { 0.043, 0.086, 0.133, 0.95 },
    panel = { 0.071, 0.141, 0.212, 1 },
    line = { 0.133, 0.251, 0.353, 1 },
    aqua = { 0.220, 0.741, 0.973, 1 },
    text = { 0.910, 0.957, 0.988 },
    muted = { 0.490, 0.612, 0.706 },
}

function UI.Fill(parent, color)
    local texture = parent:CreateTexture(nil, "BACKGROUND")
    texture:SetTexture(WHITE)
    texture:SetVertexColor(unpack(color))
    texture:SetAllPoints()
    return texture
end

function UI.Label(parent, font, color)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    text:SetTextColor(unpack(color or UI.color.text))
    return text
end

function UI.Panel(parent, width, height)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetSize(width, height)
    UI.Fill(panel, UI.color.panel)
    return panel
end

function UI.Button(parent, width, height, label, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    UI.Fill(button, UI.color.panel)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)
    button.text = UI.Label(button)
    button.text:SetPoint("CENTER")
    button.text:SetText(label)
    button:SetScript("OnClick", onClick)
    return button
end

function UI.ItemButton(parent, size)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)
    button:SetScript("OnEnter", function(self)
        if not self.link then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

function UI.SetItem(button, link, count)
    button.link = link
    button.icon:SetShown(link ~= nil)
    if link then
        button.icon:SetTexture(ns.API.Icon(link))
    end
    button.count:SetText(count or "")
end

-- A coloured outline; pass nil to UI.SetBorder to hide it.
function UI.SetBorder(frame, color)
    if not frame.border then
        frame.border = {}
        for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
            { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
            local edge = frame:CreateTexture(nil, "OVERLAY")
            edge:SetPoint(side[1])
            edge:SetPoint(side[2])
            if i < 3 then edge:SetHeight(2) else edge:SetWidth(2) end
            frame.border[i] = edge
        end
    end
    for _, edge in ipairs(frame.border) do
        edge:SetShown(color ~= nil)
        if color then
            edge:SetColorTexture(unpack(color))
        end
    end
end

-- Best tier first. Counts are all-time catches of one item.
UI.mastery = {
    { at = 2000, name = "Diamond", color = { 0.74, 0.58, 1, 1 } },
    { at = 1000, name = "Platinum", color = { 0.45, 0.88, 0.82, 1 } },
    { at = 500, name = "Gold", color = { 1, 0.82, 0.1, 1 } },
    { at = 100, name = "Silver", color = { 0.78, 0.82, 0.88, 1 } },
    { at = 50, name = "Bronze", color = { 0.8, 0.5, 0.25, 1 } },
}

-- Returns the tier reached (or nil) and the next one up (or nil).
function UI.Mastery(count)
    local nextTier
    for _, tier in ipairs(UI.mastery) do
        if count >= tier.at then
            return tier, nextTier
        end
        nextTier = tier
    end
    return nil, nextTier
end

local QUALITY = {
    [0] = { 0.62, 0.62, 0.62, 1 }, { 0.85, 0.85, 0.85, 0.7 }, { 0.12, 1, 0, 1 }, { 0, 0.44, 0.87, 1 },
    { 0.64, 0.21, 0.93, 1 }, { 1, 0.5, 0, 1 }, { 0.9, 0.8, 0.5, 1 }, { 0, 0.8, 1, 1 },
}

function UI.QualityColor(quality)
    return type(quality) == "number" and QUALITY[quality] or nil
end

-- A small tier-coloured square in the corner; nil hides it.
function UI.SetPip(frame, color)
    if not frame.pip then
        frame.pip = frame:CreateTexture(nil, "OVERLAY")
        frame.pip:SetPoint("TOPLEFT", 3, -3)
        frame.pip:SetSize(9, 9)
        frame.pipEdge = frame:CreateTexture(nil, "OVERLAY", nil, -1)
        frame.pipEdge:SetPoint("TOPLEFT", frame.pip, -1, 1)
        frame.pipEdge:SetPoint("BOTTOMRIGHT", frame.pip, 1, -1)
        frame.pipEdge:SetColorTexture(0, 0, 0, 0.9)
    end
    frame.pip:SetShown(color ~= nil)
    frame.pipEdge:SetShown(color ~= nil)
    if color then
        frame.pip:SetColorTexture(unpack(color))
    end
end

-- Scrolls a page by rows; returns a function that clamps and reads the offset.
function UI.Scroll(page)
    local offset = 0
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(_, delta)
        offset = math.max(0, offset - delta)
        page.Update()
    end)
    return function(maxOffset)
        offset = math.min(offset, math.max(0, maxOffset))
        return offset
    end
end

function UI.Movable(frame, key, default, canMove)
    local saved = ns.Store.db.settings[key]
    frame:ClearAllPoints()
    if saved then
        frame:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        frame:SetPoint(unpack(default))
    end
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if not canMove or canMove() then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self:SetUserPlaced(false) -- we save the position ourselves
        local point, _, relativePoint, x, y = self:GetPoint()
        ns.Store.db.settings[key] = { point, relativePoint, x, y }
    end)
end

local function Icon(name)
    return "|TInterface\\Icons\\" .. name .. ":14|t "
end

function UI.LureText()
    local state, seconds = ns.API.Lure()
    local icon = Icon("INV_Misc_Orb_03")
    if state == "on" then
        if seconds then
            return icon .. string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
        end
        return icon .. "on"
    elseif state == "off" then
        return icon .. "none"
    elseif state == "nopole" then
        return "No pole"
    end
    return "" -- this client does not report lures
end

-- Empty while auto loot is on, so it only shows when something needs doing.
function UI.AutoLootText()
    if ns.API.AutoLoot() == false then
        return "|cfffbbf24Auto loot off|r"
    end
    return ""
end

-- "1 catch", "2 catches".
function UI.Plural(count, one, many)
    return count .. " " .. (count == 1 and one or many or (one .. "s"))
end

function UI.SkillText()
    local rank, max, bonus = ns.API.FishingSkill()
    if not rank then
        return ""
    end
    local text = "Fishing " .. rank
    if type(max) == "number" and max > 0 then
        text = text .. "/" .. max
    end
    if type(bonus) == "number" and bonus > 0 then
        text = text .. " (+" .. bonus .. ")"
    end
    return text
end

function UI.BagText()
    local free = ns.API.FreeSlots()
    return free and ("|TInterface\\Icons\\INV_Misc_Bag_08:14|t " .. free) or ""
end
