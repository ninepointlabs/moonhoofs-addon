-- Events, slash command, startup. Loaded last.
--
-- Event gating (from Forever Rogue): EVENTS lists, per game event, the
-- features that need it. Boot.SyncEvents() registers an event only while at
-- least one of those features is on. CORE events stay registered: login,
-- combat end (for "after combat" switches) and the dual spec event. A feature
-- that's off gets no events.
local ADDON, ns = ...

local f = CreateFrame("Frame")
ns.EventFrame = f
local Boot = {}
ns.Boot = Boot

local CORE = "core"
Boot.EVENTS = {
    PLAYER_REGEN_ENABLED = { CORE },
    PLAYER_REGEN_DISABLED = { "buffButton", "formButtons" },
    PLAYER_LEVEL_UP = { "trainer", "buffButton", "formButtons", "cooldowns", "reminders", "consumables" },
    SPELLS_CHANGED = { "buffButton", "formButtons", "cooldowns", "reminders", "formHud" },
    UNIT_AURA = { "buffButton", "reminders" },
    GROUP_ROSTER_UPDATE = { "buffButton" },
    PLAYER_TARGET_CHANGED = { "buffButton" },
    UPDATE_SHAPESHIFT_FORM = { "formHud", "formButtons" },
    UNIT_POWER_UPDATE = { "formButtons" },
    BAG_UPDATE_DELAYED = { "consumables", "reminders" },
    GET_ITEM_INFO_RECEIVED = { "consumables" },
    PLAYER_EQUIPMENT_CHANGED = { "consumables" },
    PLAYER_ENTERING_WORLD = { "buffButton", "formButtons", "cooldowns", "consumables", "reminders" },
    QUEST_TURNED_IN = { "reminders", "questsGuide" },
}
-- Events registered for one unit.
Boot.UNIT_EVENTS = { UNIT_AURA = "player", UNIT_POWER_UPDATE = "player" }

local registered = {}

local function wanted(event)
    for _, key in ipairs(Boot.EVENTS[event]) do
        if key == CORE or ns.Features.On(key) then return true end
    end
    return false
end

function Boot.SyncEvents()
    for event in pairs(Boot.EVENTS) do
        local want = wanted(event)
        if want and not registered[event] then
            local unit = Boot.UNIT_EVENTS[event]
            if unit then pcall(f.RegisterUnitEvent, f, event, unit) else pcall(f.RegisterEvent, f, event) end
            registered[event] = true
        elseif not want and registered[event] then
            pcall(f.UnregisterEvent, f, event)
            registered[event] = nil
        end
    end
end

function Boot.Registered(event) return registered[event] == true end

-- Druid bar and consumables bar (out of combat only).
function ns.RefreshBars()
    if InCombatLockdown() then return end
    pcall(ns.BuffButton.Refresh)
    pcall(ns.FormButtons.Refresh)
    pcall(ns.CooldownCells.Refresh)
    if ns.Features.On("consumables") then pcall(ns.Consumables.QueueScan) end
    pcall(ns.ConsumablesBar.Refresh)
end

-- Reminder toast, throttled; out of combat only (Reminders.Missing checks the rest).
local lastReminder = 0
local function CheckReminders(force)
    if not ns.db or not ns.Features.On("reminders") then return end
    local now = GetTime()
    if not force and now - lastReminder < 60 then return end
    local miss = ns.Reminders.Missing()
    if #miss > 0 then
        lastReminder = now
        local names = {}
        for _, r in ipairs(miss) do table.insert(names, r.label) end
        ns.Toast.Show("Reminder", "Missing: " .. table.concat(names, ", "), miss[1].icon)
    end
end
ns.CheckReminders = CheckReminders

local refreshPending
local function SoftRefresh()
    if refreshPending then return end
    refreshPending = true
    C_Timer.After(0.5, function()
        refreshPending = false
        ns.UI.Refresh()
    end)
end

