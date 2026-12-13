-- System Reaper's Sandevistan meters (CombatAwareness, 2026-12-10). Drawn by reaper_ng.lua (new generation).
--
-- The player: "add all meters to reaper ui, it's hard to track each time opening sandevistan".
-- The three meters of the Sandevistan mod (Sandevistan Protocol, redscript) in System Reaper's shape, always there:
--   header    a small violet diamond, SANDEVISTAN, the state (LIVE / COME-DOWN / at rest) and INSIGHT on the right
--   OVERDRIVE how deep V is: the value, the Fluctuation Point passed (I, II ...), a thin bar to the next point with a
--             mark at 80 (where she should let go); violet while it runs, crimson past 80, amber in a come-down
--   PHASE     hours of wear: the degree in roman numerals and the value; the bar fills within the degree
--   DISTORTION days of what the deep dives left; same shape
-- Motion: bars glide to their values; passing a point or a come-down tears the block for a moment; dim at rest.
-- The numbers come from SPSystem:Meters() (a string, 5 times a second); nothing here holds a game object. While
-- System Reaper reads them, the mod's own bars step aside (its setting "Step aside for System Reaper").
-- Without the mod nothing is drawn.

local U = require("inkutil")
local C = U.REAPER
local M = {}
local DOT = "  \194\183  "
local POLL = 0.2
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }

local st = { built = false }
M.clock = os.clock
M.rand = math.random

local function roman(n)
    if n <= 0 then return "" end
    return ROMAN[n] or tostring(n)
end

-- ---------------------------------------------------------------- the script side (strings only)
local function system()
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("SandevistanProtocol.SPSystem") end)
    if ok then return sys end
    return nil
end

