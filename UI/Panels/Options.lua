-- Settings: Features · Specs · About the data · About.
-- Features lists every feature with its on/off switch and, while it's on, its options.
local _, ns = ...
local UI = ns.UI

local TABS = { "Features", "Specs", "About the data", "About" }
local tab = "Features"

local function dim(t) return UI.Hex(UI.C.dim) .. t .. "|r" end

local function cycle(cfgT, key, steps, after)
    return function()
        local nextV = steps[1]
        for i, v in ipairs(steps) do if v == cfgT[key] then nextV = steps[i + 1] or steps[1] end end
        cfgT[key] = nextV
        if after then after() end
        UI.Refresh()
    end
end

local function keyRow(L, key, what, startCapture, clear)
    L:Row({ title = what .. " key", sub = key and "Pressing it presses the button, even if the key is bound to something else in Blizzard's menu." or "No key set (none by default).",
        right = key and (UI.Hex(UI.C.good) .. key .. "|r") or dim("none") })
    L:Buttons({
        { label = "Set key", onClick = startCapture, tip = "Press any key (Shift/Ctrl/Alt combos work). Esc cancels. Out of combat only." },
        { label = "Clear key", onClick = function() clear(nil) UI.Refresh() end },
    })
end

local OPTIONS = {}

OPTIONS.formHud = function(L)
    local c = ns.db.char.hud
    local function check(label, key, tip)
        L:Check("  " .. label, c[key], function(v) c[key] = v ns.FormHud.Refresh() end, tip)
    end
    check("Only while I'm in Bear, Cat, Travel or Aquatic Form", "onlyShifted")
    check("Warn when I can't afford to shift back", "manaWarn")
    check("Hint line (Clearcasting, 5 combo points, low mana)", "hint", "From your own buffs and power only. Advice: it never casts.")
    check("Sound at 5 combo points", "cpSound")
    L:Buttons({ { label = "Reset HUD position", onClick = function() c.point = nil ns.FormHud.Place() end } })
    L:Text(dim("No energy tick spark: sources disagree on whether Forever's energy comes in ticks."), { size = 11, indent = 30 })
end

OPTIONS.buffButton = function(L)
    local c = ns.db.char.buffs
    local function check(label, key)
        L:Check("  " .. label, c[key], function(v)
            c[key] = v
            if not InCombatLockdown() then ns.BuffButton.Update() end
        end)
    end
    check("Mark of the Wild on my group", "motwGroup")
    check("Mark of the Wild on my friendly target", "motwTarget")
    check("Thorns on me", "thornsSelf")
    check("Thorns on my group (tanks like it; it costs mana)", "thornsGroup")
    L:Row({ title = "Refresh early", sub = "Recast a buff with less time than this left.",
        button = { label = c.warnMinutes .. " min", onClick = cycle(c, "warnMinutes", { 1, 2, 5, 10 }, function() if not InCombatLockdown() then ns.BuffButton.Update() end end) } })
    keyRow(L, c.key, "Buff button", ns.BuffButton.StartKeyCapture, ns.BuffButton.SetKey)
    L:Buttons({ { label = "Reset bar position", onClick = function() if not InCombatLockdown() then ns.DruidBar.ResetPosition() end end } })
end

OPTIONS.cooldowns = function(L)
    local c = ns.db.char.cooldowns
    for _, spell in ipairs(ns.CooldownCells.SPELLS) do
        L:Check("  " .. spell, c.show[spell] ~= false, function(v)
            if InCombatLockdown() then ns.Print("Out of combat only.") return end
            c.show[spell] = v
            ns.CooldownCells.Refresh()
        end)
    end
end

OPTIONS.consumables = function(L)
    local c = ns.db.char.consumables
    for _, kind in ipairs(ns.ConsumablesBar.ORDER) do
        L:Check("  " .. ns.ConsumablesBar.LABELS[kind], c.show[kind] ~= false, function(v)
            if InCombatLockdown() then ns.Print("Out of combat only.") return end
            c.show[kind] = v
            ns.ConsumablesBar.Refresh()
        end)
    end
    local function check(label, key)
        L:Check("  " .. label, c[key], function(v)
            if InCombatLockdown() then ns.Print("Out of combat only.") return end
            c[key] = v
            ns.ConsumablesBar.Refresh()
        end)
    end
    check("Rebirth reagent count (once you know Rebirth)", "seeds")
    check("Keep empty kinds on the bar", "keepEmpty")
    check("Vertical bar", "vertical")
    check("Lock the bar in place", "locked")
    L:Buttons({ { label = "Reset bar position", onClick = function() if not InCombatLockdown() then ns.ConsumablesBar.ResetPosition() end end } })
end

OPTIONS.reminders = function(L)
    local c = ns.db.char.reminders
    local function check(label, key)
        L:Check("  " .. label, c[key], function(v) c[key] = v ns.Fire("REMINDERS_CHANGED") UI.Refresh() end)
    end
    check("Mark of the Wild on me", "motw")
    check("Thorns on me", "thorns")
    check("Rebirth reagent running low", "reagents")
    check("My next class quest", "classQuests")
    L:Row({ title = "Low Rebirth reagent", sub = "Remind below this count.",
        button = { label = "under " .. c.seedLow, onClick = cycle(c, "seedLow", { 1, 2, 3, 5 }) } })
end

OPTIONS.formButtons = function(L)
    L:Text(dim("Shows only forms you know. Keys: use Blizzard's stance bar bindings."), { size = 11, indent = 30 })
