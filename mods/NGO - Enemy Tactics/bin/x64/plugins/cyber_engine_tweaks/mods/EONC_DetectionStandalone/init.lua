-- EONC Detection Standalone
--
-- Applies Enemies of Night City's detection tuning (its Modules/Detection.lua) on its own.
-- Why: EONC's onInit aborts at Modules/Base.lua on game 2.5 / CET 1.38.1, so Detection.lua
-- never runs. This mod sets the same flats independently, so it works whether EONC's
-- script is broken, fixed, or removed. If EONC's Detection.lua also runs, the values match.
--
-- Values are EONC's current settings (Data/config_new.json). Edit them here to retune.
-- Higher detectionFactor = enemies spot V faster.
--
-- (2026-12-04) Without Enemies of NC - the Combat Evolved test profile - this mod also carries the rest of the
-- sight and reaction tuning the main profile gets from MBAIBridge's "perception" (MBAIBridge is not in that
-- profile), so enemies there are not slower to notice V than in the main one ("attention, it shouldn't be easier"):
-- the side shapes detect at 0.6 of the forward rate (game 0.4), detection reaches 60 m, the squad joins after
-- 0.8 s, the second call after 1.3 s, the first round of a burst after 0.1 s, aiming arms turn 360 deg/s, and the
-- side vision is never narrower than 100 deg (Enemy Vision narrows it at night; checked every 5 s).
-- Keep these numbers in step with MBAIBridge\init.lua (SIDE_RATE, CURVE_MIN, SQUAD_JOIN, ALLIES_CALL, FIRST_ROUND,
-- ARM_TURN, VISION_MIN_ANGLE). With Enemies of NC loaded (the main profile) this mod does nothing at all.

local cfg = {
    maxDistance        = 60,    -- detection curve max distance (m) - ENC 50, the bridge's CURVE_MIN 60
    RelaxedSpeed       = 800,   -- Senses.Relaxed   } Enemies of NC's menu values in this install
    AlertedSpeed       = 1300,  -- Senses.Alerted   } (config_new.json, 2026-12-04: 800 / 1300 / 1800;
    CombatSpeed        = 1800,  -- Senses.Combat    }  1200 / 1600 here until then)
    SniperSpeed        = 400,   -- relaxed snipers (50/100/150 m)
    ParadeRelaxedSpeed = 120,   -- q112 parade snipers
    ParadeAlertedSpeed = 200,
    PeriMedRange       = 30,    -- Senses.PeripheralMedium.range
    TurretSpeed        = 800,   -- security / AV / nest turrets
}

-- the bridge's perception, for vanilla records only (MBAI's own shapes are not there without Much Better AI)
local perceive = {
    sideRate   = 0.6,   -- at least: side shapes' share of the forward detection rate
    squadJoin  = 0.8,   -- at most: s before the spotter pulls its squad in (game 1.5)
    alliesCall = 1.3,   -- at most: s before the second call for allies (game 2.5)
    firstRound = 0.1,   -- at most: s before the first round of a burst (game 0.35)
    armTurn    = 360,   -- at least: deg/s the aiming arm turns (game 150-180)
    sideAngle  = 100,   -- at least: side vision angle (deg); re-checked every few seconds
}
local ANGLE_EVERY = 5.0

local TAG = "[EONC Detection Standalone]"
local active = false

-- writes when the value differs; 1 = holds it now, 0 = could not be written, nil = no such flat
local function setTo(flat, value)
    local cur = TweakDB:GetFlat(flat)
    if type(cur) ~= "number" then return nil end
    if math.abs(cur - value) < 0.0001 then return 1 end
    if TweakDB:SetFlat(flat, value) == true then return 1 end
    return 0
end
local function atLeast(flat, value)
    local cur = TweakDB:GetFlat(flat)
    if type(cur) ~= "number" then return nil end
    return setTo(flat, math.max(cur, value))
end
local function atMost(flat, value)
    local cur = TweakDB:GetFlat(flat)
    if type(cur) ~= "number" then return nil end
    return setTo(flat, math.min(cur, value))
end

-- side vision floor (Enemy Vision rewrites the angles when night starts and ends)
local function sideAngleFloor()
    local n = 0
    for _, s in ipairs({ "Senses.PeripheralClose.angle", "Senses.PeripheralMedium.angle" }) do
        if atLeast(s, perceive.sideAngle) == 1 then n = n + 1 end
    end
    return n
end

