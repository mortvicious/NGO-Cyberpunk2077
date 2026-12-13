-- Boss Fights (2026-12-03). Part of "Local Fixes - Game 2.5 compatibility".
-- Bosses do not use the ordinary enemy AI: each has a fight written for it (its own action map), paced by timers.
-- This mod sharpens those fights boss by boss - tactics first; health only as a plain multiplier (Oda: Health x). Enemy Tactics keeps its orders off bosses
-- (Orders.reds, Busy); what a boss does is decided here.
--
-- Oda (Play It Safe; records OdaBoss.* - used by nobody else, checked 2026-12-03): his rests between moves, as a
-- multiplier on whatever the mods left them at (Enemies of NC slows some: dash and charge attacks 15 s, loop switches
-- 40 / 60 s). 0.5 = twice as often. 1 = as the mods set it. The values found at the first frame (after every mod's
-- load) are kept in timers_original.json, so a reload of the CET mods does not take our own values for the originals.
--
-- Settings -> Mods -> NGO - Boss Fights. Saved to config.json here. A change applies at once.
-- Small bosses (2026-12-04, SmallBoss.reds): ordinary faction soldiers some mod put at rank Boss get the boss health
-- and (with Enemies of NC) the boss per-hit cap. They get this health instead and no cap; every real boss (not a
-- person, a boss in the game's data, a cyberpsycho, a named or quest character) is left as it is.
-- (2026-12-13, settings declutter) The tab shows the main settings; "Show advanced settings" adds Advanced and Debug at
-- the bottom of it. Keys and saved values are as before.
-- boss_log.txt here: what was applied, and each boss fight (from Bosses.reds: camo, Sandevistan, bursts, heals, loop
-- changes, the mask, health) - a line at the start, every 20 s, and when it ends.

local T = "[BossFights] "
local DEFAULTS = {
    oda = true,
    odaDodge = 0.5,     -- dodge, dash back, the two escapes
    odaBurst = 0.5,     -- Kerenzikov bursts
    odaCamo = 0.6,      -- camo vanish
    odaAttacks = 0.6,   -- dash, ambush dash, charge, leap, melee and turn attacks
    odaLoops = 0.6,     -- switching between his three loops (mantis / SMG / roaming)
    odaHealth = 2.0,    -- his health, x what the mods left (vanilla and Enemies of NC: x3 of a base boss)
    small = true,       -- small bosses (SmallBoss.reds)
    smallHealth = 450,  -- their health (HARDCORE22's boss: 950; an elite 120, a soldier 100)
    smallCapOff = true, -- no per-hit cap on them (Enemies of NC's boss cap: 5 % of their health per hit)
    log = true,
    showAdvanced = false, -- the menu only: Advanced and Debug shown on the tab
}
-- record names under OdaBoss.<name>.duration, by slider
local ODA = {
    { key = "odaDodge", records = { "DodgeCooldown", "DashBackCooldown", "AimEscapeCooldown", "EmergencyEscapeCooldown" } },
    { key = "odaBurst", records = { "ActivateKerenzikovCooldown" } },
    { key = "odaCamo", records = { "CloakCooldown" } },
    { key = "odaAttacks", records = { "DashAttackCooldown", "DashAttackAmbushCooldown", "ChargeAttackCooldown", "LeapAttackCooldown",
        "MeleeAttackCooldown", "TurnAttackCooldown" } },
    { key = "odaLoops", records = { "SwitchToLoop0Cooldown", "SwitchToLoop0CooldownMin", "SwitchToLoop0InitCooldown",
        "SwitchToLoop1Cooldown", "SwitchToLoop1CooldownMin", "SwitchToLoop1InitCooldown", "SwitchToLoop1InitCooldownMin",
        "SwitchToLoop2Cooldown", "SwitchToLoop2InitCooldown" } },
}
local CONFIG, ORIGINAL_FILE, LOG = "config.json", "timers_original.json", "boss_log.txt"
-- (2026-12-03, second request: "how to fight longer?") Oda's health multiplier: one Multiplier modifier on
-- BaseStats.Health in his own stat group (Character.Main_boss_oda_stats, used by Oda only - both the quest record
-- Cyberninja_Oda and ChromePit's main_boss_oda). Vanilla 3; Enemies of NC writes its "Oda Health Multiplier" (OdaHP,
-- default 3) there at load and again when its settings change - so the value is checked every 2 s and a new one from
-- ENC becomes the new base. Takes effect for an Oda spawned after the change.
local HEALTH_FLAT, HEALTH_FILE, HEALTH_EVERY = "Character.Main_boss_oda_stats_inline0.value", "health_original.json", 2.0
local LOOK_EVERY = 0.25

local cfg = {}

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

-- ---------------------------------------------------------------- the timers (TweakDB writes: never inside pcall)
local function flat(name) return "OdaBoss." .. name .. ".duration" end

local function allRecords()
    local out = {}
    for _, g in ipairs(ODA) do for _, r in ipairs(g.records) do out[#out + 1] = r end end
    return out
end

-- the mods' own values: as found now, unless the data still holds what we wrote last time (a reload of the CET mods)
local function readOriginals()
    local now = {}
    for _, r in ipairs(allRecords()) do now[r] = TweakDB:GetFlat(flat(r)) end
    local f = io.open(ORIGINAL_FILE, "r")
    if f then
        local ok, data = pcall(json.decode, f:read("*a"))
        f:close()
        if ok and type(data) == "table" and type(data.original) == "table" and type(data.applied) == "table" then
            -- (with a tolerance: the game keeps 32-bit floats and the file keeps 14 digits - 3 x 0.6 came back as 1.8,
            -- not 1.7999..., and a reload multiplied a second time; caught by the offline test)
            local ours = true
            for _, r in ipairs(allRecords()) do
                local a, n = data.applied[r], now[r]
                if type(data.original[r]) ~= "number" or type(a) ~= "number" or type(n) ~= "number" or math.abs(a - n) > 0.001 then ours = false end
            end
            if ours then return data.original end
        end
    end
    return now
end

local original, appliedKey = nil, nil

local function wanted()
    local parts = { tostring(cfg.oda) }
    for _, g in ipairs(ODA) do parts[#parts + 1] = tostring(cfg[g.key]) end
    return table.concat(parts, "|")
end

local function applyTimers()
    local key = wanted()
    if key == appliedKey then return end
    appliedKey = key
    if original == nil then original = readOriginals() end
    local written, missing, notes, applied = 0, 0, {}, {}
    for _, g in ipairs(ODA) do
        local x = tonumber(cfg[g.key]) or 1
        if not cfg.oda then x = 1 end
        if x < 0.1 then x = 0.1 elseif x > 1 then x = 1 end
        local shown = {}
        for _, r in ipairs(g.records) do
            local o = original[r]
            if type(o) == "number" then
                local v = o * x
                if TweakDB:SetFlat(flat(r), v) == true then written = written + 1 end
                if o > 0 then shown[#shown + 1] = string.format("%s %.1f>%.1f", r:gsub("Cooldown", ""), o, v) end
            else
                missing = missing + 1
            end
            applied[r] = TweakDB:GetFlat(flat(r))
        end
        notes[#notes + 1] = string.format("%s x%.2f (%s)", g.key, x, table.concat(shown, " "))
    end
    local f = io.open(ORIGINAL_FILE, "w")
    if f then f:write(json.encode({ original = original, applied = applied })); f:close() end
    log(string.format("setting  Oda timers %s - %d written, %d not found: %s", cfg.oda and "sharpened" or "as the mods set them",
        written, missing, table.concat(notes, "; ")))
end

-- ---------------------------------------------------------------- Oda's health (TweakDB write: never inside pcall)
local healthBase, healthWritten, healthKey, healthTimer = nil, nil, nil, HEALTH_EVERY

local function healthX()
    local x = tonumber(cfg.odaHealth) or 1
    if not cfg.oda then x = 1 end
    if x < 1 then x = 1 elseif x > 5 then x = 5 end
    return x
end

local function saveHealth()
    local f = io.open(HEALTH_FILE, "w")
    if f then f:write(json.encode({ base = healthBase, applied = healthWritten })); f:close() end
end

-- the base as the mods left it: what is there now, unless it is what we wrote last time (a reload of the CET mods)
local function readHealthBase(now)
    local f = io.open(HEALTH_FILE, "r")
    if f then
        local ok, data = pcall(json.decode, f:read("*a"))
        f:close()
        if ok and type(data) == "table" and type(data.base) == "number" and type(data.applied) == "number"
            and math.abs(data.applied - now) <= 0.001 then
            return data.base
        end
    end
    return now
end

local function applyHealth(dt)
    healthTimer = healthTimer + (dt or 0)
    local key = tostring(cfg.oda) .. "|" .. tostring(cfg.odaHealth)
    if key == healthKey and healthTimer < HEALTH_EVERY then return end
    healthTimer = 0
    local now = TweakDB:GetFlat(HEALTH_FLAT)
    if type(now) ~= "number" then
        if healthKey ~= "missing" then
            healthKey = "missing"
            log("setting  Oda health: " .. HEALTH_FLAT .. " not found - left alone")
        end
        return
    end
    local why
    if healthBase == nil then
        healthBase = readHealthBase(now)
        why = "start"
    elseif healthWritten ~= nil and math.abs(now - healthWritten) > 0.001 then
        healthBase = now   -- Enemies of NC wrote its own value again (its settings changed)
        why = "Enemies of NC changed it"
    elseif key ~= healthKey then
        why = "setting"
    else
        return
    end
    healthKey = key
    local x = healthX()
    local v = healthBase * x
    TweakDB:SetFlat(HEALTH_FLAT, v)
    healthWritten = TweakDB:GetFlat(HEALTH_FLAT)
    saveHealth()
    log(string.format("setting  Oda health x%.2f on the mods' x%.2f = x%.2f of a base boss (%s; an Oda already standing keeps his)",
        x, healthBase, healthWritten or v, why))
end

-- ---------------------------------------------------------------- the fight log (reads only; strings from the scripts)
local function watcher()
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFBossWatch") end)
    if ok then return sys end
    return nil
end

-- small bosses: the settings to the scripts every 2 s, their log lines back (strings only)
local smallTimer = 0
local function smallTick(dt)
    smallTimer = smallTimer + dt
    if smallTimer < 2.0 then return end
    smallTimer = 0
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFSmallBoss") end)
    if not ok or sys == nil then return end
    pcall(function() sys:Configure(cfg.small, cfg.smallHealth + 0.0, cfg.smallCapOff) end)
    local ok2, text = pcall(function() return sys:Take() end)
    if ok2 and type(text) == "string" and text ~= "" then
        for line in text:gmatch("[^\n]+") do log(line) end
    end
end

local lookTimer, reported = 0, false
local function tick(dt)
    lookTimer = lookTimer + dt
    if lookTimer < LOOK_EVERY then return end
    lookTimer = 0
    local sys = watcher()
    if sys == nil then return end
    if not reported then
        reported = true
        local ok, hooked = pcall(function() return sys:Hooked() end)
        log("fight log " .. ((ok and hooked) and "loaded (Bosses.reds)" or "NOT loaded - Bosses.reds missing"))
    end
    local ok, text = pcall(function() return sys:Look() end)
    if ok and type(text) == "string" and text ~= "" then
        for line in text:gmatch("[^\n]+") do log(line) end
    end
end

-- ---------------------------------------------------------------- the menu
-- (2026-12-13, settings declutter) A short main page; "Show advanced settings" adds the Advanced subcategories and Debug
-- at the bottom of the tab (Native Settings' addSubcategory / removeSubcategory work while the tab is open).
local TAB = "/bossfights"
local function odaSet(k) return function(v) cfg[k] = v; saveConfig() end end
local function odaX(ns, path, k, label, text) ns.addRangeFloat(path, label, text, 0.2, 1.0, 0.05, "%.2f", cfg[k], DEFAULTS[k], odaSet(k)) end
local function smallSet(k) return function(v) cfg[k] = v; saveConfig(); smallTimer = 2.0 end end

local function odaMenu(ns, path)
    ns.addSwitch(path, "Sharper Oda", "Oda's health and the rests between his moves are multiplied by the numbers here and under Advanced - on top of what the other mods made of him. He keeps his own fight: his three loops, camo, Sandevistan, smoke, heals and the mask. Off: his timers and his health as the mods set them.", cfg.oda, DEFAULTS.oda, odaSet("oda"))
    odaX(ns, path, "odaDodge", "Dodges and escapes x", "Rest between his dodges (5 s), dash backs (1.5 s) and his two escapes (5 / 10 s). 0.5 = twice as often. 1 = as the mods set it.")
    odaX(ns, path, "odaAttacks", "Dash, charge and leap attacks x", "Rest between his dash and ambush dash attacks, charges and leaps (7.5-15 s; Enemies of NC: 15 s), and between melee and turn attacks (3 s).")
end

local function smallMenu(ns, path)
    ns.addSwitch(path, "Small bosses: soldiers at boss rank", "Some mods put ordinary faction soldiers (Arasaka's mantis-blade elites, for one) at boss rank. That gives them a boss's health - many times a soldier's - and, with Enemies of NC, its boss cap on damage per hit (no hit takes more than a small share of their health, however hard you hit). On: they get the health below and no cap (the cap: Advanced). Real bosses are never touched: Oda, Smasher and every boss with its own fight, every boss in the game's own data, cyberpsychos, named and quest characters. Each decision is written to boss_log.txt. Off: as the mods made them.", cfg.small, DEFAULTS.small, smallSet("small"))
    ns.addRangeInt(path, "Their health", "Their health in points, in place of the boss health. Compare it with what an ordinary soldier and an elite have in your setup: a few times that is a tough fight that still ends. Applies to the next one that joins a fight (and at once to those already fighting).", 150, 950, 25, cfg.smallHealth, DEFAULTS.smallHealth, smallSet("smallHealth"))
end

local function advOdaMenu(ns, path)
    odaX(ns, path, "odaBurst", "Kerenzikov bursts x", "Rest between his short time bursts (15 s).")
    odaX(ns, path, "odaCamo", "Camo vanish x", "Rest between his optical camo vanishes (15 s).")
    odaX(ns, path, "odaLoops", "Loop switches: rest x", "How long he stays in one loop - mantis blades, SMG or roaming - before he may switch to another (25-60 s; Enemies of NC: 40 / 60 s). Lower = he changes his way of fighting more often.")
    ns.addRangeFloat(path, "Health x", "His health, multiplied on top of the mods (vanilla: 3x a base boss). This writes the same value as Enemies of NC's \"Oda Health Multiplier\" slider and multiplies whatever that slider set - the two stack, so use one of them. 1 = as the mods set it. Applies to an Oda spawned after the change. For a cap on damage per hit see Enemies of NC -> Boss Settings -> Boss Max Damage Cap (0 = off).", 1.0, 5.0, 0.1, "%.1f", cfg.odaHealth, DEFAULTS.odaHealth, odaSet("odaHealth"))
end

local function advSmallMenu(ns, path)
    ns.addSwitch(path, "No cap on damage per hit", "On: a single hit can take any amount of a small boss's health, so a headshot counts in full. Off: Enemies of NC's boss cap stays on them. Without Enemies of NC there is no cap and this does nothing.", cfg.smallCapOff, DEFAULTS.smallCapOff, smallSet("smallCapOff"))
end

local function debugMenu(ns, path)
    ns.addSwitch(path, "Write boss_log.txt", "What was applied, and each boss fight: camo, Sandevistan, bursts, heals, loop changes, the mask and health - at the start, every 20 s and at the end (BossFights\\boss_log.txt).", cfg.log, DEFAULTS.log, odaSet("log"))
end

local MENU_ADVANCED = {
    { "/advoda", "Advanced - Sandayu Oda", advOdaMenu },
    { "/advsmall", "Advanced - Small bosses", advSmallMenu },
    { "/debug", "Debug", debugMenu },
}
local menuNs, advShown = nil, {}

-- Advanced and Debug on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole in
-- its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local ns = menuNs
    if ns == nil then return end
    if on then
        if #advShown > 0 then return end
        for _, s in ipairs(MENU_ADVANCED) do
            local path = TAB .. s[1]
            if not ns.pathExists(path) then ns.addSubcategory(path, s[2]) end
            advShown[#advShown + 1] = path
            s[3](ns, path)
        end
    else
        for i = #advShown, 1, -1 do
            ns.removeSubcategory(advShown[i])
            advShown[i] = nil
        end
    end
end

local function buildMenu()
    local ns = GetMod("nativeSettings")
    if not ns then
        print(T .. "Native Settings UI not found - edit config.json instead")
        return
    end
    menuNs = ns
    if not ns.pathExists(TAB) then ns.addTab(TAB, "NGO - Boss Fights") end
    local oda = TAB .. "/oda"
    if not ns.pathExists(oda) then ns.addSubcategory(oda, "Sandayu Oda (Play It Safe)") end
    odaMenu(ns, oda)
    ns.addSwitch(oda, "Show advanced settings", "Shows Advanced (Oda's bursts, camo, loop switches and health; the small bosses' damage cap) and Debug (the log) at the bottom of this tab. Off hides them again; the values stay as they are and the fights are the same either way.", cfg.showAdvanced, false,
        function(v) cfg.showAdvanced = v; saveConfig(); showAdvanced(v) end)
    local small = TAB .. "/small"
    if not ns.pathExists(small) then ns.addSubcategory(small, "Small bosses") end
    smallMenu(ns, small)
    if cfg.showAdvanced then showAdvanced(true) end
end

registerForEvent("onInit", function()
    loadConfig()
    buildMenu()
    print(T .. "ready")
end)

registerForEvent("onUpdate", function(dt)
    applyTimers()        -- TweakDB writes: outside pcall, only when a setting changed
    applyHealth(dt)      -- the same; looks every 2 s whether Enemies of NC wrote its own value again
    pcall(tick, dt)      -- reads and script calls only
    pcall(smallTick, dt) -- small bosses: settings to the scripts, log lines back
end)

return { version = "1.0" }
