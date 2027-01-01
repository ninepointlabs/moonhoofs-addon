-- Smart buff planner for Mark of the Wild and Thorns.
-- If the buff is missing or expiring on the player, targets @player.
-- If active on the player, finds the closest eligible friendly unit in range
-- across group/raid, mouseover, target, focus, and visible friendly nameplates
-- (plus friendly pets when enabled). When solo with no visible eligible ally
-- and driveby is on, falls back to /targetfriendplayer out of combat.
local _, ns = ...

local Buffs = {}
ns.Buffs = Buffs

Buffs.ORDER = { "motw", "thorns" }

Buffs.SPELLS = {
    motw = {
        key = "motw",
        spell = "Mark of the Wild",
        short = "Mark",
        icon = "Interface\\Icons\\Spell_Nature_Regeneration",
        satisfiedBy = { "Mark of the Wild", "Gift of the Wild" },
        minLevel = 1,
    },
    thorns = {
        key = "thorns",
        spell = "Thorns",
        short = "Thorns",
        icon = "Interface\\Icons\\Spell_Nature_Thorns",
        satisfiedBy = { "Thorns" },
        minLevel = 6,
    },
}

function Buffs.CheckUnitAura(unit, spec, refreshSeconds)
    local A = ns.Auras
    local refresh = tonumber(refreshSeconds) or 0
    local sawUnknown = false
    local bestExpiring = nil

    for _, auraName in ipairs(spec.satisfiedBy) do
        local data = A.Find(unit, auraName, "HELPFUL")
        if data == nil then
            sawUnknown = true
        elseif data ~= false then
            local left = A.TimeLeft(data)
            if refresh > 0 and left ~= nil and left <= refresh then
                if not bestExpiring or (left > (bestExpiring.left or -1)) then
                    bestExpiring = { state = "expiring", data = data, left = left, name = auraName }
                end
            else
                return { state = "active", data = data, left = left, name = auraName }
            end
        end
    end

    if bestExpiring then return bestExpiring end
    if sawUnknown then return { state = "unknown", data = nil, left = nil, name = nil } end
    return { state = "missing", data = false, left = nil, name = nil }
end

function Buffs.CollectCandidates(includePets)
    local A = ns.Auras
    local out = {}
    local seen = {}
    local order = 0

    local function add(unit, sourcePrio, isNameplate, isPet)
        if not A.UnitExists(unit) then return end
        local guid = A.UnitGUID(unit)
        local shortName, fullName = A.UnitName(unit)
        local dedupKey = guid or fullName
        if dedupKey and seen[dedupKey] then
            return
        end
        if dedupKey then seen[dedupKey] = true end
        order = order + 1
        table.insert(out, {
            unit = unit,
            shortName = shortName,
            fullName = fullName,
            sourcePrio = sourcePrio,
            isNameplate = isNameplate and true or false,
            isPet = isPet and true or false,
            order = order,
        })
    end

    local inRaid = A.IsInRaid()
    local inGroup = A.IsInGroup()

    -- Group tokens first so they always beat nameplate tokens in GUID dedup.
    if inRaid then
        for i = 1, 40 do add("raid" .. i, 2, false, false) end
    elseif inGroup then
        for i = 1, 4 do add("party" .. i, 2, false, false) end
    end

    -- Direct interactive frames (tie-break priority 1 for mouseover/target).
    add("mouseover", 1, false, false)
    add("target", 1, false, false)
    add("focus", 2, false, false)

    -- Open-world friendly nameplates.
    for _, npUnit in ipairs(A.NamePlateUnits()) do
        add(npUnit, 3, true, false)
    end

    -- Friendly pets when enabled.
    if includePets then
        add("pet", 4, false, true)
        if inRaid then
            for i = 1, 40 do add("raidpet" .. i, 4, false, true) end
        elseif inGroup then
            for i = 1, 4 do add("partypet" .. i, 4, false, true) end
        end
    end

    return out
end

function Buffs.IsUnitEligible(unit, spec, opts)
    local A = ns.Auras
    opts = opts or {}
    if not A.UnitExists(unit) then return false, "missing_unit" end
    if unit == "player" or A.UnitIsUnit(unit, "player") == true then return false, "self" end

    local isPlayer = A.UnitIsPlayer(unit)
    if isPlayer ~= true and not opts.isPet then
        return false, "not_player"
    end

    if A.UnitIsFriend(unit) ~= true then return false, "hostile" end
    if A.UnitIsConnected(unit) == false then return false, "offline" end
    if A.UnitIsDeadOrGhost(unit) ~= false then return false, "dead" end
    if A.UnitIsVisible(unit) == false then return false, "invisible" end

    local aura = Buffs.CheckUnitAura(unit, spec, opts.refreshSeconds or 0)
    if aura.state == "active" then return false, "buffed" end
    if aura.state == "unknown" then return false, "unknown_aura" end

    local inRange = A.InSpellRange(spec.spell, unit)
    if inRange == false then return false, "oor" end
    if inRange == nil then return false, "unknown_range" end

    return true, A.DistanceScore(unit)
