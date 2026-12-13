-- Sprint FX (2026-12-04). Part of "Local Fixes - Game 2.5 compatibility". Screen effects for V's sprint and burst.
--
-- The player: "I have burst mode on double shift tap - I want strong blur around with some dynamic effect on sprint and
-- on burst I want it stronger with color change - all my view goes into warmer colors, and from the beginning of burst
-- screen goes dark starting with light vignette, also camera shaking should increase with it".
--
-- The burst is Chrome Stride's (built on Running Man's double sprint). Neither mod is edited: SprintFx.reds reads the
-- sprint from V's state machine and the burst from Running Man's "DoubleSprint" status effect, and hands back a number.
--
-- Five pieces, each with its own switch and numbers (Settings -> Mods -> NGO - Sprint FX):
--   sprint blur   one of the game's own screen effects held while V sprints, a second one pulsed every N seconds, and
--                 speed streaks drawn at the edges of the screen (moving outward; the middle stays clear for aiming)
--   burst blur    a further screen effect held for the burst, the pulse comes faster, the streaks thicken and warm
--   warm colour   the whole view takes a warm cast during the burst
--   darkening     from the first moment of the burst a light vignette, closing in and deepening the longer it runs
--   camera shake  the game's own camera kick in the rhythm of V's stride: light while sprinting, growing with the burst
-- The screen effects are the game's own effect files: how each one looks is decided by its file, not by a number here -
-- pick them in the menu by eye. The warm cast, the vignette and the streaks are drawn over the picture (an overlay; it
-- cannot blur what is under it). Hidden in menus, scenes, photo mode, braindances and while loading.
-- sprintfx_log.txt here: the settings, V's effect list once per session, one line per burst (and per long sprint).
-- (2026-12-13, settings declutter) A short main page (sprint) and a burst page shown only when Running Man's
-- BaseStatusEffect.DoubleSprint exists; "Show advanced settings" adds Advanced and Debug. Keys and saved values as before.

local GameUI = require("GameUI")

local T = "[SprintFX] "
local CONFIG, LOG = "config.json", "sprintfx_log.txt"

-- the effects the menu offers: { label, effect name on V }. lf_sfx_* are vanilla files SprintFx.reds adds to V's list.
local EFFECTS = {
    { "None", "" },
    { "Fall rush (the game's falling effect)", "falling" },
    { "Dash (the game's air dash)", "dash" },
    { "Charged jump", "charged_jump" },
    { "Anesthesia, light", "lf_sfx_anesthesia_light" },
    { "Anesthesia, medium", "lf_sfx_anesthesia_medium" },
    { "Drugged, low", "status_drugged_low" },
    { "Drugged, medium", "status_drugged_medium" },
    { "Drunk, level 1", "status_drunk_level_1" },
    { "Berserk distortion", "lf_sfx_berserk" },
    { "Overclock screen", "lf_sfx_overclock" },
    { "Time bank screen", "lf_sfx_time_bank" },
    { "Fish eye", "fish_eye" },
    { "Stagger", "stagger_effect" },
}

local DEFAULTS = {
    on = true,
    -- sprint blur
    sprintBlur = true, sprintHeld = "falling", sprintPulse = "dash", sprintPulseEvery = 1.2,
    streaks = true, streakSprint = 0.45, streakBurst = 0.9,
    -- burst blur, colour, darkening
    burstBlur = true, burstHeld = "lf_sfx_anesthesia_light", burstPulse = "dash", burstPulseEvery = 0.45,
    warm = true, warmth = 0.22, warmIn = 0.35,
    dark = true, darkStart = 0.20, darkMax = 0.75, darkSeconds = 3.0,
    -- camera shake (the game's scale: a hit 0.03 - 0.34, a boss's footstep 0.15 - 0.44, a big explosion 1 - 2)
    shake = true, shakeSprint = 0.06, shakeBurstStart = 0.15, shakeBurstMax = 0.45, shakeSeconds = 3.0,
    strideSprint = 0.34, strideBurst = 0.26,
    fadeOut = 0.5,
    log = true,
    showAdvanced = false,   -- (2026-12-13) the menu only: Advanced and Debug shown on the tab
}
local SPRINT_HOLD, BURST_HOLD = 0.35, 1.0   -- a jump leaves the sprint state; Chrome Stride resumes a burst within 1 s
local PULSE_HOLD, HELD_EVERY, REGISTER_EVERY = 0.3, 0.5, 5.0

