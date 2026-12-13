-- NGO - Night Vision, mode 4: CHROME - an EM scan for implant signatures, through walls.
-- Identity: violet (Reaper) / magenta (Night City). Motion: EM halos - rings that pulse out of each body: fast for an
-- implant running now, a steady bright ring for one charged, a slow faint breath for chrome at rest.
-- Draws: no body marks, only signatures: the halo, a core pip, and the implant list beside it ("SAN RUN  KRZ RDY").
-- Data: Targets' info `cw=sandevistan,mantis;run=sandevistan` (System.reds: running = time dilation / cloaked; a
-- charge is not readable from script), or `imp=SAN2,KRZ1,OPT0` (code + 0 at rest / 1 charged / 2 running); without
-- either the S / K / X / O flags stand in.

local I = require("nv_ink")
local SH = require("nv_shape")
local CM = require("nv_common")
local DOT = "  \194\183  "
local F = {}
local STATE_WORD = { [0] = "", [1] = " RDY", [2] = " RUN" }
-- System.reds' implant words (cw=...;run=...) as three-letter codes; an unknown word keeps its first three letters
local CODE = { sandevistan = "SAN", kerenzikov = "KRZ", mantis = "MNT", gorilla = "GOR", launcher = "PRJ", cyberdeck = "NET",
    camo = "OPT", armor = "SUB", heart = "HRT", jump = "JMP", dash = "DSH", shield = "SHD", berserk = "BER", monowire = "MON" }
local RINGS = 3

-- the implants of a target: { {code, state}, ... }, strongest first; cached on the target table (fresh each read)
local function implants(t)
    if t.imp then return t.imp end
    local list, s, cw = {}, t.info.map.imp, t.info.map.cw
    if cw then                                              -- System.reds: words; running ones listed again in run=
        local run = "," .. (t.info.map.run or "") .. ","
        for w in cw:gmatch("[^,]+") do
            w = w:match("^%s*(.-)%s*$"):lower()
            list[#list + 1] = { CODE[w] or w:sub(1, 3):upper(), run:find("," .. w .. ",", 1, true) and 2 or 0 }
        end
    elseif s then
        for code, st in s:gmatch("(%a+)(%d?)") do list[#list + 1] = { code:upper():sub(1, 3), tonumber(st) or 0 } end
    else
        local f = t.flags
        if f.S then list[#list + 1] = { "SAN", 0 } end
        if f.K then list[#list + 1] = { "KRZ", 0 } end
        if f.X then list[#list + 1] = { "NET", 0 } end
        if f.O then list[#list + 1] = { "OPT", 2 } end
    end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    t.imp, t.top = list, list[1] and list[1][2] or -1
    return list
end

local function keep(t, marks, E)
    if t.kind == "V" or #implants(t) == 0 then return false end
    if marks == 1 then return CM.HOSTILE[t.kind] == true end
    return true
end

local function count(n, t)
    if #implants(t) == 0 then return end
    n.m = n.m + 1
    if t.top == 2 then n.m2 = n.m2 + 1 elseif t.top == 1 then n.chrome = n.chrome + 1 end
end

local function priority(t)
    implants(t)
    return t.top * 40 + #t.imp * 6 + (CM.HOSTILE[t.kind] and 20 or 0) + (t.flags.L and 30 or 0) - math.min(40, t.dist * 0.4)
end

local function optic(V)
    local n = V.n
    if n.m2 > 0 then return "EM", "RUNNING " .. n.m2, "warn" end
    if n.chrome > 0 then return "EM", "CHARGED " .. n.chrome, "accent" end
    return "EM", "SIG " .. n.m, "dim"
end

F.entry = {
    id = 4, key = "chrome", name = "CHROME", long = "EM CHROME SCAN", ownMarks = true, accent = "accent",
    ruler = "meter", flash = 0.2,
    steps = { "EM ARRAY", "FIELD" .. DOT .. "SWEEP", "LOCK" }, csteps = { "EM ARRAY", "FIELD CALIBRATION", "SIGNATURE LOCK" },
    keep = keep, count = count, priority = priority, optic = optic,
    meter = function(V)
        local n = V.n
        return "EM FIELD", math.min(1, (n.m2 * 2 + n.chrome + n.m * 0.3) / 8), n.m2 > 0 and ("RUN " .. n.m2) or ("SIG " .. n.m)
    end,
    rows = function(V)
        local n = V.n
        return { { "CHROMED " .. n.m, n.m > 0 and "accent" or "faint" }, { "CHARGED " .. n.chrome, n.chrome > 0 and "accent" or "faint" },
                 { "RUNNING " .. n.m2, n.m2 > 0 and "warn" or "faint" } }
    end,
}

local layer = {}
F.entry.layer = layer

function layer.build(K)
    local L = { slot = {} }
    local th = math.max(2, math.floor(2 * K.s))
    for i = 1, #K.slots do
        local p = "ngonv_xc" .. i
        local s = { ring = {}, core = I.rect(p .. "c", K.layer, math.max(4, math.floor(7 * K.s)), math.max(4, math.floor(7 * K.s)), K.C.accent, 1, 0.5, 0.5),
                    list = I.label(p .. "l", K.layer, K.sz.cap, K.C.accent, 0, 0.5, "left", true) }
        if K.design == 0 then I.rot(s.core, 45); I.rot(s.core, 45) end
        for r = 1, RINGS do s.ring[r] = SH.outline(p .. "r" .. r, K.layer, th, K.C.accent, K.design) end
        L.slot[i] = s
    end
    K.L = L
end

local function hideSlot(s)
    for _, o in ipairs(s.ring) do SH.hide(o) end
    I.show(s.core, false); I.showLabel(s.list, false)
end

function layer.update(K, V, dt)
    local L, C = K.L, K.C
    for i, sl in ipairs(K.slots) do
        local s, t = L.slot[i], sl.t
        if not t or sl.a < 0.03 then hideSlot(s) else
            local a = sl.a * V.alpha * (t.flags.L and 1 or 0.75)          -- through a wall: a little fainter
            local x, y = sl.x * K.W, sl.y * K.H
            local base = K.H * 0.014 * V.ui.markSize * math.max(0.7, math.min(1.6, math.sqrt(15 / math.max(1, t.dist))))
            local col = t.top == 2 and C.warn or C.accent
            -- halo: running = fast rings flowing out, charged = steady bright, at rest = a slow faint breath
            local speed = t.top == 2 and 1.6 or (t.top == 1 and 0 or 0.35)
            for r, o in ipairs(s.ring) do
                local ph = (speed > 0) and ((V.t * speed + r / RINGS) % 1) or (r / (RINGS + 1))
                local ra = (speed > 0) and (1 - ph) or (t.top == 1 and 0.85 or 0.3)
                if V.E.implants or r == 1 then
                    SH.size(o, base * (1.6 + ph * 3.2)); SH.tint(o, col); SH.at(o, x, y, a * ra * (t.top == 0 and 0.5 or 1))
                else SH.hide(o) end
            end
            I.place(s.core, x, y); I.tint(s.core, col); I.alpha(s.core, a); I.show(s.core, true)
            local show = V.E.implants
            I.showLabel(s.list, show)
            if show then
                local words = {}
                for k = 1, math.min(#t.imp, (V.aimed == t) and 4 or 2) do words[k] = t.imp[k][1] .. STATE_WORD[t.imp[k][2]] end
                I.setLabel(s.list, table.concat(words, "  ")); I.tintLabel(s.list, col)
                I.placeLabel(s.list, x + base * 3.6, y); I.alphaLabel(s.list, a)
            end
        end
    end
end

return F
