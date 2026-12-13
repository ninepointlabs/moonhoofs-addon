-- Form HUD: what Blizzard's frame doesn't show a Druid in Bear or Cat Form.
--
--   * Mana while shifted, as a bar. The raw values go straight into the
--     StatusBar, so it keeps drawing in combat even when Forever hides the
--     numbers from addon code (StatusBars accept secret values; Formwise and
--     CompactDruidBar rely on the same thing). The number text says "hidden"
--     then.
--   * Energy and combo points in Cat Form, rage in Bear Form.
--   * Shifts left: how many times you can shift into each form you know with
--     the mana you have, from the cost the game reports (talents included).
--     A tick on the mana bar marks what one shift into your current form costs.
--   * A warning when you don't have the mana to shift back into this form.
--   * One hint line from your own state only (Clearcasting, 5 combo points,
--     low mana). It never reads the target's debuffs: Forever hides them in combat.
--
-- No energy tick spark: sources disagree whether Forever energy comes in ticks
-- (research/ADDON-SURVEY.md). Advice only: nothing here casts.
-- Off when the "formHud" feature is off: never built (or hidden), no ticker.
local _, ns = ...
local UI = ns.UI

local Hud = {}
ns.FormHud = Hud
Hud.W = 240

local hud, ticker
local lastCp = 0
local tickFrac -- last readable cost/max for the current form (kept while hidden)

local function cfg() return ns.db.char.hud end
local secret = function(v) return ns.Auras.IsSecret(v) end
local Safe = function(...) return ns.Auras.Safe(...) end

local function bar(parent, color)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetSize(Hud.W - 16, 12)
    b:SetStatusBarTexture(UI.WHITE)
    b:SetStatusBarColor(color[1], color[2], color[3], 1)
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0, 0, 0, 0.6)
    b.text = UI.Text(b, 10)
    UI.Font(b.text, 10, "OUTLINE")
    b.text:SetPoint("CENTER")
    b.text:SetJustifyH("CENTER")
    return b
end

local function build()
    if hud then return hud end
    hud = CreateFrame("Frame", "MoonhoofsAddonHud", UIParent, "BackdropTemplate")
    hud:SetSize(Hud.W, 104)
    hud:SetFrameStrata("MEDIUM")
    UI.Backdrop(hud, { 0.05, 0.05, 0.07, 0.82 }, UI.C.border)
    hud:SetMovable(true)
    hud:EnableMouse(true)
    hud:RegisterForDrag("LeftButton")
    hud:SetClampedToScreen(true)
    hud:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
    hud:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint()
        cfg().point = { point, rel, x, y }
    end)
    hud.title = UI.Text(hud, 11, UI.C.dim)
    hud.title:SetPoint("TOPLEFT", 8, -6)
    hud.title:SetWidth(Hud.W - 16)
    hud.title:SetWordWrap(false)
    hud.mana = bar(hud, { 0.2, 0.45, 1.0 })
    hud.mana:SetPoint("TOPLEFT", 8, -22)
    hud.tick = hud.mana:CreateTexture(nil, "OVERLAY")
    hud.tick:SetSize(2, 14)
    hud.tick:SetColorTexture(1, 1, 1, 0.9)
    hud.tick:Hide()
    hud.power = bar(hud, { 1.0, 0.85, 0.2 })
    hud.power:SetPoint("TOPLEFT", hud.mana, "BOTTOMLEFT", 0, -4)
    hud.pips = {}
    for i = 1, 5 do
        local p = hud:CreateTexture(nil, "ARTWORK")
        p:SetSize(14, 8)
        p:SetPoint("TOPLEFT", hud.power, "BOTTOMLEFT", (i - 1) * 18, -4)
        p:SetColorTexture(0.25, 0.25, 0.3, 1)
        hud.pips[i] = p
    end
    hud.cpText = UI.Text(hud, 10, UI.C.dim)
    hud.cpText:SetPoint("LEFT", hud.pips[5], "RIGHT", 8, 0)
    hud.shifts = UI.Text(hud, 10, UI.C.dim)
    hud.shifts:SetPoint("TOPLEFT", hud.power, "BOTTOMLEFT", 0, -16)
    hud.shifts:SetWidth(Hud.W - 16)
    hud.shifts:SetWordWrap(false)
    hud.warn = UI.Text(hud, 11, UI.C.bad)
    hud.warn:SetPoint("TOPLEFT", hud.shifts, "BOTTOMLEFT", 0, -3)
    hud.warn:SetWidth(Hud.W - 16)
    hud.hint = UI.Text(hud, 11, UI.C.good)
    hud.hint:SetPoint("TOPLEFT", hud.warn, "BOTTOMLEFT", 0, -2)
    hud.hint:SetWidth(Hud.W - 16)
    Hud.Place()
    hud:Hide()
    return hud
end

function Hud.Place()
    if not hud then return end
    hud:ClearAllPoints()
    local p = cfg().point
    if p then hud:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else hud:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end
    hud:SetScale(math.max(0.6, math.min(2, cfg().scale or 1)))
end

-- Raw power for a StatusBar (may be a secret value: the bar draws it anyway).
local function raw(pt)
    return Safe(UnitPower, "player", pt), Safe(UnitPowerMax, "player", pt)
end

local function feed(b, pt, label)
    local cur, max = raw(pt)
    if cur ~= nil and max ~= nil then
        pcall(b.SetMinMaxValues, b, 0, max)
        pcall(b.SetValue, b, cur)
    end
    if type(cur) == "number" and not secret(cur) and type(max) == "number" and not secret(max) then
        b.text:SetText(("%s %d / %d"):format(label, cur, max))
    else
        b.text:SetText(label .. " " .. UI.Hex(UI.C.dim) .. "hidden|r")
    end
