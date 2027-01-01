-- Compact draggable Druid Buff Bar with two secure smart buttons:
--   1. Mark of the Wild (MoonhoofsBuffBar_MotW)
--   2. Thorns           (MoonhoofsBuffBar_Thorns)
--
-- Secure attributes, layout, and override bindings only change out of combat.
local _, ns = ...
local UI = ns.UI

local Bar = {}
ns.BuffBar = Bar
Bar.CELL_W, Bar.CELL_H, Bar.HANDLE_H = 68, 76, 10
Bar.UPDATE_INTERVAL = 0.5

local BUTTON_NAMES = {
    motw = "MoonhoofsBuffBar_MotW",
    thorns = "MoonhoofsBuffBar_Thorns",
}

local holder
local cells = {}
local buttons = {}
local lastPlans = {}
local pending = false
local elapsed = 0

local function isSuper(key)
    if not key then return false end
    local u = tostring(key):upper()
    return u:find("SUPER", 1, true) ~= nil or u:find("META", 1, true) ~= nil
        or u:find("LMETA", 1, true) ~= nil or u:find("RMETA", 1, true) ~= nil
end
Bar.IsForbiddenKey = isSuper

function Bar.SetKey(which, key)
    if not BUTTON_NAMES[which] then return false end
    if InCombatLockdown() then
        ns.Print("Keybinds can only change out of combat.")
        return false
    end
    if key and isSuper(key) then
        ns.Print("Super/Meta keys are reserved by the desktop and refused.")
        return false
    end
    if not (ns.db and ns.db.char and ns.db.char[which]) then return false end
    ns.db.char[which].key = (key and key ~= "") and tostring(key):upper() or nil
    Bar.ApplyKeys()
    Bar.Update()
    return true
end

function Bar.ApplyKeys()
    if not holder or InCombatLockdown() or not ClearOverrideBindings then return end
    ClearOverrideBindings(holder)
    if not SetOverrideBindingClick then return end
    for _, key in ipairs(ns.Buffs.ORDER) do
        local cfg = ns.db and ns.db.char and ns.db.char[key]
        local btn = buttons[key]
        if cfg and cfg.enabled and cfg.key and btn and btn:GetName() then
            SetOverrideBindingClick(holder, true, cfg.key, btn:GetName(), "LeftButton")
        end
    end
end

local function cap(s)
    s = tostring(s or "shift")
    return s:sub(1, 1):upper() .. s:sub(2)
end

local function formatLeft(left)
    if not left or left <= 0 then return "Active" end
    if left >= 300 then
        return math.floor(left / 60) .. "m"
    end
    if left >= 60 then
        return math.floor(left / 60) .. "m " .. math.floor(left % 60) .. "s"
    end
    return math.floor(left) .. "s"
end

local function shortLabel(name)
    local s = tostring(name or "")
    if #s > 9 then
        return s:sub(1, 8) .. "."
    end
    return s
end

local function makeCell(key, order)
    local cell = CreateFrame("Frame", nil, holder)
    cell:SetSize(Bar.CELL_W, Bar.CELL_H)
    cell.order, cell.key, cell.want = order, key, false
    cell:Hide()
    cells[key] = cell
    return cell
end

local function decorate(btn, cell, icon, label)
    btn:SetSize(40, 40)
    btn:SetPoint("TOP", cell, "TOP", 0, 0)
    UI.Backdrop(btn, { 0, 0, 0, 0.78 }, UI.C.border)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 1, -1)
    btn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon:SetTexture(icon)
    if btn.SetHighlightTexture then
        btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    end
    btn.hk = UI.Text(btn, 10, { 1, 1, 1 })
    UI.Font(btn.hk, 10, "OUTLINE")
    btn.hk:SetPoint("TOPRIGHT", -2, -2)
    btn.line1 = UI.Text(cell, 10, UI.C.text)
    btn.line1:SetPoint("TOP", btn, "BOTTOM", 0, -3)
    btn.line1:SetJustifyH("CENTER")
    btn.line1:SetWordWrap(false)
    btn.line1:SetText(label)
    btn.line2 = UI.Text(cell, 9, UI.C.dim)
    btn.line2:SetPoint("TOP", btn.line1, "BOTTOM", 0, -1)
    btn.line2:SetJustifyH("CENTER")
    btn.line2:SetWordWrap(false)
end

