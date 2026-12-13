-- NGO - Night Vision: what both designs share - choosing what to mark, the mark slots, shot bearings, glitches,
-- boot / shutdown progress, and the optic's own surface (scanlines, tube scintillation, tear, flashes).
-- Everything here works on the plain tables nv_parse.lua makes; the ink calls go through nv_ink.lua.

local I = require("nv_ink")
local C = {}

C.SLOTS = 12          -- marks drawn at once
C.SHOT_LIFE = 2.6     -- seconds a heard shot stays on the ring
C.HIT_LIFE = 1.6
C.BOOT_LEN = 1.2      -- used when the script half does not say how long its boot / shutdown lasts
C.SHUT_LEN = 0.5
C.SWITCH_LEN = 0.3    -- a mode switch (phase 4) when the script half does not say how long it lasts

local function clamp01(x) return math.max(0, math.min(1, x or 0)) end
C.clamp01 = clamp01

local HOSTILE = { H = true, D = true, T = true }
C.HOSTILE = HOSTILE

-- ---------------------------------------------------------------- what is marked
-- By the mode's entry (nv_modes.lua), M:
--   every mode: hostiles (unaware ones as a faint pip only when marks = 2); a plain mode marks nothing
--   M.cloak false (night): a cloaked target is never shown - the tube amplifies light and optical camo bends it
--   M.heat (thermal): plus anyone whose heat gives away chrome, a hot barrel or a cloak (neutrals included: a
--        Sandevistan in a crowd is worth knowing)
-- E = the element switches (Ui()); nil = all on
local ALL_ON = setmetatable({}, { __index = function() return true end })
C.ALL_ON = ALL_ON

function C.keep(t, M, marks, E)
    E = E or ALL_ON
    if M.plain or marks == 0 or not E.marks then return false end
    if M.keep then return M.keep(t, marks, E) end       -- a mode with its own idea of what is worth a mark
    if t.kind == "V" then return false end
    local f, hostile = t.flags, HOSTILE[t.kind] == true
    local knows = f.L or f.A
    if f.O and not (M.cloak and E.camo) then return false end   -- not seen, or cloak marks switched off
    local hot = M.heat and f.W and E.fired
    if hostile then return marks == 2 or knows or f.O or hot or false end
    return marks == 2 and M.heat and ((E.chrome and (f.S or f.K or f.X)) or f.O or hot) or false
end

function C.priority(t)
    local f = t.flags
    return (f.L and 100 or 0) + (f.W and 40 or 0) + (f.O and 30 or 0) + (f.A and 20 or 0) + (f.B and 15 or 0)
        + ((f.S or f.K) and 10 or 0) - math.min(50, t.dist * 0.25)
end

