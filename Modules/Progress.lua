-- Spells you know, class quests, race and faction.
--
-- Spells are detected by name (the spellbook), using researched IDs only as a
-- first check and for icons: per-rank IDs are not all sourced, and a high-rank
-- ID must never count as rank 1.
local _, ns = ...

local Progress = {}
ns.Progress = Progress

Progress.RACE_NAMES = { NightElf = "Night Elf", Tauren = "Tauren" }

function Progress.PlayerRace()
    local name, english = UnitRace("player")
    if english and Progress.RACE_NAMES[english] then return Progress.RACE_NAMES[english] end
    return english or name
end

function Progress.Faction()
    local f = UnitFactionGroup("player")
    return f
end

-- ---------------------------------------------------------------------------
-- Spells

local byName
local function index()
    if byName then return byName end
    byName = {}
    for _, s in ipairs(ns.Data.Spells or {}) do byName[s.name] = s end
    for _, f in ipairs(ns.Data.Forms or {}) do
        if not byName[f.name] then byName[f.name] = { name = f.name, id = f.id, level = f.level, kind = "form" } end
    end
    return byName
end

function Progress.SpellRecord(name) return index()[name] end

function Progress.SpellId(name)
    local s = index()[name]
    return s and s.id
end

-- Icon for a spell name (research ID first, the game's own lookup as fallback).
function Progress.Icon(name)
    local id = Progress.SpellId(name)
    if C_Spell and C_Spell.GetSpellTexture then
        local t = ns.Auras.Safe(C_Spell.GetSpellTexture, id or name)
        if t and not ns.Auras.IsSecret(t) then return t end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function Progress.KnowsSpell(id)
    if not id then return false end
    if IsPlayerSpell and ns.Auras.Safe(IsPlayerSpell, id) then return true end
    if IsSpellKnown and ns.Auras.Safe(IsSpellKnown, id) then return true end
    return false
end

function Progress.Knows(name)
    local s = index()[name]
    if s then
        if s.id and Progress.KnowsSpell(s.id) then return true end
        for _, r in ipairs(s.ranks or {}) do
            if r.id and Progress.KnowsSpell(r.id) then return true end
        end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = ns.Auras.Safe(C_Spell.GetSpellInfo, name)
        if info and not ns.Auras.IsSecret(info) then return true end
    end
    return false
end

-- Rank learn levels for a spell (from the research), or nil.
function Progress.RankLevels(name)
    local s = index()[name]
    if not s or not s.ranks or #s.ranks == 0 then return nil end
    local out = {}
    for i, r in ipairs(s.ranks) do
        if type(r.level) ~= "number" then return nil end -- a gap: don't guess ranks
        out[i] = r.level
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Class quests

function Progress.IsQuestDone(id)
    if not id then return nil end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, id)
        if ok and not ns.Auras.IsSecret(done) then return done and true or false end
    end
    return nil
end

local function raceMatches(list, race)
    if not list or #list == 0 then return true end
    local skyborne = tostring(race or ""):find("Skyborne", 1, true)
    for _, r in ipairs(list) do
        if r == race or r == "All" or r:gsub(" ", "") == tostring(race or ""):gsub(" ", "") then return true end
        -- Forever's new race: the client's race token isn't sourced yet, so any
        -- "Skyborne" matches the Skyborne quests (the faction filter does the rest).
        if skyborne and r:find("Skyborne", 1, true) then return true end
    end
    return false
end
Progress.RaceMatches = raceMatches

local function questLog()
    local c = ns.db and ns.db.char
    if not c then return nil end
    c.questLog = c.questLog or { done = {} }
    c.questLog.done = c.questLog.done or {}
    return c.questLog
end

-- Done? true / false, or nil when it can't be known. A quest with researched
-- IDs is done when any of them is flagged complete; you can also mark a quest
-- done by hand (Learn the Druid > Class quests), which always wins.
function Progress.IsClassQuestDone(q)
    local log = questLog()
    if log and log.done[q.key] then return true end
    local ids = q.ids or {}
    if #ids == 0 then return false end -- no researched ID: only your own mark counts
    local known = false
    for _, id in ipairs(ids) do
        local d = Progress.IsQuestDone(id)
        if d then return true end
        if d == false then known = true end
    end
    if known then return false end
    return nil
end

function Progress.SetClassQuestDone(key, done)
    local log = questLog()
    if log then log.done[key] = done and true or nil end
end

-- Class quests for a race and faction (nil = all), by level.
function Progress.ClassQuests(race, faction)
    local out = {}
    for _, q in ipairs(ns.Data.Quests or {}) do
        local ok = race == nil or raceMatches(q.races, race)
        if ok and faction and q.faction and q.faction ~= "Both" and q.faction ~= faction then ok = false end
        if ok then table.insert(out, q) end
    end
    table.sort(out, function(a, b)
        local la, lb = a.level or 99, b.level or 99
        if la ~= lb then return la < lb end
        return a.name < b.name
    end)
    return out
end

-- The next class quest that isn't done (and isn't far above you).
function Progress.NextClassQuest(race, faction, level)
    for _, q in ipairs(Progress.ClassQuests(race, faction)) do
        if Progress.IsClassQuestDone(q) ~= true and q.level and q.level <= (level or 1) + 5 then return q end
    end
    return nil
end

-- A class quest was turned in: match it by ID (for the "done" note in chat).
function Progress.QuestById(id)
    for _, q in ipairs(ns.Data.Quests or {}) do
        for _, qid in ipairs(q.ids or {}) do if qid == id then return q end end
    end
    return nil
end
