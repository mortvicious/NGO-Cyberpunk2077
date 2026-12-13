-- NGO - Night Vision, Reaper design: System Reaper HUD's language (new generation) - diamonds, hairlines with one
-- blood accent, small dim captions over large values, a middle dot between words, no ASCII brackets or bars.
-- Placed where System Reaper does not draw: marks on the bodies, a ring round the crosshair, one block at the
-- bottom centre (System Reaper owns the corners and the right-hand target card).
--
--   marks     (text always to the right of the mark, never on the body)
--             LINE   a filled diamond in blood inside a turning diamond frame, ticks closing in, "LINE · 23"
--             AWARE  a diamond frame in pale amber, the range beside it
--             blind  a faint pip (only with "all hostiles")
--             heat modes: a heat column beside each mark, signature words (CAMO in the cold tone)
--   ring      shots heard (amber) and hits taken (blood) as a pointer of two diamonds at their bearing;
--             someone off screen with a line on V: a diamond at the edge of a wider ring, "LINE"
--   range     beside the crosshair: metres to what it rests on
--   block     OPTIC (the mode's value, a gain bar that ducks when light hits - "GUARD" while the optic protects
--             itself - and its foot) | SEEN (word + 10 segments) | LINES (count, aware)
--   boot      a hairline drawn out from the centre and three steps lit in turn; shutdown draws it back in
--   switch    the new mode's name eaten by glyph corruption that resolves, torn slabs in its accent colour
--   charge    the block's hairline is the charge: lit to the charge, a tick at the charge needed to switch on,
--             "CHARGE 64" at its end; amber when low, blood and "CHARGING 12/100" while locked (shown alone, the
--             optic off, until it can be used again). Refused key: "CHARGING 12/100" corrupted in, a short tear.
--             Drained out: "CHARGE DEPLETED", slabs in blood, the strong collapse glitch
-- Every piece asks the element switches (V.E) and the mode's entry (V.M), never a mode number.

local I = require("nv_ink")
local CM = require("nv_common")
local R = {}

local DOT = "  \194\183  "

-- ---------------------------------------------------------------- pieces
-- a diamond frame: a square outline in its own canvas, the canvas turned 45 degrees about its centre
local function newFrame(name, parent, col, th)
    local f = { th = th }
    f.cv = I.canvas(name, parent)
    f.cv:SetAnchor(inkEAnchor.TopLeft)
    I.anchorPoint(f.cv, 0.5, 0.5)
    pcall(function() f.cv:SetRenderTransformPivot(I.vec2(0.5, 0.5)) end)
    f.e = {}
    for i = 1, 4 do f.e[i] = I.rect(name .. "e" .. i, f.cv, 4, 4, col, 1, 0, 0) end
    return f
end
local function frameSize(f, d)
    d = math.max(4, math.floor(d + 0.5))
    if f.d == d then return end
    f.d = d
    I.resize(f.cv, d, d)
    local th = f.th
    I.resize(f.e[1], d, th); I.place(f.e[1], 0, 0)
    I.resize(f.e[2], d, th); I.place(f.e[2], 0, d - th)
    I.resize(f.e[3], th, d); I.place(f.e[3], 0, 0)
    I.resize(f.e[4], th, d); I.place(f.e[4], d - th, 0)
end
local function frameTint(f, col) for _, e in ipairs(f.e) do I.tint(e, col) end end

local function diamond(name, parent, d, col, a)
    local r = I.rect(name, parent, d, d, col, a or 1, 0.5, 0.5)
    I.rot(r, 45); I.rot(r, 45)     -- (the first call only finds out whether rotation works)
    return r
end

-- ---------------------------------------------------------------- build
local function buildMark(K, i)
    local s, C, root = K.s, K.C, K.marks
    local p = "ngonv_rm" .. i
    local mk = {}
    mk.frame = newFrame(p .. "f", root, C.alert, math.max(2, math.floor(2 * s)))
    I.rot(mk.frame.cv, 45); I.rot(mk.frame.cv, 45)
    mk.core = diamond(p .. "c", root, 8, C.alert, 1)
    mk.tl = I.rect(p .. "tl", root, 10, math.max(2, math.floor(2 * s)), C.alert, 1, 1, 0.5)
    mk.tr = I.rect(p .. "tr", root, 10, math.max(2, math.floor(2 * s)), C.alert, 1, 0, 0.5)
    mk.ht = I.rect(p .. "ht", root, math.max(3, math.floor(3 * s)), 10, C.faint, 0.35, 0.5, 1)
    mk.hf = I.rect(p .. "hf", root, math.max(3, math.floor(3 * s)), 10, C.heat, 0.95, 0.5, 1)
    mk.cap = I.label(p .. "cp", root, K.sz.cap, C.dim, 0, 0.5, "left", true)
    mk.name = I.label(p .. "nm", root, K.sz.sm, C.main, 0, 1, "left", true)
    return mk