local function applyPlanVisual(btn, plan, manaPct)
    if not btn or not plan then return end
    local spec = plan.spec
    local action = plan.action

    if action == "self" then
        if manaPct ~= nil and manaPct < 5 then
            btn.icon:SetDesaturated(true)
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(unpack(UI.C.border)) end
            btn.line2:SetText(UI.Hex(UI.C.dim) .. "Low mana|r")
        else
            btn.icon:SetDesaturated(false)
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(0.25, 0.90, 0.45, 1) end
            btn.line2:SetText(UI.Hex(UI.C.good) .. "You|r")
        end
    elseif action == "ally" then
        btn.icon:SetDesaturated(false)
        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(1.0, 0.65, 0.15, 1) end
        btn.line2:SetText(UI.Hex(UI.C.warn) .. shortLabel(plan.unitName) .. "|r")
    elseif action == "driveby" or action == "idle" then
        btn.icon:SetDesaturated(true)
        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(unpack(UI.C.softBorder)) end
        if plan.outOfRange and plan.outOfRange > 0 then
            btn.line2:SetText(UI.Hex(UI.C.dim) .. "OOR (" .. plan.outOfRange .. ")|r")
        else
            local left = plan.selfAura and plan.selfAura.left or nil
            btn.line2:SetText(UI.Hex(UI.C.dim) .. formatLeft(left) .. "|r")
        end
    elseif action == "unlearned" then
        btn.icon:SetDesaturated(true)
        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(unpack(UI.C.softBorder)) end
        btn.line2:SetText(UI.Hex(UI.C.dim) .. "Lv " .. spec.minLevel .. "|r")
    else
        btn.icon:SetDesaturated(false)
        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(unpack(UI.C.border)) end
        btn.line2:SetText(UI.Hex(UI.C.dim) .. "hidden|r")
    end
end

local function showTooltip(self, key)
    local spec = ns.Buffs.SPELLS[key]
    local plan = lastPlans[key] or ns.Buffs.Plan(key)
    local mod = (ns.db and ns.db.char and ns.db.char[key] and ns.db.char[key].mod) or "shift"

    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(spec.spell, 1, 0.82, 0)
    if plan.action == "self" then
        GameTooltip:AddLine("Click: Cast on you (expired or missing).", 0.43, 0.91, 0.63, true)
    elseif plan.action == "ally" then
        GameTooltip:AddLine("Click: Cast on " .. (plan.fullName or plan.unitName or plan.unit) .. " (closest eligible).", 1, 0.78, 0.25, true)
    elseif plan.action == "driveby" then
        GameTooltip:AddLine("Click: Target nearest friendly player and cast (out of combat).", 0.85, 0.85, 0.9, true)
    elseif plan.action == "idle" then
        GameTooltip:AddLine("Active on you; no eligible ally in range.", 0.75, 0.75, 0.8, true)
    elseif plan.action == "unlearned" then
        GameTooltip:AddLine("Learned at level " .. spec.minLevel .. ".", 0.75, 0.75, 0.8, true)
    else
        GameTooltip:AddLine("Aura state hidden; click casts on you.", 0.75, 0.75, 0.8, true)
    end
    GameTooltip:AddLine(cap(mod) .. "+Click: Always refresh on you.", 0.7, 0.85, 1)
    if plan.outOfRange and plan.outOfRange > 0 then
        GameTooltip:AddLine(plan.outOfRange .. " unbuffed ally(s) out of range.", 0.65, 0.65, 0.72)
    end
    GameTooltip:AddLine("Tip: Enable Friendly Nameplates (Shift+V) to pick the closest passerby.", 0.55, 0.55, 0.62, true)
    GameTooltip:Show()
end

