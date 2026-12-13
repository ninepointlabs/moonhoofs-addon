-- Toasts: one small note at the top of the screen (reminders, trainer note).
-- From Forever Rogue's HUD file. Never casts.
local _, ns = ...
local UI = ns.UI

local Toast = {}
ns.Toast = Toast

local toast, toastTimer
function Toast.Show(title, text, icon)
    if not toast then
        toast = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        toast:SetSize(340, 64)
        toast:SetPoint("TOP", UIParent, "TOP", 0, -140)
        toast:SetFrameStrata("DIALOG")
        UI.Backdrop(toast, { 0.05, 0.05, 0.07, 0.95 }, UI.C.border)
        toast.icon = toast:CreateTexture(nil, "ARTWORK")
        toast.icon:SetSize(40, 40)
        toast.icon:SetPoint("LEFT", 12, 0)
        toast.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        toast.title = UI.Text(toast, 13)
        toast.title:SetPoint("TOPLEFT", toast.icon, "TOPRIGHT", 10, 0)
        toast.title:SetWidth(270)
        toast.title:SetWordWrap(false)
        toast.text = UI.Text(toast, 11, UI.C.dim)
        toast.text:SetPoint("TOPLEFT", toast.title, "BOTTOMLEFT", 0, -3)
        toast.text:SetWidth(270)
        toast:EnableMouse(true)
        toast:SetScript("OnMouseUp", function() toast:Hide() end)
    end
    toast.icon:SetTexture(icon or ns.NEUTRAL_ICON)
    toast.title:SetText(UI.Hex(UI.Accent()) .. (title or "") .. "|r")
    toast.text:SetText(text or "")
    toast:SetHeight(math.max(64, 22 + toast.title:GetStringHeight() + toast.text:GetStringHeight()))
    toast:SetBackdropBorderColor(unpack(UI.Accent()))
    toast:Show()
    if toastTimer then toastTimer:Cancel() end
    toastTimer = C_Timer.NewTimer(8, function() toast:Hide() end)
end
