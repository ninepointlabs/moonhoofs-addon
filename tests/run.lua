-- Headless tests. Run from the repo root:  lua5.1 tests/run.lua
package.path = "./tests/?.lua;" .. package.path
local M = require("wow_mock")
M.Install()
local S = M.state

local passed, failed = 0, 0
local function reset()
    S.combat, S.secretMode, S.secretOwnAuras, S.secretCooldowns, S.secretCosts, S.secretForm = false, false, false, false, false, false
    M.RemoveSecrets()
end
local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then passed = passed + 1 else
        failed = failed + 1
        io.stderr:write("FAIL " .. name .. ": " .. tostring(err) .. "\n")
    end
    reset()
end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. " expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
local function truthy(v, msg) if not v then error(msg or "expected truthy", 2) end end
local function textHas(pattern)
    for _, t in ipairs(M.texts) do if t:find(pattern, 1, true) then return true end end
    return false
end
local function readFile(p) local f = assert(io.open(p)) local s = f:read("*a") f:close() return s end

local ns = M.LoadAddon("MoonhoofsAddon_Forever.toc", ".")

-- Spell names -> ids for the mock (the research's ids; extras get fake ones).
S.spellNames = {}
local nextId = 900000
local function idFor(name)
    local id = ns.Progress.SpellId(name)
    if not id then nextId = nextId + 1 id = nextId end
    S.spellNames[id] = name
    return id
end
local function know(...)
    for _, name in ipairs({ ... }) do
        S.known[idFor(name)] = true
        S.knownNames[name] = true
    end
end
local function forget() S.known, S.knownNames = {}, {} end
-- Shapeshift: put the forms you know on the stance bar and pick one (0 = caster).
local function setForms(list, active)
    S.forms = {}
    for i, name in ipairs(list) do S.forms[i] = idFor(name) end
    S.form = 0
    for i, name in ipairs(list) do if name == active then S.form = i end end
end

local function shippedFiles()
    local out = {}
    for line in readFile("MoonhoofsAddon.toc"):gmatch("[^\n]+") do
        if not line:match("^##") and line:match("%S") then table.insert(out, (line:gsub("\\", "/"))) end
    end
    return out
end

local function renderAll(label)
    for _, key in ipairs(ns.PanelOrder) do
        M.texts = {}
        ns.UI.Open(key)
        for _, t in ipairs(M.texts) do
            if t:find("This panel hit an error", 1, true) then error(label .. "/" .. key .. ": " .. t) end
        end
    end
end
local SUBS = { settings = { "Features", "Specs", "About the data", "About" }, learn = { "Your specs", "Forms", "Class quests", "Buffs & reagents" } }
local function renderSubs(label)
    for key, list in pairs(SUBS) do
        for _, sub in ipairs(list) do
            M.texts = {}
            ns.UI.Open(key, sub)
            for _, t in ipairs(M.texts) do
                if t:find("This panel hit an error", 1, true) then error(label .. "/" .. key .. "/" .. sub .. ": " .. t) end
            end
        end
    end
    ns.UI.Open("home")
end

-- ---------------------------------------------------------------------------
-- Files and data

test("toc files match and list real files", function()
    local a, b = readFile("MoonhoofsAddon.toc"), readFile("MoonhoofsAddon_Forever.toc")
    eq(a, b)
    for _, want in ipairs({ "## Interface: 16001", "## Title: Moonhoof's Addon", "## Version: @project-version@", "## Category: Class",
        "## AddonCompartmentFunc: MoonhoofsAddon_OnCompartmentClick", "## SavedVariables: MoonhoofsAddonDB",
        "## SavedVariablesPerCharacter: MoonhoofsAddonCharDB" }) do
        truthy(a:find(want, 1, true), want)
    end
    for _, f in ipairs(shippedFiles()) do truthy(io.open(f), "missing " .. f) end
    eq(io.open("Bindings.xml"), nil, "no Bindings.xml")
end)

test("no leftover sibling code; no em dashes or emoji in shipped files", function()
    for _, f in ipairs(shippedFiles()) do
        local s = readFile(f)
        truthy(not s:find("\226\128\148", 1, true), f .. " has an em dash")
        truthy(not s:find("\240\159", 1, true), f .. " has an emoji")
        if not f:match("^Data/") then
            for _, bad in ipairs({ "totem", "Totem", "imbue", "Imbue", "Poison button", "Pick Pocket", "isRogue", "isShaman", "\"/tazu", "\"/frogue",
                "ForeverRogue", "TazusAddon", "Tazus", "Reincarnation", "Ankh" }) do
                truthy(not s:find(bad, 1, true), f .. " mentions " .. bad)
            end
        end
    end
end)

test("generated data present and cited", function()
    eq(ns.Data.Meta.toc_interface, 16001)
    eq(ns.Data.Meta.class, "Druid")
    truthy(#ns.Data.Spells >= 40, "spells")
    for _, n in ipairs({ "Wrath", "Moonfire", "Healing Touch", "Rejuvenation", "Mark of the Wild", "Thorns", "Rebirth", "Innervate",
        "Teleport: Moonglade", "Claw", "Rip", "Ferocious Bite", "Maul", "Swipe" }) do
        truthy(ns.Progress.SpellRecord(n), "spell " .. n)
    end
    local forms = {}
    for _, f in ipairs(ns.Data.Forms) do forms[f.name] = f end
    for _, n in ipairs({ "Bear Form", "Aquatic Form", "Cat Form", "Travel Form", "Dire Bear Form", "Moonkin Form" }) do truthy(forms[n], "form " .. n) end
    eq(forms["Bear Form"].level, 10)
    eq(forms["Cat Form"].level, 20)
    eq(#ns.Data.Specs, 4, "Balance, Feral cat, Feral bear, Restoration")
    for _, s in ipairs(ns.Data.Specs) do
        truthy(ns.Specs[s.name] or ns.Specs[s.name:match("^(%a+)")], "spec name " .. tostring(s.name))
        truthy(#(s.plays or {}) >= 2 and #(s.buttons or {}) >= 3, "spec text " .. s.name)
    end
    truthy(#ns.Data.Quests >= 4, "quests")
    local seeds = 0
    for _, r in ipairs(ns.Data.Reagents) do if r["for"] == "Rebirth" then seeds = seeds + 1 end end
    eq(seeds, 5, "five Rebirth seeds")
    for _, list in ipairs({ ns.Data.Spells, ns.Data.Forms, ns.Data.Quests, ns.Data.Reagents, ns.Data.Specs, ns.Data.FormTips }) do
        for _, r in ipairs(list) do truthy(r.source_url and r.checked, "source on " .. tostring(r.name or r.item or r.text)) end
    end
    truthy(#ns.Data.Conflicts >= 5 and #ns.Data.Gaps >= 3, "conflicts and gaps listed")
end)

test("features: defaults, unknown keys refused", function()
    local d = ns.Features.Defaults()
    for _, f in ipairs(ns.Features.LIST) do
        if f.key == "formButtons" then eq(d[f.key], false, "form buttons off by default") else eq(d[f.key], true, f.key .. " on by default") end
        truthy(f.desc and f.desc ~= "", "description " .. f.key)
    end
    truthy(not pcall(ns.Features.On, "nope"), "unknown key errors")
end)

-- ---------------------------------------------------------------------------
-- Login: Moonhoof, level 1 Tauren, no spec yet.

S.level = 1
know("Wrath", "Healing Touch", "Mark of the Wild")
M.Fire("ADDON_LOADED", "MoonhoofsAddon")
M.Fire("PLAYER_LOGIN")

test("login as a level 1 Tauren Druid", function()
    truthy(ns.db and ns.isDruid, "db and class")
    eq(ns.DB.ActiveSpec(), nil)
    truthy(ns.Boot.Registered("PLAYER_REGEN_ENABLED"), "core event")
    truthy(ns.Boot.Registered("UPDATE_SHAPESHIFT_FORM"), "form event (Form HUD on)")
    truthy(_G.SlashCmdList.MOONHOOFSADDON, "slash command")
    M.RunTimers()
    renderAll("level 1 no spec")
    renderSubs("level 1 no spec")
end)

for _, spec in ipairs({ "Balance", "Feral", "Restoration" }) do
    for _, lvl in ipairs({ 1, 10, 24, 40, 60 }) do
        test("render every screen: " .. spec .. " level " .. lvl, function()
            S.level = lvl
            ns.DB.SetSpec(spec)
            renderAll(spec .. lvl)
            renderSubs(spec .. lvl)
        end)
    end
end
S.level = 24

test("Night Elf (Alliance) sees Alliance quests, not Horde ones", function()
    S.race, S.faction = "NightElf", "Alliance"
    local list = ns.Progress.ClassQuests(ns.Progress.PlayerRace(), "Alliance")
    truthy(#list >= 3, "alliance quests")
    for _, q in ipairs(list) do truthy(q.faction ~= "Horde", q.name .. " is Horde-only") end
    renderSubs("night elf")
    S.race, S.faction = "Tauren", "Horde"
    local h = ns.Progress.ClassQuests("Tauren", "Horde")
    for _, q in ipairs(h) do truthy(q.faction ~= "Alliance", q.name .. " is Alliance-only") end
end)

test("class quest marked done by hand", function()
    local list = ns.Progress.ClassQuests("Tauren", "Horde")
    local q = list[1]
    ns.Progress.SetClassQuestDone(q.key, true)
    eq(ns.Progress.IsClassQuestDone(q), true)
    ns.Progress.SetClassQuestDone(q.key, false)
    truthy(ns.Progress.IsClassQuestDone(q) ~= true, "unmarked")
end)

-- ---------------------------------------------------------------------------
-- Buff button

test("rank that lands: RankFor", function()
    local lv = { 1, 10, 20, 30, 40, 50, 60 }
    eq(ns.Buffs.RankFor(lv, 40, nil), nil, "self: highest by name")
    eq(ns.Buffs.RankFor(lv, 40, 40), nil, "same level: highest")
    eq(ns.Buffs.RankFor(lv, 40, 12), 3, "level 12 target gets rank 3 (20)")
    eq(ns.Buffs.RankFor(lv, 40, 1), 2, "level 1 target gets rank 2 (10)")
    eq(ns.Buffs.CastName("Mark of the Wild", 3), "Mark of the Wild(Rank 3)")
end)

test("buff button: you first, then group, then target; ranks; Thorns", function()
    forget()
    S.level = 40
    know("Mark of the Wild", "Thorns")
    S.auras = {}
    S.units = { party1 = { guid = "P1", name = "Ruk", player = true, friend = true, level = 12, buffs = {} } }
    ns.RefreshBars()
    local q = ns.Buffs.Queue()
    eq(q[1].unit, "player")
    eq(q[1].key, "motw")
    eq(q[2].key, "thorns", "Thorns on me next")
    eq(q[3].unit, "party1")
    eq(q[3].cast, "Mark of the Wild(Rank 3)", "rank for a level 12")
    eq(ns.Buffs.MacroText(q[1]), "/cast [@player] Mark of the Wild")
    eq(ns.Buffs.MacroText(q[3]), "/cast [@party1,help,nodead] Mark of the Wild(Rank 3)")
    local btn = _G.MoonhoofsBuffButton
    truthy(btn, "button built")
    eq(btn:GetAttribute("type"), "macro")
    eq(btn:GetAttribute("macrotext"), "/cast [@player] Mark of the Wild")
    -- buffed: next is Thorns; Gift of the Wild counts as Mark
    S.auras["Gift of the Wild"] = { expirationTime = 1000 + 3000 }
    ns.BuffButton.Update()
    eq(ns.BuffButton.Current().key, "thorns")
    S.auras["Thorns"] = { expirationTime = 1000 + 30 }
    ns.BuffButton.Update()
    eq(ns.BuffButton.Current().key, "thorns", "running out (under 2 min) counts")
    S.auras["Thorns"] = { expirationTime = 1000 + 600 }
    ns.BuffButton.Update()
    eq(ns.BuffButton.Current().unit, "party1")
    S.units.party1.buffs["Mark of the Wild"] = true
    ns.BuffButton.Update()
    eq(ns.BuffButton.Current(), nil, "all buffed")
    eq(btn:GetAttribute("macrotext"), nil, "button disarmed")
    S.units = {}
    S.auras = {}
end)

test("buff button: frozen in combat, nothing read when auras are hidden", function()
    S.auras = {}
    ns.BuffButton.Update()
    local before = _G.MoonhoofsBuffButton:GetAttribute("macrotext")
    truthy(before, "armed")
    S.combat = true
    S.auras["Mark of the Wild"] = true
    ns.BuffButton.Update()
    eq(_G.MoonhoofsBuffButton:GetAttribute("macrotext"), before, "unchanged in combat")
    S.combat = false
    M.InstallSecrets()
    S.secretMode, S.secretOwnAuras = true, true
    S.auras = {}
    local q = ns.Buffs.Queue()
    eq(#q, 0, "hidden auras: never guess")
end)

-- ---------------------------------------------------------------------------
-- Form HUD

test("Form HUD: mana, energy, combo points, shifts left in Cat Form", function()
    forget()
    S.level = 24
    know("Bear Form", "Cat Form", "Claw", "Rip", "Mark of the Wild")
    S.costs = { ["Bear Form"] = 220, ["Cat Form"] = 220 }
    S.mana, S.manaMax, S.energy = 500, 1000, 60
    setForms({ "Bear Form", "Cat Form" }, "Cat Form")
    rawset(_G, "GetComboPoints", function() return 5 end)
    eq(ns.Druid.Form(), "cat")
    eq(ns.Druid.ComboPoints(), 5)
    ns.FormHud.Refresh()
    M.texts = {}
    ns.FormHud.Update()
    local hud = ns.FormHud.Frame()
    truthy(hud:IsShown(), "shown in Cat Form")
    truthy(textHas("Mana 500 / 1000"), "mana text")
    truthy(textHas("Energy 60 / 100"), "energy text")
    truthy(textHas("Shifts left: Bear 2 · Cat 2"), "shifts left")
    truthy(textHas("5 combo points"), "finisher hint")
    -- caster form hides it (only while shifted)
    setForms({ "Bear Form", "Cat Form" }, nil)
    ns.FormHud.Update()
    truthy(not hud:IsShown(), "hidden in caster form")
    rawset(_G, "GetComboPoints", nil)
end)

test("Form HUD: can't afford to shift back", function()
    S.mana = 150
    setForms({ "Bear Form", "Cat Form" }, "Bear Form")
    M.texts = {}
    ns.FormHud.Update()
    truthy(textHas("Not enough mana to shift back into Bear Form (220 needed, you have 150)"), "warning")
    S.mana = 500
end)

test("Form HUD: hidden values say hidden, never guess", function()
    M.InstallSecrets()
    S.secretMode, S.secretOwnAuras = true, true
    setForms({ "Bear Form", "Cat Form" }, "Cat Form")
    M.texts = {}
    ns.FormHud.Update()
    truthy(textHas("Mana |cffa3a3b8hidden|r") or textHas("hidden"), "mana hidden")
    truthy(textHas("Shifts left: "), "shifts line")
    truthy(not textHas("Not enough mana"), "no warning from hidden numbers")
end)

-- ---------------------------------------------------------------------------
-- Consumables

local function link(id, name) return ("|cffffffff|Hitem:%d::::::::|h[%s]|h|r"):format(id, name) end
test("consumables: classify, best for level, Feral stone vs caster oil", function()
    local C = ns.Consumables
    eq(C.Classify({ id = 858, name = "Lesser Healing Potion" }), "health")
    eq(C.Classify({ id = 6948, name = "Hearthstone" }), nil)
    eq(C.Classify({ id = 1, name = "Odd Bread", classID = 0, lines = { "Odd Bread", "Use: Restores 243 health over 21 sec." } }), "food")
    eq(C.Classify({ id = 2, name = "Raw Meat", classID = 0 }), nil)
    local list = { { bag = 0, slot = 1, tier = 2, minLevel = 3, count = 5 }, { bag = 0, slot = 2, tier = 4, minLevel = 25, count = 5 } }
    eq(C.BestOf(list, 10).slot, 1, "level 10 can't use the level 25 one")
    eq(C.BestOf(list, 30).slot, 2)
    local items = { { bag = 0, slot = 1, weapon = { kind = "spell", tier = 1 } }, { bag = 0, slot = 2, weapon = { kind = "blunt", tier = 1 } } }
    eq(C.BestWeaponItem(items, { subclass = 10 }, { spec = "Feral" }).slot, 2, "Feral on a staff: weightstone")
    eq(C.BestWeaponItem(items, { subclass = 10 }, { spec = "Restoration" }).slot, 1, "Resto: spell oil")
    eq(C.BestWeaponItem({ items[1] }, { subclass = 10 }, { spec = "Feral" }), nil, "no oil for Feral")
    eq(C.BestWeaponItem(items, nil, { spec = "Feral" }), nil, "no weapon")
end)

test("consumables bar from mocked bags, with the Rebirth seed count", function()
    forget()
    S.level = 30
    know("Rebirth")
    S.itemInfo[858] = { name = "Lesser Healing Potion", minLevel = 3 }
    S.itemInfo[159] = { name = "Refreshing Spring Water", minLevel = 1 }
    S.bagSlots = { [0] = { link(858, "Lesser Healing Potion"), link(159, "Refreshing Spring Water") } }
    S.bagStacks = { [link(858, "Lesser Healing Potion")] = 3, [link(159, "Refreshing Spring Water")] = 10 }
    S.bags = { [17035] = 4 } -- Stranglethorn Seed (rank 2 at 30)
    ns.Consumables.Scan()
    ns.ConsumablesBar.Refresh()
    eq(ns.ConsumablesBar.Pick("health").itemID, 858)
    eq(_G.MoonhoofsConsumablesBar_health:GetAttribute("macrotext"), "/use 0 1")
    eq(_G.MoonhoofsConsumablesBar_rest:GetAttribute("macrotext2"), "/use 0 2", "right-click drinks")
    local seed = ns.ConsumablesBar.Seed()
    eq(seed and seed.id, 17035, "rank 2 seed at 30")
    truthy(ns.ConsumablesBar.ShowSeed(), "seed cell shown")
    -- combat: picks freeze
    S.combat = true
    S.bagSlots = { [0] = {} }
    ns.ConsumablesBar.Refresh()
    eq(_G.MoonhoofsConsumablesBar_health:GetAttribute("macrotext"), "/use 0 1", "unchanged in combat")
    S.combat = false
end)

-- ---------------------------------------------------------------------------
-- Reminders, trainer, cooldowns

test("reminders: Mark missing, low seeds, quiet in combat, never from hidden auras", function()
    forget()
    S.level = 30
    know("Mark of the Wild", "Rebirth")
    S.auras = {}
    S.bags = { [17035] = 1 }
    local miss = ns.Reminders.Missing()
    local ids = {}
    for _, r in ipairs(miss) do ids[r.id] = true end
    truthy(ids.motw, "Mark of the Wild")
    truthy(ids.seed, "low seed")
    S.combat = true
    eq(#ns.Reminders.Missing(), 0, "quiet in combat")
    S.combat = false
    M.InstallSecrets()
    S.secretMode, S.secretOwnAuras = true, true
    for _, r in ipairs(ns.Reminders.Missing()) do truthy(r.id ~= "motw", "no reminder from a hidden aura") end
end)

test("trainer note at level up: trainer spells only", function()
    local at10 = ns.Training.Names(ns.Training.At(10))
    truthy(at10:find("Mark of the Wild", 1, true), "Mark of the Wild rank 2 at 10: " .. at10)
    truthy(not at10:find("Bear Form", 1, true), "Bear Form comes from a quest")
    truthy(not at10:find("Teleport: Moonglade", 1, true), "Teleport comes from a quest")
    local at20 = ns.Training.Names(ns.Training.At(20))
    truthy(at20:find("Rebirth", 1, true), "Rebirth at 20: " .. at20)
    truthy(not at20:find("Cat Form", 1, true), "Cat Form comes from a quest")
    M.texts = {}
    S.level = 20
    M.Fire("PLAYER_LEVEL_UP", 20)
    truthy(textHas("New at your trainer"), "toast")
end)

test("cooldown cells: known spells, ready, time left, hidden", function()
    forget()
    S.level = 40
    know("Innervate", "Barkskin")
    S.cooldowns = { Innervate = 0, Barkskin = 30 }
    ns.CooldownCells.Refresh()
    local shown = ns.CooldownCells.Shown()
    eq(#shown, 2)
    eq(ns.CooldownCells.Text(0), "ready")
    eq(ns.CooldownCells.Text(150), "3m")
    eq(ns.CooldownCells.Text(12.2), "13s")
    eq(ns.CooldownCells.Text(nil), nil)
    truthy(ns.CooldownCells.Ticking(), "ticker while cells shown")
end)

-- ---------------------------------------------------------------------------
-- Switches: off means off

-- Per feature: what "on" leaves behind, checked after switching it off.
local CHECKS = {
    formHud = function() return not ns.FormHud.Ticking() and not (ns.FormHud.Frame() and ns.FormHud.Frame():IsShown()) end,
    buffButton = function() local b = _G.MoonhoofsBuffButton return not b or b:GetAttribute("macrotext") == nil end,
    formButtons = function() for _, b in pairs(ns.FormButtons.Buttons()) do if b:GetAttribute("macrotext") then return false end end return true end,
    cooldowns = function() return not ns.CooldownCells.Ticking() and #ns.CooldownCells.Shown() == 0 end,
    consumables = function() local f = ns.ConsumablesBar.Frame() return (not f or not f:IsShown()) and not ns.Consumables.Enabled() end,
    reminders = function() return #ns.Reminders.Missing() == 0 end,
    trainer = function() M.texts = {} M.Fire("PLAYER_LEVEL_UP", 20) return not textHas("New at your trainer") end,
    specsGuide = function() return true end, formsGuide = function() return true end, questsGuide = function() return true end,
    minimap = function() local b = _G.MoonhoofsAddonMinimapButton return not b or not b:IsShown() end,
}

test("every feature has an off check", function()
    for _, f in ipairs(ns.Features.LIST) do truthy(CHECKS[f.key], "check for " .. f.key) end
end)

test("each switch turns its feature fully off (no /reload)", function()
    forget()
    S.level = 40
    know("Mark of the Wild", "Thorns", "Bear Form", "Cat Form", "Innervate", "Rebirth")
    S.auras = {}
    S.bags = { [17036] = 0 }
    setForms({ "Bear Form", "Cat Form" }, "Cat Form")
    for _, f in ipairs(ns.Features.LIST) do
        ns.Features.SetAll(true)
        ns.RefreshBars()
        ns.FormHud.Refresh()
        eq(ns.Features.Set(f.key, false), "applied")
        truthy(CHECKS[f.key](), f.key .. " still active after switching off")
    end
    ns.Features.SetAll(true)
    -- guides: the Learn screen keeps only the guides that are on
    ns.Features.Set("specsGuide", false)
    ns.Features.Set("formsGuide", false)
    truthy(ns.UI.PanelEnabled("learn"), "learn still there for quests")
    ns.Features.Set("questsGuide", false)
    truthy(not ns.UI.PanelEnabled("learn"), "learn screen gone with all guides off")
    ns.Features.SetAll(true)
    ns.Features.Set("formButtons", false)
end)

test("everything off: only core events, no tickers, no frames shown", function()
    ns.Features.SetAll(false)
    ns.RefreshBars()
    for event, keys in pairs(ns.Boot.EVENTS) do
        local core = false
        for _, k in ipairs(keys) do if k == "core" then core = true end end
        eq(ns.Boot.Registered(event), core, event)
    end
    for _, key in ipairs({ "formHud", "buffButton", "formButtons", "cooldowns", "consumables", "reminders", "minimap" }) do
        truthy(CHECKS[key](), key)
    end
    local holder = _G.MoonhoofsAddonBar
    truthy(not holder or not holder:IsShown(), "Druid bar hidden")
    renderAll("all off")
    ns.Features.SetAll(true)
    ns.Features.Set("formButtons", false)
end)

test("a button switch flipped in combat waits for combat to end", function()
    S.combat = true
    eq(ns.Features.Set("buffButton", false), "after combat")
    eq(ns.Features.On("buffButton"), true, "still on in combat")
    eq(ns.Features.Shown("buffButton"), false, "Settings shows the pending value")
    S.combat = false
    M.Fire("PLAYER_REGEN_ENABLED")
    eq(ns.Features.On("buffButton"), false, "applied after combat")
    ns.Features.Set("buffButton", true)
end)

test("form buttons when turned on: one /cast per known form", function()
    ns.Features.Set("formButtons", true)
    ns.FormButtons.Refresh()
    local seen = {}
    for _, b in pairs(ns.FormButtons.Buttons()) do if b:GetAttribute("macrotext") then seen[b:GetAttribute("macrotext")] = true end end
    truthy(seen["/cast Bear Form"] and seen["/cast Cat Form"], "bear and cat")
    ns.Features.Set("formButtons", false)
end)

test("slash commands", function()
    local slash = _G.SlashCmdList.MOONHOOFSADDON
    slash("")
    slash("spec resto")
    eq(ns.DB.ActiveSpec(), "Restoration")
    slash("forms")
    slash("settings")
    slash("hud")
    eq(ns.Features.On("formHud"), false)
    slash("hud")
    eq(ns.Features.On("formHud"), true)
    slash("consumables debug")
    slash("bar reset")
    slash("help")
end)

-- A fresh character with every feature saved as off loads cleanly.
test("loads with everything off from saved variables", function()
    local M2 = M
    local feats = {}
    for _, f in ipairs(ns.Features.LIST) do feats[f.key] = false end
    local ns2 = M2.LoadAddon("MoonhoofsAddon_Forever.toc", ".")
    _G.MoonhoofsAddonCharDB = { features = feats }
    _G.MoonhoofsAddonDB = nil
    -- only the new copy's frame handles login
    local list = M.events.PLAYER_LOGIN
    M.events.PLAYER_LOGIN = { list[#list] }
    M.Fire("PLAYER_LOGIN")
    M.events.PLAYER_LOGIN = list
    truthy(ns2.db, "db")
    for _, f in ipairs(ns2.Features.LIST) do eq(ns2.Features.On(f.key), false, f.key) end
    truthy(not ns2.FormHud.Frame(), "HUD never built")
    truthy(not ns2.ConsumablesBar.Frame(), "consumables bar never built")
end)

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