local cfg = {}
local st = {
    raw = -1, sprint = false, burst = false, sprintGap = 99, burstGap = 99, burstT = 0, sprintT = 0, burstEnded = true,
    settingsT = 0,   -- a settings change is logged once the sliders have been still for a moment
    sprintLevel = 0, burstLevel = 0, warm = 0, dark = 0, darkK = 0,
    shakeTimer = 0, pulseTimer = 0, heldTimer = 0, registerTimer = REGISTER_EVERY,
    held = {}, release = {}, streaks = {}, spawn = 0,
    hidden = true, reported = false, registered = -1,
    run = nil,   -- figures of the sprint / burst under way, for its log line
}

local function log(line)
    print(T .. line)
    if cfg.log then
        local f = io.open(LOG, "a")
        if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  ", line, "\n"); f:close() end
    end
end

local function loadConfig()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    local f = io.open(CONFIG, "r")
    if not f then return end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then cfg[k] = v end
        end
    end
end

local function saveConfig()
    local f = io.open(CONFIG, "w")
    if f then f:write(json.encode(cfg)); f:close() end
end

local function settingsLine()
    return string.format("settings  %s | sprint blur %s (held %s, pulse %s every %.2f s, streaks %s %.2f) | burst blur %s (held %s, pulse %s every %.2f s, streaks %.2f) | warm %s %.2f in %.2f s | dark %s %.2f -> %.2f over %.1f s | shake %s sprint %.2f, burst %.2f -> %.2f over %.1f s, stride %.2f / %.2f s | fade out %.2f s",
        cfg.on and "on" or "OFF", tostring(cfg.sprintBlur), cfg.sprintHeld ~= "" and cfg.sprintHeld or "none",
        cfg.sprintPulse ~= "" and cfg.sprintPulse or "none", cfg.sprintPulseEvery, tostring(cfg.streaks), cfg.streakSprint,
        tostring(cfg.burstBlur), cfg.burstHeld ~= "" and cfg.burstHeld or "none", cfg.burstPulse ~= "" and cfg.burstPulse or "none",
        cfg.burstPulseEvery, cfg.streakBurst, tostring(cfg.warm), cfg.warmth, cfg.warmIn, tostring(cfg.dark), cfg.darkStart,
        cfg.darkMax, cfg.darkSeconds, tostring(cfg.shake), cfg.shakeSprint, cfg.shakeBurstStart, cfg.shakeBurstMax,
        cfg.shakeSeconds, cfg.strideSprint, cfg.strideBurst, cfg.fadeOut)
end

local function system()
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFSprintFx") end)
    if ok then return sys end
    return nil
end

local function call(sys, method, ...)
    local args = { ... }
    local ok, r = pcall(function() return sys[method](sys, table.unpack(args)) end)
    if ok then return r end
    return nil
end

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function smooth(x) x = clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local function approach(v, target, rate, dt)
    if v < target then return math.min(target, v + rate * dt) end
    return math.max(target, v - rate * dt)
end

-- ---------------------------------------------------------------- the state (numbers from SprintFx.reds)
local function readState(sys, dt)
    local raw = sys and call(sys, "State") or -1
    if type(raw) ~= "number" then raw = -1 end
    st.raw = raw
    if raw >= 1 then st.sprintGap = 0 else st.sprintGap = st.sprintGap + dt end
    local wasBurst = st.burst
    if raw == 2 then
        -- a new burst, unless this is the same one coming back after a jump (V was in the air, not sprinting)
        if st.burstGap > BURST_HOLD or st.burstEnded then st.burstT = 0 end
        st.burstGap, st.burstEnded = 0, false
    else
        st.burstGap = st.burstGap + dt
        if raw == 1 then st.burstEnded = true end   -- sprinting without the burst: it really ended
    end
    -- in the air (raw 0) a burst is held for up to a second: Chrome Stride carries it on after the landing
    st.burst = raw == 2 or (raw == 0 and not st.burstEnded and st.burstGap <= BURST_HOLD)
    st.sprint = raw >= 1 or st.sprintGap <= SPRINT_HOLD or st.burst
    if st.burst then st.burstT = st.burstT + dt end
    if st.sprint then st.sprintT = st.sprintT + dt end
    return wasBurst
