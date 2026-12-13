-- Shared ink helpers for CombatAwareness's bodycam HUD pieces. Same look as Preem Bodycam's overlay:
-- Rajdhani font, Medium, upper case, soft black drop shadow.

local U = {}

U.FONT = "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"

U.PALETTES = {
    { name = "Netrunner (teal)",   main = { 0.31, 0.94, 0.78 }, dim = { 0.20, 0.67, 0.55 }, faint = { 0.16, 0.47, 0.39 }, threat = { 0.95, 0.22, 0.18 } },
    { name = "NCPD (white)",       main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.55, 0.55, 0.55 }, threat = { 0.90, 0.12, 0.12 } },
    { name = "MaxTac (white/red)", main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.55, 0.30, 0.30 }, threat = { 0.90, 0.12, 0.12 } },
    { name = "Trauma Team (blue)", main = { 0.40, 0.86, 0.96 }, dim = { 0.70, 0.88, 0.94 }, faint = { 0.30, 0.55, 0.62 }, threat = { 0.95, 0.25, 0.20 } },
    { name = "Civilian (white)",   main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.50, 0.50, 0.50 }, threat = { 0.95, 0.30, 0.20 } },
    { name = "Arasaka (white/red)", main = { 0.95, 0.95, 0.96 }, dim = { 0.64, 0.64, 0.68 }, faint = { 0.45, 0.12, 0.14 }, threat = { 0.89, 0.11, 0.15 } },
    { name = "Militech (amber)",   main = { 0.96, 0.78, 0.28 }, dim = { 0.72, 0.62, 0.34 }, faint = { 0.45, 0.47, 0.28 }, threat = { 0.95, 0.30, 0.15 } },
    { name = "System Reaper (bone/crimson)", main = { 0.80, 0.81, 0.84 }, dim = { 0.50, 0.51, 0.56 }, faint = { 0.26, 0.22, 0.30 }, threat = { 0.70, 0.06, 0.12 } },
}

-- What Preem Bodycam shows right now, read from its widgets by feed.lua (design and the text insets,
-- which move inwards with Sensor Crop). Defaults are its plain insets.
U.bodycam = { style = nil, IX = 150, IY = 170 }
U.STYLE_PALETTE = { net = 1, ncpd = 2, maxtac = 3, tt = 4, civ = 5, arasaka = 6, militech = 7, reaper = 8 }
U.skin = nil   -- "arasaka" / "militech" while one of our corp designs replaces Preem Bodycam's text

-- cfg.compassPalette: 0 = match the bodycam design, otherwise an index into U.PALETTES
function U.palette(cfg)
    local i = cfg.compassPalette or 0
    if i == 0 then i = U.STYLE_PALETTE[U.skin or U.bodycam.style or ""] or 1 end
    return U.PALETTES[i] or U.PALETTES[1]
end

-- ---------------------------------------------------------------- System Reaper's colours
-- One set of tables for every file that draws in them: reaper.lua, feed.lua, and palette 8 above (the
-- compass and the equipment panel). U.reaperTheme refills them in place, so whatever is built afterwards
-- comes out in the chosen colours:
--   1  bone and crimson: Reaper's own
--   2  Night City: the game HUD's colours in Reaper's layout - its red for labels, its blue for values,
--      its combat red for alerts. Read from HUD Painter when that mod is installed (a recoloured game HUD
--      is followed), otherwise the game's stock values.
local OWN = {
    bone = { 0.84, 0.84, 0.87 }, ash = { 0.56, 0.56, 0.62 }, soot = { 0.42, 0.41, 0.50 }, crimson = { 0.80, 0.12, 0.18 },
    ember = { 0.93, 0.36, 0.30 }, violet = { 0.62, 0.60, 0.72 }, amber = { 0.92, 0.80, 0.58 }, blood = { 0.97, 0.16, 0.20 },
    spectre = { 0.72, 0.79, 0.88 },   -- the shroud: bone gone cold
    main = { 0.80, 0.81, 0.84 }, dim = { 0.50, 0.51, 0.56 }, faint = { 0.26, 0.22, 0.30 }, threat = { 0.70, 0.06, 0.12 },
}
-- which of the game's "MainColors" stands in for each
local NIGHT = {
    bone = "Blue", ash = "Red", soot = "MildRed", crimson = "CombatRedNoHDR", ember = "Warning", violet = "MediumBlue",
    amber = "Yellow", blood = "ActiveRed", spectre = "Neutral",
    main = "Blue", dim = "DarkBlue", faint = "MildBlue", threat = "CombatRedNoHDR",
}
local STOCK = {
    Red = { 1.1761, 0.3809, 0.3476 }, ActiveRed = { 1.3698, 0.4437, 0.4049 }, MildRed = { 0.6824, 0.2314, 0.2118 },
    CombatRedNoHDR = { 1.0, 0.2437, 0.2049 }, Blue = { 0.3686, 0.9647, 1.0 }, MildBlue = { 0.2039, 0.5686, 0.5922 },
    DarkBlue = { 0.3020, 0.6902, 0.6471 }, MediumBlue = { 0.3216, 0.8667, 0.8745 }, Yellow = { 1.1192, 0.8441, 0.2565 },
    Warning = { 0.9725, 0.4157, 0.1961 }, Neutral = { 0.7529, 0.7843, 0.8118 },
}
U.REAPER = {}
for k, c in pairs(OWN) do U.REAPER[k] = { c[1], c[2], c[3] } end
do
    local p = U.PALETTES[8]
    p.main, p.dim, p.faint, p.threat = U.REAPER.main, U.REAPER.dim, U.REAPER.faint, U.REAPER.threat