end

local function hideMark(mk)
    I.show(mk.frame.cv, false); I.show(mk.core, false); I.show(mk.tl, false); I.show(mk.tr, false)
    I.show(mk.ht, false); I.show(mk.hf, false); I.showLabel(mk.cap, false); I.showLabel(mk.name, false)
end

local function buildRing(K)
    local w, s, C = K.w, K.s, K.C
    w.shot = {}
    for i = 1, 8 do
        w.shot[i] = { a = diamond("ngonv_rsa" .. i, K.marks, math.floor(12 * s), C.warn, 0),
                      b = diamond("ngonv_rsb" .. i, K.marks, math.floor(7 * s), C.warn, 0) }
    end
    w.behind = {}
    for i = 1, 4 do
        w.behind[i] = { d = diamond("ngonv_rbd" .. i, K.marks, math.floor(14 * s), C.alert, 0),
                        l = I.label("ngonv_rbl" .. i, K.marks, K.sz.cap, C.alertText, 0.5, 0, "center", true) }
    end
    w.rgDot = diamond("ngonv_rgd", K.ui, math.max(5, math.floor(6 * s)), C.main, 0.9)
    w.rgVal = I.label("ngonv_rgv", K.ui, K.sz.sm, C.main, 0, 0.5, "left", true)
    w.rgCap = I.label("ngonv_rgc", K.ui, K.sz.cap, C.faint, 0, 0.5, "left", true)
end