local buffPending
local function BuffSoon()
    if buffPending or not ns.Features.On("buffButton") then return end
    buffPending = true
    C_Timer.After(0.3, function()
        buffPending = false
        if not InCombatLockdown() then pcall(ns.BuffButton.Update) end
    end)
end

-- What switching a feature does right away (no /reload).
local APPLY = {
    formHud = function() ns.FormHud.Refresh() end,
    buffButton = ns.RefreshBars, formButtons = ns.RefreshBars, cooldowns = ns.RefreshBars,
    consumables = ns.RefreshBars,
    reminders = function() if ns.Features.On("reminders") then CheckReminders(true) end end,
    minimap = function() ns.UI.MinimapButton() end,
}
ns.On("FEATURE_CHANGED", function(key)
    Boot.SyncEvents()
    if APPLY[key] then pcall(APPLY[key]) end
    ns.UI.RefreshNav()
    ns.UI.Refresh()
end)

local function OnLogin()
    if ns.disabled then
        ns.Print(("This addon is for WoW Forever only (needs WOW_PROJECT_ID %d, this client reports %s). It will stay off."):format(
            ns.FOREVER_PROJECT_ID, tostring(WOW_PROJECT_ID)))
        return
    end
    MoonhoofsAddonDB, MoonhoofsAddonCharDB = ns.DB.Init(MoonhoofsAddonDB, MoonhoofsAddonCharDB)
    local _, class = UnitClass("player")
    ns.isDruid = (class == "DRUID")

    ns.UI.MinimapButton()
    ns.UI.RegisterSettings()
    ns.DualSpec.Register(f)
    Boot.SyncEvents()
    ns.RefreshBars()
    ns.FormHud.Refresh()
    ns.db.char.lastLevel = UnitLevel("player")

    if not ns.isDruid then
        ns.Print("You're not a Druid, so the bars and HUD stay off; the window still works for reading.")
        return
    end
    if not ns.DB.HasChosenSpec() then
        C_Timer.After(3, function()
            local lvl = UnitLevel("player") or 1
            if lvl < 10 then
                ns.Print(("Welcome! Talents start at level 10. Pick Balance, Feral or Restoration any time; for leveling the suggestion is %s. (/moonhoof)"):format(ns.RECOMMENDED_LEVELING_SPEC))
            else
                ns.Print("Welcome! Pick Balance, Feral or Restoration so the hints and buff food picks fit. (/moonhoof)")
            end
            ns.UI.ShowPicker()
        end)
    end
    C_Timer.After(5, function() CheckReminders(true) end)
end

-- One handler; each branch also checks its feature (an event can serve several).
local On
local function OnEvent(event, ...)
    On = On or ns.Features.On
    if event == "PLAYER_LEVEL_UP" then
        local level = ...
        if On("trainer") then ns.Training.OnLevelUp(level) end
        ns.db.char.lastLevel = level
        ns.RefreshBars()
        SoftRefresh()
    elseif event == "PLAYER_REGEN_DISABLED" then
        pcall(ns.BuffButton.Update) -- says "in combat"
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.Features.ApplyPending()
        ns.RefreshBars()
        C_Timer.After(2, function() CheckReminders(false) end)
        SoftRefresh()
    elseif event == "SPELLS_CHANGED" then
        ns.RefreshBars()
        ns.FormHud.Refresh()
    elseif event == "UNIT_AURA" or event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_TARGET_CHANGED" then
        BuffSoon()
        if event == "UNIT_AURA" then SoftRefresh() end
    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        pcall(ns.FormHud.Update)
        pcall(ns.FormButtons.Update)
    elseif event == "UNIT_POWER_UPDATE" then
        pcall(ns.FormButtons.Update)
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
        if On("consumables") then ns.Consumables.QueueScan() end
        SoftRefresh()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if On("consumables") then ns.Consumables.QueueScan() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.RefreshBars()
        SoftRefresh()
    elseif event == "QUEST_TURNED_IN" then
        local q = ns.Progress.QuestById((...))
        if q then
            ns.Print("Class quest done: " .. q.name .. ".")
            SoftRefresh()
        end
    end
