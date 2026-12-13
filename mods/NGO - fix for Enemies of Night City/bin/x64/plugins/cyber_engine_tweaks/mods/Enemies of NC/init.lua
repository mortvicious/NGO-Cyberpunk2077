-- Enemies of Night City - init.lua
-- LOCAL FIX for game 2.5 (3.0.88) / CET 1.38.1. Original backed up in Documents\CP2077_mod_backups.
--
-- Problem: EONC was built for 2.12-2.2x. On 2.5 some records it edits were renamed/removed
-- (e.g. Items.Base_Nova_inline9.statModifiers). The first missing list made Base.lua crash, which
-- aborted ALL of EONC, and CET's dofile hid the real error message.
--
-- Fix (in memory only, EONC's module files are untouched):
--   * modules are compiled with loadstring and called directly (no pcall: CET 1.38.1 breaks
--     TweakDB writes inside pcall, CET issue #1081), so real errors show file:line;
--   * addToList skips lists that no longer exist instead of crashing;
--   * TweakDB writes of a nil value (source flat missing on 2.5) are skipped instead of crashing;
--   * everything skipped is written to eonc_fix_report.txt in this folder.

-- COMPAT with Combat Revolution (r6\tweaks\Combat): EONC runs after TweakXL, so it would
-- override CR's movement tuning (strafe cooldown 3s -> 8s, evade 0.1s -> 8s, strafing only
-- within 3m). With this on, CR's values for the movement/dodge entries both mods edit are
-- restored after EONC loads. EONC keeps everything else. Set to false for EONC's movement.
local KEEP_COMBAT_REVOLUTION_MOVEMENT = true
local CR_MOVEMENT_FLATS = {
    "DashAndDodgeActions.GenericMeleeDodgeConditionDefinition.AND",
    "MovementActions.MeleeMoveToChargeJumpAttackRange_inline1.AND",
    "MovementActions.MeleeMoveToChargeJumpAttackStraightPath_inline1.AND",
    "MovementActions.SandevistanStrafeSelector_inline1.AND",
    "MovementActions.StrafeCooldown.duration",
    "MovementActions.StrafeCooldownHit.duration",
    "MovementActions.StrafeEvadeCooldown.duration",
    "MovementActions.StrafeSelector_inline1.AND",
}

-- PHOENIX BRIDGE: EONC's death hacks (System Reset / Suicide reflected by cortex-boosted enemies)
-- apply DeathQuickhackEffect, a ForceKill clone that bypasses FenixRebirth. With this on, those
-- actions apply a harmless marker instead, and r6\scripts\LocalFixes_Game25\EoncPhoenixBridge.reds
-- turns it into a FenixRebirth rebirth (or EONC's original kill if Phoenix can't help).
-- Set to false to restore EONC's instant kill everywhere.
local ROUTE_DEATH_HACKS_TO_PHOENIX = true
local DEATH_HACK_EFFECTS = {   -- the EONC records whose .statusEffect is DeathQuickhackEffect
    "QuickhackDeathReflectObjectActionEffect",
    "QuickhackSuicideObjectActionEffect",
    "RibakovQuickhackDeathTestObjectActionEffect",
}
local PHOENIX_MARKER = "EONC_PhoenixDeathMarker"
local PHOENIX_MARKER_BASE = "AIQuickHackStatusEffect.BaseBuffQuickhack"

-- CYBER ENEMIES across CET's "Reload all mods" (2026-11-30). Cyber Enemies adds its abilities to the enemies'
-- ability lists once per game start, when the first save loads - after EONC, so on a clean start both apply.
-- "Reload all mods" runs EONC again: it rewrites those lists (256 of the 260 Cyber Enemies adds to) and Cyber
-- Enemies does not come back until the game is restarted. With this on, a reload keeps the Cyber Enemies
-- entries that are in a list at the moment EONC rewrites it. On a clean start there are none yet and nothing
-- changes. Only entries named below are kept, and never twice (a doubled ability group doubles its stats).
local KEEP_CYBER_ENEMIES_ON_RELOAD = true
local RELOAD_MARKER = "LocalFixes.EoncLoader.Ran"      -- a record that stays in the game's database across reloads
local RELOAD_MARKER_BASE = "Condition.NotCloaked"
local CYBER_ENEMIES_ENTRIES = {
    -- ability groups (TweakLoader.reds: AddAbilityTo)
    "AU_HasSubdermalArmorLowAbilityGroup", "CE_AutoLoaderAbilityGroup", "CE_BloodPumpAbilityGroup", "CE_CanCauseBurnAbilityGroup",
    "CE_CanCauseElectrocutionAbilityGroup", "CE_HasAegisAbilityGroup", "CE_HasAWACSWyvernAbilityGroup", "CE_HasBombDrone1AbilityGroup",
    "CE_HasCombatDronesS1AbilityGroup", "CE_HasFlameArmorAbilityGroup", "CE_HasFlashStepAbilityGroup", "CE_HasGorgonAbilityGroup",
    "CE_HasHeBombDroneAbilityGroup", "CE_HasMultiHeAndRadarAbilityGroup", "CE_HasMultiPoisonAndRadarAbilityGroup",
    "CE_HasScannerDronesS1AbilityGroup", "CE_HasShootHasScanDronesAbilityGroup", "CE_HasVoodooAbilityGroup", "CE_HealthBomb",
    "CE_PainEditorAbilityGroup", "CE_RadarAbilityGroup", "CE_RapidFireAbilityGroup", "CEBansheeAbilityGroup", "CECanSpawnTurretAbilityGroup",
    "CECryoBulletsAbilityGroup", "CEElectricPlatingAbilityGroup", "CEJuiceInjectorAbilityGroup", "CEKPoisonTankAbilityGroup",
    "CEKSmokeTankAbilityGroup", "CEMedusaAbilityGroup", "CERadarFuckerAbilityGroup", "CESantaMuertaAbilityGroup", "CEScanShieldAbilityGroup",
    "CEScavScanShieldAbilityGroup", "CEThreatDetectorAbilityGroup",
    -- abilities (TweakLoader.reds: AddAbilitiesToCharacter)
    "Ability.CanCauseBurn", "Ability.CanCauseElectrocution", "Ability.CanCausePoison", "Ability.CanSeeThroughSmoke",
    "Ability.CanUseIncendiaryGrenades", "Ability.CanUseOpticalCamo", "Ability.CE_AutoLoader", "Ability.CE_BloodPump", "Ability.CE_BossHPScaling",
    "Ability.CE_HasAegis", "Ability.CE_HasAWACS", "Ability.CE_HasAWACSWyvern", "Ability.CE_HasCombatDronesS1", "Ability.CE_HasFlameArmor",
    "Ability.CE_HasFlashStep", "Ability.CE_HasGorgon", "Ability.CE_HasMultiHeAndRadar", "Ability.CE_HasMultiPoisonAndRadar", "Ability.CE_HasRadar",
    "Ability.CE_HasShootHasScanDrones", "Ability.CE_HasVoodoo", "Ability.CE_PainEditor", "Ability.CE_PowerPunch", "Ability.CE_PowerPunchKurt",
    "Ability.CE_RapidFire", "Ability.CEBanshee", "Ability.CECanSpawnTurret", "Ability.CECryoBullets", "Ability.CEElectricPlating",
    "Ability.CEJuiceInjector", "Ability.CEMachineLearning", "Ability.CEMedusa", "Ability.CEPhoenixProtocol", "Ability.CEPoisonTank",
    "Ability.CERadarFucker", "Ability.CESantaMuerta", "Ability.CEScanShield", "Ability.CESmokeTank", "Ability.CEThreatDetector",
    "Ability.HasExtendedHitReactionImmunity", "Ability.HasMeleeHitReactionAndTakedownResistance", "Ability.HasToxicBlood",
}

EONC_FIX = { missingLists = {}, nilWrites = {}, phoenix = "not run", reload = false, kept = 0, keptLists = 0 }

local lateSet = nil   -- tostring(TweakDBID) of every entry above -> true (built on first use: TweakDBID needs onInit)

local function endsWith(s, tail) return s:sub(-#tail) == tail end

-- value = the list EONC is about to write to an ability list; returns it with the Cyber Enemies entries that are
-- in the game's list right now put back at its end (each once)
local function keepLateEntries(realTDB, name, value)
    local current = realTDB:GetFlat(name)
    if type(current) ~= "table" or #current == 0 then return value end
    if lateSet == nil then
        lateSet = {}
        for _, n in ipairs(CYBER_ENEMIES_ENTRIES) do lateSet[tostring(TweakDBID.new(n))] = true end
    end
    local have = {}
    for _, v in ipairs(value) do
        have[tostring(type(v) == "string" and TweakDBID.new(v) or v)] = true
    end
    local out = nil
    for _, entry in ipairs(current) do
        local key = tostring(entry)
        if lateSet[key] and not have[key] then
            if out == nil then
                out = {}
                for i, v in ipairs(value) do out[i] = v end
            end
            out[#out + 1] = entry
            have[key] = true
            EONC_FIX.kept = EONC_FIX.kept + 1
        end
    end
    if out == nil then return value end
    EONC_FIX.keptLists = EONC_FIX.keptLists + 1
    return out
end

local function setupPhoenixBridge()
    if not ROUTE_DEATH_HACKS_TO_PHOENIX then EONC_FIX.phoenix = "off (ROUTE_DEATH_HACKS_TO_PHOENIX = false)"; return end
    if TweakDB:GetRecord("DeathQuickhackEffect") == nil then EONC_FIX.phoenix = "skipped: DeathQuickhackEffect missing"; return end
    if TweakDB:GetRecord(PHOENIX_MARKER_BASE) == nil then EONC_FIX.phoenix = "skipped: marker base " .. PHOENIX_MARKER_BASE .. " missing"; return end

    -- marker: a harmless status effect that looks like the death hack (same visuals, same NPC-quickhack immunity)
    if TweakDB:GetRecord(PHOENIX_MARKER) == nil then TweakDB:CloneRecord(PHOENIX_MARKER, PHOENIX_MARKER_BASE) end
    for _, f in ipairs({ "duration", "VFX", "SFX", "immunityStats" }) do
        local v = TweakDB:GetFlat("DeathQuickhackEffect." .. f)
        if v ~= nil then TweakDB:SetFlat(PHOENIX_MARKER .. "." .. f, v) end
    end

    local deathId = tostring(TweakDBID.new("DeathQuickhackEffect"))
    local retargeted, total = 0, 0
    for _, rec in ipairs(DEATH_HACK_EFFECTS) do
        local cur = TweakDB:GetFlat(rec .. ".statusEffect")
        if cur ~= nil then
            total = total + 1
            if tostring(cur) == deathId and TweakDB:SetFlat(rec .. ".statusEffect", PHOENIX_MARKER) then
                retargeted = retargeted + 1
            end
        end
    end
    EONC_FIX.phoenix = string.format("death hacks routed to Phoenix: %d/%d (marker type %s)",
        retargeted, total, tostring(TweakDB:GetFlat(PHOENIX_MARKER .. ".statusEffectType")))
end

-- Thin wrapper around TweakDB used only by EONC's modules (see the "TweakDB:" rewrite below).
-- TweakDB is looked up on every call: CET only provides it once onInit runs, not at file load.
EONC_TDB = setmetatable({}, {
    __index = function(_, key)
        local realTDB = TweakDB
        if key == "SetFlat" or key == "SetFlatNoUpdate" then
            return function(_, name, value, ...)
                if value == nil then
                    table.insert(EONC_FIX.nilWrites, tostring(name))
                    return false
                end
                if EONC_FIX.reload and type(name) == "string" and type(value) == "table"
                    and (endsWith(name, ".abilityGroups") or endsWith(name, ".abilities")) then
                    value = keepLateEntries(realTDB, name, value)
                end
                return realTDB[key](realTDB, name, value, ...)
            end
        end
        local member = realTDB[key]
        if type(member) == "function" then
            return function(_, ...) return member(realTDB, ...) end
        end
        return member
    end
})

local function patchSource(src)
    -- route EONC's TweakDB calls through the wrapper
    src = src:gsub("TweakDB:", "EONC_TDB:")
    -- addToList: skip lists that don't exist on this game version
    src = src:gsub("table%.insert%(templist, addition%)",
        "if templist == nil then table.insert(EONC_FIX.missingLists, tostring(list)) return end table.insert(templist, addition)")
    return src
end

local function directDofile(path)
    local f = io.open(path, "r")
    if not f then
        error("[EONC fix] cannot open " .. tostring(path), 2)
    end
    local src = f:read("*a")
    f:close()
    local fn, err = loadstring(patchSource(src), "@" .. path)
    if not fn then
        error("[EONC fix] compile error: " .. tostring(err), 2)
    end
    return fn()
end

-- Global in this mod's environment, so Native Settings' slider callbacks use it too.
dofile = directDofile

local function writeReport()
    local r = io.open("eonc_fix_report.txt", "w")
    if not r then return end
    r:write("EONC fix report - entries skipped because they don't exist on this game version\n\n")
    r:write("Missing lists (addToList skipped): " .. #EONC_FIX.missingLists .. "\n")
    for _, n in ipairs(EONC_FIX.missingLists) do r:write("  " .. n .. "\n") end
    r:write("\nWrites skipped (source value missing): " .. #EONC_FIX.nilWrites .. "\n")
    for _, n in ipairs(EONC_FIX.nilWrites) do r:write("  " .. n .. "\n") end
    r:close()
end

ENC = {}

function ENC:new()

    registerForEvent("onInit", function()

        -- snapshot Combat Revolution's movement values (TweakXL has already applied them)
        local crSnapshot = {}
        if KEEP_COMBAT_REVOLUTION_MOVEMENT then
            for _, flat in ipairs(CR_MOVEMENT_FLATS) do
                crSnapshot[flat] = TweakDB:GetFlat(flat)
            end
        end

        -- a reload, not the game's start? (the marker is made at the end of the first run and stays in the database)
        EONC_FIX.reload = KEEP_CYBER_ENEMIES_ON_RELOAD and TweakDB:GetRecord(RELOAD_MARKER) ~= nil
        EONC_FIX.kept, EONC_FIX.keptLists = 0, 0

        dofile("modules/Native Settings.lua")
        print("[EONC fix] settings loaded, EnableMod=" .. tostring(EnableMod))
        dofile("modules/Base.lua")
        dofile("modules/EnemyVariety.lua")
        dofile("modules/BreachProtocol.lua")
        dofile("modules/reloadable_config.lua")
        dofile("modules/Detection.lua")
        dofile("modules/StatusEffects.lua")
        dofile("modules/SmartWeapon.lua")
        dofile("modules/TimeDilation.lua")

        if KEEP_COMBAT_REVOLUTION_MOVEMENT then
            local restored = 0
            for _, flat in ipairs(CR_MOVEMENT_FLATS) do
                local v = crSnapshot[flat]
                if v ~= nil and TweakDB:SetFlat(flat, v) then restored = restored + 1 end
            end
            print(string.format("[EONC fix] kept Combat Revolution movement: %d/%d entries (strafe cooldown now %s s)",
                restored, #CR_MOVEMENT_FLATS, tostring(TweakDB:GetFlat("MovementActions.StrafeCooldown.duration"))))
        end

        -- StrafeTuning sliders win over both EONC and Combat Revolution (mods' onInit order is not fixed)
        local strafeTuning = GetMod("StrafeTuning")
        if strafeTuning and strafeTuning.apply then strafeTuning.apply("after EONC") end

        setupPhoenixBridge()
        print("[EONC fix] " .. EONC_FIX.phoenix)

        if not KEEP_CYBER_ENEMIES_ON_RELOAD then
            print("[EONC fix] Cyber Enemies across reloads: off (KEEP_CYBER_ENEMIES_ON_RELOAD = false)")
        elseif EONC_FIX.reload then
            print(string.format("[EONC fix] reload: kept %d Cyber Enemies entries on %d ability lists that EONC rewrote", EONC_FIX.kept, EONC_FIX.keptLists))
        else
            local made = TweakDB:GetRecord(RELOAD_MARKER_BASE) ~= nil and TweakDB:CloneRecord(RELOAD_MARKER, RELOAD_MARKER_BASE) == true
            print("[EONC fix] game start: Cyber Enemies adds its abilities when a save loads; a later \"Reload all mods\" will keep them"
                .. (made and "" or " (reload marker could NOT be made - they will be lost on a reload)"))
        end
        EONC_FIX.reload = false   -- Native Settings' slider callbacks run modules later: those are not reloads

        writeReport()
        print(string.format("[EONC fix] skipped %d missing lists, %d missing-value writes (see eonc_fix_report.txt)",
            #EONC_FIX.missingLists, #EONC_FIX.nilWrites))
        print("Enemies of Night City loaded")

    end)

end

ENC:new()
-- Return the module table (not nil) so other mods can detect EONC with GetMod("Enemies of NC").
return ENC