function Bar.Build()
    if holder then return holder end
    holder = CreateFrame("Frame", "MoonhoofsBuffBar", UIParent)
    holder:SetSize(Bar.CELL_W * 2, Bar.CELL_H + Bar.HANDLE_H + 4)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)

    holder.handle = CreateFrame("Frame", nil, holder, "BackdropTemplate")
    holder.handle:SetHeight(Bar.HANDLE_H)
    holder.handle:SetPoint("TOPLEFT", 8, 0)
    holder.handle:SetPoint("TOPRIGHT", -8, 0)
    UI.Backdrop(holder.handle, { 0.28, 0.17, 0.08, 0.9 }, UI.C.softBorder)
    holder.handle:EnableMouse(true)
    holder.handle:RegisterForDrag("LeftButton")
    holder.handle:SetScript("OnDragStart", function()
        if not InCombatLockdown() and ns.db and not ns.db.char.buffBar.locked then
            holder:StartMoving()
        end
    end)
    holder.handle:SetScript("OnDragStop", function()
        holder:StopMovingOrSizing()
        local point, _, rel, x, y = holder:GetPoint()
        if ns.db then
            ns.db.char.buffBar.point = { point, rel, x, y }
        end
    end)
    holder.handle:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Moonhoof's Buff Bar", 1, 0.82, 0)
        local locked = ns.db and ns.db.char.buffBar.locked
        GameTooltip:AddLine(locked and "Locked. Use /moonhoof unlock to drag." or "Drag this handle to move (out of combat).", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    holder.handle:SetScript("OnLeave", function() GameTooltip:Hide() end)

    for i, key in ipairs(ns.Buffs.ORDER) do
        local spec = ns.Buffs.SPELLS[key]
        local cell = makeCell(key, i)
        local btn = CreateFrame("Button", BUTTON_NAMES[key], cell, "SecureActionButtonTemplate, BackdropTemplate")
        decorate(btn, cell, spec.icon, spec.short)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetAttribute("useOnKeyDown", false)
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", "/cast [@player] " .. spec.spell)
        btn:SetScript("PreClick", function()
            if not InCombatLockdown() then
                Bar.UpdateButton(key)
            end
        end)
        btn:SetScript("OnEnter", function(s) showTooltip(s, key) end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        buttons[key] = btn
    end

    holder:SetScript("OnUpdate", function(_, dt)
        if not holder:IsShown() or InCombatLockdown() then return end
        elapsed = elapsed + (dt or 0)
        if elapsed >= Bar.UPDATE_INTERVAL then
            elapsed = 0
            Bar.Update()
        end
    end)

    Bar.Place()
    holder:Hide()
    return holder
end

function Bar.Place()
    if not holder then return end
    holder:ClearAllPoints()
    local p = ns.db and ns.db.char and ns.db.char.buffBar.point
    if p then
        holder:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        holder:SetPoint("CENTER", UIParent, "CENTER", 0, -185)
    end
end

function Bar.ResetPosition()
    if ns.db then ns.db.char.buffBar.point = nil end
    Bar.Place()
end

function Bar.UpdateButton(key)
    local btn = buttons[key]
    if not btn or not ns.db then return nil end
    local plan = ns.Buffs.Plan(key)
    if not plan then return nil end
    lastPlans[key] = plan

    if btn.hk then
        local cfg = ns.db.char[key]
        btn.hk:SetText((cfg and cfg.key) or "")
    end

    if not InCombatLockdown() then
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", plan.macrotext)
    end

    applyPlanVisual(btn, plan, ns.Auras.ManaPct())
    return plan
end

function Bar.Update()
    if not holder or not holder:IsShown() or not ns.db then return end
    for _, key in ipairs(ns.Buffs.ORDER) do
        if cells[key] and cells[key].want then
            Bar.UpdateButton(key)
        end
    end
end

function Bar.Refresh()
    if not ns.db then return false end
    if InCombatLockdown() then
        pending = true
        Bar.Update()
        return false
    end
    pending = false
    Bar.Build()

    local barOn = ns.db.char.buffBar.enabled and true or false
    local list = {}
    for _, key in ipairs(ns.Buffs.ORDER) do
        local c = cells[key]
        c.want = barOn and (ns.db.char[key].enabled and true or false)
        if c.want then
            table.insert(list, c)
        else
            c:Hide()
        end
    end
    table.sort(list, function(a, b) return a.order < b.order end)
    for i, c in ipairs(list) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", holder, "TOPLEFT", (i - 1) * Bar.CELL_W, -(Bar.HANDLE_H + 4))
        c:Show()
    end
    holder:SetWidth(math.max(1, #list) * Bar.CELL_W)
    holder:SetShown(#list > 0)
    Bar.ApplyKeys()
    Bar.Update()
    return true
end

function Bar.Frame() return holder end
function Bar.Button(key) return buttons[key] end
function Bar.LastPlan(key) return lastPlans[key] end

ns.On("WOW_PLAYER_REGEN_ENABLED", function()
    if pending then
        Bar.Refresh()
    else
        Bar.Update()
    end
end)
