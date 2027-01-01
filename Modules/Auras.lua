-- Secret-safe aura, unit, spell, range, distance, and nameplate readers.
-- Forever applies Midnight-era addon restrictions: values may be secret in
-- combat. Every read is pcall-wrapped and secret values return nil.
local _, ns = ...

local Auras = {}
ns.Auras = Auras

local function secret(v)
    return issecretvalue ~= nil and v ~= nil and issecretvalue(v)
end
Auras.IsSecret = secret

function Auras.Knows(spellName)
    if not spellName then return false end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellName)
        if ok and not secret(known) and known then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellName)
        if ok and not secret(known) and known then return true end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellName)
        if ok and name and not secret(name) then return true end
    end
    return false
end

function Auras.UnitExists(unit)
    if not unit or not UnitExists then return false end
    local ok, ex = pcall(UnitExists, unit)
    if not ok or secret(ex) then return false end
    return ex and true or false
end

function Auras.Find(unit, name, filter)
    if not name or not Auras.UnitExists(unit) then return false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, data = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
        if not ok or secret(data) then return nil end
        return data or false
    end
    if AuraUtil and AuraUtil.FindAuraByName then
        local ok, n = pcall(AuraUtil.FindAuraByName, name, unit, filter)
        if not ok or secret(n) then return nil end
        return n and { name = n } or false
    end
    return nil
end

function Auras.TimeLeft(data, now)
    if type(data) ~= "table" then return nil end
    local exp = data.expirationTime
    if exp == nil or secret(exp) or type(exp) ~= "number" or exp == 0 then return nil end
    local t = now or (GetTime and GetTime()) or 0
    return math.max(0, exp - t)
end

function Auras.Mana()
    if not UnitPower or not UnitPowerMax then return nil, nil end
    local ok, cur = pcall(UnitPower, "player", 0)
    local ok2, max = pcall(UnitPowerMax, "player", 0)
    if not ok or not ok2 or secret(cur) or secret(max)
        or type(cur) ~= "number" or type(max) ~= "number" or max == 0 then
        return nil, nil
    end
    return cur, max
end

function Auras.ManaPct()
    local cur, max = Auras.Mana()
    if cur == nil or max == nil or max == 0 then return nil end
    return (cur / max) * 100
end

function Auras.UnitGUID(unit)
    if not unit or not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or secret(guid) or type(guid) ~= "string" or guid == "" then return nil end
    return guid
end

-- Returns (shortName, fullName). Handles cross-realm Name-Realm.
function Auras.UnitName(unit)
    if not unit or not UnitName then return nil, nil end
    local ok, name, realm = pcall(UnitName, unit)
    if not ok or secret(name) or type(name) ~= "string" or name == "" then return nil, nil end
    if secret(realm) then realm = nil end
    if realm and type(realm) == "string" and realm ~= "" then
        return name, name .. "-" .. realm
    end
    return name, name
end

function Auras.UnitIsUnit(a, b)
    if not a or not b or not UnitIsUnit then return false end
    local ok, eq = pcall(UnitIsUnit, a, b)
    if not ok or secret(eq) then return nil end
    return eq and true or false
end

function Auras.UnitIsPlayer(unit)
    if not unit or not UnitIsPlayer then return nil end
    local ok, isP = pcall(UnitIsPlayer, unit)
    if not ok or secret(isP) then return nil end
    return isP and true or false
end

function Auras.UnitIsFriend(unit)
    if not unit or not UnitIsFriend then return nil end
    local ok, fr = pcall(UnitIsFriend, "player", unit)
    if not ok or secret(fr) then return nil end
    if not fr then return false end
    if UnitCanAssist then
        local ok2, assist = pcall(UnitCanAssist, "player", unit)
        if not ok2 or secret(assist) then return nil end
        return assist and true or false
    end
    return true
end

function Auras.UnitIsConnected(unit)
    if not unit or not UnitIsConnected then return true end
    local ok, conn = pcall(UnitIsConnected, unit)
    if not ok or secret(conn) then return nil end
    return conn and true or false
end

function Auras.UnitIsDeadOrGhost(unit)
    if not unit or not UnitIsDeadOrGhost then return nil end
    local ok, dead = pcall(UnitIsDeadOrGhost, unit)
    if not ok or secret(dead) then return nil end
    return dead and true or false
end

function Auras.UnitIsVisible(unit)
    if not unit or not UnitIsVisible then return true end
    local ok, vis = pcall(UnitIsVisible, unit)
    if not ok or secret(vis) then return nil end
    return vis and true or false
end

local function normalizeBoolOrOne(v)
    if secret(v) or v == nil then return nil end
    if v == true or v == 1 then return true end
    if v == false or v == 0 then return false end
    return nil
end

function Auras.InSpellRange(spellName, unit)
    if not spellName or not unit then return nil end
    if C_Spell and C_Spell.IsSpellInRange then
        local ok, r = pcall(C_Spell.IsSpellInRange, spellName, unit)
        if ok then
            local norm = normalizeBoolOrOne(r)
            if norm ~= nil then return norm end
        end
    end
    if IsSpellInRange then
        local ok, r = pcall(IsSpellInRange, spellName, unit)
        if ok then
            local norm = normalizeBoolOrOne(r)
            if norm ~= nil then return norm end
        end
    end
    if CheckInteractDistance then
        local ok, r = pcall(CheckInteractDistance, unit, 4)
        if ok and not secret(r) and r ~= nil then
            return r and true or false
        end
    end
    if UnitInRange then
        local ok, inRange, checked = pcall(UnitInRange, unit)
        if ok and not secret(inRange) and not secret(checked) then
            if checked == nil or checked == true then
                return inRange and true or false
            end
        end
    end
    return nil
end

-- Returns a comparable distance-squared-like score (smaller = closer).
-- Uses UnitDistanceSquared in open world when available, otherwise falls back
-- to CheckInteractDistance buckets for dungeons, raids, and non-group units.
function Auras.DistanceScore(unit)
    if UnitDistanceSquared then
        local ok, distSq, checked = pcall(UnitDistanceSquared, unit)
        if ok and not secret(distSq) and not secret(checked)
            and checked == true and type(distSq) == "number" then
            return distSq
        end
    end
    if CheckInteractDistance then
        local ok3, r3 = pcall(CheckInteractDistance, unit, 3) -- ~10 yd (Duel)
        if ok3 and not secret(r3) and r3 then return 100 end
        local ok2, r2 = pcall(CheckInteractDistance, unit, 2) -- ~11 yd (Trade)
        if ok2 and not secret(r2) and r2 then return 125 end
        local ok4, r4 = pcall(CheckInteractDistance, unit, 4) -- ~28 yd (Follow)
        if ok4 and not secret(r4) and r4 then return 784 end
    end
    return 900
end

function Auras.IsInRaid()
    if not IsInRaid then return false end
    local ok, r = pcall(IsInRaid)
    if not ok or secret(r) then return false end
    return r and true or false
end

function Auras.IsInGroup()
    if IsInGroup then
        local ok, g = pcall(IsInGroup)
        if ok and not secret(g) then return g and true or false end
    end
    return Auras.IsInRaid()
end

function Auras.NamePlateUnits()
    local units = {}
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return units end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return units end
    for _, plate in ipairs(plates) do
        local token = plate and plate.namePlateUnitToken
        if not token and plate and plate.UnitFrame then
            token = plate.UnitFrame.unit
        end
        if type(token) == "string" and not secret(token) and token ~= "" then
            table.insert(units, token)
        end
    end
    return units
end
