-- SavedVariables and the dual-spec-ready profile model.
--
-- MoonhoofsAddonDB      (account)        minimap position, debug
-- MoonhoofsAddonCharDB  (per character)  feature switches, two spec profiles A/B + active
--                                        pointer, options per feature, bar positions, keys,
--                                        class quests marked done by hand
--
-- Every spec-aware feature asks ns.DB.ActiveSpec(); switching profile (by hand
-- or automatically via Core/DualSpec.lua) fires "SPEC_CHANGED".
local _, ns = ...

local DB = {}
ns.DB = DB

DB.SCHEMA = 1
DB.PROFILE_IDS = { "A", "B" }

local function deepDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then target[k] = {} end
            deepDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end
DB.deepDefaults = deepDefaults

function DB.NewProfile()
    return {
        spec = nil, -- "Balance" | "Feral" | "Restoration"; nil until picked
    }
end

DB.accountDefaults = {
    schema = DB.SCHEMA,
    minimap = { angle = 200 },
    debug = false,
}

DB.charDefaults = {
    schema = DB.SCHEMA,
    active = "A",
    profiles = {},
    autoSwitch = true, -- follow the active talent spec (Core/DualSpec.lua): group 1 = A, group 2 = B
    features = {},     -- filled from ns.Features.Defaults() in DB.Init
    -- Form HUD (UI/FormHud.lua).
    hud = {
        onlyShifted = true,  -- show only while in Bear or Cat Form (or Travel/Aquatic, with low mana)
        hint = true,         -- the one-line hint (Clearcasting, combo points, low mana)
        manaWarn = true,     -- "not enough mana to shift back"
        cpSound = false,     -- a sound at 5 combo points
        point = nil, scale = 1,
    },
    -- Buff button (UI/BuffButton.lua, Modules/Buffs.lua).
    buffs = {
        motwGroup = true,    -- Mark of the Wild on your group too (not only you)
        motwTarget = true,   -- ... and on your friendly target (a player)
        thornsSelf = true,   -- Thorns on you
        thornsGroup = false, -- Thorns on your group (tanks like it; it costs mana)
        warnMinutes = 2,     -- refresh a buff with less time than this left
        key = nil,
    },
    formButtons = { key = nil },
    druidBar = { point = nil },
    -- Cooldowns on the Druid bar (UI/CooldownCells.lua): which spells to watch.
    cooldowns = { show = { Innervate = true, Rebirth = true, Barkskin = true, Tranquility = true, ["Nature's Swiftness"] = true, Dash = true } },
    -- Consumables bar (UI/ConsumablesBar.lua).
    consumables = {
        point = nil, scale = 1, vertical = false, collapsed = false, keepEmpty = false, smallFirst = true,
        locked = false, seeds = true,
        show = { rest = true, health = true, mana = true, healthstone = true, bandage = true, buffFood = true, elixir = true, oil = true },
    },
    reminders = {
        motw = true, thorns = false, reagents = true, classQuests = true,
        seedLow = 2, -- Rebirth reagent below this count counts as low
    },
    questLog = { done = {} }, -- class quests marked done by hand (by key)
    window = { tab = "home" },
    lastLevel = nil,
}

function DB.Init(account, char)
    account, char = account or {}, char or {}
    account = deepDefaults(account, DB.accountDefaults)
    char = deepDefaults(char, DB.charDefaults)
    deepDefaults(char.features, ns.Features.Defaults())
    char.schema = DB.SCHEMA
    for _, id in ipairs(DB.PROFILE_IDS) do
        char.profiles[id] = deepDefaults(char.profiles[id] or {}, DB.NewProfile())
    end
    if not char.profiles[char.active] then char.active = "A" end
    DB.global, DB.char = account, char
    ns.db = { global = account, char = char }
    return account, char
end

function DB.Profile(id)
    return DB.char.profiles[id or DB.char.active]
end

function DB.ActiveId()
    return DB.char.active
end

function DB.ActiveSpec()
    local p = DB.Profile()
    return p and p.spec
end

function DB.HasChosenSpec()
    return DB.ActiveSpec() ~= nil
end

function DB.SetSpec(spec, id)
    assert(ns.Specs[spec], "unknown spec " .. tostring(spec))
    local p = DB.Profile(id)
    local changed = p.spec ~= spec
    p.spec = spec
    if changed and (id == nil or id == DB.char.active) then ns.Fire("SPEC_CHANGED", spec) end
end

function DB.SwitchProfile(id)
    if not DB.char.profiles[id] or DB.char.active == id then return false end
    DB.char.active = id
    ns.Fire("SPEC_CHANGED", DB.ActiveSpec())
    return true
end

function DB.OtherProfileId()
    return DB.char.active == "A" and "B" or "A"
end