-- "od|next|safe|cap|point|phase|distortion|flags|insight[|world]" -> table, or nil (world: the slow now, 2026-12-10)
function M.parse(s)
    if type(s) ~= "string" or s == "" then return nil end
    local f = {}
    for v in (s .. "|"):gmatch("([^|]*)|") do f[#f + 1] = v end
    if #f < 9 then return nil end
    local n = {}
    for i = 1, 9 do
        n[i] = tonumber(f[i])
        if n[i] == nil then return nil end
    end
    local flags = math.floor(n[8])
    return { od = math.max(0, n[1]), next = math.max(1, n[2]), safe = n[3], cap = n[4], point = math.floor(n[5]),
        phase = math.max(0, n[6]), dist = math.max(0, n[7]), running = flags % 2 == 1,
        comedown = math.floor(flags / 2) % 2 == 1, insight = math.floor(n[9]), world = tonumber(f[10]) }
end

-- ---------------------------------------------------------------- build (called by reaper_ng's build)
function M.build(K, cfg, m)
    st = { built = false, cfgOn = cfg.reaperSandy ~= false }
    if not st.cfgOn then return end
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local cap, sub = math.floor(sm * 0.78), math.floor(sm * 0.66)
    local cw = math.floor(bg * 11)
    local th = math.max(3, math.floor(4 * s))
    local rowH = cap + th + math.floor(14 * s)
    local headH = cap + math.floor(10 * s)
    local totalH = headH + 3 * rowH
    local bay = U.bay or {}
    local place = cfg.reaperSandyPlace or 1
    local anchor, x0, y0
    if place == 2 then           -- right, under the target roster
        anchor = inkEAnchor.TopRight
        x0 = -(bay.IX or m.IX) - cw
        y0 = (bay.rosterBottom or math.floor(m.H * 0.45)) + (bay.gap or gp)
    elseif place == 3 then       -- bottom right, above the REAPER-NET line
        anchor = inkEAnchor.BottomRight
        x0 = -(bay.IX or m.IX) - cw
        y0 = -(bay.IY or m.IY) - math.floor(sm * 2.2) - totalH
    else                         -- left, under INTAKE
        anchor = inkEAnchor.TopLeft
        x0 = bay.left or m.IX
        y0 = (bay.intakeBottom or math.floor(m.H * 0.5)) + (bay.gap or gp)
    end
    y0 = y0 + math.floor((cfg.reaperSandyY or 0) * s)
    local w = { all = {}, labels = {} }
    local function R(name, wd, h, color, a, ax, ay)
        local r = K.rect(name, anchor, wd, h, color, a, ax or 0, ay or 0.5)
        w.all[#w.all + 1] = { w = r, base = a }
        return r
    end
    local function L(name, size, color, ax, align)
        local l = K.label(name, anchor, size, color, ax, 0, align)
        w.labels[#w.labels + 1] = l
        return l
    end
    local d = math.max(5, math.floor(7 * s))
    w.dia = R("lfs_dia", d, d, C.violet, 0.95, 0.5, 0.5); K.rot(w.dia, 45)
    w.title = L("lfs_ttl", cap, C.bone, 0, "left")
    w.state = L("lfs_stt", sub, C.ash, 1, "right")
    pcall(function() w.title.t:SetFontStyle("Semi-Bold"); w.title.sh:SetFontStyle("Semi-Bold") end)
    w.rows = {}
    for i, name in ipairs({ "OVERDRIVE", "PHASE", "DISTORTION" }) do
        local r = { name = name, y = y0 + headH + (i - 1) * rowH }
        r.cap = L("lfs_c" .. i, sub, C.ash, 0, "left")
        r.val = L("lfs_v" .. i, cap, C.bone, 1, "right")
        r.trk = R("lfs_t" .. i, cw, th, C.ash, 0.16)
        r.fil = R("lfs_f" .. i, 1, th, C.violet, 0.95)
        r.hd = R("lfs_h" .. i, math.max(2, math.floor(2 * s)), th + math.floor(6 * s), C.bone, 0.9, 0.5, 0.5)
        r.mk = R("lfs_m" .. i, math.max(1, math.floor(2 * s)), th + math.floor(8 * s), C.bone, 0.75, 0.5, 0.5)
        pcall(function() r.val.t:SetFontStyle("Semi-Bold"); r.val.sh:SetFontStyle("Semi-Bold") end)
        r.shown = 0
        w.rows[i] = r
    end
    w.slices = {}
    for i, c in ipairs({ C.violet, C.bone, C.crimson }) do
        w.slices[i] = R("lfs_sl" .. i, 10, math.max(1, math.floor((i % 2 == 0 and 2 or 3) * s)), c, 0.8)
    end
    st.w, st.K = w, K
    st.cw, st.th, st.s, st.d, st.cap = cw, th, s, d, cap
    st.x0, st.y0, st.rowH = x0, y0, rowH
    st.a, st.goal = 0, 0
    st.glitch, st.amp = 0, 0
    st.pollT, st.animT = POLL, 0
    st.cur = nil
    st.built = true
    M.hideAll()
end

function M.hideAll()
    local w = st.w
    if not w then return end
    for _, e in ipairs(w.all) do U.show(e.w, false) end
    for _, l in ipairs(w.labels) do U.showLabel(l, false) end
    st.vis = false
end

function M.reset() st = { built = false } end

-- the menu (called from init.lua's menu: no new outside names there - CET allows 60 per function)
function M.menu(ns, path, cfg, DEFAULTS, save, reset)
    ns.addSwitch(path, "System Reaper: Sandevistan meters", "The Sandevistan mod's three meters in System Reaper's style, always on screen: Overdrive (how deep you are, the Fluctuation Point passed, a mark at 80), Phase (hours of wear) and Distortion (days), with your Insight. Bright while the Sandevistan runs or comes down, dim at rest. The mod's own bars step aside while these are drawn. Nothing is shown without the Sandevistan mod.",
        cfg.reaperSandy, DEFAULTS.reaperSandy, function(v) cfg.reaperSandy = v; save(); reset() end)
end

-- Advanced - Sandevistan meters (2026-12-13, settings declutter)
function M.menuAdvanced(ns, path, cfg, DEFAULTS, save, reset)
    ns.addSelectorString(path, "System Reaper: Sandevistan meters - place", "Where the three meters sit.",
        { "Left, under INTAKE", "Right, under the target", "Bottom right, above REAPER-NET" }, cfg.reaperSandyPlace or DEFAULTS.reaperSandyPlace, DEFAULTS.reaperSandyPlace,
        function(i) cfg.reaperSandyPlace = i; save(); reset() end)
    ns.addRangeInt(path, "System Reaper: Sandevistan meters - vertical offset", "Moves the meters up (minus) or down (plus) from their place, in HUD pixels.",
        -600, 600, 10, cfg.reaperSandyY or DEFAULTS.reaperSandyY, DEFAULTS.reaperSandyY, function(v) cfg.reaperSandyY = v; save(); reset() end)
    ns.addSwitch(path, "System Reaper: Sandevistan meters at rest", "On: the meters stay on screen, dim, also when all three are at zero. Off: they show only while one of them is above zero.",
        cfg.reaperSandyRest, DEFAULTS.reaperSandyRest, function(v) cfg.reaperSandyRest = v; save() end)
end

-- ---------------------------------------------------------------- the readings, 5 times a second
local function poll(cfg, ctx)
    local sys = system()
    if sys == nil then st.cur = nil; st.goal = 0; return end
    local ok, line = pcall(function() return sys:Meters() end)
    local t = ok and M.parse(line) or nil
    if not t then st.cur = nil; st.goal = 0; return end
    local prev = st.cur
    if prev then
        if t.point > prev.point and t.point > 0 then
            st.glitch, st.amp = 0.5, 2.0
            if ctx and ctx.log then ctx.log("sandevistan meters: through Point " .. roman(t.point)) end
        elseif t.comedown and not prev.comedown then
            st.glitch, st.amp = 0.35, 1.4
        elseif t.running and not prev.running then
            st.glitch, st.amp = 0.18, 0.8
        end
    elseif ctx and ctx.log then
        ctx.log(string.format("sandevistan meters: on (Overdrive %.0f, Phase %.2f, Distortion %.2f, Insight %d)", t.od, t.phase, t.dist, t.insight))
    end
    st.cur = t
    local any = t.od > 0.5 or t.phase > 0.005 or t.dist > 0.005 or t.running
    if t.running or t.comedown then st.goal = 1
    elseif any then st.goal = 0.8
    elseif cfg.reaperSandyRest ~= false then st.goal = 0.45
    else st.goal = 0 end
end

-- ---------------------------------------------------------------- motion, 30 times a second
local function degreeText(v)
    local dgr = math.floor(v)
    return (dgr > 0 and (roman(dgr) .. DOT) or "") .. string.format("%.2f", v)
end

-- each row: share of the bar (0..1), mark (0..1 or nil), value text, fill colour
local function rows(t)
    local share = t.od / t.next
    local ocol = C.violet
    if t.comedown then ocol = C.amber elseif t.od >= t.safe then ocol = C.crimson elseif not t.running then ocol = C.ash end
    local otext = string.format("%.0f", t.od) .. (t.point > 0 and (DOT .. roman(t.point)) or "")
    local pdeg, ddeg = math.floor(t.phase), math.floor(t.dist)
    local pcol = pdeg >= 2 and C.crimson or (pdeg >= 1 and C.amber or C.bone)
    local dcol = ddeg >= 1 and C.crimson or C.ember
    return {
        { share, t.safe / t.next, otext, ocol },
        { t.phase - pdeg, nil, degreeText(t.phase), pcol },
        { t.dist - ddeg, nil, degreeText(t.dist), dcol },
    }
end

local function animate(dt)
    local w, t = st.w, st.cur
    st.a = st.a + (st.goal - st.a) * math.min(1, dt * 6)
    if math.abs(st.goal - st.a) < 0.01 then st.a = st.goal end
    local on = st.a > 0.01 and t ~= nil
    if on ~= st.vis then
        st.vis = on
        for _, e in ipairs(w.all) do U.show(e.w, on) end
        for _, l in ipairs(w.labels) do U.showLabel(l, on) end
    end
    if not on then return end
    local g = st.glitch > 0
    if g then st.glitch = st.glitch - dt else st.amp = 0 end
    local s, cw, th = st.s, st.cw, st.th
    local jx = g and math.floor((M.rand() * 2 - 1) * 5 * s * st.amp) or 0
    local x0, y0 = st.x0 + jx, st.y0
    -- header
    U.place(w.dia, x0 + math.floor(st.d / 2), y0 + math.floor(st.cap * 0.62))
    U.placeLabel(w.title, x0 + st.d * 2, y0)
    U.setLabel(w.title, "SANDEVISTAN")
    local state = t.running and "LIVE" or (t.comedown and "COME-DOWN" or "")
    if t.running and t.world and t.world < 0.999 then state = state .. string.format(" x%.2f", t.world) end
    if t.running and t.point > 0 then state = state .. DOT .. "OC " .. roman(t.point) end
    U.setLabel(w.state, (state ~= "" and (state .. DOT) or "") .. "INSIGHT " .. t.insight)
    U.tintLabel(w.state, t.running and C.violet or (t.comedown and C.amber or C.ash))
    U.placeLabel(w.state, x0 + cw, y0 + math.floor(2 * s))
    -- the three rows
    local k = math.min(1, dt * 10)
    for i, v in ipairs(rows(t)) do
        local r = w.rows[i]
        local goal = math.max(0, math.min(1, v[1]))
        r.shown = r.shown + (goal - r.shown) * k
        if math.abs(goal - r.shown) < 0.002 then r.shown = goal end
        U.setLabel(r.cap, r.name)
        U.placeLabel(r.cap, x0, r.y)
        U.setLabel(r.val, v[3])
        U.placeLabel(r.val, x0 + cw, r.y - math.floor(2 * s))
        local yb = r.y + st.cap + math.floor(4 * s)
        U.place(r.trk, x0, yb)
        local px = math.max(1, math.floor(cw * r.shown + 0.5))
        U.size(r.fil, px, th); U.place(r.fil, x0, yb)
        U.place(r.hd, x0 + px, yb)
        U.show(r.hd, r.shown > 0.003)
        U.show(r.mk, v[2] ~= nil and v[2] <= 1)
        if v[2] then U.place(r.mk, x0 + math.floor(cw * math.min(1, v[2])), yb) end
        if v[4] ~= r.col then r.col = v[4]; pcall(function() r.fil:SetTintColor(U.color(v[4])) end) end
        U.tintLabel(r.val, i == 1 and (t.od >= t.safe and C.crimson or C.bone) or C.bone)
    end
    -- the tear: slices across the block
    local hgt = st.rowH * 3 + st.cap
    for i, sl in ipairs(w.slices) do
        local show = g and M.rand() < 0.7
        U.show(sl, show)
        if show then
            local sw = math.floor(cw * (0.1 + M.rand() * 0.4))
            U.size(sl, sw, math.max(1, math.floor((1 + M.rand() * 2) * s)))
            U.place(sl, x0 + math.floor(M.rand() * (cw - sw)), y0 + math.floor(M.rand() * hgt))
        end
    end
    -- strength: the fade; past 80 while it runs the Overdrive fill breathes
    local a = st.a
    for _, e in ipairs(w.all) do e.w:SetOpacity(e.base * a) end
    for _, l in ipairs(w.labels) do l.t:SetOpacity(a); l.sh:SetOpacity(0.75 * a) end
    if t.running and t.od >= t.safe then
        w.rows[1].fil:SetOpacity((0.65 + 0.3 * math.sin(M.clock() * 9)) * a)
    end
end

-- every frame, from reaper_ng's update
function M.update(K, cfg, dt, ctx)
    if not st.built then return end
    st.pollT = st.pollT + dt
    if st.pollT >= POLL then
        st.pollT = 0
        poll(cfg, ctx)
    end
    st.animT = st.animT + dt
    if st.animT >= 0.033 then
        animate(math.min(0.1, st.animT))
        st.animT = 0
    end
end

return M
