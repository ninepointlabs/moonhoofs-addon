-- Flat dark theme + minimal widget helpers matching Nine Point Labs Forever addons.
local _, ns = ...

local UI = {}
ns.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8x8"
UI.WHITE = WHITE

UI.C = {
    bg = { 0.051, 0.051, 0.078, 0.98 },
    card = { 0.086, 0.086, 0.122, 1 },
    border = { 0.165, 0.165, 0.220, 1 },
    softBorder = { 0.137, 0.137, 0.184, 1 },
    text = { 0.925, 0.925, 0.953 },
    dim = { 0.640, 0.640, 0.722 },
    good = { 0.431, 0.906, 0.627 },
    warn = { 1.00, 0.757, 0.302 },
    druid = { 1.00, 0.490, 0.039 },
}

function UI.Hex(c)
    return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

function UI.Backdrop(frame, bg, border)
    if not frame.SetBackdrop and Mixin and BackdropTemplateMixin then
        Mixin(frame, BackdropTemplateMixin)
    end
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        frame:SetBackdropColor(unpack(bg or UI.C.card))
        frame:SetBackdropBorderColor(unpack(border or UI.C.border))
    end
end

local FONT = "Fonts\\FRIZQT__.TTF"
function UI.Font(fs, size, flags)
    if fs and fs.SetFont then fs:SetFont(FONT, size or 13, flags or "") end
    return fs
end

function UI.Text(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    UI.Font(fs, size or 13)
    if fs.SetTextColor then fs:SetTextColor(unpack(color or UI.C.text)) end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    return fs
end
