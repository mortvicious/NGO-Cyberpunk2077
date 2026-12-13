-- NGO - Night Vision: ink helpers (after System Reaper HUD's inkutil.lua, copied - no require across mods).
-- Rajdhani, the game HUD's own type; soft black drop shadow; caches kept in Lua so a widget is only touched
-- when something changed.

local I = {}

I.FONT = "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"

function I.color(c, a) return HDRColor.new({ Red = c[1], Green = c[2], Blue = c[3], Alpha = a or 1.0 }) end
function I.vec2(x, y) return Vector2.new({ X = x, Y = y }) end
function I.valid(w) return w ~= nil and IsDefined(w) end

-- the screen in pixels: the HUD layer draws in screen pixels (System Reaper HUD's hudfit.lua, "Units")
function I.viewport()
    local W, H = 3840, 2160
    pcall(function()
        local res = Game.GetSettingsSystem():GetVar("/video/display", "Resolution"):GetValue()
        local rw, rh = tostring(res):match("(%d+)x(%d+)")
        rw, rh = tonumber(rw), tonumber(rh)
        if rw and rh and rw > 0 and rh > 0 then W, H = rw, rh end
    end)
    return W, H
end

local function finish(w, name, parent)
    w:SetName(name)
    w:SetAnchor(inkEAnchor.TopLeft)
    pcall(function() w:SetInteractive(false) end)
    if parent then w:Reparent(parent, -1) end
    return w
end

function I.size(w, x, y)
    if not pcall(function() w:SetSize(I.vec2(x, y)) end) then pcall(function() w:SetSize(x, y) end) end
end

function I.anchorPoint(w, x, y)
    if not pcall(function() w:SetAnchorPoint(I.vec2(x, y)) end) then pcall(function() w:SetAnchorPoint(x, y) end) end
end

-- positions, sizes, opacity and tint are cached per widget (weak keys: widgets cannot hold Lua fields)
local cache = setmetatable({}, { __mode = "k" })
local function c(w) local e = cache[w]; if not e then e = {}; cache[w] = e end; return e end
function I.resetCache() cache = setmetatable({}, { __mode = "k" }) end

function I.place(w, x, y)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    local e = c(w)
    if e.x ~= x or e.y ~= y then e.x, e.y = x, y; w:SetTranslation(I.vec2(x, y)) end
end
function I.resize(w, x, y)
    x, y = math.max(1, math.floor(x + 0.5)), math.max(1, math.floor(y + 0.5))
    local e = c(w)
    if e.w ~= x or e.h ~= y then e.w, e.h = x, y; I.size(w, x, y) end
end
function I.show(w, v)
    local e = c(w)
    if e.v ~= v then e.v = v; w:SetVisible(v) end
end
function I.alpha(w, a)
    a = math.floor(math.max(0, math.min(1, a)) * 50 + 0.5) / 50
    local e = c(w)
    if e.a ~= a then e.a = a; w:SetOpacity(a) end
end
function I.tint(w, col)
    local e = c(w)
    if e.c ~= col then e.c = col; w:SetTintColor(I.color(col)) end
end

-- SetRotation: tried once under pcall; if this CET build lacks it, rotations are skipped from then on
local rotOk = nil
function I.rot(w, deg)
    if rotOk == nil then rotOk = pcall(function() w:SetRotation(deg) end); return end
    if rotOk then
        local e = c(w)
        if e.r ~= deg then e.r = deg; w:SetRotation(deg) end
    end
end

function I.canvas(name, parent)
    local cv = finish(inkCanvas.new(), name, parent)
    cv:SetAnchor(inkEAnchor.Fill)
    return cv
end

-- a rectangle; ax / ay = its anchor point (0.5, 0.5 = placed by its centre)
function I.rect(name, parent, w, h, col, a, ax, ay)
    local r = finish(inkRectangle.new(), name, parent)
    I.size(r, w, h)
    I.anchorPoint(r, ax or 0, ay or 0)
    r:SetTintColor(I.color(col))
    r:SetOpacity(a or 1)
    return r
end

function I.text(name, parent, size, col, ax, ay, align)
    local t = finish(inkText.new(), name, parent)
    t:SetFontFamily(I.FONT)
    t:SetFontStyle("Medium")
    t:SetFontSize(math.max(8, math.floor(size)))
    pcall(function() t:SetLetterCase(textLetterCase.UpperCase) end)
    pcall(function() t:SetFitToContent(true) end)
    I.anchorPoint(t, ax or 0, ay or 0)
    if align == "right" then pcall(function() t:SetHorizontalAlignment(textHorizontalAlignment.Right) end)
    elseif align == "center" then pcall(function() t:SetHorizontalAlignment(textHorizontalAlignment.Center) end) end
    t:SetTintColor(I.color(col))
    t:SetText("")
    return t
end

-- text + soft drop shadow: a Lua table { t, sh }
function I.label(name, parent, size, col, ax, ay, align, bold)
    local sh = I.text(name .. "_sh", parent, size, { 0, 0, 0 }, ax, ay, align)
    sh:SetOpacity(0.7)
    local t = I.text(name, parent, size, col, ax, ay, align)
    local l = { t = t, sh = sh, off = math.max(1, math.floor(size / 14)) }
    if bold then pcall(function() t:SetFontStyle("Semi-Bold"); sh:SetFontStyle("Semi-Bold") end) end
    return l
end
function I.placeLabel(l, x, y) I.place(l.sh, x + l.off, y + l.off); I.place(l.t, x, y) end
function I.setLabel(l, s) if l.last ~= s then l.last = s; l.t:SetText(s); l.sh:SetText(s) end end
function I.tintLabel(l, col) I.tint(l.t, col) end
function I.showLabel(l, v) I.show(l.t, v); I.show(l.sh, v) end
function I.alphaLabel(l, a) I.alpha(l.t, a); I.alpha(l.sh, 0.7 * a) end

-- a widget's name as a plain string (CET versions differ)
function I.nameOf(w)
    local nm
    pcall(function() nm = Game.NameToString(w:GetName()) end)
    if not nm or nm == "" or nm == "None" then pcall(function() nm = w:GetName().value end) end
    return nm or ""
end

-- remove every direct child with this name (leftovers from a CET "Reload all mods")
function I.removeNamed(parent, name)
    if not I.valid(parent) then return 0 end
    local n, doomed = 0, {}
    pcall(function() n = parent:GetNumChildren() end)
    for i = 0, n - 1 do
        local ch
        pcall(function() ch = parent:GetWidgetByIndex(i) end)
        if ch and I.nameOf(ch) == name then doomed[#doomed + 1] = ch end
    end
    for _, ch in ipairs(doomed) do pcall(function() parent:RemoveChild(ch) end) end
    return #doomed
end

return I
