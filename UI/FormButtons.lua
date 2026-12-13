-- Form buttons (Druid bar, off by default): one secure button per form you
-- know, each running its own "/cast <Form>" line, with the mana cost and how
-- many shifts you can afford under it.
--
-- Off by default because Blizzard's own stance bar already holds your forms;
-- turn it on if you'd rather have them next to the buff button. The buttons
-- only change out of combat; the cost text still updates in combat when the
-- game lets the addon read your mana. Pressing the button of the form you're
-- in leaves it (that is what /cast of an active form does).
local _, ns = ...
local UI = ns.UI

local FB = {}
ns.FormButtons = FB
FB.MAX = 6

local buttons = {} -- slot -> button
local function cfg() return ns.db.char.formButtons end

local function make(i)
    local cell = ns.DruidBar.Cell("form" .. i, 10 + i)
    local b = CreateFrame("Button", "MoonhoofsFormButton" .. i, cell, "SecureActionButtonTemplate, BackdropTemplate")
    ns.DruidBar.Decorate(b, cell, ns.NEUTRAL_ICON)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("useOnKeyDown", false)
    b.cell = cell
    b:SetScript("OnEnter", function(s)
        if not s.spell then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText(s.spell, 1, 0.82, 0)
        local cost = ns.Auras.ManaCost(s.spell)
        GameTooltip:AddLine(cost and ("Costs " .. cost .. " mana.") or "Cost hidden right now.", 1, 1, 1)
        GameTooltip:AddLine("One press: shift (or leave the form if you're in it). Out of combat changes only.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons[i] = b
    return b
end

function FB.Wanted()
    return ns.Features.On("formButtons") and ns.isDruid or false
end

-- Text updates (safe in combat).
function FB.Update()
    local mana = ns.Druid.Mana()
    for _, b in pairs(buttons) do
        if b.spell then
            local cost = ns.Auras.ManaCost(b.spell)
            b.status:SetText(cost and (cost .. " mana") or UI.Hex(UI.C.dim) .. "cost hidden|r")
            if cost and cost > 0 and mana then
                local n = math.floor(mana / cost)
                b.stock:SetText((n == 0 and UI.Hex(UI.C.bad) or UI.Hex(UI.C.dim)) .. n .. " shifts|r")
            else
                b.stock:SetText("")
            end
            ns.DruidBar.SetLook(b, not (cost and mana and cost > mana))
        end
    end
end

-- Re-aim and lay out (out of combat only).
function FB.Refresh()
    if InCombatLockdown() or not ns.db then return end
    local want = FB.Wanted()
    if not want and not next(buttons) then return end -- never built while off
    local known = want and ns.Druid.KnownForms() or {}
    for i = 1, FB.MAX do
        local f = known[i]
        local b = buttons[i] or (f and make(i))
        if b then
            if f then
                b.spell, b.key = f.spell, f.key
                b:SetAttribute("type", "macro")
                b:SetAttribute("macrotext", "/cast " .. f.spell)
                b.icon:SetTexture(ns.Progress.Icon(f.spell))
                b.cell.want = true
            else
                b.spell, b.key = nil, nil
                b:SetAttribute("type", nil)
                b:SetAttribute("macrotext", nil)
                b.cell.want = false
            end
        end
    end
    ns.DruidBar.Layout()
    FB.Update()
end

function FB.Buttons() return buttons end
