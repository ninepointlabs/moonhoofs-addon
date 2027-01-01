-- Minimal strict WoW Forever API mock for headless Lua 5.1 tests (Moonhoof's Addon).
local M = {}

local function makeWidget(kind, name, parent)
    local w = {
        _kind = kind, _name = name, _parent = parent,
        _shown = true, _attrs = {}, _scripts = {}, _children = {},
        _point = { "CENTER", nil, "CENTER", 0, 0 },
        _text = "", _desat = false, _border = nil,
    }
    local mt = {
        __index = function(self, k)
            local methods = {
                GetName = function() return self._name end,
                SetSize = function(s, x, y) s._w, s._h = x, y end,
                SetWidth = function(s, x) s._w = x end,
                SetHeight = function(s, y) s._h = y end,
                GetWidth = function(s) return s._w or 100 end,
                GetHeight = function(s) return s._h or 100 end,
                SetPoint = function(s, p, rel, rp, x, y) s._point = { p, rp or p, x or 0, y or 0 } end,
                GetPoint = function(s) return s._point[1], UIParent, s._point[2], s._point[3], s._point[4] end,
                ClearAllPoints = function() end,
                SetClampedToScreen = function() end,
                SetMovable = function() end,
                EnableMouse = function() end,
                RegisterForDrag = function() end,
                RegisterForClicks = function() end,
                SetBackdrop = function() end,
                SetBackdropColor = function() end,
                SetBackdropBorderColor = function(s, r, g, b, a) s._border = { r, g, b, a } end,
                SetTexture = function(s, t) s._texture = t end,
                SetTexCoord = function() end,
                SetDesaturated = function(s, v) s._desat = v and true or false end,
                SetHighlightTexture = function() end,
                SetFont = function() end,
                SetTextColor = function(s, r, g, b) s._color = { r, g, b } end,
                SetJustifyH = function() end,
                SetWordWrap = function() end,
                SetText = function(s, t) s._text = t end,
                GetText = function(s) return s._text end,
                SetAttribute = function(s, key, val)
                    if M.state.inCombat then error("SetAttribute blocked in combat: " .. tostring(key)) end
                    s._attrs[key] = val
                end,
                GetAttribute = function(s, key) return s._attrs[key] end,
                SetScript = function(s, ev, fn) s._scripts[ev] = fn end,
                GetScript = function(s, ev) return s._scripts[ev] end,
                RegisterEvent = function() end,
                StartMoving = function() end,
                StopMovingOrSizing = function() end,
                Show = function(s) s._shown = true end,
                Hide = function(s) s._shown = false end,
                SetShown = function(s, v) s._shown = v and true or false end,
                IsShown = function(s) return s._shown end,
                CreateTexture = function(s) return makeWidget("Texture", nil, s) end,
                CreateFontString = function(s) return makeWidget("FontString", nil, s) end,
            }
            return methods[k]
        end,
    }
    setmetatable(w, mt)
    if parent and parent._children then table.insert(parent._children, w) end
    return w
end

function M.ResetState()
    M.state = {
        now = 1000,
        class = "DRUID",
        inCombat = false,
        mana = 800,
        maxMana = 1000,
        inGroup = false,
        inRaid = false,
        units = {
            player = {
                exists = true, guid = "Player-1", name = "Moonhoof", realm = nil,
                isPlayer = true, isFriend = true, canAssist = true,
                connected = true, dead = false, visible = true,
                auras = {},
            },
        },
        nameplates = {},
        known = {
            ["Mark of the Wild"] = true,
            ["Thorns"] = true,
        },
        secretValues = {},
        secretSentinel = { _secret = true },
        overrides = {},
        prints = {},
        attrWritesInCombat = 0,
        spellRangeApi = "C_Spell", -- "C_Spell" | "legacy" | "none"
    }
    M.state.secretValues[M.state.secretSentinel] = true
end

M.ResetState()

function M.Install()
    _G.WOW_PROJECT_CAMELOT = 18
    _G.WOW_PROJECT_ID = 18
    _G.UIParent = makeWidget("Frame", "UIParent", nil)
    _G.GameTooltip = makeWidget("GameTooltip", "GameTooltip", UIParent)
    _G.GameTooltip.SetOwner = function() end
    _G.GameTooltip.SetText = function() end
    _G.GameTooltip.AddLine = function() end
    _G.GameTooltip.Show = function() end
    _G.GameTooltip.Hide = function() end
    _G.SlashCmdList = {}

    _G.print = function(msg) table.insert(M.state.prints, tostring(msg)) end
    _G.CreateFrame = function(kind, name, parent) return makeWidget(kind, name, parent) end
    _G.GetTime = function() return M.state.now end
    _G.UnitClass = function(u)
        if u == "player" then return M.state.class, M.state.class, 11 end
        return nil
    end
    _G.UnitPower = function(_, pt) return pt == 0 and M.state.mana or 0 end
    _G.UnitPowerMax = function(_, pt) return pt == 0 and M.state.maxMana or 100 end
    _G.InCombatLockdown = function() return M.state.inCombat end
    _G.IsInGroup = function() return M.state.inGroup or M.state.inRaid end
    _G.IsInRaid = function() return M.state.inRaid end
    _G.IsSpellKnown = function(name) return M.state.known[name] and true or false end
    _G.issecretvalue = function(v) return v ~= nil and M.state.secretValues[v] == true end

    _G.UnitExists = function(u)
        local rec = M.state.units[u]
        return rec ~= nil and rec.exists ~= false
    end
    _G.UnitGUID = function(u)
        local rec = M.state.units[u]
        return rec and rec.guid or nil
    end
    _G.UnitName = function(u)
        local rec = M.state.units[u]
        if not rec then return nil end
        return rec.name, rec.realm
    end
    _G.UnitIsUnit = function(a, b)
        local ra, rb = M.state.units[a], M.state.units[b]
        if not ra or not rb then return false end
        if a == b then return true end
        return ra.guid ~= nil and ra.guid == rb.guid
    end
    _G.UnitIsPlayer = function(u)
        local rec = M.state.units[u]
        return rec and rec.isPlayer == true or false
    end
    _G.UnitIsFriend = function(_, u)
        local rec = M.state.units[u]
        return rec and rec.isFriend == true or false
    end
    _G.UnitCanAssist = function(_, u)
        local rec = M.state.units[u]
        return rec and rec.canAssist ~= false or false
    end
    _G.UnitIsConnected = function(u)
        local rec = M.state.units[u]
        return rec and rec.connected ~= false or false
    end
    _G.UnitIsDeadOrGhost = function(u)
        local rec = M.state.units[u]
        return rec and rec.dead == true or false
    end
    _G.UnitIsVisible = function(u)
        local rec = M.state.units[u]
        return rec and rec.visible ~= false or false
    end
    _G.UnitDistanceSquared = function(u)
        local rec = M.state.units[u]
        if not rec or rec.distSq == nil then return nil, false end
        return rec.distSq, rec.distChecked ~= false
    end
    _G.CheckInteractDistance = function(u, distIndex)
        local rec = M.state.units[u]
        if not rec or not rec.interact then return false end
        return rec.interact[distIndex] and true or false
    end
    _G.UnitInRange = function(u)
        local rec = M.state.units[u]
        if not rec then return false, true end
        if rec.inRange == nil then return false, false end
        return rec.inRange, true
    end

    _G.C_AddOns = { GetAddOnMetadata = function() return "0.1.0" end }
    _G.C_Spell = {
        IsSpellInRange = function(spell, u)
            if M.state.spellRangeApi ~= "C_Spell" then return nil end
            local rec = M.state.units[u]
            if not rec then return nil end
            if rec.spellRange ~= nil then
                if type(rec.spellRange) == "table" then return rec.spellRange[spell] end
                return rec.spellRange
            end
            return true
        end,
    }
    _G.IsSpellInRange = function(spell, u)
        if M.state.spellRangeApi ~= "legacy" then return nil end
        local rec = M.state.units[u]
        if not rec then return nil end
        if rec.spellRange ~= nil then
            if type(rec.spellRange) == "table" then return rec.spellRange[spell] end
            return rec.spellRange
        end
        return 1
    end
    _G.C_UnitAuras = {
        GetAuraDataBySpellName = function(u, name)
            local rec = M.state.units[u]
            if not rec or not rec.auras then return false end
            local v = rec.auras[name]
            if v == nil then return false end
            return v
        end,
    }
    _G.C_NamePlate = {
        GetNamePlates = function()
            return M.state.nameplates
        end,
    }
    _G.ClearOverrideBindings = function()
        if M.state.inCombat then error("ClearOverrideBindings blocked in combat") end
        M.state.overrides = {}
    end
    _G.SetOverrideBindingClick = function(_, _, key, name)
        if M.state.inCombat then error("SetOverrideBindingClick blocked in combat") end
        M.state.overrides[key] = name
    end
end

return M
