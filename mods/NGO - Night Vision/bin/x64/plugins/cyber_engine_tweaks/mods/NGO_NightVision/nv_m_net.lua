-- NGO - Night Vision, mode 5: NET - the local network: devices, the links between them, netrunners tracing V.
-- Identity: acid green (Reaper) / the game's net green (Night City). Motion: digital - nodes snap to a coarse grid,
-- links draw themselves from node to node, a trace closes round its netrunner tick by tick.
-- Draws: no body marks; nodes (square / diamond by design) with "CAM  SUB2"; a link to the node each hangs on; a
-- netrunner tracing V gets a ring of ticks filling with the trace and a line to the crosshair (to V).
-- Data: Targets' `link` (the node it hangs on, `V` = tracing V) and info `dev=CAM|TUR|AP|DEV|NPC|RUN|DRN;on=0/1;
-- net=<subnet>;trace=0-1` (System.reds; `net=runner|trace` also read), `Links()` for the lines (else `link`).
-- Without them: kinds T / K / P / E / D are nodes, X netrunners, no links.

local I = require("nv_ink")
local SH = require("nv_shape")
local CM = require("nv_common")
local DOT = "  \194\183  "
local F = {}
local TICKS = 12
local KIND_DEV = { T = "TUR", K = "CAM", P = "AP", E = "DEV", D = "DRN", V = "CAR" }
local DEV_WORD = { camera = "CAM", turret = "TUR", ["access point"] = "AP", device = "DEV", drone = "DRN", run = "RUNNER" }
local LINKS = 16

-- trace progress 0-1; -1 = tracing V, progress unknown (System.reds: net=trace); 0 = not tracing
local function trace(t)
    local m = t.info.map
    local v = tonumber(m.trace)
    if v then return v < 0 and -1 or math.min(1, v) end
    if m.net == "trace" or t.flags.T then return -1 end
    return 0
end
local function isNode(t)
    local m = t.info.map
    -- a person (dev=NPC) is on the net only when it is a netrunner, hangs on a node or traces V
    if m.dev and m.dev:upper() == "NPC" then return t.link ~= nil or t.flags.X or t.flags.T or m.trace ~= nil end
    return m.dev ~= nil or m.net ~= nil or t.link ~= nil or KIND_DEV[t.kind] ~= nil or t.flags.X or t.flags.T
end
local function netName(t)
    local n = t.info.map.net
    if not n or n == "trace" or n == "runner" then return nil end
    return n:upper():sub(1, 12)
end

local function keep(t, marks, E)
    if not isNode(t) then return false end
    if marks == 1 then return t.flags.X or trace(t) ~= 0 or CM.HOSTILE[t.kind] == true or t.kind == "T" end
    return true
end

local function count(n, t)
    if not isNode(t) then return end
    n.m = n.m + 1
    local tr = trace(t)
    if tr ~= 0 then n.m2 = n.m2 + 1; n.near = math.max(n.near or 0, tr) end
    if t.flags.X or t.info.map.net == "runner" or t.info.map.net == "trace" then n.chrome = n.chrome + 1 end
end

local function priority(t)
    return (trace(t) ~= 0 and 200 + math.max(0, trace(t)) * 100 or 0) + (t.flags.X and 60 or 0) + (t.kind == "T" and 20 or 0) - math.min(40, t.dist * 0.4)
end

local function optic(V)
    local n = V.n
    if n.m2 > 0 then return "NET", (n.near or 0) > 0 and ("TRACE " .. math.floor(n.near * 100 + 0.5) .. "%") or "TRACED", "alert" end
    return "NET", "NODES " .. n.m, "accent"
end

F.entry = {
    id = 5, key = "net", name = "NET", long = "NET VIEW", ownMarks = true, accent = "accent", ruler = "meter", links = true,
    steps = { "HANDSHAKE", "SUBNET" .. DOT .. "MAP", "SYNC" }, csteps = { "HANDSHAKE", "SUBNET MAPPING", "NETWORK SYNC" },
    keep = keep, count = count, priority = priority, optic = optic,
    meter = function(V)
        local tr = V.n.near or 0
        local words = V.n.m2 == 0 and "CLEAR" or (tr > 0 and (math.floor(tr * 100 + 0.5) .. "%") or "TRACED")
        return "TRACE", V.n.m2 > 0 and math.max(tr, 0.15 + 0.1 * math.sin(V.t * 6)) or 0, words, V.n.m2 > 0 and "alert" or nil
    end,
    rows = function(V)
        local n = V.n
        return { { "NODES " .. n.m, n.m > 0 and "accent" or "faint" }, { "NETRUNNERS " .. n.chrome, n.chrome > 0 and "warn" or "faint" },
                 { "TRACING " .. n.m2, n.m2 > 0 and "alertText" or "faint" } }
    end,
}

local layer = {}
F.entry.layer = layer

function layer.build(K)
    local L = { slot = {}, byId = {} }
    local th = math.max(2, math.floor(2 * K.s))
    for i = 1, #K.slots do
        local p = "ngonv_xn" .. i
        local s = { node = SH.outline(p .. "o", K.layer, th, K.C.accent, K.design),
                    lbl = I.label(p .. "l", K.layer, K.sz.cap, K.C.accent, 0, 0.5, "left", true),
                    link = SH.line(p .. "k", K.layer, math.max(1, math.floor(2 * K.s)), K.C.accent),
                    toV = SH.line(p .. "v", K.layer, math.max(2, math.floor(3 * K.s)), K.C.alert),
                    tick = {}, grow = 0, id = nil }
        for k = 1, TICKS do s.tick[k] = I.rect(p .. "t" .. k, K.layer, math.max(3, math.floor(4 * K.s)), math.max(3, math.floor(4 * K.s)), K.C.alert, 1, 0.5, 0.5) end
        L.slot[i] = s
    end
    L.grid = math.max(4, math.floor(K.H * 0.006))
    -- Links(): lines drawn from the script half's projected ends (network links, traces into V)
    L.link = {}
    for k = 1, LINKS do L.link[k] = SH.line("ngonv_xnl" .. k, K.layer, math.max(1, math.floor(2 * K.s)), K.C.accent) end
    K.L = L
end

local function hideSlot(s)
    SH.hide(s.node); I.showLabel(s.lbl, false); I.show(s.link, false); I.show(s.toV, false)
    for _, r in ipairs(s.tick) do I.show(r, false) end
end

local function snap(v, g) return math.floor(v / g + 0.5) * g end

-- Links(): network links in the mode's colour, traces into V in blood, pulsing; an end off screen is skipped, except
-- V herself (below the screen as a rule: drawn to the bottom edge under the crosshair)
local function drawLinks(K, V)
    local L, C = K.L, K.C
    local list = (V.E.links or V.E.trace) and V.links or nil
    local k = 0
    for _, l in ipairs(list or {}) do
        local trace = l.kind == "T"
        local ok = (trace and V.E.trace) or (not trace and V.E.links)
        local ax, ay, bx, by = l.ax, l.ay, l.bx, l.by
        if l.b == "V" and (bx < 0 or by < 0 or by > 1) then bx, by = 0.5, 1 end
        if ok and k < LINKS and ax >= 0 and ay >= 0 and ax <= 1 and ay <= 1 and bx >= 0 and by >= 0 then
            k = k + 1
            local ln = L.link[k]
            I.tint(ln, trace and C.alert or C.accent)
            local a = V.alpha * (trace and (0.3 + 0.4 * math.abs(math.sin(V.t * 4))) or 0.6)
            SH.between(ln, snap(ax * K.W, L.grid), snap(ay * K.H, L.grid), bx * K.W, by * K.H, a, math.max(trace and 2 or 1, math.floor((trace and 3 or 2) * K.s)))
        end
    end
    for j = k + 1, LINKS do I.show(L.link[j], false) end
end

function layer.update(K, V, dt)
    local L, C = K.L, K.C
    local byId = {}
    for i, sl in ipairs(K.slots) do if sl.t and sl.a > 0.03 then byId[sl.t.id] = i end end
    local cx, cy = K.W / 2, K.H / 2
    local d = K.H * 0.022 * V.ui.markSize
    for i, sl in ipairs(K.slots) do
        local s, t = L.slot[i], sl.t
        if not t or sl.a < 0.03 then hideSlot(s); s.id = nil else
            if s.id ~= t.id then s.id, s.grow = t.id, 0 end
            s.grow = math.min(1, s.grow + dt / 0.25)
            local a = sl.a * V.alpha
            local x, y = snap(sl.x * K.W, L.grid), snap(sl.y * K.H, L.grid)
            local tr = trace(t)
            local tracing = tr ~= 0
            local col = tracing and C.alert or (t.flags.X and C.warn or C.accent)
            SH.size(s.node, d * (t.kind == "T" and 1 or 0.8)); SH.tint(s.node, col); SH.at(s.node, x, y, a)
            local dw = t.info.map.dev
            local dev = (dw and (DEV_WORD[dw:lower()] or dw:upper():sub(1, 6))) or ((t.flags.X or t.info.map.net) and "NET") or KIND_DEV[t.kind] or "NPC"
            local net = netName(t)
            local off = t.info.map.on == "0"
            if off then col = C.dim end
            I.setLabel(s.lbl, dev .. (net and ("  " .. net) or "") .. (off and "  OFF" or "")
                .. (tracing and ("  " .. (tr > 0 and ("TRACE " .. math.floor(tr * 100 + 0.5) .. "%") or "TRACING")) or ""))
            I.tintLabel(s.lbl, tracing and C.alertText or col); I.placeLabel(s.lbl, x + d * 0.9, y); I.alphaLabel(s.lbl, a); I.showLabel(s.lbl, true)
            -- the link draws itself from the parent node to this one
            local j = t.link and byId[t.link]
            if j and V.E.links then
                local p = K.slots[j]
                local px, py = snap(p.x * K.W, L.grid), snap(p.y * K.H, L.grid)
                SH.between(s.link, px, py, px + (x - px) * s.grow, py + (y - py) * s.grow, a * 0.7, math.max(1, math.floor(2 * K.s)))
            else I.show(s.link, false) end
            -- a trace: ticks round the netrunner filling clockwise, and a line to V that pulses
            local showT = tracing and V.E.trace
            -- known progress: ticks lit to it; unknown (-1): four lit ticks run round the ring
            local lit = showT and tr > 0 and math.floor(tr * TICKS + 0.5) or 0
            local head = math.floor(V.t * 10) % TICKS
            for k, r in ipairs(s.tick) do
                if showT then
                    local ang = (k - 1) / TICKS * 2 * math.pi
                    local on = (tr > 0 and k <= lit) or (tr < 0 and ((k - 1 - head) % TICKS) < 4)
                    I.place(r, x + math.sin(ang) * d * 1.3, y - math.cos(ang) * d * 1.3)
                    I.alpha(r, a * (on and 1 or 0.18)); I.show(r, true)
                else I.show(r, false) end
            end
            -- the line to V: drawn here only when the script half sends no Links() (its T links carry it then)
            if showT and not V.links then SH.between(s.toV, x, y, cx, cy, a * (0.25 + 0.35 * math.abs(math.sin(V.t * 4))), math.max(2, math.floor(3 * K.s)))
            else I.show(s.toV, false) end
        end
    end
    drawLinks(K, V)
end

return F
