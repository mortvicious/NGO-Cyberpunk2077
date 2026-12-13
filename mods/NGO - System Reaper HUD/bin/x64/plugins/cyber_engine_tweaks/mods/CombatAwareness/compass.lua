-- Bodycam compass (CombatAwareness): a heading tape at the top centre of the screen, drawn the same
-- way as Preem Bodycam's overlay (ink widgets on the HUD layer, Rajdhani font, soft drop shadow,
-- the overlay design's palette). Shows the bearing, the tracked objective / waypoint with its
-- distance, and red ticks towards NPCs whose attention on V is rising.
-- Built once, then only moved each frame; rebuilt automatically after a load.

local compass = {}

local FONT = "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"
local HALF_FOV = 75          -- degrees shown either side of the centre
local MAX_TICKS = 12         -- attention ticks pooled
local CARDINALS = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }

-- palettes follow Preem Bodycam's overlay designs (main, dim, faint, threat)
compass.PALETTES = {
    { name = "Netrunner (teal)",   main = { 0.31, 0.94, 0.78 }, dim = { 0.20, 0.67, 0.55 }, faint = { 0.16, 0.47, 0.39 }, threat = { 0.95, 0.22, 0.18 } },
    { name = "NCPD (white)",       main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.55, 0.55, 0.55 }, threat = { 0.90, 0.12, 0.12 } },
    { name = "MaxTac (white/red)", main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.55, 0.30, 0.30 }, threat = { 0.90, 0.12, 0.12 } },
    { name = "Trauma Team (blue)", main = { 0.40, 0.86, 0.96 }, dim = { 0.70, 0.88, 0.94 }, faint = { 0.30, 0.55, 0.62 }, threat = { 0.95, 0.25, 0.20 } },
    { name = "Civilian (white)",   main = { 0.93, 0.93, 0.93 }, dim = { 0.80, 0.80, 0.80 }, faint = { 0.50, 0.50, 0.50 }, threat = { 0.95, 0.30, 0.20 } },
}

local st = { root = nil, parent = nil, built = false, visible = false, palette = nil, w = {} }

-- ---------------------------------------------------------------- ink helpers
local function color(c, a) return HDRColor.new({ Red = c[1], Green = c[2], Blue = c[3], Alpha = a or 1.0 }) end
local function vec2(x, y) return Vector2.new({ X = x, Y = y }) end
local function valid(w) return w ~= nil and IsDefined(w) end

local function finish(w, name, parent, anchor)
    w:SetName(name)
    w:SetAnchor(anchor or inkEAnchor.TopLeft)
    pcall(function() w:SetInteractive(false) end)
    if parent then w:Reparent(parent, -1) end
    return w
end

local function setSize(w, x, y)
    if not pcall(function() w:SetSize(vec2(x, y)) end) then pcall(function() w:SetSize(x, y) end) end
end

local function setAnchorPoint(w, x, y)
    if not pcall(function() w:SetAnchorPoint(vec2(x, y)) end) then pcall(function() w:SetAnchorPoint(x, y) end) end
end

local function rect(name, parent, w, h, c, a)
    local r = finish(inkRectangle.new(), name, parent, inkEAnchor.TopCenter)
    setSize(r, w, h)
    setAnchorPoint(r, 0.5, 0)
    r:SetTintColor(color(c))
    r:SetOpacity(a or 1)
    return r
end

local function text(name, parent, size, c)
    local t = finish(inkText.new(), name, parent, inkEAnchor.TopCenter)
    t:SetFontFamily(FONT)
    t:SetFontStyle("Medium")
    t:SetFontSize(math.floor(size))
    pcall(function() t:SetLetterCase(textLetterCase.UpperCase) end)
    pcall(function() t:SetFitToContent(true) end)
    setAnchorPoint(t, 0.5, 0)
    t:SetTintColor(color(c))
    t:SetText("")
    return t
end

