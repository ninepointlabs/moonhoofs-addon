-- Features: one on/off switch per feature (Settings > Features).
--
-- A feature that is off is really off: Core/Boot.lua registers only the events
-- an enabled feature needs, its frames are hidden (or never built), its
-- tickers stop, and it adds no reminders. Switching works without /reload.
-- Features that own secure buttons (the buff button, the form buttons, the
-- consumables bar) can only show or hide out of combat (Blizzard rule): a
-- switch flipped in combat is saved and applied when combat ends, and the
-- setting says so.
--
-- Storage: MoonhoofsAddonCharDB.features[key] = true|false (per character).
local _, ns = ...

local F = {}
ns.Features = F

-- Order = the order in Settings > Features.
-- secure: owns secure frames (applies after combat when flipped in combat).
-- default: false = off until you turn it on (everything else starts on).
F.LIST = {
    { key = "formHud", group = "In play", label = "Form HUD",
        desc = "Your mana while you're in Bear or Cat Form, energy and combo points in Cat Form, rage in Bear Form, a warning when you don't have the mana to shift back, and a short hint (Clearcasting, 5 combo points). Shows \"hidden\" when Forever won't say." },
    { key = "buffButton", group = "In play", label = "Buff button (Druid bar)", secure = true,
        desc = "One press casts Mark of the Wild or Thorns on the next one who needs it: you, your group, then your friendly target. It picks a rank that lands. Out of combat only." },
    { key = "formButtons", group = "In play", label = "Form buttons (Druid bar)", secure = true, default = false,
        desc = "One button per form you know, with its mana cost. Off by default: Blizzard's own stance bar already has your forms." },
    { key = "cooldowns", group = "In play", label = "Cooldowns (Druid bar)",
        desc = "Innervate, Rebirth, Barkskin and your other long cooldowns: ready or time left. Never casts." },
    { key = "consumables", group = "Supplies", label = "Consumables bar", secure = true,
        desc = "Eat and drink, potions, healthstone, bandage, buff food, elixir and a weapon stone (Feral) or spell oil (Balance, Restoration): the best one you carry for your level, with counts. Also counts the seeds Rebirth needs." },
    { key = "reminders", group = "Supplies", label = "Reminders",
        desc = "Out of combat only: Mark of the Wild missing, Thorns if you want it, low Rebirth reagents, your next class quest. Quiet when you're dead or on a flight path." },
    { key = "trainer", group = "Leveling", label = "Trainer note at level up",
        desc = "A short note when new Druid spells are waiting at your class trainer." },
    { key = "specsGuide", group = "Learn the Druid", label = "\"Your specs\" guide",
        desc = "Balance, Feral (cat and bear) and Restoration in plain words: the role, how it plays, which weapons to use at which level, and the key buttons." },
    { key = "formsGuide", group = "Learn the Druid", label = "\"Forms\" guide",
        desc = "Every form: what it's for, the level you get it, its class quest, what it costs and what it uses (rage, energy or mana)." },
    { key = "questsGuide", group = "Learn the Druid", label = "Class quests and buffs list",
        desc = "Your Druid class quests by level for your faction (done or not), and Mark of the Wild, Thorns and Rebirth ranks with their reagents." },
    { key = "minimap", group = "Window", label = "Minimap button",
        desc = "Opens the window. /moonhoof always works." },
}
F.BY_KEY = {}
for _, d in ipairs(F.LIST) do F.BY_KEY[d.key] = d end

F.pending = {} -- key -> value waiting for combat to end

local function store()
    return ns.db and ns.db.char and ns.db.char.features
end

-- Is the feature on? Unknown keys are an error (tests catch typos).
function F.On(key)
    assert(F.BY_KEY[key], "unknown feature " .. tostring(key))
    local s = store()
    if not s then return false end
    return s[key] == true
end

-- Defaults for DB.charDefaults.
function F.Defaults()
    local t = {}
    for _, d in ipairs(F.LIST) do t[d.key] = d.default ~= false end
    return t
end

-- Turn a feature on or off. Returns "applied" or "after combat".
function F.Set(key, on)
    assert(F.BY_KEY[key], "unknown feature " .. tostring(key))
    on = on and true or false
    local def = F.BY_KEY[key]
    if def.secure and InCombatLockdown() then
        F.pending[key] = on
        ns.Print(def.label .. ": " .. (on and "on" or "off") .. " after combat (Blizzard only lets buttons change out of combat).")
        return "after combat"
    end
    F.pending[key] = nil
    store()[key] = on
    ns.Fire("FEATURE_CHANGED", key, on)
    return "applied"
end

-- Flipped in combat: apply now (PLAYER_REGEN_ENABLED).
function F.ApplyPending()
    for key, on in pairs(F.pending) do
        F.pending[key] = nil
        store()[key] = on
        ns.Fire("FEATURE_CHANGED", key, on)
    end
end

-- The value Settings should show (the pending one, if any).
function F.Shown(key)
    if F.pending[key] ~= nil then return F.pending[key] end
    return F.On(key)
end

function F.AnyOn(...)
    for i = 1, select("#", ...) do
        if F.On(select(i, ...)) then return true end
    end
    return false
end

-- Every feature on or off (tests, and Settings' "all off" check).
function F.SetAll(on)
    for _, d in ipairs(F.LIST) do F.Set(d.key, on) end
end
