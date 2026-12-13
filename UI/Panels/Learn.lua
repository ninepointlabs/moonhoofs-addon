-- Learn the Druid: Your specs · Forms · Class quests · Buffs & reagents.
-- Each guide has its own switch (Settings > Features); the screen hides when
-- all of them are off. Facts come from research/parts/druid.json via
-- Data/*.lua; each screen's sources are behind "Sources & notes".
local _, ns = ...
local UI = ns.UI

local TABS = {
    { label = "Your specs", feature = "specsGuide" },
    { label = "Forms", feature = "formsGuide" },
    { label = "Class quests", feature = "questsGuide" },
    { label = "Buffs & reagents", feature = "questsGuide" },
}
local tab

local function dim(t) return UI.Hex(UI.C.dim) .. t .. "|r" end
local function good(t) return UI.Hex(UI.C.good) .. t .. "|r" end

local function visibleTabs()
    local out = {}
    for _, t in ipairs(TABS) do if ns.Features.On(t.feature) then table.insert(out, t) end end
    return out
end

local function knownChip(name, level, ctxLevel)
    if ns.Progress.Knows(name) then return { text = "known", kind = "good" } end
    if level and ctxLevel and level <= ctxLevel then return { text = "train it", kind = "warn" } end
    if level then return { text = "level " .. level, kind = "neutral" } end
    return nil
end

local function cite(L, rec)
    L:Source(rec)
    for _, url in ipairs(rec and rec.sources or {}) do L:Source({ source_url = url, checked = rec.checked }) end
    if rec and rec.unconfirmed then L:Note((rec.name or rec.key or "A fact") .. ": single source, unconfirmed.") end
end

-- ---------------------------------------------------------------------------

local function renderSpecs(L, ctx)
    L:Text("Every Druid can do every job by changing form. Your talents decide which one you're best at. Your spec comes first.", { color = UI.C.dim, size = 12 })
    -- Your spec first (Feral has two entries: cat and bear).
    local mine, rest = {}, {}
    local want = (ctx.spec or "-"):lower()
    for _, s in ipairs(ns.Data.Specs or {}) do
        if (s.key or ""):find(want, 1, true) == 1 then table.insert(mine, s) else table.insert(rest, s) end
    end
    for _, s in ipairs(rest) do table.insert(mine, s) end
    for _, s in ipairs(mine) do
        local def = ns.Specs[s.name] or ns.Specs[(s.name or ""):match("^(%a+)")]
        L:Space(6)
        L:Text(UI.Hex(def and def.accent or UI.C.text) .. s.name .. "|r" .. dim("   " .. (s.role or "")), { size = 17, gap = 4 })
        if s.shines and s.shines ~= "" then L:Text(UI.Hex(UI.C.info) .. "Where it shines:|r " .. s.shines, { size = 12 }) end
        for _, p in ipairs(s.plays or {}) do L:Text("•  " .. p, { size = 12, indent = 8 }) end
        if s.leveling and s.leveling ~= "" then L:Text(UI.Hex(UI.C.warn) .. "Leveling:|r " .. s.leveling, { size = 12 }) end
        if s.weapons and #s.weapons > 0 then
            L:Label("Weapons by level")
            for _, w in ipairs(s.weapons) do L:Row({ title = w.levels and ("Levels " .. w.levels) or "Weapons", sub = w.text }) end
        end
        if s.buttons and #s.buttons > 0 then
            L:Label("Key buttons")
            for _, b in ipairs(s.buttons) do
                local rec = ns.Progress.SpellRecord(b)
                L:Spell(rec and rec.id, b, rec and rec.what or nil, nil, nil, { chip = knownChip(b, rec and rec.level, ctx.level) })
            end
        end
        cite(L, s)
    end
end

local function renderForms(L, ctx)
    L:Text("Forms are how a Druid changes jobs. Shifting costs mana, and Bear and Cat Form use rage and energy instead of mana while you're in them. Your mana is still there: the Form HUD shows it.", { color = UI.C.dim, size = 12 })
    for _, f in ipairs(ns.Data.Forms or {}) do
      if not f.level then
        L:Text(dim(f.name .. ": " .. (f.use or "not in Forever")), { size = 12 })
        cite(L, f)
      else
        local known = ns.Progress.Knows(f.spell or f.name)
        local cost = known and ns.Auras.ManaCost(f.spell or f.name)
        local how = (f.how == "quest" and ("class quest" .. (f.quest and (": " .. f.quest) or "")))
            or (f.how == "talent" and "talent") or (f.how == "trainer" and "trainer") or (f.how or "?")
        local sub = (f.use or "") .. "\n" .. dim(("Level %s · %s · uses %s%s"):format(tostring(f.level or "?"), how, f.power or "?",
            cost and (" · costs " .. cost .. " mana") or (f.cost and (" · " .. f.cost) or "")))
        L:Spell(f.id, f.name, sub, nil, nil, { chip = known and { text = "known", kind = "good" } or (f.level and { text = "level " .. f.level, kind = "neutral" }) })
        if f.note and f.note ~= "" then L:Text(dim(f.note), { size = 11, indent = 40 }) end
        cite(L, f)
      end
    end
    L:Space(6)
    L:Label("Tips")
    for _, t in ipairs(ns.Data.FormTips or {}) do L:Text("•  " .. t.text, { size = 12, indent = 8 }) cite(L, t) end
end

local function renderQuests(L, ctx)
    local race, faction = ctx.race, ctx.faction
    local list = ns.Progress.ClassQuests(race, faction)
    L:Text(("Druid class quests for %s %s. They teach forms and spells the trainer can't. Done quests are ticked from the game when the research has the quest's ID; otherwise mark them yourself."):format(race or "?", faction or ""), { color = UI.C.dim, size = 12 })
    if #list == 0 then L:Text(dim("No class quests in the research for your race and faction.")) end
    for _, q in ipairs(list) do
        local done = ns.Progress.IsClassQuestDone(q)
        local chip = done == true and { text = "done", kind = "good" } or (done == nil and { text = "?", kind = "neutral" })
            or ((q.level or 99) <= ctx.level and { text = "now", kind = "warn" } or { text = "level " .. tostring(q.level), kind = "neutral" })
        local sub = {}
        if q.start then table.insert(sub, "Start: " .. q.start) end
        if q.reward then table.insert(sub, "Reward: " .. q.reward) end
        for i, st in ipairs(q.steps or {}) do table.insert(sub, i .. ". " .. st) end
        local manual = ns.db.char.questLog.done[q.key]
        L:Row({ title = q.name .. dim("  (level " .. tostring(q.level or "?") .. ")"), sub = table.concat(sub, "\n") .. UI.FlagText(q), chip = chip,
            button = { label = manual and "Not done" or "Mark done", onClick = function()
                ns.Progress.SetClassQuestDone(q.key, not manual)
                UI.Refresh()
            end } })
        cite(L, q)
    end
    if ns.Data.Moonglade then
        L:Space(6)
        L:Label("Moonglade")
        L:Text(ns.Data.Moonglade.text, { size = 12 })
        cite(L, ns.Data.Moonglade)
    end
end

local BUFF_SPELLS = { "Mark of the Wild", "Gift of the Wild", "Thorns", "Omen of Clarity", "Rebirth", "Innervate" }
local function renderBuffs(L, ctx)
    L:Text("Your buffs and the reagents they need. Ranks: a rank lands on someone at most 10 levels below the level you learned it, so the buff button picks a lower rank for low-level players.", { color = UI.C.dim, size = 12 })
    for _, name in ipairs(BUFF_SPELLS) do
        local s = ns.Progress.SpellRecord(name)
        if s then
            local parts = {}
            if s.ranks and #s.ranks > 0 then
                local lv = {}
                for _, r in ipairs(s.ranks) do table.insert(lv, (r.level or "?") .. "") end
                table.insert(parts, "Ranks at levels " .. table.concat(lv, ", "))
            elseif s.level then
                table.insert(parts, "Level " .. s.level)
            end
            if s.cooldown then table.insert(parts, "cooldown " .. s.cooldown) end
            if s.reagent then table.insert(parts, "reagent: " .. s.reagent) end
            L:Spell(s.id, name, (s.what or "") .. "\n" .. dim(table.concat(parts, " · ")) .. UI.FlagText(s), nil, nil,
                { chip = knownChip(name, s.level, ctx.level) })
            cite(L, s)
        end
    end
    local reagents = ns.Data.Reagents or {}
    if #reagents > 0 then
        L:Label("Reagents")
        for _, r in ipairs(reagents) do
            local n = r.id and ns.Consumables.CountOf(r.id)
            local right = n and (n .. " in bags") or nil
            local sub = ("%s%s%s"):format(r["for"] or "", r.rank and (" rank " .. r.rank) or "", r.level and (" · level " .. r.level) or "")
            if r.id then L:Item(r.id, r.item, sub .. UI.FlagText(r), right) else L:Row({ title = r.item, sub = sub .. UI.FlagText(r), right = right }) end
            cite(L, r)
        end
    end
end

local RENDER = { ["Your specs"] = renderSpecs, ["Forms"] = renderForms, ["Class quests"] = renderQuests, ["Buffs & reagents"] = renderBuffs }

UI.RegisterPanel({
    key = "learn", label = "Learn the Druid",
    enabled = function() return ns.Features.AnyOn("specsGuide", "formsGuide", "questsGuide") end,
    setSub = function(sub) tab = sub end,
    render = function(L, ctx)
        local tabs = visibleTabs()
        local found = false
        for _, t in ipairs(tabs) do if t.label == tab then found = true end end
        if not found then tab = tabs[1] and tabs[1].label end
        L:Title("Learn the Druid", "What a young Druid needs: the specs, the forms, the class quests and the buffs.")
        local items = {}
        for _, t in ipairs(tabs) do
            table.insert(items, { label = t.label, active = t.label == tab, onClick = function() tab = t.label UI.Refresh() end })
        end
        L:Tabs(items)
        if tab and RENDER[tab] then RENDER[tab](L, ctx) end
    end,
})
