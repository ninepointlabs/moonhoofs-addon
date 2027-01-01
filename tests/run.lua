-- Headless Lua 5.1 test suite for Moonhoof's Addon.
local realPrint = print
local mock = dofile("tests/wow_mock.lua")
mock.Install()

local passed, failed = 0, 0
local function assertEq(actual, expected, msg)
    if actual ~= expected then
        failed = failed + 1
        realPrint(("FAIL: %s (expected=%s, actual=%s)"):format(msg, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function assertTrue(v, msg)
    if not v then
        failed = failed + 1
        realPrint("FAIL: " .. msg)
    else
        passed = passed + 1
    end
end
local function assertContains(haystack, needle, msg)
    if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
        failed = failed + 1
        realPrint(("FAIL: %s (missing=%q in %q)"):format(msg, tostring(needle), tostring(haystack)))
    else
        passed = passed + 1
    end
end

local ns = {}
local files = {
    "Core/Init.lua",
    "Core/DB.lua",
    "Modules/Auras.lua",
    "Modules/Buffs.lua",
    "UI/Widgets.lua",
    "UI/BuffBar.lua",
    "Core/Boot.lua",
}
for _, f in ipairs(files) do
    local chunk, err = loadfile(f)
    if not chunk then error("Syntax error in " .. f .. ": " .. tostring(err)) end
    chunk("MoonhoofsAddon", ns)
end

-- 1. Forever guard & Bindings.xml globals
assertEq(ns.TITLE, "Moonhoof's Addon", "title is Moonhoof's Addon")
assertEq(ns.disabled, false, "enabled on Forever project 18")
assertEq(BINDING_HEADER_MOONHOOFSADDON, "Moonhoof's Addon", "binding header matches display title")
assertEq(_G["BINDING_NAME_CLICK MoonhoofsBuffBar_MotW:LeftButton"], "Smart Mark of the Wild", "MotW binding name")
assertEq(_G["BINDING_NAME_CLICK MoonhoofsBuffBar_Thorns:LeftButton"], "Smart Thorns", "Thorns binding name")

-- Non-Forever client guard check in fresh ns
local prevProj = _G.WOW_PROJECT_ID
_G.WOW_PROJECT_ID = 1
local nsRetail = {}
assert(loadfile("Core/Init.lua"))("MoonhoofsAddon", nsRetail)
assertEq(nsRetail.disabled, true, "disabled on non-Forever client")
_G.WOW_PROJECT_ID = prevProj

-- 2. Druid class check
mock.state.class = "DRUID"
assertEq(ns.IsDruid(), true, "IsDruid true for DRUID")
mock.state.class = "MAGE"
assertEq(ns.IsDruid(), false, "IsDruid false for MAGE")
mock.state.class = "DRUID"

-- 3. DB defaults
local acct, ch = ns.DB.Init({}, {})
assertEq(acct.schema, 1, "account schema 1")
assertEq(ch.buffBar.enabled, true, "buffBar enabled default")
assertEq(ch.buffBar.driveby, true, "driveby enabled default")
assertEq(ch.buffBar.includePets, false, "includePets disabled default")
assertEq(ch.buffBar.refreshSeconds, 0, "refreshSeconds 0 default")
assertEq(ch.motw.mod, "shift", "motw mod default shift")
assertEq(ch.thorns.mod, "shift", "thorns mod default shift")

-- Helper to reset player buffs
local function setBuff(unit, spell, expTime)
    mock.state.units[unit].auras = mock.state.units[unit].auras or {}
    mock.state.units[unit].auras[spell] = { name = spell, expirationTime = expTime }
end

-- 4. Self-expired MotW & Thorns priority (even when allies need buff)
mock.ResetState()
mock.state.inGroup = true
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "Buddy", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 16, spellRange = true, auras = {},
}
local pMotW = ns.Buffs.Plan("motw")
local pThorns = ns.Buffs.Plan("thorns")
assertEq(pMotW.action, "self", "MotW prioritizes self when missing")
assertEq(pMotW.macrotext, "/cast [@player] Mark of the Wild", "MotW self macro")
assertEq(pThorns.action, "self", "Thorns prioritizes self when missing")
assertEq(pThorns.macrotext, "/cast [@player] Thorns", "Thorns self macro")

-- 5. Gift of the Wild satisfies Mark of the Wild
setBuff("player", "Gift of the Wild", mock.state.now + 3000)
setBuff("party1", "Gift of the Wild", mock.state.now + 3000)
local pGotW = ns.Buffs.Plan("motw")
assertEq(pGotW.action, "idle", "Gift of the Wild satisfies MotW on self and party1")
assertEq(pGotW.selfAura.name, "Gift of the Wild", "records Gift of the Wild aura name")

-- 6. Closest party/raid selection via UnitDistanceSquared
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
setBuff("player", "Thorns", mock.state.now + 600)
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "Far", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 400, spellRange = true, auras = {},
}
mock.state.units.party2 = {
    exists = true, guid = "Player-3", name = "Near", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 25, spellRange = true, auras = {},
}
mock.state.units.party3 = {
    exists = true, guid = "Player-4", name = "Mid", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 100, spellRange = true, auras = {},
}
local pNear = ns.Buffs.Plan("motw")
assertEq(pNear.action, "ally", "MotW targets closest ally")
assertEq(pNear.unit, "party2", "picked party2 (distSq=25)")
assertEq(pNear.unitName, "Near", "unitName Near")
assertEq(pNear.macrotext, "/cast [mod:shift,@player][@party2,help,nodead][@player] Mark of the Wild", "non-nameplate ally macro")