local function perception()
    local ok, total = 0, 0
    local function count(r) if r ~= nil then total = total + 1; ok = ok + r end end
    for _, s in ipairs({ "Senses.PeripheralClose", "Senses.PeripheralMedium" }) do
        count(atLeast(s .. ".detectionMultiplier", perceive.sideRate))
    end
    count(atMost("AIGeneralSettings.avoidCombatBuffer", perceive.squadJoin))
    count(atMost("AIGeneralSettings.callingAlliesToCombatDelay", perceive.alliesCall))
    for _, r in ipairs({ "DefaultSubActionShootWithWeapon", "SimpleSubActionShootWithWeapon", "SubActionShootWithWeaponFromHead",
        "SubActionShootWithWeaponFromHip", "AimlessSubActionShootWithWeapon" }) do
        count(atMost("ShootActions." .. r .. ".delay", perceive.firstRound))
    end
    for _, side in ipairs({ "Corpo", "Gang" }) do
        for _, w in ipairs({ "Rifle", "Shotgun", "Handgun", "HMG" }) do
            count(atLeast("LookatPreset." .. side .. "_" .. w .. "_Arms_LootAt.transitionSpeed", perceive.armTurn))
        end
    end
    local angles = sideAngleFloor()
    print(string.format("%s perception (no Enemies of NC / bridge here): side rate %.2f, squad joins %.1f s, second call %.1f s, first round %.2f s, arm %d deg/s, side vision >= %d deg - %d/%d values (+%d angles)",
        TAG, perceive.sideRate, perceive.squadJoin, perceive.alliesCall, perceive.firstRound, perceive.armTurn, perceive.sideAngle, ok, total, angles))
end

registerForEvent("onInit", function()
    -- Enemies of Night City installed: it applies detection itself from your ENC menu values
    -- (Detection.lua), so step aside - otherwise these fixed values could overwrite yours,
    -- depending on which mod CET starts first. This mod only acts when EONC is not installed.
    if GetMod("Enemies of NC") ~= nil then
        print(TAG .. " Enemies of Night City is loaded - using its detection settings, standing by")
        return
    end
    active = true

    local total, applied, failed = 0, 0, {}

    -- No pcall here on purpose: CET 1.38.1 makes every TweakDB write inside pcall fail (issue #1081).
    -- SetFlat returns false (no error) for a missing flat, so plain calls are safe.
    local function set(flat, value)
        total = total + 1
        if TweakDB:SetFlat(flat, value) then
            applied = applied + 1
        else
            table.insert(failed, flat)
        end
    end

    local function copy(dst, src)
        local value = TweakDB:GetFlat(src)
        if value ~= nil then
            set(dst, value)
        else
            total = total + 1
            table.insert(failed, dst .. " (source " .. src .. " missing)")
        end
    end

    set("Senses.AttentionDetectionCurve.maxDistance", cfg.maxDistance)
    set("Senses.DefaultDetectionCurve.maxDistance",   cfg.maxDistance)
    set("Senses.StealthDetectionCurve.maxDistance",   cfg.maxDistance)

    set("Senses.Relaxed.detectionFactor", cfg.RelaxedSpeed)
    set("Senses.Alerted.detectionFactor", cfg.AlertedSpeed)
    set("Senses.Combat.detectionFactor",  cfg.CombatSpeed)

    set("Senses.SniperRelaxed50m.detectionFactor",  cfg.SniperSpeed)
    set("Senses.SniperRelaxed100m.detectionFactor", cfg.SniperSpeed)
    set("Senses.SniperRelaxed150m.detectionFactor", cfg.SniperSpeed)

    -- EONC gives 50 m snipers the 100 m sniper's vision shape
    copy("Senses.SniperRelaxed50m.curves",         "Senses.SniperRelaxed100m.curves")
    copy("Senses.SniperRelaxed50m.materialCurves", "Senses.SniperRelaxed100m.materialCurves")
    copy("Senses.SniperRelaxed50m.shapes",         "Senses.SniperRelaxed100m.shapes")

    set("Senses.q112_sniper_relaxed.detectionFactor", cfg.ParadeRelaxedSpeed)
    set("Senses.q112_sniper_alerted.detectionFactor", cfg.ParadeAlertedSpeed)

    set("Senses.PeripheralMedium.range", cfg.PeriMedRange)

    set("Senses.AvTurret.detectionFactor",              cfg.TurretSpeed)
    set("Senses.BasicTurret.detectionFactor",           cfg.TurretSpeed)
    set("Senses.NestTurret.detectionFactor",            cfg.TurretSpeed)
    set("Senses.Q115_NestTurret_Gate.detectionFactor",  cfg.TurretSpeed)

    print(string.format("%s applied %d/%d detection flats", TAG, applied, total))
    for _, f in ipairs(failed) do
        print(TAG .. " FAILED: " .. f)
    end

    perception()
end)

-- the side vision floor follows Enemy Vision's day / night switch (TweakDB writes: plain calls, no pcall)
local angleTimer = 0
registerForEvent("onUpdate", function(dt)
    if not active then return end
    angleTimer = angleTimer + (dt or 0)
    if angleTimer < ANGLE_EVERY then return end
    angleTimer = 0
    sideAngleFloor()
end)
