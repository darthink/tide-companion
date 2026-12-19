-- Adds your catch count to the tooltip of anything you have fished up.
local _, ns = ...
local Store = ns.Store

local function AddLines(tooltip, id)
    local db = Store.db
    if not (db and db.settings.tooltipCounts and id) then
        return
    end
    local info, count = db.info[id], db.total.species[id]
    if not (info and count) then
        return
    end
    local share = db.total.items > 0 and math.min(100, count * 100 / db.total.items) or 0
    tooltip:AddLine(string.format("Fished up %d (%.1f%% of your haul)", count, share), 0.22, 0.74, 0.97)
    local tier, nextTier = ns.UI.Mastery(count)
    if tier then
        tooltip:AddLine(tier.name .. " mastery", tier.color[1], tier.color[2], tier.color[3])
    end
    if nextTier then
        tooltip:AddLine(string.format("%d / %d to %s", count, nextTier.at, nextTier.name), 0.49, 0.61, 0.71)
    end
    if info.zone or info.first then
        tooltip:AddLine("First caught" .. (info.first and (" " .. date("%d %b %Y", info.first)) or "")
            .. (info.zone and (" in " .. info.zone) or ""), 0.49, 0.61, 0.71)
    end
end

ns.On("LOADED", function()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if tooltip == GameTooltip or tooltip == ItemRefTooltip then
                pcall(AddLines, tooltip, data and data.id)
            end
        end)
    elseif GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tooltip)
            pcall(function()
                local _, link = tooltip:GetItem()
                AddLines(tooltip, ns.API.ItemID(link))
            end)
        end)
    end
end)
