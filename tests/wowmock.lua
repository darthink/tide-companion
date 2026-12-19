-- A minimal stand-in for the WoW API.
local function widget()
    local w = { scripts = {}, shown = true }
    return setmetatable(w, { __index = function(_, k)
        if type(k) ~= "string" or not k:match("^%u") then return nil end
        return function(self, a, b)
            if k == "SetScript" then self.scripts[a] = b
            elseif k == "RegisterEvent" then return
            elseif k == "Show" then self.shown = true
            elseif k == "Hide" then self.shown = false
            elseif k == "SetShown" then self.shown = a and true or false
            elseif k == "IsShown" then return self.shown
            elseif k == "CreateTexture" or k == "CreateFontString" then return widget()
            elseif k == "SetText" then self.value = a
            elseif k == "GetChecked" then return true
            elseif k == "GetPoint" then return "CENTER", nil, "CENTER", 0, 0
            end
        end
    end })
end

frames = {}
function CreateFrame() local f = widget(); frames[#frames + 1] = f; return f end
UIParent, GameTooltip = widget(), widget()
UISpecialFrames, SlashCmdList, tinsert, date = {}, {}, table.insert, os.date
now = 1000
function GetServerTime() return now end
function GetTime() return now end
zoneName, subName = "Durotar", "Razor Hill"
function GetRealZoneText() return zoneName end
function GetSubZoneText() return subName end
function GetGameTime() return 14, 0 end
function GetInventoryItemID() return 6256 end
function GetItemInfoInstant() return 1, "", "", "", 134400, 2, 20 end
function GetSpellInfo() return "Fishing" end
channel = "Fishing"
function UnitChannelInfo() return channel end
lure = false
function GetWeaponEnchantInfo() return lure, 60000 end
C_Container = { GetContainerNumFreeSlots = function() return 3, 0 end }
function IsFishingLoot() return true end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "|Hitem:6289::::|h[Snapper]|h" end
quality = 3
function GetLootSlotInfo() return 1, "Snapper", 2, nil, quality end
ERR_FISH_ESCAPED, ERR_FISH_NOT_HOOKED = "away", "none"

function fire(event, ...)
    for _, f in ipairs(frames) do
        if f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

function tick()
    for _, f in ipairs(frames) do
        if f.scripts.OnUpdate then f.scripts.OnUpdate(f, 2) end
    end
end

function cast(seconds)
    fire("UNIT_SPELLCAST_CHANNEL_START", "player")
    now = now + (seconds or 20)
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
end

function loot()
    fire("LOOT_READY"); fire("LOOT_OPENED"); fire("LOOT_CLOSED")
end