end

-- the game HUD's colours as HUD Painter has them now: { Red = { r, g, b }, ... }, or nil without that mod
local function hudPainterColours()
    local out, n = {}, 0
    pcall(function()
        local store
        pcall(function() store = HudPainterStorage.Get() end)
        if not store then store = Game.GetScriptableServiceContainer():GetService("HudPainter.HudPainterStorage") end
        for _, it in ipairs(store:GetActivePresetData()) do
            local kind = 0
            pcall(function() kind = EnumInt(it.type) end)
            local name = tostring(it.name):match("^MainColors%.(.+)$")
            if kind == 0 and name then
                local c = it.presetColor
                local r, g, b = tonumber(c.Red), tonumber(c.Green), tonumber(c.Blue)
                if r and g and b then out[name] = { r, g, b }; n = n + 1 end
            end
        end
    end)
    return n >= 20 and out or nil
end

-- Refill System Reaper's colours for cfg.reaperPalette. Returns a line for the log saying where they came from.
function U.reaperTheme(cfg)
    local night = (cfg.reaperPalette or 1) == 2
    local game, src = nil, "bone and crimson"
    if night then
        game = hudPainterColours()
        src = game and "Night City, the game HUD's colours as HUD Painter has them" or "Night City, the game HUD's stock colours"
    end
    for k, own in pairs(OWN) do
        local c = own
        if night then c = (game and game[NIGHT[k]]) or STOCK[NIGHT[k]] or own end
        local t = U.REAPER[k]
        t[1], t[2], t[3] = c[1], c[2], c[3]
    end
    return src
end

function U.color(c, a) return HDRColor.new({ Red = c[1], Green = c[2], Blue = c[3], Alpha = a or 1.0 }) end
function U.vec2(x, y) return Vector2.new({ X = x, Y = y }) end
function U.valid(w) return w ~= nil and IsDefined(w) end

function U.viewport()
    local W, H = 3840, 2160
    pcall(function()
        local res = Game.GetSettingsSystem():GetVar("/video/display", "Resolution"):GetValue()
        local rw, rh = res:match("(%d+)x(%d+)")
        rw, rh = tonumber(rw), tonumber(rh)
        if rw and rh and rw > 0 and rh > 0 then W, H = rw, rh end
    end)
    return W, H
end

-- Preem Bodycam's own metrics, in raw HUD pixels (it does not scale by resolution):
-- text 38 px (small) / 50 px (big) x Text Scale, 46 px line gap x Text Scale, insets 150 / 170 px.
-- cfg.textScale is ours (default a touch above a 0.6 bodycam). s = geometry factor (1.0 at 0.6 x 1.25).
function U.metrics(cfg)
    local W, H = U.viewport()
    local sc = cfg.textScale or 0.65
    return {
        W = W, H = H, sc = sc,
        small = math.floor(38 * sc), big = math.floor(50 * sc), gap = math.floor(46 * sc),
        IX = U.bodycam.IX or 150, IY = U.bodycam.IY or 170,
        s = sc / 0.6 * 0.8,
    }
end

local function finish(w, name, parent, anchor)
    w:SetName(name)
    w:SetAnchor(anchor or inkEAnchor.TopLeft)
    pcall(function() w:SetInteractive(false) end)
    if parent then w:Reparent(parent, -1) end
    return w
end

