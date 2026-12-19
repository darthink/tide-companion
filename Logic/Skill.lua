-- Counts fishing skill points gained while you play.
local _, ns = ...
local API, Store = ns.API, ns.Store

local last -- not saved, so another character's level is never compared

ns.On("TICK", function()
    if not Store.db then
        return
    end
    local rank = API.FishingSkill()
    if not rank then
        return
    end
    if last and rank > last then
        Store.AddSkill(rank, rank - last)
    end
    last = rank
end)
