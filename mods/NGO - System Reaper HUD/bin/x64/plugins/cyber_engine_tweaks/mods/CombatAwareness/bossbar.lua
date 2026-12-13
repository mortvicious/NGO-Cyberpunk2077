-- System Reaper's boss health bar (CombatAwareness, 2026-12-03). Drawn by reaper_ng.lua (new generation).
--
-- The player: "add boss healthbar to reaper system - glitching, tiny, stylish, fancy".
-- Top centre, between the compass and the WIRE cards, in place of the game's own boss bar (hidden while this one is up,
-- switch in the menu). Who is on it, and how it is, comes from BossBar.reds (LFBossBar:Bar(), a string, 5 times a
-- second); nothing here holds a game object.
--   caption   a small diamond, the name (as the game's own bar has it - Stay Dead and MaxTac Merc rename bosses there),
--             Oda's loop (BLADES / SMG / ROAMING); the health on the right
--   bar       thin crimson fill with a bone trail that lags behind a hit and drains; the game's own threshold marks;
--             a bright head at the edge of the fill
--   under     what it is (BOSS, MAX-TAC, ELITE for Enemies of NC's promoted officers) and the range; on the right the
--             live tags: MASK, CAMO, SANDEVISTAN, BURST, HEALING, IMMUNE
-- Motion: unfolds from the middle when a boss appears, the name decodes out of noise; every hit glitches it (it
-- jumps sideways, slices of colour tear across it, the name scrambles for a moment, a red ghost of the name splits
-- off) - harder hits, harder glitches; a small glitch now and then at rest; it flickers while the boss is cloaked;
-- under 25 % the fill flickers red and ember; on death FLATLINED, held, then it folds away.

local U = require("inkutil")
local C = U.REAPER
local B = {}
local DOT = "  \194\183  "
local GLYPHS = { "#", "%", "&", "*", "+", "/", "<", ">", "=", "?", "@", "\\", "^", "_", "|", "~", "0", "1", "X", "N" }
local LOOPS = { "BLADES", "SMG", "ROAMING" }
local POLL = 0.2

local st = { built = false }
B.clock = os.clock
B.rand = math.random

-- ---------------------------------------------------------------- the script side (strings only)
local function system()
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFBossBar") end)
    if ok then return sys end
    return nil
end

-- "pct|tier|flags|loop|dist|thr|name" -> table, or nil
function B.parse(s)
    if type(s) ~= "string" or s == "" then return nil end
    local pct, tier, flags, loop, dist, thr, name = s:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if not pct then return nil end
    local f = tonumber(flags) or 0
    local function bit(n) return math.floor(f / n) % 2 == 1 end
    local t = { pct = math.max(0, math.min(100, tonumber(pct) or 0)), tier = tonumber(tier) or 0, loop = tonumber(loop) or 0,
        dist = tonumber(dist) or 0, name = name ~= "" and name or "UNKNOWN", thr = {},
        mask = bit(1), camo = bit(2), sandy = bit(4), burst = bit(8), heal = bit(16), immune = bit(32), dead = bit(64), down = bit(128) }
    for v in thr:gmatch("[^,]+") do
        local n = tonumber(v)
        if n and n > 0 and n < 100 then t.thr[#t.thr + 1] = n end
    end
    return t
end

-- ---------------------------------------------------------------- text helpers (UTF-8 safe: names may not be ASCII)
local function chars(s)
    local out = {}
    for ch in s:gmatch("[\1-\127\194-\244][\128-\191]*") do out[#out + 1] = ch end
    return out
end
local function glyph() return GLYPHS[B.rand(#GLYPHS)] end
-- n characters (not spaces) swapped for noise
local function scramble(cs, n)
    local o = {}
    for i, c in ipairs(cs) do o[i] = c end
    for _ = 1, n do
        local i = B.rand(math.max(1, #o))
        if o[i] and o[i] ~= " " then o[i] = glyph() end
    end
    return table.concat(o)
end
-- revealed from the left, the rest noise
local function decode(cs, r)
    local o, cut = {}, math.floor(#cs * r + 0.5)
    for i, c in ipairs(cs) do o[i] = (i <= cut or c == " ") and c or glyph() end
    return table.concat(o)
end

-- ---------------------------------------------------------------- build (called by reaper_ng's build)
function B.build(K, cfg, m)
    st = { built = false, cfgOn = cfg.reaperBoss ~= false }
    if not st.cfgOn then return end
    local s, sm, bg = m.s, m.small, m.big
    local TC = inkEAnchor.TopCenter
    local cap, sub = math.floor(sm * 0.8), math.floor(sm * 0.66)
    local cw = math.floor(bg * 15)
    local th = math.max(3, math.floor(4 * s))
    local y0 = ((U.bay and U.bay.compassDrop) or 80) + math.floor(56 * s)
    local yBar = y0 + cap + math.floor(9 * s)
    local ySub = yBar + math.floor(th / 2) + math.floor(7 * s)
    local w = { all = {}, labels = {} }
    local function R(name, wd, h, color, a, ax, ay)
        local r = K.rect(name, TC, wd, h, color, a, ax or 0, ay or 0.5)
        w.all[#w.all + 1] = { w = r, base = a }
        return r
    end
    local function L(name, size, color, ax, align)
        local l = K.label(name, TC, size, color, ax, 0, align)
        w.labels[#w.labels + 1] = l
        return l
    end
    local d = math.max(5, math.floor(7 * s))
    w.dia = R("lfb_dia", d, d, C.crimson, 0.95, 0.5, 0.5); K.rot(w.dia, 45)
    w.track = R("lfb_trk", cw, th, C.ash, 0.16)
    w.trail = R("lfb_trl", 1, th, C.bone, 0.55)
    w.fill = R("lfb_fil", 1, th, C.crimson, 0.95)
    w.head = R("lfb_hd", math.max(2, math.floor(2 * s)), th + math.floor(6 * s), C.bone, 0.95, 0.5, 0.5)
    w.capL = R("lfb_cl", math.max(1, math.floor(2 * s)), th + math.floor(8 * s), C.ash, 0.6, 0.5, 0.5)
    w.capR = R("lfb_cr", math.max(1, math.floor(2 * s)), th + math.floor(8 * s), C.ash, 0.6, 0.5, 0.5)
    w.ticks = {}
    for i = 1, 6 do w.ticks[i] = R("lfb_tk" .. i, math.max(1, math.floor(2 * s)), th + math.floor(4 * s), C.soot, 0.9, 0.5, 0.5) end
    -- the glitch: slices of colour across the bar (only while it glitches)
    w.slices = {}
    for i, c in ipairs({ C.crimson, C.bone, C.violet, C.spectre }) do
        w.slices[i] = R("lfb_sl" .. i, 10, math.max(1, math.floor((i % 2 == 0 and 2 or 3) * s)), c, 0.8)
    end
    w.ghost = L("lfb_gh", cap, C.crimson, 0, "left")                  -- the name's red ghost (glitch)
    w.name = L("lfb_nm", cap, C.bone, 0, "left")
    w.pct = L("lfb_pc", math.floor(sm * 0.92), C.crimson, 1, "right")
    w.tier = L("lfb_ti", sub, C.soot, 0, "left")
    w.tags = L("lfb_tg", sub, C.ash, 1, "right")
    for _, l in ipairs({ w.name, w.pct }) do pcall(function() l.t:SetFontStyle("Semi-Bold"); l.sh:SetFontStyle("Semi-Bold") end) end
    st.w, st.K = w, K
    st.cw, st.th, st.s, st.d = cw, th, s, d
    st.y0, st.yBar, st.ySub = y0, yBar, ySub
    st.a, st.goal, st.u = 0, 0, 0           -- opacity, its goal, unfold (0..1)
    st.fill, st.trail, st.hold = 0, 0, 0    -- shown fill, the lagging trail, how long the trail waits
    st.glitch, st.amp, st.idleT = 0, 0, 3 + B.rand() * 4
    st.pollT, st.animT, st.shown = POLL, 0, nil
    st.cur, st.key, st.chars, st.dec = nil, nil, nil, 1
    st.endHold, st.flick = 0, 0
    st.built = true
    B.hideAll()
end

function B.hideAll()
    local w = st.w
    if not w then return end
    for _, e in ipairs(w.all) do U.show(e.w, false) end
    for _, l in ipairs(w.labels) do U.showLabel(l, false) end
    st.vis = false
end

function B.reset() st = { built = false } end

-- the menu (called from init.lua's menu: no new outside names there - CET allows 60 per function)
function B.menu(ns, path, cfg, DEFAULTS, save, reset)
    ns.addSwitch(path, "System Reaper: boss health bar", "A small boss bar top centre, under the compass, in System Reaper's style: the boss's name and loop, a thin red bar with a trail that drains after each hit, the game's threshold marks, and what the boss is doing (mask, camo, Sandevistan, healing). It glitches when hit, flickers while the boss is cloaked, and says FLATLINED at the end. Same bosses as the game's own bar (rank Boss and MaxTac; Enemies of NC makes some gang officers bosses).",
        cfg.reaperBoss, DEFAULTS.reaperBoss, function(v) cfg.reaperBoss = v; save(); reset() end)
    ns.addSwitch(path, "System Reaper: hide the game's boss bar", "While System Reaper's boss bar is up, the game's own long boss bar is hidden. It comes back by itself when System Reaper is off.",
        cfg.reaperBossHide, DEFAULTS.reaperBossHide, function(v) cfg.reaperBossHide = v; save() end)
end

-- ---------------------------------------------------------------- the readings, 5 times a second
local function poll(cfg, ctx)
    local sys = system()
    if sys == nil then st.cur = nil; return end
    local ok, line = pcall(function() return sys:Bar() end)
    pcall(function() sys:HideGameBar(cfg.reaperBossHide ~= false) end)
    local t = ok and B.parse(line) or nil
    local prev = st.cur
    if prev and (prev.dead or prev.down) and st.endHold > 0 then return end   -- FLATLINED is held before anything else
    if t then
        local key = t.name .. "|" .. t.tier
        if key ~= st.key then
            -- a new boss: unfold from the middle, the name decodes
            st.key, st.chars = key, chars(string.upper(t.name))
            st.u, st.dec, st.fill, st.trail, st.hold = 0, 0, t.pct / 100, t.pct / 100, 0
            st.glitch, st.amp = 0.45, 1.6
            if ctx and ctx.log then ctx.log(string.format("boss bar: %s (%s) at %d %%", t.name, ({ [0] = "rank Boss", "own fight", "MaxTac" })[t.tier] or "?", math.floor(t.pct + 0.5))) end
        elseif prev and key == st.key then
            local drop = prev.pct - t.pct
            if drop >= 0.3 then
                st.glitch = math.max(st.glitch, math.min(0.6, 0.16 + drop * 0.035))
                st.amp = math.max(st.amp, math.min(2.2, 0.7 + drop * 0.12))
                st.hold = 0.35
            elseif drop <= -0.3 then
                st.healT = 0.8
            end
        end
        if (t.dead or t.down) and not (prev and (prev.dead or prev.down)) then
            st.endHold, st.glitch, st.amp = 2.4, 0.6, 2.2
            if ctx and ctx.log then ctx.log("boss bar: " .. t.name .. (t.dead and " flatlined" or " down")) end
        end
        st.cur, st.goal = t, 1
    else
        st.goal = 0
    end
end

-- ---------------------------------------------------------------- motion, 30 times a second
local function tagLine(t)
    local tags, col = {}, C.ash
    if t.immune then tags[#tags + 1] = "IMMUNE"; col = C.bone end
    if t.heal then tags[#tags + 1] = "HEALING"; col = C.amber end
    if t.camo then tags[#tags + 1] = "CAMO"; col = C.spectre end
    if t.sandy then tags[#tags + 1] = "SANDEVISTAN"; col = C.violet elseif t.burst then tags[#tags + 1] = "BURST"; col = C.violet end
    if t.mask then tags[#tags + 1] = "MASK" end
    return table.concat(tags, DOT), col
end

local function animate(dt)
    local w, t = st.w, st.cur
    local k = math.min(1, dt * 9)
    st.a = st.a + (st.goal - st.a) * math.min(1, dt * 7)
    if math.abs(st.goal - st.a) < 0.01 then st.a = st.goal end
    if st.endHold > 0 then
        st.endHold = st.endHold - dt
        if st.endHold <= 0 then st.goal = 0 end
    end
    local on = st.a > 0.01 and t ~= nil
    if on ~= st.vis then
        st.vis = on
        for _, e in ipairs(w.all) do U.show(e.w, on) end
        for _, l in ipairs(w.labels) do U.showLabel(l, on) end
        st.shown = nil
    end
    if not on then
        if st.goal == 0 and st.a <= 0.01 then st.cur, st.key = nil, nil end
        return
    end
    -- unfold, decode, glitch clocks
    st.u = math.min(1, st.u + dt * 2.6)
    local u = 1 - (1 - st.u) ^ 3
    st.dec = math.min(1, st.dec + dt * 1.9)
    st.idleT = st.idleT - dt
    if st.idleT <= 0 then
        st.idleT = 3.5 + B.rand() * 5
        if st.glitch <= 0 then st.glitch, st.amp = 0.08 + B.rand() * 0.08, 0.45 end
    end
    local g = st.glitch > 0
    if g then st.glitch = st.glitch - dt else st.amp = 0 end
    if st.healT then st.healT = st.healT - dt; if st.healT <= 0 then st.healT = nil end end
    -- health: the fill follows fast, the trail waits after a hit, then drains
    local goal = (t.dead or t.down) and 0 or t.pct / 100
    st.fill = st.fill + (goal - st.fill) * math.min(1, dt * 14)
    if st.trail < st.fill then st.trail = st.fill
    elseif st.hold > 0 then st.hold = st.hold - dt
    else st.trail = math.max(st.fill, st.trail - math.max(0.12, (st.trail - st.fill) * 2.4) * dt) end
    -- where things are this frame (a glitch jumps sideways)
    local s, cw, th = st.s, st.cw, st.th
    local jx = g and math.floor((B.rand() * 2 - 1) * 6 * s * st.amp) or 0
    local jy = (g and B.rand() < 0.3) and math.floor((B.rand() * 2 - 1) * 2 * s) or 0
    local W = math.max(2, math.floor(cw * u))
    local xL = -math.floor(W / 2) + jx
    local yB = st.yBar + jy
    U.size(w.track, W, th); U.place(w.track, xL, yB)
    local fpx = math.max(1, math.floor(W * st.fill + 0.5))
    local tpx = math.max(1, math.floor(W * st.trail + 0.5))
    U.size(w.fill, fpx, th); U.place(w.fill, xL, yB)
    U.size(w.trail, tpx, th); U.place(w.trail, xL, yB)
    U.place(w.head, xL + fpx, yB)
    U.place(w.capL, xL - math.floor(5 * s), yB); U.place(w.capR, xL + W + math.floor(5 * s), yB)
    for i, tk in ipairs(w.ticks) do
        local v = t.thr[i]
        U.show(tk, v ~= nil and st.u >= 1)
        if v then U.place(tk, xL + math.floor(W * v / 100), yB) end
    end
    local d = st.d
    U.place(w.dia, -math.floor(cw / 2) + math.floor(d / 2) + jx, st.y0 + math.floor(st.d * 1.2))
    local nameX = -math.floor(cw / 2) + d * 2 + jx
    U.placeLabel(w.name, nameX, st.y0)
    U.placeLabel(w.pct, math.floor(cw / 2) + jx, st.y0 - math.floor(2 * s))
    U.placeLabel(w.tier, -math.floor(cw / 2) + jx, st.ySub)
    U.placeLabel(w.tags, math.floor(cw / 2) + jx, st.ySub)
    -- the slices tear across while it glitches
    for i, sl in ipairs(w.slices) do
        local show = g and B.rand() < 0.75
        U.show(sl, show)
        if show then
            local sw = math.floor(cw * (0.1 + B.rand() * 0.35))
            U.size(sl, sw, math.max(1, math.floor((1 + B.rand() * 2) * s)))
            U.place(sl, -math.floor(cw / 2) + math.floor(B.rand() * (cw - sw)) + math.floor((B.rand() * 2 - 1) * 10 * s),
                st.y0 + math.floor(B.rand() * (st.ySub - st.y0 + 10 * s)))
        end
    end
    -- the words
    local nameText
    if t.dead or t.down then
        nameText = (st.endHold > 1.9 or (g and B.rand() < 0.5)) and scramble(chars(t.dead and "FLATLINED" or "DOWN"), 2) or (t.dead and "FLATLINED" or "DOWN")
    elseif st.dec < 1 then
        nameText = decode(st.chars, st.dec)
    elseif g then
        nameText = scramble(st.chars, 1 + math.floor(st.amp * 1.5))
    elseif t.camo and B.rand() < 0.08 then
        nameText = scramble(st.chars, 2)
    else
        nameText = table.concat(st.chars)
    end
    if t.loop > 0 and LOOPS[t.loop] and not (t.dead or t.down) then nameText = nameText .. DOT .. LOOPS[t.loop] end
    U.setLabel(w.name, nameText)
    U.setLabel(w.ghost, g and nameText or "")
    if g then U.placeLabel(w.ghost, nameX + math.floor((B.rand() < 0.5 and -1 or 1) * (2 + 3 * st.amp) * s), st.y0 + math.floor((B.rand() * 2 - 1) * 2 * s)) end
    local pctText = (t.dead or t.down) and "0" or tostring(math.max(1, math.ceil(t.pct - 0.001)))
    U.setLabel(w.pct, pctText)
    local tier = ({ [0] = "ELITE", "BOSS", "MAX-TAC" })[t.tier] or "BOSS"
    U.setLabel(w.tier, tier .. DOT .. string.format("%d M", t.dist))
    local tags, tcol = tagLine(t)
    U.setLabel(w.tags, tags)
    U.tintLabel(w.tags, tcol)
    -- colour: crimson; healing amber; immune bone; under 25 % it flickers red / ember; the name goes red on death
    local crit = t.pct < 25 and not (t.dead or t.down)
    local fcol = C.crimson
    if t.immune then fcol = C.bone elseif st.healT then fcol = C.amber elseif crit and B.rand() < 0.35 then fcol = C.ember end
    if fcol ~= st.fcol then st.fcol = fcol; pcall(function() w.fill:SetTintColor(U.color(fcol)) end) end
    U.tintLabel(w.name, (t.dead or t.down) and C.crimson or C.bone)
    U.tintLabel(w.pct, crit and ((B.rand() < 0.5) and C.ember or C.crimson) or C.crimson)
    -- strength: the fade, a flicker while cloaked, a flash on a glitch
    local a = st.a
    if t.camo then a = a * (0.3 + 0.5 * B.rand()) end
    if crit and B.rand() < 0.06 then a = a * 0.35 end
    for _, e in ipairs(w.all) do e.w:SetOpacity(e.base * a) end
    for _, l in ipairs(w.labels) do l.t:SetOpacity(a); l.sh:SetOpacity(0.75 * a) end
    w.ghost.t:SetOpacity(0.6 * a); w.ghost.sh:SetOpacity(0)
    w.head:SetOpacity((g and 1.0 or (0.6 + 0.35 * math.sin(B.clock() * 6))) * a)
end

-- every frame, from reaper_ng's update
function B.update(K, cfg, dt, ctx)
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

return B
