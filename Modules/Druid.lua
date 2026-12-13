-- Druid state: which form you're in, your mana while shifted, energy, combo
-- points and rage, what shifting back costs, Clearcasting.
--
-- Everything reads your own character only. Each read is pcall-wrapped and
-- returns nil when Forever hides it (secret values), never a guess.
local _, ns = ...

local Druid = {}
ns.Druid = Druid

-- Form spell names -> form key. "caster" = no form.
Druid.FORM_KEYS = {
    ["Bear Form"] = "bear", ["Dire Bear Form"] = "bear", ["Cat Form"] = "cat", ["Travel Form"] = "travel",
    ["Aquatic Form"] = "aquatic", ["Moonkin Form"] = "moonkin", ["Tree of Life"] = "tree",
}
Druid.FORM_LABELS = { caster = "Caster form", bear = "Bear Form", cat = "Cat Form", travel = "Travel Form", aquatic = "Aquatic Form",
    moonkin = "Moonkin Form", tree = "Tree of Life" }
-- The spell that puts you back into a form (Dire Bear Form replaces Bear Form once learned).
Druid.FORM_SPELLS = { bear = { "Dire Bear Form", "Bear Form" }, cat = { "Cat Form" }, travel = { "Travel Form" },
    aquatic = { "Aquatic Form" }, moonkin = { "Moonkin Form" }, tree = { "Tree of Life" } }
Druid.CLEARCASTING = "Clearcasting" -- Omen of Clarity's proc (your own buff)

local Safe = function(...) return ns.Auras.Safe(...) end
local secret = function(v) return ns.Auras.IsSecret(v) end

-- Your current form: "caster", "bear", "cat", ... or nil when it can't be read.
function Druid.Form()
    local idx = Safe(GetShapeshiftForm)
    if idx == nil or secret(idx) then return Druid.FormFromPower() end
    if idx == 0 then return "caster" end
    local _, active, _, spellID = Safe(GetShapeshiftFormInfo, idx)
    if spellID and not secret(spellID) then
        local name = ns.Auras.SpellName(spellID)
        if name and Druid.FORM_KEYS[name] then return Druid.FORM_KEYS[name] end
    end
    return Druid.FormFromPower() or "caster"
end

-- Fallback: rage = bear, energy = cat (only these two change your power bar).
function Druid.FormFromPower()
    local pt = Safe(UnitPowerType, "player")
    if pt == nil or secret(pt) then return nil end
    if pt == 1 then return "bear" end
    if pt == 3 then return "cat" end
    return nil
end

function Druid.IsShifted(form)
    form = form or Druid.Form()
    return form ~= nil and form ~= "caster"
end

-- The form spell you know for a form key (highest first), or nil.
function Druid.FormSpell(key)
    for _, name in ipairs(Druid.FORM_SPELLS[key] or {}) do
        if ns.Progress.Knows(name) then return name end
    end
    return nil
end

-- Forms you know, in the order of the Forms guide.
Druid.FORM_ORDER = { "bear", "aquatic", "cat", "travel", "moonkin", "tree" }
function Druid.KnownForms()
    local out = {}
    for _, key in ipairs(Druid.FORM_ORDER) do
        local spell = Druid.FormSpell(key)
        if spell then table.insert(out, { key = key, spell = spell }) end
    end
    return out
end

-- Mana: cur, max (nil when hidden). Works in forms: mana is power type 0.
function Druid.Mana() return ns.Auras.Power("mana") end
function Druid.Energy() return ns.Auras.Power("energy") end
function Druid.Rage() return ns.Auras.Power("rage") end

-- Combo points live on the target in Forever's UI (TargetBoundComboPointBar):
-- GetComboPoints("player", "target") first, then the power type as a fallback.
function Druid.ComboPoints()
    local fn = rawget(_G, "GetComboPoints")
    if fn then
        local v = Safe(fn, "player", "target")
        if type(v) == "number" and not secret(v) then return v end
        if v ~= nil and secret(v) then return nil end
    end
    return ns.Auras.Power("combo")
end

-- Mana to shift into a form (the game's own cost), or nil.
function Druid.ShiftCost(key)
    local spell = Druid.FormSpell(key)
    if not spell then return nil end
    return ns.Auras.ManaCost(spell)
end

-- Can you afford to shift back into this form? Returns ok, mana, cost
-- (ok = nil when either number is hidden).
function Druid.CanShiftBack(key)
    local cost = Druid.ShiftCost(key)
    local mana = Druid.Mana()
    if not cost or not mana then return nil, mana, cost end
    return mana >= cost, mana, cost
end

-- Clearcasting up? true/false, nil when hidden.
function Druid.Clearcasting()
    local d = ns.Auras.PlayerHas(Druid.CLEARCASTING)
    if d == nil then return nil end
    return d and true or false
end

-- The one-line hint for the HUD (own state only; never target debuffs, which
-- Forever hides in combat). Returns text and a colour key, or nil.
function Druid.Hint(form, spec)
    form = form or Druid.Form()
    local cc = Druid.Clearcasting()
    if form == "cat" then
        local cp = Druid.ComboPoints()
        if cc then return "Clearcasting: your next ability is free (Shred from behind, or Claw)", "good" end
        local energy = Druid.Energy()
        if energy and energy < 40 and ns.Progress.Knows("Shifting Power") then
            local cd = ns.Auras.CooldownLeft("Shifting Power")
            if cd == 0 then return "Low energy: Shifting Power is ready", "warn" end
        end
        if cp and cp >= 5 then
            return ns.Progress.Knows("Rip") and "5 combo points: finisher (Rip on long fights, Ferocious Bite to finish)" or "5 combo points: Ferocious Bite", "warn"
        end
        return nil
    elseif form == "bear" then
        if cc then return "Clearcasting: a free Maul or Swipe", "good" end
        return nil
    elseif form == "caster" or form == "moonkin" or form == "tree" then
        if cc then
            if spec == "Restoration" then return "Clearcasting: your next spell is free, a good time for Healing Touch or Regrowth", "good" end
            return "Clearcasting: your next spell is free, a good time for Starfire or a big heal", "good"
        end
        local mana, max = Druid.Mana()
        if mana and max and max > 0 and mana / max < 0.2 then
            local cd = ns.Progress.Knows("Innervate") and ns.Auras.CooldownLeft("Innervate")
            if cd == 0 then return "Low mana: Innervate is ready", "warn" end
            return "Low mana: drink when you can", "warn"
        end
    end
    return nil
end
