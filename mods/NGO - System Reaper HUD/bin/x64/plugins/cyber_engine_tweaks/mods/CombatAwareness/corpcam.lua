-- Corporate bodycam designs (CombatAwareness): Arasaka and Militech.
--
-- Drawn by us on the HUD layer while Preem Bodycam is active; Preem Bodycam's own text (and its corner
-- brackets) is hidden meanwhile, its camera, sway, lens and screen effects stay. Preem Bodycam's files
-- are not touched. Same metrics as its overlay (raw HUD pixels, Text Scale, edge insets incl. Sensor Crop).
--
-- Arasaka - top tier: rotating core emblem, live clock to the hundredth, threat matrix, corp assets
--   nearby (also pinned on the map and the compass), operative data, typed security log, packet
--   sparkline, breathing brackets, slow scan sweep.
-- Militech - military recon: chevron emblem, mission clock, rules of engagement, sat-link and grid,
--   heading / speed, corp assets nearby.

local U = require("inkutil")
local reaper = require("reaper")
local reaperNg = require("reaper_ng")   -- System Reaper, new generation (cfg.reaperGen 2)
local corp = {}

local RED = { 0.89, 0.11, 0.15 }
local WHITE = { 0.95, 0.95, 0.96 }
local GREY = { 0.64, 0.64, 0.68 }
local AMBER = { 0.96, 0.78, 0.28 }
local AMBER_DIM = { 0.72, 0.62, 0.34 }
local OLIVE = { 0.45, 0.47, 0.28 }
local BLACK = { 0, 0, 0 }

local st = { root = nil, parent = nil, built = false, visible = false, skin = nil, w = {}, t = 0 }

