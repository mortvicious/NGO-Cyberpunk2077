-- NGO - Night Vision, mode 7: DEEP SCAN - an improved scanner: floating data windows about what is near V.
-- Identity: scanner gold (Reaper) / the game's scanner yellow (Night City). Motion: windows slide out of their
-- target along a leader line and glide to free space; they fold to one line when V fights or moves fast.
-- Don't clutter: at most `deepWindows` windows (Ui, default 3) - the looked-at target, the most dangerous, the
-- nearest, then by priority; everything else gets a small tag. Windows sit beside their target, never on each other,
-- the crosshair or the readout block, and fade with range.
-- Data: `Details(id)` -> `key=value;key=value`, asked by init.lua for the window targets only, twice a second each:
-- `name` becomes the title, known keys are worded and ordered (at most 6 rows), the script half's own keys left out,
-- unknown keys shown after the known ones. Without it the window shows what Targets() says. The script half may
-- choose the windows itself (`win=` in a target's info); otherwise they are picked here.
-- State flags C (V in combat) and Q (V moving fast) fold the windows; S (Sandevistan) counts as fast.

local I = require("nv_ink")
local CM = require("nv_common")
local SH = require("nv_shape")
local DOT = "  \194\183  "
local F = {}
local MAXW = 6
local ROWS = 6
local KIND_WORD = { H = "HOSTILE", N = "NEUTRAL", C = "CIVILIAN", V = "VEHICLE", D = "DRONE", T = "TURRET", K = "CAMERA",
    P = "ACCESS POINT", E = "DEVICE", S = "SOUND" }
-- Details() as the player reads it: known keys first in this order, worded; keys the script half uses for itself left
-- out; any other key after the known ones, as sent
local ORDER = { "faction", "threat", "rank", "level", "health", "weapon", "cyberware", "cw", "run", "hp", "armor", "status",
    "state", "aware", "netrunner", "bounty", "wanted", "owner", "network", "net", "on", "broken", "aps" }
local HIDE = { id = true, kind = true, dist = true, prio = true, line = true, name = true, stance = true, p = true, win = true }
-- (dist is in the window's sub line already)
local LABEL = { cw = "CYBERWARE", run = "RUNNING", hp = "HEALTH", aps = "ACCESS POINTS", on = "POWER", wanted = "WANTED" }
local function worded(k, v)
    if k == "aware" then return (tonumber(v) and (math.floor(tonumber(v) + 0.5) .. "%")) or v end
    if k == "threat" then local x = tonumber(v); if x then return x >= 0.67 and "HIGH" or (x >= 0.34 and "MEDIUM" or "LOW") end end
    if k == "on" then return v == "0" and "OFF" or "ON" end
    if k == "broken" then return v == "1" and "YES" or nil end
    if k == "wanted" then return (tonumber(v) or 0) > 0 and (v .. " STARS") or nil end
    if k == "bounty" then return (tonumber(v) or 0) > 0 and (v .. " ED") or nil end
    if k == "cw" or k == "run" then return (v:gsub(",", ", ")) end
    if k == "netrunner" then return v == "tracing" and "TRACING YOU" or "YES" end
    return v
end
local function present(raw)
    local map, rank, out = {}, {}, {}
    for i, r in ipairs(raw) do map[r.k] = r.v; rank[r.k] = i end
    local function add(k)
        if #out >= ROWS or HIDE[k] or map[k] == nil or map[k] == "" then return end
        local v = worded(k, map[k])
        if v and v ~= "" then out[#out + 1] = { k = LABEL[k] or k:upper(), v = v } end
        map[k] = nil
    end
    for _, k in ipairs(ORDER) do add(k) end
    for _, r in ipairs(raw) do add(r.k) end
    return out
end
local ROLE_ORDER = { look = 1, threat = 2, near = 3, prio = 4 }

local function keep(t, marks, E)
    if marks == 1 then return CM.HOSTILE[t.kind] == true or t.flags.A or t.flags.L or false end
    return true
end

local function count(n, t)
    n.m = n.m + 1
    if CM.HOSTILE[t.kind] then n.m2 = n.m2 + 1 end
end

-- which targets get a window: looked-at, most dangerous, nearest, then by priority
local function pick(v, st, ui)
    local out, used = {}, {}
    local max = math.max(1, math.min(MAXW, ui.deepWindows or 3))
    -- the script half may choose (win=look|threat|near|prio in a target's info): its choice is taken
    local chosen = {}
    for _, t in ipairs(v.marks) do if t.info.map.win then chosen[#chosen + 1] = t end end
    if #chosen > 0 then
        table.sort(chosen, function(a, b) return (ROLE_ORDER[a.info.map.win] or 9) < (ROLE_ORDER[b.info.map.win] or 9) end)
        for i = 1, math.min(max, #chosen) do out[i] = chosen[i] end
        return out
    end
    local function add(t) if t and not used[t.id] and #out < max then used[t.id] = true; out[#out + 1] = t end end
    add(v.aimed)
    local danger, near
    for _, t in ipairs(v.marks) do
        if CM.HOSTILE[t.kind] and (not danger or CM.priority(t) > CM.priority(danger)) then danger = t end
        if not near or t.dist < near.dist then near = t end
    end
    add(danger); add(near)
    for _, t in ipairs(v.marks) do add(t) end
    return out
end

local function optic(V)
    local n = V.n
    return "SCAN", "OBJECTS " .. n.m .. (n.m2 > 0 and (DOT .. "HOSTILE " .. n.m2) or ""), n.m2 > 0 and "warn" or "accent"
end

F.entry = {
    id = 7, key = "deep", name = "DEEP SCAN", long = "DEEP SCAN", ownMarks = true, accent = "accent", details = true,
    steps = { "SCANNER", "DATABASE" .. DOT .. "LINK", "READY" }, csteps = { "SCANNER", "DATABASE LINK", "READY" },
    keep = keep, count = count, optic = optic, pick = pick,
    rows = function(V)
        local n = V.n
        return { { "OBJECTS " .. n.m, n.m > 0 and "accent" or "faint" }, { "HOSTILE " .. n.m2, n.m2 > 0 and "warn" or "faint" } }
    end,
}

local layer = {}
F.entry.layer = layer

local function buildWindow(K, j, plateA)
    local p, s, C, sz = "ngonv_xw" .. j, K.s, K.C, K.sz
    local w = {
        plate = I.rect(p .. "p", K.layer, 10, 10, { 0.03, 0.03, 0.035 }, plateA, 0, 0),
        hair = I.rect(p .. "h", K.layer, 10, math.max(1, math.floor(2 * s)), C.accent, 0.9, 0, 0),
        tick = I.rect(p .. "t", K.layer, math.max(3, math.floor(5 * s)), math.max(6, math.floor(14 * s)), C.accent, 1, 0, 0),
        title = I.label(p .. "n", K.layer, sz.sm, C.accent, 0, 0, "left", true),
        sub = I.label(p .. "s", K.layer, sz.cap, C.dim, 0, 0, "left", false),
        lead = SH.line(p .. "l", K.layer, math.max(1, math.floor(2 * s)), C.accent),
        key = {}, val = {}, id = nil, x = nil, y = nil, cand = nil, open = 0,
    }
    for r = 1, ROWS do
        w.key[r] = I.label(p .. "k" .. r, K.layer, sz.cap, C.label, 0, 0, "left", false)
        w.val[r] = I.label(p .. "v" .. r, K.layer, sz.cap, C.main, 1, 0, "right", true)
    end
    if K.design == 1 then                                    -- Classic: corner brackets, a lighter plate
        w.br = {}
        for k = 1, 4 do w.br[k] = I.rect(p .. "b" .. k, K.layer, 4, 4, C.accent, 0.9, 0, 0) end
    end
    return w
end

function layer.build(K)
    local L = { win = {}, tag = {}, tick = {} }
    for j = 1, MAXW do L.win[j] = buildWindow(K, j, K.design == 0 and 0.62 or 0.4) end
    for i = 1, #K.slots do
        L.tag[i] = I.label("ngonv_xt" .. i, K.layer, K.sz.cap, K.C.dim, 0, 0.5, "left", false)
        L.tick[i] = I.rect("ngonv_xk" .. i, K.layer, math.max(4, math.floor(6 * K.s)), math.max(4, math.floor(6 * K.s)), K.C.accent, 1, 0.5, 0.5)
        if K.design == 0 then I.rot(L.tick[i], 45); I.rot(L.tick[i], 45) end
    end
    L.rowH = math.floor(K.sz.cap * 1.3)
    K.L = L
end

local function hideWindow(w)
    I.show(w.plate, false); I.show(w.hair, false); I.show(w.tick, false); I.show(w.lead, false)
    I.showLabel(w.title, false); I.showLabel(w.sub, false)
    for r = 1, ROWS do I.showLabel(w.key[r], false); I.showLabel(w.val[r], false) end
    if w.br then for _, b in ipairs(w.br) do I.show(b, false) end end
end

-- the rows: Details() as sent, else what Targets() says
local function rowsFor(t, details)
    local title, rows = (t.name ~= "" and t.name) or KIND_WORD[t.kind] or "OBJECT", {}
    local d = details and details[t.id]
    if d and #d > 0 then
        for _, r in ipairs(d) do if r.k == "name" and r.v ~= "" then title = r.v end end
        rows = present(d)
        if #rows > 0 then return title, rows end
    end
    local f = t.flags
    rows[1] = { k = "STATUS", v = f.L and "LINE ON YOU" or (f.A and "AWARE" or "UNAWARE") }
    local tags = CM.tags(t, { heat = true }, 3, CM.ALL_ON)
    if #tags > 0 then rows[#rows + 1] = { k = "SIGNS", v = table.concat(tags, " ") } end
    rows[#rows + 1] = { k = "HEAT", v = math.floor(t.heat * 100 + 0.5) .. "%" }
    return title, rows
end

local function overlaps(x, y, w, h, boxes)
    for _, b in ipairs(boxes) do
        if x < b[1] + b[3] and x + w > b[1] and y < b[2] + b[4] and y + h > b[2] then return true end
    end
    return false
end

-- a free spot beside the target: right-up, left-up, right-down, left-down, right, left (near, then farther); the
-- last choice is kept
-- while it stays free (no hopping)
local function place(K, w, x, y, ww, wh, boxes)
    -- near spots first, then a wider ring (a target at the crosshair has no free spot close by)
    local cands = {}
    for _, g in ipairs({ K.H * 0.03, K.H * 0.09 }) do
        local more = { { x + g, y - wh - g }, { x - g - ww, y - wh - g }, { x + g, y + g }, { x - g - ww, y + g },
                       { x + g * 2, y - wh / 2 }, { x - g * 2 - ww, y - wh / 2 } }
        for _, c in ipairs(more) do cands[#cands + 1] = c end
    end
    local m = K.H * 0.03
    local function ok(c)
        return c[1] > m and c[2] > m and c[1] + ww < K.W - m and c[2] + wh < K.H - m and not overlaps(c[1], c[2], ww, wh, boxes)
    end
    if w.cand and ok(cands[w.cand]) then return cands[w.cand] end
    for k, c in ipairs(cands) do if ok(c) then w.cand = k; return c end end
    w.cand = nil
    return cands[1]
end

local function drawWindow(K, V, w, t, sl, boxes, fold, dt)
    local L, C, s = K.L, K.C, K.s
    local x, y = sl.x * K.W, sl.y * K.H
    local title, rows = rowsFor(t, V.details)
    local nr = fold and 0 or #rows
    -- as wide as its longest line needs (an estimate: Rajdhani's capitals run about 0.62 of the font size), within
    -- 0.16-0.3 of the screen height; values past 22 characters are cut
    local need = #title * K.sz.sm * 0.62
    for r = 1, nr do
        local v = tostring(rows[r].v)
        if #v > 22 then v = v:sub(1, 21) .. "~"; rows[r] = { k = rows[r].k, v = v } end
        need = math.max(need, (#rows[r].k + #v) * K.sz.cap * 0.62 + 24 * s)
    end
    local ww = math.floor(math.max(K.H * 0.16, math.min(K.H * 0.3, need + 22 * s)))
    local wh = math.floor(K.sz.sm * 1.35 + (fold and 0 or K.sz.cap * 1.4) + nr * L.rowH + 10 * s)
    local spot = place(K, w, x, y, ww, wh, boxes)
    boxes[#boxes + 1] = { spot[1] - 8 * s, spot[2] - 8 * s, ww + 16 * s, wh + 16 * s }
    if w.id ~= t.id then w.id, w.x, w.y, w.open = t.id, x, y, 0 end      -- a new window slides out of its target
    local k = math.min(1, dt * 9)
    w.x, w.y = w.x + (spot[1] - w.x) * k, w.y + (spot[2] - w.y) * k
    w.open = math.min(1, w.open + dt / 0.25)
    local a = sl.a * V.alpha * math.max(0.35, math.min(1, 1.25 - t.dist / 40)) * w.open
    local wx, wy = w.x, w.y
    I.resize(w.plate, ww, wh); I.place(w.plate, wx, wy); I.alpha(w.plate, a * (K.design == 0 and 0.62 or 0.4)); I.show(w.plate, true)
    I.resize(w.hair, ww, math.max(1, math.floor(2 * s))); I.place(w.hair, wx, wy); I.alpha(w.hair, a); I.show(w.hair, true)
    local hostile = CM.HOSTILE[t.kind] and (t.flags.L or t.flags.A)
    I.tint(w.tick, hostile and C.alert or C.accent); I.place(w.tick, wx, wy + 6 * s); I.alpha(w.tick, a); I.show(w.tick, K.design == 0)
    local tx = wx + math.floor(12 * s)
    I.setLabel(w.title, fold and (title .. DOT .. CM.metres(t.dist) .. "M") or title)
    I.placeLabel(w.title, tx, wy + 5 * s); I.alphaLabel(w.title, a); I.showLabel(w.title, true)
    I.showLabel(w.sub, not fold)
    if not fold then
        I.setLabel(w.sub, (KIND_WORD[t.kind] or "OBJECT") .. DOT .. CM.metres(t.dist) .. "M")
        I.tintLabel(w.sub, hostile and C.alertText or C.dim)
        I.placeLabel(w.sub, tx, wy + 5 * s + K.sz.sm * 1.2); I.alphaLabel(w.sub, a)
    end
    local ry = wy + 5 * s + K.sz.sm * 1.2 + K.sz.cap * 1.45
    for r = 1, ROWS do
        local row = rows[r]
        local show = row ~= nil and r <= nr
        I.showLabel(w.key[r], show); I.showLabel(w.val[r], show)
        if show then
            I.setLabel(w.key[r], row.k); I.setLabel(w.val[r], tostring(row.v):upper())
            I.placeLabel(w.key[r], tx, ry + (r - 1) * L.rowH); I.placeLabel(w.val[r], wx + ww - 10 * s, ry + (r - 1) * L.rowH)
            I.alphaLabel(w.key[r], a); I.alphaLabel(w.val[r], a)
        end
    end
    if w.br then                                              -- Classic: brackets at two corners
        local arm, th = math.floor(14 * s), math.max(2, math.floor(2 * s))
        local spec = { { wx, wy, arm, th }, { wx, wy, th, arm }, { wx + ww - arm, wy + wh - th, arm, th }, { wx + ww - th, wy + wh - arm, th, arm } }
        for b, sp in ipairs(spec) do I.resize(w.br[b], sp[3], sp[4]); I.place(w.br[b], sp[1], sp[2]); I.alpha(w.br[b], a); I.show(w.br[b], true) end
    end
    -- the leader: from the target to the window's nearer side
    local lx = (wx + ww / 2 < x) and (wx + ww) or wx
    local ly = math.max(wy, math.min(wy + wh, y))
    SH.between(w.lead, x, y, lx, ly, a * 0.75, math.max(1, math.floor(2 * s)))
end

function layer.update(K, V, dt)
    local L, C = K.L, K.C
    local f = V.st.flags
    local fold = f.C or f.Q or f.S or false
    local windows = V.windows or {}
    local isWin = {}
    for _, t in ipairs(windows) do isWin[t.id] = true end
    -- keep out of the crosshair and the readout block
    local boxes = { { K.W / 2 - K.H * 0.07, K.H / 2 - K.H * 0.07, K.H * 0.14, K.H * 0.14 },
                    { K.W / 2 - K.H * 0.26, K.H * 0.80, K.H * 0.52, K.H * 0.2 } }
    -- windows keep their widget while their target keeps its window
    local slotOf, used = {}, {}
    for i, sl in ipairs(K.slots) do if sl.t then slotOf[sl.t.id] = sl end end
    for j, w in ipairs(L.win) do if not (w.id and isWin[w.id] and slotOf[w.id]) then w.id = nil end end
    for _, t in ipairs(windows) do
        local sl = slotOf[t.id]
        if sl and sl.a > 0.03 and V.E.windows then
            local w
            for _, c in ipairs(L.win) do if c.id == t.id then w = c end end
            if not w then for _, c in ipairs(L.win) do if not c.id and not used[c] then w = c; break end end end
            if w then used[w] = true; drawWindow(K, V, w, t, sl, boxes, fold, dt) end
        end
    end
    for _, w in ipairs(L.win) do if not used[w] then hideWindow(w); w.id = nil end end
    -- every target: a small tick; those without a window a tag
    for i, sl in ipairs(K.slots) do
        local t, tag, tk = sl.t, L.tag[i], L.tick[i]
        local on = t and sl.a > 0.03
        I.show(tk, on or false)
        if on then
            local x, y = sl.x * K.W, sl.y * K.H
            local hostile = CM.HOSTILE[t.kind] and (t.flags.L or t.flags.A)
            I.place(tk, x, y); I.tint(tk, hostile and C.alert or C.accent); I.alpha(tk, sl.a * V.alpha)
            local showTag = not isWin[t.id] and V.E.tags
            I.showLabel(tag, showTag)
            if showTag then
                I.setLabel(tag, ((t.name ~= "" and t.name) or KIND_WORD[t.kind] or "OBJECT") .. "  " .. CM.metres(t.dist) .. "M")
                I.placeLabel(tag, x + K.H * 0.01, y); I.alphaLabel(tag, sl.a * V.alpha * 0.8)
            end
        else I.showLabel(tag, false) end
    end
end

return F
