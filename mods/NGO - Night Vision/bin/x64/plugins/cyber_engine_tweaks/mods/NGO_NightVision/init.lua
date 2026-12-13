-- NGO - Night Vision: the overlay (CET Lua, ink widgets on the HUD layer). Design notes: Night Vision - design\
-- DESIGN.md; how it talks to the script half: Night Vision - design\CONTRACT.md.
--
-- What it draws is what only enhanced optics can know: who has a line on V (and who is merely aware), how visible V
-- is in the dark, where shots came from, and in thermal the heat that gives away chrome, a cloak, a hot barrel, a
-- bleeding body. Two designs (Reaper: System Reaper HUD's language; Classic: the game's Kiroshi optics UI) in two
-- palettes (Reaper bone / crimson; Night City, the game HUD's colours), each with a night and a thermal variant.
--
-- Data: NGONightVision.NGONVSystem's State() / Targets() / Events() - strings only, read 15 times a second (the
-- system is asked for again at every read; nothing the game owns is kept). Everything is drawn from those strings.
-- No system (the script half is not installed or not compiled): nothing is drawn, one line in the log.
-- Settings live in the script half's Mod Settings page (design, palette, opacity, scanlines, grain, readouts, text
-- size arrive in State()); "follow System Reaper HUD" asks GetMod("CombatAwareness").
-- Hidden while the script half says off (it switches off in menus, scenes and photo mode), removed when the session
-- ends (no player) and on CET's reload / shutdown. Log: night_vision.log in this folder, a few lines per session.

local P = require("nv_parse")
local I = require("nv_ink")
local PAL = require("nv_palette")
local CM = require("nv_common")
local MODES = require("nv_modes")
local DESIGNS = { [0] = require("nv_reaper"), [1] = require("nv_classic") }

local SYSTEM = "NGONightVision.NGONVSystem"
local READ_EVERY = 1 / 15
local UI_EVERY = 0.5        -- the look settings change rarely
local UI_RETRY = 5          -- Ui() not there yet: asked again this often
local LOG = "night_vision.log"
local LOG_MAX = 300

local M = { version = "2026-12-13" }
local S = {
    built = false, K = nil, key = nil, readT = 1, caT = 99, ca = nil, st = nil, view = nil,
    slots = CM.newSlots(), shots = {}, glitch = CM.newGlitch(), gain = CM.newGain(), t = 0, errors = 0,
    said = {}, logN = 0, lastMode = -1, missing = false, reads = 0,
    ui = P.ui(nil), uiT = 99, uiOk = nil, lastPhase = 0, moment = CM.newMoment(), offline = false,
    details = {}, detailsOk = nil, detailsFailT = 0,
}
M.state = S

-- ---------------------------------------------------------------- log: short, one line per thing worth knowing
local function log(line)
    if S.logN >= LOG_MAX then return end
    S.logN = S.logN + 1
    local f = io.open(LOG, "a")
    if f then
        f:write(os.date("%Y-%m-%d %H:%M:%S") .. "  " .. (S.logN == LOG_MAX and "(log full for this session) " or "") .. line .. "\n")
        f:close()
    end
end
local function once(key, line) if not S.said[key] then S.said[key] = true; log(line) end end
M.log = log

-- ---------------------------------------------------------------- System Reaper HUD: its design and palette
-- Asked every 2 s. Accepted answers: m.style() -> corpSkin, reaperPalette (numbers), or the fields m.corpSkin /
-- m.reaperPalette. Anything else (today: it returns nothing) = "not answered".
local function readCA()
    local ok, m = pcall(GetMod, "CombatAwareness")
    if not ok or type(m) ~= "table" then return nil end
    local skin, pal
    if type(m.style) == "function" then
        local ok2, a, b = pcall(m.style)
        if ok2 then skin, pal = tonumber(a), tonumber(b) end
    end
    skin = skin or tonumber(m.corpSkin)
    pal = pal or tonumber(m.reaperPalette)
    if skin == nil and pal == nil then return nil end
    return { skin = skin, palette = pal }
end

-- ---------------------------------------------------------------- building and removing the widgets
local function hudWindow()
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return nil end
    local vw = layer:GetVirtualWindow()
    return I.valid(vw) and vw or nil
end