end

local function sanitizeTargetName(name)
    if not name then return "" end
    local s = tostring(name):gsub("[%c;]", "")
    return s:match("^%s*(.-)%s*$") or ""
end

local function selfMacro(spell)
    return "/cast [@player] " .. spell
end

local function allyMacro(unit, mod, spell)
    return ("/cast [mod:%s,@player][@%s,help,nodead][@player] %s"):format(mod, unit, spell)
end

local function nameplateMacro(fullName, mod, spell, hadTarget)
    local safeName = sanitizeTargetName(fullName)
    local restore = hadTarget and "/targetlasttarget" or "/cleartarget"
    return ("/cast [mod:%s,@player][combat,@player] %s\n/stopmacro [mod:%s][combat]\n/targetexact %s\n/cast [help,nodead] %s\n%s"):format(
        mod, spell, mod, safeName, spell, restore
    )
end

local function drivebyMacro(mod, spell)
    return ("/cast [mod:%s,@player] %s\n/stopmacro [mod:%s][combat]\n/targetfriendplayer\n/cast [help,nodead] %s"):format(
        mod, spell, mod, spell
    )
end

local function idleMacro(mod, spell)
    return ("/cast [mod:%s,@player] %s"):format(mod, spell)
end

function Buffs.Plan(buffKey, opts)
    local spec = Buffs.SPELLS[buffKey]
    if not spec then return nil end

    local A = ns.Auras
    opts = opts or {}
    local barCfg = (ns.db and ns.db.char and ns.db.char.buffBar) or {}
    local btnCfg = (ns.db and ns.db.char and ns.db.char[buffKey]) or {}

    local mod = opts.mod or btnCfg.mod or "shift"
    local refreshSeconds = opts.refreshSeconds
    if refreshSeconds == nil then refreshSeconds = barCfg.refreshSeconds or 0 end
    local includePets = opts.includePets
    if includePets == nil then includePets = barCfg.includePets and true or false end
    local driveby = opts.driveby
    if driveby == nil then driveby = (barCfg.driveby ~= false) end

    -- Only treat a spell as unlearned if we can confirm the spellbook is loaded
    -- (Mark of the Wild is known at level 1).
    if A.Knows("Mark of the Wild") and not A.Knows(spec.spell) then
        return {
            key = buffKey,
            spec = spec,
            action = "unlearned",
            macrotext = idleMacro(mod, spec.spell),
            outOfRange = 0,
        }
    end

    local selfAura = Buffs.CheckUnitAura("player", spec, refreshSeconds)
    if selfAura.state == "unknown" then
        return {
            key = buffKey,
            spec = spec,
            action = "hidden",
            selfAura = selfAura,
            macrotext = selfMacro(spec.spell),
            outOfRange = 0,
        }
    end

    if selfAura.state == "missing" or selfAura.state == "expiring" then
        return {
            key = buffKey,
            spec = spec,
            action = "self",
            unit = "player",
            selfAura = selfAura,
            macrotext = selfMacro(spec.spell),
            outOfRange = 0,
        }
    end

    local candidates = Buffs.CollectCandidates(includePets)
    local best, bestDist, bestPrio, bestOrder
    local outOfRange = 0

    for _, cand in ipairs(candidates) do
        local ok, info = Buffs.IsUnitEligible(cand.unit, spec, {
            refreshSeconds = refreshSeconds,
            includePets = includePets,
            isPet = cand.isPet,
        })
        if ok then
            local dist = info
            if not best
                or dist < bestDist
                or (dist == bestDist and cand.sourcePrio < bestPrio)
                or (dist == bestDist and cand.sourcePrio == bestPrio and cand.order < bestOrder) then
                best = cand
                bestDist = dist
                bestPrio = cand.sourcePrio
                bestOrder = cand.order
            end
        elseif info == "oor" then
            outOfRange = outOfRange + 1
        end
    end

    if best then
        local shortName = best.shortName or best.unit
        local fullName = best.fullName or shortName
        local macrotext
        if best.isNameplate then
            macrotext = nameplateMacro(fullName, mod, spec.spell, A.UnitExists("target"))
        else
            macrotext = allyMacro(best.unit, mod, spec.spell)
        end
        return {
            key = buffKey,
            spec = spec,
            action = "ally",
            unit = best.unit,
            unitName = shortName,
            fullName = fullName,
            isNameplate = best.isNameplate,
            distance = bestDist,
            selfAura = selfAura,
            macrotext = macrotext,
            outOfRange = outOfRange,
        }
    end

    local inGroup = A.IsInGroup() or A.IsInRaid()
    if not inGroup and driveby then
        return {
            key = buffKey,
            spec = spec,
            action = "driveby",
            selfAura = selfAura,
            macrotext = drivebyMacro(mod, spec.spell),
            outOfRange = outOfRange,
        }
    end

    return {
        key = buffKey,
        spec = spec,
        action = "idle",
        selfAura = selfAura,
        macrotext = idleMacro(mod, spec.spell),
        outOfRange = outOfRange,
    }
end
