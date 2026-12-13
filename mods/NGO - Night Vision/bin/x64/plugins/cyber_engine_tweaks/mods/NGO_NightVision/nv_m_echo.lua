-- NGO - Night Vision, mode 6: ECHO - sound made visible: where noise comes from, through walls.
-- Identity: pale sonar blue (Reaper) / cyan (Night City). Motion: ripples - rings swell out of every source, faster
-- and wider the louder it is; the compass round the crosshair lights where sounds come from and fades.
-- Draws: no body marks; ripples on each source with its kind and range ("STEPS 14M"), a 24-segment compass for
-- every sound heard (on screen or not).
-- Data: System.reds' `Sounds()` (id|kind|bearing|dist|age|loud|x|y - init.lua turns each into a target of kind S,
-- loudness fading with age), or a target's info `snd=STEPS;lvl=0.6`, and Events `SOUND|bearing|dist|id|STEPS:0.6`;
-- SHOT / HIT events light the compass too. Without any: anything aware or with a line is "VOICE", a hot barrel
-- "GUNFIRE".

local I = require("nv_ink")
local SH = require("nv_shape")
local CM = require("nv_common")
local DOT = "  \194\183  "
local F = {}
local RINGS = 3
local SEGS = 24
local LIFE = 1.6

local function sound(t)
    local m = t.info.map
    if m.snd then return m.snd:upper(), math.max(0.05, math.min(1, tonumber(m.lvl) or 0.5)) end
    if t.flags.W then return "GUNFIRE", 1 end
    if t.flags.L or t.flags.A then return "VOICE", 0.4 end
    return nil, 0
end

local function keep(t, marks, E)
    local snd = sound(t)
    if not snd then return false end
    if marks == 1 then return CM.HOSTILE[t.kind] == true or t.kind == "S" end
    return true
end

local function count(n, t)
    local snd, lvl = sound(t)
    if not snd then return end
    n.m = n.m + 1
    if lvl > n.m2 then n.m2 = lvl; n.near = t.dist end
end

local function priority(t) local _, lvl = sound(t); return lvl * 100 + (CM.HOSTILE[t.kind] and 20 or 0) - math.min(40, t.dist * 0.5) end

local function optic(V)
    local n = V.n
    if n.m == 0 then return "ECHO", "QUIET", "dim" end
    return "ECHO", "LOUDEST " .. CM.metres(n.near or 0) .. "M", n.m2 >= 0.8 and "warn" or "accent"
end

F.entry = {
    id = 6, key = "echo", name = "ECHO", long = "ECHO LOCATOR", ownMarks = true, accent = "accent", ruler = "meter",
    steps = { "MICROPHONES", "NOISE" .. DOT .. "FLOOR", "LOCK" }, csteps = { "AUDIO ARRAY", "NOISE FLOOR", "SOURCE LOCK" },
    keep = keep, count = count, priority = priority, optic = optic, events = { SOUND = true }, away = true, sounds = true,
    meter = function(V) return "NOISE", V.n.m2, V.n.m > 0 and (math.floor(V.n.m2 * 100 + 0.5) .. "%") or "QUIET" end,
    rows = function(V)
        local n = V.n
        return { { "SOURCES " .. n.m, n.m > 0 and "accent" or "faint" },
                 { n.m > 0 and ("LOUDEST " .. CM.metres(n.near or 0) .. "M") or "QUIET", n.m2 >= 0.8 and "warn" or "faint" } }
    end,
}

local layer = {}
F.entry.layer = layer