local function teardown(why)
    local K = S.K
    if K and I.valid(K.root) and I.valid(K.parent) then pcall(function() K.parent:RemoveChild(K.root) end) end
    S.K, S.built, S.key = nil, false, nil
    S.slots, S.shots, S.glitch, S.gain = CM.newSlots(), {}, CM.newGlitch(), CM.newGain()
    I.resetCache()
    if why then log("overlay removed: " .. why) end
end

local function metrics(st)
    local W, H = I.viewport()
    local s = (H / 1440) * (st.textScale or 1)
    return W, H, s, { cap = math.floor(19 * s), sm = math.floor(25 * s), big = math.floor(34 * s) }
end

-- variant 1 = the palette's night roles, 2 = its thermal (cold instrument) roles
local function build(st, design, palette, variant, entry)
    local parent = hudWindow()
    if not parent then return false end
    I.removeNamed(parent, "ngonv_root")             -- leftovers of a CET reload
    I.resetCache()
    local K = { parent = parent, design = design, palette = palette }
    K.W, K.H, K.s, K.sz = metrics(st)
    local game = palette == 1 and PAL.hudPainter() or nil
    local src
    K.C, src = PAL.roles(palette, variant, game, S.ui.c)
    if S.ui.custom and palette ~= 2 then K.C, src = PAL.override(K.C, S.ui.c, src) end   -- "own overlay colour"
    K.C.accent = PAL.accent(palette, entry, K.C, S.ui.c)      -- the mode's own colour
    K.root = I.canvas("ngonv_root", nil)
    K.root:Reparent(parent, 0)                      -- under the game's HUD: its parts stay readable over our surface
    K.root:SetVisible(false)
    CM.buildFx(K)                                   -- scanlines, scintillation, tear, flashes
    K.marks = I.canvas("ngonv_marks", K.root)
    K.layer = I.canvas("ngonv_layer", K.root)        -- the mode's own marks (modes 3-7)
    K.ui = I.canvas("ngonv_ui", K.root)
    K.boot = I.canvas("ngonv_boot", K.root)
    K.sw = I.canvas("ngonv_switch", K.root)
    K.pw = I.canvas("ngonv_power", K.root)
    K.slots = S.slots
    DESIGNS[design].build(K)
    if entry.layer then entry.layer.build(K); K.layerOf = entry.key end
    S.K, S.built = K, true
    log(string.format("overlay built: %s design, %s, %s colours, %dx%d, text %.2f, marks x%.2f", design == 0 and "Reaper" or "Classic",
        src, entry.name .. (variant == 2 and ", thermal" or ", night"), K.W, K.H, st.textScale or 1, S.ui.markSize))
    return true
end

local function hide()
    local K = S.K
    if K and I.valid(K.root) then I.show(K.root, false) end
end

-- ---------------------------------------------------------------- reading the script half (strings only)
-- Ui(): the look settings; optional - until the script half has it, every setting keeps its default
local function readUi(sys, dt)
    S.uiT = S.uiT + dt
    if S.uiT < ((S.uiOk == false) and UI_RETRY or UI_EVERY) then return end
    S.uiT = 0
    local ok, str = pcall(function() return sys:Ui() end)
    if not ok or type(str) ~= "string" then
        if S.uiOk ~= false then log("Ui() is not there (yet): colours, element switches and levels stay at their defaults") end
        S.uiOk = false
        return
    end
    if S.uiOk == false then log("Ui() found") end
    S.uiOk = true
    S.ui = P.ui(str)
    for _, k in ipairs(S.ui.unknown) do once("ui:" .. k, "Ui(): key " .. k .. " is not known here") end
end

-- the mode drawn: during a switch the mode coming (when said), else the mode
local function drawnMode(st)
    if st.phase == 4 and st.toMode and st.toMode >= 0 then return st.toMode end
    return st.mode
end

-- an optional getter (Links, Sounds): its parsed lines, or nil when the script half does not have it (said once)
local function optional(sys, name, parse)
    local ok, str = pcall(function() return sys[name](sys) end)
    if ok and type(str) == "string" then return parse(str) end
    once("missing:" .. name, name .. "() is not there: the mode draws without it")
    return nil
end