end

f:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... == ADDON then f:UnregisterEvent("ADDON_LOADED") end
        return
    end
    if event == "PLAYER_LOGIN" then
        OnLogin()
        return
    end
    if ns.disabled or not ns.db then return end
    ns.Fire("WOW_" .. event, ...)
    if Boot.EVENTS[event] then OnEvent(event, ...) end
end)
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")

ns.On("SPEC_CHANGED", function()
    if ns.UI.UpdateMinimap then ns.UI.UpdateMinimap() end
    pcall(ns.FormHud.Update)
    ns.RefreshBars()
end)
ns.On("REMINDERS_CHANGED", function() CheckReminders(true) end)

local function Slash(msg)
    if ns.disabled then
        ns.Print("Disabled: WoW Forever only.")
        return
    end
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local cmd, arg = msg:match("^(%S*)%s*(.*)$")
    local tabs = { home = "home", learn = "learn", specs = "specs", forms = "forms", quests = "quests", buffs = "buffs",
        reagents = "reagents", settings = "settings", options = "settings", config = "settings", features = "features",
        sources = "sources", about = "about", news = "news" }
    if cmd == "" then
        ns.UI.Toggle()
    elseif cmd == "spec" then
        local aliases = { balance = "Balance", bal = "Balance", boomkin = "Balance", moonkin = "Balance", feral = "Feral", cat = "Feral",
            bear = "Feral", resto = "Restoration", restoration = "Restoration", heal = "Restoration" }
        local want = aliases[arg]
        if want then
            ns.DB.SetSpec(want)
            ns.Print("Profile " .. ns.DB.ActiveId() .. " is now " .. want .. ".")
        else
            ns.UI.ShowPicker()
        end
    elseif cmd == "profile" or cmd == "swap" then
        local id = arg ~= "" and arg:upper() or ns.DB.OtherProfileId()
        if ns.DB.SwitchProfile(id) then ns.Print("Switched to profile " .. id .. " (" .. (ns.DB.ActiveSpec() or "no spec") .. ").") end
    elseif cmd == "hud" then
        if arg == "reset" then
            ns.db.char.hud.point = nil
            ns.FormHud.Place()
        else
            ns.Features.Set("formHud", not ns.Features.On("formHud"))
            ns.Print("Form HUD " .. (ns.Features.On("formHud") and "on." or "off."))
        end
    elseif cmd == "bar" then
        if InCombatLockdown() then ns.Print("Out of combat only.") return end
        if arg == "reset" then
            ns.DruidBar.ResetPosition()
            ns.ConsumablesBar.ResetPosition()
            ns.Print("Druid bar and consumables bar moved back to their default spots.")
        else
            ns.UI.Open("settings", "Features")
        end
    elseif cmd == "consumables" then
        if arg == "debug" then
            for _, line in ipairs(ns.Consumables.DebugLines()) do ns.Print(line) end
        elseif arg == "reset" then
            if not InCombatLockdown() then ns.ConsumablesBar.ResetPosition() end
        else
            ns.Features.Set("consumables", not ns.Features.On("consumables"))
            ns.Print("Consumables bar " .. (ns.Features.Shown("consumables") and "on." or "off."))
        end
    elseif cmd == "remind" then
        CheckReminders(true)
    elseif tabs[cmd] then
        ns.UI.Open(tabs[cmd])
    else
        ns.Print("/moonhoof [home|learn|settings] · also: specs forms quests buffs features sources about")
        ns.Print("/moonhoof spec [balance|feral|resto] · profile [A|B] · hud [reset] · bar [reset] · consumables [reset|debug] · remind")
    end
end

SLASH_MOONHOOFSADDON1 = "/moonhoof"
SlashCmdList.MOONHOOFSADDON = Slash
