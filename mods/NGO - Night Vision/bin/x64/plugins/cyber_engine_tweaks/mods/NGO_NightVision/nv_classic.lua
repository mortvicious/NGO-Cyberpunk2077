-- NGO - Night Vision, Classic design: reads like the game's own Kiroshi optics UI - thin lines, square corner
-- brackets, small captions in the label colour over values in the line colour, a ruler at the top like the
-- scanner's zoom readout.
--
--   frame     four thin corner brackets; KIROSHI OPTICS and the mode's long name in the top-left corner
--   ruler     top centre, by the mode's entry. "amp": amplification 1-8, a marker at the live gain that drops when
--             light hits (LIGHT GUARD beside it while the optic protects itself) and a faint tick at the ceiling.
--             "heat": a heat scale, cold to hot, a tick for every marked body by its heat (blood for one with a line
--             on V) - who runs hottest at a glance
--   VIS       left: a vertical bar of V's exposure with three zone marks, the word under it, darkness under that
--   threats   right: LOS / AWARE counts (heat modes: CAMO / FIRED / CHROME too)
--   marks     square corner brackets round each body (sized from its range), blood = line on V, yellow = aware,
--             thin line colour = blind; a column to the right of the box: range, signature tags, a heat bar
--   ring      shots heard / hits taken as short arcs round the crosshair; off-screen lines as an edge marker
--   range     RNG under the crosshair
--   boot      KIROSHI OPTICS, the calibration step and a thin progress bar; brackets slide out to the corners;
--             shutdown pulls them back in
--   switch    OPTICS MODE and the new mode's long name flickering in between two rules, as the scanner does
--   charge    CELL under the mode line, top left: a thin bar with a tick at the charge needed, the % beside it;
--             yellow when low, red and "CHARGING 12/100" while locked (shown alone, the optic off). Refused key:
--             INSUFFICIENT CHARGE / CHARGING 12/100 · MIN 15 flickers in. Drained out: CELL DEPLETED, the rules
--             snap shut, the strong collapse glitch
-- Every piece asks the element switches (V.E) and the mode's entry (V.M), never a mode number.

local I = require("nv_ink")
local CM = require("nv_common")
local L = {}

local TIMES = "\195\151"
local AMP_TOP = 8

-- ---------------------------------------------------------------- pieces
-- four L-shaped corners: 8 rectangles, placed round a box by placeCorners
local function newCorners(p, parent, col, th)
    local c = { th = th, r = {} }
    for i = 1, 8 do c.r[i] = I.rect(p .. i, parent, 4, th, col, 1, 0, 0) end
    return c
end
local function placeCorners(c, x0, y0, x1, y1, arm, col, a)
    local th, r = c.th, c.r
    local spec = {
        { x0, y0, arm, th }, { x0, y0, th, arm },                         -- top left
        { x1 - arm, y0, arm, th }, { x1 - th, y0, th, arm },              -- top right
        { x0, y1 - th, arm, th }, { x0, y1 - arm, th, arm },              -- bottom left
        { x1 - arm, y1 - th, arm, th }, { x1 - th, y1 - arm, th, arm },   -- bottom right
    }
    for i, sp in ipairs(spec) do
        I.resize(r[i], sp[3], sp[4]); I.place(r[i], sp[1], sp[2])
        if col then I.tint(r[i], col) end
        I.alpha(r[i], a); I.show(r[i], true)
    end
end
local function hideCorners(c) for _, r in ipairs(c.r) do I.show(r, false) end end

-- ---------------------------------------------------------------- build
local function buildMark(K, i)
    local s, C, root = K.s, K.C, K.marks
    local p = "ngonv_cm" .. i
    local th = math.max(2, math.floor(2 * s))
    return {
        box = newCorners(p .. "b", root, C.main, th),
        dist = I.label(p .. "d", root, K.sz.cap, C.main, 0, 0, "left", true),
        tags = I.label(p .. "t", root, K.sz.cap, C.heat, 0, 0, "left", true),
        name = I.label(p .. "n", root, K.sz.sm, C.main, 0, 1, "left", true),
        ht = I.rect(p .. "ht", root, 10, math.max(3, math.floor(3 * s)), C.faint, 0.35, 0, 0),
        hf = I.rect(p .. "hf", root, 10, math.max(3, math.floor(3 * s)), C.heat, 0.95, 0, 0),
    }