-- Echo: a sound from Sounds() as a target of kind S (its loudness fades over 4 s of age)
local function soundTarget(x)
    local lvl = x.loud * math.max(0.2, 1 - x.age / 4)
    return { id = "s" .. x.id, kind = "S", x = x.x, y = x.y, dist = x.dist, heat = 0, flagStr = "", flags = {}, name = "",
             bearing = x.bearing, info = { map = { snd = x.kind, lvl = tostring(lvl) }, order = { "snd", "lvl" } },
             onScreen = x.x >= 0 and x.x <= 1 and x.y >= 0 and x.y <= 1 }
end

local function readSystem()
    local sys = Game.GetScriptableSystemsContainer():Get(SYSTEM)
    if sys == nil then
        if not S.missing then S.missing = true; log("no " .. SYSTEM .. " - the script half is not installed or did not compile; nothing is drawn") end
        return nil
    end
    if S.missing then S.missing = false; log(SYSTEM .. " found") end
    local stStr = sys:State()
    local st, why = P.state(stStr)
    if not st then once("state:" .. tostring(why), "State() could not be read (" .. tostring(why) .. "): " .. tostring(stStr):sub(1, 120)); return nil end
    readUi(sys, READ_EVERY)
    -- a Ui() that says powerMin / powerOn=0 wins over State() (State() carries both today)
    if S.ui.powerMinSent then st.powerMin = S.ui.powerMin end
    if not S.ui.powerOn then st.power = -1 end
    if st.flags.E then once("flagE", "State() says the look effects are missing (flag E) - the overlay still draws") end
    local targets, events = {}, {}
    local entry = MODES.get(drawnMode(st))
    if st.phase ~= 0 and not entry.plain then
        local bad
        targets, bad = P.targets(sys:Targets())
        if bad > 0 then once("targets", "Targets(): " .. bad .. " line(s) skipped (expected id|kind|x|y|dist|heat|flags|name)") end
        events = P.events(sys:Events())
        S.links = entry.links and optional(sys, "Links", P.links) or nil
        -- Echo: sound sources come in Targets() as kind S; Sounds() stands in only when Targets() has none
        if entry.sounds then
            local any = false
            for _, t in ipairs(targets) do if t.kind == "S" then any = true; break end end
            local snd = (not any) and optional(sys, "Sounds", P.sounds) or nil
            if snd then for _, x in ipairs(snd) do targets[#targets + 1] = soundTarget(x) end end
        end
        for _, e in ipairs(events) do
            if e.kind ~= "SHOT" and e.kind ~= "HIT" and not (entry.events and entry.events[e.kind]) then once("ev:" .. e.kind, "Events(): kind " .. e.kind .. " is not drawn") end
        end
    end
    return st, targets, events
end

-- Details(id): Deep scan's window data, strings only; each window target asked twice a second, others forgotten
local function readDetails(windows)
    local sys = Game.GetScriptableSystemsContainer():Get(SYSTEM)
    if not sys then return end
    local keepIds = {}
    for _, t in ipairs(windows) do
        keepIds[t.id] = true
        local d = S.details[t.id]
        if (not d or S.t - d.t >= 0.5) and (S.detailsOk ~= false or S.t - S.detailsFailT >= UI_RETRY) then
            local ok, str = pcall(function() return sys:Details(t.id) end)
            if ok and type(str) == "string" then
                if S.detailsOk == false then log("Details() found") end
                S.detailsOk = true
                S.details[t.id] = { t = S.t, rows = P.details(str) }
            else
                if S.detailsOk ~= false then log("Details() is not there (yet): Deep scan's windows show what Targets() says") end
                S.detailsOk, S.detailsFailT = false, S.t
            end
        end
    end
    for id in pairs(S.details) do if not keepIds[id] then S.details[id] = nil end end
end

-- the script half wants to know what "follow System Reaper HUD" resolved to (Tell(design, palette)); said on change
local function tell(design, palette)
    local key = design .. "|" .. palette
    if S.told == key then return end
    S.told = key
    local sys = Game.GetScriptableSystemsContainer():Get(SYSTEM)
    -- palette here: 0 Reaper / 1 Night City / 2 custom (built on Reaper's) -> the script half knows 0 / 1
    if sys then pcall(function() sys:Tell(design, palette == 1 and 1 or 0) end) end
end

local function noteMode(st, dm, entry, active)
    local modeNow = active and dm or -2
    if modeNow == S.lastMode then return end
    S.lastMode = modeNow
    if not active then log("optics off"); return end
    log("mode " .. dm .. ": " .. entry.name .. (st.phase == 4 and " (switching)" or ""))
    if entry.unknown then once("mode" .. dm, "mode " .. dm .. " has no entry in nv_modes.lua - a safe fallback is drawn (marks as in night, its number as its name)") end
end

local function onRead(dt)
    local st, targets, events = readSystem()
    S.st = st
    if not st then return end
    S.reads = S.reads + 1
    local dm = drawnMode(st)
    local entry = MODES.get(dm)
    local active = st.phase ~= 0 and (dm ~= 0 or st.phase == 4)
    noteMode(st, dm, entry, active)
    -- a switch starting tears the picture, so does coming back from a menu (U) (glitch switch permitting)
    if st.phase == 4 and S.lastPhase ~= 4 and S.ui.e.glitch then S.glitch.tear = math.max(S.glitch.tear, 0.3) end
    if st.flags.U and not S.wasU and S.ui.e.glitch then S.glitch.tear = math.max(S.glitch.tear, 0.2) end
    S.wasU = st.flags.U
    S.lastPhase = st.phase
    -- power: refused key (R) / drained out (D) start their moment; while locked, or during a moment, the charge
    -- is drawn with the optic off
    if CM.momentEdge(S.moment, st.flags, S.glitch, S.ui.e.glitch) then
        local k = S.moment.kind
        log(k == "D" and string.format("drained out at %d - back to normal vision", math.floor(math.max(0, st.power)))
            or (k == "K" and "key refused: no cybereyes installed")
            or string.format("key refused: charging %d/100, needs %d", math.floor(math.max(0, st.power)), math.floor(st.powerMin)))
    end
    local locked = st.power >= 0 and st.powerState == 2
    S.offline = not active and (locked or S.moment.kind ~= nil) and (st.power >= 0 or S.moment.kind == "K")
    if not active and not S.offline then return end
    if not active then entry = MODES.get(0) end
    S.caT = S.caT + READ_EVERY
    if S.caT >= 2 then S.caT = 0; S.ca = readCA() end
    local design, palette, unanswered = P.resolve(st.design, st.palette, S.ca)
    if unanswered then once("ca", "follow System Reaper HUD: it does not answer (CONTRACT.md, Requests) - Reaper design / Reaper palette used") end
    tell(design, palette)
    S.design, S.palette, S.entry = design, palette, entry
    local variant = entry.coldUI and 2 or 1
    local W, H = I.viewport()
    -- night and thermal share their widgets (the colours differ by variant); every other mode has its own
    local key = table.concat({ design, palette, variant, W, H, string.format("%.2f", st.textScale), S.ui.colourKey,
        entry.layer and entry.key or "-" }, "|")
    if key ~= S.key or not S.built or not I.valid(S.K.root) then
        teardown(nil)
        if not build(st, design, palette, variant, entry) then return end
        S.key = key
    end
    S.view = CM.view(st, targets, S.K.W, S.K.H, S.ui.e, entry)
    CM.assign(S.slots, S.view.marks)
    CM.addEvents(S.shots, events)
    if entry.layer and entry.layer.onEvents and S.K.layerOf == entry.key then entry.layer.onEvents(S.K, events) end
    if entry.pick then
        S.view.windows = entry.pick(S.view, st, S.ui)
        readDetails(S.view.windows)
    end
end

-- ---------------------------------------------------------------- every frame
local NO_FLAGS = {}

-- the mode's own layer (modes 3-7): only when the widgets built are this mode's
local function drawLayer(K, V, entry, dt)
    local on = not V.offline and entry.layer ~= nil and K.layerOf == entry.key
    I.show(K.layer, on)
    if not on then return end
    V.details = {}
    for id, d in pairs(S.details) do V.details[id] = d.rows end
    entry.layer.update(K, V, dt)
end

-- the optic is off but the charge has something to say: locked and recovering, or a refused / drained moment
local function frameOffline(st, K, mp, dt)
    local V = S.view
    S.t = S.t + dt
    CM.stepGlitch(S.glitch, NO_FLAGS, dt)
    V.st, V.t, V.M, V.E, V.ui, V.gain = st, S.t, MODES.get(0), S.ui.e, S.ui, S.gain
    V.offline, V.power, V.alpha, V.boot, V.shut, V.sw = true, CM.powerView(st), 1, nil, nil, nil
    V.moment = mp and { kind = S.moment.kind, p = mp } or nil
    I.show(K.root, true)
    I.alpha(K.root, st.opacity * S.ui.uiOpacity)
    I.place(K.root, S.glitch.jx, S.glitch.jy)
    CM.updateFx(K, st, S.glitch, nil, dt, { scan = 0, grain = 0 }, 1, V.M)
    DESIGNS[K.design].update(K, V, dt)
    I.show(K.layer, false)
end

local function frame(dt)
    local st, K = S.st, S.K
    local entry = st and S.entry
    local mp = CM.stepMoment(S.moment, dt)
    if st and S.offline and K and I.valid(K.root) and S.view then return frameOffline(st, K, mp, dt) end
    if not st or st.phase == 0 or not entry or (drawnMode(st) == 0 and st.phase ~= 4) or not K or not I.valid(K.root) or not S.view then
        hide()
        if st and (st.phase == 0 or st.mode == 0) then S.slots, S.shots = CM.newSlots(), {}; if K then K.slots = S.slots end end
        return
    end
    local E, ui = S.ui.e, S.ui
    S.t = S.t + dt
    st.phaseT = st.phaseT + dt                       -- runs on between reads
    CM.stepGain(S.gain, st, entry, dt)
    if S.gain.duck and E.glitch then S.glitch.tear = math.max(S.glitch.tear, 0.12) end   -- the optic guards against light
    CM.stepGlitch(S.glitch, E.glitch and st.flags or NO_FLAGS, dt)
    CM.stepSlots(S.slots, dt, S.glitch.lag)
    CM.stepShots(S.shots, dt)
    local V = S.view
    V.st, V.t, V.shots, V.M, V.E, V.ui, V.gain = st, S.t, S.shots, entry, E, ui, S.gain
    V.offline, V.power, V.links = false, CM.powerView(st), S.links
    V.moment = mp and { kind = S.moment.kind, p = mp } or nil
    V.boot, V.shut, V.sw = CM.phaseProgress(st)
    V.alpha = (V.boot and CM.clamp01((V.boot - 0.6) / 0.4)) or (V.shut and CM.clamp01(1 - V.shut * 1.6))
        or (V.sw and CM.clamp01((V.sw - 0.5) / 0.5)) or 1
    I.show(K.root, true)
    -- never brighter than the picture: the overlay dims with the auto-gain when light hits
    -- near the end of the charge the whole overlay starts to flicker
    local flick = (V.power and V.power.flicker and E.glitch and math.random() < 0.18) and 0.25 or 1
    I.alpha(K.root, st.opacity * ui.uiOpacity * (entry.gain and (0.6 + 0.4 * S.gain.g) or 1) * flick)
    I.place(K.root, S.glitch.jx, S.glitch.jy)
    CM.updateFx(K, st, S.glitch, V.boot, dt, { scan = ui.scanLevel, grain = ui.grainLevel }, S.gain.g, entry)
    DESIGNS[K.design].update(K, V, dt)
    drawLayer(K, V, entry, dt)
end

local function update(dt)
    local player = Game.GetPlayer()
    if player == nil then
        if S.built then teardown("the session ended") end
        S.st, S.view = nil, nil
        return
    end
    S.readT = S.readT + dt
    if S.readT >= READ_EVERY then
        S.readT = 0
        onRead(dt)
    end
    frame(dt)
end
M.update = update

-- ---------------------------------------------------------------- CET events
registerForEvent("onInit", function()
    local f = io.open(LOG, "w")                     -- a fresh log every game run
    if f then f:close() end
    S.logN, S.said = 0, {}
    log("NGO - Night Vision overlay " .. M.version .. " ready")
end)

registerForEvent("onUpdate", function(dt)
    local ok, err = pcall(update, dt or 0)          -- ink and reads only, no TweakDB writes: pcall is safe
    if not ok then
        S.errors = S.errors + 1
        if S.errors <= 3 then log("error: " .. tostring(err)) end
        if S.errors == 3 then log("(further errors are not logged)") end
        S.st, S.view = nil, nil                     -- nothing is drawn from a read that failed
        pcall(hide)
    end
end)

registerForEvent("onShutdown", function()
    pcall(teardown, "CET reload / shutdown")
end)

return M