function layer.build(K)
    local L = { slot = {}, seg = {}, heard = {} }
    local th = math.max(2, math.floor(2 * K.s))
    for i = 1, #K.slots do
        local p = "ngonv_xe" .. i
        local s = { ring = {}, lbl = I.label(p .. "l", K.layer, K.sz.cap, K.C.accent, 0.5, 0, "center", true) }
        for r = 1, RINGS do s.ring[r] = SH.outline(p .. "r" .. r, K.layer, th, K.C.accent, K.design) end
        L.slot[i] = s
    end
    L.R = K.H * 0.16
    local segLen = math.floor(2 * math.pi * L.R / SEGS * 0.7)
    for k = 1, SEGS do
        local ang = (k - 0.5) / SEGS * 360
        local r = I.rect("ngonv_xes" .. k, K.layer, segLen, math.max(2, math.floor(3 * K.s)), K.C.accent, 0, 0.5, 0.5)
        local rad = math.rad(ang)
        I.place(r, K.W / 2 + math.sin(rad) * L.R, K.H / 2 - math.cos(rad) * L.R)
        I.rot(r, ang); I.rot(r, ang)
        L.seg[k] = { r = r, lit = 0 }
    end
    K.L = L
end

-- events at each read: sounds and shots light the compass
function layer.onEvents(K, events)
    local heard = K.L.heard
    for _, e in ipairs(events) do
        if e.bearing and (e.kind == "SOUND" or e.kind == "SHOT" or e.kind == "HIT") then
            local typ, lvl = (e.text or ""):match("^%s*(%a*)%s*:?%s*([%d%.]*)")
            heard[#heard + 1] = { ang = e.bearing % 360, lvl = (e.kind ~= "SOUND") and 1 or math.max(0.1, math.min(1, tonumber(lvl) or 0.5)), t = 0 }
        end
    end
    while #heard > 16 do table.remove(heard, 1) end
end

local function drawCompass(K, V, dt)
    local L = K.L
    local on = V.E.compass
    for _, s in ipairs(L.seg) do s.lit = 0 end
    for i = #L.heard, 1, -1 do
        local h = L.heard[i]
        h.t = h.t + dt
        if h.t >= LIFE then table.remove(L.heard, i) else
            local k = math.floor(h.ang / 360 * SEGS) % SEGS + 1
            local v = h.lvl * (1 - h.t / LIFE)
            for dk = -1, 1 do                                   -- a loud sound spreads to its neighbours
                local s = L.seg[(k - 1 + dk) % SEGS + 1]
                s.lit = math.max(s.lit, dk == 0 and v or v * 0.4 * h.lvl)
            end
        end
    end
    for _, b in ipairs(V.away or {}) do                     -- off-screen sources with a bearing
        local s = L.seg[math.floor((b.bearing % 360) / 360 * SEGS) % SEGS + 1]
        s.lit = math.max(s.lit, 0.5)
    end
    for _, s in ipairs(L.seg) do
        I.show(s.r, on)
        if on then I.alpha(s.r, V.alpha * (0.12 + 0.88 * s.lit)); I.tint(s.r, s.lit > 0.8 and K.C.warn or K.C.accent) end
    end
end

function layer.update(K, V, dt)
    local L, C = K.L, K.C
    drawCompass(K, V, dt)
    for i, sl in ipairs(K.slots) do
        local s, t = L.slot[i], sl.t
        if not t or sl.a < 0.03 then
            for _, o in ipairs(s.ring) do SH.hide(o) end
            I.showLabel(s.lbl, false)
        else
            local snd, lvl = sound(t)
            local a, x, y = sl.a * V.alpha, sl.x * K.W, sl.y * K.H
            local base = K.H * 0.012 * V.ui.markSize
            local speed = 0.5 + lvl * 1.3
            local col = lvl >= 0.8 and C.warn or C.accent
            for r, o in ipairs(s.ring) do
                if V.E.ripples or r == 1 then
                    local ph = (V.t * speed + r / RINGS) % 1
                    SH.size(o, base * (1 + ph * (3 + lvl * 6))); SH.tint(o, col); SH.at(o, x, y, a * (1 - ph) * (0.4 + 0.6 * lvl))
                else SH.hide(o) end
            end
            I.setLabel(s.lbl, (snd or "") .. "  " .. CM.metres(t.dist) .. "M"); I.tintLabel(s.lbl, col)
            I.placeLabel(s.lbl, x, y + base * 2.2); I.alphaLabel(s.lbl, a); I.showLabel(s.lbl, true)
        end
    end
end

return F
