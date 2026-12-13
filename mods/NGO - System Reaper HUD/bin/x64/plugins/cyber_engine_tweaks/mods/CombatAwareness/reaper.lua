-- SYSTEM // REAPER - dark cyber-assassin bodycam design (CombatAwareness), drawn inside corpcam's root.
--
--   top-left     rotating sigil (dash ring, counter-rotating star, pulsing core, orbit nodes, flare),
--                SYSTEM // REAPER header, then one status block in three labelled groups:
--                  LEDGER  V's kills kept in the save (+ the one hunted faction), this session's harvest, clock
--                  FIELD   tracking count / hostiles / range spread, stealth, hunted factions
--                  SITREP  faction wars, who hunts V, MaxTac / NCPD, panic, bodies (2 lines, rotating)
--   left         comms bay under the status block: the game's call window is parked here (hudfit.lua);
--                LAST MARK below it
--   top-right    REAPER LINK: proximity of the nearest hostile, field count (follows the STREAM LIVE mover)
--   right        THE MARK (locked = closest to the crosshair, else nearest), between the quest tracker and
--                the equipment panel: range in large type, who it is, thin integrity / plating bars, state
--                and bearing, two tactical hints; the rest of the field as a compact list under it
--   margin       a tall spine that lights up while time is slowed (Sandevistan, Kerenzikov, ...), brighter
--                the more it is slowed
-- Look: flat bone-coloured text in three tones with one blood accent, after Preem Bodycam's Netrunner design.
--   bottom       sector / GPS, net line;   whole screen: dark corners, crimson brackets, slow violet sweep
-- Preem Night Vision on: the corner text, brackets and roster step aside for its own readouts.

local U = require("inkutil")
local emblem = require("emblem")
local R = {}