-- ---------------------------------------------------------------- game data (read-only, pcall'd)
local MDAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function gameClock()
    local ok, d, h, m, s = pcall(function()
        local gt = Game.GetTimeSystem():GetGameTime()
        return gt:Days(), gt:Hours(), gt:Minutes(), gt:Seconds()
    end)
    if not ok then return nil end
    local y, mo, dd = 2077, 9, 1
    local days = math.max(0, math.floor(d or 0))
    while days > 0 do
        local left = MDAYS[mo] - dd
        if days <= left then dd = dd + days; days = 0
        else days = days - left - 1; dd = 1; mo = mo + 1; if mo > 12 then mo = 1; y = y + 1 end end
    end
    return y, mo, dd, h, m, s
end

local function district()
    local ok, s = pcall(function()
        local ps = Game.GetScriptableSystemsContainer():Get("PreventionSystem")
        local rec = ps.districtManager:GetCurrentDistrict():GetDistrictRecord()
        local name = GetLocalizedText(rec:LocalizedName())
        local parent = rec:ParentDistrict()
        if parent then
            local pname = GetLocalizedText(parent:LocalizedName())
            if pname and pname ~= "" and pname ~= name then name = pname .. " / " .. name end
        end
        return name
    end)
    return (ok and type(s) == "string" and s ~= "") and s or "NIGHT CITY"
end

local function inCombat(player)
    local ok, r = pcall(function()
        local defs = Game.GetAllBlackboardDefs().PlayerStateMachine
        local bb = Game.GetBlackboardSystem():GetLocalInstanced(player:GetEntityID(), defs)
        return bb:GetInt(defs.Combat) == EnumInt(gamePSMCombat.InCombat)
    end)
    return ok and r == true
end

local function stat(player, t)
    local ok, v = pcall(function() return Game.GetStatsSystem():GetStatValue(player:GetEntityID(), t) end)
    return ok and v or nil
end

local function money(player)
    local ok, v = pcall(function() return Game.GetTransactionSystem():GetItemQuantity(player, MarketSystem.Money()) end)
    return ok and v or nil
end

local function commas(n)
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

local function bar(frac, n)
    local k = math.floor(math.max(0, math.min(1, frac)) * n + 0.5)
    return "[" .. string.rep("|", k) .. string.rep(".", n - k) .. "]"
end

-- ---------------------------------------------------------------- build helpers
local function label(name, anchor, size, c, ax, ay, align)
    return U.label(name, st.root, anchor, size, c, ax, ay, align)
end

local function rect(name, anchor, w, h, c, a, ax, ay)
    return U.rect(name, st.root, anchor, w, h, c, a, ax, ay)
end

-- SetRotation: tried once under pcall, then called directly (no closure per call; the sigils rotate every frame)
local rotOk = nil
local function rot(w, deg)
    if rotOk == nil then rotOk = pcall(function() w:SetRotation(deg) end); return end
    if rotOk then w:SetRotation(deg) end
end

-- corner brackets just outside the text corners (as Preem Bodycam's), arms resized when animated
local function brackets(prefix, color, m, alpha)
    local br = {}
    local bx, by = m.IX - 60, m.IY - 50
    local corners = {
        { inkEAnchor.TopLeft, 0, 0, 1, 1 }, { inkEAnchor.TopRight, 1, 0, -1, 1 },
        { inkEAnchor.BottomLeft, 0, 1, 1, -1 }, { inkEAnchor.BottomRight, 1, 1, -1, -1 },
    }
    for i, c in ipairs(corners) do
        local h = rect(prefix .. "h" .. i, c[1], 120, 3, color, alpha, c[2], c[3])
        U.place(h, c[4] * bx, c[5] * by)
        local v = rect(prefix .. "v" .. i, c[1], 3, 80, color, alpha, c[2], c[3])
        U.place(v, c[4] * bx, c[5] * by)
        br[i] = { h = h, v = v }
    end
    return br
end

local ARA_LOG = {
    "> AUTH HANDSHAKE ........ OK", "> BIOMETRIC SYNC ........ OK", "> ROUTE TKY-03 >> NC-07 ... OK",
    "> COUNTER-INTRUSION ICE ARMED", "> SAKA-NET MIRROR ........ OK", "> OPTICS TELEMETRY STREAMING",
    "> CORP ASSET REGISTRY SYNCED", "> HANAKO PROTOCOL ...... STANDBY", "> SUBNET KEY ROTATED",
    "> BLACKWALL MONITOR ...... GREEN",
}

-- ---------------------------------------------------------------- Arasaka
local function buildArasaka(cfg, m)
    local w, s, sm, bg, gp = st.w, m.s, m.small, m.big, m.gap
    local TL, TR, BL, BR = inkEAnchor.TopLeft, inkEAnchor.TopRight, inkEAnchor.BottomLeft, inkEAnchor.BottomRight
    local IX, IY = m.IX, m.IY

    -- emblem: two counter-rotating squares around a pulsing core, one orbiting node
    local E = math.floor(bg * 1.8)
    st.ecx, st.ecy, st.E = IX + E / 2, IY + E / 2, E
    w.eOut = rect("lfk_eo", TL, math.floor(E * 0.72), math.floor(E * 0.72), RED, 0.28, 0.5, 0.5)
    w.eMid = rect("lfk_em", TL, math.floor(E * 0.50), math.floor(E * 0.50), RED, 0.80, 0.5, 0.5)
    w.eCore = rect("lfk_ec", TL, math.floor(E * 0.18), math.floor(E * 0.18), WHITE, 1, 0.5, 0.5)
    w.eOrb = rect("lfk_eb", TL, math.max(4, math.floor(E * 0.08)), math.max(4, math.floor(E * 0.08)), WHITE, 0.9, 0.5, 0.5)
    for _, r in ipairs({ w.eOut, w.eMid, w.eCore }) do U.place(r, st.ecx, st.ecy) end

    local x1 = IX + E + math.floor(22 * s)
    w.title = label("lfk_title", TL, math.floor(bg * 1.15), WHITE, 0, 0, "left")
    U.placeLabel(w.title, x1, IY - math.floor(4 * s)); U.setLabel(w.title, "ARASAKA")
    w.sub = label("lfk_sub", TL, sm, RED, 0, 0, "left")
    U.placeLabel(w.sub, x1, IY + math.floor(bg * 1.2)); U.setLabel(w.sub, "CORPORATE SECURITY  //  TIER-0 ACCESS")
    -- red rule under the title block
    w.rule = rect("lfk_rule", TL, math.floor(bg * 9), math.max(2, math.floor(3 * s)), RED, 0.7, 0, 0)
    U.place(w.rule, x1, IY + E - math.floor(6 * s))

    local y = IY + E + math.floor(16 * s)
    local lines = { "opr", "clock", "threat", "assets", "status", "log" }
    w.l = {}
    for i, k in ipairs(lines) do
        local col = (k == "clock") and WHITE or (k == "log" and GREY or GREY)
        w.l[k] = label("lfk_l" .. k, TL, sm, col, 0, 0, "left")
        U.placeLabel(w.l[k], IX, y + (i - 1) * gp)
    end
    st.opId = string.format("AS-%04d-%s", math.random(1000, 9999), string.char(64 + math.random(1, 26)))
    U.setLabel(w.l.opr, "OPERATIVE " .. st.opId .. "    CLEARANCE OMEGA-3")

    -- top-right: secure feed block (follows the STREAM LIVE mover's shift)
    w.trTitle = label("lfk_trt", TR, bg, WHITE, 1, 0, "right")
    U.setLabel(w.trTitle, "SECURE FEED")
    w.trDot = rect("lfk_trd", TR, math.floor(24 * s), math.floor(24 * s), RED, 1, 1, 0)
    w.trEnc = label("lfk_tre", TR, sm, GREY, 1, 0, "right")
    w.trNet = label("lfk_trn", TR, sm, GREY, 1, 0, "right")
    w.spark = {}
    for i = 1, 24 do w.spark[i] = rect("lfk_sp" .. i, TR, math.max(2, math.floor(6 * s)), 4, RED, 0.8, 1, 1) end
    st.trY = IY
    st.trLayout = function(dx)
        local x = -IX + dx
        U.place(w.trDot, x, IY + math.floor(14 * s))
        U.placeLabel(w.trTitle, x - math.floor(40 * s), IY)
        U.placeLabel(w.trEnc, x, IY + math.floor(gp * 1.35))
        U.placeLabel(w.trNet, x, IY + math.floor(gp * 2.35))
        st.sparkX, st.sparkY = x, IY + math.floor(gp * 3.35) + math.floor(sm * 0.9)
        for i = 1, 24 do U.place(w.spark[i], x - (24 - i) * math.floor(9 * s), st.sparkY) end
    end
    st.spark = {}
    for i = 1, 24 do st.spark[i] = 0.3 end

    -- bottom-left: sector, GPS, subject data
    w.bl = {}
    for i, k in ipairs({ "sector", "gps", "subject" }) do
        w.bl[k] = label("lfk_b" .. k, BL, sm, k == "sector" and WHITE or GREY, 0, 1, "left")
        U.placeLabel(w.bl[k], IX, -IY - (i - 1) * gp)
    end
    -- bottom-right: subnet line (Preem Bodycam's battery slot; our panel stacks above it)
    w.br = label("lfk_br", BR, sm, GREY, 1, 1, "right")
    U.placeLabel(w.br, -IX, -IY)
    st.subnet = string.format("0x%04X", math.random(0, 65535))

    w.brk = brackets("lfk_k", RED, m, 0.85)
    w.sweep = rect("lfk_sw", TL, m.W, math.max(2, math.floor(3 * s)), RED, 0.06, 0, 0.5)
    st.logI, st.logC, st.logT, st.keyT, st.up = 1, 0, 0, 15, 148.0
end

local function updateArasaka(cfg, dt, ctx)
    local w, t, s = st.w, st.t, st.s
    -- emblem motion
    rot(w.eOut, 45 + t * 22)
    rot(w.eMid, -t * 38)
    rot(w.eCore, 45)
    w.eCore:SetOpacity(0.65 + 0.35 * math.sin(t * 3.2))
    local a = math.rad(t * 120)
    U.place(w.eOrb, st.ecx + math.cos(a) * st.E * 0.55, st.ecy + math.sin(a) * st.E * 0.55)
    -- brackets breathe
    local k = 1 + 0.18 * math.sin(t * 1.4)
    for _, b in ipairs(w.brk) do
        U.size(b.h, math.floor(120 * k), 3); U.size(b.v, 3, math.floor(80 * k))
    end
    -- scan sweep, top to bottom every 7 s
    U.place(w.sweep, 0, ((t / 7) % 1) * st.H)

    -- clock to the hundredth (game time; hundredths from the frame clock)
    local y, mo, d, h, mi, se = gameClock()
    if y then
        U.setLabel(w.l.clock, string.format("%04d.%02d.%02d   %02d:%02d:%02d.%02d   NCST", y, mo, d, h, mi, se, math.floor((t * 100) % 100)))
    end

    -- top-right
    if st.lastDx ~= (ctx.trDx or 0) then st.lastDx = ctx.trDx or 0; st.trLayout(st.lastDx) end
    for _, x in ipairs({ w.trTitle.t, w.trTitle.sh, w.trEnc.t, w.trEnc.sh, w.trNet.t, w.trNet.sh, w.trDot }) do
        U.show(x, not ctx.trHidden)
    end
    st.keyT = st.keyT - dt
    if st.keyT <= 0 then st.keyT = 15 end
    U.show(w.trDot, not ctx.trHidden and (math.floor(t * 2) % 2 == 0))

    st.slow = (st.slow or 1) + dt
    if st.slow >= 0.25 then
        st.slow = 0
        local rotating = st.keyT > 14.2
        U.setLabel(w.trEnc, rotating and "AES-4096  //  KEY ROTATED" or string.format("AES-4096  //  KEY ROTATION %02dS", math.floor(st.keyT)))
        U.tintLabel(w.trEnc, rotating and RED or GREY)
        st.up = math.max(90, math.min(210, st.up + (math.random() - 0.5) * 14))
        U.setLabel(w.trNet, string.format("LAT %02dMS   LOSS %.1f%%   NODE TKY-03", math.random(3, 9), math.random() * 0.4))
        -- sparkline: shift left, new sample on the right
        table.remove(st.spark, 1)
        st.spark[#st.spark + 1] = 0.15 + math.random() * 0.85
        for i = 1, 24 do
            U.size(w.spark[i], math.max(2, math.floor(6 * s)), math.max(2, math.floor(st.spark[i] * st.small * 0.9)))
            U.show(w.spark[i], not ctx.trHidden)
            w.spark[i]:SetOpacity(0.25 + 0.75 * (i / 24))
        end

        -- threat matrix (attention on V) and corp assets near V
        local n, top = 0, 0
        for _, b in ipairs(ctx.blips or {}) do n = n + 1; top = math.max(top, b.level or 0) end
        U.setLabel(w.l.threat, string.format("THREAT MATRIX   %02d SIGNATURES   ATTN %s", n, bar(top, 10)))
        U.tintLabel(w.l.threat, top >= 0.75 and RED or (n > 0 and WHITE or GREY))
        local cn, calert, chost = 0, 0, 0
        for _, c in ipairs(ctx.corp or {}) do
            cn = cn + 1
            if c.state == 1 then calert = calert + 1 elseif c.state == 2 then chost = chost + 1 end
        end
        local astate = chost > 0 and string.format("%d HOSTILE", chost) or (calert > 0 and string.format("%d ALERTED", calert) or "ALL NOMINAL")
        U.setLabel(w.l.assets, string.format("ARASAKA ASSETS   %02d IN %dM   //   %s", cn, math.floor(cfg.corpRange or 120), astate))
        U.tintLabel(w.l.assets, chost > 0 and RED or WHITE)

        local combat = ctx.player and inCombat(ctx.player)
        local blink = math.floor(t * 2.5) % 2 == 0
        U.setLabel(w.l.status, combat and ("STATUS   ENGAGED" .. (blink and "   ////" or "")) or "STATUS   NOMINAL")
        U.tintLabel(w.l.status, combat and RED or GREY)

        -- bottom
        st.locT = (st.locT or 0) - 0.25
        if st.locT <= 0 then
            st.locT = 2
            st.sector = ctx.locText or district()
        end
        U.setLabel(w.bl.sector, "SECTOR   " .. (st.sector or "NIGHT CITY"))
        if ctx.player then
            local p = ctx.player:GetWorldPosition()
            local lat = 37.2 + p.y / 111000
            local lon = 121.9 - p.x / (111000 * 0.796)
            U.setLabel(w.bl.gps, string.format("GPS %.4f N  %.4f W   ALT %03dM   HDG %03d", lat, lon, math.floor(p.z + 0.5), math.floor(ctx.heading or 0)))
            st.subT = (st.subT or 0) - 0.25
            if st.subT <= 0 then
                st.subT = 2
                local lvl = stat(ctx.player, gamedataStatType.Level)
                local cred = stat(ctx.player, gamedataStatType.StreetCred)
                local ed = money(ctx.player)
                local parts = { "SUBJECT V" }
                if lvl then parts[#parts + 1] = string.format("LVL %d", math.floor(lvl)) end
                if cred then parts[#parts + 1] = string.format("STREET CRED %d", math.floor(cred)) end
                if ed then parts[#parts + 1] = "E$ " .. commas(ed) end
                U.setLabel(w.bl.subject, table.concat(parts, "   //   "))
            end
        end
        U.setLabel(w.br, string.format("SAKA-NET %s  ::  %.1f MB/S", st.subnet, st.up))
    end

    -- typed security log: one character every 35 ms, a line held 2.5 s
    st.logT = st.logT + dt
    local line = st.line or ARA_LOG[1]
    if st.logC < #line then
        if st.logT >= 0.035 then st.logT = 0; st.logC = st.logC + 1 end
        U.setLabel(w.l.log, line:sub(1, st.logC) .. ((math.floor(t * 6) % 2 == 0) and "_" or ""))
    elseif st.logT >= 2.5 then
        st.logT, st.logC = 0, 0
        st.logI = st.logI % #ARA_LOG + 1
        st.line = ARA_LOG[st.logI]
        -- now and then a line about what is actually around V
        local cn, nb = #(ctx.corp or {}), #(ctx.blips or {})
        local r = math.random()
        local sit = reaper.situationLines(ctx.situ)
        if #sit > 0 and r < 0.4 then
            st.line = "> " .. sit[math.random(#sit)].l
        elseif cn > 0 and r < 0.6 then
            st.line = string.format("> %d CORP ASSET%s IN RANGE  ::  IFF CONFIRMED", cn, cn == 1 and "" or "S")
        elseif nb > 0 and r < 0.75 then
            st.line = string.format("> %d HOSTILE SIGNATURE%s TRACKING V", nb, nb == 1 and "" or "S")
        end
    end
end

-- ---------------------------------------------------------------- Militech
local function buildMilitech(cfg, m)
    local w, s, sm, bg, gp = st.w, m.s, m.small, m.big, m.gap
    local TL, TR, BL, BR = inkEAnchor.TopLeft, inkEAnchor.TopRight, inkEAnchor.BottomLeft, inkEAnchor.BottomRight
    local IX, IY = m.IX, m.IY

    -- emblem: amber plate with a black chevron
    local E = math.floor(bg * 1.5)
    w.plate = rect("lfm_pl", TL, E, E, AMBER, 0.95, 0, 0)
    U.place(w.plate, IX, IY)
    local cw, ch = math.floor(E * 0.52), math.max(3, math.floor(E * 0.14))
    w.chA = rect("lfm_ca", TL, cw, ch, BLACK, 1, 0.5, 0.5)
    w.chB = rect("lfm_cb", TL, cw, ch, BLACK, 1, 0.5, 0.5)
    U.place(w.chA, IX + E * 0.34, IY + E * 0.52); rot(w.chA, 40)
    U.place(w.chB, IX + E * 0.66, IY + E * 0.52); rot(w.chB, -40)

    local x1 = IX + E + math.floor(20 * s)
    w.title = label("lfm_title", TL, math.floor(bg * 1.1), AMBER, 0, 0, "left")
    U.placeLabel(w.title, x1, IY - math.floor(4 * s)); U.setLabel(w.title, "MILITECH")
    w.sub = label("lfm_sub", TL, sm, AMBER_DIM, 0, 0, "left")
    U.placeLabel(w.sub, x1, IY + math.floor(bg * 1.15)); U.setLabel(w.sub, "ARMS DIVISION  //  7TH RECON")

    local y = IY + E + math.floor(16 * s)
    w.l = {}
    for i, k in ipairs({ "opr", "msn", "roe", "assets", "intel" }) do
        w.l[k] = label("lfm_l" .. k, TL, sm, AMBER_DIM, 0, 0, "left")
        U.placeLabel(w.l[k], IX, y + (i - 1) * gp)
    end
    st.opId = string.format("MT-%03d-%02d", math.random(100, 999), math.random(10, 99))
    U.setLabel(w.l.opr, "OPR " .. st.opId .. "    TEAM KILO-2")

    w.trTitle = label("lfm_trt", TR, bg, AMBER, 1, 0, "right")
    U.setLabel(w.trTitle, "REC   TACNET-7")
    w.trDot = rect("lfm_trd", TR, math.floor(24 * s), math.floor(24 * s), { 0.95, 0.20, 0.12 }, 1, 1, 0)
    w.trSat = label("lfm_trs", TR, sm, AMBER_DIM, 1, 0, "right")
    w.trGrid = label("lfm_trg", TR, sm, AMBER_DIM, 1, 0, "right")
    st.trLayout = function(dx)
        local x = -IX + dx
        U.place(w.trDot, x, IY + math.floor(14 * s))
        U.placeLabel(w.trTitle, x - math.floor(40 * s), IY)
        U.placeLabel(w.trSat, x, IY + math.floor(gp * 1.35))
        U.placeLabel(w.trGrid, x, IY + math.floor(gp * 2.35))
    end

    w.bl = {}
    for i, k in ipairs({ "ao", "nav" }) do
        w.bl[k] = label("lfm_b" .. k, BL, sm, k == "ao" and AMBER or AMBER_DIM, 0, 1, "left")
        U.placeLabel(w.bl[k], IX, -IY - (i - 1) * gp)
    end
    w.br = label("lfm_br", BR, sm, AMBER_DIM, 1, 1, "right")
    U.placeLabel(w.br, -IX, -IY)
    U.setLabel(w.br, "COMMS GREEN  //  CRYPTO SEALED")
    w.brk = brackets("lfm_k", OLIVE, m, 0.9)
    st.sat = 0.7
end

local function updateMilitech(cfg, dt, ctx)
    local w, t = st.w, st.t
    if st.lastDx ~= (ctx.trDx or 0) then st.lastDx = ctx.trDx or 0; st.trLayout(st.lastDx) end
    for _, x in ipairs({ w.trTitle.t, w.trTitle.sh, w.trSat.t, w.trSat.sh, w.trGrid.t, w.trGrid.sh }) do
        U.show(x, not ctx.trHidden)
    end
    U.show(w.trDot, not ctx.trHidden and (math.floor(t * 2) % 2 == 0))
    st.slow = (st.slow or 1) + dt
    if st.slow < 0.25 then return end
    st.slow = 0
    local e = math.floor(st.msn or 0)
    st.msn = (st.msn or 0) + 0.25
    U.setLabel(w.l.msn, string.format("MSN CLOCK T+%02d:%02d:%02d", math.floor(e / 3600), math.floor(e / 60) % 60, e % 60))
    local combat = ctx.player and inCombat(ctx.player)
    U.setLabel(w.l.roe, combat and "ROE   WEAPONS FREE" or "ROE   WEAPONS HOLD")
    U.tintLabel(w.l.roe, combat and { 0.95, 0.30, 0.15 } or AMBER_DIM)
    local cn, chost = 0, 0
    for _, c in ipairs(ctx.corp or {}) do cn = cn + 1; if c.state == 2 then chost = chost + 1 end end
    U.setLabel(w.l.assets, string.format("FRIENDLY ASSETS %02d IN %dM%s", cn, math.floor(cfg.corpRange or 120), chost > 0 and string.format("   //   %d HOSTILE", chost) or ""))
    local sit = reaper.situationLines(ctx.situ)
    st.intelT = (st.intelT or 0) + 0.25
    if st.intelT >= 3 then st.intelT = 0; st.intelI = (st.intelI or 0) + 1 end
    if #sit > 0 then
        local it = sit[(st.intelI or 0) % #sit + 1]
        U.setLabel(w.l.intel, "INTEL  " .. it.l)
        U.tintLabel(w.l.intel, (it.k == "onv" or it.k == "maxtac") and { 0.95, 0.30, 0.15 } or AMBER_DIM)
    else
        U.setLabel(w.l.intel, "INTEL  AO QUIET")
        U.tintLabel(w.l.intel, AMBER_DIM)
    end
    st.sat = math.max(0.3, math.min(1, st.sat + (math.random() - 0.5) * 0.15))
    U.setLabel(w.trSat, string.format("SAT-LINK %s  CH 12", bar(st.sat, 6)))
    if ctx.player then
        local p = ctx.player:GetWorldPosition()
        U.setLabel(w.trGrid, string.format("GRID 10S EG %04d %04d", math.floor(p.x + 5000) % 10000, math.floor(p.y + 5000) % 10000))
        local spd = 0
        if st.lastP then spd = math.sqrt((p.x - st.lastP.x) ^ 2 + (p.y - st.lastP.y) ^ 2) / 0.25 end
        st.lastP = { x = p.x, y = p.y }
        U.setLabel(w.bl.nav, string.format("HDG %03d   SPD %02d M/S   ALT %03dM", math.floor(ctx.heading or 0), math.floor(spd + 0.5), math.floor(p.z + 0.5)))
    end
    st.locT = (st.locT or 0) - 0.25
    if st.locT <= 0 then st.locT = 2; st.sector = ctx.locText or district() end
    U.setLabel(w.bl.ao, "AO   " .. (st.sector or "NIGHT CITY"))
end

-- ---------------------------------------------------------------- lifecycle
function corp.reset()
    if U.valid(st.root) and U.valid(st.parent) then pcall(function() st.parent:RemoveChild(st.root) end) end
    if U.valid(st.over) and U.valid(st.parent) then pcall(function() st.parent:RemoveChild(st.over) end) end
    st.root, st.over, st.parent, st.built, st.visible, st.w, st.skin, st.lastDx = nil, nil, nil, false, false, {}, nil, nil
    st.nvGroup, st.nvState = nil, nil
end

-- small L-shaped corner ticks around a box; anchor TopLeft: box at x..x+w, TopRight: x is its right edge
local function ticks(prefix, anchor, x, y, w, h, color, sc)
    local arm, th = math.floor(26 * sc), math.max(3, math.floor(4 * sc))
    local tr = anchor == inkEAnchor.TopRight
    local x0 = tr and (x - w) or x
    local out = {}
    for i, c in ipairs({ { 0, 0, 1, 1 }, { 1, 0, -1, 1 }, { 0, 1, 1, -1 }, { 1, 1, -1, -1 } }) do
        local cx, cy = x0 + c[1] * w, y + c[2] * h
        local ax, ay = c[1], c[2]
        local hx = rect(prefix .. "h" .. i, anchor, arm, th, color, 0.9, tr and 1 or 0, 0)
        local vx = rect(prefix .. "v" .. i, anchor, th, arm, color, 0.9, tr and 1 or 0, 0)
        -- place each arm so it starts at the corner and runs inwards
        local hxPos = cx + (c[3] < 0 and -arm or 0)
        local vyPos = cy + (c[4] < 0 and -arm or 0)
        local hyPos = cy + (c[4] < 0 and -th or 0)
        local vxPos = cx + (c[3] < 0 and -th or 0)
        if tr then hxPos = hxPos + arm; vxPos = vxPos + th end   -- TopRight rects are placed by their right edge
        U.place(hx, hxPos, hyPos); U.place(vx, vxPos, vyPos)
        out[#out + 1] = hx; out[#out + 1] = vx
    end
    return out
end

-- helpers handed to reaper.lua
local K = { st = st, label = label, rect = rect, rot = rot, brackets = brackets, district = district, ticks = ticks }

-- what steps aside for Preem Night Vision's own readouts (its corner text and frame)
local function collectNv()
    local g, w = {}, st.w
    local function lab(l) if l then g[#g + 1] = l.t; g[#g + 1] = l.sh end end
    for k, l in pairs(w.l or {}) do if k ~= "opr" then lab(l) end end
    for _, l in pairs(w.bl or {}) do lab(l) end
    lab(w.br)
    for _, b in ipairs(w.brk or {}) do g[#g + 1] = b.h; g[#g + 1] = b.v end
    st.nvGroup = g
end

local function build(cfg, skin)
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return false end
    local parent = layer:GetVirtualWindow()
    if not U.valid(parent) then return false end
    U.removeNamed(parent, "lfCorpCam")
    U.removeNamed(parent, "lfCorpCamOver")
    -- a second canvas of the same kind, straight above the first: what a design wants to keep at full
    -- strength while it fades the rest (System Reaper's bottom line, while V is cloaked)
    local over = U.canvas("lfCorpCamOver", nil, inkEAnchor.Fill)
    over:Reparent(parent, 0)
    over:SetVisible(false)
    local root = U.canvas("lfCorpCam", nil, inkEAnchor.Fill)
    root:Reparent(parent, 0)   -- bottom of the HUD layer, like Preem Bodycam's overlay
    root:SetVisible(false)
    st.root, st.over, st.parent, st.w, st.skin = root, over, parent, {}, skin
    st.gen = (skin == "reaper") and (cfg.reaperGen or 1) or nil
    st.groups, st.titleNormal, st.titleGhost, st.onGhost, st.ng = nil, nil, nil, nil, nil
    local m = U.metrics(cfg)
    st.s, st.small, st.H = m.s, m.small, m.H
    st.t = st.t or 0
    if skin == "arasaka" then buildArasaka(cfg, m); collectNv()
    elseif skin == "reaper" then (st.gen == 2 and reaperNg or reaper).build(K, cfg, m)
    else buildMilitech(cfg, m); collectNv() end
    st.built = true
    return true
end

function corp.hide()
    if st.visible and U.valid(st.root) then
        st.root:SetVisible(false)
        if U.valid(st.over) then st.over:SetVisible(false) end
    end
    st.visible = false
end

-- ctx: { player, blips, corp = tracked list, situ = situation records, factions, harvest, combat, nv,
--        locText, heading, trDx, trHidden, log }
function corp.update(cfg, dt, skin, ctx)
    if not st.built or not U.valid(st.root) or st.skin ~= skin or (skin == "reaper" and st.gen ~= (cfg.reaperGen or 1)) then
        corp.reset()
        if not build(cfg, skin) then return end
    end
    if not st.visible then
        st.root:SetVisible(true)
        if U.valid(st.over) then st.over:SetVisible(true) end
        st.visible = true
    end
    st.t = st.t + dt
    local nvOn = ctx.nv == true
    if st.nvState ~= nvOn and st.nvGroup then
        st.nvState = nvOn
        for _, x in ipairs(st.nvGroup) do pcall(function() x:SetVisible(not nvOn) end) end
    end
    if skin == "arasaka" then updateArasaka(cfg, dt, ctx)
    elseif skin == "reaper" then (st.gen == 2 and reaperNg or reaper).update(K, cfg, dt, ctx)
    else updateMilitech(cfg, dt, ctx) end
end

return corp
