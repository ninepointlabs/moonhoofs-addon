-- Event frame, login init, and slash commands (/moonhoof, /moonhoofs, /druid).
local _, ns = ...

local f = CreateFrame("Frame")
local EVENTS = {
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED",
    "UNIT_AURA",
    "UNIT_POWER_UPDATE",
    "GROUP_ROSTER_UPDATE",
    "PLAYER_TARGET_CHANGED",
    "UPDATE_MOUSEOVER_UNIT",
    "NAME_PLATE_UNIT_ADDED",
    "NAME_PLATE_UNIT_REMOVED",
    "SPELLS_CHANGED",
    "PLAYER_LEVEL_UP",
    "UPDATE_BINDINGS",
}
for _, e in ipairs(EVENTS) do pcall(f.RegisterEvent, f, e) end

f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ns.ADDON then
        if ns.disabled then
            ns.Print("Disabled — this addon is for WoW Forever only.")
            return
        end
        MoonhoofsAddonDB = MoonhoofsAddonDB or {}
        MoonhoofsAddonCharDB = MoonhoofsAddonCharDB or {}
        ns.DB.Init(MoonhoofsAddonDB, MoonhoofsAddonCharDB)
        return
    end
    if ns.disabled or not ns.db then return end
    if not ns.IsDruid() then return end

    if event == "PLAYER_LOGIN" then
        ns.BuffBar.Refresh()
        ns.Print("Loaded v" .. ns.VERSION .. ". Type /moonhoof for commands.")
    elseif event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
        ns.BuffBar.Refresh()
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.Fire("WOW_PLAYER_REGEN_ENABLED")
    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.Fire("WOW_PLAYER_REGEN_DISABLED")
    elseif event == "UNIT_POWER_UPDATE" then
        if arg1 == "player" then ns.BuffBar.Update() end
    elseif event == "UNIT_AURA"
        or event == "GROUP_ROSTER_UPDATE"
        or event == "PLAYER_TARGET_CHANGED"
        or event == "UPDATE_MOUSEOVER_UNIT"
        or event == "NAME_PLATE_UNIT_ADDED"
        or event == "NAME_PLATE_UNIT_REMOVED"
        or event == "UPDATE_BINDINGS" then
        ns.BuffBar.Update()
    end
end)

local function describePlan(plan)
    if not plan then return "unavailable" end
    if plan.action == "self" then return "You (expired/missing)" end
    if plan.action == "ally" then return (plan.fullName or plan.unitName or plan.unit) .. " (" .. plan.unit .. ")" end
    if plan.action == "driveby" then return "Drive-by (/targetfriendplayer)" end
    if plan.action == "idle" then
        local oor = (plan.outOfRange and plan.outOfRange > 0) and (", " .. plan.outOfRange .. " out of range") or ""
        return "Active on you (no ally in range" .. oor .. ")"
    end
    if plan.action == "unlearned" then return "Not learned yet (Lv " .. plan.spec.minLevel .. ")" end
    return "Hidden (combat/secret)"
end

local function handleButtonCmd(which, rest)
    local sub, arg = rest:match("^(%S+)%s*(.*)$")
    sub = sub and sub:lower() or ""
    arg = arg and arg:match("^%s*(.-)%s*$") or ""

    if sub == "" or sub == "toggle" then
        ns.db.char[which].enabled = not ns.db.char[which].enabled
        ns.BuffBar.Refresh()
        ns.Print(ns.Buffs.SPELLS[which].spell .. " button " .. (ns.db.char[which].enabled and "shown" or "hidden") .. ".")
    elseif sub == "shift" or sub == "ctrl" or sub == "alt" then
        ns.db.char[which].mod = sub
        ns.BuffBar.UpdateButton(which)
        ns.Print(ns.Buffs.SPELLS[which].spell .. " self-refresh modifier set to " .. sub .. ".")
    elseif sub == "clear" then
        if ns.BuffBar.SetKey(which, nil) then
            ns.Print(ns.Buffs.SPELLS[which].spell .. " keybind cleared.")
        end
    elseif sub == "key" then
        if arg == "" or arg:lower() == "clear" or arg:lower() == "none" then
            if ns.BuffBar.SetKey(which, nil) then
                ns.Print(ns.Buffs.SPELLS[which].spell .. " keybind cleared.")
            end
        else
            if ns.BuffBar.SetKey(which, arg) then
                ns.Print(ns.Buffs.SPELLS[which].spell .. " bound to " .. ns.db.char[which].key .. ".")
            end
        end
    else
        if ns.BuffBar.SetKey(which, rest) then
            ns.Print(ns.Buffs.SPELLS[which].spell .. " bound to " .. ns.db.char[which].key .. ".")
        end
    end