end

-- one log line per burst, and per sprint of 3 s or more
local function runLog(wasBurst, sys)
    local r = st.run
    if st.sprint and not r then
        r = { t = 0, shakes = 0, top = 0, pulses = 0, burst = false, burstT = 0, dark = 0, speed = 0 }
        st.run = r
    end
    if not r then return end
    if st.burst and not wasBurst then r.burst = true; r.bursts = (r.bursts or 0) + 1 end
    if st.burst then r.burstT = math.max(r.burstT, st.burstT) end
    r.dark = math.max(r.dark, st.dark)
    if st.raw >= 1 and sys then
        local v = call(sys, "Speed")
        if type(v) == "number" and v > r.speed then r.speed = v end
    end
    if not st.sprint then
        st.run = nil
        st.sprintT = 0
        if r.burst or r.t >= 3 then
            log(string.format("%s %.1f s%s: top speed %.0f km/h, %d shakes (strongest %.2f), %d pulses, darkest %.0f %%",
                r.burst and "burst" or "sprint", r.t, r.burst and string.format(" (burst %.1f s, %d start%s)", r.burstT, r.bursts or 1, (r.bursts or 1) == 1 and "" or "s") or "",
                r.speed * 3.6, r.shakes, r.top, r.pulses, r.dark * 100))
        end
    end
end

-- ---------------------------------------------------------------- levels for the overlay
local function updateLevels(dt)
    local on = cfg.on and not st.hidden
    local out = 1 / math.max(0.05, cfg.fadeOut)
    st.sprintLevel = approach(st.sprintLevel, (on and st.sprint) and 1 or 0, (on and st.sprint) and 4 or out, dt)
    local burstUp = on and st.burst
    st.burstLevel = approach(st.burstLevel, burstUp and 1 or 0, burstUp and 1 / math.max(0.05, cfg.warmIn) or out, dt)
    st.warm = cfg.warm and st.burstLevel * cfg.warmth or 0
    if st.burst then st.darkK = smooth(st.burstT / math.max(0.1, cfg.darkSeconds)) end
    local dark = cfg.darkStart + (cfg.darkMax - cfg.darkStart) * st.darkK
    st.dark = cfg.dark and st.burstLevel * dark or 0
end