end

local function hideMark(mk)
    hideCorners(mk.box); I.showLabel(mk.dist, false); I.showLabel(mk.tags, false); I.showLabel(mk.name, false)
    I.show(mk.ht, false); I.show(mk.hf, false)
end

local function buildFrame(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    w.frame = newCorners("ngonv_cf", K.ui, C.main, math.max(2, math.floor(2 * s)))
    w.brand = I.label("ngonv_cbr", K.ui, sz.cap, C.label, 0, 0, "left", true)
    w.mode = I.label("ngonv_cmo", K.ui, sz.sm, C.main, 0, 0, "left", true)
    I.setLabel(w.brand, "KIROSHI OPTICS")
end

local function buildRuler(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local rw = math.floor(K.H * 0.36)
    local x0, y0 = math.floor(K.W / 2 - rw / 2), math.floor(K.H * 0.075)
    w.rx0, w.ry0, w.rw = x0, y0, rw
    w.rCap = I.label("ngonv_crc", K.ui, sz.cap, C.label, 0.5, 1, "center", true)
    I.placeLabel(w.rCap, K.W / 2, y0 - math.floor(6 * s))
    w.rBase = I.rect("ngonv_crb", K.ui, rw, math.max(1, math.floor(2 * s)), C.main, 0.6, 0, 0)
    I.place(w.rBase, x0, y0 + math.floor(14 * s))
    w.rTick, w.rCell, w.rNum = {}, {}, {}
    for i = 1, AMP_TOP do
        local x = x0 + (i - 1) / (AMP_TOP - 1) * rw
        w.rTick[i] = I.rect("ngonv_crt" .. i, K.ui, math.max(1, math.floor(2 * s)), math.floor((i % 4 == 1 or i == AMP_TOP) and 14 * s or 8 * s), C.main, 0.6, 0.5, 1)
        I.place(w.rTick[i], x, y0 + math.floor(14 * s))
        if i == 1 or i == 4 or i == AMP_TOP then
            local n = I.label("ngonv_crn" .. i, K.ui, sz.cap, C.dim, 0.5, 0, "center", false)
            I.placeLabel(n, x, y0 + math.floor(20 * s)); I.setLabel(n, tostring(i)); w.rNum[#w.rNum + 1] = n
        end
    end
    local cw = math.floor(rw / 10)
    for i = 1, 10 do
        local k = (i - 1) / 9
        local col = { C.dim[1] + (C.heat[1] - C.dim[1]) * k, C.dim[2] + (C.heat[2] - C.dim[2]) * k, C.dim[3] + (C.heat[3] - C.dim[3]) * k }
        w.rCell[i] = I.rect("ngonv_crl" .. i, K.ui, cw - math.max(2, math.floor(3 * s)), math.floor(8 * s), col, 0.35 + 0.5 * k, 0, 0)
        I.place(w.rCell[i], x0 + (i - 1) * cw, y0 + math.floor(18 * s))
    end
    w.rMark = I.rect("ngonv_crm", K.ui, math.max(3, math.floor(4 * s)), math.floor(22 * s), C.warn, 1, 0.5, 1)
    w.rMax = I.rect("ngonv_crx", K.ui, math.max(2, math.floor(2 * s)), math.floor(22 * s), C.dim, 0.6, 0.5, 1)
    w.rVal = I.label("ngonv_crv", K.ui, sz.sm, C.main, 0, 0.5, "left", true)
    w.rGuard = I.label("ngonv_crgd", K.ui, sz.cap, C.warn, 1, 0.5, "right", true)
    I.placeLabel(w.rGuard, x0 - math.floor(16 * s), y0 + math.floor(10 * s)); I.setLabel(w.rGuard, "LIGHT GUARD")
    w.hTick = {}
    for i = 1, CM.SLOTS do w.hTick[i] = I.rect("ngonv_crh" .. i, K.ui, math.max(2, math.floor(3 * s)), math.floor(10 * s), C.main, 0.9, 0.5, 1) end
    w.ampCur = nil
end

local function buildSides(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local vx, vh = math.floor(K.W * 0.06 + 24 * s), math.floor(K.H * 0.20)
    local vy = math.floor(K.H / 2 - vh / 2)
    w.vx, w.vy, w.vh = vx, vy, vh
    local bw = math.max(4, math.floor(6 * s))
    w.vCap = I.label("ngonv_cvc", K.ui, sz.cap, C.label, 0, 1, "left", true); I.placeLabel(w.vCap, vx, vy - math.floor(6 * s))
    I.setLabel(w.vCap, "VIS")
    w.vTrack = I.rect("ngonv_cvt", K.ui, bw, vh, C.faint, 0.35, 0, 1); I.place(w.vTrack, vx, vy + vh)
    w.vFill = I.rect("ngonv_cvf", K.ui, bw, 2, C.main, 0.95, 0, 1); I.place(w.vFill, vx, vy + vh)
    w.vZone = {}
    for i, z in ipairs({ 0.15, 0.4, 0.7 }) do
        w.vZone[i] = I.rect("ngonv_cvz" .. i, K.ui, math.floor(bw * 2.2), math.max(1, math.floor(2 * s)), C.main, 0.55, 0, 0.5)
        I.place(w.vZone[i], vx, vy + vh * (1 - z))
    end
    w.vWord = I.label("ngonv_cvw", K.ui, sz.sm, C.main, 0, 0, "left", true); I.placeLabel(w.vWord, vx, vy + vh + math.floor(8 * s))
    w.vDark = I.label("ngonv_cvd", K.ui, sz.cap, C.dim, 0, 0, "left", false)
    I.placeLabel(w.vDark, vx, vy + vh + math.floor(8 * s) + math.floor(sz.sm * 1.3))
    w.vVal = 0
    local tx, ty = math.floor(K.W * 0.94 - 24 * s), math.floor(K.H / 2 - K.H * 0.06)
    w.thr = {}
    for i = 1, 5 do
        w.thr[i] = I.label("ngonv_cth" .. i, K.ui, sz.sm, C.main, 1, 0, "right", true)
        I.placeLabel(w.thr[i], tx, ty + (i - 1) * math.floor(sz.sm * 1.35))
    end
    w.rng = I.label("ngonv_crg", K.ui, sz.sm, C.main, 0.5, 0, "center", true)
    I.placeLabel(w.rng, K.W / 2, K.H / 2 + K.H * 0.045)
    w.arc = {}
    for i = 1, 8 do w.arc[i] = I.rect("ngonv_cac" .. i, K.marks, math.floor(K.H * 0.04), math.max(3, math.floor(4 * s)), C.warn, 0, 0.5, 0.5) end
    w.edge = {}
    for i = 1, 4 do
        w.edge[i] = { r = I.rect("ngonv_ceg" .. i, K.marks, math.floor(K.H * 0.03), math.max(3, math.floor(5 * s)), C.alert, 0, 0.5, 0.5),
                      l = I.label("ngonv_cel" .. i, K.marks, sz.cap, C.alertText, 0.5, 0, "center", true) }
    end
end

local function buildBoot(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local y = K.H / 2 + K.H * 0.08
    w.bBrand = I.label("ngonv_cbb", K.boot, sz.cap, C.label, 0.5, 0, "center", true); I.placeLabel(w.bBrand, K.W / 2, y)
    I.setLabel(w.bBrand, "KIROSHI OPTICS")
    w.bStep = I.label("ngonv_cbs", K.boot, sz.sm, C.main, 0.5, 0, "center", true)
    I.placeLabel(w.bStep, K.W / 2, y + math.floor(sz.cap * 1.4))
    local bw = math.floor(K.H * 0.26)
    w.bw = bw
    w.bTrack = I.rect("ngonv_cbt", K.boot, bw, math.max(2, math.floor(3 * s)), C.faint, 0.4, 0, 0)
    w.bFill = I.rect("ngonv_cbf", K.boot, 2, math.max(2, math.floor(3 * s)), C.main, 0.95, 0, 0)
    local by = y + math.floor(sz.cap * 1.4) + math.floor(sz.sm * 1.5)
    I.place(w.bTrack, K.W / 2 - bw / 2, by); I.place(w.bFill, K.W / 2 - bw / 2, by)
end

local function buildSwitch(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local y = K.H * 0.6
    w.swCap = I.label("ngonv_cwc", K.sw, sz.cap, C.label, 0.5, 1, "center", true)
    I.placeLabel(w.swCap, K.W / 2, y - math.floor(6 * s)); I.setLabel(w.swCap, "OPTICS MODE")
    w.swName = I.label("ngonv_cwn", K.sw, math.floor(sz.big * 1.1), C.main, 0.5, 0, "center", true)
    I.placeLabel(w.swName, K.W / 2, y)
    w.swTop = I.rect("ngonv_cwt", K.sw, 2, math.max(1, math.floor(2 * s)), C.main, 0.8, 0.5, 0.5)
    w.swBot = I.rect("ngonv_cwb", K.sw, 2, math.max(1, math.floor(2 * s)), C.main, 0.8, 0.5, 0.5)
    I.place(w.swTop, K.W / 2, y - sz.cap * 1.9); I.place(w.swBot, K.W / 2, y + sz.big * 1.5)
end

local function buildPower(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local x = math.floor(K.W * 0.06 + 14 * s)
    local y = math.floor(K.H * 0.08 + 10 * s + sz.cap * 1.3 + sz.sm * 1.55)
    local bw, th = math.floor(K.H * 0.11), math.max(3, math.floor(4 * s))
    w.px, w.py, w.pbw, w.pth = x, y, bw, th
    w.pCap = I.label("ngonv_cpc", K.pw, sz.cap, C.label, 0, 0.5, "left", true); I.placeLabel(w.pCap, x, y); I.setLabel(w.pCap, "CELL")
    local bx = x + math.floor(sz.cap * 2.6)
    w.pbx = bx
    w.pTrack = I.rect("ngonv_cpt", K.pw, bw, th, C.faint, 0.4, 0, 0.5); I.place(w.pTrack, bx, y)
    w.pFill = I.rect("ngonv_cpf", K.pw, 2, th, C.main, 0.95, 0, 0.5); I.place(w.pFill, bx, y)
    w.pMin = I.rect("ngonv_cpm", K.pw, math.max(2, math.floor(2 * s)), th * 3, C.main, 0.8, 0.5, 0.5)
    w.pVal = I.label("ngonv_cpv", K.pw, sz.cap, C.main, 0, 0.5, "left", true); I.placeLabel(w.pVal, bx + bw + math.floor(10 * s), y)
    w.pCur = nil
end

function L.build(K)
    K.w = {}
    K.slotW = {}
    for i = 1, CM.SLOTS do K.slotW[i] = buildMark(K, i) end
    buildFrame(K)
    buildRuler(K)
    buildSides(K)
    buildBoot(K)
    buildSwitch(K)
    buildPower(K)
end

-- ---------------------------------------------------------------- update
local function markColour(C, t, M)
    local f, hostile = t.flags, CM.HOSTILE[t.kind] == true
    if f.O and M.cloak then return C.cold, 0.9 end
    if hostile and f.L then return C.alert, 1 end
    if hostile and f.A then return C.warn, 0.95 end
    if not hostile then return C.dim, 0.8 end
    return C.main, 0.55
end

local function drawMark(K, mk, sl, V, aimed)
    local t, C, s, a = sl.t, K.C, K.s, sl.a * V.alpha
    if not t or a < 0.02 then hideMark(mk); return end
    local f, M = t.flags, V.M
    local hostile = CM.HOSTILE[t.kind] == true
    local x, y = sl.x * K.W, sl.y * K.H
    -- the box encloses the body: a person is about 1.9 / range of the screen height at the game's field of view
    local h = K.H * math.max(0.012, math.min(0.25, 1.06 / math.max(1, t.dist))) * V.ui.markSize
    local r = h * 0.45
    local col, alpha = markColour(C, t, M)
    placeCorners(mk.box, x - r, y - h, x + r, y + h, math.max(4, r * 0.45), col, a * alpha)
    -- a column right of the box (never on the body): range, tags, heat bar
    local cx, cy = x + r + math.floor(8 * s), y - h
    local showD = aimed or f.L or f.A or M.heat or false
    I.showLabel(mk.dist, showD)
    if showD then
        I.setLabel(mk.dist, CM.metres(t.dist) .. "M"); I.tintLabel(mk.dist, col)
        I.placeLabel(mk.dist, cx, cy); I.alphaLabel(mk.dist, a)
    end
    local tags = CM.tags(t, M, aimed and 3 or 2, V.E)
    if hostile and f.L then table.insert(tags, 1, "LOS") end
    I.showLabel(mk.tags, #tags > 0)
    local ty = cy + math.floor(K.sz.cap * 1.25)
    if #tags > 0 then
        I.setLabel(mk.tags, table.concat(tags, "  ")); I.placeLabel(mk.tags, cx, ty)
        I.tintLabel(mk.tags, (f.L and hostile) and C.alertText or ((f.O and M.cloak) and C.cold or C.heat))
        I.alphaLabel(mk.tags, a)
    end
    local heat = M.heat and V.E.heat or false
    I.show(mk.ht, heat); I.show(mk.hf, heat)
    if heat then
        local hy, hw, th = ty + math.floor(K.sz.cap * (#tags > 0 and 1.35 or 0.1)), K.H * 0.03, math.max(3, math.floor(3 * s))
        I.resize(mk.ht, hw, th); I.place(mk.ht, cx, hy); I.alpha(mk.ht, 0.35 * a)
        I.resize(mk.hf, math.max(1, hw * t.heat), th); I.place(mk.hf, cx, hy); I.alpha(mk.hf, a)
    end
    local nm = (aimed or f.B) and t.name ~= "" and t.name or nil
    I.showLabel(mk.name, nm ~= nil)
    if nm then I.setLabel(mk.name, nm); I.placeLabel(mk.name, x - r, y - h - math.floor(4 * s)); I.tintLabel(mk.name, col); I.alphaLabel(mk.name, a) end
end

local function drawFrame(K, V, inset)
    local w, s = K.w, K.s
    local ix, iy = K.W * 0.06 * inset + K.W / 2 * (1 - inset), K.H * 0.08 * inset + K.H / 2 * (1 - inset)
    placeCorners(w.frame, ix, iy, K.W - ix, K.H - iy, K.H * 0.05, nil, 0.55 * (V.shut and (1 - V.shut) or 1))
    local on = V.E.mode
    I.showLabel(w.brand, on); I.showLabel(w.mode, on)
    if not on then return end
    I.placeLabel(w.brand, ix + math.floor(14 * s), iy + math.floor(10 * s))
    I.placeLabel(w.mode, ix + math.floor(14 * s), iy + math.floor(10 * s) + math.floor(K.sz.cap * 1.3))
    local txt = V.M.long
    if V.M.gain then txt = txt .. "  " .. TIMES .. string.format("%.1f", V.st.amp) end
    I.setLabel(w.mode, txt); I.tintLabel(w.mode, V.M.layer and K.C.accent or K.C.main)
end

local function drawAmp(K, V, on)
    local w, C = K.w, K.C
    for _, t in ipairs(w.rTick) do I.show(t, on) end
    for _, n in ipairs(w.rNum) do I.showLabel(n, on) end
    I.show(w.rBase, on); I.show(w.rMark, on); I.show(w.rMax, on); I.showLabel(w.rVal, on)
    local guard = on and V.gain.guard > 0
    I.showLabel(w.rGuard, guard)
    if not on then return end
    local y = w.ry0 + math.floor(14 * K.s)
    -- the marker glides with the live gain: down fast when light hits, back slowly
    local goal = V.st.amp
    w.ampCur = w.ampCur and (w.ampCur + (goal - w.ampCur) * (goal < w.ampCur and 0.5 or 0.12)) or goal
    local function at(v) return w.rx0 + math.max(0, math.min(1, (v - 1) / (AMP_TOP - 1))) * w.rw end
    I.place(w.rMark, at(w.ampCur), y); I.tint(w.rMark, guard and C.warn or C.main)
    I.place(w.rMax, at(V.gain.max), y)
    I.setLabel(w.rVal, TIMES .. string.format("%.1f", V.st.amp)); I.tintLabel(w.rVal, guard and C.warn or C.main)
    I.placeLabel(w.rVal, w.rx0 + w.rw + math.floor(16 * K.s), w.ry0 + math.floor(10 * K.s))
    if guard then I.alphaLabel(w.rGuard, 0.6 + 0.4 * math.abs(math.sin(V.t * 18))) end
end

local function drawRuler(K, V)
    local w, C, M = K.w, K.C, V.M
    local amp = (M.ruler == "amp" and V.E.gain) or false
    local heat = (M.ruler == "heat" and V.E.heat) or false
    local meter = (M.ruler == "meter" and M.meter and V.E.mode) or false
    drawAmp(K, V, amp)
    for _, c in ipairs(w.rCell) do I.show(c, heat or meter) end
    I.showLabel(w.rCap, amp or heat or meter)
    I.setLabel(w.rCap, heat and "THERMAL SCALE" or "AMPLIFICATION")
    if meter then
        -- a mode's own meter: ten cells in its colour, lit to its value, the value's words at the right end
        local cap, val, words, role = M.meter(V)
        local col = C[role or "accent"] or C.accent
        local lit = math.floor(math.max(0, math.min(1, val or 0)) * 10 + 0.5)
        for i, c in ipairs(w.rCell) do I.tint(c, col); I.alpha(c, (i <= lit and 0.9 or 0.15) * V.alpha) end
        I.setLabel(w.rCap, cap)
        I.showLabel(w.rVal, true); I.setLabel(w.rVal, words or ""); I.tintLabel(w.rVal, col)
        I.placeLabel(w.rVal, w.rx0 + w.rw + math.floor(16 * K.s), w.ry0 + math.floor(22 * K.s))
    end
    for i, tk in ipairs(w.hTick) do
        local sl = K.slots[i]
        local t = heat and sl.t or nil
        I.show(tk, t ~= nil and sl.a > 0.05)
        if t and sl.a > 0.05 then
            I.place(tk, w.rx0 + t.heat * w.rw, w.ry0 + math.floor(16 * K.s))
            I.tint(tk, (t.flags.L and CM.HOSTILE[t.kind]) and C.alert or (t.flags.O and C.cold or C.main))
            I.alpha(tk, sl.a * V.alpha)
        end
    end
end

local function drawVis(K, V)
    local w, C, st = K.w, K.C, V.st
    local on = V.E.seen
    I.showLabel(w.vCap, on); I.show(w.vTrack, on); I.show(w.vFill, on); I.showLabel(w.vWord, on)
    for _, z in ipairs(w.vZone) do I.show(z, on) end
    I.showLabel(w.vDark, (on and V.M.gain) or false)        -- darkness matters to a light-amplifying mode
    if not on then return end
    local e = st.exposure
    local ecol = (e >= 0.7 and C.alert) or (e >= 0.4 and C.warn) or C.main
    w.vVal = w.vVal + (e - w.vVal) * 0.25
    I.resize(w.vFill, math.max(4, math.floor(6 * K.s)), math.max(2, w.vh * w.vVal)); I.tint(w.vFill, ecol)
    I.setLabel(w.vWord, CM.exposureWord(e)); I.tintLabel(w.vWord, e >= 0.7 and C.alertText or ecol)
    I.setLabel(w.vDark, "DARK " .. math.floor(st.light * 100 + 0.5) .. "%")
end

local function drawThreats(K, V)
    local w, C, n = K.w, K.C, V.n
    local rows = {}
    if V.E.count then
        rows[1] = { "LOS " .. n.line, n.line > 0 and C.alertText or C.faint }
        rows[2] = { "AWARE " .. n.aware, n.aware > 0 and C.warn or C.faint }
    end
    if V.M.rows then                                        -- a mode's own rows (its counts)
        for _, r in ipairs(V.M.rows(V)) do rows[#rows + 1] = { r[1], C[r[2]] or C.main } end
    elseif V.M.heat then
        if V.E.camo then rows[#rows + 1] = { "CAMO " .. n.camo, n.camo > 0 and C.cold or C.faint } end
        if V.E.fired then rows[#rows + 1] = { "FIRED " .. n.hot, n.hot > 0 and C.heat or C.faint } end
        if V.E.chrome then rows[#rows + 1] = { "CHROME " .. n.chrome, n.chrome > 0 and C.heat or C.faint } end
    end
    for i, l in ipairs(w.thr) do
        local row = rows[i]
        I.showLabel(l, row ~= nil)
        if row then I.setLabel(l, row[1]); I.tintLabel(l, row[2]) end
    end
    I.showLabel(w.rng, V.range ~= nil)
    if V.range then I.setLabel(w.rng, "RNG " .. CM.metres(V.range) .. "M") end
end

local function drawRing(K, V)
    local w, C, cx, cy = K.w, K.C, K.W / 2, K.H / 2
    local R1 = K.H * 0.10
    for i, r in ipairs(w.arc) do
        local sh = V.E.shots and V.shots[i] or nil
        I.show(r, sh ~= nil)
        if sh then
            local rad = math.rad(sh.ang)
            I.place(r, cx + math.sin(rad) * R1, cy - math.cos(rad) * R1)
            I.rot(r, sh.ang)
            I.tint(r, sh.hit and C.alert or C.warn)
            I.alpha(r, (1 - sh.t / sh.life) * V.alpha)
        end
    end
    local RB = K.H * 0.28
    for i, e in ipairs(w.edge) do
        local t = V.behind[i]
        I.show(e.r, t ~= nil); I.showLabel(e.l, t ~= nil)
        if t then
            local rad = math.rad(t.bearing)
            local ex = math.max(K.H * 0.05, math.min(K.W - K.H * 0.05, cx + math.sin(rad) * RB))
            local ey = math.max(K.H * 0.05, math.min(K.H * 0.95, cy - math.cos(rad) * RB))
            I.place(e.r, ex, ey); I.rot(e.r, t.bearing); I.alpha(e.r, (0.65 + 0.35 * math.sin(V.t * 6)) * V.alpha)
            I.setLabel(e.l, "LOS " .. CM.metres(t.dist) .. "M"); I.placeLabel(e.l, ex, ey + K.H * 0.014); I.alphaLabel(e.l, V.alpha)
        end
    end
end

local function drawBoot(K, V)
    local w = K.w
    local p = V.E.boot and (V.boot or (V.shut and (1 - V.shut))) or nil
    I.show(K.boot, p ~= nil)
    if not p then return end
    local i = math.min(3, math.floor(p * 3) + 1)
    I.setLabel(w.bStep, V.shut and "OPTICS OFFLINE" or (V.M.csteps[i] or ""))
    I.resize(w.bFill, math.max(2, w.bw * p), math.max(2, math.floor(3 * K.s)))
    local a = V.shut and (1 - V.shut) or 1
    I.alphaLabel(w.bBrand, a); I.alphaLabel(w.bStep, a)
    I.alpha(w.bTrack, 0.4 * a); I.alpha(w.bFill, 0.95 * a)
end

local function drawPower(K, V)
    local w, C = K.w, K.C
    local pv = V.power
    I.show(K.pw, pv ~= nil and (V.offline or (V.st.readouts and V.E.mode)))
    if not pv then return end
    w.pCur = w.pCur and (w.pCur + (pv.frac - w.pCur) * 0.15) or pv.frac      -- a recovering cell fills back up
    local col = pv.locked and C.alert or (pv.low and C.warn or C.main)
    I.resize(w.pFill, math.max(2, w.pbw * w.pCur), w.pth); I.tint(w.pFill, col)
    I.alpha(w.pFill, pv.low and (0.55 + 0.45 * math.abs(math.sin(V.t * 5))) or 0.95)
    I.place(w.pMin, w.pbx + w.pbw * pv.min, w.py)
    I.setLabel(w.pVal, pv.locked and pv.text or (pv.value .. "%")); I.tintLabel(w.pVal, pv.locked and C.alertText or col)
    I.alpha(K.pw, V.offline and 1 or (V.boot and math.min(1, V.boot * 1.5) or 1))
end

-- the mode switch: OPTICS MODE, the new mode's long name flickering in between two rules that open out.
-- A power moment uses the same pieces: refused (R) or drained out (D, the rules snap shut)
local function drawSwitch(K, V)
    local w, C = K.w, K.C
    local mo = V.moment
    local p = mo and mo.p or V.sw
    I.show(K.sw, p ~= nil)
    if not p then return end
    local col, word, cap = C[V.M.accent] or C.main, V.M.long, "OPTICS MODE"
    if mo then
        local pv = V.power or { value = 0, need = 15 }
        col = mo.kind == "R" and C.warn or C.alert
        cap = (mo.kind == "D" and "CELL DEPLETED") or (mo.kind == "K" and "OPTICS NOT INSTALLED") or "INSUFFICIENT CHARGE"
        word = (mo.kind == "D" and "OPTICS OFFLINE") or (mo.kind == "K" and "NO CYBEREYES")
            or ("CHARGING " .. pv.value .. "/100  \194\183  MIN " .. pv.need)
    end
    I.setLabel(w.swCap, cap)
    local fade = p < 0.8 and 1 or (1 - (p - 0.8) / 0.2)
    local flick = (p > 0.55 or math.random() < 0.55) and 1 or 0.15
    I.setLabel(w.swName, word); I.tintLabel(w.swName, col); I.alphaLabel(w.swName, fade * flick)
    I.alphaLabel(w.swCap, fade * ((math.random() < 0.8) and 1 or 0.3)); I.tintLabel(w.swCap, mo and col or C.label)
    local open = (mo and mo.kind == "D") and math.max(0, 1 - p * 1.5) or math.min(1, p * 2.5)
    local rw, th = K.H * 0.32 * open, math.max(1, math.floor(2 * K.s))
    I.resize(w.swTop, math.max(2, rw), th); I.resize(w.swBot, math.max(2, rw), th)
    I.alpha(w.swTop, 0.8 * fade); I.alpha(w.swBot, 0.8 * fade)
end

function L.update(K, V, dt)
    if V.offline then                                   -- the optic is off: only the cell and a power moment
        I.show(K.marks, false); I.show(K.ui, false); I.show(K.boot, false)
        drawPower(K, V); drawSwitch(K, V)
        return
    end
    I.show(K.marks, true)
    drawPower(K, V)
    for i, mk in ipairs(K.slotW) do
        if V.M.ownMarks then hideMark(mk) else drawMark(K, mk, K.slots[i], V, V.aimed ~= nil and K.slots[i].t == V.aimed) end
    end
    drawRing(K, V)
    local on = V.st.readouts and not V.M.plain
    I.show(K.ui, on)
    if on then
        I.alpha(K.ui, V.boot and math.min(1, V.boot * 1.5) or (V.shut and (1 - V.shut) or (V.sw and V.alpha or 1)))
        -- the frame slides out from the centre during the boot and back in on shutdown
        local inset = V.boot and math.min(1, V.boot * 1.5) or (V.shut and (1 - V.shut) or 1)
        drawFrame(K, V, inset)
        drawRuler(K, V)
        drawVis(K, V)
        drawThreats(K, V)
    end
    drawBoot(K, V)
    drawSwitch(K, V)
end

return L