end

local function renderFeatures(L)
    L:Text("Every feature has its own switch. Off means off: no events, no frames, no reminders. Buttons can only change out of combat; a switch flipped in combat applies when combat ends.", { color = UI.C.dim, size = 12 })
    local group
    for _, d in ipairs(ns.Features.LIST) do
        if d.group ~= group then
            group = d.group
            L:Label(group)
        end
        local shown = ns.Features.Shown(d.key)
        local pending = ns.Features.pending[d.key] ~= nil
        L:Check(d.label .. (pending and dim("  (after combat)") or "") .. (d.default == false and dim("  (off by default)") or ""), shown,
            function(v) ns.Features.Set(d.key, v) UI.Refresh() end, d.desc)
        L:Text(dim(d.desc), { size = 11, indent = 30 })
        if shown and OPTIONS[d.key] then OPTIONS[d.key](L) end
    end
    L:Space(6)
    L:Buttons({
        { label = "All on", onClick = function() ns.Features.SetAll(true) UI.Refresh() end },
        { label = "All off", onClick = function() ns.Features.SetAll(false) UI.Refresh() end },
    })
end

local function renderSpecs(L)
    L:Text("Two profiles, A and B. With dual spec (level 40) each follows one talent spec, so each keeps its own pick.", { color = UI.C.dim, size = 12 })
    for _, id in ipairs(ns.DB.PROFILE_IDS) do
        local p = ns.DB.Profile(id)
        L:Label("Profile " .. id .. (ns.DB.ActiveId() == id and "  (active)" or ""))
        local items = {}
        for _, spec in ipairs(ns.SPEC_ORDER) do
            table.insert(items, { label = spec, active = p.spec == spec, onClick = function() ns.DB.SetSpec(spec, id) UI.Refresh() end })
        end
        L:Buttons(items, 120)
    end
    L:Check("Switch profile with my talent spec", ns.db.char.autoSwitch, function(v)
        ns.db.char.autoSwitch = v
        if v then ns.DualSpec.Sync() end
        UI.Refresh()
    end)
    L:Text(dim(("Suggested: level as %s, then at 40 dual spec %s (A) + %s (B). Learn the Druid > Your specs says why."):format(
        ns.RECOMMENDED_LEVELING_SPEC, ns.RECOMMENDED_DUAL_SPEC.A, ns.RECOMMENDED_DUAL_SPEC.B)), { size = 11 })
end

local function renderData(L)
    local m = ns.Data.Meta
    L:Text(("Research checked %s against Forever %s (Interface %s). Facts from one fan site are marked unconfirmed. Conflicts between sources are shown, not decided. Gaps are listed, never guessed."):format(
        tostring(m.checked), tostring(m.client), tostring(m.toc_interface)), { color = UI.C.dim, size = 12 })
    L:Label("Conflicts")
    for _, c in ipairs(ns.Data.Conflicts or {}) do
        L:Row({ title = c.topic, sub = c.detail })
        for _, u in ipairs(c.sources or {}) do L:Source({ source_url = u, checked = m.checked }) end
    end
    L:Label("Gaps")
    for _, g in ipairs(ns.Data.Gaps or {}) do L:Text("•  " .. g.gap, { size = 12, indent = 8 }) end
    L:Label("Addon assumptions")
    for _, a in ipairs(ns.Data.Assumptions or {}) do L:Text("•  " .. a, { size = 12, indent = 8 }) end
end

local function renderAbout(L)
    L:Text("Named for |cffff7d0aMoonhoof|r, Tauren Druid of Mulgore, one of the Cudsong brothers in My Azeroth Life.", { size = 13 })
    L:Text(dim("Version " .. tostring(ns.VERSION) .. ". MIT, Nine Point Labs. An unofficial fan project, not affiliated with or endorsed by Blizzard Entertainment."), { size = 12 })
    L:Label("What's new")
    for _, c in ipairs(ns.Data.Changes or {}) do L:Row({ title = c.title, sub = c.text, right = dim(c.date or "") }) end
    L:Label("Sister addons")
    L:Link("Andric's Addon (Priest)", "https://andricsaddon.myazerothlife.com")
    L:Link("Parzelle's Addon (Mage)", "https://parzelles-addon.myazerothlife.com")
    L:Link("Tristan's Addon (Paladin)", "https://tristans-addon.myazerothlife.com")
    L:Link("Tazu's Addon (Shaman)", "https://tazus-addon.myazerothlife.com")
    L:Link("Forever Rogue", "https://github.com/ninepointlabs/forever-rogue")
    L:Link("Gunnar's Addon (Hunter)", "https://github.com/ninepointlabs/gunnars-addon")
    L:Link("My Azeroth Life", "https://myazerothlife.com")
    L:Link("Source code", "https://github.com/ninepointlabs/moonhoofs-addon")
end

local RENDER = { Features = renderFeatures, Specs = renderSpecs, ["About the data"] = renderData, About = renderAbout }

UI.RegisterPanel({
    key = "settings", label = "Settings",
    setSub = function(sub) for _, t in ipairs(TABS) do if t == sub then tab = sub end end end,
    render = function(L)
        L:Title("Settings")
        local items = {}
        for _, t in ipairs(TABS) do table.insert(items, { label = t, active = t == tab, onClick = function() tab = t UI.Refresh() end }) end
        L:Tabs(items)
        RENDER[tab](L)
    end,
})