end

local function handleSlash(msg)
    if ns.disabled then
        ns.Print("Disabled — this addon is for WoW Forever only.")
        return
    end
    if not ns.db then return end
    if not ns.IsDruid() then
        ns.Print("Moonhoof's Addon is for Druids.")
        return
    end

    local raw = tostring(msg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = raw:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""
    rest = rest and rest:match("^%s*(.-)%s*$") or ""

    if cmd == "" or cmd == "status" then
        ns.BuffBar.Update()
        ns.Print("Mark of the Wild -> " .. describePlan(ns.Buffs.Plan("motw")))
        ns.Print("Thorns -> " .. describePlan(ns.Buffs.Plan("thorns")))
        ns.Print("Commands: show|hide|toggle · lock|unlock · reset · driveby · pets · refresh <sec> · motw|thorns [toggle|key <K>|clear|shift|ctrl|alt] · debug")
    elseif cmd == "show" then
        ns.db.char.buffBar.enabled = true
        ns.BuffBar.Refresh()
        ns.Print("Buff bar shown.")
    elseif cmd == "hide" then
        ns.db.char.buffBar.enabled = false
        ns.BuffBar.Refresh()
        ns.Print("Buff bar hidden.")
    elseif cmd == "toggle" then
        ns.db.char.buffBar.enabled = not ns.db.char.buffBar.enabled
        ns.BuffBar.Refresh()
        ns.Print("Buff bar " .. (ns.db.char.buffBar.enabled and "shown" or "hidden") .. ".")
    elseif cmd == "lock" then
        ns.db.char.buffBar.locked = true
        ns.Print("Buff bar locked.")
    elseif cmd == "unlock" then
        ns.db.char.buffBar.locked = false
        ns.Print("Buff bar unlocked. Drag the top handle to move.")
    elseif cmd == "reset" then
        ns.BuffBar.ResetPosition()
        ns.Print("Buff bar reset to default position.")
    elseif cmd == "driveby" then
        ns.db.char.buffBar.driveby = not ns.db.char.buffBar.driveby
        ns.BuffBar.Update()
        ns.Print("Solo drive-by fallback " .. (ns.db.char.buffBar.driveby and "enabled" or "disabled") .. ".")
    elseif cmd == "pets" then
        ns.db.char.buffBar.includePets = not ns.db.char.buffBar.includePets
        ns.BuffBar.Update()
        ns.Print("Friendly pet buffing " .. (ns.db.char.buffBar.includePets and "enabled" or "disabled") .. ".")
    elseif cmd == "refresh" then
        local n = tonumber(rest)
        if n and n >= 0 and n <= 1800 then
            ns.db.char.buffBar.refreshSeconds = math.floor(n)
            ns.BuffBar.Update()
            ns.Print("Refresh threshold set to " .. ns.db.char.buffBar.refreshSeconds .. "s.")
        else
            ns.Print("Current refresh threshold: " .. tostring(ns.db.char.buffBar.refreshSeconds) .. "s. Usage: /moonhoof refresh <0-1800>")
        end
    elseif cmd == "motw" or cmd == "thorns" then
        handleButtonCmd(cmd, rest)
    elseif cmd == "debug" then
        ns.db.global.debug = not ns.db.global.debug
        ns.Print("Debug logging " .. (ns.db.global.debug and "on" or "off") .. ".")
    else
        ns.Print("Commands: status · show|hide|toggle · lock|unlock · reset · driveby · pets · refresh <0-1800> · motw|thorns [toggle|key <K>|clear|shift|ctrl|alt] · debug")
    end
end

SLASH_MOONHOOFSADDON1 = "/moonhoof"
SLASH_MOONHOOFSADDON2 = "/moonhoofs"
SLASH_MOONHOOFSADDON3 = "/druid"
SlashCmdList.MOONHOOFSADDON = handleSlash
