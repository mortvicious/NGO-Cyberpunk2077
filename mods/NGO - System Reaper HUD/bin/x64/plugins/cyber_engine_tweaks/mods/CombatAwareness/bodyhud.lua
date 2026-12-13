-- Bodycam equipment + RAM panel (CombatAwareness), bottom-right above Preem Bodycam's battery line.
--   /\_/\__ ECG trace __   VITALS   (health, no numbers: see the vitals section)
--   RAM  [segmented bar]  6/8
--   > LEXINGTON          (drawn weapon, bright)
--     AJAX
--     MANTIS BLADES
--   MAG 12 | 48
--   GRN 2   MED 3
-- Values are read 4x a second; the widgets are built once and only updated.

local U = require("inkutil")
local emblem = require("emblem")
local hud = {}

local MAX_SEG = 24
local ECG_N = 36
local st = { root = nil, parent = nil, built = false, visible = false, w = {}, readT = 1, data = nil }
local PSM = {}   -- player state numbers, looked up once

local function itemName(id)
    local ok, n = pcall(function() return Game.GetLocalizedTextByKey(TweakDB:GetRecord(id.id):DisplayName()) end)
    if ok and n and n ~= "" then return n end
    local ok2, raw = pcall(function() return TDBID.ToStringDEBUG(id.id) end)
    return ok2 and (raw:gsub("^Items%.", ""):gsub("_", " ")) or "?"
end

local function sameItem(a, b)
    local ok, eq = pcall(function() return a.id.hash == b.id.hash and a.rngSeed == b.rngSeed end)
    return ok and eq
end

local function pool(player, poolType, max)
    local sps = Game.GetStatPoolsSystem()
    local id = player:GetEntityID()
    local ok, v = pcall(function()
        if max then return sps:GetStatPoolMaxPointValue(id, poolType) end
        return sps:GetStatPoolValue(id, poolType, false)
    end)
    return ok and v or nil
end

local function read(player)
    local d = { weapons = {}, active = nil }
    local es = Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
    local activeId
    pcall(function()
        local w = player:GetActiveWeapon()
        if w then activeId = w:GetItemID(); d.activeObj = w end
    end)
    for i = 0, 2 do
        local ok, id = pcall(function() return es:GetItemInEquipSlot(player, gamedataEquipmentArea.Weapon, i) end)
        if ok and id and ItemID.IsValid(id) then
            local name = itemName(id)
            if #name > 22 then name = name:sub(1, 21) .. "." end
            table.insert(d.weapons, { name = name, active = activeId ~= nil and sameItem(id, activeId) })
        end
    end
    if d.activeObj then
        pcall(function() d.mag = WeaponObject.GetMagazineAmmoCount(d.activeObj) end)
        pcall(function()
            local ammo = WeaponObject.GetAmmoType(d.activeObj)
            if ammo and ItemID.IsValid(ammo) then d.reserve = Game.GetTransactionSystem():GetItemQuantity(player, ammo) end
        end)
    end
    d.ram = pool(player, gamedataStatPoolType.Memory, false)
    d.ramMax = pool(player, gamedataStatPoolType.Memory, true)
    d.grn = pool(player, gamedataStatPoolType.GrenadesCharges, false)
    d.med = pool(player, gamedataStatPoolType.HealingItemsCharges, false)
    local hp = pool(player, gamedataStatPoolType.Health, false)
    local hpMax = pool(player, gamedataStatPoolType.Health, true)
    d.hp = (hp and hpMax and hpMax > 0) and math.max(0, math.min(1, hp / hpMax)) or 1
    -- what the heart trace reacts to besides health: sprinting and being in a fight
    pcall(function()
        local defs = Game.GetAllBlackboardDefs().PlayerStateMachine
        local bb = Game.GetBlackboardSystem():GetLocalInstanced(player:GetEntityID(), defs)
        if not PSM.sprint then
            PSM.sprint = EnumInt(gamePSMDetailedLocomotionStates.Sprint)
            PSM.crouchSprint = EnumInt(gamePSMDetailedLocomotionStates.CrouchSprint)
            PSM.combat = EnumInt(gamePSMCombat.InCombat)
        end
        local loco = bb:GetInt(defs.LocomotionDetailed)
        d.sprint = loco == PSM.sprint or loco == PSM.crouchSprint
        d.combat = bb:GetInt(defs.Combat) == PSM.combat
    end)
    return d
