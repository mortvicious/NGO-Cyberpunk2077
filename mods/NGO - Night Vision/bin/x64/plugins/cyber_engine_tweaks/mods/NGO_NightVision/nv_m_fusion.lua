-- NGO - Night Vision, mode 3: FUSION - the intensified picture with the thermal sensor's edges laid over it.
-- Identity: verdigris (Reaper) / aqua (Night City). Motion: two images registering - every new body's heat edge
-- arrives offset and slides onto the night mark in 0.3 s, then breathes slightly with the body's heat.
-- Draws: the night marks (gain, light guard, ruler "amp") plus a heat edge round each body, from the accent colour
-- (cool) to the heat colour (hot); sees camo by heat like thermal. Data: Targets' heat (no new fields).

local I = require("nv_ink")
local SH = require("nv_shape")
local DOT = "  \194\183  "
local TIMES = "\195\151"
local F = {}

local function optic(V)
    local n, E = V.n, V.E
    local foot = (n.camo > 0 and E.camo) and ("CAMO " .. n.camo) or ("EDGE " .. n.sig)
    return string.format("%.1f", V.st.amp) .. TIMES, foot, (n.camo > 0 and E.camo) and "cold" or "accent"
end

F.entry = {
    id = 3, key = "fusion", name = "FUSION", long = "FUSION OPTICS", gain = true, heat = true, cloak = true,
    ruler = "amp", accent = "accent", flash = 0.6,
    steps = { "INTENSIFIER", "IR" .. DOT .. "OVERLAY", "REGISTER" },
    csteps = { "INTENSIFIER", "THERMAL OVERLAY", "IMAGE REGISTRATION" },
    optic = optic,
    rows = function(V)
        local n = V.n
        return { { "EDGES " .. n.sig, "accent" }, { "CAMO " .. n.camo, n.camo > 0 and "cold" or "faint" } }
    end,
}

local layer = {}
F.entry.layer = layer

function layer.build(K)
    local L = { edge = {}, reg = {} }
    local th = math.max(2, math.floor(2 * K.s))
    for i = 1, #K.slots do
        L.edge[i] = SH.outline("ngonv_fe" .. i, K.layer, th, K.C.accent, K.design)
        L.reg[i] = { id = nil, k = 0 }
    end
    K.L = L
end

local function mix(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end

function layer.update(K, V, dt)
    local L, C = K.L, K.C
    local on = V.E.edges
    for i, sl in ipairs(K.slots) do
        local o, rg, t = L.edge[i], L.reg[i], sl.t
        if not on or not t or sl.a < 0.03 then
            SH.hide(o); rg.id = nil
        else
            if rg.id ~= t.id then rg.id, rg.k = t.id, 0 end          -- a new body: its edge starts off register
            rg.k = math.min(1, rg.k + dt / 0.3)
            local off = (1 - rg.k) * K.H * 0.012
            local d = K.H * math.max(0.02, math.min(0.3, 1.9 / math.max(1, t.dist))) * V.ui.markSize
            d = d * (K.design == 0 and 0.75 or 1) * (1 + 0.04 * math.sin(V.t * (2 + 3 * t.heat)))
            SH.size(o, d)
            -- quantised colour steps: a fresh table only when the step changes (ink tints are cached by table)
            local step = math.floor(t.heat * 8 + 0.5)
            if rg.step ~= step then rg.step, rg.col = step, mix(C.accent, C.heat, step / 8) end
            SH.tint(o, rg.col)
            SH.at(o, sl.x * K.W + off, sl.y * K.H - off, sl.a * V.alpha * (0.55 + 0.45 * rg.k))
        end
    end
end

return F
