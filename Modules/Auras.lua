-- Safe aura, cooldown and power readers.
--
-- Forever runs Blizzard's newer addon restrictions: other units' health, casts
-- and auras are secret values in combat, and your own may be too. Every read
-- is pcall-wrapped and a secret value counts as "unknown" (nil), so the addon
-- shows "hidden" instead of guessing.
local _, ns = ...

local Auras = {}
ns.Auras = Auras

local function secret(v)
    return issecretvalue ~= nil and v ~= nil and issecretvalue(v)
end
Auras.IsSecret = secret

local function safe(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if ok then return a, b, c, d, e end
    return nil
end
Auras.Safe = safe

function Auras.SpellName(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local n = safe(C_Spell.GetSpellName, id)
        if n and not secret(n) then return n end
    end
    local fn = rawget(_G, "GetSpellInfo")
    if fn then
        local n = safe(fn, id)
        if n and not secret(n) then return n end
    end
    return nil
end

-- Returns aura data table, false (definitely absent), or nil (unknown/blocked).
function Auras.Find(unit, name, filter)
    if not name or not UnitExists(unit) then return false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, data = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
        if not ok or secret(data) then return nil end
        return data or false
    end
    local AU = rawget(_G, "AuraUtil")
    if AU and AU.FindAuraByName then
        local ok, n = pcall(AU.FindAuraByName, name, unit, filter)
        if not ok then return nil end
        return n and { name = n } or false
    end
    return nil
end

function Auras.PlayerHas(name)
    return Auras.Find("player", name, "HELPFUL")
end

-- Seconds left on an aura data table, or nil when unknown, secret or permanent.
function Auras.TimeLeft(data, now)
    if type(data) ~= "table" then return nil end
    local exp = data.expirationTime
    if exp == nil or secret(exp) or exp == 0 then return nil end
    return math.max(0, exp - (now or GetTime()))
end

-- Seconds of cooldown left (0 = ready), or nil if unknown.
function Auras.CooldownLeft(nameOrId)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, nameOrId)
        if not ok or not cd or secret(cd) or secret(cd.startTime) or secret(cd.duration) then return nil end
        if (cd.duration or 0) <= 1.5 then return 0 end -- the global cooldown counts as ready
        return math.max(0, (cd.startTime or 0) + cd.duration - GetTime())
    end
    return nil
end

-- A unit's power of one type (Enum.PowerType: 0 mana, 1 rage, 3 energy, 4 combo
-- points). Returns cur, max; nil when hidden.
Auras.POWER = { mana = 0, rage = 1, energy = 3, combo = 4 }
function Auras.Power(kind, unit)
    local pt = Auras.POWER[kind]
    local cur = safe(UnitPower, unit or "player", pt)
    local max = safe(UnitPowerMax, unit or "player", pt)
    if type(cur) ~= "number" or secret(cur) then return nil end
    if type(max) ~= "number" or secret(max) then max = nil end
    return cur, max
end

-- Does this unit's class use mana? Class, not current power type: a Druid in
-- Bear Form still uses mana. Unknown class -> true (don't skip anyone).
Auras.NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true, DEMONHUNTER = true }
function Auras.UsesMana(unit)
    local _, class = safe(UnitClass, unit)
    if not class or secret(class) then return true end
    return not Auras.NO_MANA[class]
end

-- Mana cost of a spell (by name or id), or nil when it can't be read.
function Auras.ManaCost(spell)
    if not (C_Spell and C_Spell.GetSpellPowerCost) then return nil end
    local costs = safe(C_Spell.GetSpellPowerCost, spell)
    if type(costs) ~= "table" or secret(costs) then return nil end
    for _, c in ipairs(costs) do
        if type(c) == "table" and c.type == 0 and type(c.cost) == "number" and not secret(c.cost) then return c.cost end
    end
    return nil
end