-- Look: the same language as Preem Bodycam's Netrunner design, in another key. Flat text with a soft
-- shadow straight on the picture - no boxes, no frames, no accent bars - in three tones of one colour
-- (BONE bright, ASH dim, SOOT faint) plus a single accent, blood (CRIMSON; EMBER is its brighter form for
-- text). Headings read ">> NAME" and "// NAME" like the Netrunner feed; thin corner brackets; structure
-- comes from spacing and from bright values next to dim keys. AMBER (pale) only marks "alerted".
-- A backing shade behind the text blocks is a setting (off by default).
-- The colours themselves live in inkutil.lua (U.REAPER) and are refilled in place by U.reaperTheme when
-- another palette is chosen ("Night City": the game HUD's own colours), so these names always hold the
-- palette that is set: bone / ash / soot / crimson / ember, violet (ash with a breath of dusk: the
-- intercepted radio line), amber, blood (the lit glow), spectre (bone gone cold: the shroud).
local BONE, ASH, SOOT, CRIMSON, EMBER = U.REAPER.bone, U.REAPER.ash, U.REAPER.soot, U.REAPER.crimson, U.REAPER.ember
local VIOLET, AMBER, SPECTRE = U.REAPER.violet, U.REAPER.amber, U.REAPER.spectre
local MIST = ASH
local BLACK = { 0, 0, 0 }

local RANKS = { [0] = "GRUNT", "SOLDIER", "OFFICER", "ELITE", "BOSS", "MAX-TAC" }
R.NAMES = {
    Hostile = "HOSTILES", Arasaka = "ARASAKA", Militech = "MILITECH", KangTao = "KANG TAO", NCPD = "NCPD",
    Maelstrom = "MAELSTROM", TygerClaws = "TYGER CLAWS", Valentinos = "VALENTINOS", SixthStreet = "6TH STREET",
    TheMox = "MOX", Animals = "ANIMALS", VoodooBoys = "VOODOO BOYS", Scavengers = "SCAVS", Wraiths = "WRAITHS",
    Barghest = "BARGHEST", NetWatch = "NETWATCH", Biotechnica = "BIOTECHNICA", Aldecaldos = "ALDECALDOS",
    TraumaTeam = "TRAUMA TEAM", Unaffiliated = "LOCALS", Civilian = "CIVILIANS",
}
function R.niceName(a)
    if not a or a == "" then return "UNKNOWN" end
    a = a:gsub("Android$", "")
    return R.NAMES[a] or a:upper()
end

-- situation records "kind|a|b|n1|n2" -> display lines (most pressing first)
function R.situationLines(recs)
    local out, order = {}, { onv = 1, maxtac = 2, war = 3, vip = 4, ncpd = 5, panic = 6, bodies = 7 }
    local items = {}
    for _, r in ipairs(recs or {}) do
        local k, a, b, n1, n2 = r:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
        if k then
            local line
            if k == "war" then line = string.format("%s vs %s  ::  %s v %s", R.niceName(a), R.niceName(b), n1, n2)
            elseif k == "onv" then line = string.format("%s HUNTING YOU  ::  %s", R.niceName(a), n1)
            elseif k == "maxtac" then line = string.format("MAX-TAC ON SCENE  ::  %s", n1)
            elseif k == "ncpd" then line = string.format("NCPD UNITS NEARBY  ::  %s", n1)
            elseif k == "panic" then line = string.format("CIVILIANS PANICKING  ::  %s", n1)
            elseif k == "bodies" then line = string.format("BODIES ON THE GROUND  ::  %s", n1)
            elseif k == "vip" then line = string.format("HIGH-VALUE TARGET  ::  %s (%s)", a:upper(), R.niceName(b))
            end
            if line then items[#items + 1] = { o = order[k] or 9, l = line, k = k } end
        end
    end
    table.sort(items, function(x, y) return x.o < y.o end)
    for _, it in ipairs(items) do out[#out + 1] = it end
    return out
end

local function bar(frac, n)
    local k = math.floor(math.max(0, math.min(1, frac)) * n + 0.5)
    return "[" .. string.rep("|", k) .. string.rep(".", n - k) .. "]"
end

local function armorClass(a)
    if not a then return "?", 0 end
    if a >= 90 then return "HEAVY", math.min(1, a / 150) end
    if a >= 35 then return "MEDIUM", a / 150 end
    return "LIGHT", math.max(0.04, a / 150)
end

-- tactical hints for one target (most useful first)
local function hints(t, list)
    local h = {}
    local d = t.dist
    local cls = armorClass(t.armor)
    local function add(s) h[#h + 1] = s end
    if t.rank >= 5 then add("MAX-TAC: DO NOT ENGAGE HEAD-ON. BREAK CONTACT") end
    if t.rank >= 3 or t.boss then add("ELITE PLATING: HEADSHOTS, NEVER TRADE IN THE OPEN") end
    if t.netrunner then add("NETRUNNER: BREAK LINE OF SIGHT OR CUT HIM FIRST") end
    if t.seesCamo then add("SEES THROUGH OPTICAL CAMO: THE SHROUD WILL NOT HIDE YOU") end
    if t.state == 0 and d < 6 then add("UNAWARE AND CLOSE: SILENT TAKEDOWN")
    elseif t.state == 0 and d > 25 then add("UNAWARE: ONE CLEAN SHOT FROM THE DARK") end
    if d >= 35 then
        if t.weapon == 1 then add("BLADE AT RANGE: SNIPE BEFORE HE CLOSES")
        else add(string.format("SNIPER LINE: %dM. BEST TO USE A SNIPER", math.floor(d))) end
    end
    if t.weapon == 1 and d < 10 then add("MELEE THREAT: KEEP DISTANCE OR PARRY") end
    if cls == "LIGHT" and (t.hp < 0.6 or t.rank <= 1) then add("TARGET IS WEAK FOR MELEE: CLOSE IN WITH BLADES") end
    if cls == "HEAVY" then add("HEAVY PLATING: CHARGED / TECH SHOTS, SHORT CIRCUIT") end
    if t.hp < 0.3 then add("BLEEDING OUT: FINISH IT") end
    if t.weapon == 0 then add("UNARMED: EASY PREY") end
    local near = 0
    for _, o in ipairs(list) do
        if o ~= t and (o.x - t.x) ^ 2 + (o.y - t.y) ^ 2 < 36 then near = near + 1 end
    end
    if near >= 2 then add(string.format("CLUSTERED (%d): GRENADE OR CONTAGION", near + 1)) end
    local hostiles = 0
    for _, o in ipairs(list) do if o.state == 2 then hostiles = hostiles + 1 end end
    if hostiles >= 5 then add("OUTNUMBERED: USE HEIGHT, THIN THEM OUT") end
    if #h == 0 then add("NO OPENING YET: OBSERVE") end
    return h
end

-- ---------------------------------------------------------------- the spine (time dilation)
-- A tall spine in the screen margin, drawn from thin strokes like the sigil: 14 vertebrae that widen towards
-- the small of the back, each with two processes sweeping down and out, a cord through them, a cap on top.
-- At rest it is a faint ornament. While time is slowed it lights up red: every vertebra burns blood-red
-- inside a darker red halo, a pulse runs up it from the base, the two implant rails beside it come on, and a small
-- readout under it names the cause and the amount. How bright depends on how much time is slowed, so a
-- Kerenzikov dodge (time at about half speed) only warms it and a Sandevistan (time down to 10-25 %) sets it
-- ablaze; the pulse runs faster too.
-- Cost: one question to the time system 10 times a second; the glow is animated (opacities only, 30 times
-- a second) only while time is actually slowed and for the moment it takes to fade.
R.clock = os.clock or os.time   -- real time: the game's own clock slows down with the effect
local BLOOD = U.REAPER.blood   -- lit blood: the glow itself (CRIMSON is its halo)
local SPINE ={ 0.40, 0.44, 0.48, 0.54, 0.60, 0.66, 0.72, 0.78, 0.84, 0.90, 0.96, 1.00, 0.78, 0.50 }
local UI_DILATION = { "radial", "UI_TutorialPopup", "photomode", "VendorStash" }   -- menus, not V

local function buildSpine(K, cfg, m, nv)
    local st, w = K.st, K.st.w
    w.spine = nil
    st.spI, st.spGoal, st.spOn, st.spLit, st.spName, st.spPoll, st.spAnim, st.spPhase, st.spBeat = 0, 0, false, false, nil, 0, nil, 0, 0
    if (cfg.reaperEmblem or 3) == 0 then return end
    local s = m.s
    local place = cfg.reaperEmblemPlace or 1
    local right = place == 2 or place == 5   -- the drawn spine is tall and thin: it only ever sits in a margin
    local TLc = inkEAnchor.TopLeft
    local pitch, bodyH, W = math.floor(34 * s), math.max(6, math.floor(10 * s)), math.floor(76 * s)
    local hairT = math.max(2, math.floor(3 * s))
    local n = #SPINE
    -- Everything sits in one group whose origin is the middle of the spine, so the whole icon can swell
    -- and settle as one piece (a group without a size scales about its own origin).
    local g = U.canvas("lfr_spine", st.root, right and inkEAnchor.TopRight or TLc)
    pcall(function() g:SetRenderTransformPivot(U.vec2(0, 0)) end)
    local gx, gy = (right and -1 or 1) * math.floor(m.IX * 0.47), math.floor(m.H * 0.5)   -- in the margin outside the text inset
    U.place(g, gx, gy)
    nv(g)
    local y0 = -math.floor(n * pitch / 2)
    local sp = { g = g, gx = gx, gy = gy, v = {}, rails = {}, n = n, gl = {}, s = s, W = W, top = y0, h = n * pitch }
    sp.cord = U.rect("lfr_spc", g, TLc, hairT, n * pitch, ASH, 0.22, 0.5, 0)
    U.place(sp.cord, 0, y0 - math.floor(pitch * 0.3))
    local d = math.max(6, math.floor(10 * s))
    sp.cap = U.rect("lfr_spk", g, TLc, d, d, BONE, 0.5, 0.5, 0.5)
    U.place(sp.cap, 0, y0 - math.floor(pitch * 0.8))
    K.rot(sp.cap, 45)
    local a, ca, sa = 30, math.cos(math.rad(30)), math.sin(math.rad(30))
    for i = 1, n do
        local wi = math.floor(W * SPINE[i])
        local y = y0 + (i - 1) * pitch
        local v = { wing = {}, y = y }
        v.halo = U.rect("lfr_sph" .. i, g, TLc, wi + math.floor(18 * s), bodyH + math.floor(12 * s), CRIMSON, 0, 0.5, 0.5)
        v.base = U.rect("lfr_spb" .. i, g, TLc, wi, bodyH, ASH, 0.42, 0.5, 0.5)
        v.hot = U.rect("lfr_spt" .. i, g, TLc, wi, bodyH, BLOOD, 0, 0.5, 0.5)
        U.place(v.halo, 0, y); U.place(v.base, 0, y); U.place(v.hot, 0, y)
        local len = math.floor(wi * 0.46)
        for k, dir in ipairs({ -1, 1 }) do
            local r = U.rect("lfr_spw" .. i .. k, g, TLc, len, hairT, ASH, 0.34, 0.5, 0.5)
            U.place(r, dir * (wi / 2 + ca * len / 2), y + sa * len / 2 + bodyH * 0.2)
            K.rot(r, dir * a)
            v.wing[k] = r
        end
        sp.v[i] = v
    end
    -- the implant's rails either side of the middle of the back: dark until time slows
    for k, dir in ipairs({ -1, 1 }) do
        for j = 1, 3 do
            local r = U.rect("lfr_spr" .. k .. j, g, TLc, hairT, math.floor(pitch * 2.3), BLOOD, 0, 0.5, 0)
            U.place(r, dir * math.floor(W * 0.78), y0 + pitch * (2 + (j - 1) * 3))
            sp.rails[#sp.rails + 1] = r
        end
    end
    -- glitch slices: thin bars that flash across it while it is lit
    for i = 1, 6 do
        sp.gl[i] = U.rect("lfr_spg" .. i, g, TLc, 10, 2, (i % 2 == 0) and BONE or BLOOD, 0, 0.5, 0.5)
    end
    -- readout under it: how much, and what is doing it
    local yb = y0 + n * pitch
    sp.pct = U.label("lfr_spp", g, TLc, m.small, BLOOD, 0.5, 0, "center")
    U.placeLabel(sp.pct, 0, yb)
    sp.name = U.label("lfr_spn", g, TLc, math.floor(m.small * 0.8), ASH, 0.5, 0, "center")
    U.placeLabel(sp.name, 0, yb + math.floor(m.small * 1.25))
    for _, l in ipairs({ sp.pct, sp.name }) do l.t:SetOpacity(0); l.sh:SetOpacity(0) end
    pcall(function() sp.pct.t:SetFontStyle("Semi-Bold"); sp.pct.sh:SetFontStyle("Semi-Bold") end)
    w.spine = sp
end

-- one heartbeat, ph in [0, 1): a strong beat and a softer second one, both smooth
local function heartbeat(ph)
    local a, b = (ph - 0.10) / 0.055, (ph - 0.30) / 0.07
    return math.exp(-a * a) + 0.55 * math.exp(-b * b)
end

-- Is time slowed (by V, not by a menu), and how much: 0 = not at all ... 1 = stopped. The cause is only
-- looked up when it starts (wasOn = it was already slowed at the last look).
local function readDilation(wasOn)
    local goal, name = 0, nil
    pcall(function()
        local ts = Game.GetTimeSystem()
        if not ts:IsTimeDilationActive() then return end
        for _, r in ipairs(UI_DILATION) do
            if ts:IsTimeDilationActive(r) then return end
        end
        local v = ts:GetActiveTimeDilation()
        if type(v) ~= "number" or v <= 0 or v >= 0.98 then return end
        goal = 1 - v
        if not wasOn then
            name = (ts:IsTimeDilationActive("sandevistan") and "SANDEVISTAN")
                or (ts:IsTimeDilationActive("kereznikov") and "KERENZIKOV")
                or ((ts:IsTimeDilationActive("focusMode") or ts:IsTimeDilationActive("focusedStatePerkDilation")) and "FOCUS")
                or "TIME SLOWED"
        end
    end)
    return goal, name
end

local function spine(K)
    local st, sp = K.st, K.st.w.spine
    if not sp then return end
    local now = R.clock()
    -- 10 times a second: is time slowed, by what, and how much
    if now - (st.spPoll or 0) >= 0.1 or now < (st.spPoll or 0) then
        st.spPoll = now
        local goal, name = readDilation(st.spOn)
        st.spOn, st.spGoal = goal > 0, goal
        if goal > 0 then
            if name and name ~= st.spName then st.spName = name; U.setLabel(sp.name, name) end
            U.setLabel(sp.pct, string.format("-%d%%", math.floor(goal * 100 + 0.5)))
        end
    end

    local I, goal = st.spI or 0, st.spGoal or 0
    if I < 0.004 and goal == 0 then
        if st.spLit then   -- back to the resting look, once
            st.spLit, st.spI = false, 0
            for _, v in ipairs(sp.v) do
                v.hot:SetOpacity(0); v.halo:SetOpacity(0)
                v.wing[1]:SetOpacity(0.34); v.wing[2]:SetOpacity(0.34)
            end
            for _, r in ipairs(sp.rails) do r:SetOpacity(0) end
            sp.cap:SetOpacity(0.5)
            for _, l in ipairs({ sp.pct, sp.name }) do l.t:SetOpacity(0); l.sh:SetOpacity(0) end
            pcall(function() sp.g:SetScale(U.vec2(1, 1)) end)
            -- and every trace of the glitch away
            for _, r in ipairs(sp.gl) do r:SetOpacity(0) end
            for _, v in ipairs(sp.v) do
                if v.dx then v.dx = nil; U.place(v.hot, 0, v.y); U.place(v.halo, 0, v.y) end
            end
            U.place(sp.g, sp.gx, sp.gy)
        end
        return
    end
    local last = st.spAnim or now
    if now - last < 0.033 and now >= last and st.spLit then return end
    local step = math.max(0.016, math.min(0.1, now - last))
    st.spAnim = now
    I = I + (goal - I) * math.min(1, step * 9)        -- eases in and out in about a quarter of a second
    st.spI, st.spLit = I, true
    local glow = I ^ 1.5                              -- half-speed time warms it, a Sandevistan sets it ablaze
    st.spPhase = (st.spPhase or 0) + step * (2.5 + 9 * I)
    for i, v in ipairs(sp.v) do
        local wv = 0.5 + 0.5 * math.sin(st.spPhase - (sp.n - i) * 0.75)   -- a pulse from the base to the neck
        local b = glow * (0.45 + 0.55 * wv * wv)
        v.hot:SetOpacity(b)
        v.halo:SetOpacity(0.55 * glow * glow * (0.5 + 0.5 * wv))
        local wo = 0.34 + 0.6 * b
        v.wing[1]:SetOpacity(wo); v.wing[2]:SetOpacity(wo)
    end
    local ro = glow * (0.6 + 0.4 * math.sin(st.spPhase * 0.6))
    for _, r in ipairs(sp.rails) do r:SetOpacity(ro) end
    sp.cap:SetOpacity(0.5 + 0.5 * glow)
    local lo = math.min(1, I * 4)
    for _, l in ipairs({ sp.pct, sp.name }) do l.t:SetOpacity(lo); l.sh:SetOpacity(0.75 * lo) end
    -- it swells like a heartbeat: the whole icon grows a little while it is lit, and throbs on top of that,
    -- harder and faster the more time is slowed (about 70 beats a minute warm, 150 ablaze)
    st.spBeat = ((st.spBeat or 0) + step * (70 + 80 * I) / 60) % 1
    local k = (1 + 0.10 * glow) * (1 + (0.025 + 0.085 * glow) * heartbeat(st.spBeat) * math.min(1, I * 3))
    sp.g:SetScale(U.vec2(k, k))
    -- glitch, about 12 times a second and stronger the more time is slowed: a few vertebrae tear sideways
    -- for an instant, thin slices flash across the icon, and now and then the whole thing jumps a few pixels
    st.spGl = (st.spGl or 0) + step
    if st.spGl >= 0.08 then
        st.spGl = 0
        local rnd, s = math.random, sp.s
        for _, v in ipairs(sp.v) do
            local dx = (rnd() < 0.05 + 0.2 * glow) and math.floor((rnd() - 0.5) * 2 * (6 + 22 * glow) * s) or nil
            if dx ~= v.dx then
                v.dx = dx
                U.place(v.hot, dx or 0, v.y); U.place(v.halo, dx or 0, v.y)
            end
        end
        for _, r in ipairs(sp.gl) do
            if rnd() < 0.08 + 0.4 * glow then
                U.size(r, math.floor((24 + rnd() * 120) * s), math.max(2, math.floor((2 + rnd() * 5) * s)))
                U.place(r, (rnd() - 0.5) * sp.W * 1.4, sp.top + rnd() * sp.h)
                r:SetOpacity((0.25 + rnd() * 0.5) * math.min(1, glow * 2 + 0.2))
            else
                r:SetOpacity(0)
            end
        end
        local jump = rnd() < 0.3 * glow
        if jump or st.spJump then
            st.spJump = jump
            U.place(sp.g, sp.gx + (jump and math.floor((rnd() - 0.5) * 18 * s) or 0), sp.gy)
        end
    end
end

-- ---------------------------------------------------------------- the emblem (time dilation, from the icon texture)
-- The same reading as the drawn spine, shown with a glyph from System Reaper's icon texture (emblem.lua):
-- the Sandevistan that is installed, a spine coiled into a spiral, or a spine in profile.
-- Where it sits is a setting. By default it is on the bottom line, left of "REAPER-NET :: ...", as tall as
-- the RAM brain in the equipment panel above it, and its readout continues that line to the left:
--     SANDEVISTAN  //  -85%   [glyph]   REAPER-NET  ::  HARVEST IN PROGRESS
-- so the middle of the screen stays clear. It never turns, swells or trails: only colour and glitches.
--   coming up    the glyph fades in bone-coloured, and red rises over it with the amount of slow-down
--   lit          a pulse of red runs up through its bands, a soft red halo breathes behind it
--   glitch       bands tear sideways, the glyph splits into a red and a pale copy for an instant, the
--                readout scrambles
--   readout      what slows time and by how much; under it the Sandevistan's own charge, draining
-- Cost: as the spine. One question to the time system 10 times a second; opacities 30 times a second
-- only while time is slowed and for the moment it takes to fade.
local EMBLEM = {
    [2] = { kind = "imp", key = "impe", size = 0.9 },
    [3] = { kind = "coil", key = "coil", size = 0.72 },
    [4] = { kind = "spine", key = "spine", size = 0.8, tall = 1.3 },   -- thin: a little taller on the bottom line
}
local LOW = 6   -- cfg.reaperEmblemPlace: on the bottom line (the small glyphs, <key>_s in the icon texture)
local LINE_CHARS = 30   -- "REAPER-NET  ::  SILENT RUNNING": the bottom line until its real width is known
local GARBLE = { "#", "/", "%", "0", "1", "_", "<" }

-- which of the baked Sandevistan models V has installed (the Apogee's when it can't be told)
local function implantKey(player)
    local key = "impe"
    pcall(function()
        local es = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
        local id = es:GetItemInEquipSlot(player, gamedataEquipmentArea.SystemReplacementCW, 0)
        if not id or not ItemID.IsValid(id) then return end
        local icon = tostring(TweakDB:GetRecord(id.id):IconPath()):lower()
        key = (icon:find("sandevistanc1", 1, true) and "imp1") or (icon:find("sandevistanc2", 1, true) and "imp2")
            or (icon:find("sandevistanc3", 1, true) and "imp3") or (icon:find("sandevistanc4", 1, true) and "imp4") or "impe"
    end)
    return key
end

local function garble(text, n)
    local chars = {}
    for ch in text:gmatch(".") do chars[#chars + 1] = ch end
    for _ = 1, n do
        local i = math.random(#chars)
        if chars[i] ~= " " then chars[i] = GARBLE[math.random(#GARBLE)] end
    end
    return table.concat(chars)
end

local function emblemRest(em)
    local g = em.g
    emblem.mend(g)
    for i = 1, g.k do
        g.hot[i]:SetOpacity(0)
        g.base[i]:SetOpacity(em.idle and g.baseA or 0)
    end
    g.glow:SetOpacity(0)
    g.splitA:SetOpacity(0); g.splitB:SetOpacity(0)
    emblem.pose(g, 1, nil, nil)
    for _, l in ipairs(em.labels) do l.t:SetOpacity(0); l.sh:SetOpacity(0) end
    em.track:SetOpacity(0); em.fill:SetOpacity(0)
    em.bq, em.lo, em.split, em.scr, em.jx = nil, nil, nil, nil, nil
    if em.low then
        -- how much of the bottom line it takes now: its glyph when that stays at rest, else nothing
        em.span = em.idle and math.floor(em.w + em.pad) or 0
        em.dock.dirty = true
    end
end

-- On the bottom line (everything measured from the bottom-right corner, like that line): the glyph's right
-- edge at "right", its foot on the line; the readout right-aligned left of the glyph, on the same line;
-- the charge bar under the readout. Where "right" is, the dock says (further down).
local function emblemSeat(em, right)
    local m = em.m
    em.seatX = right
    emblem.place(em.g, right - math.floor(em.w / 2), em.cy, em.disp)
    local tx = right - math.floor(em.w) - math.floor(18 * m.s)
    U.placeLabel(em.labels[1], tx, -m.IY)
    U.place(em.track, tx - em.barW, -m.IY + em.barDrop); U.place(em.fill, tx - em.barW, -m.IY + em.barDrop)
end

local function buildEmblem(K, cfg, m, nv)
    local st, w = K.st, K.st.w
    w.emblem = nil
    st.emI, st.emGoal, st.emOn, st.emLit, st.emName, st.emPoll, st.emAnim, st.emPhase, st.emRestT = 0, 0, false, nil, nil, 0, nil, 0, 0
    local def = EMBLEM[cfg.reaperEmblem or 3]
    if not def then return false end
    if not emblem.available() then
        if not R.emblemNoted then R.emblemNoted = true; R.emblemWhy = emblem.why or "the icon texture is not there" end
        return false
    end
    local place = cfg.reaperEmblemPlace or LOW
    local low = place == LOW
    local sfx = low and "_s" or ""
    local gp = emblem.glyphs[def.key .. sfx]
    if not gp then return false end
    local wide = low or place <= 3          -- the readout on one line ("SANDEVISTAN // -85%")
    local size = cfg.reaperEmblemSize or 1
    local TLc, BRc = inkEAnchor.TopLeft, inkEAnchor.BottomRight
    local disp, cx, cy
    if low then
        -- as tall as the RAM brain of the equipment panel (bodyhud.lua: 2.9 of its lines), standing on the line
        local hgt = math.floor(math.floor(m.gap * (cfg.panelScale or 1)) * 2.9 * size * (def.tall or 1))
        disp, cy = hgt / gp.h, -m.IY + math.floor(4 * m.s) - math.floor(hgt / 2)
    else
        disp = size * (m.H / 1440) * def.size
        if not wide then disp = math.min(disp, m.IX * 0.86 / gp.w) end   -- in the margin outside the text inset
        if place == 1 then cx, cy = m.W * 0.5 - m.W * 0.13, m.H * 0.5
        elseif place == 2 then cx, cy = m.W * 0.5 + m.W * 0.13, m.H * 0.5
        elseif place == 3 then cx, cy = m.W * 0.5, m.H * 0.78
        elseif place == 5 then cx, cy = m.W - m.IX * 0.47, m.H * 0.5
        else cx, cy = m.IX * 0.47, m.H * 0.5 end
        cx, cy = math.floor(cx), math.floor(cy)
    end
    -- (on the layer that stays at full strength while the shroud ghosts the rest)
    local g = emblem.build("lfr_em", st.over, def.key .. sfx, { base = BONE, hot = BLOOD, glow = BLOOD, split = { CRIMSON, BONE },
        baseA = 0.36, anchor = low and BRc or nil })
    if not g then return false end
    for _, r in ipairs(emblem.roots(g)) do nv(r) end
    local em = { g = g, def = def, sfx = sfx, disp = disp, cy = cy, w = gp.w * disp, low = low, wide = wide, m = m,
        idle = cfg.reaperEmblemIdle == true, s = m.s, labels = {}, dock = st.dock, pad = math.floor(26 * m.s), span = 0,
        gk = low and 1.8 or 1 }             -- a small glyph tears and splits further for its size, to be seen
    em.barT = math.max(2, math.floor(3 * m.s))
    if low then
        em.labels[1] = U.label("lfr_eml", st.over, BRc, m.small, EMBER, 1, 1, "right")
        em.barW, em.barDrop = math.floor(150 * m.s), math.floor(7 * m.s)
        em.track = nv(U.rect("lfr_emt", st.over, BRc, em.barW, em.barT, SOOT, 0, 0, 0))
        em.fill = nv(U.rect("lfr_emf", st.over, BRc, em.barW, em.barT, BLOOD, 0, 0, 0))
    else
        emblem.place(g, cx, cy, disp)
        -- readout under it: beside the crosshair one line, in a margin two short ones
        local yb = cy + math.floor(gp.h * disp / 2 + 10 * m.s)
        local size1 = wide and math.floor(m.small * 0.9) or m.small
        em.labels[1] = U.label("lfr_eml", st.over, TLc, size1, EMBER, 0.5, 0, "center")
        U.placeLabel(em.labels[1], cx, yb)
        local by = yb + math.floor(size1 * 1.35)
        if not wide then
            em.labels[2] = U.label("lfr_emn", st.over, TLc, math.floor(m.small * 0.8), ASH, 0.5, 0, "center")
            U.placeLabel(em.labels[2], cx, by)
            by = by + math.floor(m.small * 1.1)
        end
        em.barW = wide and math.floor(150 * m.s) or math.floor(m.IX * 0.7)
        em.track = nv(U.rect("lfr_emt", st.over, TLc, em.barW, em.barT, SOOT, 0, 0, 0))
        em.fill = nv(U.rect("lfr_emf", st.over, TLc, em.barW, em.barT, BLOOD, 0, 0, 0))
        U.place(em.track, cx - em.barW / 2, by); U.place(em.fill, cx - em.barW / 2, by)
    end
    pcall(function() em.labels[1].t:SetFontStyle("Semi-Bold"); em.labels[1].sh:SetFontStyle("Semi-Bold") end)
    for _, l in ipairs(em.labels) do nv(l.t); nv(l.sh) end
    emblemRest(em)
    w.emblem, w.spine = em, nil
    return true
end

local function emblemTick(K, ctx)
    local st, em = K.st, K.st.w.emblem
    local g = em.g
    local now = R.clock()
    -- 10 times a second: is time slowed, by what, and how much
    if now - (st.emPoll or 0) >= 0.1 or now < (st.emPoll or 0) then
        local gap = math.max(0, math.min(0.5, now - (st.emPoll or now)))
        st.emPoll = now
        local goal, name = readDilation(st.emOn)
        st.emOn, st.emGoal = goal > 0, goal
        if goal > 0 then
            if name then st.emName = name end
            local nm = st.emName or "TIME SLOWED"
            local pct = string.format("-%d%%", math.floor(goal * 100 + 0.5))
            em.text = em.wide and (nm .. "  //  " .. pct) or pct
            if not em.scr then U.setLabel(em.labels[1], em.text) end
            if em.labels[2] then U.setLabel(em.labels[2], nm) end
            -- the Sandevistan's own charge, when it has one
            local frac
            if nm == "SANDEVISTAN" and ctx.player then
                pcall(function()
                    local sps, id = Game.GetStatPoolsSystem(), ctx.player:GetEntityID()
                    if sps:IsStatPoolAdded(id, gamedataStatPoolType.SandevistanCharge) then
                        frac = sps:GetStatPoolValue(id, gamedataStatPoolType.SandevistanCharge, true) / 100
                    end
                end)
            end
            em.charge = frac
        elseif not st.emLit then
            st.emRestT = (st.emRestT or 0) + gap
            if em.def.kind == "imp" and ctx.player and (st.emRestT >= 5 or not em.keyed) then
                st.emRestT, em.keyed = 0, true
                emblem.swap(g, implantKey(ctx.player) .. em.sfx)     -- the model that is installed now
            end
        end
    end

    local I, goal = st.emI or 0, st.emGoal or 0
    if I < 0.004 and goal == 0 then
        if st.emLit ~= false then st.emLit, st.emI = false, 0; emblemRest(em) end
        return
    end
    if em.low and not st.emLit then
        -- it comes up: from now it takes its glyph and its readout of the bottom line
        local chars = #(st.emName or "SANDEVISTAN") + 10
        em.span = math.floor(em.w + 18 * em.s + math.max(em.barW, chars * em.m.small * 0.5) + em.pad)
        em.dock.dirty = true
    end
    local last = st.emAnim or now
    if now - last < 0.033 and now >= last and st.emLit then return end
    local step = math.max(0.016, math.min(0.1, now - last))
    st.emAnim = now
    I = I + (goal - I) * math.min(1, step * 9)        -- eases in and out in about a quarter of a second
    st.emI, st.emLit = I, true
    local glow = I ^ 1.5                              -- half-speed time warms it, a Sandevistan sets it ablaze
    -- the glyph itself comes up first, in ten steps (so its 16 bands are only touched while it fades)
    local bq = math.floor(math.min(1, I * 5) * 10 + 0.5)
    if bq ~= em.bq then
        em.bq = bq
        local rest = em.idle and g.baseA or 0
        local a = rest + (0.55 - rest) * bq / 10
        for i = 1, g.k do g.base[i]:SetOpacity(a) end
    end
    st.emPhase = (st.emPhase or 0) + step * (2.5 + 9 * I)
    for i = 1, g.k do
        local wv = 0.5 + 0.5 * math.sin(st.emPhase - (g.k - i) * 0.6)   -- a pulse from the bottom up
        g.hot[i]:SetOpacity(glow * (0.5 + 0.5 * wv * wv))
    end
    g.glow:SetOpacity(0.95 * glow * glow * (0.85 + 0.15 * math.sin(st.emPhase * 0.6)))   -- the halo belongs to a Sandevistan
    local lo = math.min(1, I * 4)
    if lo ~= em.lo then
        em.lo = lo
        for _, l in ipairs(em.labels) do l.t:SetOpacity(lo); l.sh:SetOpacity(0.75 * lo) end
    end
    U.tintLabel(em.labels[1], glow > 0.42 and EMBER or ASH)
    if em.charge then
        local px = math.max(1, math.floor(em.barW * math.max(0, math.min(1, em.charge)) + 0.5))
        if px ~= em.barPx then em.barPx = px; U.size(em.fill, px, em.barT) end
        em.track:SetOpacity(0.55 * lo); em.fill:SetOpacity(lo)
    else
        em.track:SetOpacity(0); em.fill:SetOpacity(0)
    end
    -- glitch, about 12 times a second and stronger the more time is slowed (distances are shares of the
    -- glyph's own width, so the small glyph on the bottom line glitches like the large ones)
    st.emGl = (st.emGl or 0) + step
    if st.emGl >= 0.08 then
        st.emGl = 0
        local rnd, reach = math.random, g.w * em.gk
        for i = 1, g.k do
            emblem.tear(g, i, (rnd() < 0.04 + 0.16 * glow) and math.floor((rnd() - 0.5) * 2 * reach * (0.025 + 0.095 * glow)) or 0)
        end
        local split = rnd() < 0.08 + 0.34 * glow
        if split or em.split then
            em.split = split
            g.splitA:SetOpacity(split and 0.55 or 0); g.splitB:SetOpacity(split and 0.4 or 0)
            if split then
                local d = reach * (0.02 + 0.03 * glow)
                U.place(g.splitA, -d, 2); U.place(g.splitB, d, -2)
            end
            em.scr = split and em.text ~= nil and #em.text > 0 or nil
            if em.text then U.setLabel(em.labels[1], em.scr and garble(em.text, 2) or em.text) end
        end
        em.jx = (rnd() < 0.3 * glow) and math.floor((rnd() - 0.5) * (em.low and 8 or 16) * em.s) or nil
    end
    emblem.pose(g, 1, em.jx, nil)   -- it stays its size: no swelling, no turning
end

-- ---------------------------------------------------------------- the shroud (optical camo)
-- What shroud.lua knows, drawn on the bottom line beside the time-slow emblem, at the same size:
--     !! 1 SEES THROUGH :: 31M
--     SHROUD // 07.4S   [hood]   REAPER-NET :: UNSEEN
--     =======
--   on        a hooded glyph in a cold pale tone; its bands waver like bent light and go out from the top
--             as the charge drains; the seconds left and a bar; above it who still sees V (enemies with the
--             game's "sees through optical camo" ability, from the tracked list), or this cloak's kills
--   low       the last 3 seconds: red, tearing
--   after     "TORN" (a clock cut short), "DROPPED" (let go with charge left) or "SPENT"; then it refills
--             dim, bottom up, to "READY"
-- Camos differ (see shroud.lua): one on a clock shows its seconds to a tenth; one that runs on its charge
-- shows the seconds that charge will last while it drains, or HOLDING while it does not.
-- And the HUD cloaks with V: while it is on, everything but the bottom line's dock fades to a ghost of
-- itself (a setting: how far), and the title reads GHOST.
-- Cost: nothing while there is no camo; while cloaked the glyph wavers 12 times a second.
local function shroudSeat(sh, right)
    local m = sh.m
    sh.seatX = right
    local tx = right
    if sh.g then
        emblem.place(sh.g, right - math.floor(sh.w / 2), sh.cy, sh.disp)
        tx = right - math.floor(sh.w) - math.floor(18 * m.s)
    end
    U.placeLabel(sh.label, tx, -m.IY)
    U.placeLabel(sh.upper, tx, -m.IY - sh.rowH)
    U.place(sh.track, tx - sh.barW, -m.IY + sh.barDrop); U.place(sh.fill, tx - sh.barW, -m.IY + sh.barDrop)
end

local function buildShroud(K, cfg, m, nv)
    local st, w = K.st, K.st.w
    w.shroud = nil
    st.ghost, st.ghostT, st.eyesN, st.eyesD = 1, nil, 0, nil
    st.ghostLevel = math.max(0.2, math.min(1, cfg.reaperShroudGhost or 0.5))
    -- (the log says once, and again whenever it changes, whether the shroud is there: R.update writes it)
    local function note(s) if R.shroudNote ~= s then R.shroudNote, R.shroudSay = s, s end end
    if cfg.reaperShroud == false then
        note("switched off (Settings > Mods > NGO - System Reaper HUD > System Reaper: optical camo (Shroud))")
        return
    end
    local BRc = inkEAnchor.BottomRight
    local sh = { m = m, s = m.s, phase = nil, op = {}, ph = 0, shimT = 0, textT = 0 }
    -- the glyph is left out while the icon texture that is loaded does not have it yet (text and bar still work)
    if emblem.has("hood_s") then
        sh.g = emblem.build("lfr_sh", st.over, "hood_s", { base = ASH, hot = SPECTRE, glow = SPECTRE, split = { BLOOD, BONE },
            baseA = 0.3, anchor = BRc })
    end
    if sh.g then
        local gp = emblem.glyphs.hood_s
        local hgt = math.floor(math.floor(m.gap * (cfg.panelScale or 1)) * 2.9)   -- as the RAM brain and the emblem
        sh.disp, sh.w, sh.cy = hgt / gp.h, gp.w * hgt / gp.h, -m.IY + math.floor(4 * m.s) - math.floor(hgt / 2)
        -- out of sight by opacity, not by visibility: the night-vision group above switches visibility itself
        for _, r in ipairs(emblem.roots(sh.g)) do nv(r) end
        for i = 1, sh.g.k do sh.g.base[i]:SetOpacity(0) end
    end
    sh.label = U.label("lfr_shl", st.over, BRc, m.small, SPECTRE, 1, 1, "right")
    sh.upper = U.label("lfr_shu", st.over, BRc, math.floor(m.small * 0.8), EMBER, 1, 1, "right")
    pcall(function() sh.label.t:SetFontStyle("Semi-Bold"); sh.label.sh:SetFontStyle("Semi-Bold") end)
    sh.rowH = math.floor(m.small * 1.3)
    sh.barW, sh.barT, sh.barDrop = math.floor(150 * m.s), math.max(2, math.floor(3 * m.s)), math.floor(7 * m.s)
    sh.track = nv(U.rect("lfr_sht", st.over, BRc, sh.barW, sh.barT, SOOT, 0, 0, 0))
    sh.fill = nv(U.rect("lfr_shf", st.over, BRc, sh.barW, sh.barT, SPECTRE, 0, 0, 0))
    for _, l in ipairs({ sh.label, sh.upper }) do nv(l.t); nv(l.sh); l.t:SetOpacity(0); l.sh:SetOpacity(0) end
    w.shroud = sh
    note(sh.g and "on the bottom line, with its hood" or "on the bottom line, without its hood (the icon archive that is loaded does not have it yet)")
end

-- the glyph's lit bands up to "level" (0..1, from the bottom), each at most "peak" bright
local function shroudBands(sh, level, peak)
    local g = sh.g
    if not g then return end
    for i = 1, g.k do
        local a = math.floor(math.max(0, math.min(1, level * g.k - (g.k - i))) * peak * 20 + 0.5) / 20
        if sh.op[i] ~= a then sh.op[i] = a; g.hot[i]:SetOpacity(a) end
    end
end

local function shroudText(sh, text, color, a)
    U.setLabel(sh.label, text)
    U.tintLabel(sh.label, color)
    if sh.la ~= a then sh.la = a; sh.label.t:SetOpacity(a); sh.label.sh:SetOpacity(0.75 * a) end
end

local function shroudUpper(sh, text, color)
    U.setLabel(sh.upper, text)
    if color then U.tintLabel(sh.upper, color) end
    local a = (text ~= "") and 1 or 0
    if sh.ua ~= a then sh.ua = a; sh.upper.t:SetOpacity(a); sh.upper.sh:SetOpacity(0.75 * a) end
end

local function shroudBar(sh, frac, color)
    if frac == nil then
        if sh.barOn ~= false then sh.barOn = false; sh.track:SetOpacity(0); sh.fill:SetOpacity(0) end
        return
    end
    if sh.barOn ~= true then sh.barOn = true; sh.track:SetOpacity(0.55); sh.fill:SetOpacity(1) end
    if sh.barC ~= color then sh.barC = color; sh.fill:SetTintColor(U.color(color)) end
    local px = math.max(1, math.floor(sh.barW * math.max(0, math.min(1, frac)) + 0.5))
    if px ~= sh.barPx then sh.barPx = px; U.size(sh.fill, px, sh.barT) end
end

local function shroudTick(K, ctx)
    local st, w = K.st, K.st.w
    local sh, v = w.shroud, ctx.shroud
    local now = R.clock()
    local phase = sh and v and v.phase or nil
    -- the HUD cloaks with V (the layer under the dock; about a third of a second each way)
    local goal = (phase == "on") and st.ghostLevel or 1
    if st.ghost ~= goal then
        local last = st.ghostT or (now - 1)
        if now - last >= 0.033 or now < last then
            st.ghostT = now
            if st.ghost < goal then st.ghost = math.min(goal, st.ghost + 0.07) else st.ghost = math.max(goal, st.ghost - 0.07) end
            st.root:SetOpacity(st.ghost)
        end
    end
    if not sh then return end
    local g = sh.g
    if phase ~= sh.phase then
        -- one state ends, another begins
        local was = sh.phase
        sh.phase, sh.t0 = phase, now
        -- (the new generation, reaper_ng.lua, names its own title words)
        U.setLabel(w.title, phase == "on" and (st.titleGhost or ">> SYSTEM // GHOST") or (st.titleNormal or ">> SYSTEM // REAPER"))
        if st.onGhost then st.onGhost(phase == "on") end
        if g then
            emblem.mend(g)
            emblem.pose(g, 1, nil, nil)
            g.splitA:SetOpacity(0); g.splitB:SetOpacity(0)
            if (phase == nil) ~= (was == nil) then
                for i = 1, g.k do g.base[i]:SetOpacity(phase ~= nil and g.baseA or 0) end
            end
            emblem.tint(g, SPECTRE)
            g.glow:SetOpacity(0)
        end
        sh.low = nil
        if phase == nil then
            shroudText(sh, "", SPECTRE, 0); shroudUpper(sh, ""); shroudBar(sh, nil)
            shroudBands(sh, 0, 0)
        elseif phase == "after" then
            shroudText(sh, "SHROUD  //  " .. (v.word or "SPENT"), EMBER, 1)
            shroudUpper(sh, (v.kills or 0) > 0 and string.format("REAPED UNSEEN  %02d", v.kills) or "", BONE)
            shroudBar(sh, nil)
            shroudBands(sh, 0, 0)
        elseif phase == "ready" then
            shroudText(sh, "SHROUD  //  READY", BONE, 1); shroudUpper(sh, ""); shroudBar(sh, 1, SPECTRE)
            shroudBands(sh, 1, 0.95)
        elseif phase == "recharge" then
            shroudUpper(sh, "")
        end
        -- it takes its place on the bottom line while there is something to show
        local span = 0
        if phase ~= nil then span = math.floor((g and (sh.w + 18 * sh.s) or 0) + math.max(sh.barW, 26 * sh.m.small * 0.5)) end
        if span ~= sh.span then sh.span = span; st.dock.dirty = true end
    end
    if phase == nil then return end

    if phase == "on" then
        local low = v.low == true
        if low ~= sh.low then
            sh.low = low
            if g then emblem.tint(g, low and BLOOD or SPECTRE) end
        end
        if now - sh.textT >= 0.1 or now < sh.textT then
            sh.textT = now
            -- a camo on a clock counts its own seconds; one that runs on its charge shows how long that
            -- lasts at the rate it drains, or that it is holding
            local left
            if v.secs and v.timed then left = string.format("%04.1fS", v.secs)
            elseif v.secs then left = string.format("%02dS", math.floor(v.secs + 0.5))
            elseif v.hold then left = "HOLDING"
            else left = string.format("%d%%", math.floor((v.level or 0) * 100 + 0.5)) end
            local blink = low and (math.floor(now * 6) % 2 == 0)
            shroudText(sh, "SHROUD  //  " .. left, low and EMBER or SPECTRE, blink and 0.55 or 1)
            shroudBar(sh, v.level or 0, low and BLOOD or SPECTRE)
            shroudBands(sh, v.level or 0, 0.95)
            if (st.eyesN or 0) > 0 then
                shroudUpper(sh, string.format("!!  %d SEE%s THROUGH  ::  %02dM", st.eyesN, st.eyesN == 1 and "S" or "", math.floor(st.eyesD or 0)), EMBER)
            elseif (v.kills or 0) > 0 then
                shroudUpper(sh, string.format("REAPED UNSEEN  %02d", v.kills), BONE)
            else
                shroudUpper(sh, "")
            end
        end
        if g and (now - sh.shimT >= 0.085 or now < sh.shimT) then
            -- bent light: a slow wave of small sideways shifts down the glyph; torn when it is about to fail
            sh.shimT = now
            sh.ph = sh.ph + 0.9
            local amp = low and 4 or 2
            for i = 1, g.k do
                local dx = math.floor(amp * math.sin(sh.ph + i * 0.8) + 0.5)
                if low and math.random() < 0.18 then dx = dx + math.floor((math.random() - 0.5) * g.w * 0.3) end
                emblem.tear(g, i, dx)
            end
            g.glow:SetOpacity((low and 0.5 or 0.26) + 0.1 * math.sin(sh.ph * 0.5))
        end
    elseif phase == "after" then
        -- what is left of it tears for a moment and settles
        if g and (now - sh.shimT >= 0.085 or now < sh.shimT) then
            sh.shimT = now
            local k = math.max(0, 1 - (now - sh.t0) / 0.5)
            for i = 1, g.k do
                emblem.tear(g, i, (k > 0 and math.random() < 0.3) and math.floor((math.random() - 0.5) * g.w * 0.35 * k) or 0)
            end
        end
    elseif phase == "recharge" then
        if now - sh.textT >= 0.25 or now < sh.textT then
            sh.textT = now
            local c = v.level or 0
            shroudText(sh, string.format("SHROUD  //  RECHARGING %d%%", math.floor(c * 100 + 0.5)), SOOT, 1)
            shroudBar(sh, c, ASH)
            shroudBands(sh, c, 0.4)
        end
    elseif phase == "ready" then
        if g and (now - sh.shimT >= 0.05 or now < sh.shimT) then
            sh.shimT = now
            g.glow:SetOpacity(0.8 * math.max(0, 1 - (now - sh.t0) / 1.2))   -- one pulse, fading
        end
    end
end

-- ---------------------------------------------------------------- the bottom line's dock
-- What stands on the bottom line, right to left: the line's own text, the time-slow emblem (when it is set
-- to sit there), the shroud. Each is seated left of whatever is showing to its right, and they are only
-- moved when something changed: the line's text got longer or shorter, a readout came or went.
local function dockLayout(K)
    local st, w = K.st, K.st.w
    local d = st.dock
    local x = -(d.m.IX + d.lineW + math.floor(26 * d.m.s))
    local em = w.emblem
    if em and em.low then
        if em.seatX ~= x then emblemSeat(em, x) end
        x = x - (em.span or 0)
    end
    local sh = w.shroud
    if sh and sh.seatX ~= x then shroudSeat(sh, x) end
end

local function dockTick(K)
    local st = K.st
    local d = st.dock
    if not d then return end
    local now = R.clock()
    if now - d.pollT >= 0.1 or now < d.pollT then
        d.pollT = now
        -- the line's text changes with the fight and the shroud; its widget knows its new width a moment
        -- after it is given the text, so it is asked three times after a change
        local br = st.w.br
        if br and br.last ~= d.lineText then d.lineText, d.tries = br.last, 3 end
        if d.tries > 0 then
            d.tries = d.tries - 1
            local px
            pcall(function() px = br.t:GetDesiredWidth() end)
            if type(px) ~= "number" or px < 40 then px = #(d.lineText or "") * d.m.small * 0.5 end
            px = math.floor(px + 0.5)
            if math.abs(px - d.lineW) > 2 then d.lineW, d.dirty = px, true end
        end
    end
    if d.dirty then d.dirty = false; dockLayout(K) end
end

-- ---------------------------------------------------------------- build
function R.build(K, cfg, m)
    local st, w = K.st, K.st.w
    local s, sm, bg, gp = m.s, m.small, m.big, m.gap
    local TL, TR, BL, BR = inkEAnchor.TopLeft, inkEAnchor.TopRight, inkEAnchor.BottomLeft, inkEAnchor.BottomRight
    local IX, IY = m.IX, m.IY
    st.nvGroup = {}
    local function nv(x) st.nvGroup[#st.nvGroup + 1] = x; return x end
    local function nvl(l) nv(l.t); nv(l.sh); return l end
    -- the palette that is set (bone and crimson, or the game HUD's own colours), before anything is drawn
    local src = U.reaperTheme(cfg)
    if src ~= R.themeSrc then R.themeSrc, R.themeNote = src, src end
    -- the bottom line's dock: what stands on it besides its text (width guessed until the text is measured)
    st.dock = { m = m, lineW = math.floor(LINE_CHARS * sm * 0.5), lineText = nil, tries = 0, pollT = 0, dirty = true }

    -- backing shade behind the text blocks: none by default (flat, like the Netrunner feed)
    local PLATE = math.max(0, math.min(0.6, cfg.reaperShade or 0))
    st.plate = PLATE

    -- corners: two very soft layers of black, so the corner text sits in a little shadow
    for i, c in ipairs({ { TL, 0, 0 }, { TR, 1, 0 }, { BL, 0, 1 }, { BR, 1, 1 } }) do
        for k, f in ipairs({ { 1.0, 0.07 }, { 0.6, 0.06 } }) do
            local r = K.rect("lfr_dk" .. i .. k, c[1], math.floor(m.W * 0.17 * f[1]), math.floor(m.H * 0.15 * f[1]), BLACK, f[2], c[2], c[3])
            U.place(r, 0, 0)
        end
    end

    -- sigil, the one esoteric thing on screen: fine strokes in the text's own tones, turning slowly; only
    -- the core is blood
    local Rr = math.floor(bg * 1.25)
    local hair = math.max(2, math.floor(3 * s))
    st.scx, st.scy, st.sR = IX + Rr, IY + Rr, Rr
    w.scythe = K.rect("lfr_scy", TL, math.floor(Rr * 2.8), math.max(2, math.floor(2 * s)), BONE, 0.15, 0.5, 0.5)
    U.place(w.scythe, st.scx, st.scy); K.rot(w.scythe, -35)
    w.ring = {}
    for i = 1, 18 do w.ring[i] = K.rect("lfr_rg" .. i, TL, hair, math.floor(14 * s), ASH, 0.4, 0.5, 0.5) end
    -- outer ring: 6 arc segments turning the other way, with gaps
    w.arc = {}
    for i = 1, 6 do w.arc[i] = K.rect("lfr_ar" .. i, TL, math.floor(Rr * 0.62), hair, ASH, 0.5, 0.5, 0.5) end
    -- 4 spikes out of the ring that breathe
    w.spike = {}
    for i = 1, 4 do w.spike[i] = K.rect("lfr_sk" .. i, TL, hair, math.floor(Rr * 0.42), BONE, 0.45, 0.5, 1) end
    w.star = {}
    for i = 1, 3 do w.star[i] = K.rect("lfr_st" .. i, TL, math.floor(Rr * 1.6), hair, ASH, 0.3, 0.5, 0.5) end
    for _, r in ipairs(w.star) do U.place(r, st.scx, st.scy) end
    w.core = K.rect("lfr_co", TL, math.floor(Rr * 0.36), math.floor(Rr * 0.36), CRIMSON, 0.85, 0.5, 0.5)
    w.coreIn = K.rect("lfr_ci", TL, math.floor(Rr * 0.13), math.floor(Rr * 0.13), BONE, 0.9, 0.5, 0.5)
    U.place(w.core, st.scx, st.scy); U.place(w.coreIn, st.scx, st.scy); K.rot(w.core, 45); K.rot(w.coreIn, 45)
    w.orbA = K.rect("lfr_oa", TL, math.max(5, math.floor(8 * s)), math.max(5, math.floor(8 * s)), BONE, 0.8, 0.5, 0.5)
    w.orbB = K.rect("lfr_ob", TL, math.max(4, math.floor(6 * s)), math.max(4, math.floor(6 * s)), ASH, 0.8, 0.5, 0.5)
    K.rot(w.orbA, 45); K.rot(w.orbB, 45)

    -- header, as the Netrunner feed writes it: a bright ">>" title and one dim line under it
    -- (the sigil's arcs, spikes and orbiting nodes reach about 1.7 radii from its centre: the title starts
    -- to the right of that, and the status block below it, so nothing turns through the text)
    local reach = math.floor(Rr * 1.7)
    local x1 = st.scx + reach + math.floor(26 * s)
    w.hplate = K.rect("lfr_hp", TL, math.floor(bg * 13), math.floor(bg * 2.3), BLACK, PLATE, 0, 0)
    U.place(w.hplate, x1 - math.floor(12 * s), IY - math.floor(8 * s))
    w.title = K.label("lfr_title", TL, bg, BONE, 0, 0, "left")
    U.placeLabel(w.title, x1, IY); U.setLabel(w.title, ">> SYSTEM // REAPER")
    w.sub = K.label("lfr_sub", TL, sm, ASH, 0, 0, "left")
    U.placeLabel(w.sub, x1, IY + gp); U.setLabel(w.sub, "MANTIS-CLASS OPERATIVE    SILENT PROTOCOL")

    -- status block under the sigil: three groups - LEDGER (V's kills), FIELD (who is tracked, how exposed V
    -- is) and SITREP (what is going on around). Each opens with a small dim "// NAME" and a little air;
    -- keys are dim, values bright, numbers line up. No box around it.
    local y0 = st.scy + reach + math.floor(24 * s)
    local px0, pw = IX - math.floor(12 * s), math.floor(bg * 18.5)
    local hsz, hh, ggap = math.floor(sm * 0.8), math.floor(gp * 0.86), math.floor(8 * s)
    local kw = math.floor(sm * 6.6)                 -- width of the key column
    local x2 = IX + math.floor(bg * 8.4)            -- second pair on the LEDGER rows
    local xr = px0 + pw - math.floor(14 * s)        -- right edge, for right-aligned values
    local splate = nv(K.rect("lfr_lp", TL, pw, 10, BLACK, PLATE, 0, 0))
    U.place(splate, px0, y0 - math.floor(6 * s))
    w.l, w.k = {}, {}
    local y = y0
    local function heading(id, text)
        if y > y0 then y = y + ggap + math.floor(4 * s) end
        local l = nvl(K.label("lfr_gh" .. id, TL, hsz, SOOT, 0, 0, "left"))
        U.placeLabel(l, IX, y)
        U.setLabel(l, "// " .. text)
        pcall(function() l.t:SetFontStyle("Semi-Bold"); l.sh:SetFontStyle("Semi-Bold") end)
        y = y + hh
    end
    -- one key / value pair on the current row; "right" = x of the right edge for a right-aligned value
    local function pair(id, key, x, right)
        if key then
            w.k[id] = nvl(K.label("lfr_k" .. id, TL, sm, ASH, 0, 0, "left"))
            U.placeLabel(w.k[id], x, y)
            U.setLabel(w.k[id], key)
        end
        if right then
            w.l[id] = nvl(K.label("lfr_l" .. id, TL, sm, BONE, 1, 0, "right"))
            U.placeLabel(w.l[id], right, y)
        else
            w.l[id] = nvl(K.label("lfr_l" .. id, TL, sm, BONE, 0, 0, "left"))
            U.placeLabel(w.l[id], key and (x + kw) or x, y)
        end
    end
    heading("a", "LEDGER")
    pair("slain", "SLAUGHTERED", IX); pair("mark", "", x2, xr); y = y + gp
    pair("harvest", "HARVEST", IX); pair("session", "SESSION", x2, xr); y = y + gp
    heading("b", "FIELD")
    pair("track", "TRACKING", IX); y = y + gp
    pair("stealth", "STEALTH", IX); y = y + gp
    pair("factions", "HUNTING", IX); y = y + gp
    heading("c", "SITREP")
    pair("sit1", nil, IX); y = y + gp
    pair("sit2", nil, IX); y = y + gp
    local plateBottom = y + math.floor(6 * s)
    U.size(splate, pw, plateBottom - (y0 - math.floor(6 * s)))

    -- top-right: reaper link
    w.trTitle = K.label("lfr_trt", TR, bg, BONE, 1, 0, "right"); U.setLabel(w.trTitle, "REAPER LINK")
    w.trDot = K.rect("lfr_trd", TR, math.floor(20 * s), math.floor(20 * s), CRIMSON, 1, 0.5, 0.5)
    w.trProx = K.label("lfr_trp", TR, sm, ASH, 1, 0, "right")
    w.trField = K.label("lfr_trf", TR, sm, ASH, 1, 0, "right")
    st.trLayout = function(dx)
        local x = -IX + dx
        U.place(w.trDot, x - math.floor(10 * s), IY + math.floor(24 * s))
        U.placeLabel(w.trTitle, x - math.floor(40 * s), IY)
        U.placeLabel(w.trProx, x, IY + math.floor(gp * 1.35))
        U.placeLabel(w.trField, x, IY + math.floor(gp * 2.35))
    end

    -- right side: THE MARK. One flat text block that sits in the gap between the quest tracker (under the
    -- minimap) and the equipment panel, instead of pressing up against the minimap:
    --   heading      >> THE MARK 01 / 09 :: LOCKED (bright while locked, dim while it is only the nearest)
    --   left         the range, large
    --   right        who it is (faction // rank), then level // arms
    --   two bars     integrity and plating: thin, continuous, no segments
    --   state line   HOSTILE / ALERTED / UNAWARE, the bearing, the plating class
    --   two hints    what to do about it
    --   below        the rest of the field, nearest first, as a compact list
    -- How far down it sits is a setting (cfg.reaperCardY, share of the screen height).
    local cw = math.floor(bg * 16)
    local cy = math.floor(m.H * math.max(0.15, math.min(0.75, cfg.reaperCardY or 0.39)))
    local rsz, rgp = math.floor(sm * 0.82), math.floor(gp * 0.78)
    local barStep = math.floor(hsz * 1.3)
    local pR = -IX + math.floor(14 * s)             -- the plate's right edge (from the screen's right edge)
    local xR = -IX - math.floor(16 * s)             -- text: right edge
    local xL = pR - cw + math.floor(22 * s)         -- text: left edge
    local ch = hh + 2 * gp + math.floor(6 * s) + 2 * barStep + math.floor(4 * s) + gp + 2 * rgp + math.floor(18 * s)
    st.cardY, st.cardW = cy, cw
    w.card = { l = {} }
    local cl = w.card.l
    w.card.plate = K.rect("lfr_cp", TR, cw, ch, BLACK, PLATE, 1, 0)
    U.place(w.card.plate, pR, cy - math.floor(10 * s))
    local yy = cy
    -- heading
    cl.head = K.label("lfr_chead", TR, hsz, ASH, 1, 0, "right")
    U.placeLabel(cl.head, xR, yy)
    yy = yy + hh
    -- the range, large (left); who and what (right)
    cl.dist = K.label("lfr_cdist", TR, math.floor(bg * 1.55), BONE, 0, 0, "left")
    U.placeLabel(cl.dist, xL, yy - math.floor(4 * s))
    cl.who = K.label("lfr_cwho", TR, math.floor(sm * 1.1), BONE, 1, 0, "right")
    U.placeLabel(cl.who, xR, yy)
    cl.meta = K.label("lfr_cmeta", TR, sm, ASH, 1, 0, "right")
    U.placeLabel(cl.meta, xR, yy + gp)
    yy = yy + 2 * gp + math.floor(6 * s)
    -- integrity / plating: a caption, a faint track and a fill that is resized
    local capW = math.floor(hsz * 5.8)
    local barW = (xR - xL) - capW
    local function barRow(id, caption, th, color)
        local cap = K.label("lfr_cb" .. id, TR, hsz, SOOT, 0, 0, "left")
        U.placeLabel(cap, xL, yy)
        U.setLabel(cap, caption)
        cl["cap" .. id] = cap
        local by = yy + math.floor(hsz * 0.62)
        local track = K.rect("lfr_bt" .. id, TR, barW, th, ASH, 0.2, 0, 0.5)
        local fill = K.rect("lfr_bf" .. id, TR, barW, th, color, 0.9, 0, 0.5)
        U.place(track, xL + capW, by)
        U.place(fill, xL + capW, by)
        yy = yy + barStep
        return { track = track, fill = fill, w = barW, th = th }
    end
    w.card.hp = barRow("i", "INTEGRITY", math.max(4, math.floor(5 * s)), BONE)
    w.card.ar = barRow("p", "PLATING", math.max(3, math.floor(4 * s)), ASH)
    yy = yy + math.floor(4 * s)
    -- state and bearing
    cl.where = K.label("lfr_cwhere", TR, sm, ASH, 1, 0, "right")
    U.placeLabel(cl.where, xR, yy)
    yy = yy + gp
    -- hints
    for i = 1, 2 do
        cl["h" .. i] = K.label("lfr_ch" .. i, TR, rsz, ASH, 1, 0, "right")
        U.placeLabel(cl["h" .. i], xR, yy)
        yy = yy + rgp
    end

    -- the rest of the field under it: compact rows, nearest first, distances in a column on the right edge;
    -- the last row turns into "+N MORE" when the field is bigger than the list
    local ry = cy - math.floor(10 * s) + ch + math.floor(14 * s)
    w.roster = {}
    for i = 1, 5 do
        local l = nvl(K.label("lfr_r" .. i, TR, rsz, ASH, 1, 0, "right"))
        U.placeLabel(l, xR, ry + (i - 1) * rgp)
        w.roster[i] = l
    end
    st.rosterBottom = ry + #w.roster * rgp

    -- last mark (left side): the last NPC V aimed at, scanner-style; gone 15 s after V looked away
    -- (never higher than the status block, whatever the screen height)
    local ly, lw = math.max(math.floor(m.H * 0.43), plateBottom + math.floor(26 * s)), math.floor(bg * 16)
    local lrows = { "head", "name", "who", "vit", "res", "arms" }
    local lh = gp * #lrows + math.floor(20 * s)
    w.last = { l = {} }
    w.last.plate = K.rect("lfr_lmp", TL, lw, lh, BLACK, PLATE, 0, 0)
    U.place(w.last.plate, IX - math.floor(12 * s), ly - math.floor(10 * s))
    w.last.accent = K.rect("lfr_lma", TL, hair, lh, ASH, 0, 0, 0)
    U.place(w.last.accent, IX - math.floor(12 * s), ly - math.floor(10 * s))
    w.last.scan = K.rect("lfr_lms", TL, math.floor(lw * 0.6), math.max(1, math.floor(2 * s)), BONE, 0.1, 0, 0.5)
    for i, k in ipairs(lrows) do
        local col = (k == "name") and BONE or ((k == "head") and SOOT or ASH)
        local size = (k == "name") and math.floor(sm * 1.2) or sm
        w.last.l[k] = K.label("lfr_lm" .. k, TL, size, col, 0, 0, "left")
        U.placeLabel(w.last.l[k], IX + math.floor(10 * s), ly + (i - 1) * gp)
    end
    st.lmY, st.lmH, st.lmX = ly - math.floor(10 * s), lh, IX - math.floor(12 * s)

    -- comms bay (left, under the status block): hudfit.lua moves the game's call window / incoming-call
    -- popup here while this design is up. We frame it; LAST MARK slides below it meanwhile, so every piece
    -- of it is remembered with its normal place.
    st.lmY0, st.lmDy, st.lmItems = st.lmY, 0, {}
    local function keep(x, yy, wd, l) st.lmItems[#st.lmItems + 1] = { w = wd, l = l, x = x, y = yy } end
    keep(st.lmX, st.lmY, w.last.plate)
    keep(st.lmX, st.lmY, w.last.accent)
    for i, k in ipairs(lrows) do keep(IX + math.floor(10 * s), ly + (i - 1) * gp, nil, w.last.l[k]) end
    for _, r in ipairs(w.last.ticks or {}) do
        local ok, tr = pcall(function() return r:GetTranslation() end)
        if ok and tr then keep(tr.X, tr.Y, r) end
    end
    local cmTop = plateBottom + math.floor(12 * s)
    st.cmX, st.cmY, st.cmMinW = st.lmX, cmTop, lw
    st.cmHead, st.cmFoot, st.cmGap = gp + math.floor(10 * s), math.floor(14 * s), math.floor(12 * s)
    st.cmSide, st.cmAccW, st.cmRuleH = math.floor(40 * s), hair, math.max(1, math.floor(2 * s))
    w.comms = {}
    w.comms.plate = K.rect("lfr_cmp", TL, lw, 10, BLACK, PLATE, 0, 0)
    w.comms.accent = K.rect("lfr_cma", TL, st.cmAccW, 10, ASH, 0, 0, 0)
    w.comms.rule = K.rect("lfr_cmr", TL, lw, st.cmRuleH, ASH, 0, 0, 0)
    for _, r in ipairs({ w.comms.plate, w.comms.accent, w.comms.rule }) do
        U.place(r, st.cmX, st.cmY)
        U.show(r, false)
    end
    w.comms.head = K.label("lfr_cmh", TL, hsz, SOOT, 0, 0, "left")
    U.placeLabel(w.comms.head, IX + math.floor(10 * s), cmTop + math.floor(6 * s))
    U.showLabel(w.comms.head, false)
    pcall(function() w.comms.head.t:SetFontStyle("Semi-Bold"); w.comms.head.sh:SetFontStyle("Semi-Bold") end)
    -- This design's layout, for hudfit.lua (HUD units, the same space the game's own HUD is laid out in):
    -- where things in the comms bay start, and the edges other HUD parts are parked against.
    U.bay = {
        x = IX + math.floor(12 * s), y = cmTop + st.cmHead,     -- comms bay: top-left of what sits in it
        left = st.lmX,                                          -- left edge of the left column
        blockRight = px0 + pw, top = IY,                        -- status block: right edge; the title's line
        lmBottom = st.lmY + lh,                                 -- LAST MARK: bottom (normal place)
        cardTop = cy - math.floor(10 * s),                      -- THE MARK: top of its plate
        rosterBottom = st.rosterBottom,                         -- enemy list: bottom
        panelW = math.floor(bg * 22),                           -- equipment panel: about this wide
        compassDrop = math.max(0, math.floor(cfg.compassY or 150) + (IY - 170) - 70),   -- top-centre cards: this far down clears the compass
        IX = IX, IY = IY, gap = gp,
    }
    st.cmKey, st.cmOn = nil, false

    -- INTAKE (left, under LAST MARK): what V just gained - items, eddies, experience - in our own hand.
    -- The lines come from intake.lua; the game's own pop-ups for them are hidden meanwhile (hudfit.lua).
    local iy = st.lmY + lh + math.floor(14 * s)
    w.intakeHead = nvl(K.label("lfr_inh", TL, hsz, SOOT, 0, 0, "left"))
    U.placeLabel(w.intakeHead, IX + math.floor(10 * s), iy)
    pcall(function() w.intakeHead.t:SetFontStyle("Semi-Bold"); w.intakeHead.sh:SetFontStyle("Semi-Bold") end)
    w.intake = {}
    for i = 1, 6 do
        w.intake[i] = nvl(K.label("lfr_in" .. i, TL, rsz, BONE, 0, 0, "left"))
        U.placeLabel(w.intake[i], IX + math.floor(10 * s), iy + hh + (i - 1) * rgp)
    end
    U.bay.intakeBottom = iy + hh + #w.intake * rgp

    -- WIRE (top centre, under the compass): another mod's big card in our own hand. The words come from
    -- wire.lua; that mod's own card is hidden meanwhile (hudfit.lua). Header, who, two lines, small print.
    local TC = inkEAnchor.TopCenter
    local wy = U.bay.compassDrop + 120
    local nameH = math.floor(bg * 1.18)
    w.wire = { y = wy, lineH = hh, yText = wy + hh + nameH, h = hh + nameH + 3 * hh + math.floor(8 * s) }
    w.wire.head = nvl(K.label("lfr_wih", TC, hsz, ASH, 0.5, 0, "center"))
    w.wire.name = nvl(K.label("lfr_win", TC, bg, BONE, 0.5, 0, "center"))
    w.wire.l1 = nvl(K.label("lfr_wi1", TC, sm, ASH, 0.5, 0, "center"))
    w.wire.l2 = nvl(K.label("lfr_wi2", TC, sm, ASH, 0.5, 0, "center"))
    w.wire.meta = nvl(K.label("lfr_wim", TC, hsz, SOOT, 0.5, 0, "center"))
    U.placeLabel(w.wire.head, 0, wy)
    U.placeLabel(w.wire.name, 0, wy + hh)
    U.placeLabel(w.wire.l1, 0, w.wire.yText)
    U.placeLabel(w.wire.l2, 0, w.wire.yText + hh)
    U.placeLabel(w.wire.meta, 0, w.wire.yText + 2 * hh)
    pcall(function() w.wire.head.t:SetFontStyle("Semi-Bold"); w.wire.head.sh:SetFontStyle("Semi-Bold") end)
    w.wire.all = { w.wire.head, w.wire.name, w.wire.l1, w.wire.l2, w.wire.meta }

    -- bottom
    w.bl = {}
    for i, k in ipairs({ "sector", "gps" }) do
        w.bl[k] = nvl(K.label("lfr_b" .. k, BL, sm, k == "sector" and BONE or ASH, 0, 1, "left"))
        U.placeLabel(w.bl[k], IX, -IY - (i - 1) * gp)
    end
    -- [crosstalk radio: begin]  added by Crosstalk's tools/patch_reaper.py
    -- two more rows above the GPS line: the intercepted net, and what is on the air
    for i, k in ipairs({ "radio", "traffic" }) do
        w.bl[k] = nvl(K.label("lfr_b" .. k, BL, sm, k == "radio" and VIOLET or BONE, 0, 1, "left"))
        U.placeLabel(w.bl[k], IX, -IY - (i + 1) * gp)
    end
    -- [crosstalk radio: end]
    w.br = nvl(K.label("lfr_br", BR, sm, ASH, 1, 1, "right"))
    -- (the line above is one of the two that Crosstalk's patch_reaper.py finds its place by: it stays as it is.)
    -- The bottom line belongs on the upper layer, with the emblem and the shroud beside it: that layer stays
    -- at full strength while the shroud ghosts everything else. Shadow first, so it stays under its text.
    w.br.sh:Reparent(st.over, -1); w.br.t:Reparent(st.over, -1)
    U.placeLabel(w.br, -IX, -IY)
    -- corner brackets, exactly Preem Bodycam's (3 thick, arms 120 / 80, just outside the text corners), dim
    w.brk = {}
    local bx, by = m.IX - 60, m.IY - 50
    for i, c in ipairs({ { TL, 0, 0, 1, 1 }, { TR, 1, 0, -1, 1 }, { BL, 0, 1, 1, -1 }, { BR, 1, 1, -1, -1 } }) do
        local h = K.rect("lfr_kh" .. i, c[1], 120, 3, ASH, 0.5, c[2], c[3])
        local v = K.rect("lfr_kv" .. i, c[1], 3, 80, ASH, 0.5, c[2], c[3])
        U.place(h, c[4] * bx, c[5] * by); U.place(v, c[4] * bx, c[5] * by)
        w.brk[#w.brk + 1] = { h = h, v = v }
        nv(h); nv(v)
    end
    w.sweep = K.rect("lfr_sw", TL, m.W, math.max(2, math.floor(2 * s)), BONE, 0.03, 0, 0.5)

    -- the spine in the margin, lit by time dilation (a setting: off / left edge / right edge)
    -- time dilation: a glyph from the icon texture, or the drawn spine (chosen, or while the texture is not there)
    if (cfg.reaperEmblem or 3) == 1 or not buildEmblem(K, cfg, m, nv) then buildSpine(K, cfg, m, nv) end
    -- optical camo: the shroud, left of the emblem on the bottom line
    buildShroud(K, cfg, m, nv)
    dockLayout(K); st.dock.dirty = false

    -- semi-bold for the headings
    for _, l in ipairs({ w.title, w.trTitle, w.card.l.head, w.card.l.who, w.card.l.dist, w.last.l.head, w.last.l.name,
                         w.l.slain, w.l.mark, w.l.harvest }) do
        pcall(function() l.t:SetFontStyle("Semi-Bold"); l.sh:SetFontStyle("Semi-Bold") end)
    end

    st.session, st.flareT, st.flare, st.hintI, st.hintT, st.sitI, st.sitT = 0, 9, 0, 1, 0, 1, 0
end

-- ---------------------------------------------------------------- last mark
local SCR = { "#", "/", "_", "0", "1", "%", "<", ">", "=", "+" }
local function decode(text, frac)
    local n = math.floor(#text * frac)
    local out = { text:sub(1, n) }
    for i = n + 1, #text do
        local ch = text:sub(i, i)
        out[#out + 1] = (ch == " ") and " " or SCR[math.random(#SCR)]
    end
    return table.concat(out)
end

local function lastMark(K, ctx, nvOn)
    local st, w = K.st, K.st.w
    local L, lm = ctx.last, w.last
    local show = false
    if L and #L >= 14 then
        local key = (L[1] or "") .. "|" .. (L[2] or "")
        if key ~= st.lmKey then st.lmKey = key; st.lmNew = 0; st.lmSeen = st.t end
        if L[14] == "1" then st.lmSeen = st.t end
        show = (st.t - (st.lmSeen or -99)) <= 15
    end
    local on = show and not nvOn
    U.show(lm.plate, on); U.show(lm.accent, on); U.show(lm.scan, on)
    for _, r in ipairs(lm.ticks or {}) do U.show(r, on) end
    for _, l in pairs(lm.l) do U.showLabel(l, on) end
    if not on then return end

    local age = st.t - st.lmSeen
    local fade = age > 13 and math.max(0, (15 - age) / 2) or 1
    lm.plate:SetOpacity((st.plate or 0) * fade)
    for _, l in pairs(lm.l) do l.t:SetOpacity(fade); l.sh:SetOpacity(0.75 * fade) end
    for _, r in ipairs(lm.ticks or {}) do r:SetOpacity(0.9 * fade) end
    -- a faint scan line drifting down the block
    U.place(lm.scan, st.lmX, st.lmY + ((st.t / 2.4) % 1) * st.lmH)
    lm.scan:SetOpacity(0.1 * fade)

    local num = function(i) return tonumber(L[i]) or 0 end
    local hp, armor, weapon, flags, dist, state = num(5), num(6), num(7), num(8), num(9), num(10)
    local looking = L[14] == "1"
    U.setLabel(lm.l.head, looking and ">> LAST MARK // IN SIGHT" or string.format(">> LAST MARK // LOST %02dS", math.floor(age)))
    -- the name decodes left to right when a new mark comes in
    st.lmNew = math.min(1, (st.lmNew or 1) + 0.25 / 0.6)
    local name = (L[1] or "?"):upper()
    if #name > 30 then name = name:sub(1, 29) .. "." end
    U.setLabel(lm.l.name, st.lmNew < 1 and decode(name, st.lmNew) or name)
    local rank = RANKS[math.floor(num(3))] or "SOLDIER"
    if flags >= 2 and num(3) < 4 then rank = "BOSS" end
    U.setLabel(lm.l.who, string.format("%s  //  %s  //  LV %d  //  %dM", R.niceName(L[2]), rank, math.floor(num(4)), math.floor(dist)))
    local cls = armorClass(armor)
    U.setLabel(lm.l.vit, string.format("INTEGRITY %s   PLATING %s", bar(hp, 10), cls))
    U.tintLabel(lm.l.vit, hp < 0.3 and EMBER or ASH)
    local res = { { "THERMAL", num(11) }, { "ELECTRIC", num(12) }, { "CHEMICAL", num(13) } }
    local weak = res[1]
    for _, r in ipairs(res) do if r[2] < weak[2] then weak = r end end
    U.setLabel(lm.l.res, string.format("RES  T %d / E %d / C %d   ::   WEAK: %s", math.floor(res[1][2]), math.floor(res[2][2]), math.floor(res[3][2]), weak[1]))
    local arms = weapon == 1 and "MELEE" or (weapon == 2 and "RANGED" or "UNARMED")
    if flags % 2 == 1 then arms = arms .. " :: NETRUNNER" end
    local sw = state == 3 and "DOWN" or (state == 2 and "HOSTILE" or (state == 1 and "ALERTED" or "UNAWARE"))
    U.setLabel(lm.l.arms, "ARMS  " .. arms .. "   ::   " .. sw)
    U.tintLabel(lm.l.arms, state == 3 and SOOT or (state == 2 and EMBER or ASH))
end

-- ---------------------------------------------------------------- comms bay
-- LAST MARK moved down by dy pixels (0 = its normal place)
local function shiftLast(st, dy)
    if st.lmDy == dy or not st.lmItems then return end
    st.lmDy, st.lmY = dy, st.lmY0 + dy
    for _, it in ipairs(st.lmItems) do
        if it.l then U.placeLabel(it.l, it.x, it.y + dy) else U.place(it.w, it.x, it.y + dy) end
    end
end

-- cm = hudfit's state: { kind = "call" / "ring" / "bird" / nil, w, h = size of what sits in the bay (px) }.
-- Only does anything when that changes.
local function commsBay(K, cm)
    local st, c = K.st, K.st.w.comms
    if not c then return end
    local kind = cm and cm.kind or nil
    local key = kind and (kind .. ":" .. math.floor(cm.w) .. ":" .. math.floor(cm.h)) or "off"
    if st.cmKey == key then return end
    st.cmKey, st.cmOn = key, kind ~= nil
    U.show(c.plate, st.cmOn); U.show(c.accent, st.cmOn); U.show(c.rule, st.cmOn)
    U.showLabel(c.head, st.cmOn)
    if not st.cmOn then shiftLast(st, 0); return end
    local h = st.cmHead + math.floor(cm.h) + st.cmFoot
    local wd = math.max(st.cmMinW, math.floor(cm.w) + st.cmSide)
    U.size(c.plate, wd, h); U.size(c.accent, st.cmAccW, h); U.size(c.rule, wd, st.cmRuleH)
    U.place(c.rule, st.cmX, st.cmY + h - st.cmRuleH)
    U.setLabel(c.head, kind == "ring" and ">> COMMS // INCOMING CALL" or (kind == "bird" and ">> COMMS // RELIC LINE"
        or (kind == "sms" and ">> COMMS // TEXT RECEIVED" or ">> COMMS // LINE OPEN")))
    U.tintLabel(c.head, kind == "ring" and EMBER or ASH)
    shiftLast(st, math.max(0, st.cmY + h + st.cmGap - st.lmY0))
end

-- ---------------------------------------------------------------- update
local function showCard(w, on)
    local c = w.card
    U.show(c.plate, on)
    for _, l in pairs(c.l) do U.showLabel(l, on) end
    U.show(c.hp.track, on); U.show(c.hp.fill, on)
    U.show(c.ar.track, on); U.show(c.ar.fill, on)
end

-- a thin continuous bar: the fill is resized (and re-tinted) only when it actually changes
local function setBar(b, frac, color)
    frac = math.max(0, math.min(1, frac or 0))
    local px = math.max(1, math.floor(b.w * frac + 0.5))
    if b.px ~= px then b.px = px; U.size(b.fill, px, b.th) end
    if b.color ~= color then
        b.color = color
        pcall(function() b.fill:SetTintColor(U.color(color)) end)
    end
end

function R.update(K, cfg, dt, ctx)
    local st, w = K.st, K.st.w
    local t = st.t
    st.session = st.session + dt

    local nvOn = ctx.nv == true   -- (corpcam hides st.nvGroup for Preem Night Vision)

    -- time dilation: its own real-time clock, nothing to do while time runs normally
    if w.emblem then
        emblemTick(K, ctx)
    else
        spine(K)
        if R.emblemWhy and ctx.log then
            ctx.log("emblem: " .. R.emblemWhy .. "; the drawn spine is used meanwhile")
            R.emblemWhy = nil
        end
    end
    -- optical camo, and where things stand on the bottom line (both idle unless something changed)
    shroudTick(K, ctx)
    dockTick(K)
    if ctx.log then
        if R.themeNote then ctx.log("palette: " .. R.themeNote); R.themeNote = nil end
        if R.shroudSay then ctx.log("shroud: " .. R.shroudSay); R.shroudSay = nil end
        if emblem.version and emblem.why and not R.olderNoted then R.olderNoted = true; ctx.log("emblem: " .. emblem.why) end
    end

    -- the animation runs at 30 fps (plenty for slow motion, half the ink calls at 60+ fps)
    st.animT = (st.animT or 1) + dt
    if st.animT >= 0.033 then
    st.animT = 0
    -- sigil: ring turns, star counter-turns, core breathes, nodes orbit, flare every ~9 s
    local ring = t * 8
    for i, r in ipairs(w.ring) do
        local a = math.rad(ring + (i - 1) * 20)
        U.place(r, st.scx + math.cos(a) * st.sR, st.scy + math.sin(a) * st.sR)
        K.rot(r, ring + (i - 1) * 20 + 90)
    end
    st.flareT = st.flareT - 0.033
    if st.flareT <= 0 then st.flare = 0.45; st.flareT = 7 + math.random() * 6 end
    local flare = 0
    if st.flare > 0 then st.flare = st.flare - 0.033; flare = math.max(0, st.flare / 0.45) end
    for i, r in ipairs(w.star) do
        K.rot(r, (i - 1) * 60 - t * 15)
        r:SetOpacity(0.26 + 0.5 * flare)
    end
    w.core:SetOpacity(0.5 + 0.3 * math.sin(t * 2.4) + 0.15 * flare)
    for i, r in ipairs(w.arc) do
        local a = -t * 12 + (i - 1) * 60
        local ar = math.rad(a)
        U.place(r, st.scx + math.cos(ar) * st.sR * 1.55, st.scy + math.sin(ar) * st.sR * 1.55)
        K.rot(r, a + 90)
    end
    local grow = 0.75 + 0.25 * math.sin(t * 2.2)
    for i, r in ipairs(w.spike) do
        local a = (i - 1) * 90 + 45 + t * 8
        local ar = math.rad(a)
        U.place(r, st.scx + math.cos(ar) * st.sR * 1.15, st.scy + math.sin(ar) * st.sR * 1.15)
        K.rot(r, a + 90)
        r:SetOpacity(0.22 + 0.3 * grow)
    end
    local a1, a2 = math.rad(t * 50), math.rad(-t * 90)
    U.place(w.orbA, st.scx + math.cos(a1) * st.sR * 1.25, st.scy + math.sin(a1) * st.sR * 1.25)
    U.place(w.orbB, st.scx + math.cos(a2) * st.sR * 0.72, st.scy + math.sin(a2) * st.sR * 0.72)
    U.place(w.sweep, 0, ((t / 11) % 1) * st.H)
    for _, b in ipairs(w.brk) do
        local o = 0.36 + 0.14 * (0.5 + 0.5 * math.sin(t * 0.9))
        b.h:SetOpacity(o); b.v:SetOpacity(o)
    end
    end   -- 30 fps animation

    -- top-right follows the STREAM LIVE mover
    if st.lastDx ~= (ctx.trDx or 0) then st.lastDx = ctx.trDx or 0; st.trLayout(st.lastDx) end
    for _, x in ipairs({ w.trTitle.t, w.trTitle.sh, w.trProx.t, w.trProx.sh, w.trField.t, w.trField.sh }) do
        U.show(x, not ctx.trHidden)
    end
    U.show(w.trDot, not ctx.trHidden)
    K.rot(w.trDot, 45 + t * 30)
    w.trDot:SetOpacity(0.5 + 0.5 * math.abs(math.sin(t * 2)))

    st.slow = (st.slow or 1) + dt
    if st.slow < 0.25 then
        -- the last-mark scan bar moves every frame
        if w.last and st.lmSeen and U.valid(w.last.scan) then U.place(w.last.scan, st.lmX, st.lmY + ((st.t / 2.4) % 1) * st.lmH) end
        return
    end
    st.slow = 0
    commsBay(K, ctx.comms)
    lastMark(K, ctx, nvOn)

    -- INTAKE: up to 6 lines from intake.lua (nil while the game's own pop-ups are left on)
    local it = ctx.intake
    U.setLabel(w.intakeHead, (it and #it > 0) and ">> INTAKE" or "")
    for i = 1, #w.intake do
        local l, e = w.intake[i], it and it[i]
        if e then
            U.setLabel(l, e.text)
            U.tintLabel(l, e.rare and EMBER or (e.kind == "xp" and ASH or BONE))
            l.t:SetOpacity(e.a); l.sh:SetOpacity(0.75 * e.a)
        else
            U.setLabel(l, "")
        end
    end

    -- WIRE: one card from wire.lua at a time (nil: nothing up, or that mod's own cards are left on).
    -- U.bay.wireDrop tells hudfit.lua how far other top-centre things have to sit below it meanwhile.
    local wr, wc = w.wire, ctx.wire
    if wr then
        local key = wc and (wc.head .. "|" .. wc.name .. "|" .. (wc.lines[1] or "")) or ""
        if wr.key ~= key then
            wr.key = key
            U.setLabel(wr.head, wc and (">> WIRE // " .. wc.head) or "")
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

    -- the tracked list with distance / bearing from V
    local list = {}
    local player = ctx.player
    local pos = player and player:GetWorldPosition()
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

    -- while V is cloaked: who sees through it (the game's own ability, read by CorpIntel.reds), nearest first
    local cloaked = ctx.shroud ~= nil and ctx.shroud.phase == "on"
    st.eyesN, st.eyesD = 0, nil
    if cloaked then
        for _, c in ipairs(list) do
            if c.seesCamo then st.eyesN = st.eyesN + 1; st.eyesD = st.eyesD or c.dist end
        end
    end

    local n, hostiles, minD, maxD = #list, 0, nil, nil
    for _, c in ipairs(list) do
        if c.state == 2 then hostiles = hostiles + 1 end
        minD = minD and math.min(minD, c.dist) or c.dist
        maxD = maxD and math.max(maxD, c.dist) or c.dist
    end
    local attn = 0
    for _, b in ipairs(ctx.blips or {}) do attn = math.max(attn, b.level or 0) end

    -- LEDGER: V's own kills, kept in the save (tally.lua). The second count is the one faction being hunted
    -- (shown when exactly one is switched on, "anyone hostile" aside). HARVEST / SESSION are this session's.
    local ty = ctx.tally
    if ty and ty.total then
        if st.slainN and ty.total > st.slainN then st.slainT = 1.5 end   -- a kill just landed: flash
        st.slainN = ty.total
        U.setLabel(w.l.slain, string.format("%04d", ty.total))
        if ty.faction then
            U.setLabel(w.k.mark, R.niceName(ty.faction))
            U.setLabel(w.l.mark, string.format("%04d", ty.count or 0))
        else
            U.setLabel(w.k.mark, ""); U.setLabel(w.l.mark, "")
        end
    else
        U.setLabel(w.l.slain, "----")
        U.setLabel(w.k.mark, ""); U.setLabel(w.l.mark, "")
    end
    st.slainT = math.max(0, (st.slainT or 0) - 0.25)
    U.tintLabel(w.l.slain, st.slainT > 0 and EMBER or BONE)
    U.tintLabel(w.l.mark, st.slainT > 0 and EMBER or BONE)
    local e = math.floor(st.session)
    U.setLabel(w.l.harvest, string.format("%02d", ctx.harvest or 0))
    U.setLabel(w.l.session, string.format("%02d:%02d:%02d", math.floor(e / 3600), math.floor(e / 60) % 60, e % 60))

    -- FIELD
    if n > 0 then
        U.setLabel(w.l.track, string.format("%02d   ::   %d HOSTILE   ::   %02d-%02dM", n, hostiles, math.floor(minD), math.floor(maxD)))
    else
        U.setLabel(w.l.track, "00   ::   FIELD CLEAR")
    end
    U.tintLabel(w.l.track, hostiles > 0 and EMBER or BONE)
    local word = attn < 0.05 and "GHOST" or (attn < 0.4 and "SHADOW" or (attn < 0.85 and "EXPOSED" or "BURNED"))
    -- (the kills made from inside the shroud are kept in the save like the others: shown here once there are any)
    local unseen = ty and ty.unseen or 0
    U.setLabel(w.l.stealth, string.format("%s  %s%s", bar(1 - attn, 10), word, unseen > 0 and string.format("   ::   UNSEEN %04d", unseen) or ""))
    U.tintLabel(w.l.stealth, attn >= 0.85 and CRIMSON or (attn >= 0.4 and AMBER or BONE))
    local fnames = {}
    for _, f in ipairs(ctx.factions or {}) do
        if f == "~" then break end
        fnames[#fnames + 1] = R.niceName(f)
    end
    local fl2 = table.concat(fnames, ", ")
    if #fl2 > 34 then fl2 = fl2:sub(1, 32) .. ".." end
    U.setLabel(w.l.factions, fl2 ~= "" and fl2 or "NOTHING SELECTED")

    -- SITREP: 2 lines, rotating through the rest
    local sit = R.situationLines(ctx.situ)
    st.sitT = st.sitT + 0.25
    if st.sitT >= 3 then st.sitT = 0; st.sitI = st.sitI + 1 end
    for i = 1, 2 do
        local l = w.l["sit" .. i]
        if #sit == 0 then
            U.setLabel(l, i == 1 and "QUIET" or "")
            U.tintLabel(l, ASH)
        else
            local idx = (#sit <= 2) and i or ((st.sitI + i - 2) % #sit + 1)
            local it = sit[idx]
            if it and (i <= #sit) then
                U.setLabel(l, it.l)
                U.tintLabel(l, (it.k == "onv" or it.k == "maxtac") and EMBER or (it.k == "war" and AMBER or ASH))
            else
                U.setLabel(l, "")
            end
        end
    end

    -- top-right
    if n > 0 then
        local prox = 1 - math.min(1, (minD or 100) / (cfg.corpRange or 120))
        U.setLabel(w.trProx, string.format("PROX %s  NEAREST %02dM", bar(prox, 8), math.floor(minD)))
        U.tintLabel(w.trProx, (minD or 99) < 10 and EMBER or ASH)
    else
        U.setLabel(w.trProx, "PROX [........]  NEAREST --M")
        U.tintLabel(w.trProx, ASH)
    end
    U.setLabel(w.trField, string.format("VITAL SIGNS IN FIELD  %02d", n))

    -- target: closest to the crosshair within 15 degrees (locked), else the nearest
    local tgt, locked = nil, false
    for _, c in ipairs(list) do
        if math.abs(c.bearing) <= 15 and (not tgt or math.abs(c.bearing) < math.abs(tgt.bearing)) then tgt = c; locked = true end
    end
    if not tgt then tgt = list[1] end
    showCard(w, tgt ~= nil)
    st.locked = tgt ~= nil and locked
    if tgt then
        local idx = 1
        for i, c in ipairs(list) do if c == tgt then idx = i end end
        local cl = w.card.l
        U.setLabel(cl.head, string.format(">> THE MARK  %02d / %02d  //  %s", idx, n, locked and "LOCKED" or "NEAREST"))
        U.tintLabel(cl.head, locked and BONE or SOOT)
        local rank = RANKS[tgt.rank or 1] or "SOLDIER"
        if tgt.boss and (tgt.rank or 0) < 4 then rank = "BOSS" end
        U.setLabel(cl.who, string.format("%s  //  %s", R.niceName((ctx.factions or {})[(tgt.fi or 0) + 1]), rank))
        local cls, afrac = armorClass(tgt.armor)
        local arms = tgt.weapon == 1 and "MELEE" or (tgt.weapon == 2 and "RANGED" or "UNARMED")
        if tgt.netrunner then arms = arms .. "  //  NETRUNNER" end
        U.setLabel(cl.meta, string.format("LV %d  //  %s", math.floor(tgt.level or 0), arms))
        -- the range is the big number; it turns ember when the mark is hostile
        U.setLabel(cl.dist, string.format("%02dM", math.floor(tgt.dist)))
        U.tintLabel(cl.dist, tgt.state == 2 and EMBER or BONE)
        local stateW = tgt.state == 2 and "HOSTILE" or (tgt.state == 1 and "ALERTED" or "UNAWARE")
        U.setLabel(cl.where, string.format("%s  ::  BRG %+04d  ::  %s PLATE", stateW, math.floor(tgt.bearing), cls))
        U.tintLabel(cl.where, tgt.state == 2 and EMBER or (tgt.state == 1 and AMBER or ASH))
        setBar(w.card.hp, tgt.hp or 0, (tgt.hp or 1) < 0.3 and EMBER or BONE)
        setBar(w.card.ar, afrac, ASH)
        -- hints: 2 at a time, rotating every 4 s when there are more
        local hs = hints(tgt, list)
        st.hintT = st.hintT + 0.25
        if st.hintT >= 4 then st.hintT = 0; st.hintI = st.hintI + 1 end
        for i = 1, 2 do
            local k = (#hs <= 2) and i or ((st.hintI + i - 2) % #hs + 1)
            U.setLabel(cl["h" .. i], (i <= #hs) and hs[k] or "")
        end
    end

    -- roster (everyone but the target), compact: "!! SCAVS SOLDIER  12M". The colour and the mark carry the
    -- state (red !! hostile, amber ! alerted, grey unaware); distances line up on the right edge.
    local rest = {}
    for _, c in ipairs(list) do
        if c ~= tgt then rest[#rest + 1] = c end
    end
    local rows = #w.roster
    local shown = (#rest > rows) and (rows - 1) or #rest
    for i = 1, rows do
        local l = w.roster[i]
        local c = rest[i]
        if i <= shown then
            local mark = c.state == 2 and "!!  " or (c.state == 1 and "!  " or "")
            local eye = cloaked and c.seesCamo     -- cloaked, and this one sees through it
            U.setLabel(l, string.format("%s%s%s %s  %02dM", eye and "EYE  " or "", mark, R.niceName((ctx.factions or {})[(c.fi or 0) + 1]), RANKS[c.rank or 1] or "", math.floor(c.dist)))
            U.tintLabel(l, (eye or c.state == 2) and EMBER or (c.state == 1 and AMBER or ASH))
            if not nvOn then U.showLabel(l, true) end
        elseif i == shown + 1 and #rest > shown then
            U.setLabel(l, string.format("+%d MORE", #rest - shown))
            U.tintLabel(l, ASH)
            if not nvOn then U.showLabel(l, true) end
        else
            U.setLabel(l, "")
        end
    end

    -- bottom
    st.locT = (st.locT or 0) - 0.25
    if st.locT <= 0 then st.locT = 2; st.sector = ctx.locText or K.district() end
    U.setLabel(w.bl.sector, "SECTOR   " .. (st.sector or "NIGHT CITY"))
    if pos then
        local lat = 37.2 + pos.y / 111000
        local lon = 121.9 - pos.x / (111000 * 0.796)
        U.setLabel(w.bl.gps, string.format("GPS %.4f N  %.4f W   ALT %03dM   HDG %03d", lat, lon, math.floor(pos.z + 0.5), math.floor(ctx.heading or 0)))
    end
    -- while V is cloaked the bottom line names the shroud: its usual text (set right after the radio block)
    -- is held off meanwhile
    w.br.hold = cloaked or nil
    -- [crosstalk radio: begin]  added by Crosstalk's tools/patch_reaper.py
    if w.bl.radio and w.bl.traffic then
        st.ctkT = (st.ctkT or 0) - 0.25
        if st.ctkT <= 0 then   -- ask Crosstalk twice a second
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
            -- net: faction|channel|frequency|state|alive|strength|distance|squads
            if type(st.ctkNet) == "string" and st.ctkNet ~= "" then
                local n = split(st.ctkNet)
                radio = string.format("RADIO  %s  %s MHZ  ::  %s  ::  UNITS %s/%s  ::  %sM",
                    n[2] or "?", n[3] or "---", n[4] or "?", n[5] or "?", n[6] or "?", n[7] or "?")
                local state = n[4]
                U.tintLabel(w.bl.radio, (state == "COMBAT" and CRIMSON) or ((state == "SEARCH" or state == "ALERT") and AMBER)
                    or (state == "SILENT" and EMBER) or VIOLET)
            end
            -- transmission: age|length|faction|channel|frequency|who|pool|mode|distance|text
            if type(st.ctkTx) == "string" and st.ctkTx ~= "" then
                local x = split(st.ctkTx)
                local age, len = tonumber(x[1]) or 99, tonumber(x[2]) or 0
                if age <= len + 6 then
                    local text = table.concat(x, "|", 10)
                    if #text > 84 then text = text:sub(1, 81) .. "..." end
                    local live = age <= len
                    traffic = string.format("%s  %s%s  ::  %s", live and "ON AIR" or "LAST  ", x[6] or "?",
                        x[8] == "INTERCEPT" and "  [TAP]" or "", text)
                    U.tintLabel(w.bl.traffic, live and BONE or ASH)
                    if radio == "" then
                        radio = string.format("RADIO  %s  %s MHZ", x[4] or "?", x[5] or "---")
                        U.tintLabel(w.bl.radio, VIOLET)
                    end
                end
            end
        end)
        if not ok then radio, traffic = "", "" end
        U.setLabel(w.bl.radio, radio)
        U.setLabel(w.bl.traffic, traffic)
    end
    -- [crosstalk radio: end]
    U.setLabel(w.br, (ctx.combat and "REAPER-NET  ::  HARVEST IN PROGRESS") or "REAPER-NET  ::  SILENT RUNNING")
    -- (the line above is the other one Crosstalk's patch_reaper.py finds its place by: it stays as it is, and
    -- is held off while V is cloaked - see "hold" before the radio block)
    w.br.hold = nil
    if cloaked then U.setLabel(w.br, "REAPER-NET  ::  UNSEEN") end
    U.tintLabel(w.br, cloaked and SPECTRE or (ctx.combat and CRIMSON or ASH))
end

-- Shared with the new generation (reaper_ng.lua, 2026-12-02): the readings and the pieces both designs draw the same
-- way - the time-slow emblem / spine, the shroud, and the bottom line's dock they stand on.
R.RANKS, R.hints, R.armorClass, R.decode = RANKS, hints, armorClass, decode
R.parts = { buildSpine = buildSpine, spine = spine, buildEmblem = buildEmblem, emblemTick = emblemTick,
    buildShroud = buildShroud, shroudTick = shroudTick, dockLayout = dockLayout, dockTick = dockTick, LINE_CHARS = LINE_CHARS }

return R