local pNearThorns = ns.Buffs.Plan("thorns")
assertEq(pNearThorns.unit, "party2", "Thorns also picks closest ally")
assertContains(pNearThorns.macrotext, "[@party2,help,nodead]", "Thorns ally macro")

-- 7. Dungeon fallback via CheckInteractDistance when UnitDistanceSquared unavailable
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "FollowRange", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = nil, interact = { [4] = true }, spellRange = true, auras = {},
}
mock.state.units.party2 = {
    exists = true, guid = "Player-3", name = "DuelRange", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = nil, interact = { [3] = true, [2] = true, [4] = true }, spellRange = true, auras = {},
}
local pDungeon = ns.Buffs.Plan("motw")
assertEq(pDungeon.unit, "party2", "CheckInteractDistance fallback prefers closer bucket (party2)")
assertEq(pDungeon.distance, 100, "duel range bucket score 100")

-- 8. Skip dead, offline, hostile, OOR, already-buffed, non-player NPC + outOfRange count
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "Dead", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = true, visible = true,
    distSq = 1, spellRange = true, auras = {},
}
mock.state.units.party2 = {
    exists = true, guid = "Player-3", name = "Offline", isPlayer = true,
    isFriend = true, canAssist = true, connected = false, dead = false, visible = true,
    distSq = 2, spellRange = true, auras = {},
}
mock.state.units.party3 = {
    exists = true, guid = "Player-4", name = "OOR", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 3, spellRange = false, auras = {},
}
mock.state.units.party4 = {
    exists = true, guid = "Player-5", name = "Buffed", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 4, spellRange = true, auras = { ["Mark of the Wild"] = { expirationTime = mock.state.now + 900 } },
}
mock.state.units.target = {
    exists = true, guid = "Creature-1", name = "Guard", isPlayer = false,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 1, spellRange = true, auras = {},
}
mock.state.units.focus = {
    exists = true, guid = "Player-6", name = "Hostile", isPlayer = true,
    isFriend = false, canAssist = false, connected = true, dead = false, visible = true,
    distSq = 1, spellRange = true, auras = {},
}
local pSkip = ns.Buffs.Plan("motw")
assertEq(pSkip.action, "idle", "no eligible ally -> idle in group")
assertEq(pSkip.outOfRange, 1, "counts 1 out-of-range unbuffed ally")

