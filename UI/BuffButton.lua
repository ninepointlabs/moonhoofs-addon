-- The buff button (first cell on the Druid bar): one press casts the next
-- buff on the queue (Modules/Buffs.lua): Mark of the Wild or Thorns, on you,
-- your group, then your friendly target, at a rank that lands.
--
-- Blizzard and Forever rules this follows:
--   * A secure action button does the cast; every cast is your click or key.
--   * It runs its own "/cast [@unit,help,nodead] Spell" line (the sister
--     addons found a type "spell" button didn't cast on Forever; a /cast line
--     did). Not a player macro, not /click.
--   * What it casts only changes out of combat. In combat it keeps the last
--     thing it had and says so; nothing reads other players' buffs in combat.
local _, ns = ...
local UI = ns.UI

local BB = {}
ns.BuffButton = BB
BB.NAME = "MoonhoofsBuffButton"
BB.ICON = "Interface\\Icons\\Spell_Nature_Regeneration"

local btn, cell, current, reason
local queue = {}

local function cfg() return ns.db.char.buffs end

function BB.Wanted()
    if not ns.Features.On("buffButton") or not ns.isDruid then return false end
    return ns.Progress.Knows("Mark of the Wild") or ns.Progress.Knows("Thorns")
end

local function label(e)
    if not e then return "" end
    if e.unit == "player" then return "you" end
    return e.name or e.unit
end

function BB.Build()
    if btn then return btn end
    cell = ns.DruidBar.Cell("buff", 1)
    btn = CreateFrame("Button", BB.NAME, cell, "SecureActionButtonTemplate, BackdropTemplate")
    ns.DruidBar.Decorate(btn, cell, BB.ICON)
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:SetAttribute("useOnKeyDown", false)
    btn:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText("Buff next" .. (current and (": " .. current.spell) or ""), 1, 0.82, 0)
        if current then
            GameTooltip:AddLine(("%s on %s (%s)."):format(current.cast, label(current), current.state == "expiring" and "running out" or "missing"), 1, 1, 1, true)
            for i = 2, math.min(#queue, 6) do
                GameTooltip:AddDoubleLine(UI.Hex(UI.C.dim) .. queue[i].spell .. "|r", UI.Hex(UI.C.dim) .. label(queue[i]) .. "|r")
            end
        else
            GameTooltip:AddLine("Nothing to do: " .. tostring(reason or "?") .. ".", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:AddLine("Click or press " .. (cfg().key or "your key (Settings > Features)") .. ": one cast per press. You first, then your group, then your friendly target.", 0.6, 0.6, 0.6, true)
        if InCombatLockdown() then GameTooltip:AddLine("In combat the button can't change until combat ends.", 1, 0.5, 0.3, true) end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    btn:HookScript("PostClick", function(_, _, down)
        if down then return end
        if current then ns.Buffs.MarkCast(current) end
        C_Timer.After(0.5, function() if not InCombatLockdown() then BB.Update() end end)
    end)
    return btn
end

-- Re-aim the secure button (out of combat only).
function BB.Update()
    if not btn then return end
    if InCombatLockdown() then
        btn.status:SetText(UI.Hex(UI.C.dim) .. "in combat|r")
        return
    end
    queue, reason = ns.Buffs.Queue()
    current = queue[1]
    if current then
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", ns.Buffs.MacroText(current))
        btn.icon:SetTexture(ns.Progress.Icon(current.spell))
        btn.status:SetText(label(current) .. (#queue > 1 and (UI.Hex(UI.C.dim) .. " +" .. (#queue - 1) .. "|r") or ""))
        btn.stock:SetText(UI.Hex(current.state == "expiring" and UI.C.warn or UI.C.info) .. (current.key == "motw" and "Mark" or "Thorns") .. "|r")
        ns.DruidBar.SetLook(btn, true)
    else
        btn:SetAttribute("type", nil)
        btn:SetAttribute("macrotext", nil)
        btn.icon:SetTexture(BB.ICON)
        btn.status:SetText(UI.Hex(UI.C.dim) .. (reason == "everyone is buffed" and "all buffed" or "nothing") .. "|r")
        btn.stock:SetText("")
        ns.DruidBar.SetLook(btn, false)
    end
end

function BB.Current() return current end
function BB.Queue() return queue end

-- Show or hide the cell to match the switch (out of combat only).
function BB.Refresh()
    if InCombatLockdown() or not ns.db then return end
    local want = BB.Wanted()
    if not want and not btn then return end -- never built while off
    BB.Build()
    cell.want = want
    if want then BB.Update() else
        btn:SetAttribute("type", nil)
        btn:SetAttribute("macrotext", nil)
    end
    ns.DruidBar.Layout()
    ns.DruidBar.ApplyKey(btn, BB.NAME, want and cfg().key or nil)
end

function BB.SetKey(key)
    if InCombatLockdown() then ns.Print("Can't change key bindings in combat.") return end
    cfg().key = key
    BB.Refresh()
    ns.Print(key and ("Buff button bound to " .. key .. ".") or "Buff button key cleared.")
end

function BB.StartKeyCapture()
    ns.DruidBar.CaptureKey("buff button", BB.SetKey)
end