end

-- "Cat 4 · Bear 6" (nil mana -> "hidden"). Pure enough to test: takes mana and a cost per form.
function Hud.ShiftsText(mana, forms)
    if #forms == 0 then return nil end
    if not mana then return "Shifts left: " .. UI.Hex(UI.C.dim) .. "hidden|r" end
    local parts = {}
    for _, f in ipairs(forms) do
        local label = (ns.Druid.FORM_LABELS[f.key] or f.key):gsub(" Form$", "")
        if f.cost and f.cost > 0 then
            table.insert(parts, label .. " " .. math.floor(mana / f.cost))
        elseif f.cost == 0 then
            table.insert(parts, label .. " free")
        end
    end
    if #parts == 0 then return nil end
    return "Shifts left: " .. table.concat(parts, " · ")
end

-- Should the HUD be up? (form known; caster form only when "only while shifted" is off)
function Hud.Wanted(form)
    if not ns.Features.On("formHud") or not ns.isDruid then return false end
    if not cfg().onlyShifted then return true end
    return form == "bear" or form == "cat" or form == "travel" or form == "aquatic"
end

function Hud.CheckCpSound(cp)
    if cfg().cpSound and type(cp) == "number" and cp >= 5 and lastCp < 5 and PlaySound then
        pcall(PlaySound, 8959) -- SOUNDKIT.RAID_WARNING
    end
    lastCp = type(cp) == "number" and cp or lastCp
end

function Hud.Update()
    if not hud then return end
    local form = ns.Druid.Form()
    if not Hud.Wanted(form) then hud:Hide() return end
    hud:Show()
    local spec = ns.DB.ActiveSpec()
    hud.title:SetText((ns.Druid.FORM_LABELS[form or "caster"] or "Form hidden") .. (spec and (UI.Hex(UI.C.dim) .. "  ·  " .. spec .. "|r") or ""))
    feed(hud.mana, 0, "Mana")
    -- Rage in bear, energy in cat; otherwise the second bar hides.
    local pt = (form == "bear" and 1) or (form == "cat" and 3) or nil
    hud.power:SetShown(pt ~= nil)
    if pt then
        hud.power:SetStatusBarColor(unpack(pt == 1 and { 0.9, 0.2, 0.2 } or { 1.0, 0.85, 0.2 }))
        feed(hud.power, pt, pt == 1 and "Rage" or "Energy")
    end
    -- Combo points (cat only).
    local cp = form == "cat" and ns.Druid.ComboPoints() or nil
    for i, p in ipairs(hud.pips) do
        p:SetShown(form == "cat")
        if cp and i <= cp then p:SetColorTexture(1, 0.45, 0.1, 1) else p:SetColorTexture(0.25, 0.25, 0.3, 1) end
    end
    hud.cpText:SetText(form == "cat" and (cp == nil and "combo points hidden" or "") or "")
    if form == "cat" then Hud.CheckCpSound(cp) end
    -- Shifts left and the cost tick.
    local mana, max = ns.Druid.Mana()
    local forms = {}
    for _, f in ipairs(ns.Druid.KnownForms()) do
        if f.key ~= "moonkin" and f.key ~= "tree" then
            table.insert(forms, { key = f.key, cost = ns.Druid.ShiftCost(f.key) })
        end
    end
    hud.shifts:SetText(Hud.ShiftsText(mana, forms) or "")
    local cost = (form and ns.Druid.FORM_SPELLS[form]) and ns.Druid.ShiftCost(form) or nil
    if cost and max and max > 0 then tickFrac = math.min(1, cost / max) end
    if tickFrac and ns.Druid.IsShifted(form) then
        hud.tick:ClearAllPoints()
        hud.tick:SetPoint("CENTER", hud.mana, "LEFT", tickFrac * (Hud.W - 16), 0)
        hud.tick:Show()
    else
        hud.tick:Hide()
    end
    -- Can't shift back?
    local warn = ""
    if cfg().manaWarn and ns.Druid.IsShifted(form) and ns.Druid.FORM_SPELLS[form] then
        local ok, m, c = ns.Druid.CanShiftBack(form)
        if ok == false then
            warn = ("Not enough mana to shift back into %s (%d needed, you have %d)"):format(ns.Druid.FORM_LABELS[form], c, m)
        end
    end
    hud.warn:SetText(warn)
    local hint, color = nil, nil
    if cfg().hint then hint, color = ns.Druid.Hint(form, spec) end
    hud.hint:SetText(hint and (UI.Hex(UI.C[color or "good"]) .. hint .. "|r") or "")
    local h = 22 + 12 + (pt and 16 or 0) + (form == "cat" and 12 or 0) + 16
    h = h + (warn ~= "" and hud.warn:GetStringHeight() + 4 or 0) + (hint and hud.hint:GetStringHeight() + 4 or 0) + 8
    hud:SetHeight(h)
end

-- Build, show/hide, start or stop the ticker to match the feature switch.
function Hud.Refresh()
    if not ns.db then return end
    local on = ns.Features.On("formHud") and ns.isDruid
    if not on then
        if ticker then ticker:Cancel() ticker = nil end
        if hud then hud:Hide() end
        return
    end
    build()
    Hud.Place()
    if not ticker then ticker = C_Timer.NewTicker(0.2, function() pcall(Hud.Update) end) end
    Hud.Update()
end

function Hud.Frame() return hud end
function Hud.Ticking() return ticker ~= nil end
