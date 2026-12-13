-- Home: a short "ready?" view built from the features that are on.
local _, ns = ...
local UI = ns.UI

local function dim(t) return UI.Hex(UI.C.dim) .. t .. "|r" end

local function buffLine(names)
    local up = ns.Reminders.SelfBuff(names)
    if up == nil then return { text = "hidden", kind = "neutral" } end
    return up and { text = "on", kind = "good" } or { text = "missing", kind = "bad" }
end

UI.RegisterPanel({
    key = "home", label = "Home",
    badge = function() return #ns.Reminders.Missing() end,
    render = function(L, ctx)
        L:Title("Moonhoof's Addon", ("Level %d %s Druid%s"):format(ctx.level, ctx.race or "", ctx.spec and (" · " .. ctx.spec) or ""))
        if not ns.isDruid then L:Flag("You're not a Druid; the window still works for reading.") end
        local On = ns.Features.On

        -- Form and mana right now.
        local form = ns.Druid.Form()
        local mana, max = ns.Druid.Mana()
        L:Label("Right now")
        L:Row({ icon = ns.Progress.Icon(ns.Druid.FORM_LABELS[form or "caster"]), title = ns.Druid.FORM_LABELS[form or "caster"] or "Form hidden",
            sub = mana and max and ("Mana %d / %d"):format(mana, max) or "Mana hidden",
            right = On("formHud") and dim("Form HUD on") or dim("Form HUD off") })

        -- Buffs on you.
        local Knows = ns.Progress.Knows
        if Knows("Mark of the Wild") then
            L:Spell(ns.Progress.SpellId("Mark of the Wild"), "Mark of the Wild", "on you", nil, nil, { chip = buffLine({ "Mark of the Wild", "Gift of the Wild" }) })
        end
        if Knows("Thorns") then
            L:Spell(ns.Progress.SpellId("Thorns"), "Thorns", "on you", nil, nil, { chip = buffLine({ "Thorns" }) })
        end
        if On("buffButton") and ns.BuffButton.Current() then
            local e = ns.BuffButton.Current()
            L:Text(dim("Buff button next: " .. e.spell .. " on " .. (e.unit == "player" and "you" or (e.name or e.unit))), { size = 12 })
        end

        -- Needs attention.
        local miss = ns.Reminders.Missing()
        if On("reminders") and #miss > 0 then
            L:Label("Needs attention")
            for _, r in ipairs(miss) do L:Row({ icon = r.icon, title = r.label, sub = r.detail, chip = { text = "missing", kind = "warn" } }) end
        end

        -- Next class quest.
        if On("questsGuide") or On("reminders") then
            local q = ns.Progress.NextClassQuest(ctx.race, ctx.faction, ctx.level)
            if q then
                L:Label("Next class quest")
                L:Row({ icon = "Interface\\Icons\\INV_Misc_Note_01", title = q.name, sub = ("Level %s%s"):format(tostring(q.level), q.start and (" · " .. q.start) or "") .. UI.FlagText(q),
                    button = On("questsGuide") and { label = "Open", onClick = function() UI.Select("learn", "Class quests") end } or nil })
                L:Source(q)
            end
        end

        -- Trainer: the next level with something new.
        if On("trainer") then
            for lvl = ctx.level + 1, math.min(ctx.level + 10, 60) do
                local list = ns.Training.At(lvl)
                if #list > 0 then
                    L:Label("Next at your trainer")
                    L:Row({ title = "Level " .. lvl, sub = ns.Training.Names(list) })
                    break
                end
            end
        end

        L:Space(8)
        local items = {}
        if ns.UI.PanelEnabled("learn") then table.insert(items, { label = "Learn the Druid", onClick = function() UI.Select("learn") end }) end
        table.insert(items, { label = "Settings", onClick = function() UI.Select("settings", "Features") end })
        L:Buttons(items)
    end,
})