-- the view the designs draw: marks (on screen, best first, at most SLOTS), off-screen lines, counts, the aimed target
function C.view(st, targets, W, H, E, M)
    E = E or ALL_ON
    local v = { marks = {}, behind = {}, away = {}, n = { line = 0, aware = 0, camo = 0, hot = 0, chrome = 0, sig = 0, m = 0, m2 = 0, near = nil } }
    local n = v.n
    for _, t in ipairs(targets) do
        local f, hostile = t.flags, HOSTILE[t.kind] == true
        local seen = M.cloak or not f.O
        if hostile and seen then
            if f.L then n.line = n.line + 1 elseif f.A then n.aware = n.aware + 1 end
        end
        if M.heat then
            if f.O then n.camo = n.camo + 1 end
            if f.W then n.hot = n.hot + 1 end
            if f.S or f.K then n.chrome = n.chrome + 1 end
            if t.kind ~= "V" then n.sig = n.sig + 1 end
        end
        if M.count then M.count(n, t) end
        if C.keep(t, M, st.marks, E) then
            t.pri = (M.priority or C.priority)(t)
            if t.onScreen then v.marks[#v.marks + 1] = t
            elseif M.away and t.bearing then v.away[#v.away + 1] = t            -- a mode's own off-screen list (Echo)
            elseif f.L and hostile and seen and t.bearing and E.behind then v.behind[#v.behind + 1] = t end
        end
    end
    table.sort(v.marks, function(a, b) if a.pri ~= b.pri then return a.pri > b.pri end return a.id < b.id end)
    while #v.marks > C.SLOTS do table.remove(v.marks) end
    -- aimed: the mark nearest the crosshair, within 7 % of the screen height
    local best, bestR = nil, 0.07
    for _, t in ipairs(v.marks) do
        local dx, dy = (t.x - 0.5) * W / H, t.y - 0.5
        local r = math.sqrt(dx * dx + dy * dy)
        if r < bestR then best, bestR = t, r end
    end
    v.aimed = best
    if st.aim and st.aim >= 0 then v.range = st.aim elseif best then v.range = best.dist end
    if not E.range then v.range = nil end
    return v
end

-- ---------------------------------------------------------------- mark slots
function C.newSlots(n)
    local s = {}
    for i = 1, n or C.SLOTS do s[i] = { i = i, id = nil, x = 0, y = 0, gx = 0, gy = 0, a = 0, goal = 0, t = nil } end
    return s
end

-- give each mark a slot; the same target keeps its slot (no jumping), slots left over fade out where they are
function C.assign(slots, marks)
    local byId = {}
    for _, s in ipairs(slots) do s.taken = false; if s.id then byId[s.id] = s end end
    local rest = {}
    for _, t in ipairs(marks) do
        local s = byId[t.id]
        if s and not s.taken then
            s.taken, s.t, s.gx, s.gy, s.goal = true, t, t.x, t.y, 1
        else
            rest[#rest + 1] = t
        end
    end
    for _, t in ipairs(rest) do
        local pick
        for _, s in ipairs(slots) do                         -- an empty slot first, then the faintest fading one
            if not s.taken then
                if s.id == nil then pick = s; break end
                if pick == nil or s.a < pick.a then pick = s end
            end
        end
        if not pick then break end
        pick.taken, pick.id, pick.t, pick.goal = true, t.id, t, 1
        pick.x, pick.y, pick.gx, pick.gy, pick.a = t.x, t.y, t.x, t.y, 0
    end
    for _, s in ipairs(slots) do if not s.taken then s.goal = 0 end end
end

-- every frame: glide to the read position (slower while time is dilated: the optic lags), fade in / out
function C.stepSlots(slots, dt, lag)
    local k = 1 - math.exp(-dt * (lag and 4 or 16))
    local fk = math.min(1, dt * 7)
    for _, s in ipairs(slots) do
        s.x = s.x + (s.gx - s.x) * k
        s.y = s.y + (s.gy - s.y) * k
        s.a = s.a + (s.goal - s.a) * fk
        if s.goal == 0 and s.a < 0.02 then s.a, s.id, s.t = 0, nil, nil end
    end
end

-- ---------------------------------------------------------------- shots heard / hits taken
-- events: SHOT (a shot heard; bearing in degrees from where V looks, clockwise), HIT (V was hit from a bearing)
function C.addEvents(list, events)
    for _, e in ipairs(events) do
        if (e.kind == "SHOT" or e.kind == "HIT") and e.bearing then
            list[#list + 1] = { ang = e.bearing % 360, t = 0, life = e.kind == "HIT" and C.HIT_LIFE or C.SHOT_LIFE, hit = e.kind == "HIT", dist = e.dist }
        end
    end
    while #list > 8 do table.remove(list, 1) end
end
function C.stepShots(list, dt)
    for i = #list, 1, -1 do
        local s = list[i]
        s.t = s.t + dt
        if s.t >= s.life then table.remove(list, i) end
    end
end

-- ---------------------------------------------------------------- glitches (flags G, H, S)
function C.newGlitch() return { hurt = 0, tear = 0, lag = false, prev = {}, nextTear = 0.5, jx = 0, jy = 0 } end
function C.stepGlitch(g, flags, dt)
    if flags.H and not g.prev.H then g.hurt = 0.35 end
    if flags.G and not g.prev.G then g.tear = 0.25 end
    g.prev = { H = flags.H, G = flags.G, S = flags.S }
    g.lag = flags.S == true
    g.hurt = math.max(0, g.hurt - dt)
    g.tear = math.max(0, g.tear - dt)
    if g.lag then
        g.nextTear = g.nextTear - dt
        if g.nextTear <= 0 then g.tear = math.max(g.tear, 0.08); g.nextTear = 0.5 + math.random() * 0.6 end
    end
    if g.hurt > 0 then
        local amp = 10 * g.hurt / 0.35
        g.jx, g.jy = (math.random() - 0.5) * amp, (math.random() - 0.5) * amp * 0.5
    elseif g.tear > 0 then
        g.jx, g.jy = (math.random() - 0.5) * 6, 0
    else
        g.jx, g.jy = 0, 0
    end
end

-- ---------------------------------------------------------------- auto-gain (night)
-- amp is the live gain the script half sets (it ducks fast when V steps into light, recovers slowly); ampMax the
-- ceiling the player set (when the script half does not send it: the highest gain seen since the optic came on).
-- g = amp / ampMax. A drop to under 70 % of the recent gain is a duck: the optic protecting itself (guard 1.6 s).
function C.newGain() return { g = 1, max = 1, peak = 0, slow = nil, guard = 0, duck = false } end
function C.stepGain(gs, st, M, dt)
    gs.duck = false
    if not M.gain then gs.g, gs.guard, gs.slow = 1, 0, nil; return end
    local amp = st.amp
    gs.peak = math.max(gs.peak, amp)
    gs.max = (st.ampMax and st.ampMax > 0) and st.ampMax or math.max(gs.peak, 1)
    gs.g = clamp01(amp / gs.max)
    if gs.slow == nil then gs.slow = amp end
    gs.slow = gs.slow + (amp - gs.slow) * math.min(1, dt * 1.2)
    if gs.guard > 0 then gs.guard = math.max(0, gs.guard - dt) end
    if amp < gs.slow * 0.7 and gs.guard <= 0 then gs.guard, gs.duck = 1.6, true end
end

-- ---------------------------------------------------------------- power moments (flags R, D)
-- R: the key was refused while the charge is under powerMin - a short refused glitch, CHARGING nn/100.
-- D: drained out - a strong collapse glitch back to normal vision.
C.MOMENT_LEN = { R = 0.6, K = 0.8, D = 0.9 }   -- K: refused because V has no cybereyes
function C.newMoment() return { kind = nil, t = 0, len = 0, prev = {} } end
-- at each read: a flag that just appeared starts its moment (D wins over R)
function C.momentEdge(mo, flags, g, glitchOn)
    local kind = (flags.D and not mo.prev.D and "D") or (flags.R and not mo.prev.R and (flags.K and "K" or "R")) or nil
    mo.prev = { R = flags.R, D = flags.D }
    if not kind then return false end
    mo.kind, mo.t, mo.len = kind, 0, C.MOMENT_LEN[kind]
    if glitchOn then
        if kind == "D" then g.hurt, g.tear = 0.35, 0.9 else g.tear = math.max(g.tear, 0.3); g.hurt = math.max(g.hurt, 0.15) end
    end
    return true
end
-- every frame; returns the moment's progress 0..1, or nil when none runs
function C.stepMoment(mo, dt)
    if not mo.kind then return nil end
    mo.t = mo.t + dt
    if mo.t >= mo.len then mo.kind = nil; return nil end
    return mo.t / mo.len
end

-- the charge meter's words and colour role: "CHARGE 64" / "CHARGING 12/100" (locked) ; low = under 25 or state 1
function C.powerView(st)
    if not st.power or st.power < 0 then return nil end
    local p = math.floor(st.power + 0.5)
    local locked = st.powerState == 2
    local low = not locked and (st.powerState == 1 or p < 25)
    return {
        frac = clamp01(st.power / 100), min = clamp01((st.powerMin or 15) / 100), locked = locked, low = low,
        text = locked and ("CHARGING " .. p .. "/100") or ("CHARGE " .. p),
        role = locked and "alert" or (low and "warn" or "main"),
        flicker = not locked and p < 8,                       -- near the end the whole overlay starts to flicker
        value = p, need = math.floor((st.powerMin or 15) + 0.5),
    }
end

-- ---------------------------------------------------------------- boot / shutdown progress
-- returns boot, shut, switch (each 0..1 while that phase runs, else nil)
local function len(st, default) return (st.phaseLen and st.phaseLen > 0) and st.phaseLen or default end
function C.phaseProgress(st)
    if st.phase == 1 then return clamp01(st.phaseT / len(st, C.BOOT_LEN)), nil, nil end
    if st.phase == 3 then return nil, clamp01(st.phaseT / len(st, C.SHUT_LEN)), nil end
    if st.phase == 4 then return nil, nil, clamp01(st.phaseT / len(st, C.SWITCH_LEN)) end
    return nil, nil, nil
end

-- a word half-eaten by glyph corruption that resolves as p goes 0 -> 1 (Reaper's mode switch)
local GLYPHS = { "/", "\\", "#", "=", "%", "+", "_", "|" }
function C.corrupt(word, p)
    local out = {}
    for i = 1, #word do
        local ch = word:sub(i, i)
        if ch ~= " " and math.random() > p * 1.25 - 0.1 then ch = GLYPHS[math.random(#GLYPHS)] end
        out[#out + 1] = ch
    end
    return table.concat(out)
end

-- ---------------------------------------------------------------- the optic's surface
-- scanlines (static, rebuilt only when the setting changes), scintillation specks (an image tube's noise: more in
-- deeper darkness), a tear band (glitch), a hurt flash and the thermal sensor's shutter flash (non-uniformity
-- correction, seen during the thermal boot)
local SPECKS = 36

function C.buildFx(K)
    local fx = { scan = "" }
    fx.cv = I.canvas("ngonv_fx", K.root)
    fx.flash = I.rect("ngonv_flash", fx.cv, K.W, K.H, K.C.main, 0, 0, 0)
    fx.hurt = I.rect("ngonv_hurt", fx.cv, K.W, K.H, K.C.alert, 0, 0, 0)
    fx.tear = I.rect("ngonv_tear", fx.cv, K.W, math.max(3, math.floor(K.H * 0.012)), K.C.main, 0, 0, 0.5)
    fx.speck = {}
    for i = 1, SPECKS do
        local d = math.max(2, math.floor(3 * K.s))
        fx.speck[i] = I.rect("ngonv_g" .. i, fx.cv, d, d, K.C.main, 0, 0.5, 0.5)
    end
    fx.grainT = 0
    K.fx = fx
end

local function buildScan(K, mode, level)
    local fx = K.fx
    if fx.scanCv and I.valid(fx.scanCv) then pcall(function() fx.cv:RemoveChild(fx.scanCv) end) end
    fx.scanCv, fx.scan = nil, mode .. "|" .. level
    if mode == 0 or level <= 0 then return end
    local cv = I.canvas("ngonv_scan", fx.cv)
    local gap = (mode == 1) and math.max(3, math.floor(K.H / 360 + 0.5)) or math.max(4, math.floor(K.H / 200 + 0.5))
    local th = (mode == 1) and 1 or math.max(2, math.floor(gap / 2))
    local a = ((mode == 1) and 0.10 or 0.16) * level
    local n = 0
    for y = 0, K.H, gap do
        n = n + 1
        I.place(I.rect("ngonv_sl" .. n, cv, K.W, th, { 0, 0, 0 }, a, 0, 0), 0, y)
    end
    fx.scanCv, fx.scanN = cv, n
end

-- lv = { scan, grain } levels (Ui()), gain = the night gain 0..1 (fewer sparks when the tube's gain ducks)
function C.updateFx(K, st, g, boot, dt, lv, gain, M)
    local fx = K.fx
    local scanLevel = M.plain and 0 or math.floor((lv and lv.scan or 1) * 20 + 0.5) / 20
    if fx.scan ~= st.scan .. "|" .. scanLevel then buildScan(K, st.scan, scanLevel) end
    -- scintillation: re-thrown 15 times a second
    fx.grainT = fx.grainT + dt
    if fx.grainT >= 1 / 15 then
        fx.grainT = 0
        local amount = st.grain * (lv and lv.grain or 1) * (0.35 + 0.65 * st.light) * (M.heat and 0.5 or (gain or 1))
            * (M.plain and 0 or 1)
        local lit = math.floor(SPECKS * clamp01(amount) + 0.5)
        for i, r in ipairs(fx.speck) do
            if i <= lit then
                I.place(r, math.random() * K.W, math.random() * K.H)
                I.alpha(r, 0.25 + 0.5 * math.random())
                I.show(r, true)
            else
                I.show(r, false)
            end
        end
    end
    -- tear: a bright band at a random height while a tear runs
    if g.tear > 0 then
        I.place(fx.tear, 0, K.H * (0.15 + 0.7 * math.random()))
        I.alpha(fx.tear, 0.10 + 0.12 * math.random())
        I.show(fx.tear, true)
    else
        I.show(fx.tear, false)
    end
    -- hurt: a short flick of the alert colour over everything the optic draws
    I.alpha(fx.hurt, g.hurt > 0 and (0.04 + 0.10 * math.random()) * g.hurt / 0.35 or 0)
    I.show(fx.hurt, g.hurt > 0)
    -- shutter flash: thermal boot, at 35 % of it (the sensor's non-uniformity correction)
    local fl = 0
    if boot and M.flash then fl = math.max(0, 1 - math.abs(boot - M.flash) / 0.06) * 0.22 end
    I.alpha(fx.flash, fl)
    I.show(fx.flash, fl > 0)
end

-- a short readable word for V's exposure
function C.exposureWord(e)
    if e < 0.15 then return "UNSEEN" elseif e < 0.4 then return "DIM" elseif e < 0.7 then return "LIT" end
    return "EXPOSED"
end

-- signature tags, strongest first (thermal; L / A are drawn by the mark itself)
local TAGS = { { "O", "CAMO" }, { "W", "FIRED" }, { "S", "SANDY" }, { "K", "KRZ" }, { "X", "NET" }, { "M", "BLEED" }, { "B", "BOSS" } }
C.TAGS = TAGS
local TAG_SWITCH = { O = "camo", W = "fired", S = "chrome", K = "chrome", X = "chrome", M = "bleed" }
function C.tags(t, M, max, E)
    E = E or ALL_ON
    local out = {}
    for _, p in ipairs(TAGS) do
        local sw = TAG_SWITCH[p[1]]
        if t.flags[p[1]] and (M.heat or p[1] == "B") and (not sw or E[sw]) then out[#out + 1] = p[2] end
        if #out >= (max or 3) then break end
    end
    return out
end

-- metres, short: 7.4 / 23 / 140
function C.metres(d)
    if not d or d < 0 then return "--" end
    if d < 10 then return string.format("%.1f", d) end
    return tostring(math.floor(d + 0.5))
end

return C