-- 9. GUID dedup preferring party1 over nameplate1
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "SameGuy", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 36, spellRange = true, auras = {},
}
mock.state.units.nameplate1 = {
    exists = true, guid = "Player-2", name = "SameGuy", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 36, spellRange = true, auras = {},
}
mock.state.nameplates = { { namePlateUnitToken = "nameplate1" } }
local pDedup = ns.Buffs.Plan("motw")
assertEq(pDedup.unit, "party1", "GUID dedup keeps party1 over nameplate1")
assertEq(pDedup.isNameplate, false, "not treated as nameplate")

-- 10. Nameplate /targetexact macro with [combat] guard & /targetlasttarget vs /cleartarget
mock.ResetState()
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
mock.state.units.nameplate1 = {
    exists = true, guid = "Player-99", name = "Stranger", realm = "Azuresong", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 16, spellRange = true, auras = {},
}
mock.state.nameplates = { { namePlateUnitToken = "nameplate1" } }
local pNPNoTarget = ns.Buffs.Plan("motw")
assertEq(pNPNoTarget.action, "ally", "solo nameplate picks ally")
assertEq(pNPNoTarget.isNameplate, true, "marked as nameplate")
assertEq(pNPNoTarget.fullName, "Stranger-Azuresong", "cross-realm full name")
assertContains(pNPNoTarget.macrotext, "[combat,@player] Mark of the Wild", "nameplate macro guards combat")
assertContains(pNPNoTarget.macrotext, "/stopmacro [mod:shift][combat]", "nameplate stopmacro in combat")
assertContains(pNPNoTarget.macrotext, "/targetexact Stranger-Azuresong", "nameplate targets exact full name")
assertContains(pNPNoTarget.macrotext, "/cleartarget", "clears target when no prior target")

mock.state.units.target = {
    exists = true, guid = "Creature-99", name = "Boar", isPlayer = false,
    isFriend = false, canAssist = false, connected = true, dead = false, visible = true,
}
local pNPWithTarget = ns.Buffs.Plan("motw")
assertContains(pNPWithTarget.macrotext, "/targetlasttarget", "restores prior target when target existed")

-- 11. Solo driveby fallback vs group idle
mock.ResetState()
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
local pSoloDriveby = ns.Buffs.Plan("motw")
assertEq(pSoloDriveby.action, "driveby", "solo with driveby enabled uses driveby")
assertContains(pSoloDriveby.macrotext, "/targetfriendplayer", "driveby macro uses /targetfriendplayer")

local pSoloNoDriveby = ns.Buffs.Plan("motw", { driveby = false })
assertEq(pSoloNoDriveby.action, "idle", "solo with driveby disabled stays idle")

mock.state.inGroup = true
local pGroupIdle = ns.Buffs.Plan("motw", { driveby = true })
assertEq(pGroupIdle.action, "idle", "group never uses /targetfriendplayer driveby")

-- 12. refreshSeconds threshold
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 60)
assertEq(ns.Buffs.Plan("motw", { refreshSeconds = 0 }).action, "idle", "60s left is active when refreshSeconds=0")
assertEq(ns.Buffs.Plan("motw", { refreshSeconds = 120 }).action, "self", "60s left triggers self when refreshSeconds=120")

-- 13. includePets toggle
mock.ResetState()
mock.state.inGroup = true
setBuff("player", "Thorns", mock.state.now + 600)
mock.state.units.partypet1 = {
    exists = true, guid = "Pet-1", name = "Voidwalker", isPlayer = false,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 9, spellRange = true, auras = {},
}
assertEq(ns.Buffs.Plan("thorns", { includePets = false }).action, "idle", "pets skipped when includePets=false")
local pPet = ns.Buffs.Plan("thorns", { includePets = true })
assertEq(pPet.action, "ally", "pets eligible when includePets=true")
assertEq(pPet.unit, "partypet1", "targets partypet1")

-- 14. Legacy IsSpellInRange numeric return (1/0)
mock.ResetState()
mock.state.spellRangeApi = "legacy"
mock.state.inGroup = true
setBuff("player", "Mark of the Wild", mock.state.now + 1800)
mock.state.units.party1 = {
    exists = true, guid = "Player-2", name = "LegacyIn", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 16, spellRange = 1, auras = {},
}
mock.state.units.party2 = {
    exists = true, guid = "Player-3", name = "LegacyOut", isPlayer = true,
    isFriend = true, canAssist = true, connected = true, dead = false, visible = true,
    distSq = 4, spellRange = 0, auras = {},
}
assertEq(ns.Buffs.Plan("motw").unit, "party1", "legacy IsSpellInRange handles 1/0")

