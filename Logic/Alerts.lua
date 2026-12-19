local _, ns = ...
local API, Store = ns.API, ns.Store

local LOW_BAGS = 2
local hadLure, bagsWereLow = false, false

local function Alert(text)
    ns.Print(text)
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    end
end

ns.On("TICK", function()
    local settings = Store.db and Store.db.settings
    if not settings then
        return
    end
    local state = API.Lure()
    if state == "on" then
        hadLure = true
    else
        -- Swapping the pole out is not an expiry.
        if state == "off" and hadLure and settings.lureReminder then
            Alert("Your fishing lure has run out")
        end
        hadLure = false
    end

    local free = API.FreeSlots()
    local low = free ~= nil and free <= LOW_BAGS and API.HasPole()
    if low and not bagsWereLow and settings.bagWarning then
        Alert("Bags nearly full: " .. free .. " slots left")
    end
    bagsWereLow = low
end)

ns.On("CAUGHT", function(items)
    local settings = Store.db.settings
    for _, item in ipairs(items) do
        if settings.rareAlert and item.quality and item.quality >= 3 then
            Alert("Rare catch! " .. item.link)
        end
        if item.isNew then
            ns.Print("new catch for your log: " .. item.link)
        elseif settings.announce then
            ns.Print("caught " .. item.link .. (item.count > 1 and (" x" .. item.count) or ""))
        end
    end
end)
