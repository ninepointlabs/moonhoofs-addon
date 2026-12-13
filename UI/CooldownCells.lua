-- Cooldown cells on the Druid bar: your long cooldowns (Innervate, Rebirth,
-- Barkskin, Tranquility, Nature's Swiftness, Dash) as plain icons with
-- "ready" or the time left. They never cast.
--
-- Only spells you know, and only the ones ticked in Settings. The time comes
-- from the game's own cooldown (talents included); when Forever hides it in
-- combat the cell says "hidden" instead of guessing.
local _, ns = ...
local UI = ns.UI

local CC = {}
ns.CooldownCells = CC
CC.SPELLS = { "Innervate", "Rebirth", "Barkskin", "Tranquility", "Nature's Swiftness", "Dash" }

local cells = {} -- spell -> frame
local ticker

local function cfg() return ns.db.char.cooldowns end

-- "ready", "2m", "45s", or nil (hidden). Pure: takes seconds left.
function CC.Text(left)
    if left == nil then return nil end
    if left <= 0 then return "ready" end
    if left >= 60 then return math.ceil(left / 60) .. "m" end
    return math.ceil(left) .. "s"
end

local function make(spell, order)
    local cell = ns.DruidBar.Cell("cd:" .. spell, 20 + order)
    local f = CreateFrame("Button", nil, cell, "BackdropTemplate") -- plain button (no secure template): it never acts
    ns.DruidBar.Decorate(f, cell, ns.Progress.Icon(spell))
    f:EnableMouse(true)
    f.cell, f.spell = cell, spell
    f:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText(spell, 1, 0.82, 0)
        local rec = ns.Progress.SpellRecord(spell)
        if rec and rec.what then GameTooltip:AddLine(rec.what, 1, 1, 1, true) end
        GameTooltip:AddLine("Shows your cooldown only; it never casts.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cells[spell] = f
    return f
end

function CC.Wanted()
    return ns.Features.On("cooldowns") and ns.isDruid or false
end

function CC.Update()
    for spell, f in pairs(cells) do
        if f.cell.want then
            local t = CC.Text(ns.Auras.CooldownLeft(spell))
            f.status:SetText(spell == "Nature's Swiftness" and "Swiftness" or spell)
            if t == nil then f.stock:SetText(UI.Hex(UI.C.dim) .. "hidden|r")
            elseif t == "ready" then f.stock:SetText(UI.Hex(UI.C.good) .. "ready|r")
            else f.stock:SetText(UI.Hex(UI.C.warn) .. t .. "|r") end
            ns.DruidBar.SetLook(f, t == "ready")
        end
    end
end

-- Which spells get a cell (known and ticked).
function CC.Shown()
    local out = {}
    if not CC.Wanted() then return out end
    for _, spell in ipairs(CC.SPELLS) do
        if cfg().show[spell] ~= false and ns.Progress.Knows(spell) then table.insert(out, spell) end
    end
    return out
end

-- Plain frames, but they sit in the same bar as secure buttons, so layout
-- waits for combat to end too.
function CC.Refresh()
    if InCombatLockdown() or not ns.db then return end
    local list = CC.Shown()
    local want = {}
    for i, spell in ipairs(list) do
        want[spell] = true
        if not cells[spell] then make(spell, i) end
    end
    for spell, f in pairs(cells) do f.cell.want = want[spell] or false end
    if next(cells) then ns.DruidBar.Layout() end
    if #list > 0 and not ticker then
        ticker = C_Timer.NewTicker(1, function() pcall(CC.Update) end)
    elseif #list == 0 and ticker then
        ticker:Cancel()
        ticker = nil
    end
    CC.Update()
end

function CC.Ticking() return ticker ~= nil end