-- 15. Combat lockdown safety & secret aura degradation
mock.ResetState()
ns.DB.Init({}, {})
ns.BuffBar.Refresh()
local bMotW = ns.BuffBar.Button("motw")
local bThorns = ns.BuffBar.Button("thorns")
assertTrue(bMotW ~= nil and bThorns ~= nil, "both buttons built")
local prevMacro = bMotW:GetAttribute("macrotext")

mock.state.units.player.auras["Mark of the Wild"] = mock.state.secretSentinel
local pSecret = ns.Buffs.Plan("motw")
assertEq(pSecret.action, "hidden", "secret aura degrades to hidden")
assertEq(pSecret.macrotext, "/cast [@player] Mark of the Wild", "hidden defaults to self cast macro")

mock.state.inCombat = true
assertEq(ns.BuffBar.Refresh(), false, "Refresh deferred in combat")
assertEq(ns.BuffBar.SetKey("motw", "F"), false, "SetKey refused in combat")
-- PreClick must not throw or call SetAttribute in combat
bMotW:GetScript("PreClick")(bMotW)
assertEq(bMotW:GetAttribute("macrotext"), prevMacro, "macrotext unchanged during combat lockdown")
mock.state.inCombat = false
ns.Fire("WOW_PLAYER_REGEN_ENABLED")

-- Unlearned Thorns check (e.g. level 1 Druid)
mock.ResetState()
mock.state.known = { ["Mark of the Wild"] = true, ["Thorns"] = false }
assertEq(ns.Buffs.Plan("thorns").action, "unlearned", "Thorns marked unlearned when MotW known and Thorns unknown")

-- 16. Keybind Super/Meta refusal & slash commands
mock.ResetState()
ns.DB.Init({}, {})
ns.BuffBar.Refresh()
assertEq(ns.BuffBar.IsForbiddenKey("SUPER-F"), true, "SUPER-F forbidden")
assertEq(ns.BuffBar.IsForbiddenKey("LMETA-1"), true, "LMETA-1 forbidden")
assertEq(ns.BuffBar.SetKey("motw", "SUPER-G"), false, "SetKey refuses SUPER-G")
assertEq(ns.BuffBar.SetKey("motw", "f"), true, "SetKey accepts f")
assertEq(ns.db.char.motw.key, "F", "key normalized uppercase")
assertEq(mock.state.overrides["F"], "MoonhoofsBuffBar_MotW", "override binding registered")

local slash = SlashCmdList.MOONHOOFSADDON
slash("lock")
assertEq(ns.db.char.buffBar.locked, true, "slash lock")
slash("unlock")
assertEq(ns.db.char.buffBar.locked, false, "slash unlock")
slash("driveby")
assertEq(ns.db.char.buffBar.driveby, false, "slash driveby toggles off")
slash("pets")
assertEq(ns.db.char.buffBar.includePets, true, "slash pets toggles on")
slash("refresh 180")
assertEq(ns.db.char.buffBar.refreshSeconds, 180, "slash refresh sets 180")
slash("thorns ctrl")
assertEq(ns.db.char.thorns.mod, "ctrl", "slash thorns ctrl sets mod")
slash("thorns key g")
assertEq(ns.db.char.thorns.key, "G", "slash thorns key g")
assertEq(mock.state.overrides["G"], "MoonhoofsBuffBar_Thorns", "thorns override binding registered")
slash("hide")
assertEq(ns.BuffBar.Frame():IsShown(), false, "slash hide hides bar")
slash("show")
assertEq(ns.BuffBar.Frame():IsShown(), true, "slash show shows bar")

realPrint(("Moonhoof's Addon tests: %d passed, %d failed"):format(passed, failed))
if failed > 0 then os.exit(1) end