-- text with Preem Bodycam's soft drop shadow
local function label(name, parent, size, c)
    local sh = text(name .. "_sh", parent, size, { 0, 0, 0 })
    sh:SetOpacity(0.75)
    local t = text(name, parent, size, c)
    return { t = t, sh = sh }
end

local function place(w, x, y) w:SetTranslation(vec2(x, y)) end
local function placeLabel(l, x, y) place(l.sh, x + 3, y + 3); place(l.t, x, y) end
local function setLabel(l, s) if l.last ~= s then l.last = s; l.t:SetText(s); l.sh:SetText(s) end end   -- l is a Lua table, fine
-- visibility cache in a weak table (native widgets can't hold extra Lua fields)
local shown = setmetatable({}, { __mode = "k" })
local function show(w, v) if shown[w] ~= v then shown[w] = v; w:SetVisible(v) end end
local function showLabel(l, v) show(l.t, v); show(l.sh, v) end

-- ---------------------------------------------------------------- build
local function viewportH()
    local H = 2160
    pcall(function()
        local res = Game.GetSettingsSystem():GetVar("/video/display", "Resolution"):GetValue()
        local _, rh = res:match("(%d+)x(%d+)")
        rh = tonumber(rh)
        if rh and rh > 0 then H = rh end
    end)
    return H
end

function compass.reset()
    if valid(st.root) and valid(st.parent) then pcall(function() st.parent:RemoveChild(st.root) end) end
    st.root, st.parent, st.built, st.visible, st.w = nil, nil, false, false, {}
    shown = setmetatable({}, { __mode = "k" })
end

function compass.build(cfg)
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return false end
    local parent = layer:GetVirtualWindow()
    if not valid(parent) then return false end

    local pal = require("inkutil").palette(cfg)
    st.palette = pal
    -- Preem Bodycam's metrics (raw HUD pixels, its Text Scale), times the compass Size setting
    local m = require("inkutil").metrics(cfg)
    local k = cfg.compassScale or 1.0
    local s = m.s * k
    st.s = s
    st.small, st.big = math.floor(m.small * k), math.floor(m.big * k)
    st.half = math.floor(m.W * 0.16 * k)                  -- half width of the tape
    st.y = math.floor(cfg.compassY or 170) + (m.IY - 170) -- level with the bodycam's top lines (follows Sensor Crop)

    require("inkutil").removeNamed(parent, "lfBodycamCompass")   -- leftovers from a CET reload
    local root = finish(inkCanvas.new(), "lfBodycamCompass", nil, inkEAnchor.Fill)
    root:Reparent(parent, 0)            -- bottom of the HUD layer, like the bodycam overlay
    root:SetVisible(false)
    root:SetOpacity(cfg.compassOpacity or 0.85)
    st.root, st.parent = root, parent
    local w = {}

    -- baseline and centre caret
    w.base = rect("lfc_base", root, st.half * 2, math.max(2, math.floor(2 * s)), pal.faint, 0.8)
    place(w.base, 0, st.y + math.floor(30 * s))
    w.caret = rect("lfc_caret", root, math.max(2, math.floor(3 * s)), math.floor(40 * s), pal.main, 1)
    place(w.caret, 0, st.y + math.floor(6 * s))
    w.bearing = label("lfc_brg", root, st.small, pal.dim)
    placeLabel(w.bearing, 0, st.y - math.floor(34 * s))

    -- ticks every 15 degrees, labels on the cardinals
    w.ticks = {}
    for deg = 0, 345, 15 do
        local major = CARDINALS[deg] ~= nil
        local t = rect("lfc_t" .. deg, root, math.max(2, math.floor((major and 3 or 2) * s)),
            math.floor((major and 22 or 12) * s), major and pal.main or pal.dim, major and 0.95 or 0.7)
        local lbl = major and label("lfc_l" .. deg, root, #CARDINALS[deg] == 1 and st.big or st.small, pal.main) or nil
        if lbl then setLabel(lbl, CARDINALS[deg]) end
        table.insert(w.ticks, { deg = deg, r = t, l = lbl, major = major })
    end

    -- objective: diamond on the tape + distance text under it
    w.obj = rect("lfc_obj", root, math.floor(18 * s), math.floor(18 * s), pal.main, 1)
    pcall(function() w.obj:SetRotation(45) end)
    w.objText = label("lfc_objt", root, st.small, pal.main)

    -- V's vehicle: dim square on the tape, label above it
    w.veh = rect("lfc_veh", root, math.floor(16 * s), math.floor(12 * s), pal.dim, 1)
    w.vehText = label("lfc_veht", root, math.floor(st.small * 0.9), pal.dim)

    -- location line (street & crossroad, area) from Street Location System, when installed
    w.loc = label("lfc_loc", root, math.floor(st.small * 0.9), pal.dim)

    -- attention ticks (pooled)
    w.threat = {}
    for i = 1, MAX_TICKS do
        local r = rect("lfc_a" .. i, root, math.max(3, math.floor(5 * s)), math.floor(26 * s), pal.threat, 1)
        show(r, false)
        w.threat[i] = r
    end
    -- corp members (Arasaka / Militech designs): small diamonds above the tape
    w.corp = {}
    for i = 1, MAX_TICKS do
        local r = rect("lfc_c" .. i, root, math.floor(14 * s), math.floor(14 * s), pal.main, 1)
        pcall(function() r:SetRotation(45) end)
        show(r, false)
        w.corp[i] = r
    end
    st.pal = pal

    st.w, st.built = w, true
    return true
end

-- ---------------------------------------------------------------- update
local function wrap(d) d = (d + 180) % 360; if d < 0 then d = d + 360 end; return d - 180 end
local function xFor(diff) return diff / HALF_FOV * st.half end
local function edgeFade(diff) local a = 1 - math.max(0, (math.abs(diff) - HALF_FOV * 0.7) / (HALF_FOV * 0.3)); return math.max(0, math.min(1, a)) end

local function fmtDist(m)
    if m >= 1000 then return string.format("%.1fKM", m / 1000) end
    return string.format("%dM", math.floor(m + 0.5))
end

function compass.hide()
    if st.visible and valid(st.root) then st.root:SetVisible(false) end
    st.visible = false
end

-- heading: degrees clockwise from north. objective: {x,y,z,kind} or nil. blips: { {angle=rad (+ right), level=0..1} }
-- locText: street / area line, or nil to hide it. vehicle: {x,y,z} or nil. objText: short objective or nil
function compass.update(cfg, heading, playerPos, objective, blips, locText, vehicle, objText)
    if not st.built or not valid(st.root) then
        compass.reset()
        if not compass.build(cfg) then return end
    end
    if not st.visible then st.root:SetVisible(true); st.visible = true end
    local w, s, y = st.w, st.s, st.y

    setLabel(w.bearing, string.format("BRG %03d", math.floor(heading + 0.5) % 360))

    for _, t in ipairs(w.ticks) do
        local diff = wrap(t.deg - heading)
        local on = math.abs(diff) <= HALF_FOV
        show(t.r, on)
        if t.l then showLabel(t.l, on) end
        if on then
            local x = xFor(diff)
            local a = edgeFade(diff)
            place(t.r, x, y + math.floor((t.major and 8 or 18) * s))
            t.r:SetOpacity((t.major and 0.95 or 0.7) * a)
            if t.l then
                placeLabel(t.l, x, y + math.floor(38 * s))
                t.l.t:SetOpacity(a); t.l.sh:SetOpacity(0.75 * a)
            end
        end
    end

    -- objective / waypoint
    if objective then
        local dx, dy = objective[1] - playerPos.x, objective[2] - playerPos.y
        local bearing = math.deg(math.atan2(dx, dy))
        local diff = wrap(bearing - heading)
        local dist = math.sqrt(dx * dx + dy * dy + (objective[3] - playerPos.z) ^ 2)
        local clamped = math.max(-HALF_FOV, math.min(HALF_FOV, diff))
        local x = xFor(clamped)
        show(w.obj, true); showLabel(w.objText, true)
        place(w.obj, x, y + math.floor(21 * s))
        local tag = objective[4] == 2 and "WPT " or "OBJ "
        local arrow = ""
        if diff < -HALF_FOV then arrow = "< " elseif diff > HALF_FOV then arrow = " >" end
        local what = (objective[4] ~= 2 and objText and objText ~= "") and ("  ·  " .. objText) or ""
        setLabel(w.objText, (diff < -HALF_FOV and arrow or "") .. tag .. fmtDist(dist) .. what .. (diff > HALF_FOV and arrow or ""))
        placeLabel(w.objText, x, y + math.floor(78 * s))
    else
        show(w.obj, false); showLabel(w.objText, false)
    end

    -- V's vehicle (only when it's more than 15 m away)
    local vehShown = false
    if vehicle and cfg.compassVehicle ~= false then
        local dx, dy = vehicle[1] - playerPos.x, vehicle[2] - playerPos.y
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist > 15 then
            vehShown = true
            local diff = wrap(math.deg(math.atan2(dx, dy)) - heading)
            local clamped = math.max(-HALF_FOV, math.min(HALF_FOV, diff))
            local x = xFor(clamped)
            show(w.veh, true); showLabel(w.vehText, true)
            place(w.veh, x, y + math.floor(24 * s))
            local arrowL = diff < -HALF_FOV and "< " or ""
            local arrowR = diff > HALF_FOV and " >" or ""
            setLabel(w.vehText, arrowL .. "VEH " .. fmtDist(dist) .. arrowR)
            -- above the tape; lifted past the bearing readout when straight ahead
            placeLabel(w.vehText, x, y - math.floor((math.abs(x) < 110 * s and 68 or 34) * s))
        end
    end
    if not vehShown then show(w.veh, false); showLabel(w.vehText, false) end

    -- location line: below the objective text when there is one, else right under the cardinals
    if locText and locText ~= "" then
        showLabel(w.loc, true)
        setLabel(w.loc, locText)
        placeLabel(w.loc, 0, y + math.floor((objective and 118 or 82) * s))
    else
        showLabel(w.loc, false)
    end

    -- attention ticks
    local n = 0
    if cfg.compassThreats and blips then
        for _, b in ipairs(blips) do
            if n >= MAX_TICKS then break end
            local diff = wrap(math.deg(b.angle))
            local clamped = math.max(-HALF_FOV, math.min(HALF_FOV, diff))
            n = n + 1
            local r = w.threat[n]
            show(r, true)
            place(r, xFor(clamped), y + math.floor(4 * s))
            r:SetOpacity(0.35 + 0.65 * (b.level or 0))
        end
    end
    for i = n + 1, MAX_TICKS do show(w.threat[i], false) end

    -- corp members: { angle = rad, state = 0 calm / 1 noticing / 2 hostile }, set by init (corp designs only)
    local c = 0
    if compass.corp then
        for _, b in ipairs(compass.corp) do
            if c >= MAX_TICKS then break end
            local diff = wrap(math.deg(b.angle))
            local clamped = math.max(-HALF_FOV, math.min(HALF_FOV, diff))
            c = c + 1
            local r = w.corp[c]
            show(r, true)
            place(r, xFor(clamped), y - math.floor(26 * s))
            local col = b.state == 2 and st.pal.threat or (b.state == 1 and { 1.0, 0.72, 0.25 } or st.pal.main)
            pcall(function() r:SetTintColor(color(col)) end)
            r:SetOpacity(math.abs(diff) > HALF_FOV and 0.45 or 0.95)
        end
    end
    for i = c + 1, MAX_TICKS do show(w.corp[i], false) end
end

return compass
