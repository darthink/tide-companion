-- Every call whose shape differs between clients lives here.
local _, ns = ...
local API = {}
ns.API = API

local FISHING_SPELL = 7620

local function Try(fn, ...)
    if not fn then
        return nil
    end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then
        return a, b, c, d, e, f, g
    end
end

local function InstantInfo(item)
    return Try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, item)
end

function API.ItemID(link)
    if type(link) ~= "string" then
        return nil
    end
    local ok, id = pcall(function() return tonumber(link:match("item:(%d+)")) end)
    return ok and id or nil
end

function API.Icon(item)
    local _, _, _, _, icon = InstantInfo(item)
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function API.HasPole()
    local ok, result = pcall(function()
        local id = GetInventoryItemID("player", 16)
        if not id then
            return false
        end
        local _, _, _, _, _, classID, subclassID = InstantInfo(id)
        return classID == 2 and subclassID == 20 -- weapon, fishing pole
    end)
    return ok and result == true
end

-- True when the player's current channel is Fishing, so bandages are not casts.
function API.IsFishingChannel()
    local ok, result = pcall(function()
        local spell = Try(C_Spell and C_Spell.GetSpellName, FISHING_SPELL) or Try(GetSpellInfo, FISHING_SPELL)
        local channel = Try(UnitChannelInfo, "player")
        if spell and channel then
            return channel == spell
        end
        return API.HasPole()
    end)
    return ok and result == true
end

-- Returns state ("on", "off", "nopole", "unavailable") and seconds left.
function API.Lure()
    if not GetWeaponEnchantInfo then
        return "unavailable"
    end
    if not API.HasPole() then
        return "nopole"
    end
    local ok, has, ms = pcall(GetWeaponEnchantInfo)
    if not ok then
        return "unavailable"
    end
    if not has then
        return "off"
    end
    local good, seconds = pcall(function() return math.floor((ms or 0) / 1000) end)
    return "on", good and seconds or nil
end

-- Read only: true, false, or nil if the client does not say.
function API.AutoLoot()
    local value = Try((C_CVar and C_CVar.GetCVar) or GetCVar, "autoLootDefault")
    if value ~= nil then
        return value == "1"
    end
end

local lastSkill

-- Returns rank, maximum and bonus (pole and lure), or nil if unavailable.
function API.FishingSkill()
    local rank, max, bonus = API.ReadFishingSkill()
    if rank then
        lastSkill = { rank, max, bonus }
    elseif lastSkill then
        return unpack(lastSkill) -- the list may be collapsed; use what we last saw
    end
    return rank, max, bonus
end

function API.ReadFishingSkill()
    if GetProfessions and GetProfessionInfo then
        local _, _, _, fishing = Try(GetProfessions)
        if fishing then
            local ok, _, _, rank, max, _, _, _, bonus = pcall(GetProfessionInfo, fishing)
            if ok and type(rank) == "number" then
                return rank, max, bonus
            end
        end
    end
    local wanted = Try(C_Spell and C_Spell.GetSpellName, FISHING_SPELL) or Try(GetSpellInfo, FISHING_SPELL)
    for i = 1, (Try(GetNumSkillLines) or 0) do
        local ok, name, header, _, rank, _, bonus, max = pcall(GetSkillLineInfo, i)
        if ok and not header and name == wanted and type(rank) == "number" then
            return rank, max, bonus
        end
    end
end

-- Vendor price in copper, or nil while the client has not loaded the item.
function API.SellPrice(link)
    local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not get then
        return nil
    end
    local ok, price = pcall(function() return (select(11, get(link))) end)
    return ok and type(price) == "number" and price or nil
end

local function Auctionator1()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end

function API.HasAuctionator()
    local api = Auctionator1()
    return api ~= nil and api.GetAuctionPriceByItemID ~= nil
end

-- Price in copper from Auctionator's last scan, and its age in days.
function API.AuctionPrice(id)
    local api = Auctionator1()
    if not api then
        return nil
    end
    local price = Try(api.GetAuctionPriceByItemID, "TideCompanion", id)
    if type(price) ~= "number" then
        return nil
    end
    local age = Try(api.GetAuctionAgeByItemID, "TideCompanion", id)
    return price, type(age) == "number" and age or nil
end

function API.FreeSlots()
    local get = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
    if not get then
        return nil
    end
    local ok, total = pcall(function()
        local sum = 0
        for bag = 0, 4 do
            local free, family = get(bag)
            if family == 0 or family == nil then
                sum = sum + (free or 0)
            end
        end
        return sum
    end)
    return ok and total or nil
end

API.hasFishingLoot = (IsFishingLoot or (C_Loot and C_Loot.IsFishingLoot)) and true or false

function API.IsFishingLoot()
    return Try(IsFishingLoot or (C_Loot and C_Loot.IsFishingLoot)) and true or false
end

local function Quality(link, fromSlot)
    if type(fromSlot) == "number" and fromSlot >= 0 and fromSlot <= 7 then
        return fromSlot
    end
    local _, _, quality = Try((C_Item and C_Item.GetItemInfo) or GetItemInfo, link)
    return type(quality) == "number" and quality or nil
end

function API.ItemQuality(link)
    return Quality(link, nil)
end

-- Item drops in the open loot window. Coins have no link and are skipped.
function API.LootItems()
    local found = {}
    for slot = 1, (Try(GetNumLootItems) or 0) do
        local link = Try(GetLootSlotLink, slot)
        if API.ItemID(link) then
            local _, _, quantity, _, quality = Try(GetLootSlotInfo, slot)
            found[#found + 1] = {
                link = link,
                count = type(quantity) == "number" and quantity or 1,
                quality = Quality(link, quality),
            }
        end
    end
    return found
end

function API.Place()
    local zone = Try(GetRealZoneText)
    local sub = Try(GetSubZoneText)
    if not zone or zone == "" then
        zone = "Unknown"
    end
    return zone, sub or ""
end

