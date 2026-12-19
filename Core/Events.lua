-- One frame for game events, and a small message bus between the layers.
local _, ns = ...

local listeners = {}
local frame = CreateFrame("Frame")
ns.eventFrame = frame

function ns.On(message, fn)
    listeners[message] = listeners[message] or {}
    table.insert(listeners[message], fn)
end

function ns.Emit(message, ...)
    for _, fn in ipairs(listeners[message] or {}) do
        local ok, problem = pcall(fn, ...)
        if not ok and geterrorhandler then
            geterrorhandler()(problem)
        end
    end
end

function ns.OnGame(event, fn)
    pcall(frame.RegisterEvent, frame, event) -- not every client has every event
    ns.On(event, fn)
end

frame:SetScript("OnEvent", function(_, event, ...)
    ns.Emit(event, ...)
end)

local elapsed = 0
frame:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed >= 1 then
        elapsed = 0
        ns.Emit("TICK")
    end
end)

function ns.Print(text)
    print("|cff38bdf8Tide|r: " .. text)
end
