-- Spec definitions: names, roles, palette, icons.
--
-- Three talent trees, like every Druid: Balance, Feral and Restoration. Feral
-- covers both cat (damage) and bear (tank); the form you're in tells the HUD
-- which one you're playing right now.
local _, ns = ...

ns.SPEC_ORDER = { "Balance", "Feral", "Restoration" }

-- Icons are the standard Druid ability icons Blizzard has shipped since
-- Classic; verify they exist in the Forever client.
ns.Specs = {
    Balance = {
        key = "Balance", role = "Damage (caster)",
        icon = "Interface\\Icons\\Spell_Nature_StarFall",
        accent = { 0.420, 0.560, 0.960 }, accent2 = { 0.600, 0.700, 1.000 },
        blurb = "Wrath, Moonfire and Starfire from range, Entangling Roots to keep enemies away. Drinks a lot of mana.",
    },
    Feral = {
        key = "Feral", role = "Damage (cat) or tank (bear)",
        icon = "Interface\\Icons\\Ability_Druid_CatForm",
        accent = { 0.960, 0.600, 0.200 }, accent2 = { 1.000, 0.750, 0.350 },
        blurb = "Cat Form for damage with energy and combo points, Bear Form to take hits with rage. Little downtime, so the usual leveling pick.",
    },
    Restoration = {
        key = "Restoration", role = "Healer",
        icon = "Interface\\Icons\\Spell_Nature_HealingTouch",
        accent = { 0.360, 0.800, 0.400 }, accent2 = { 0.520, 0.900, 0.540 },
        blurb = "Rejuvenation, Regrowth and Healing Touch for your group, Innervate and Rebirth when it counts. For dungeons and groups.",
    },
}

-- Default leveling advice (Tim may change); the guides say why (Learn the
-- Druid > Your specs, research/NOTES.md).
ns.RECOMMENDED_LEVELING_SPEC = "Feral"
ns.RECOMMENDED_DUAL_SPEC = { A = "Feral", B = "Restoration" }

-- Neutral palette before a spec is picked (Druid orange #FF7D0A).
ns.NeutralAccent = { 1.0, 0.490, 0.039 }
ns.NEUTRAL_ICON = "Interface\\Icons\\Ability_Druid_TravelForm"

function ns.SpecAccent(spec)
    local s = ns.Specs[spec or (ns.DB and ns.DB.char and ns.DB.ActiveSpec())]
    return s and s.accent or ns.NeutralAccent
end