end

-- ---------------------------------------------------------------- build
function hud.reset()
    if U.valid(st.root) and U.valid(st.parent) then pcall(function() st.parent:RemoveChild(st.root) end) end
    st.root, st.parent, st.built, st.visible, st.w, st.ecg, st.brain = nil, nil, false, false, {}, nil, nil
end

local function build(cfg)
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return false end
    local parent = layer:GetVirtualWindow()
    if not U.valid(parent) then return false end
    local pal = U.palette(cfg)
    local m = U.metrics(cfg)
    local k = cfg.panelScale or 1.0
    local s = m.s * k
    U.removeNamed(parent, "lfBodycamPanel")   -- leftovers from a CET reload
    local root = U.canvas("lfBodycamPanel", nil, inkEAnchor.Fill)
    root:Reparent(parent, 0)
    root:SetVisible(false)
    root:SetOpacity(cfg.panelOpacity or 0.85)
    st.root, st.parent, st.pal, st.s = root, parent, pal, s

    -- Preem Bodycam's edge inset (raw pixels), stacked above its bottom-right line (UPLINK / battery):
    -- that line sits at -IY with its own text height, so start one bodycam line gap above it
    local x = -m.IX
    local y0 = -(m.IY + m.gap + math.floor(cfg.panelLift or 20))
    local gap = math.floor(m.gap * k)
    local small = math.floor(m.small * k)
    local w = {}
    -- bottom up: charges, magazine, weapons x3, RAM
    w.charges = U.label("lfp_chg", root, inkEAnchor.BottomRight, small, pal.dim, 1, 1, "right")
    U.placeLabel(w.charges, x, y0)
    w.mag = U.label("lfp_mag", root, inkEAnchor.BottomRight, small, pal.main, 1, 1, "right")
    U.placeLabel(w.mag, x, y0 - gap)
    w.wpn = {}
    for i = 1, 3 do
        w.wpn[i] = U.label("lfp_w" .. i, root, inkEAnchor.BottomRight, small, pal.dim, 1, 1, "right")
        U.placeLabel(w.wpn[i], x, y0 - gap * (1 + (4 - i)))
    end
    local ramY = y0 - gap * 5 - math.floor(6 * s)
    w.ramText = U.label("lfp_ramt", root, inkEAnchor.BottomRight, small, pal.main, 1, 1, "right")
    U.placeLabel(w.ramText, x, ramY)
    -- segmented bar left of the RAM numbers
    w.seg = {}
    local segW, segH, segGap = math.floor(14 * s), math.floor(22 * s), math.floor(5 * s)
    st.segX0 = x - math.floor(small * 6.2)  -- right end of the bar (room for "RAM 10/10")
    st.segY = ramY - math.floor(4 * s)
    st.segW, st.segGap = segW, segGap
    for i = 1, MAX_SEG do
        local r = U.rect("lfp_s" .. i, root, inkEAnchor.BottomRight, segW, segH, pal.faint, 0.9, 1, 1)
        U.show(r, false)
        w.seg[i] = r
    end
    -- vitals: a scrolling ECG trace above the RAM line, its right end lined up with the RAM bar
    local vitY = ramY - math.floor(gap * 1.6)
    w.vit = U.label("lfp_vit", root, inkEAnchor.BottomRight, small, pal.main, 1, 1, "right")
    U.placeLabel(w.vit, x, vitY)
    U.setLabel(w.vit, "VITALS")
    local e = {
        cols = {}, buf = {}, acc = 0, phase = 0, h = 1, fz = 0, irr = 0, drop = 0, blinkT = 0, colorKey = nil,
        ex = 0, breath = math.random(), gain = 1, tw = 1, wob = 0, flash = 0, pvc = false, skip = false,
        x0 = st.segX0, base = vitY - math.floor(small * 0.55), amp = math.floor(small * 0.95),
        step = math.max(3, math.floor(7 * s)), thick = math.max(2, math.floor(3 * s)),
    }
    -- beat lamp: a small diamond right of the trace that flares with every beat
    local lampS = math.max(6, math.floor(11 * s))
    e.lamp = U.rect("lfp_lamp", root, inkEAnchor.BottomRight, lampS, lampS, pal.main, 0.2, 0.5, 0.5)
    U.place(e.lamp, e.x0 + math.floor(14 * s), e.base)
    pcall(function() e.lamp:SetRotation(45) end)
    for i = 1, ECG_N do
        local r = U.rect("lfp_e" .. i, root, inkEAnchor.BottomRight, math.max(2, math.floor(5 * s)), e.thick, pal.main, 1, 1, 0.5)
        -- older samples fade out to the left, the newest one is brightest
        r:SetOpacity(0.15 + 0.85 * (i / ECG_N) ^ 1.6)
        U.place(r, e.x0 - (ECG_N - i) * e.step, e.base)
        e.cols[i] = r
        e.buf[i] = 0
    end
    st.ecg = e
    -- RAM as a brain stem that fills (a glyph from System Reaper's icon texture, emblem.lua), left of the
    -- heart trace and the RAM bar, about three lines tall. Not built while that texture is not loaded.
    st.brain = nil
    if cfg.ramBrain ~= false and emblem.available() then
        local gp = emblem.glyphs.brain
        local hgt = math.floor(gap * 2.9)
        -- the panel's own colours, as the RAM bar beside it: what is there in the text colour, the rest faint
        local g = emblem.build("lfp_brain", root, "brain", { base = pal.faint, hot = pal.main, glow = pal.main, baseA = 0.6,
            anchor = inkEAnchor.BottomRight })
        if g then
            st.brain = { g = g, disp = hgt / gp.h, size = hgt, cy = ramY + math.floor(4 * s) - math.floor(hgt / 2),
                ecgW = ECG_N * e.step, level = 0, target = 0, flash = 0, op = {}, acc = 0, busy = false, s = s }
            for _, r in ipairs(emblem.roots(g)) do U.show(r, false) end
        end
    end
    st.w, st.built = w, true
    return true
end

-- ---------------------------------------------------------------- RAM brain
-- The stem fills first, then the brain: 16 bands, lit from the bottom up to the share of RAM V has.
-- It only moves when something happens: the level slides to its new place, RAM spent makes it flash in
-- the warning colour and tear for a third of a second, a whole unit coming back makes it pulse, and with
-- less than a quarter left its halo blinks red (one change per read, 4 times a second).
local function brainFlash(b, color, tear)
    if b.glowC ~= color then
        b.glowC = color
        pcall(function() b.g.glow:SetTintColor(U.color(color)) end)
    end
    b.flash, b.tearT, b.busy = 1, tear and 0.3 or nil, true
end

local function brainSet(b, ram, ramMax, cur, max, pal)
    local g = b.g
    if b.max ~= max then
        -- left of whichever is longer, the heart trace or the RAM bar
        b.max = max
        local right = st.segX0 - math.max(b.ecgW, max * (st.segW + st.segGap)) - math.floor(22 * b.s)
        emblem.place(g, right - math.floor(b.size / 2), b.cy, b.disp)
        for _, r in ipairs(emblem.roots(g)) do U.show(r, true) end
    end
    local frac = math.max(0, math.min(1, ram / ramMax))
    local target = frac * g.k
    if b.units then
        if cur < b.units then brainFlash(b, pal.threat, true)          -- spent
        elseif cur > b.units then brainFlash(b, pal.main, false) end   -- a unit is back
    end
    if target ~= b.target then b.target, b.busy = target, true end
    b.units = cur
    local low = frac < 0.25
    if low and b.flash <= 0 then
        b.blink = not b.blink
        if b.glowC ~= pal.threat then b.glowC = pal.threat; pcall(function() g.glow:SetTintColor(U.color(pal.threat)) end) end
        g.glow:SetOpacity(b.blink and 0.45 or 0.12)
    elseif not low and b.low and b.flash <= 0 then
        g.glow:SetOpacity(0)
    end
    b.low = low
end

local function brainTick(dt)
    local b = st.brain
    if not b or not b.busy then return end
    b.acc = b.acc + dt
    if b.acc < 0.033 then return end
    local step = math.min(0.1, b.acc)
    b.acc = 0
    local g = b.g
    local diff = b.target - b.level
    if math.abs(diff) < 0.02 then b.level = b.target else b.level = b.level + diff * math.min(1, step * 7) end
    for i = 1, g.k do
        -- band 1 is the top: the level rises from the bottom
        local a = math.floor(math.max(0, math.min(1, b.level - (g.k - i))) * 0.95 * 20 + 0.5) / 20
        if b.op[i] ~= a then b.op[i] = a; g.hot[i]:SetOpacity(a) end
    end
    if b.flash > 0 then
        b.flash = math.max(0, b.flash - step * 1.7)
        if b.tearT then
            b.tearT = b.tearT - step
            if b.tearT <= 0 then
                b.tearT = nil
                emblem.mend(g)
            else
                for i = 1, g.k do
                    emblem.tear(g, i, (math.random() < 0.25) and math.floor((math.random() - 0.5) * g.w * 0.2) or 0)
                end
            end
        end
        g.glow:SetOpacity((b.low and 0.12 or 0) + 0.85 * b.flash)
        emblem.pose(g, 1 + 0.07 * b.flash)
    end
    if b.level == b.target and b.flash <= 0 then
        b.busy = false
        emblem.mend(g)
        emblem.pose(g, 1)
    end
end

-- ---------------------------------------------------------------- vitals (ECG)
-- No numbers on purpose: health is smoothed (damage shows up with a lag), blurred by a slow random
-- drift, and only shown through how the heart trace behaves:
--   healthy  - slow, regular, tall clean beats, palette colour
--   hurt     - faster, slightly irregular, noisier, amber
--   critical - racing, arrhythmic, weak and ragged beats, red, label flickers, brief flatline dropouts
local TICK = 1 / 30
local AMBER = { 1.00, 0.72, 0.25 }

local function bump(t, c, w, a)
    local d = (t - c) / w
    return a * math.exp(-d * d)
end

-- It is alive rather than a loop: every beat has its own strength and T wave, the rate rides V's
-- breathing (a little faster breathing in, slower out) and the whole trace sways with it, now and then an
-- extra beat lands early and is followed by a pause, and there is always a trace of muscle noise.
-- Exertion: sprinting pushes the pulse up over a couple of seconds (and it comes back down slowly), a
-- fight keeps it a little raised, and the trace leans towards warm orange-yellow the harder V runs.
local SPRINT = { 1.00, 0.66, 0.20 }

-- one heartbeat, t in [0, 1): P wave, QRS spike, T wave (tw scales the T wave).
-- An extra beat (pvc) has no P wave, a wide tall spike and a deep slow dip after it.
local function wave(t, tw, pvc)
    if pvc then
        return bump(t, 0.30, 0.034, 1.22) - bump(t, 0.43, 0.060, 0.48)
    end
    return bump(t, 0.12, 0.035, 0.12) - bump(t, 0.27, 0.012, 0.15) + bump(t, 0.30, 0.014, 1.0)
        - bump(t, 0.33, 0.014, 0.30) + bump(t, 0.55, 0.060, 0.26 * tw)
end

-- peak-preserving sample over one tick (the QRS spike is narrower than a tick at higher rates)
local function sample(p0, dp, tw, pvc)
    local best = 0
    for k = 0, 3 do
        local v = wave((p0 + dp * k / 3) % 1, tw, pvc)
        if math.abs(v) > math.abs(best) then best = v end
    end
    return best
end

local function ecgStep(e, hpFrac, sprint, combat)
    local rnd = math.random
    e.h = e.h + (hpFrac - e.h) * 0.035                       -- ~1 s lag behind real health
    e.fz = math.max(-0.09, math.min(0.09, e.fz + (rnd() - 0.5) * 0.02))
    local h = math.max(0, math.min(1, e.h + e.fz))
    local hurt = 1 - h
    -- exertion 0..1: up in about 2 s of sprinting, down in about 8 s; a fight holds it at a quarter
    local goal = sprint and 1 or (combat and 0.28 or 0)
    e.ex = e.ex + (goal - e.ex) * ((goal > e.ex) and 0.017 or 0.0042)
    -- breathing: faster when running or hurt; it tugs the heart rate and sways the baseline
    e.breath = (e.breath + TICK * (0.21 + 0.5 * e.ex + 0.3 * hurt)) % 1
    local br = math.sin(e.breath * 6.2832)
    local bpm = (62 + hurt ^ 1.2 * 96 + e.ex * 58) * (1 + 0.07 * br * (1 - 0.6 * e.ex)) * (1 + e.wob)
    local dp = TICK * bpm / 60 / (1 + e.irr)
    local p0 = e.phase
    e.phase = e.phase + dp
    if p0 < 0.30 and e.phase >= 0.30 then e.flash = 1 end     -- the spike: the lamp flares
    if e.phase >= 1 then
        -- a new beat: its own timing, strength and T wave
        e.phase = e.phase - 1
        local spread = h < 0.35 and 0.55 or (h < 0.65 and 0.15 or 0.06)
        e.irr = (rnd() - 0.5) * spread
        e.gain = 0.86 + rnd() * 0.28
        e.tw = 0.7 + rnd() * 0.6
        e.wob = (rnd() - 0.5) * 0.05
        e.pvc = false
        if e.skip then
            e.skip = false
            e.irr = 0.42                                      -- the pause after an extra beat
        elseif rnd() < (0.012 + hurt * 0.05 + e.ex * 0.01) then
            e.pvc, e.skip = true, true                        -- an extra beat, early
            e.irr = -0.3
        end
        if h < 0.2 and rnd() < 0.18 then e.drop = 0.35 + rnd() * 0.5 end
    end
    e.flash = e.flash * 0.78
    local v
    if e.drop > 0 then
        e.drop = e.drop - TICK
        v = (rnd() - 0.5) * 0.04
    else
        v = (0.5 + 0.5 * h) * e.gain * sample(p0, dp, e.tw, e.pvc)
            + 0.05 * br * (1 + e.ex)                                          -- baseline sway
            + (rnd() - 0.5) * (0.03 + hurt * hurt * 0.35 + e.ex * 0.07)       -- muscle noise
    end
    table.remove(e.buf, 1)
    e.buf[#e.buf + 1] = v
    return h
end

local function mix(a, b, k)
    return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end

local function ecgDraw(e)
    for i = 1, ECG_N do
        local a = e.buf[i - 1] or e.buf[i]
        local b = e.buf[i]
        local ya, yb = e.base - a * e.amp, e.base - b * e.amp
        local r = e.cols[i]
        -- each column is a vertical segment joining the previous sample to this one: a continuous trace
        U.size(r, math.max(2, math.floor(e.step * 0.75)), math.abs(ya - yb) + e.thick)
        U.place(r, e.x0 - (ECG_N - i) * e.step, (ya + yb) / 2)
    end
end

local function ecgUpdate(dt, hpFrac, sprint, combat)
    local e = st.ecg
    if not e then return end
    e.acc = e.acc + dt
    local h, n = nil, 0
    while e.acc >= TICK and n < 4 do
        e.acc = e.acc - TICK
        h = ecgStep(e, hpFrac, sprint, combat)
        n = n + 1
    end
    if e.acc > TICK then e.acc = 0 end
    if n == 0 then return end
    ecgDraw(e)
    -- colour: health first (amber hurt, red critical); while healthy it warms up with exertion, in a few
    -- steps so the 36 pieces are only re-tinted when the step changes
    local pal = st.pal
    local key, color
    if h <= 0.3 then key, color = "t", pal.threat
    elseif h <= 0.62 then key, color = "a", AMBER
    else
        local q = math.floor(e.ex * 6 + 0.5)
        key = "m" .. q
        color = q > 0 and mix(pal.main, SPRINT, 0.85 * q / 6) or pal.main
    end
    if key ~= e.colorKey then
        e.colorKey = key
        local c = U.color(color)
        for _, r in ipairs(e.cols) do pcall(function() r:SetTintColor(c) end) end
        pcall(function() e.lamp:SetTintColor(c) end)
        U.tintLabel(st.w.vit, color)
    end
    -- the lamp flares on every beat; the label breathes with it, and flickers when it's bad
    e.lamp:SetOpacity(e.drop > 0 and 0.08 or (0.16 + 0.84 * e.flash))
    e.blinkT = e.blinkT + TICK * n
    local a = 0.8 + 0.2 * e.flash
    if h < 0.3 then a = (math.floor(e.blinkT * 3) % 2 == 0) and 1 or 0.35 end
    if e.drop > 0 then a = 0.2 + math.random() * 0.3 end
    st.w.vit.t:SetOpacity(a); st.w.vit.sh:SetOpacity(0.75 * a)
end

-- ---------------------------------------------------------------- update
function hud.hide()
    if st.visible and U.valid(st.root) then st.root:SetVisible(false) end
    st.visible = false
end

function hud.update(cfg, dt, player)
    if not st.built or not U.valid(st.root) then
        hud.reset()
        if not build(cfg) then return end
    end
    if not st.visible then st.root:SetVisible(true); st.visible = true end
    ecgUpdate(dt, st.data and st.data.hp or 1, st.data and st.data.sprint, st.data and st.data.combat)
    brainTick(dt)   -- nothing unless the RAM brain is in the middle of a change
    st.readT = st.readT + dt
    if st.readT < 0.25 and st.data then return end
    st.readT = 0
    local d = read(player)
    st.data = d
    local w, pal = st.w, st.pal

    -- weapons: drawn one bright with a marker
    for i = 1, 3 do
        local wp = d.weapons[i]
        if wp then
            U.showLabel(w.wpn[i], true)
            U.setLabel(w.wpn[i], (wp.active and "> " or "") .. wp.name)
            U.tintLabel(w.wpn[i], wp.active and pal.main or pal.dim)
        else
            U.showLabel(w.wpn[i], false)
        end
    end
    if d.mag then
        U.showLabel(w.mag, true)
        U.setLabel(w.mag, d.reserve and string.format("MAG %d | %d", d.mag, d.reserve) or string.format("MAG %d", d.mag))
    else
        U.showLabel(w.mag, false)
    end
    local parts = {}
    if d.grn then parts[#parts + 1] = string.format("GRN %d", math.floor(d.grn + 0.0001)) end
    if d.med then parts[#parts + 1] = string.format("MED %d", math.floor(d.med + 0.0001)) end
    U.setLabel(w.charges, table.concat(parts, "    "))

    -- RAM: one segment per unit (capped), lit = available
    if d.ram and d.ramMax and d.ramMax > 0 then
        local max = math.min(MAX_SEG, math.floor(d.ramMax + 0.5))
        local cur = math.floor(d.ram + 0.0001)
        U.showLabel(w.ramText, true)
        U.setLabel(w.ramText, string.format("RAM %d/%d", cur, math.floor(d.ramMax + 0.5)))
        for i = 1, MAX_SEG do
            local r = w.seg[i]
            if i <= max then
                U.show(r, true)
                -- bar grows leftwards from the RAM numbers; segment 1 is the leftmost
                local idx = max - i
                U.place(r, st.segX0 - idx * (st.segW + st.segGap), st.segY)
                local lit = i <= cur
                pcall(function() r:SetTintColor(U.color(lit and pal.main or pal.faint)) end)
                r:SetOpacity(lit and 0.95 or 0.45)
            else
                U.show(r, false)
            end
        end
        if st.brain then brainSet(st.brain, d.ram, d.ramMax, cur, max, pal) end
    else
        U.showLabel(w.ramText, false)
        for i = 1, MAX_SEG do U.show(w.seg[i], false) end
        if st.brain and st.brain.max then
            st.brain.max = nil
            for _, r in ipairs(emblem.roots(st.brain.g)) do U.show(r, false) end
        end
    end
end

return hud
