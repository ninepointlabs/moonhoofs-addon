-- Reminders: what's missing before the next pull. Out of combat only, and
-- quiet when you're dead or on a flight path (from Forever Rogue). Each kind
-- has its own tick in Settings > Features > Reminders.
--
--   Mark of the Wild on you (once known) · Thorns on you (off by default) ·
--   Rebirth reagent low (once you know Rebirth) · your next class quest.
--   No Omen of Clarity reminder: on Forever it's a baseline passive at 20,
--   not a buff you recast (research/NOTES.md section 4).
local _, ns = ...

local Reminders = {}
ns.Reminders = Reminders

local function cfg() return ns.db.char.reminders end

-- Is a self buff up? true/false, nil when hidden (then no reminder: never guess).
local function selfBuff(names)
    local unknown = false
    for _, n in ipairs(names) do
        local d = ns.Auras.PlayerHas(n)
        if d then return true end
        if d == nil then unknown = true end
    end
    if unknown then return nil end
    return false
end
Reminders.SelfBuff = selfBuff

-- Every reminder that applies, with ok = true when nothing is needed.
function Reminders.Evaluate()
    local out = {}
    local c = cfg()
    local function add(id, label, ok, detail, icon)
        table.insert(out, { id = id, label = label, ok = ok, detail = detail, icon = icon })
    end
    local Knows = ns.Progress.Knows
    if c.motw and Knows("Mark of the Wild") then
        local up = selfBuff({ "Mark of the Wild", "Gift of the Wild" })
        if up ~= nil then add("motw", "Mark of the Wild", up, "on you", ns.Progress.Icon("Mark of the Wild")) end
    end
    if c.thorns and Knows("Thorns") then
        local up = selfBuff({ "Thorns" })
        if up ~= nil then add("thorns", "Thorns", up, "on you", ns.Progress.Icon("Thorns")) end
    end
    if c.reagents then
        local r = ns.Consumables.ReagentFor("Rebirth")
        if r then
            local n = ns.Consumables.CountOf(r.id)
            if n ~= nil then add("seed", r.item, n >= (c.seedLow or 2), ("%d in your bags (Rebirth)"):format(n), ns.Consumables.ICONS.seed) end
        end
    end
    if c.classQuests then
        local q = ns.Progress.NextClassQuest(ns.Progress.PlayerRace(), ns.Progress.Faction(), UnitLevel("player") or 1)
        if q and q.level <= (UnitLevel("player") or 1) then
            add("quest:" .. q.key, "Class quest: " .. q.name, false, "Level " .. q.level .. (q.start and (" · " .. q.start) or ""),
                "Interface\\Icons\\INV_Misc_Note_01")
        end
    end
    return out
end

-- Quiet while it couldn't help: in combat, dead, or on a flight path.
function Reminders.Quiet()
    if InCombatLockdown() then return true end
    local dead = rawget(_G, "UnitIsDeadOrGhost")
    if dead and dead("player") then return true end
    local taxi = rawget(_G, "UnitOnTaxi")
    if taxi and taxi("player") then return true end
    return false
end

function Reminders.Missing()
    if not ns.Features.On("reminders") or not ns.isDruid or Reminders.Quiet() then return {} end
    local miss = {}
    for _, r in ipairs(Reminders.Evaluate()) do
        if not r.ok then table.insert(miss, r) end
    end
    return miss
end
