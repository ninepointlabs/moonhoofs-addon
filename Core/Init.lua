-- Moonhoof's Addon: namespace, client guard, Druid check, tiny event bus.
local ADDON, ns = ...

ns.ADDON = ADDON
ns.TITLE = "Moonhoof's Addon"
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "0.1.0"

-- Forever only. WOW_PROJECT_CAMELOT (= 18) is the Forever project id.
ns.FOREVER_PROJECT_ID = WOW_PROJECT_CAMELOT or 18
ns.disabled = (WOW_PROJECT_ID ~= ns.FOREVER_PROJECT_ID)

-- Keybind UI labels for Bindings.xml
BINDING_HEADER_MOONHOOFSADDON = "Moonhoof's Addon"
_G["BINDING_NAME_CLICK MoonhoofsBuffBar_MotW:LeftButton"] = "Smart Mark of the Wild"
_G["BINDING_NAME_CLICK MoonhoofsBuffBar_Thorns:LeftButton"] = "Smart Thorns"

function ns.IsDruid()
    if not UnitClass then return true end
    local ok, _, eng = pcall(UnitClass, "player")
    if not ok or not eng then return true end
    return eng == "DRUID"
end

local listeners = {}
function ns.On(event, fn)
    listeners[event] = listeners[event] or {}
    table.insert(listeners[event], fn)
end

function ns.Fire(event, ...)
    local list = listeners[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok and ns.Debug then
            ns.Debug("listener error for " .. event .. ": " .. tostring(err))
        end
    end
end

function ns.Print(msg)
    print("|cffff7d0aMoonhoof's Addon|r: " .. tostring(msg))
end

function ns.Debug(msg)
    if ns.db and ns.db.global and ns.db.global.debug then
        print("|cff888888[MH debug]|r " .. tostring(msg))
    end
end