function U.size(w, x, y)
    if not pcall(function() w:SetSize(U.vec2(x, y)) end) then pcall(function() w:SetSize(x, y) end) end
end

function U.anchorPoint(w, x, y)
    if not pcall(function() w:SetAnchorPoint(U.vec2(x, y)) end) then pcall(function() w:SetAnchorPoint(x, y) end) end
end

function U.place(w, x, y) w:SetTranslation(U.vec2(x, y)) end

function U.canvas(name, parent, anchor)
    return finish(inkCanvas.new(), name, parent, anchor or inkEAnchor.Fill)
end

function U.rect(name, parent, anchor, w, h, c, a, ax, ay)
    local r = finish(inkRectangle.new(), name, parent, anchor)
    U.size(r, w, h)
    U.anchorPoint(r, ax or 0, ay or 0)
    r:SetTintColor(U.color(c))
    r:SetOpacity(a or 1)
    return r
end

function U.text(name, parent, anchor, size, c, ax, ay, align)
    local t = finish(inkText.new(), name, parent, anchor)
    t:SetFontFamily(U.FONT)
    t:SetFontStyle("Medium")
    t:SetFontSize(math.floor(size))
    pcall(function() t:SetLetterCase(textLetterCase.UpperCase) end)
    pcall(function() t:SetFitToContent(true) end)
    U.anchorPoint(t, ax or 0, ay or 0)
    if align == "right" then pcall(function() t:SetHorizontalAlignment(textHorizontalAlignment.Right) end)
    elseif align == "center" then pcall(function() t:SetHorizontalAlignment(textHorizontalAlignment.Center) end) end
    t:SetTintColor(U.color(c))
    t:SetText("")
    return t
end

-- text + soft drop shadow (Preem Bodycam style). Returns a Lua table { t, sh }.
function U.label(name, parent, anchor, size, c, ax, ay, align)
    local sh = U.text(name .. "_sh", parent, anchor, size, { 0, 0, 0 }, ax, ay, align)
    sh:SetOpacity(0.75)
    local t = U.text(name, parent, anchor, size, c, ax, ay, align)
    return { t = t, sh = sh }
end

function U.placeLabel(l, x, y) U.place(l.sh, x + 3, y + 3); U.place(l.t, x, y) end
-- (a label with "hold" set keeps its text: for a line that something else is writing for the moment)
function U.setLabel(l, s) if l.last ~= s and not l.hold then l.last = s; l.t:SetText(s); l.sh:SetText(s) end end
function U.tintLabel(l, c) if l.tint ~= c then l.tint = c; l.t:SetTintColor(U.color(c)) end end

-- visibility cache kept outside the native widgets (they can't hold Lua fields)
local shown = setmetatable({}, { __mode = "k" })
function U.show(w, v) if shown[w] ~= v then shown[w] = v; w:SetVisible(v) end end
function U.showLabel(l, v) U.show(l.t, v); U.show(l.sh, v) end
function U.resetCache() shown = setmetatable({}, { __mode = "k" }) end

-- a widget's name as a plain string (several call forms, CET versions differ)
function U.nameOf(w)
    local nm
    pcall(function() nm = Game.NameToString(w:GetName()) end)
    if not nm or nm == "" or nm == "None" then pcall(function() nm = w:GetName().value end) end
    if not nm or nm == "" or nm == "None" then pcall(function() nm = NameToString(w:GetName()) end) end
    return nm or ""
end

-- iterate a compound widget's direct children: fn(child, name)
function U.children(parent, fn)
    local n = 0
    pcall(function() n = parent:GetNumChildren() end)
    for i = 0, n - 1 do
        local c
        pcall(function() c = parent:GetWidgetByIndex(i) end)
        if c then fn(c, U.nameOf(c)) end
    end
end

-- remove every direct child with this name (leftovers from a CET "Reload all mods")
function U.removeNamed(parent, name)
    if not U.valid(parent) then return 0 end
    local doomed = {}
    U.children(parent, function(c, nm) if nm == name then doomed[#doomed + 1] = c end end)
    for _, c in ipairs(doomed) do pcall(function() parent:RemoveChild(c) end) end
    return #doomed
end

-- a direct child by name (falls back to the engine's own lookup)
function U.child(parent, name)
    local found
    U.children(parent, function(c, nm) if not found and nm == name then found = c end end)
    if not found then pcall(function() found = parent:GetWidgetByPathName(name) end) end
    if not found then pcall(function() found = parent:GetWidget(name) end) end
    if found and not U.valid(found) then found = nil end
    return found
end

return U
