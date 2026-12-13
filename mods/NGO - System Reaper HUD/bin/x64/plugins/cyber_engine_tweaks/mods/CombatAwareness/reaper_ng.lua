-- SYSTEM REAPER, new generation (CombatAwareness, 2026-12-02). A variant of reaper.lua (now "legacy"), chosen in
-- Settings -> Mods -> NGO - System Reaper HUD -> Custom bodycam design -> "System Reaper: generation".
--
-- The player: "less cluttered, more space, more concise; keep the icons, animations and colours with the theme,
-- only change the shape; more modern, more sci-fi, smoother - the current one has 80s vibes".
-- Same data, same colours (U.REAPER, both palettes), same time-slow emblem / spine and shroud on the bottom line
-- (reaper.lua's parts), same comms bay, INTAKE and WIRE, so hudfit.lua parks the game's HUD parts around it as before.
-- What changed is the shape:
--   no ASCII: no "[||||....]" bars, no ">>" / "//" / "::" - thin drawn bars and segments, a middle dot between words;
--   fewer words: three tiles (KILLS / FIELD / STEALTH) instead of a seven-line ledger; one rotating SITREP line,
--     gone when it is quiet; one hint on the target instead of two; no REAPER LINK block (its numbers are in FIELD);
--   hierarchy by size, not by brackets: small dim captions over large values;
--   smooth: blocks fade in and out, bars and meters glide to their values, rotating lines fade in, the target card
--     cross-fades when the target changes - nothing blinks or jumps;
--   lighter frame: thin corner marks instead of brackets, no scan sweep, softer corners, a smaller, cleaner sigil.
-- Layout (HUD pixels, like the legacy design):
--   top-left     sigil + REAPER, mode and session clock; a hairline with a blood accent; three tiles; SITREP
--   left         comms bay (calls), LAST CONTACT, INTAKE
--   right        TARGET (range large, who, level and arms, two thin bars, state and bearing, one hint), roster
--   top centre   WIRE cards
--   bottom       sector and position (left); REAPER-NET line with the emblem and the shroud (right)

local U = require("inkutil")
local R = require("reaper")
local P = R.parts
local BOSS = require("bossbar")   -- the boss health bar, top centre (2026-12-03)
local SANDY = require("spmeters") -- the Sandevistan mod's three meters (2026-12-10)
local NG = {}

local C = U.REAPER
local BONE, ASH, SOOT, CRIMSON, EMBER = C.bone, C.ash, C.soot, C.crimson, C.ember
local VIOLET, AMBER, SPECTRE = C.violet, C.amber, C.spectre
local BLACK = { 0, 0, 0 }
local DOT = "  \194\183  "   -- a middle dot between words

local function clamp01(x) return math.max(0, math.min(1, x or 0)) end
local function bold(l) pcall(function() l.t:SetFontStyle("Semi-Bold"); l.sh:SetFontStyle("Semi-Bold") end) end

-- ---------------------------------------------------------------- fading groups
-- A group of rectangles and labels that fade together towards a goal (0 hidden ... 1 full). A label's own k (0..1)
-- multiplies it: a label whose text just changed starts at k = 0 and fades in.
local function group(st, name)
    local g = { r = {}, l = {}, a = 0, goal = 0, on = nil, dirty = true }
    st.groups[name] = g
    return g
end
local function addR(g, r, base) g.r[#g.r + 1] = { w = r, base = base or 1 }; return r end
local function addL(g, l) g.l[#g.l + 1] = l; l.g = g; return l end
local function pulseIn(l) l.k = 0; if l.g then l.g.dirty = true end end

local function groupStep(g, k)
    local a = g.a + (g.goal - g.a) * k
    if math.abs(g.goal - a) < 0.004 then a = g.goal end
    for _, l in ipairs(g.l) do
        if (l.k or 1) < 1 then l.k = math.min(1, l.k + k * 0.9); g.dirty = true end
    end
    if a == g.a and not g.dirty then return end
    g.a, g.dirty = a, false
    local on = a > 0.004
    if on ~= g.on then
        g.on = on
        for _, r in ipairs(g.r) do U.show(r.w, on) end
        for _, l in ipairs(g.l) do U.showLabel(l, on) end
    end
    if not on then return end
    for _, r in ipairs(g.r) do r.w:SetOpacity(r.base * a * (g.mul or 1)) end
    for _, l in ipairs(g.l) do
        local la = a * (l.k or 1) * (l.mul or 1)
        l.t:SetOpacity(la); l.sh:SetOpacity(0.75 * la)
    end
end

-- a thin bar that glides to its value
local function newBar(K, name, anchor, x, y, wd, th, color, g)
    local b = { w = wd, th = th, cur = 0, goal = 0, color = color }
    b.track = addR(g, K.rect(name .. "t", anchor, wd, th, ASH, 0.18, 0, 0.5), 0.18)
    b.fill = addR(g, K.rect(name .. "f", anchor, 1, th, color, 0.95, 0, 0.5), 0.95)
    U.place(b.track, x, y); U.place(b.fill, x, y)
    return b
end
local function barGoal(b, frac, color)
    b.goal = clamp01(frac)
    if color and b.color ~= color then b.color = color; pcall(function() b.fill:SetTintColor(U.color(color)) end) end
end
local function barStep(b, k)
    b.cur = b.cur + (b.goal - b.cur) * k
    local px = math.max(1, math.floor(b.w * b.cur + 0.5))
    if px ~= b.px then b.px = px; U.size(b.fill, px, b.th) end
end

-- a meter of n small segments, lit from the left
local function newMeter(K, name, x, y, total, n, th, s, g)
    local gap = math.max(2, math.floor(3 * s))
    local sw = math.floor((total - gap * (n - 1)) / n)
    local m = { seg = {}, n = n, cur = 0, goal = 0 }
    for i = 1, n do
        m.seg[i] = addR(g, K.rect(name .. i, inkEAnchor.TopLeft, sw, th, ASH, 0.2, 0, 0), 0.2)
        U.place(m.seg[i], x + (i - 1) * (sw + gap), y)
    end
    m.base, m.g = g.r, g
    return m
end
local function meterStep(m, k, color)
    m.cur = m.cur + (m.goal - m.cur) * k
    local lit = math.floor(m.cur * m.n + 0.5)
    if lit == m.lit and color == m.color then return end
    m.lit, m.color = lit, color
    for i, r in ipairs(m.seg) do
        local hot = i <= lit
        pcall(function() r:SetTintColor(U.color(hot and color or ASH)) end)
        -- (the group holds each segment's strength: lit ones strong, the rest faint)
        for _, e in ipairs(m.base) do if e.w == r then e.base = hot and 0.95 or 0.2 end end
    end
    m.g.dirty = true
end

-- ---------------------------------------------------------------- build
local function buildHeader(K, cfg, m)
    local st, w = K.st, K.st.w
    local s, sm, bg = m.s, m.small, m.big
    local TL = inkEAnchor.TopLeft
    local IX, IY = m.IX, m.IY
    local hsz = math.floor(sm * 0.78)
    local hair = math.max(2, math.floor(2 * s))
    -- the sigil, smaller and cleaner: a turning ring of ticks, six arcs the other way, the blood core and two nodes
    local Rr = math.floor(bg * 0.62)
    st.scx, st.scy, st.sR = IX + Rr, IY + Rr, Rr
    w.ring = {}
    for i = 1, 16 do w.ring[i] = K.rect("lfn_rg" .. i, TL, hair, math.floor(9 * s), ASH, 0.45, 0.5, 0.5) end
    w.arc = {}
    for i = 1, 6 do w.arc[i] = K.rect("lfn_ar" .. i, TL, math.floor(Rr * 0.55), hair, ASH, 0.4, 0.5, 0.5) end
    w.core = K.rect("lfn_co", TL, math.floor(Rr * 0.4), math.floor(Rr * 0.4), CRIMSON, 0.85, 0.5, 0.5)
    w.coreIn = K.rect("lfn_ci", TL, math.max(3, math.floor(Rr * 0.14)), math.max(3, math.floor(Rr * 0.14)), BONE, 0.9, 0.5, 0.5)
    U.place(w.core, st.scx, st.scy); U.place(w.coreIn, st.scx, st.scy); K.rot(w.core, 45); K.rot(w.coreIn, 45)
    w.orbA = K.rect("lfn_oa", TL, math.max(4, math.floor(6 * s)), math.max(4, math.floor(6 * s)), BONE, 0.8, 0.5, 0.5)
    w.orbB = K.rect("lfn_ob", TL, math.max(3, math.floor(5 * s)), math.max(3, math.floor(5 * s)), ASH, 0.7, 0.5, 0.5)
    K.rot(w.orbA, 45); K.rot(w.orbB, 45)
    -- title and the mode line beside it
    local reach = math.floor(Rr * 1.75)
    local x1 = st.scx + reach + math.floor(16 * s)
    w.title = K.label("lfn_title", TL, bg, BONE, 0, 0, "left")
    U.placeLabel(w.title, x1, IY - math.floor(2 * s)); U.setLabel(w.title, "REAPER"); bold(w.title)
    w.sub = K.label("lfn_sub", TL, hsz, ASH, 0, 0, "left")
    U.placeLabel(w.sub, x1, IY + math.floor(bg * 1.1))
    st.titleNormal, st.titleGhost = "REAPER", "GHOST"
    return st.scy + reach
end

local function buildStatus(K, cfg, m, top)
    local st, w = K.st, K.st.w
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local TL = inkEAnchor.TopLeft
    local IX = m.IX
    local hsz, rsz = math.floor(sm * 0.78), math.floor(sm * 0.86)
    local g = group(st, "status")
    local pw = math.floor(bg * 13.5)
    local y = top + math.floor(10 * s)
    -- a hairline, a short blood accent at its start
    addR(g, K.rect("lfn_rule", TL, pw, math.max(1, math.floor(2 * s)), ASH, 0.28, 0, 0), 0.28)
    U.place(g.r[#g.r].w, IX, y)
    addR(g, K.rect("lfn_rulea", TL, math.floor(46 * s), math.max(2, math.floor(2 * s)), CRIMSON, 0.9, 0, 0), 0.9)
    U.place(g.r[#g.r].w, IX, y)
    y = y + math.floor(14 * s)
    -- three tiles: caption (small, dim), value (large), foot (small)
    local tileW = math.floor(pw / 3)
    local vy, fy = y + math.floor(hsz * 1.25), y + math.floor(hsz * 1.25) + math.floor(bg * 1.25)
    w.tile = {}
    for i, id in ipairs({ "k", "f", "s" }) do
        local x = IX + (i - 1) * tileW
        local t = {}
        t.cap = addL(g, K.label("lfn_tc" .. id, TL, hsz, SOOT, 0, 0, "left")); U.placeLabel(t.cap, x, y); bold(t.cap)
        t.val = addL(g, K.label("lfn_tv" .. id, TL, math.floor(bg * 1.05), BONE, 0, 0, "left")); U.placeLabel(t.val, x, vy); bold(t.val)
        if id ~= "s" then
            t.foot = addL(g, K.label("lfn_tf" .. id, TL, hsz, ASH, 0, 0, "left")); U.placeLabel(t.foot, x, fy)
        else
            t.meter = newMeter(K, "lfn_sm", x, fy + math.floor(hsz * 0.35), tileW - math.floor(18 * s), 10, math.max(3, math.floor(4 * s)), s, g)
        end
        w.tile[id] = t
    end
    U.setLabel(w.tile.k.cap, "KILLS"); U.setLabel(w.tile.f.cap, "FIELD"); U.setLabel(w.tile.s.cap, "STEALTH")
    y = fy + math.floor(hsz * 1.6)
    -- SITREP: one line, rotating, fading in; gone while it is quiet
    local gs = group(st, "sit")
    local d = math.max(5, math.floor(7 * s))
    w.sitDot = addR(gs, K.rect("lfn_sd", TL, d, d, ASH, 0.9, 0.5, 0.5), 0.9)
    U.place(w.sitDot, IX + math.floor(d / 2) + 1, y + math.floor(rsz * 0.55)); K.rot(w.sitDot, 45)
    w.sit = addL(gs, K.label("lfn_sit", TL, rsz, ASH, 0, 0, "left"))
    U.placeLabel(w.sit, IX + d + math.floor(10 * s), y)
    y = y + math.floor(gp * 0.9)
    return y, pw
end

local function buildLeft(K, cfg, m, blockBottom, pw)
    local st, w = K.st, K.st.w
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local TL = inkEAnchor.TopLeft
    local IX, IY = m.IX, m.IY
    local hsz, rsz, rgp = math.floor(sm * 0.78), math.floor(sm * 0.86), math.floor(gp * 0.8)
    local hair = math.max(2, math.floor(2 * s))
    -- LAST CONTACT: who V aimed at last, fading out 15 s after she looked away
    local g = group(st, "last")
    local lw = math.floor(bg * 14)
    local ly = math.max(math.floor(m.H * 0.43), blockBottom + math.floor(26 * s))
    local lx = IX + math.floor(16 * s)
    local L = { l = {} }
    w.last = L
    local rows = { { "head", 0 }, { "name", math.floor(gp * 0.85) }, { "meta", math.floor(gp * 0.85) + math.floor(gp * 1.05) },
                   { "bar", math.floor(gp * 0.85) + math.floor(gp * 1.05) + rgp } }
    local lh = rows[4][2] + rgp
    L.accent = addR(g, K.rect("lfn_lma", TL, hair, lh, ASH, 0.55, 0, 0), 0.55)
    st.lmItems = {}
    local function keep(x, y, wd, l) st.lmItems[#st.lmItems + 1] = { w = wd, l = l, x = x, y = y } end
    keep(IX, ly - math.floor(4 * s), L.accent)
    L.l.head = addL(g, K.label("lfn_lmh", TL, hsz, SOOT, 0, 0, "left")); bold(L.l.head)
    L.l.state = addL(g, K.label("lfn_lms", TL, hsz, ASH, 1, 0, "right"))
    local d = math.max(6, math.floor(8 * s))
    L.dot = addR(g, K.rect("lfn_lmd", TL, d, d, ASH, 0.95, 0.5, 0.5), 0.95); K.rot(L.dot, 45)
    L.l.name = addL(g, K.label("lfn_lmn", TL, math.floor(sm * 1.12), BONE, 0, 0, "left")); bold(L.l.name)
    L.l.meta = addL(g, K.label("lfn_lmm", TL, rsz, ASH, 0, 0, "left"))
    L.l.more = addL(g, K.label("lfn_lmx", TL, hsz, ASH, 0, 0, "left"))
    keep(lx, ly + rows[1][2], nil, L.l.head)
    keep(IX + lw, ly + rows[1][2], nil, L.l.state)
    keep(lx + math.floor(d / 2), ly + rows[2][2] + math.floor(sm * 0.6), L.dot)
    keep(lx + d + math.floor(10 * s), ly + rows[2][2], nil, L.l.name)
    keep(lx, ly + rows[3][2], nil, L.l.meta)
    local bw = math.floor(lw * 0.36)
    L.bar = newBar(K, "lfn_lmb", TL, lx, ly + rows[4][2] + math.floor(hsz * 0.6), bw, math.max(3, math.floor(4 * s)), BONE, g)
    keep(lx, ly + rows[4][2] + math.floor(hsz * 0.6), L.bar.track)
    keep(lx, ly + rows[4][2] + math.floor(hsz * 0.6), L.bar.fill)
    keep(lx + bw + math.floor(14 * s), ly + rows[4][2], nil, L.l.more)
    for _, it in ipairs(st.lmItems) do
        if it.l then U.placeLabel(it.l, it.x, it.y) else U.place(it.w, it.x, it.y) end
    end
    st.lmY0, st.lmY, st.lmDy, st.lmH = ly, ly, 0, lh

    -- comms bay (under the status block): the game's call window is parked here by hudfit.lua; LAST CONTACT slides
    -- below it meanwhile. A hairline on the left and a small heading.
    local cmTop = blockBottom + math.floor(12 * s)
    st.cmX, st.cmY, st.cmMinW = IX, cmTop, lw
    st.cmHead, st.cmFoot, st.cmGap = math.floor(gp * 0.9) + math.floor(6 * s), math.floor(10 * s), math.floor(14 * s)
    st.cmSide, st.cmAccW = math.floor(40 * s), hair
    local gc = group(st, "comms")
    w.comms = { accent = addR(gc, K.rect("lfn_cma", TL, hair, 10, ASH, 0.6, 0, 0), 0.6) }
    U.place(w.comms.accent, IX, cmTop)
    w.comms.head = addL(gc, K.label("lfn_cmh", TL, hsz, SOOT, 0, 0, "left")); bold(w.comms.head)
    U.placeLabel(w.comms.head, IX + math.floor(16 * s), cmTop)
    st.cmKey, st.cmOn = nil, false

    -- INTAKE: what V just gained, under LAST CONTACT (lines from intake.lua, each with its own fade)
    local iy = ly + lh + math.floor(16 * s)
    w.intake = {}
    for i = 1, 6 do
        w.intake[i] = K.label("lfn_in" .. i, TL, rsz, BONE, 0, 0, "left")
        U.placeLabel(w.intake[i], IX + math.floor(16 * s), iy + (i - 1) * rgp)
    end
    -- (what hudfit.lua parks against: the same fields as the legacy design)
    U.bay = {
        x = IX + math.floor(16 * s), y = cmTop + st.cmHead,
        left = IX, blockRight = IX + pw, top = IY,
        lmBottom = ly + lh, intakeBottom = iy + #w.intake * rgp,
        panelW = math.floor(bg * 22),
        compassDrop = math.max(0, math.floor(cfg.compassY or 150) + (IY - 170) - 70),
        IX = IX, IY = IY, gap = gp,
    }
end

local function buildTarget(K, cfg, m)
    local st, w = K.st, K.st.w
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local TR = inkEAnchor.TopRight
    local IX = m.IX
    local hsz, rsz, rgp = math.floor(sm * 0.78), math.floor(sm * 0.86), math.floor(gp * 0.8)
    local hair = math.max(2, math.floor(2 * s))
    local g = group(st, "card")
    local cw = math.floor(bg * 14)
    local cy = math.floor(m.H * math.max(0.15, math.min(0.75, cfg.reaperCardY or 0.39)))
    local xR = -IX - math.floor(18 * s)
    local xL = xR - cw
    local c = { l = {} }
    w.card = c
    c.accent = addR(g, K.rect("lfn_ca", TR, hair, 10, ASH, 0.75, 1, 0), 0.75)
    U.place(c.accent, -IX, cy)
    local yy = cy
    c.l.head = addL(g, K.label("lfn_ch", TR, hsz, SOOT, 1, 0, "right")); U.placeLabel(c.l.head, xR, yy); bold(c.l.head)
    yy = yy + math.floor(gp * 0.85)
    c.l.dist = addL(g, K.label("lfn_cd", TR, math.floor(bg * 1.5), BONE, 0, 0, "left")); U.placeLabel(c.l.dist, xL, yy - math.floor(4 * s)); bold(c.l.dist)
    c.l.who = addL(g, K.label("lfn_cw", TR, math.floor(sm * 1.05), BONE, 1, 0, "right")); U.placeLabel(c.l.who, xR, yy); bold(c.l.who)
    c.l.meta = addL(g, K.label("lfn_cm", TR, rsz, ASH, 1, 0, "right")); U.placeLabel(c.l.meta, xR, yy + gp)
    yy = yy + 2 * gp + math.floor(8 * s)
    local th1, th2 = math.max(3, math.floor(4 * s)), math.max(2, math.floor(2 * s))
    c.hp = newBar(K, "lfn_chp", TR, xL, yy, cw, th1, BONE, g)
    yy = yy + th1 + math.floor(4 * s)
    c.ar = newBar(K, "lfn_car", TR, xL, yy, cw, th2, ASH, g)
    yy = yy + th2 + math.floor(10 * s)
    c.l.where = addL(g, K.label("lfn_cs", TR, rsz, ASH, 1, 0, "right")); U.placeLabel(c.l.where, xR, yy)
    yy = yy + rgp
    c.l.hint = addL(g, K.label("lfn_ct", TR, rsz, ASH, 1, 0, "right")); U.placeLabel(c.l.hint, xR, yy)
    yy = yy + rgp
    local ch = yy - cy
    U.size(c.accent, hair, ch)
    -- roster: the rest of the field, nearest first - a diamond in the state's colour, who, the range in a column
    local gr = group(st, "roster")
    local ry = cy + ch + math.floor(16 * s)
    local distW = math.floor(rsz * 3.0)
    local d = math.max(5, math.floor(7 * s))
    w.roster = {}
    for i = 1, 4 do
        local y = ry + (i - 1) * rgp
        local row = {}
        row.dot = addR(gr, K.rect("lfn_rd" .. i, TR, d, d, ASH, 0.9, 0.5, 0.5), 0.9)
        U.place(row.dot, xR + math.floor(10 * s), y + math.floor(rsz * 0.55)); K.rot(row.dot, 45)
        row.dist = addL(gr, K.label("lfn_rr" .. i, TR, rsz, ASH, 1, 0, "right")); U.placeLabel(row.dist, xR, y)
        row.name = addL(gr, K.label("lfn_rn" .. i, TR, rsz, ASH, 1, 0, "right")); U.placeLabel(row.name, xR - distW, y)
        w.roster[i] = row
    end
    st.rosterBottom = ry + #w.roster * rgp
    U.bay.cardTop, U.bay.rosterBottom = cy, st.rosterBottom
end

local function buildEdges(K, cfg, m)
    local st, w = K.st, K.st.w
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local TL, TR, BL, BR, TC = inkEAnchor.TopLeft, inkEAnchor.TopRight, inkEAnchor.BottomLeft, inkEAnchor.BottomRight, inkEAnchor.TopCenter
    local IX, IY = m.IX, m.IY
    local hsz, rsz = math.floor(sm * 0.78), math.floor(sm * 0.86)
    -- soft corners (one layer, lighter than before)
    for i, c in ipairs({ { TL, 0, 0 }, { TR, 1, 0 }, { BL, 0, 1 }, { BR, 1, 1 } }) do
        U.place(K.rect("lfn_dk" .. i, c[1], math.floor(m.W * 0.16), math.floor(m.H * 0.14), BLACK, 0.05, c[2], c[3]), 0, 0)
    end
    -- corner marks: short, thin, breathing slowly
    local gf = group(st, "frame")
    local bx, by = IX - 60, IY - 50
    local arm, arm2, th = math.floor(64 * s), math.floor(40 * s), 2
    for i, c in ipairs({ { TL, 0, 0, 1, 1 }, { TR, 1, 0, -1, 1 }, { BL, 0, 1, 1, -1 }, { BR, 1, 1, -1, -1 } }) do
        local h = addR(gf, K.rect("lfn_kh" .. i, c[1], arm, th, ASH, 0.3, c[2], c[3]), 0.3)
        local v = addR(gf, K.rect("lfn_kv" .. i, c[1], th, arm2, ASH, 0.3, c[2], c[3]), 0.3)
        U.place(h, c[4] * bx, c[5] * by); U.place(v, c[4] * bx, c[5] * by)
    end
    -- bottom-left: where V is (sector bright, position dim), Crosstalk's radio above when it is installed
    local gb = group(st, "bottom")
    w.bl = {}
    w.bl.sector = addL(gb, K.label("lfn_bs", BL, sm, BONE, 0, 1, "left")); U.placeLabel(w.bl.sector, IX, -IY); bold(w.bl.sector)
    w.bl.gps = addL(gb, K.label("lfn_bg", BL, hsz, SOOT, 0, 1, "left")); U.placeLabel(w.bl.gps, IX, -IY - math.floor(sm * 1.3))
    w.bl.radio = addL(gb, K.label("lfn_br1", BL, rsz, VIOLET, 0, 1, "left")); U.placeLabel(w.bl.radio, IX, -IY - math.floor(sm * 1.3) - gp)
    w.bl.traffic = addL(gb, K.label("lfn_br2", BL, rsz, BONE, 0, 1, "left")); U.placeLabel(w.bl.traffic, IX, -IY - math.floor(sm * 1.3) - 2 * gp)
    -- bottom-right: the REAPER-NET line, on the layer that stays at full strength while the shroud ghosts the rest
    w.br = K.label("lfn_brl", BR, sm, ASH, 1, 1, "right")
    w.br.sh:Reparent(st.over, -1); w.br.t:Reparent(st.over, -1)
    U.placeLabel(w.br, -IX, -IY); bold(w.br)
    -- WIRE (top centre, under the compass): another mod's card in our hand
    local wy = U.bay.compassDrop + 120
    local hh = math.floor(gp * 0.8)
    local nameH = math.floor(bg * 1.18)
    w.wire = { y = wy, lineH = hh, yText = wy + hh + nameH, h = hh + nameH + 3 * hh + math.floor(8 * s) }
    w.wire.head = K.label("lfn_wih", TC, hsz, ASH, 0.5, 0, "center"); bold(w.wire.head)
    w.wire.name = K.label("lfn_win", TC, bg, BONE, 0.5, 0, "center"); bold(w.wire.name)
    w.wire.l1 = K.label("lfn_wi1", TC, rsz, ASH, 0.5, 0, "center")
    w.wire.l2 = K.label("lfn_wi2", TC, rsz, ASH, 0.5, 0, "center")
    w.wire.meta = K.label("lfn_wim", TC, hsz, SOOT, 0.5, 0, "center")
    U.placeLabel(w.wire.head, 0, wy); U.placeLabel(w.wire.name, 0, wy + hh)
    U.placeLabel(w.wire.l1, 0, w.wire.yText); U.placeLabel(w.wire.l2, 0, w.wire.yText + hh)
    U.placeLabel(w.wire.meta, 0, w.wire.yText + 2 * hh)
    w.wire.all = { w.wire.head, w.wire.name, w.wire.l1, w.wire.l2, w.wire.meta }
end

function NG.build(K, cfg, m)
    local st = K.st
    st.groups, st.nvGroup = {}, {}
    local function nv(x) st.nvGroup[#st.nvGroup + 1] = x; return x end
    local src = U.reaperTheme(cfg)
    if src ~= NG.themeSrc then NG.themeSrc, NG.themeNote = src, src end
    st.dock = { m = m, lineW = math.floor(P.LINE_CHARS * m.small * 0.5), lineText = nil, tries = 0, pollT = 0, dirty = true }
    local top = buildHeader(K, cfg, m)
    local bottom, pw = buildStatus(K, cfg, m, top)
    buildLeft(K, cfg, m, bottom, pw)
    buildTarget(K, cfg, m)
    buildEdges(K, cfg, m)
    -- the same time-slow emblem (or the drawn spine) and the same shroud on the bottom line
    if (cfg.reaperEmblem or 3) == 1 or not P.buildEmblem(K, cfg, m, nv) then P.buildSpine(K, cfg, m, nv) end
    P.buildShroud(K, cfg, m, nv)
    P.dockLayout(K); st.dock.dirty = false
    st.groups.frame.goal, st.groups.status.goal, st.groups.bottom.goal = 1, 1, 1
    st.session, st.hintI, st.hintT, st.sitI, st.sitT = 0, 1, 0, 1, 0
    BOSS.build(K, cfg, m)
    SANDY.build(K, cfg, m)
    st.ng = true
end

-- ---------------------------------------------------------------- update
local function animate(K, dt)
    local st, w = K.st, K.st.w
    local t = st.t
    local k = math.min(1, dt * 9)
    -- sigil
    local ring = t * 8
    for i, r in ipairs(w.ring) do
        local a = math.rad(ring + (i - 1) * 22.5)
        U.place(r, st.scx + math.cos(a) * st.sR, st.scy + math.sin(a) * st.sR)
        K.rot(r, ring + (i - 1) * 22.5 + 90)
    end
    for i, r in ipairs(w.arc) do
        local a = -t * 12 + (i - 1) * 60
        local ar = math.rad(a)
        U.place(r, st.scx + math.cos(ar) * st.sR * 1.5, st.scy + math.sin(ar) * st.sR * 1.5)
        K.rot(r, a + 90)
    end
    w.core:SetOpacity(0.55 + 0.3 * math.sin(t * 2.0))
    local a1, a2 = math.rad(t * 45), math.rad(-t * 80)
    U.place(w.orbA, st.scx + math.cos(a1) * st.sR * 1.25, st.scy + math.sin(a1) * st.sR * 1.25)
    U.place(w.orbB, st.scx + math.cos(a2) * st.sR * 0.7, st.scy + math.sin(a2) * st.sR * 0.7)
    -- the frame breathes, everything else glides
    st.groups.frame.mul, st.groups.frame.dirty = 0.8 + 0.2 * math.sin(t * 0.8), true
    for _, g in pairs(st.groups) do groupStep(g, k) end
    barStep(w.card.hp, k); barStep(w.card.ar, k); barStep(w.last.bar, k)
    meterStep(w.tile.s.meter, k, st.stealthCol or BONE)
end

-- LAST CONTACT moved down by dy (0 = its own place)
local function shiftLast(st, dy)
    if st.lmDy == dy or not st.lmItems then return end
    st.lmDy, st.lmY = dy, st.lmY0 + dy
    for _, it in ipairs(st.lmItems) do
        if it.l then U.placeLabel(it.l, it.x, it.y + dy) else U.place(it.w, it.x, it.y + dy) end
    end
end

local function commsBay(K, cm)
    local st, c = K.st, K.st.w.comms
    local kind = cm and cm.kind or nil
    local key = kind and (kind .. ":" .. math.floor(cm.w) .. ":" .. math.floor(cm.h)) or "off"
    if st.cmKey == key then return end
    st.cmKey, st.cmOn = key, kind ~= nil
    st.groups.comms.goal = st.cmOn and 1 or 0
    if not st.cmOn then shiftLast(st, 0); return end
    local h = st.cmHead + math.floor(cm.h) + st.cmFoot
    U.size(c.accent, st.cmAccW, h)
    U.setLabel(c.head, (kind == "ring" and "INCOMING CALL") or (kind == "bird" and "RELIC LINE") or (kind == "sms" and "MESSAGE") or "LINE OPEN")
    U.tintLabel(c.head, kind == "ring" and EMBER or SOOT)
    shiftLast(st, math.max(0, st.cmY + h + st.cmGap - st.lmY0))
end

local function lastContact(K, ctx, nvOn)
    local st, L = K.st, K.st.w.last
    local D = ctx.last
    local g = st.groups.last
    local show = false
    if D and #D >= 14 then
        local key = (D[1] or "") .. "|" .. (D[2] or "")
        if key ~= st.lmKey then st.lmKey = key; st.lmNew = 0; st.lmSeen = st.t; pulseIn(L.l.meta); pulseIn(L.l.more) end
        if D[14] == "1" then st.lmSeen = st.t end
        show = (st.t - (st.lmSeen or -99)) <= 15
    end
    if not show or nvOn then g.goal = 0; return end
    local age = st.t - st.lmSeen
    g.goal = age > 12 and math.max(0, (15 - age) / 3) or 1
    local num = function(i) return tonumber(D[i]) or 0 end
    local hp, weapon, flags, dist, state = num(5), num(7), num(8), num(9), num(10)
    local looking = D[14] == "1"
    U.setLabel(L.l.head, "LAST CONTACT")
    U.setLabel(L.l.state, looking and "IN SIGHT" or string.format("LOST %02dS", math.floor(age)))
    U.tintLabel(L.l.state, looking and BONE or SOOT)
    st.lmNew = math.min(1, (st.lmNew or 1) + 0.25 / 0.6)
    local name = (D[1] or "?"):upper()
    if #name > 28 then name = name:sub(1, 27) .. "." end
    U.setLabel(L.l.name, st.lmNew < 1 and R.decode(name, st.lmNew) or name)
    local rank = R.RANKS[math.floor(num(3))] or "SOLDIER"
    if flags >= 2 and num(3) < 4 then rank = "BOSS" end
    U.setLabel(L.l.meta, R.niceName(D[2]) .. DOT .. rank .. DOT .. string.format("%d M", math.floor(dist)))
    local res = { { "THERMAL", num(11) }, { "ELECTRIC", num(12) }, { "CHEMICAL", num(13) } }
    local weak = res[1]
    for _, r in ipairs(res) do if r[2] < weak[2] then weak = r end end
    local arms = weapon == 1 and "MELEE" or (weapon == 2 and "RANGED" or "UNARMED")
    if flags % 2 == 1 then arms = "NETRUNNER" end
    U.setLabel(L.l.more, string.format("LV %d", math.floor(num(4))) .. DOT .. arms .. DOT .. "WEAK " .. weak[1])
    local col = state == 3 and SOOT or (state == 2 and EMBER or (state == 1 and AMBER or ASH))
    pcall(function() L.dot:SetTintColor(U.color(col)) end)
    barGoal(L.bar, hp, hp < 0.3 and EMBER or BONE)
end

-- the tracked list with distance and bearing from V
local function field(ctx)
    local list = {}
    local pos = ctx.player and ctx.player:GetWorldPosition()
    local fwd = Game.GetCameraSystem():GetActiveCameraForward()
    local fl = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
    local fx, fy = (fl > 0.001) and fwd.x / fl or 0, (fl > 0.001) and fwd.y / fl or 1
    for _, c in ipairs(ctx.corp or {}) do
        if pos and c.hp then
            local dx, dy, dz = c.x - pos.x, c.y - pos.y, (c.z or pos.z) - pos.z
            c.dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            c.bearing = math.deg(math.atan2(dx * fy - dy * fx, dx * fx + dy * fy))
            list[#list + 1] = c
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list, pos
end

local function tiles(K, ctx, list, nvOn)
    local st, w = K.st, K.st.w
    local T = w.tile
    st.groups.status.goal = nvOn and 0 or 1
    -- KILLS: V's kills kept in the save; the hunted faction's count (or the unseen kills) under it
    local ty = ctx.tally
    if ty and ty.total then
        if st.slainN and ty.total > st.slainN then st.slainT = 1.5; pulseIn(T.k.val) end
        st.slainN = ty.total
        U.setLabel(T.k.val, string.format("%04d", ty.total))
        local foot = ""
        if ty.faction then foot = R.niceName(ty.faction) .. " " .. string.format("%d", ty.count or 0)
        elseif (ty.unseen or 0) > 0 then foot = string.format("UNSEEN %d", ty.unseen) end
        U.setLabel(T.k.foot, foot)
    else
        U.setLabel(T.k.val, "----"); U.setLabel(T.k.foot, "")
    end
    st.slainT = math.max(0, (st.slainT or 0) - 0.25)
    U.tintLabel(T.k.val, st.slainT > 0 and EMBER or BONE)
    -- FIELD: how many are tracked; how many of them hostile, and the nearest
    local n, hostiles, minD = #list, 0, nil
    for _, c in ipairs(list) do
        if c.state == 2 then hostiles = hostiles + 1 end
        minD = minD and math.min(minD, c.dist) or c.dist
    end
    U.setLabel(T.f.val, string.format("%02d", n))
    U.tintLabel(T.f.val, hostiles > 0 and EMBER or BONE)
    if n == 0 then U.setLabel(T.f.foot, "CLEAR")
    elseif hostiles > 0 then U.setLabel(T.f.foot, string.format("%d HOSTILE", hostiles))
    else U.setLabel(T.f.foot, string.format("NEAREST %d M", math.floor(minD))) end
    U.tintLabel(T.f.foot, (minD or 99) < 10 and EMBER or ASH)
    -- STEALTH: a word and a meter (full = unseen)
    local attn = 0
    for _, b in ipairs(ctx.blips or {}) do attn = math.max(attn, b.level or 0) end
    local word = attn < 0.05 and "GHOST" or (attn < 0.4 and "SHADOW" or (attn < 0.85 and "EXPOSED" or "BURNED"))
    if word ~= T.s.val.last then pulseIn(T.s.val) end
    U.setLabel(T.s.val, word)
    st.stealthCol = attn >= 0.85 and CRIMSON or (attn >= 0.4 and AMBER or BONE)
    U.tintLabel(T.s.val, st.stealthCol)
    T.s.meter.goal = 1 - attn
    -- SITREP: one line, rotating every 3 s
    local sit = R.situationLines(ctx.situ)
    st.sitT = st.sitT + 0.25
    if st.sitT >= 3 then st.sitT = 0; st.sitI = st.sitI + 1 end
    st.groups.sit.goal = (#sit > 0 and not nvOn) and 1 or 0
    if #sit > 0 then
        local it = sit[(st.sitI - 1) % #sit + 1]
        local text = it.l:gsub("%s+::%s+", DOT)
        if text ~= w.sit.last then pulseIn(w.sit) end
        U.setLabel(w.sit, text)
        local col = (it.k == "onv" or it.k == "maxtac") and EMBER or (it.k == "war" and AMBER or ASH)
        U.tintLabel(w.sit, col)
        pcall(function() w.sitDot:SetTintColor(U.color(col)) end)
    end
    return n, hostiles
end

local function target(K, ctx, list, nvOn)
    local st, w = K.st, K.st.w
    local c = w.card
    local tgt, locked = nil, false
    for _, e in ipairs(list) do
        if math.abs(e.bearing) <= 15 and (not tgt or math.abs(e.bearing) < math.abs(tgt.bearing)) then tgt = e; locked = true end
    end
    if not tgt then tgt = list[1] end
    st.groups.card.goal = tgt and 1 or 0
    st.locked = tgt ~= nil and locked
    if tgt then
        local idx = 1
        for i, e in ipairs(list) do if e == tgt then idx = i end end
        local key = tostring(tgt.x) .. ":" .. tostring(tgt.fi)
        if key ~= st.tgtKey then
            st.tgtKey = key
            for _, nm in ipairs({ "who", "meta", "dist", "where", "hint" }) do pulseIn(c.l[nm]) end
        end
        U.setLabel(c.l.head, string.format("TARGET %02d/%02d", idx, #list) .. DOT .. (locked and "LOCKED" or "NEAREST"))
        U.tintLabel(c.l.head, locked and BONE or SOOT)
        local rank = R.RANKS[tgt.rank or 1] or "SOLDIER"
        if tgt.boss and (tgt.rank or 0) < 4 then rank = "BOSS" end
        U.setLabel(c.l.who, R.niceName((ctx.factions or {})[(tgt.fi or 0) + 1]) .. DOT .. rank)
        local cls, afrac = R.armorClass(tgt.armor)
        local arms = tgt.weapon == 1 and "MELEE" or (tgt.weapon == 2 and "RANGED" or "UNARMED")
        if tgt.netrunner then arms = arms .. DOT .. "NETRUNNER" end
        U.setLabel(c.l.meta, string.format("LV %d", math.floor(tgt.level or 0)) .. DOT .. arms)
        U.setLabel(c.l.dist, string.format("%d M", math.floor(tgt.dist)))
        local col = tgt.state == 2 and EMBER or (tgt.state == 1 and AMBER or ASH)
        U.tintLabel(c.l.dist, tgt.state == 2 and EMBER or BONE)
        local stateW = tgt.state == 2 and "HOSTILE" or (tgt.state == 1 and "ALERTED" or "UNAWARE")
        U.setLabel(c.l.where, stateW .. DOT .. string.format("BRG %+04d", math.floor(tgt.bearing)) .. DOT .. cls .. " PLATE")
        U.tintLabel(c.l.where, col)
        pcall(function() c.accent:SetTintColor(U.color(col)) end)
        barGoal(c.hp, tgt.hp or 0, (tgt.hp or 1) < 0.3 and EMBER or BONE)
        barGoal(c.ar, afrac, ASH)
        -- one hint at a time, the next every 4 s
        local hs = R.hints(tgt, list)
        st.hintT = st.hintT + 0.25
        if st.hintT >= 4 then st.hintT = 0; st.hintI = st.hintI + 1 end
        local h = hs[(st.hintI - 1) % #hs + 1] or ""
        h = h:gsub(":%s+", DOT)
        if h ~= c.l.hint.last then pulseIn(c.l.hint) end
        U.setLabel(c.l.hint, h)
    end
    -- the roster: everyone else, nearest first
    local rest = {}
    for _, e in ipairs(list) do if e ~= tgt then rest[#rest + 1] = e end end
    st.groups.roster.goal = (#rest > 0 and not nvOn) and 1 or 0
    local rows = #w.roster
    local shown = (#rest > rows) and (rows - 1) or #rest
    local cloaked = ctx.shroud ~= nil and ctx.shroud.phase == "on"
    for i = 1, rows do
        local row, e = w.roster[i], rest[i]
        local dotA = 0
        if i <= shown then
            local eye = cloaked and e.seesCamo
            U.setLabel(row.name, (eye and "SEES YOU" .. DOT or "") .. R.niceName((ctx.factions or {})[(e.fi or 0) + 1]) .. " " .. (R.RANKS[e.rank or 1] or ""))
            U.setLabel(row.dist, string.format("%d M", math.floor(e.dist)))
            local col = (eye or e.state == 2) and EMBER or (e.state == 1 and AMBER or ASH)
            U.tintLabel(row.name, col); U.tintLabel(row.dist, col)
            pcall(function() row.dot:SetTintColor(U.color(col)) end)
            dotA = 0.9
        elseif i == shown + 1 and #rest > shown then
            U.setLabel(row.name, string.format("+%d MORE", #rest - shown)); U.setLabel(row.dist, "")
            U.tintLabel(row.name, SOOT)
        else
            U.setLabel(row.name, ""); U.setLabel(row.dist, "")
        end
        for _, r in ipairs(st.groups.roster.r) do if r.w == row.dot and r.base ~= dotA then r.base = dotA; st.groups.roster.dirty = true end end
    end
end

local function bottom(K, ctx, pos, cloaked)
    local st, w = K.st, K.st.w
    st.groups.bottom.goal = ctx.nv and 0 or 1
    st.locT = (st.locT or 0) - 0.25
    if st.locT <= 0 then st.locT = 2; st.sector = ctx.locText or K.district() end
    U.setLabel(w.bl.sector, st.sector or "NIGHT CITY")
    if pos then
        local lat = 37.2 + pos.y / 111000
        local lon = 121.9 - pos.x / (111000 * 0.796)
        U.setLabel(w.bl.gps, string.format("%.4f N", lat) .. DOT .. string.format("%.4f W", lon) .. DOT .. string.format("ALT %d", math.floor(pos.z + 0.5))
            .. DOT .. string.format("HDG %03d", math.floor(ctx.heading or 0)))
    end
    -- Crosstalk's radio (when it is installed): the net, and what is on the air
    st.ctkT = (st.ctkT or 0) - 0.25
    if st.ctkT <= 0 then
        st.ctkT = 0.5
        st.ctkNet, st.ctkTx = nil, nil
        pcall(function()
            local sys = Game.GetScriptableSystemsContainer():Get("Crosstalk.CTSystem")
            if sys then st.ctkNet = sys:GetNet(); st.ctkTx = sys:GetLastTransmission() end
        end)
    end
    local function split(s)
        local f = {}
        for part in (s .. "|"):gmatch("([^|]*)|") do f[#f + 1] = part end
        return f
    end
    local radio, traffic = "", ""
    local ok = pcall(function()
        if type(st.ctkNet) == "string" and st.ctkNet ~= "" then
            local n = split(st.ctkNet)
            radio = string.format("%s  %s MHZ", n[2] or "?", n[3] or "---") .. DOT .. (n[4] or "?") .. DOT .. string.format("%s/%s UNITS", n[5] or "?", n[6] or "?")
            local state = n[4]
            U.tintLabel(w.bl.radio, (state == "COMBAT" and CRIMSON) or ((state == "SEARCH" or state == "ALERT") and AMBER) or (state == "SILENT" and EMBER) or VIOLET)
        end
        if type(st.ctkTx) == "string" and st.ctkTx ~= "" then
            local x = split(st.ctkTx)
            local age, len = tonumber(x[1]) or 99, tonumber(x[2]) or 0
            if age <= len + 6 then
                local text = table.concat(x, "|", 10)
                if #text > 72 then text = text:sub(1, 69) .. "..." end
                traffic = (age <= len and "ON AIR  " or "") .. (x[6] or "?") .. DOT .. text
                U.tintLabel(w.bl.traffic, age <= len and BONE or ASH)
                if radio == "" then radio = string.format("%s  %s MHZ", x[4] or "?", x[5] or "---"); U.tintLabel(w.bl.radio, VIOLET) end
            end
        end
    end)
    if not ok then radio, traffic = "", "" end
    U.setLabel(w.bl.radio, radio)
    U.setLabel(w.bl.traffic, traffic)
    -- the REAPER-NET line (the shroud and the emblem stand left of it)
    U.setLabel(w.br, "REAPER-NET" .. DOT .. (cloaked and "UNSEEN" or (ctx.combat and "HARVEST" or "SILENT")))
    U.tintLabel(w.br, cloaked and SPECTRE or (ctx.combat and CRIMSON or ASH))
end

local function wire(K, ctx)
    local w = K.st.w
    local wr, wc = w.wire, ctx.wire
    local key = wc and (wc.head .. "|" .. wc.name .. "|" .. (wc.lines[1] or "")) or ""
    if wr.key ~= key then
        wr.key = key
        U.setLabel(wr.head, wc and ("WIRE" .. DOT .. wc.head) or "")
        U.setLabel(wr.name, wc and wc.name or "")
        U.setLabel(wr.l1, wc and wc.lines[1] or "")
        U.setLabel(wr.l2, wc and wc.lines[2] or "")
        U.setLabel(wr.meta, wc and wc.meta or "")
        if wc then
            U.tintLabel(wr.head, wc.hot and EMBER or ASH)
            U.tintLabel(wr.meta, wc.hot and CRIMSON or SOOT)
            U.placeLabel(wr.meta, 0, wr.yText + #wc.lines * wr.lineH)
        end
        if U.bay then U.bay.wireDrop = wc and wr.h or 0 end
        wr.a = nil
    end
    if wc and wr.a ~= wc.a then
        wr.a = wc.a
        for _, l in ipairs(wr.all) do l.t:SetOpacity(wc.a); l.sh:SetOpacity(0.75 * wc.a) end
    end
end

function NG.update(K, cfg, dt, ctx)
    local st, w = K.st, K.st.w
    st.session = st.session + dt
    local nvOn = ctx.nv == true
    -- the shared parts: time-slow emblem or spine, the shroud, the bottom line's dock
    if w.emblem then P.emblemTick(K, ctx) else P.spine(K) end
    P.shroudTick(K, ctx)
    P.dockTick(K)
    if ctx.log then
        if NG.themeNote then ctx.log("palette: " .. NG.themeNote); NG.themeNote = nil end
        if R.shroudSay then ctx.log("shroud: " .. R.shroudSay); R.shroudSay = nil end
        if R.emblemWhy then ctx.log("emblem: " .. R.emblemWhy .. "; the drawn spine is used meanwhile"); R.emblemWhy = nil end
    end
    BOSS.update(K, cfg, dt, ctx)   -- its own readings (5 / s) and motion (30 / s)
    SANDY.update(K, cfg, dt, ctx)  -- the same for the Sandevistan meters
    -- the motion at 30 fps
    st.animT = (st.animT or 1) + dt
    if st.animT >= 0.033 then
        animate(K, math.min(0.1, st.animT))
        st.animT = 0
    end
    -- the readings 4 times a second
    st.slow = (st.slow or 1) + dt
    if st.slow < 0.25 then return end
    st.slow = 0
    commsBay(K, ctx.comms)
    lastContact(K, ctx, nvOn)
    -- INTAKE
    local it = ctx.intake
    for i = 1, #w.intake do
        local l, e = w.intake[i], (not nvOn) and it and it[i] or nil
        if e then
            U.setLabel(l, e.text)
            U.tintLabel(l, e.rare and EMBER or (e.kind == "xp" and ASH or BONE))
            l.t:SetOpacity(e.a); l.sh:SetOpacity(0.75 * e.a)
        else
            U.setLabel(l, "")
        end
    end
    wire(K, ctx)
    local list, pos = field(ctx)
    local cloaked = ctx.shroud ~= nil and ctx.shroud.phase == "on"
    -- who sees through the camo (for the shroud's line), nearest first
    st.eyesN, st.eyesD = 0, nil
    if cloaked then
        for _, c in ipairs(list) do
            if c.seesCamo then st.eyesN = st.eyesN + 1; st.eyesD = st.eyesD or c.dist end
        end
    end
    tiles(K, ctx, list, nvOn)
    target(K, ctx, list, nvOn)
    -- the mode line under the title: what REAPER is doing, and the session clock
    local e = math.floor(st.session)
    local mode = cloaked and "UNSEEN" or (ctx.combat and "HARVEST" or "SILENT")
    U.setLabel(w.sub, mode .. DOT .. string.format("%02d:%02d:%02d", math.floor(e / 3600), math.floor(e / 60) % 60, e % 60))
    U.tintLabel(w.sub, cloaked and SPECTRE or (ctx.combat and EMBER or ASH))
    bottom(K, ctx, pos, cloaked)
end

return NG