local function buildBlock(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local pw = math.floor(K.H * 0.46)
    local x0, y0 = math.floor(K.W / 2 - pw / 2), math.floor(K.H * 0.83)
    w.x0, w.y0, w.pw = x0, y0, pw
    local hair = math.max(1, math.floor(2 * s))
    w.rule = I.rect("ngonv_rrl", K.ui, pw, hair, C.dim, 0.3, 0, 0); I.place(w.rule, x0, y0)
    w.acc = I.rect("ngonv_rra", K.ui, math.floor(46 * s), math.max(2, hair), C.alert, 0.9, 0, 0); I.place(w.acc, x0, y0)
    local tw = math.floor(pw / 3)
    local cy, vy = y0 + math.floor(12 * s), y0 + math.floor(12 * s) + math.floor(sz.cap * 1.3)
    local by = vy + math.floor(sz.big * 1.2)              -- the gain bar's line (OPTIC) / the meter's (SEEN)
    local fy = by + math.floor(9 * s)                     -- feet
    w.tile = {}
    for i, id in ipairs({ "o", "s", "l" }) do
        local x = x0 + (i - 1) * tw
        local t = { x = x }
        t.cap = I.label("ngonv_rtc" .. id, K.ui, sz.cap, C.faint, 0, 0, "left", true); I.placeLabel(t.cap, x, cy)
        t.val = I.label("ngonv_rtv" .. id, K.ui, sz.big, C.main, 0, 0, "left", true); I.placeLabel(t.val, x, vy)
        t.foot = I.label("ngonv_rtf" .. id, K.ui, sz.cap, C.dim, 0, 0, "left", false); I.placeLabel(t.foot, x, fy)
        w.tile[id] = t
    end
    I.setLabel(w.tile.s.cap, "SEEN"); I.setLabel(w.tile.l.cap, "LINES")
    I.showLabel(w.tile.s.foot, false)
    -- OPTIC: the gain bar (track to the ceiling, fill = live gain)
    local gw, gh = tw - math.floor(18 * s), math.max(3, math.floor(4 * s))
    w.gw, w.gh = gw, gh
    w.gTrack = I.rect("ngonv_rgt", K.ui, gw, gh, C.dim, 0.2, 0, 0); I.place(w.gTrack, x0, by)
    w.gFill = I.rect("ngonv_rgf", K.ui, 2, gh, C.main, 0.95, 0, 0); I.place(w.gFill, x0, by)
    w.gCur = 1
    -- SEEN: ten segments lit from the left
    local n, gap = 10, math.max(2, math.floor(3 * s))
    local segW = math.floor((tw - math.floor(18 * s) - gap * (n - 1)) / n)
    w.seg = {}
    for i = 1, n do
        w.seg[i] = I.rect("ngonv_rsg" .. i, K.ui, segW, gh, C.dim, 0.2, 0, 0)
        I.place(w.seg[i], x0 + tw + (i - 1) * (segW + gap), by)
    end
    w.segCur = 0
end

local function buildBoot(K)
    local w, s, C = K.w, K.s, K.C
    w.bLine = I.rect("ngonv_rbt", K.boot, 2, math.max(1, math.floor(2 * s)), C.main, 0.8, 0.5, 0.5)
    I.place(w.bLine, K.W / 2, K.H / 2 + K.H * 0.06)
    w.bAcc = diamond("ngonv_rbc", K.boot, math.floor(10 * s), C.alert, 0.9)
    I.place(w.bAcc, K.W / 2, K.H / 2 + K.H * 0.06)
    w.bStep = {}
    for i = 1, 3 do w.bStep[i] = I.label("ngonv_rbs" .. i, K.boot, K.sz.cap, C.faint, 0.5, 0, "center", true) end
end

local function buildSwitch(K)
    local w, s, C = K.w, K.s, K.C
    local y = K.H * 0.6
    w.swCap = I.label("ngonv_rwc", K.sw, K.sz.cap, C.faint, 0.5, 1, "center", true)
    I.placeLabel(w.swCap, K.W / 2, y - math.floor(4 * s)); I.setLabel(w.swCap, "OPTIC")
    w.swName = I.label("ngonv_rwn", K.sw, math.floor(K.sz.big * 1.35), C.main, 0.5, 0, "center", true)
    I.placeLabel(w.swName, K.W / 2, y)
    w.swSlab = {}
    for i = 1, 5 do w.swSlab[i] = I.rect("ngonv_rws" .. i, K.sw, 10, math.max(2, math.floor(3 * s)), C.main, 0, 0, 0.5) end
end

local function buildPower(K)
    local w, s, C, sz = K.w, K.s, K.C, K.sz
    local th = math.max(2, math.floor(3 * s))
    w.pTrack = I.rect("ngonv_rpt", K.pw, w.pw, th, C.dim, 0.25, 0, 0.5); I.place(w.pTrack, w.x0, w.y0)
    w.pFill = I.rect("ngonv_rpf", K.pw, 2, th, C.main, 0.9, 0, 0.5); I.place(w.pFill, w.x0, w.y0)
    w.pMin = I.rect("ngonv_rpm", K.pw, math.max(2, math.floor(2 * s)), math.floor(10 * s), C.dim, 0.8, 0.5, 0.5)
    I.place(w.pMin, w.x0 + w.pw * 0.15, w.y0)
    w.pCap = I.label("ngonv_rpc", K.pw, sz.cap, C.faint, 1, 1, "right", true)
    I.placeLabel(w.pCap, w.x0 + w.pw, w.y0 - math.floor(5 * s))
    w.pCur = nil
end

function R.build(K)
    K.w = {}
    K.slotW = {}
    for i = 1, CM.SLOTS do K.slotW[i] = buildMark(K, i) end
    buildRing(K)
    buildBlock(K)
    buildBoot(K)
    buildSwitch(K)
    buildPower(K)
end

-- ---------------------------------------------------------------- update
local function markRadius(K, t, size)
    return K.H * 0.012 * size * math.max(0.6, math.min(1.7, math.sqrt(15 / math.max(2, t.dist))))
end

-- frame, core and ticks; returns whether ticks are drawn (the text moves out past them)
local function drawShape(K, mk, t, x, y, r, a, V)
    local C, f, hostile = K.C, t.flags, CM.HOSTILE[t.kind] == true
    local col, frame, core = C.faint, false, r * 0.7
    if f.O and V.M.cloak then col, frame, core = C.cold, true, 0
    elseif hostile and f.L then col, frame, core = C.alert, true, r * 1.1
    elseif hostile and f.A then col, frame, core = C.warn, true, 0
    elseif not hostile then col, frame, core = C.main, true, 0 end
    I.show(mk.frame.cv, frame)
    if frame then
        frameSize(mk.frame, r * 2.6)
        frameTint(mk.frame, col)
        I.place(mk.frame.cv, x, y)
        I.alpha(mk.frame.cv, a * (f.L and 1 or 0.85))
        I.rot(mk.frame.cv, (f.L and hostile) and (45 + (V.t * 40) % 90) or 45)   -- turns while it has a line on V
    end
    I.show(mk.core, core > 0)
    if core > 0 then
        I.resize(mk.core, core, core); I.tint(mk.core, col); I.place(mk.core, x, y)
        I.alpha(mk.core, a * ((hostile and (f.L or f.A)) and 1 or 0.55))
    end
    local tick = hostile and f.L or false
    I.show(mk.tl, tick); I.show(mk.tr, tick)
    if tick then
        local gap, len, th = r * 2.4, r * 1.6, math.max(2, math.floor(2 * K.s))
        I.resize(mk.tl, len, th); I.resize(mk.tr, len, th)
        I.place(mk.tl, x - gap, y); I.place(mk.tr, x + gap, y)
        I.alpha(mk.tl, a); I.alpha(mk.tr, a)
    end
    return tick
end

local function drawText(K, mk, t, x, y, r, a, V, aimed, tick)
    local C, f, hostile = K.C, t.flags, CM.HOSTILE[t.kind] == true
    local tx = x + (tick and r * 4.4 or r * 2.2)
    local nm = (aimed or f.B) and t.name ~= "" and t.name or nil
    local parts = {}
    if tick then parts[#parts + 1] = "LINE" end
    for _, tag in ipairs(CM.tags(t, V.M, aimed and 3 or 2, V.E)) do parts[#parts + 1] = tag end
    local showCap = aimed or #parts > 0 or (hostile and f.A)
    if showCap then parts[#parts + 1] = CM.metres(t.dist) end
    I.showLabel(mk.cap, showCap)
    if showCap then
        local capCol = (tick and C.alertText) or ((f.O and V.M.cloak) and C.cold) or ((f.W and V.M.heat and V.E.fired) and C.heat) or C.dim
        I.setLabel(mk.cap, table.concat(parts, DOT)); I.tintLabel(mk.cap, capCol)
        I.placeLabel(mk.cap, tx, nm and (y + K.sz.cap * 0.6) or y)
        I.alphaLabel(mk.cap, a * (aimed and 1 or 0.85))
    end
    I.showLabel(mk.name, nm ~= nil)
    if nm then I.setLabel(mk.name, nm); I.placeLabel(mk.name, tx, y - K.sz.cap * 0.1); I.alphaLabel(mk.name, a) end
end

local function drawMark(K, mk, sl, V, aimed)
    local t, a = sl.t, sl.a * V.alpha
    if not t or a < 0.02 then hideMark(mk); return end
    local x, y = sl.x * K.W, sl.y * K.H
    local r = markRadius(K, t, V.ui.markSize)
    local tick = drawShape(K, mk, t, x, y, r, a, V)
    local heat = V.M.heat and V.E.heat
    I.show(mk.ht, heat); I.show(mk.hf, heat)
    if heat then
        local hh, w = r * 3, math.max(3, math.floor(3 * K.s))
        local hx, hy = x - r * 2.4 - (tick and r * 1.9 or 0), y + r * 1.5
        I.resize(mk.ht, w, hh); I.place(mk.ht, hx, hy); I.alpha(mk.ht, 0.35 * a)
        I.resize(mk.hf, w, math.max(1, hh * t.heat)); I.place(mk.hf, hx, hy); I.alpha(mk.hf, a)
    end
    drawText(K, mk, t, x, y, r, a, V, aimed, tick)
end

local function drawRing(K, V)
    local w, C, cx, cy = K.w, K.C, K.W / 2, K.H / 2
    local R1, R2 = K.H * 0.12, K.H * 0.135
    for i, d in ipairs(w.shot) do
        local sh = V.E.shots and V.shots[i] or nil
        I.show(d.a, sh ~= nil); I.show(d.b, sh ~= nil)
        if sh then
            local rad = math.rad(sh.ang)
            local sx, sy = math.sin(rad), -math.cos(rad)
            local col = sh.hit and C.alert or C.warn
            local fade = (1 - sh.t / sh.life) * V.alpha
            I.tint(d.a, col); I.tint(d.b, col)
            I.place(d.a, cx + sx * R1, cy + sy * R1); I.place(d.b, cx + sx * R2, cy + sy * R2)
            I.alpha(d.a, fade); I.alpha(d.b, fade * 0.8)
        end
    end
    local RB = K.H * 0.30
    for i, b in ipairs(w.behind) do
        local t = V.behind[i]
        I.show(b.d, t ~= nil); I.showLabel(b.l, t ~= nil)
        if t then
            local rad = math.rad(t.bearing)
            local bx = math.max(K.H * 0.05, math.min(K.W - K.H * 0.05, cx + math.sin(rad) * RB))
            local by = math.max(K.H * 0.05, math.min(K.H * 0.95, cy - math.cos(rad) * RB))
            I.place(b.d, bx, by); I.alpha(b.d, (0.65 + 0.35 * math.sin(V.t * 6)) * V.alpha)
            I.setLabel(b.l, "LINE" .. DOT .. CM.metres(t.dist)); I.placeLabel(b.l, bx, by + K.H * 0.014); I.alphaLabel(b.l, V.alpha)
        end
    end
end

local function showTile(t, on) I.showLabel(t.cap, on); I.showLabel(t.val, on); I.showLabel(t.foot, on) end

local function drawRange(K, V)
    local w = K.w
    local hasR = V.range ~= nil
    I.show(w.rgDot, hasR); I.showLabel(w.rgVal, hasR); I.showLabel(w.rgCap, hasR)
    if not hasR then return end
    local x, y = K.W / 2 + K.H * 0.045, K.H / 2 + K.H * 0.022
    I.place(w.rgDot, x, y)
    I.setLabel(w.rgVal, CM.metres(V.range)); I.placeLabel(w.rgVal, x + K.H * 0.012, y)
    I.placeLabel(w.rgCap, x + K.H * 0.012 + K.sz.sm * (#CM.metres(V.range) * 0.5 + 0.4), y + K.sz.cap * 0.1)
    I.setLabel(w.rgCap, "M")
end

local function drawOptic(K, V)
    local w, C, M, tl = K.w, K.C, V.M, K.w.tile.o
    local on = V.E.mode
    showTile(tl, on)
    local gainOn = on and M.gain and V.E.gain
    I.show(w.gTrack, gainOn or false); I.show(w.gFill, gainOn or false)
    if not on then return end
    local val, foot, role = M.optic(V)
    local guard = gainOn and V.gain.guard > 0
    I.setLabel(tl.cap, "OPTIC" .. DOT .. (guard and "GUARD" or M.name)); I.tintLabel(tl.cap, guard and C.warn or C.faint)
    I.setLabel(tl.val, val); I.tintLabel(tl.val, guard and C.warn or (M.layer and C.accent or C.main))
    I.setLabel(tl.foot, foot); I.tintLabel(tl.foot, C[role] or C.dim)
    if gainOn then
        -- glides down fast and back slowly, like the gain itself; amber while the optic guards against light
        local goal = V.gain.g
        w.gCur = w.gCur + (goal - w.gCur) * (goal < w.gCur and 0.5 or 0.12)
        I.resize(w.gFill, math.max(2, w.gw * w.gCur), w.gh)
        I.tint(w.gFill, guard and C.warn or C.main)
        I.alpha(w.gFill, guard and (0.6 + 0.4 * math.abs(math.sin(V.t * 18))) or 0.95)
    end
end

local function drawSeen(K, V)
    local w, C, tl = K.w, K.C, K.w.tile.s
    local on = V.E.seen
    I.showLabel(tl.cap, on); I.showLabel(tl.val, on)
    for _, r in ipairs(w.seg) do I.show(r, on) end
    if not on then return end
    local e = V.st.exposure
    local ecol = (e >= 0.7 and C.alert) or (e >= 0.4 and C.warn) or C.main
    I.setLabel(tl.val, CM.exposureWord(e)); I.tintLabel(tl.val, e >= 0.7 and C.alertText or ecol)
    w.segCur = w.segCur + (e - w.segCur) * 0.25
    local lit = math.floor(w.segCur * #w.seg + 0.5)
    for i, r in ipairs(w.seg) do I.tint(r, i <= lit and ecol or C.dim); I.alpha(r, i <= lit and 0.95 or 0.2) end
end

local function drawBlock(K, V, on)
    local w, C, n = K.w, K.C, V.n
    I.show(K.ui, on)
    if not on then return end
    I.alpha(K.ui, V.alpha)
    drawRange(K, V)
    drawOptic(K, V)
    drawSeen(K, V)
    local tl = w.tile.l
    showTile(tl, V.E.count)
    if V.E.count then
        I.setLabel(tl.val, tostring(n.line)); I.tintLabel(tl.val, n.line > 0 and C.alertText or C.faint)
        I.setLabel(tl.foot, "AWARE " .. n.aware); I.tintLabel(tl.foot, n.aware > 0 and C.warn or C.dim)
    end
end

local function drawBoot(K, V)
    local w, C = K.w, K.C
    local p = V.E.boot and (V.boot or (V.shut and (1 - V.shut))) or nil
    I.show(K.boot, p ~= nil)
    if not p then return end
    local y = K.H / 2 + K.H * 0.06
    I.resize(w.bLine, math.max(2, K.W * 0.42 * math.min(1, p * 1.4)), math.max(1, math.floor(2 * K.s)))
    I.alpha(w.bLine, 0.8 * (V.shut and (1 - V.shut) or 1))
    I.alpha(w.bAcc, (V.boot and (math.floor(V.t * 8) % 2 == 0) and 1 or 0.4))
    local gapX = K.H * 0.16
    for i, l in ipairs(w.bStep) do
        I.setLabel(l, V.M.steps[i] or "")
        I.placeLabel(l, K.W / 2 + (i - 2) * gapX, y + K.H * 0.014)
        local reached, done = p >= (i - 1) / 3, p >= i / 3
        I.tintLabel(l, done and C.main or (reached and C.alertText or C.faint))
        I.alphaLabel(l, V.shut and (1 - V.shut) or ((reached and not done) and (0.5 + 0.5 * math.sin(V.t * 14)) or 1))
    end
end

local function drawPower(K, V)
    local w, C = K.w, K.C
    local pv = V.power
    I.show(K.pw, pv ~= nil and (V.offline or V.st.readouts))
    if not pv then return end
    -- the fill glides (a recovering charge visibly fills back up)
    w.pCur = w.pCur and (w.pCur + (pv.frac - w.pCur) * 0.15) or pv.frac
    local col = C[pv.role] or C.main
    I.resize(w.pFill, math.max(2, w.pw * w.pCur), math.max(2, math.floor(3 * K.s))); I.tint(w.pFill, col)
    I.alpha(w.pFill, pv.low and (0.55 + 0.45 * math.abs(math.sin(V.t * 5))) or 0.9)
    I.place(w.pMin, w.x0 + w.pw * pv.min, w.y0); I.tint(w.pMin, pv.locked and C.alertText or C.dim)
    I.setLabel(w.pCap, pv.text); I.tintLabel(w.pCap, pv.locked and C.alertText or (pv.low and C.warn or C.faint))
    I.alpha(K.pw, V.offline and 1 or V.alpha)
end

-- the mode switch: the new mode's name corrupted by glyphs that resolve, slabs torn across in its accent colour.
-- A power moment uses the same pieces: refused (R) or drained out (D)
local function drawSwitch(K, V)
    local w, C = K.w, K.C
    local mo = V.moment
    local p = mo and mo.p or V.sw
    I.show(K.sw, p ~= nil)
    if not p then return end
    local col, word = C[V.M.accent] or C.main, V.M.name
    if mo then
        local pv = V.power or { value = 0, need = 15 }
        col = mo.kind == "R" and C.warn or C.alert
        word = (mo.kind == "D" and "CHARGE DEPLETED") or (mo.kind == "K" and "NO CYBEREYES") or ("CHARGING " .. pv.value .. "/100")
        I.setLabel(w.swCap, (mo.kind == "D" and "OPTIC" .. DOT .. "COLLAPSE") or (mo.kind == "K" and "OPTIC" .. DOT .. "MISSING")
            or ("OPTIC" .. DOT .. "NEEDS " .. pv.need))
    else
        I.setLabel(w.swCap, "OPTIC")
    end
    local fade = p < 0.8 and 1 or (1 - (p - 0.8) / 0.2)
    I.setLabel(w.swName, CM.corrupt(word, mo and math.min(1, p * 1.6) or p)); I.tintLabel(w.swName, col)
    I.alphaLabel(w.swName, fade * (0.55 + 0.45 * math.random()))
    I.alphaLabel(w.swCap, fade)
    for _, r in ipairs(w.swSlab) do
        local on = math.random() < 0.7 * (1 - p)
        I.show(r, on)
        if on then
            I.resize(r, K.W * (0.05 + 0.25 * math.random()), math.max(2, math.floor((2 + 6 * math.random()) * K.s)))
            I.place(r, K.W * math.random() * 0.8, K.H * (0.2 + 0.6 * math.random()))
            I.tint(r, math.random() < 0.3 and C.alert or col); I.alpha(r, 0.15 + 0.35 * math.random())
        end
    end
end

function R.update(K, V, dt)
    if V.offline then                                   -- the optic is off: only the charge and a power moment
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
    drawBlock(K, V, V.st.readouts and V.alpha > 0.02 and not V.M.plain)
    drawBoot(K, V)
    drawSwitch(K, V)
end

return R
