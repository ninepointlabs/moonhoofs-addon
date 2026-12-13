-- The buff queue behind the buff button: one next cast at a time.
--
--   1. You: Mark of the Wild, then Thorns (if "Thorns on me" is on).
--   2. Your group (party1-4, or raid members in a raid): Mark of the Wild,
--      then Thorns if "Thorns on my group" is on.
--   3. Your target, if it's a friendly player: Mark of the Wild.
--
-- A buff counts as needed when it's missing or has less time left than the
-- warning time. Gift of the Wild on someone counts as Mark of the Wild.
--
-- Rules it keeps (Blizzard's, and Forever's):
--   * Nothing casts here. UI/BuffButton.lua is a secure button; every cast is
--     your click or key press.
--   * Nothing is read in combat: Forever hides other units' auras in combat,
--     and the secure button can't be re-aimed then anyway.
--   * A rank has to land: never more than 10 levels above the target's level
--     (the same rule Parzelle's Addon uses for Arcane Intellect).
--   * Only spells you know; dead, offline or out-of-range players are skipped.
local _, ns = ...

local Buffs = {}
ns.Buffs = Buffs

Buffs.RANK_REACH = 10
Buffs.RECENT_SECONDS = 4

Buffs.SPELLS = {
    { key = "motw", spell = "Mark of the Wild", names = { "Mark of the Wild", "Gift of the Wild" }, label = "Mark of the Wild" },
    { key = "thorns", spell = "Thorns", names = { "Thorns" }, label = "Thorns" },
}
Buffs.BY_KEY = {}
for _, b in ipairs(Buffs.SPELLS) do Buffs.BY_KEY[b.key] = b end

local recent = {} -- "guid:key" -> GetTime() of our last cast

local function cfg() return ns.db.char.buffs end
local Safe = function(...) return ns.Auras.Safe(...) end
local secret = function(v) return ns.Auras.IsSecret(v) end

-- ---------------------------------------------------------------------------
-- Pure helpers (tested headless)

-- Highest rank whose learn level is <= your level and reaches the target.
-- Returns a rank number, or nil = cast by name (the highest you know).
function Buffs.RankFor(levels, casterLevel, targetLevel)
    if not levels or #levels == 0 then return nil end
    local top, fit
    for r, lvl in ipairs(levels) do
        if lvl <= casterLevel then
            top = r
            if not targetLevel or lvl <= targetLevel + Buffs.RANK_REACH then fit = r end
        end
    end
    if not top or fit == top then return nil end
    return fit or 1
end

function Buffs.CastName(spell, rank)
    if rank then return ("%s(Rank %d)"):format(spell, rank) end
    return spell
end

-- State from aura data: "up", "expiring", "missing", or nil (can't tell).
function Buffs.State(found, warnSeconds, now)
    if found == nil then return nil end
    if not found then return "missing" end
    local left = ns.Auras.TimeLeft(found, now)
    if left and left < warnSeconds then return "expiring", left end
    return "up", left
end

-- Best state over a family of names (Mark of the Wild / Gift of the Wild).
function Buffs.FamilyState(unit, names, warnSeconds)
    local rankOf = { up = 3, expiring = 2, missing = 1 }
    local best, bestLeft, unknown = nil, nil, false
    for _, n in ipairs(names) do
        local st, left = Buffs.State(ns.Auras.Find(unit, n, "HELPFUL"), warnSeconds)
        if st == nil then unknown = true
        elseif not best or rankOf[st] > rankOf[best] then best, bestLeft = st, left end
        if st == "up" then return "up", left end
    end
    if best == "expiring" then return best, bestLeft end
    if unknown then return nil end
    return best or "missing"
end

-- ---------------------------------------------------------------------------
-- Client

local function unitLevel(unit)
    local l = Safe(UnitLevel, unit)
    if type(l) ~= "number" or secret(l) or l <= 0 then return nil end
    return l
end

-- The cast for a spell on a unit, with a rank that lands.
function Buffs.Cast(spell, unit)
    local other = unit and unit ~= "player" and not Safe(UnitIsUnit, unit, "player")
    local rank = Buffs.RankFor(ns.Progress.RankLevels(spell), UnitLevel("player") or 1, other and unitLevel(unit) or nil)
    return Buffs.CastName(spell, rank), rank
end

-- In range? true/false, nil = can't tell (then it's tried anyway).
function Buffs.InRange(spell, unit)
    if unit == "player" then return true end
    if C_Spell and C_Spell.IsSpellInRange then
        local r = Safe(C_Spell.IsSpellInRange, spell, unit)
        if r ~= nil and not secret(r) then return r and true or false end
    end
    return nil
end

local function usable(unit)
    if not UnitExists(unit) then return false end
    if unit ~= "player" then
        if not Safe(UnitIsPlayer, unit) then return false end
        if not Safe(UnitCanAssist, "player", unit) then return false end
        if Safe(UnitIsDeadOrGhost, unit) then return false end
        if UnitIsConnected and not Safe(UnitIsConnected, unit) then return false end
    end
    return true
end

-- Units to look at, in order: you, your group, your target.
function Buffs.Units()
    local list = { { unit = "player", who = "self" } }
    if IsInRaid() then
        for i = 1, 40 do
            local u = "raid" .. i
            if UnitExists(u) and not Safe(UnitIsUnit, u, "player") then table.insert(list, { unit = u, who = "group" }) end
        end
    elseif IsInGroup() then
        for i = 1, 4 do
            local u = "party" .. i
            if UnitExists(u) then table.insert(list, { unit = u, who = "group" }) end
        end
    end
    if UnitExists("target") and not Safe(UnitIsUnit, "target", "player") then
        local inGroup = false
        for _, e in ipairs(list) do if Safe(UnitIsUnit, e.unit, "target") then inGroup = true end end
        if not inGroup then table.insert(list, { unit = "target", who = "target" }) end
    end
    return list
end

local function wants(key, who)
    local c = cfg()
    if key == "motw" then return who == "self" or (who == "group" and c.motwGroup) or (who == "target" and c.motwTarget) end
    if key == "thorns" then return (who == "self" and c.thornsSelf) or (who == "group" and c.thornsGroup) end
    return false
end

-- The queue: { { key, spell, cast, unit, who, state, name } ... } and a reason when empty.
function Buffs.Queue(now)
    now = now or GetTime()
    if InCombatLockdown() then return {}, "in combat" end
    local warn = (cfg().warnMinutes or 2) * 60
    local out, anyKnown = {}, false
    for _, b in ipairs(Buffs.SPELLS) do
        if ns.Progress.Knows(b.spell) then
            anyKnown = true
            for _, e in ipairs(Buffs.Units()) do
                if wants(b.key, e.who) and usable(e.unit) then
                    local guid = Safe(UnitGUID, e.unit)
                    local tag = tostring(guid) .. ":" .. b.key
                    local justCast = recent[tag] and (now - recent[tag]) < Buffs.RECENT_SECONDS
                    local st = Buffs.FamilyState(e.unit, b.names, warn)
                    if (st == "missing" or st == "expiring") and not justCast and Buffs.InRange(b.spell, e.unit) ~= false then
                        local cast = Buffs.Cast(b.spell, e.unit)
                        local name = e.unit == "player" and "you" or (Safe(UnitName, e.unit))
                        if secret(name) then name = nil end
                        table.insert(out, { key = b.key, spell = b.spell, cast = cast, unit = e.unit, who = e.who, state = st,
                            name = name, guid = guid, tag = tag })
                    end
                end
            end
        end
    end
    -- You first, then the group, then your target; Mark of the Wild before Thorns within each.
    local whoOrder = { self = 1, group = 2, target = 3 }
    local keyOrder = { motw = 1, thorns = 2 }
    for i, e in ipairs(out) do e.i = i end
    table.sort(out, function(a, c)
        if whoOrder[a.who] ~= whoOrder[c.who] then return whoOrder[a.who] < whoOrder[c.who] end
        if keyOrder[a.key] ~= keyOrder[c.key] then return keyOrder[a.key] < keyOrder[c.key] end
        return a.i < c.i
    end)
    if #out == 0 then return out, anyKnown and "everyone is buffed" or "no buff spells yet" end
    return out, nil
end

function Buffs.MarkCast(e)
    if e and e.tag then recent[e.tag] = GetTime() end
end

-- The macro line for a queue entry: the button's own /cast, never a player macro.
function Buffs.MacroText(e)
    if not e then return nil end
    if e.unit == "player" then return "/cast [@player] " .. e.cast end
    return ("/cast [@%s,help,nodead] %s"):format(e.unit, e.cast)
end