-- speed streaks: short lines at the edges moving outward (u = 0 middle .. 1 the corners)
local function updateStreaks(dt)
    local live = {}
    for _, s in ipairs(st.streaks) do
        s.age = s.age + dt
        s.u = s.u + s.speed * dt
        if s.age < s.life and s.u < 1.15 then live[#live + 1] = s end
    end
    st.streaks = live
    if not cfg.streaks then return end
    local amount = st.sprintLevel * cfg.streakSprint + st.burstLevel * cfg.streakBurst
    if amount <= 0.01 then return end
    st.spawn = st.spawn + amount * 160 * dt   -- 0.45 = about 15 on screen, a burst about 50
    while st.spawn >= 1 and #st.streaks < 160 do
        st.spawn = st.spawn - 1
        st.streaks[#st.streaks + 1] = { a = math.random() * 2 * math.pi, u = 0.50 + math.random() * 0.35,
            len = 0.06 + math.random() * 0.16, speed = 0.9 + math.random() * 1.4, age = 0, life = 0.12 + math.random() * 0.22,
            w = 0.8 + math.random() * 1.8 }
    end
    st.spawn = math.min(st.spawn, 1)
end

-- ---------------------------------------------------------------- the game's screen effects and camera shake
local function wantedHeld()
    local want = {}
    if not cfg.on or st.hidden or st.raw < 0 then return want end
    if st.sprint and cfg.sprintBlur and cfg.sprintHeld ~= "" then want[cfg.sprintHeld] = true end
    if st.burst and cfg.burstBlur and cfg.burstHeld ~= "" then want[cfg.burstHeld] = true end
    return want
end

local function updateHeld(sys, dt)
    local want = wantedHeld()
    local changed = false
    for name in pairs(want) do if not st.held[name] then changed = true end end
    for name in pairs(st.held) do if not want[name] then changed = true end end
    st.heldTimer = st.heldTimer - dt
    if not changed and st.heldTimer > 0 then return end
    st.heldTimer = HELD_EVERY
    for name in pairs(st.held) do
        if not want[name] then call(sys, "Release", name) end
    end
    -- asked again every half second: the game stops some of them itself (it ends "falling" when V lands); the script
    -- starts one only if it is not running, so nothing stacks
    for name in pairs(want) do call(sys, "Start", name) end
    st.held = want
end

local function updatePulse(sys, dt)
    for name, left in pairs(st.release) do
        left = left - dt
        if left <= 0 then
            st.release[name] = nil
            if not st.held[name] then call(sys, "Release", name) end
        else
            st.release[name] = left
        end
    end
    if not cfg.on or st.hidden or st.raw < 1 then st.pulseTimer = 0; return end
    local name, every
    if st.burst and cfg.burstBlur then name, every = cfg.burstPulse, cfg.burstPulseEvery
    elseif cfg.sprintBlur then name, every = cfg.sprintPulse, cfg.sprintPulseEvery end
    if not name or name == "" or st.held[name] then return end
    st.pulseTimer = st.pulseTimer - dt
    if st.pulseTimer > 0 then return end
    st.pulseTimer = math.max(0.1, every)
    call(sys, "Start", name)
    st.release[name] = PULSE_HOLD
    if st.run then st.run.pulses = st.run.pulses + 1 end
end

local function shakeStrength()
    if st.burst then
        local k = smooth(st.burstT / math.max(0.1, cfg.shakeSeconds))
        return cfg.shakeBurstStart + (cfg.shakeBurstMax - cfg.shakeBurstStart) * k, cfg.strideBurst
    end
    return cfg.shakeSprint, cfg.strideSprint
end

local function updateShake(sys, dt)
    if not cfg.on or not cfg.shake or st.hidden or st.raw < 1 then st.shakeTimer = 0; return end
    st.shakeTimer = st.shakeTimer - dt
    if st.shakeTimer > 0 then return end
    local s, stride = shakeStrength()
    st.shakeTimer = math.max(0.1, stride) * (0.85 + math.random() * 0.3)
    if s < 0.005 then return end
    s = s * (0.85 + math.random() * 0.3)
    call(sys, "Shake", s)
    if st.run then
        st.run.shakes = st.run.shakes + 1
        if s > st.run.top then st.run.top = s end
    end
end

-- everything we started is cut (CET reload, a load, switched off)
local function stopAll(sys)
    if sys then
        for name in pairs(st.held) do call(sys, "Stop", name) end
        for name in pairs(st.release) do call(sys, "Stop", name) end
    end
    st.held, st.release = {}, {}
end

local function registerEffects(sys, dt)
    st.registerTimer = st.registerTimer + dt
    if st.registerTimer < REGISTER_EVERY then return end
    st.registerTimer = 0
    local n = call(sys, "Register")
    if type(n) ~= "number" then return end
    if n ~= st.registered then
        st.registered = n
        log(n > 0 and string.format("%d of the game's full-screen effect files added to V's effect list (lf_sfx_*)", n)
            or "the extra effect files could not be added (Codeware missing or no player yet) - the game's own names still work")
        local names = call(sys, "EffectNames")
        if type(names) == "string" and names ~= "" then log("V's effects: " .. names) end
    end
end

local function tick(dt)
    local sys = system()
    if sys and not st.reported then
        st.reported = true
        log("script half " .. (call(sys, "Hooked") and "loaded (SprintFx.reds)" or "NOT loaded - SprintFx.reds missing"))
    end
    if not sys then return end
    registerEffects(sys, dt)
    local wasBurst = readState(sys, dt)
    if st.run then st.run.t = st.run.t + dt end
    updateLevels(dt)
    updateHeld(sys, dt)
    updatePulse(sys, dt)
    updateShake(sys, dt)
    runLog(wasBurst, sys)
end

local function updateHidden()
    st.hidden = GameUI.IsDetached() or GameUI.IsLoading() or GameUI.IsMenu() or GameUI.IsScene()
        or GameUI.IsPhoto() or GameUI.IsBraindance()
end

-- ---------------------------------------------------------------- drawing (an overlay over the whole picture)
local RINGS, SEGMENTS = 22, 48
local SIN, COS = {}, {}
for j = 0, SEGMENTS do SIN[j], COS[j] = math.sin(j * 2 * math.pi / SEGMENTS), math.cos(j * 2 * math.pi / SEGMENTS) end

local function drawVignette(dl, w, h)
    local cx, cy = w / 2, h / 2
    local rx, ry = cx * 1.4143, cy * 1.4143                -- u = 1 at the corners, about 0.71 at the edges' middles
    local u0 = 0.62 - 0.30 * st.darkK                      -- the clear middle shrinks as the burst goes on
    local warm = cfg.warm and st.burstLevel > 0
    local r, g, b = 0, 0, 0
    if warm then r, g, b = 0.12, 0.04, 0.0 end
    -- the whole picture dims a little too, more as the vignette closes in
    ImGui.ImDrawListAddRectFilled(dl, 0, 0, w, h, ImGui.GetColorU32(r, g, b, st.dark * 0.22 * st.darkK))
    local step = (1.0 - u0) / RINGS
    for i = 0, RINGS - 1 do
        local ua, ub = u0 + i * step, u0 + (i + 1) * step
        local k = smooth((i + 0.5) / RINGS)
        local col = ImGui.GetColorU32(r, g, b, st.dark * k)
        for j = 0, SEGMENTS - 1 do
            local s1, c1, s2, c2 = SIN[j], COS[j], SIN[j + 1], COS[j + 1]
            ImGui.ImDrawListAddQuadFilled(dl, cx + rx * ua * s1, cy - ry * ua * c1, cx + rx * ub * s1, cy - ry * ub * c1,
                cx + rx * ub * s2, cy - ry * ub * c2, cx + rx * ua * s2, cy - ry * ua * c2, col)
        end
    end
end

local function drawStreaks(dl, w, h)
    local cx, cy = w / 2, h / 2
    local rx, ry = cx * 1.4143, cy * 1.4143
    local level = math.min(1, st.sprintLevel * cfg.streakSprint + st.burstLevel * cfg.streakBurst)
    local warm = st.burstLevel
    local px = h / 1080
    for _, s in ipairs(st.streaks) do
        local fade = 1 - s.age / s.life
        local a = level * 0.38 * fade
        if a > 0.004 then
            local sn, cs = math.sin(s.a), math.cos(s.a)
            local u1, u2 = s.u, s.u + s.len
            ImGui.ImDrawListAddLine(dl, cx + rx * u1 * sn, cy - ry * u1 * cs, cx + rx * u2 * sn, cy - ry * u2 * cs,
                ImGui.GetColorU32(1.0, 1.0 - 0.15 * warm, 1.0 - 0.40 * warm, a), s.w * px * (1 + warm))
        end
    end
end

local function draw()
    if st.hidden or not cfg.on then return end
    local streaks = cfg.streaks and #st.streaks > 0
    if st.warm < 0.003 and st.dark < 0.003 and not streaks then return end
    local w, h = GetDisplayResolution()
    ImGui.SetNextWindowPos(0, 0)
    ImGui.SetNextWindowSize(w, h)
    if ImGui.Begin("##lf_sprintfx", ImGuiWindowFlags.NoTitleBar + ImGuiWindowFlags.NoBackground + ImGuiWindowFlags.NoInputs
        + ImGuiWindowFlags.NoMove + ImGuiWindowFlags.NoResize + ImGuiWindowFlags.NoSavedSettings
        + ImGuiWindowFlags.NoFocusOnAppearing + ImGuiWindowFlags.NoBringToFrontOnFocus + ImGuiWindowFlags.NoScrollbar) then
        local dl = ImGui.GetWindowDrawList()
        if st.warm >= 0.003 then
            ImGui.ImDrawListAddRectFilled(dl, 0, 0, w, h, ImGui.GetColorU32(1.0, 0.50, 0.12, st.warm))
        end
        if streaks then drawStreaks(dl, w, h) end
        if st.dark >= 0.003 then drawVignette(dl, w, h) end
    end
    ImGui.End()
end

-- ---------------------------------------------------------------- the menu
local function effectLabels()
    local out = {}
    for i, e in ipairs(EFFECTS) do out[i] = e[1] end
    return out
end
local function effectIndex(name)
    for i, e in ipairs(EFFECTS) do if e[2] == name then return i end end
    return 1
end

local EFFECT_NOTE = " These are the game's own effect files: how each one looks is set by the file, not by this mod - try them. The anesthesia, Berserk, Overclock and time bank ones are added to V by this mod (needs Codeware)."

-- (2026-12-13, settings declutter) A short main page; the burst page only when the burst exists (Running Man's status
-- effect; Chrome Stride rides on it); "Show advanced settings" adds the Advanced subcategories and Debug at the bottom of
-- the tab (Native Settings' addSubcategory / removeSubcategory work while the tab is open).
local TAB = "/sprintfx"
local BURST_RECORD = "BaseStatusEffect.DoubleSprint"   -- Running Man's running_man.yaml
local function set(k) return function(v) cfg[k] = v; saveConfig(); st.settingsT = 1.5 end end
local function pick(k) return function(i) cfg[k] = EFFECTS[i] and EFFECTS[i][2] or ""; saveConfig(); st.settingsT = 1.5 end end

-- the burst exists when Running Man's status effect record is in the game (a read; no TweakDB write in this mod)
local function burstExists()
    local ok, rec = pcall(function() return TweakDB:GetRecord(BURST_RECORD) end)
    return ok and rec ~= nil
end

local function mainMenu(ns, path)
    local labels = effectLabels()
    ns.addSwitch(path, "Sprint FX", "Screen effects for V's sprint and for Chrome Stride's burst (double tap sprint). Off: nothing of this mod on screen.", cfg.on, DEFAULTS.on, set("on"))
    ns.addSwitch(path, "Sprint blur", "While V sprints: a screen effect held, a second one pulsed in a rhythm (Advanced), and speed streaks at the edges of the screen.", cfg.sprintBlur, DEFAULTS.sprintBlur, set("sprintBlur"))
    ns.addSelectorString(path, "... held effect", "Runs for as long as V sprints." .. EFFECT_NOTE, labels, effectIndex(cfg.sprintHeld), effectIndex(DEFAULTS.sprintHeld), pick("sprintHeld"))
    ns.addSwitch(path, "Speed streaks", "Short light streaks rush outward at the edges of the screen; the middle stays clear for aiming. Thicker and warmer in a burst.", cfg.streaks, DEFAULTS.streaks, set("streaks"))
    ns.addRangeFloat(path, "... sprint strength", "How many and how bright while V sprints. 0 = none.", 0.0, 1.0, 0.05, "%.2f", cfg.streakSprint, DEFAULTS.streakSprint, set("streakSprint"))
    ns.addSwitch(path, "Camera shake", "The game's own camera kick (the one it gives V when a heavy boss stomps near her), in the rhythm of V's stride: light while sprinting, growing through the burst. The game's scale: a hit 0.03 - 0.34, a boss's footstep 0.15 - 0.44, a big explosion 1 - 2.", cfg.shake, DEFAULTS.shake, set("shake"))
    ns.addRangeFloat(path, "... sprinting", "Strength of each kick while V sprints. 0 = none.", 0.0, 0.5, 0.01, "%.2f", cfg.shakeSprint, DEFAULTS.shakeSprint, set("shakeSprint"))
end

local function burstMenu(ns, path)
    local labels = effectLabels()
    ns.addRangeFloat(path, "Burst effects come in over (s)", "How fast the burst's effects come in when it starts: the warm colour, the darkening and the extra streaks.", 0.05, 2.0, 0.05, "%.2f", cfg.warmIn, DEFAULTS.warmIn, set("warmIn"))
    ns.addSwitch(path, "Burst blur", "During the burst: one more screen effect held on top of the sprint's, and the pulse comes faster (Advanced).", cfg.burstBlur, DEFAULTS.burstBlur, set("burstBlur"))
    ns.addSelectorString(path, "... held effect", "Runs for as long as the burst runs, on top of the sprint's." .. EFFECT_NOTE, labels, effectIndex(cfg.burstHeld), effectIndex(DEFAULTS.burstHeld), pick("burstHeld"))
    ns.addRangeFloat(path, "Speed streaks added in a burst", "Added on top of the sprint's streaks during the burst (needs Speed streaks on).", 0.0, 1.5, 0.05, "%.2f", cfg.streakBurst, DEFAULTS.streakBurst, set("streakBurst"))
    ns.addSwitch(path, "Warm colours", "During the burst the whole view takes a warm orange cast.", cfg.warm, DEFAULTS.warm, set("warm"))
    ns.addSwitch(path, "Darkening", "From the first moment of the burst a light vignette; it closes in and deepens the longer the burst runs.", cfg.dark, DEFAULTS.dark, set("dark"))
    ns.addRangeFloat(path, "Camera shake at the most", "Strength of each kick once it has grown fully through the burst (needs Camera shake on).", 0.0, 1.5, 0.01, "%.2f", cfg.shakeBurstMax, DEFAULTS.shakeBurstMax, set("shakeBurstMax"))
end

local function advSprintMenu(ns, path)
    local labels = effectLabels()
    ns.addSelectorString(path, "Sprint: pulsed effect", "Played again and again while V sprints - the dynamic part. None = no pulse." .. EFFECT_NOTE, labels, effectIndex(cfg.sprintPulse), effectIndex(DEFAULTS.sprintPulse), pick("sprintPulse"))
    ns.addRangeFloat(path, "Sprint: pulse every (s)", "Time between two pulses while V sprints.", 0.3, 4.0, 0.05, "%.2f", cfg.sprintPulseEvery, DEFAULTS.sprintPulseEvery, set("sprintPulseEvery"))
    ns.addRangeFloat(path, "Stride, sprinting (s)", "Time between two camera kicks while V sprints.", 0.15, 1.0, 0.01, "%.2f", cfg.strideSprint, DEFAULTS.strideSprint, set("strideSprint"))
    ns.addRangeFloat(path, "Fade out (s)", "How long the streaks, the colour and the darkness take to go after the sprint or the burst ends - the sprint too, not only the burst.", 0.1, 3.0, 0.1, "%.1f", cfg.fadeOut, DEFAULTS.fadeOut, set("fadeOut"))
end

local function advBurstMenu(ns, path)
    local labels = effectLabels()
    ns.addSelectorString(path, "Burst: pulsed effect", "Played again and again during the burst, in place of the sprint's pulse (needs Burst blur on)." .. EFFECT_NOTE, labels, effectIndex(cfg.burstPulse), effectIndex(DEFAULTS.burstPulse), pick("burstPulse"))
    ns.addRangeFloat(path, "Burst: pulse every (s)", "Time between two pulses during the burst.", 0.2, 3.0, 0.05, "%.2f", cfg.burstPulseEvery, DEFAULTS.burstPulseEvery, set("burstPulseEvery"))
    ns.addRangeFloat(path, "Warm colours: strength", "How strong the cast is. 0.22 = clearly warm; above 0.4 the picture washes out.", 0.05, 0.6, 0.01, "%.2f", cfg.warmth, DEFAULTS.warmth, set("warmth"))
    ns.addRangeFloat(path, "Darkening: at the start", "Darkness of the vignette's edge when the burst starts.", 0.0, 0.9, 0.05, "%.2f", cfg.darkStart, DEFAULTS.darkStart, set("darkStart"))
    ns.addRangeFloat(path, "Darkening: at the most", "Darkness of the edge once it has grown fully.", 0.1, 1.0, 0.05, "%.2f", cfg.darkMax, DEFAULTS.darkMax, set("darkMax"))
    ns.addRangeFloat(path, "Darkening: grows over (s)", "Seconds of burst until the darkness is full. Set it near how long your burst lasts from full stamina.", 0.5, 10.0, 0.5, "%.1f", cfg.darkSeconds, DEFAULTS.darkSeconds, set("darkSeconds"))
    ns.addRangeFloat(path, "Camera shake: burst start", "Strength of each kick when the burst starts.", 0.0, 1.0, 0.01, "%.2f", cfg.shakeBurstStart, DEFAULTS.shakeBurstStart, set("shakeBurstStart"))
    ns.addRangeFloat(path, "Camera shake: grows over (s)", "Seconds of burst until the shake is full.", 0.5, 10.0, 0.5, "%.1f", cfg.shakeSeconds, DEFAULTS.shakeSeconds, set("shakeSeconds"))
    ns.addRangeFloat(path, "Stride, burst (s)", "Time between two camera kicks during the burst.", 0.1, 1.0, 0.01, "%.2f", cfg.strideBurst, DEFAULTS.strideBurst, set("strideBurst"))
end

local function debugMenu(ns, path)
    ns.addSwitch(path, "Write sprintfx_log.txt", "The settings, V's effect list once per session, and one line per burst (and per sprint of 3 s or more).", cfg.log, DEFAULTS.log,
        function(v) cfg.log = v; saveConfig() end)
end

-- { path, title, builder, burst only }
local MENU_ADVANCED = {
    { "/advsprint", "Advanced - Sprint", advSprintMenu, false },
    { "/advburst", "Advanced - Burst", advBurstMenu, true },
    { "/debug", "Debug", debugMenu, false },
}
local menu = { ns = nil, burst = false, shown = {} }

-- Advanced and Debug on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole in
-- its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local ns = menu.ns
    if ns == nil then return end
    local shown = menu.shown
    if on then
        if #shown > 0 then return end
        for _, sub in ipairs(MENU_ADVANCED) do
            if menu.burst or not sub[4] then
                local path = TAB .. sub[1]
                if not ns.pathExists(path) then ns.addSubcategory(path, sub[2]) end
                shown[#shown + 1] = path
                sub[3](ns, path)
            end
        end
    else
        for i = #shown, 1, -1 do
            ns.removeSubcategory(shown[i])
            shown[i] = nil
        end
    end
end

local function buildMenu()
    local ns = GetMod("nativeSettings")
    if not ns then
        print(T .. "Native Settings UI not found - edit config.json instead")
        return
    end
    menu.ns, menu.burst = ns, burstExists()
    if not ns.pathExists(TAB) then ns.addTab(TAB, "NGO - Sprint FX") end
    local main = TAB .. "/main"
    if not ns.pathExists(main) then ns.addSubcategory(main, "Sprint: blur, streaks and shake") end
    mainMenu(ns, main)
    ns.addSwitch(main, "Show advanced settings", "Shows Advanced (the pulsed effects, stride timing, fade out and the burst's finer numbers) and Debug (the log) at the bottom of this tab. Off hides them again; the values stay as they are and the effects are the same either way.", cfg.showAdvanced, false,
        function(v) cfg.showAdvanced = v; saveConfig(); showAdvanced(v) end)
    if menu.burst then
        local burst = TAB .. "/burst"
        if not ns.pathExists(burst) then ns.addSubcategory(burst, "Burst (Chrome Stride / Running Man)") end
        burstMenu(ns, burst)
    end
    if cfg.showAdvanced then showAdvanced(true) end
end

-- ---------------------------------------------------------------- events
local errors = 0
local function trace(where, err)
    errors = errors + 1
    if errors <= 5 then log(where .. " error: " .. tostring(err)) end
end

registerForEvent("onInit", function()
    loadConfig()
    buildMenu()
    pcall(function() GameUI.Listen(function() updateHidden() end) end)
    pcall(function() GameUI.OnSessionEnd(function() stopAll(system()); st.run = nil; st.streaks = {}; st.registered = -1; st.registerTimer = REGISTER_EVERY end) end)
    log(settingsLine())
    print(T .. "ready")
end)

registerForEvent("onUpdate", function(dt)
    dt = dt or 0
    if st.settingsT > 0 then
        st.settingsT = st.settingsT - dt
        if st.settingsT <= 0 then log(settingsLine()) end
    end
    local ok, err = pcall(updateHidden)
    if not ok then trace("state", err) end
    ok, err = pcall(tick, dt)                -- reads and script calls only (no TweakDB writes here)
    if not ok then trace("update", err) end
    ok, err = pcall(updateStreaks, dt)
    if not ok then trace("streaks", err) end
end)

registerForEvent("onDraw", function()
    local ok, err = pcall(draw)
    if not ok then trace("draw", err) end
end)

registerForEvent("onShutdown", function()
    pcall(stopAll, system())
end)

return { version = "1.0", state = st, config = cfg, effects = EFFECTS }
