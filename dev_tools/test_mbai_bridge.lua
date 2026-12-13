-- Offline test for MBAIBridge\init.lua (no game needed). Builds a stand-in TweakDB from the real files on disk:
-- Enemies of NC's lists (Modules\Base.lua), Combat Revolution's chase YAML (r6\tweaks\Combat\EnemyAI\Chasing) and
-- Much Better AI's sidestep trigger (r6\tweaks\MuchBetterAI\footwork.yaml), runs the bridge the way CET does
-- (onInit, then the first onUpdate) and checks what it wrote.
-- usage (32-bit PowerShell): luarun32.ps1 test_mbai_bridge.lua      -> prints PASS/FAIL lines, exits 1 on a failure
local GAME = os.getenv("LF_GAME") or [[C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077]]
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local BRIDGE = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\MBAIBridge\init.lua]]
local ENC = GAME .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\Enemies of NC\Modules\Base.lua]]
local CHASING = GAME .. [[\r6\tweaks\Combat\EnemyAI\Chasing\]]
local MBAI_FOOTWORK = GAME .. [[\r6\tweaks\MuchBetterAI\footwork.yaml]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; print("PASS  " .. name)
    else failures = failures + 1; print("FAIL  " .. name .. (detail and ("  -- " .. detail) or "")) end
end

local function readAll(path)
    local f = assert(io.open(path, "r"), "cannot open " .. path)
    local s = f:read("a"); f:close(); return s
end

-- ENC: the list in TweakDB:SetFlat("<flat>", {"a", "b", ...})
local function encList(flat)
    local src = readAll(ENC)
    local body = src:match('TweakDB:SetFlat%("' .. flat:gsub("%.", "%%.") .. '",%s*(%b{})')
    assert(body, "ENC does not set " .. flat)
    local out = {}
    for name in body:gmatch('"([^"]+)"') do out[#out + 1] = name end
    return out
end

-- YAML "<key>:" followed by "  - X" lines (comments and commented-out entries skipped)
local function yamlList(file, key)
    local out, inside = {}, false
    for line in io.lines(CHASING .. file) do
        if inside then
            local item = line:match("^%s+%-%s+([%w_.]+)")
            if item then out[#out + 1] = item
            elseif line:match("^%s*#") or line:match("^%s*$") then -- comment / blank: keep going
            elseif line:match("^%s+[%w_]+:") then -- nested key of the same record (e.g. "  AND:")
            else inside = false end
        end
        if line:match("^" .. key:gsub("%.", "%%.") .. ":") then inside = true end
    end
    return out
end
local function yamlNestedAt(path, record, field)   -- record:\n  ...\n  field:\n    - X
    local out, inRec, inField = {}, false, false
    for line in io.lines(path) do
        if line:match("^[%w_.]+:") then inRec = line:match("^" .. record:gsub("%.", "%%.") .. ":") ~= nil; inField = false
        elseif inRec and line:match("^%s+" .. field .. ":") then inField = true
        elseif inRec and inField then
            local item = line:match("^%s+%-%s+([%w_.]+)")
            if item then out[#out + 1] = item elseif not line:match("^%s*#") and line:match("^%s+[%w_]+:") then inField = false end
        end
    end
    return out
end
local function yamlNested(file, record, field) return yamlNestedAt(CHASING .. file, record, field) end

---------------------------------------------------------------------------------- stand-in for CET --
local function makeWorld(opts)
    local flats, records = {}, {}
    local function copyIds(list) local o = {} for i, n in ipairs(list) do o[i] = { value = n } end return o end
    TweakDBID = { new = function(name) return { value = name } end }
    local function copy(v)   -- CET hands out copies: arrays of TweakDBIDs, or a Vector2 {X, Y}
        if type(v) ~= "table" then return v end
        if v.X ~= nil then return { X = v.X, Y = v.Y } end
        if v.value ~= nil then return { value = v.value } end   -- one TweakDBID (a foreign key) or a CName
        local o = {} for i, r in ipairs(v) do o[i] = { value = r.value } end return o
    end
    TweakDB = {
        GetRecord = function(_, rid) return records[rid.value] and {} or nil end,
        GetFlat = function(_, name) return copy(flats[name]) end,
        SetFlat = function(_, name, value) flats[name] = copy(value); return true end,
        CloneRecord = function(_, name, base)
            if not records[base] or records[name] then return false end
            records[name] = true
            local add = {}
            for k, v in pairs(flats) do
                if k:sub(1, #base + 1) == base .. "." then add[name .. k:sub(#base + 1)] = copy(v) end
            end
            for k, v in pairs(add) do flats[k] = v end
            return true
        end,
    }
    local function rec(...) for _, n in ipairs({ ... }) do records[n] = true end end
    local function list(name, names)   -- (a name in opts.missing stays unknown to the game, whichever list holds it)
        flats[name] = copyIds(names)
        for _, n in ipairs(names) do if not (opts.missing and opts.missing[n]) then rec(n) end end
    end

    -- movement lists
    list("GenericArchetype.MovementPolicyCompositeDefault.nodes", opts.generic or encList("GenericArchetype.MovementPolicyCompositeDefault.nodes"))
    local vanillaish = { "MovementActions.SuccessWhileHacking", "MovementActions.SuccessWhileCharging", "MovementActions.LocomotionMalfunction",
        "MovementActions.SuccessOnInterruptionSignals", "MovementActions.CatchUpSelector", "MovementActions.SandevistanHarassMovementSelector",
        "MovementActions.CloseRingSelector", "MovementActions.HoldPosition", "GenericArchetype.Success" }
    list("MovementActions.MovementPolicyCompositeDefault.nodes", vanillaish)
    list("Corpo_LightMachineGun.MovementPolicyComposite.nodes", vanillaish)
    list("Gang_LightMachineGun.MovementPolicyComposite.nodes", vanillaish)
    list("MovementActions.SandevistanHarassMovementSelector.actions", encList("MovementActions.SandevistanHarassMovementSelector.actions"))
    rec("MBAI.FootworkSelector", "MBAI.FootworkSandevistanHarassSelector", "MovementActions.SandevistanHarassMovementSelector", "GenericArchetype.Success")
    for _, t in ipairs({ "MBAI.FootworkGenericComposite", "MBAI.FootworkMovementComposite", "MBAI.FootworkCorpoLMGComposite", "MBAI.FootworkGangLMGComposite" }) do
        rec(t); list(t .. ".nodes", { "GenericArchetype.Success" })
    end
    list("MBAI.FootworkSandevistanHarassSelector.actions", { "GenericArchetype.Success" })
    flats["MBAI.FootworkSettings.ready"] = opts.ready or false
    flats["MBAI.FootworkSettings.lmgReady"] = opts.lmgReady or false
    flats["MBAI.MeleeFootworkSettings.ready"] = true
    flats["MBAI.EvasionSettings.ready"] = true
    -- MBAI's published settings (stage 2: Fireteam on, netrunners off)
    if not opts.noSettings then
        flats["MBAI.NativeSettings.Ready"] = true
        for k, v in pairs({ EnableFootwork = true, EnableFireteam = true, FireteamFlank = true, FireteamSuppressors = true,
            FireteamProtectors = true, FireteamGrenades = true, FireteamNetrunners = false, FireteamGrenadeGlobalGap = 3.0,
            FireteamFlankMult = 1.25, EnableEnvironment = true, EnableStealth = false, EnableCapabilityDoctrine = false,
            EnableMarksmanship = false, EnvironmentGunners = true, EnvironmentUploads = true, EnvironmentHeldGrenades = true,
            EnvironmentVehicleTakeover = true, EnvironmentWarnings = false, EnvironmentAttackInterval = 0.75,
            EnvironmentUploadDuration = 2.0, TireTargetingChance = 30, EnableStealth = true, StealthDetection = true,
            StealthDetectionStrength = 2.4, StealthInvestigatingMult = 1.5, StealthAlertedMult = 1.15, StealthFreeHits = 0,
            StealthNoise = true, AcousticFootsteps = true }) do
            flats["MBAI.NativeSettings." .. k] = v
        end
    end

    -- chase lists, from Combat Revolution's real files (+ ENC's write of the 95 % rule)
    list("MovementActions.CatchUpSprint_inline3.AND", yamlList("CatchUpSprint.yaml", "MovementActions.CatchUpSprint_inline3.AND"))
    list("Condition.CatchUpCondition.AND", yamlList("CatchUp.yaml", "Condition.CatchUpCondition.AND"))
    list("Condition.CatchUpAccuracyCondition.OR", yamlNested("CatchUpSprintCondition.yaml", "Condition.CatchUpAccuracyCondition", "OR"))
    list("Condition.CatchUpAccuracyCondition_inline0.AND", encList("Condition.CatchUpAccuracyCondition_inline0.AND"))
    -- (2026-12-05 21:30) the game's melee attack ticket: the inverted "cautious / defensive vs a gun, and far" part
    list("Condition.MeleeTicketConditions_inline0.AND", { "Condition.MeleeTicketConditions_inline1", "Condition.MeleeTicketConditions_inline3" })
    -- Combat Revolution's loader (MeleeAction.lua) overwrites the trigger list with its 95 % rule alone
    if opts.crOr then list("Condition.CatchUpAccuracyCondition.OR", { "Condition.NotMinAccuracyValue0dot95" }) end
    -- Enemies of NC's cover list (Base.lua) without Combat Revolution's cover hacks; opts.cover = hacks this game has
    if opts.cover then
        list("CoverActions.CoverBehaviorComposite.nodes", opts.coverList or { "CoverActions.CoverSuccessWhileHacking", "CoverActions.CoverPeekSelector",
            "CoverActions.CoverShootSelector", "GenericArchetype.Success" })
        for _, n in ipairs(opts.cover) do rec(n) end
    end
    list("MovementActions.CatchUpDistance_inline1.AND", yamlList("CatchUpDistance.yaml", "MovementActions.CatchUpDistance_inline1.AND"))
    list("MovementActions.CatchUpDistance_inline3.OR", yamlNested("CatchUpDistance.yaml", "MovementActions.CatchUpDistance_inline3", "OR"))
    list("MovementActions.CatchUpDistance_inline9.AND", yamlNested("CatchUpDistance.yaml", "MovementActions.CatchUpDistance_inline9", "AND"))
    local snap = {}   -- snapshot of the chase lists as loaded, to prove the untouched ones stay so
    for k, v in pairs(flats) do
        if k:find("CatchUp", 1, true) and type(v) == "table" then
            local o = {} for i, r in ipairs(v) do o[i] = r.value end snap["__orig_" .. k] = o
        end
    end
    for k, v in pairs(snap) do flats[k] = v end
    flats["Tickets.CatchUp_inline0.duration"] = 0.01
    flats["Tickets.CatchUp.maxNumberOfTickets"] = 3
    flats["Tickets.CatchUpHard.maxNumberOfTickets"] = 4
    -- MBAI's sidestep trigger, from its real footwork.yaml
    rec("MBAI.ThreatHopCommon")
    list("MBAI.ThreatHopCommon.AND", yamlNestedAt(MBAI_FOOTWORK, "MBAI.ThreatHopCommon", "AND"))
    flats["Condition.TargetPOVBelow10deg.coneAngle"] = { X = -1, Y = 10 }
    flats["Condition.TargetPOVBelow10deg.useTargetPOV"] = true
    -- conditions the bridge may add (vanilla records); opts.missing leaves some out, as an older/newer game might.
    -- Like the real game (2026-11-30 log), there is no 30 deg cone unless opts.vanilla30.
    for _, n in ipairs({ "Condition.NotTargetIsVisible", "Condition.NotAbilityIsNetrunnerArchetype", "Condition.AbilityIsReckless",
        "Condition.NotMinAccuracyValue0dot95", "Condition.NotMinAccuracyValue0dot85", "Condition.NotMinAccuracyValue0dot66",
        "Condition.NotMinAccuracyValue0dot33", "Condition.TargetPOVBelow10deg" }) do
        if not (opts.missing and opts.missing[n]) then rec(n) end
    end
    if opts.vanilla30 then rec("Condition.TargetPOVBelow30deg") end
    -- the script half (r6\scripts\LocalFixes_Game25\MbaiBridge.reds), as CET exposes it
    if opts.noScript then LFMBAIBridge = nil
    else LFMBAIBridge = { HopScale = function() return 0.5 end, HopHooked = function() return true end,
        FlanksUnblocked = function() return opts.flanks == true end } end
    LFGaitMix = opts.scripts and { Hooked = function() return true end } or nil
    LFTemperament = opts.scripts and { Hooked = function() return true end } or nil
    LFBreachRules = (opts.scripts or opts.breach) and { Hooked = function() return true end } or nil
    LFKillZone = (opts.scripts or opts.breach) and { Hooked = function() return true end } or nil
    LFOfficers = opts.scripts and { Hooked = function() return true end } or nil
    LFDoctrines = opts.scripts and { Hooked = function() return true end } or nil
    LFPunish = opts.scripts and { Hooked = function() return true end } or nil
    LFWounded = opts.scripts and { Hooked = function() return true end, Relentless = function() return opts.relentless == true end } or nil
    LFGrenade = opts.scripts and { Hooked = function() return true end } or nil
    LFMeleeRush = opts.scripts and { Hooked = function() return true end } or nil
    LFEvade = opts.scripts and { Hooked = function() return true end } or nil
    LFFlank = opts.scripts and { Hooked = function() return true end } or nil
    LFCheckIn = opts.scripts and { Hooked = function() return true end, ThroughMbai = function() return opts.mbaiStealth == true end } or nil
    LFReload = (opts.scripts or opts.reload) and { Hooked = function() return true end } or nil
    if opts.marksmanship then flats["MBAI.NativeSettings.EnableMarksmanship"] = true end

    -- sight: MBAI's shapes (r6\tweaks\MuchBetterAI\perception.yaml) and the game's side vision as Enemy Vision set it
    if not opts.noVision then
        rec("MBAI.VisionClosePeripheral")
        flats["MBAI.VisionClosePeripheral.angle"], flats["MBAI.VisionClosePeripheral.range"] = 224.0, 2.5
        flats["MBAI.VisionClosePeripheral.detectionMultiplier"] = 0.4
        for _, t in ipairs({ { "Standard", 22.4, 136 }, { "Rare", 24.0, 140 }, { "Officer", 25.6, 144 }, { "Elite", 27.2, 148 }, { "Highest", 28.8, 152 } }) do
            local s = "MBAI.Vision" .. t[1] .. "MediumPeripheral"
            rec(s); flats[s .. ".range"], flats[s .. ".angle"], flats[s .. ".detectionMultiplier"] = t[2], t[3], 0.4
        end
        flats["Senses.PeripheralClose.angle"], flats["Senses.PeripheralClose.range"] = 225, 30
        flats["Senses.PeripheralMedium.angle"], flats["Senses.PeripheralMedium.range"] = 135, 100
        flats["Senses.PeripheralClose.detectionMultiplier"] = 0.4
        flats["Senses.PeripheralMedium.detectionMultiplier"] = opts.gameRate or 0.4
        -- sprint to cover (2026-12-02): the game's lists, as the source holds them (the inline numbers are made up here)
    list("MovementActions.SprintToCover_inline1.AND", { "Condition.TargetAbove12m", "Condition.SelectedCoverToTargetAbove15m", "Condition.TargetToOptSelectedCoverBelow160deg" })
    list("MovementActions.SprintToCover_inline4.OR", { "Condition.TargetBelow7m", "MovementActions.SprintToCover_inline5" })
    for _, n in ipairs({ "Condition.TargetAbove7m", "Condition.SelectedCoverToTargetAbove7m", "Condition.TargetBelow5m", "Condition.TargetBelow8m" }) do rec(n) end
    -- cover (2026-12-02): Enemies of NC's leave-cover rule as it writes it, and the game's cover numbers
    list("Condition.CatchUpFromCoverCondition.AND", { "Condition.AbilityCanCatchUp", "Condition.MovePolicyCooldown", "Condition.NotTargetIsVisible", "Condition.NotIsNPCBlinded" })
    for _, n in ipairs({ "Condition.TicketCheckCatchUp", "Condition.NotAbilityIsCautious", "Condition.NotMinAccuracyValue0dot85" }) do rec(n) end
    flats["Condition.SelectedCoverToTargetAbove7m.distance"] = { X = 7, Y = -1 }
    for _, p in ipairs({ "ThreatDistance", "InitialThreatDistance", "MediumRingThreatDistance" }) do flats["coverSelectionParameters." .. p .. ".threatMinDistance"] = 7 end
    flats["CoverActions.SetDesiredCoverCooldown.duration"], flats["CoverCatchUpDelaySelectCoverCooldown.duration"] = 5, 10
    flats["coverSelectionParameters.UtilityLoss.hitsTakenToClearScoreCover"], flats["coverSelectionParameters.UtilityLoss.utilityLossMultiplier"] = 3, 4
    -- perception (2026-12-01 22:50): speeds as Enemies of NC wrote them, MBAI's copies as TweakXL left them
        flats["Senses.Relaxed.detectionFactor"], flats["Senses.Alerted.detectionFactor"], flats["Senses.Combat.detectionFactor"] = 800, 1300, 1800
        for _, t in ipairs({ { "Standard", 36, 90, 56, 120 }, { "Rare", 40, 94, 60, 124 }, { "Officer", 44, 98, 64, 128 }, { "Elite", 48, 102, 68, 132 }, { "Highest", 52, 108, 72, 136 } }) do
            for _, st in ipairs({ "Relaxed", "Alerted", "Combat" }) do flats["MBAI.Vision" .. t[1] .. st .. ".detectionFactor"] = 400 end
            flats["MBAI.Vision" .. t[1] .. "CalmForward.range"], flats["MBAI.Vision" .. t[1] .. "CalmForward.angle"] = t[2], t[3]
            flats["MBAI.Vision" .. t[1] .. "CombatForward.range"], flats["MBAI.Vision" .. t[1] .. "CombatForward.angle"] = t[4], t[5]
        end
        for _, c in ipairs({ "Default", "Stealth", "Attention" }) do flats["Senses." .. c .. "DetectionCurve.maxDistance"] = 50 end
        flats["AIGeneralSettings.avoidCombatBuffer"], flats["AIGeneralSettings.callingAlliesToCombatDelay"] = 1.5, 2.5
        for _, r in ipairs({ "Default", "Simple" }) do flats["ShootActions." .. r .. "SubActionShootWithWeapon.delay"] = 0.35 end
        flats["ShootActions.SubActionShootWithWeaponFromHip.delay"] = 0.0   -- a mod's 0 stays 0
        flats["LookatPreset.Gang_Rifle_Arms_LootAt.transitionSpeed"], flats["LookatPreset.Corpo_Shotgun_Arms_LootAt.transitionSpeed"] = 180, 150
        flats["LookatPreset.Gang_Sniper_Arms_LootAt.transitionSpeed"] = 120
    end
    -- temperaments: the game's own records (tools\redmod\tweaks ... abilities.tweak) with Combat Revolution's change on top
    for _, n in ipairs({ "IsBalanced", "IsDefensive" }) do
        local ab = "Ability." .. n
        rec(ab, ab .. "_inline0", ab .. "_inline1", ab .. "_inline2")
        flats[ab .. "_inline0.statType"], flats[ab .. "_inline0.valueToCheck"] = { value = n }, 0          -- StatPrereq: stat by name
        flats[ab .. "_inline1.stats"] = { { value = ab .. "_inline2" } }                                      -- its package
        flats[ab .. "_inline2.statType"], flats[ab .. "_inline2.value"] = { value = "BaseStats." .. n }, 1  -- the modifier
        if opts.noCR then
            flats[ab .. ".abilityPackage"], flats[ab .. ".prereqsForUse"] = { value = ab .. "_inline1" }, { { value = ab .. "_inline0" } }
        else
            flats[ab .. ".abilityPackage"] = { value = "Ability.IsReckless_inline1" }
            flats[ab .. ".prereqsForUse"] = { { value = "Ability.IsReckless_inline0" } }
        end
    end
    -- entries: Combat Revolution's chase tickets, Enemies of NC's push out of cover and its ability groups, from the real files
    for _, t in ipairs({ "Tickets.CatchUp", "Tickets.CatchUpHard", "Tickets.CatchUpEasy" }) do
        list(t .. ".activationCondition", yamlNested("Tickets.Chasing.yaml", t, "activationCondition"))
    end
    local encSrc = readAll(ENC)
    local function quoted(body) local o = {} for name in body:gmatch('"([^"]+)"') do o[#o + 1] = name end return o end
    if not opts.noEncPush then
        list("CoverSprintToTargetNextPhaseOROR.OR", quoted(assert(encSrc:match('\n%s*createCondition%("CoverSprintToTargetNextPhaseOR",%s*(%b{})'), "ENC's push-out-of-cover stop list not found")))
        flats["CoverCatchUpSprintCooldown.duration"] = opts.sprintCooldown or tonumber(encSrc:match('createCooldownAction%("CoverCatchUpSprint", "DashSideCooldown", (%d+)%)'))
        flats["CoverCatchUpSandySprintCooldown.duration"] = tonumber(encSrc:match('createCooldownAction%("CoverCatchUpSandySprint", "DashSideCooldown", (%d+)%)'))
        -- Enemies of NC's three ways out of cover towards V: their conditions (setCOND makes "<name>AND")
        for _, a in ipairs({ "CoverSprintToTargetAction", "CoverWalkToTargetAction", "CoverSandySprintToTargetAction" }) do
            list(a .. "AND.AND", quoted(assert(encSrc:match('\n%s*setCOND%("' .. a .. '",%s*(%b{})'), "ENC's " .. a .. " not found")))
        end
    end
    for _, g in ipairs({ "T1Ranged", "T2Ranged", "T2FastRanged", "T3FastRanged", "T2HeavyRanged", "T3HeavyRanged", "T2Shot", "T2FastShot",
        "T3Shot", "T3FastShot", "T2Techie" }) do
        list(g .. "AbilityGrp.abilities", quoted(assert(encSrc:match("\n%s*" .. g .. " = (%b{})"), "ENC group " .. g .. " not found")))
    end
    rec("Condition.TargetIsVisible", "Condition.TargetBelow8m", "Condition.TargetBelow4m", "Condition.CatchUpAccuracyCondition_inline0",
        "Condition.CatchUpAccuracyCondition", "Ability.CanUseFlashbangGrenades", "Ability.CanUseSmokeGrenades")
    -- the breach marker (r6\tweaks\LocalFixes\breach.yaml) and the game's camo check the bridge copies
    -- the game's "magazine under half" check (two inline ammo conditions) and its cover-spacing rule
    if not opts.noAmmoCheck then list("Condition.AmmoCountBelowHalf.OR", { "Condition.AmmoCountBelowHalf_inline0", "Condition.AmmoCountBelowHalf_inline1" }) end
    if not opts.noMeleeTicket then flats["Tickets.MeleeApproach.maxNumberOfTickets"] = opts.meleeTickets or 3 end
    if not opts.noSpacing then
        flats["coverSelectionParameters.DistanceFromOthers.minimalDistance"] = opts.spacingNever or 0.8
        flats["coverSelectionParameters.DistanceFromOthers.minimalPreferredDistance"] = 3.0
    end
    if opts.reload then rec("BaseStatusEffect.LF_ReloadNow") end
    -- the game's "may throw from afar" and its five command throws (itemhandling.tweak / commonconditionchecks.tweak)
    if not opts.noThrow then
        rec("Condition.ThrowGrenadeCondition")
        list("Condition.ThrowGrenadeCondition.AND", { "Condition.ThrowGrenadeCondition_inline0", "Condition.InitThrowGrenadeCooldown",
            "Condition.CalculatePathStraightToTarget1mBack", "Condition.HasRangedWeapon", "Condition.ThrowGrenadeCondition_inline1" })
        for _, k in ipairs({ "Frag", "Flash", "EMP", "Biohazard", "Incendiary" }) do
            list("ItemHandling.CommandThrowGrenade" .. k .. "_inline1.AND", { "Condition.AbilityCanUse" .. k .. "Grenades", "Condition.ThrowGrenadeCondition" })
        end
    end
    if opts.breach or opts.reload then
        rec("BaseStatusEffect.LF_BreachPush", "BaseStatusEffect.LF_Wary", "Condition.NotCloaked")
        flats["Condition.NotCloaked.statusEffect"], flats["Condition.NotCloaked.invert"] = { value = "BaseStatusEffect.Cloaked" }, true
        flats["Condition.NotCloaked.gameplayTag"], flats["Condition.NotCloaked.statusEffectType"] = "None", { value = "" }
    end

    local events, printed = {}, {}
    registerForEvent = function(n, f) events[n] = f end
    print = (function(p) return function(s) printed[#printed + 1] = s end end)(print)
    return flats, events, printed
end

local realPrint = print
local function run(opts)
    local flats, events, printed = makeWorld(opts or {})
    dofile(BRIDGE)
    events.onInit()
    events.onUpdate(0.016)
    events.onUpdate(0.016)   -- must not run twice
    print = realPrint
    local names = function(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    return flats, names, printed
end
local function has(list, x) for _, v in ipairs(list) do if v == x then return true end end return false end
local function idx(list, x) for i, v in ipairs(list) do if v == x then return i end end return nil end
local function count(list, x) local c = 0 for _, v in ipairs(list) do if v == x then c = c + 1 end end return c end
local function anyLine(lines, pat) for _, l in ipairs(lines) do if l:find(pat, 1, true) then return true end end return false end

------------------------------------------------------------------------------------------------ cases --
print("--- 1. the current game: Enemies of NC's lists, MBAI failed on its own, script half loaded ---")
do
    local flats, names, printed = run({ lmgReady = true })
    local g = names("MBAI.FootworkGenericComposite.nodes")
    local src = names("GenericArchetype.MovementPolicyCompositeDefault.nodes")
    check("ENC list really breaks MBAI's check (5th node is not MovementActions.CatchUpSelector)", src[5] ~= "MovementActions.CatchUpSelector", src[5])
    check("footwork ready flag set", flats["MBAI.FootworkSettings.ready"] == true)
    check("MBAI selector inserted once", count(g, "MBAI.FootworkSelector") == 1)
    check("selector sits right in front of ENC's CatchUpSelector", idx(g, "MBAI.FootworkSelector") == idx(g, "CatchUpSelector") - 1,
        table.concat(g, ", "))
    for _, guard in ipairs({ "MovementActions.SuccessWhileHacking", "MovementActions.SuccessWhileCharging",
        "MovementActions.LocomotionMalfunction", "MovementActions.SuccessOnInterruptionSignals" }) do
        check("guard ahead of selector: " .. guard, idx(g, guard) and idx(g, guard) < idx(g, "MBAI.FootworkSelector"))
    end
    check("every ENC node kept, in order", #g == #src + 1)
    check("Sandevistan harassment swapped for MBAI's", has(g, "MBAI.FootworkSandevistanHarassSelector")
        and not has(g, "MovementActions.SandevistanHarassMovementSelector"))
    check("MBAI's harassment selector has no Success fallback", not has(names("MBAI.FootworkSandevistanHarassSelector.actions"), "GenericArchetype.Success"))
    check("native GenericArchetype list itself untouched", #names("GenericArchetype.MovementPolicyCompositeDefault.nodes") == #src)
    check("LMG part left alone (MBAI had it)", #names("MBAI.FootworkCorpoLMGComposite.nodes") == 1)
    check("log says footwork ON", anyLine(printed, "footwork: ON"))

    -- chasing on knowledge
    local sprint = names("MovementActions.CatchUpSprint_inline3.AND")
    local walk = names("Condition.CatchUpCondition.AND")
    local acc = names("Condition.CatchUpAccuracyCondition.OR")
    local fast = names("Condition.CatchUpAccuracyCondition_inline0.AND")
    check("sprint: never in sight, netrunners hold", has(sprint, "Condition.NotTargetIsVisible") and has(sprint, "Condition.NotAbilityIsNetrunnerArchetype"))
    check("sprint: still goes through the knowledge trigger", has(sprint, "Condition.CatchUpAccuracyCondition"))
    check("sprint trigger: lost track (< 66 %) instead of CR's < 85 %", has(acc, "Condition.NotMinAccuracyValue0dot66")
        and not has(acc, "Condition.NotMinAccuracyValue0dot85"), table.concat(acc, ", "))
    check("sprint trigger: ENC's instant-push clause still there", has(acc, "Condition.CatchUpAccuracyCondition_inline0"))
    check("instant push (< 95 %): reckless only, rest of ENC's clause kept", has(fast, "Condition.AbilityIsReckless")
        and has(fast, "Condition.NotMinAccuracyValue0dot95") and has(fast, "Condition.TargetIsPlayer"), table.concat(fast, ", "))
    check("walk: never in sight, netrunners hold", has(walk, "Condition.NotTargetIsVisible") and has(walk, "Condition.NotAbilityIsNetrunnerArchetype"))
    check("walk: lost track (< 66 %) instead of CR's < 85 %", has(walk, "Condition.NotMinAccuracyValue0dot66")
        and not has(walk, "Condition.NotMinAccuracyValue0dot85"))
    check("sprint/walk: CR's own conditions kept", has(sprint, "Condition.HealthAbove50perc") and has(sprint, "Condition.SniperCatchUpSprint")
        and has(walk, "Condition.HealthAbove50perc") and has(walk, "Condition.TicketCheckCatchUp"))
    check("no distance limit / cautious hold added", not has(sprint, "Condition.TargetAbove12m") and not has(walk, "Condition.TargetAbove3m")
        and not has(walk, "Condition.NotAbilityIsCautious"))
    for _, flat in ipairs({ "MovementActions.CatchUpDistance_inline1.AND", "MovementActions.CatchUpDistance_inline3.OR",
        "MovementActions.CatchUpDistance_inline9.AND" }) do
        check("untouched (move to best range): " .. flat, table.concat(names(flat), ",") == table.concat(flats["__orig_" .. flat], ","))
    end
    check("squad chase cooldown untouched (CR 0.01 s)", flats["Tickets.CatchUp_inline0.duration"] == 0.01)
    check("chasers at once raised: 4 / hard 5", flats["Tickets.CatchUp.maxNumberOfTickets"] == 4 and flats["Tickets.CatchUpHard.maxNumberOfTickets"] == 5)
    check("log: 4/4 lists, 2/2 limits, a third of the fade", anyLine(printed, "4/4 condition lists") and anyLine(printed, "2/2 squad limits")
        and anyLine(printed, "a third of the fade after losing sight (5 s fade: ~1.7 s)"))

    -- sidesteps: the game has no 30 deg cone, the bridge makes one
    local hop = names("MBAI.ThreatHopCommon.AND")
    local hop0 = yamlNestedAt(MBAI_FOOTWORK, "MBAI.ThreatHopCommon", "AND")
    local own = "LocalFixes.MBAIBridge.TargetPOVBelow30deg"
    check("MBAI's real trigger had the 10 deg cone", has(hop0, "Condition.TargetPOVBelow10deg"), table.concat(hop0, ", "))
    check("own 30 deg cone created from the 10 deg one", flats[own .. ".coneAngle"] and flats[own .. ".coneAngle"].Y == 30
        and flats[own .. ".coneAngle"].X == -1 and flats[own .. ".useTargetPOV"] == true)
    check("the game's 10 deg cone itself untouched", flats["Condition.TargetPOVBelow10deg.coneAngle"].Y == 10)
    check("sidestep cone 10 -> 30 deg, in the same slot", has(hop, own) and not has(hop, "Condition.TargetPOVBelow10deg")
        and idx(hop, own) == idx(hop0, "Condition.TargetPOVBelow10deg"), table.concat(hop, ", "))
    check("rest of MBAI's sidestep conditions kept (aim, visible, not in cover, ...)", #hop == #hop0 and has(hop, "Condition.TargetInStatesAim")
        and has(hop, "Condition.TargetIsVisible") and has(hop, "Condition.NotInCover"))
    check("log: cone 30 deg, timing x0.50, script loaded", anyLine(printed, "sidesteps: cone 30 deg, timing x0.50 of MBAI's (MbaiBridge.reds loaded)"))
    check("log: MBAI's live Fireteam settings", anyLine(printed, "EnableFireteam=on, FireteamFlank=on, FireteamSuppressors=on, FireteamProtectors=on, FireteamGrenades=on, FireteamNetrunners=off")
        and anyLine(printed, "FireteamGrenadeGlobalGap=3.0"))
    check("log: MBAI's live Stealth / Acoustics settings", anyLine(printed, "EnableStealth=on, StealthDetection=on, StealthDetectionStrength=2.4, StealthInvestigatingMult=1.5, StealthAlertedMult=1.15")
        and anyLine(printed, "StealthFreeHits=0") and anyLine(printed, "StealthNoise=on") and anyLine(printed, "AcousticFootsteps=on"))
    check("log: MBAI's live Environment settings", anyLine(printed, "EnableEnvironment=on, EnvironmentGunners=on, EnvironmentUploads=on, EnvironmentHeldGrenades=on, EnvironmentVehicleTakeover=on, EnvironmentWarnings=off, EnvironmentAttackInterval=0.75, EnvironmentUploadDuration=2.0, TireTargetingChance=30"))
    for _, l in ipairs(printed) do realPrint("      | " .. l) end
end

print("--- 2. run twice (CET 'Reload all mods'): nothing doubles ---")
do
    local flats, events = makeWorld({ lmgReady = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0)
    flats["MBAI.FootworkSettings.ready"] = false   -- MBAI's onInit resets it on reload
    dofile(BRIDGE); events.onInit(); events.onUpdate(0)
    print = realPrint
    local function n(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    check("selector still once after a reload", count(n("MBAI.FootworkGenericComposite.nodes"), "MBAI.FootworkSelector") == 1)
    check("no duplicate chase conditions after a reload", count(n("MovementActions.CatchUpSprint_inline3.AND"), "Condition.NotTargetIsVisible") == 1
        and count(n("Condition.CatchUpCondition.AND"), "Condition.NotMinAccuracyValue0dot66") == 1
        and count(n("Condition.CatchUpAccuracyCondition_inline0.AND"), "Condition.AbilityIsReckless") == 1)
    check("cone still 30 deg once after a reload", count(n("MBAI.ThreatHopCommon.AND"), "LocalFixes.MBAIBridge.TargetPOVBelow30deg") == 1)
end

print("--- 2b. a game that has its own 30 deg cone: that one is used ---")
do
    local flats, names = run({ lmgReady = true, vanilla30 = true })
    check("game's 30 deg cone used, nothing cloned", has(names("MBAI.ThreatHopCommon.AND"), "Condition.TargetPOVBelow30deg")
        and flats["LocalFixes.MBAIBridge.TargetPOVBelow30deg.coneAngle"] == nil)
end

print("--- 2c. MBAI's settings not published ---")
do
    local _, _, printed = run({ lmgReady = true, noSettings = true })
    check("report says settings are not published", anyLine(printed, "MBAI settings: not published"))
end

print("--- 3. MBAI already set footwork up itself (e.g. without Enemies of NC) ---")
do
    local flats, names = run({ ready = true, lmgReady = true })
    check("MBAI's own composition left alone", #names("MBAI.FootworkGenericComposite.nodes") == 1)
end

print("--- 4. a movement list this bridge does not know ---")
do
    local flats = run({ generic = { "MovementActions.HoldPosition", "GenericArchetype.Success" }, lmgReady = true })
    check("footwork stays off (no guess)", flats["MBAI.FootworkSettings.ready"] == false)
end

print("--- 5. a condition missing on this game version ---")
do
    local flats, names, printed = run({ lmgReady = true, missing = { ["Condition.NotAbilityIsNetrunnerArchetype"] = true } })
    check("missing condition skipped, the rest applied", not has(names("MovementActions.CatchUpSprint_inline3.AND"), "Condition.NotAbilityIsNetrunnerArchetype")
        and has(names("MovementActions.CatchUpSprint_inline3.AND"), "Condition.NotTargetIsVisible"))
    check("report names it", anyLine(printed, "not on this game version: Condition.NotAbilityIsNetrunnerArchetype"))
end

print("--- 6. script half not loaded (MbaiBridge.reds missing or failed to compile) ---")
do
    local flats, names, printed = run({ lmgReady = true, noScript = true })
    check("cone still widened (Lua half)", has(names("MBAI.ThreatHopCommon.AND"), "LocalFixes.MBAIBridge.TargetPOVBelow30deg"))
    check("report says the timing is unchanged and why", anyLine(printed, "timing unchanged - MbaiBridge.reds is not loaded"))
end

-- a stand-in V for the diagnostics; state.sources = who holds Invulnerable on her
local function mockGame(state)
    state.effects = state.effects or {}
    state.observers = state.observers or {}
    local player = {
        GetEntityID = function() return "V" end,
        GetGame = function() return "game" end,
        GetPlayerStateMachineBlackboard = function() return { GetInt = function(_, k) return k == "vitals" and 2 or 1 end } end,
        FenixRebirthIsActive = function() return true end,
        FenixRebirthBlockedBy = function() return state.blocked or "" end,
    }
    Observe = function(cls, fn, cb) state.observers[cls .. "." .. fn] = cb end
    StatusEffectSystem = { ObjectHasStatusEffect = function(_, rid) return state.effects[rid.value] == true end }
    FenixRebirthRuntime = { Get = function() return { IsRebirthPending = function() return state.fenix == true end } end }
    Game = {
        GetPlayer = function() return player end,
        GetStatsSystem = function() return { GetStatValue = function(_, _, stat)
            if stat == "HasSecondHeart" then return state.hasSH or 0 end
            return stat == "IsInvulnerable" and state.inv or 0
        end } end,
        GetGodModeSystem = function() return {
            HasGodMode = function(_, _, e) return e == "Invulnerable" and #state.sources > 0 end,
            GetGodModeSources = function(_, _, e) local o = {} if e == "Invulnerable" then for i, s in ipairs(state.sources) do o[i] = { value = s } end end return o end,
            RemoveGodMode = function(_, _, e, src)
                if e ~= "Invulnerable" then return end
                for i, s in ipairs(state.sources) do if s == src then table.remove(state.sources, i); state.removed[#state.removed + 1] = s; return end end
            end,
        } end,
        GetStatPoolsSystem = function() return { GetStatPoolValue = function() return 100 end } end,
        GetAllBlackboardDefs = function() return { PlayerStateMachine = { Vitals = "vitals", HighLevel = "high" } } end,
    }
    Enum = { new = function(_, v) return v end }
    CName = { new = function(s) return s end }
    gamedataStatType = { IsInvulnerable = "IsInvulnerable", IsBlocking = "IsBlocking", HasSecondHeart = "HasSecondHeart" }
    gamedataStatPoolType = { Health = "Health" }
    TDBID = { ToStringDEBUG = function(x) return x end }
    -- V's status effects reach Lua as text only (CombatAwareness.reds: EffectLines); asking the game for the
    -- objects is an error in this stand-in, so a return of the old way fails the tests
    StatusEffectHelper = { GetAppliedEffects = function() error("status-effect objects must not be fetched into Lua") end }
    LFCombatAwareness = { EffectLines = function() return { "BaseStatusEffect.SecondHeart  left 9999.0 s" } end }
end
local function readFile(name) local f = io.open(name, "r"); local s = f and f:read("a") or ""; if f then f:close() end return s end

print("--- 7. V diagnostics: snapshot after a reload, the 8 s invulnerability watch, the console call ---")
do
    os.remove("vcheck.txt")
    local state = { inv = 1, sources = { "SomeMod" }, removed = {} }
    mockGame(state)
    local flats, events, printed = makeWorld({ lmgReady = true })
    local mod = dofile(BRIDGE)
    events.onInit()
    events.onUpdate(0.016)                                   -- first frame: the work + a snapshot (V is in the world)
    for _ = 1, 10 do events.onUpdate(1.0) end                -- 10 s invulnerable: one watch snapshot at 8 s
    check("an unknown source is never removed (SomeMod stayed 10 s)", #state.removed == 0)
    state.inv, state.sources = 0, {}
    for _ = 1, 3 do events.onUpdate(1.0) end                 -- cleared: nothing more
    local text = mod.vcheck()                                -- console: GetMod("MBAIBridge").vcheck()
    print = realPrint
    local file = readFile("vcheck.txt")
    local function n(pat) local c = 0 for _ in file:gmatch(pat) do c = c + 1 end return c end
    check("snapshot after the mods (re)loaded", n("after the mods %(re%)loaded") == 1)
    check("watch fired once, at 8 s", n("V invulnerable for %d+ s in a row") == 1 and file:find("for 8 s in a row", 1, true) ~= nil)
    check("snapshot names the stat, the god mode and its source", file:find("stat IsInvulnerable 1", 1, true) ~= nil
        and file:find("god mode Invulnerable: true  set by: SomeMod", 1, true) ~= nil)
    check("snapshot lists V's status effects with time left", file:find("BaseStatusEffect.SecondHeart  left 9999.0 s", 1, true) ~= nil)
    check("console call works and returns the text", n("%(console%)") == 1 and type(text) == "string" and text:find("stat IsInvulnerable 0", 1, true) ~= nil)
    check("log points at the file", anyLine(printed, "V check written to MBAIBridge\\vcheck.txt"))
    os.remove("vcheck.txt")
end

print("--- 8. stuck True Cyberpsychosis rampage invulnerability (the 2026-11-30 bug) ---")
do
    os.remove("vcheck.txt")
    local state = { inv = 0, sources = { "TCP_Rampage", "StaticEdge" }, removed = {} }
    mockGame(state)
    local flats, events, printed = makeWorld({ lmgReady = true })
    dofile(BRIDGE)
    events.onInit()
    events.onUpdate(0.016)
    for _ = 1, 14 do events.onUpdate(1.0) end
    local early = #state.removed
    for _ = 1, 6 do events.onUpdate(1.0) end
    print = realPrint
    local file = readFile("vcheck.txt")
    check("not removed before its 15 s limit", early == 0)
    check("removed at 15 s, only TCP_Rampage", #state.removed == 1 and state.removed[1] == "TCP_Rampage", table.concat(state.removed, ","))
    check("the other source (StaticEdge) left on V", #state.sources == 1 and state.sources[1] == "StaticEdge")
    check("snapshot before removing + result line", file:find("TCP_Rampage invulnerability on V for 15 s", 1, true) ~= nil
        and file:find("removed stuck invulnerability TCP_Rampage - V takes damage again", 1, true) ~= nil)
    check("log says so", anyLine(printed, "removed stuck invulnerability TCP_Rampage"))
    os.remove("vcheck.txt")

    -- a normal rampage: 12 s of invulnerability, then gone - nothing removed
    state.sources, state.removed = { "TCP_Rampage" }, {}
    local _, events2 = makeWorld({ lmgReady = true })
    dofile(BRIDGE); events2.onInit(); events2.onUpdate(0.016)
    for _ = 1, 12 do events2.onUpdate(1.0) end
    state.sources = {}
    for _ = 1, 40 do events2.onUpdate(1.0) end
    state.sources = { "TCP_Rampage" }                       -- the next rampage starts its own count
    for _ = 1, 12 do events2.onUpdate(1.0) end
    print = realPrint
    check("normal rampages (12 s each) are left alone", #state.removed == 0)
    os.remove("vcheck.txt")
end

print("--- 9. death / revive watch (why Fenix Rebirth did or did not step in) ---")
do
    os.remove("vcheck.txt")
    local state = { inv = 0, sources = {}, removed = {}, hasSH = 1 }
    mockGame(state)
    local flats, events, printed = makeWorld({ lmgReady = true })
    dofile(BRIDGE)
    events.onInit()
    events.onUpdate(0.016)
    events.onUpdate(1.0)
    state.effects["BaseStatusEffect.SecondHeart"] = true          -- Second Heart revives V
    events.onUpdate(1.0); events.onUpdate(1.0)                     -- noted once, not every second
    state.effects["BaseStatusEffect.SecondHeart"] = nil
    state.effects["BaseStatusEffect.SecondHeartCooldown"] = true
    events.onUpdate(1.0)
    state.fenix = true                                            -- later: Fenix Rebirth rebirth
    events.onUpdate(1.0); events.onUpdate(1.0)
    state.fenix = false
    state.blocked = " scene"                                      -- later: a real death, Fenix blocked
    local onDeath = state.observers["PlayerPuppet.OnDeath"]
    if onDeath then onDeath({}, {}) end
    print = realPrint
    local file = readFile("vcheck.txt")
    local function n(s) local c, i = 0, 1 while true do local a = file:find(s, i, true) if not a then return c end c = c + 1; i = a + 1 end end
    check("observer on PlayerPuppet.OnDeath registered", onDeath ~= nil)
    check("reload snapshot says Second Heart is ready", file:find("Second Heart ready: true", 1, true) ~= nil)
    check("Second Heart revive noted once", n("Second Heart revived V") == 1)
    check("Fenix rebirth noted once", n("Fenix Rebirth started a rebirth") == 1)
    check("real death recorded with Fenix's block reason and Second Heart state", n("V DIED - no revive") == 1
        and file:find("blocked by: ' scene'", 1, true) ~= nil and file:find("Second Heart ready: false", 1, true) ~= nil
        and file:find("ForceKill on V: false", 1, true) ~= nil)
    Game, Enum, CName, StatusEffectHelper, TDBID, Observe, StatusEffectSystem, FenixRebirthRuntime = nil, nil, nil, nil, nil, nil, nil, nil
    os.remove("vcheck.txt")
end

print("--- 10. sight: MBAI's side vision follows the game's (Enemy Vision), by rank, and keeps following ---")
do
    local flats, events, printed = makeWorld({ lmgReady = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    local near = function(a, b) return math.abs(a - b) < 0.01 end
    check("close side shape = the game's (225 deg to 30 m, was 224 deg to 2.5 m)", flats["MBAI.VisionClosePeripheral.angle"] == 225
        and flats["MBAI.VisionClosePeripheral.range"] == 30)
    check("mid side shape, ordinary enemy = the game's range, MBAI's angle when wider (136 deg to 100 m)", flats["MBAI.VisionStandardMediumPeripheral.angle"] == 136
        and near(flats["MBAI.VisionStandardMediumPeripheral.range"], 100))
    check("mid side shape, highest rank: MBAI's scaling kept (+16 deg, x1.29)", flats["MBAI.VisionHighestMediumPeripheral.angle"] == 152
        and near(flats["MBAI.VisionHighestMediumPeripheral.range"], 100 * 28.8 / 22.4), tostring(flats["MBAI.VisionHighestMediumPeripheral.range"]))
    check("the game's own shapes untouched", flats["Senses.PeripheralClose.range"] == 30 and flats["Senses.PeripheralMedium.angle"] == 135)
    check("side detection rate raised to 0.6 (perception)", flats["MBAI.VisionClosePeripheral.detectionMultiplier"] == 0.6
        and flats["MBAI.VisionEliteMediumPeripheral.detectionMultiplier"] == 0.6 and flats["Senses.PeripheralMedium.detectionMultiplier"] == 0.6)
    check("speeds: an ordinary enemy in combat 400 -> 1800, the highest rank x1.2, relaxed 800", flats["MBAI.VisionStandardCombat.detectionFactor"] == 1800
        and near(flats["MBAI.VisionHighestCombat.detectionFactor"], 2160) and flats["MBAI.VisionStandardRelaxed.detectionFactor"] == 800
        and near(flats["MBAI.VisionOfficerAlerted.detectionFactor"], 1430))
    check("forward cones from MBAI's own: x1.15 range, +10 deg", near(flats["MBAI.VisionStandardCalmForward.range"], 41.4)
        and flats["MBAI.VisionStandardCalmForward.angle"] == 100 and near(flats["MBAI.VisionHighestCombatForward.range"], 82.8)
        and flats["MBAI.VisionHighestCombatForward.angle"] == 146)
    check("detection reaches 60 m", flats["Senses.DefaultDetectionCurve.maxDistance"] == 60 and flats["Senses.AttentionDetectionCurve.maxDistance"] == 60)
    check("reaction: squad joins after 0.8 s, second call 1.3 s, first round 0.1 s (a mod's 0 kept), arms 360 deg/s, snipers kept",
        flats["AIGeneralSettings.avoidCombatBuffer"] == 0.8 and flats["AIGeneralSettings.callingAlliesToCombatDelay"] == 1.3
        and flats["ShootActions.DefaultSubActionShootWithWeapon.delay"] == 0.1 and flats["ShootActions.SubActionShootWithWeaponFromHip.delay"] == 0.0
        and flats["LookatPreset.Gang_Rifle_Arms_LootAt.transitionSpeed"] == 360 and flats["LookatPreset.Corpo_Shotgun_Arms_LootAt.transitionSpeed"] == 360
        and flats["LookatPreset.Gang_Sniper_Arms_LootAt.transitionSpeed"] == 120)
    check("report: perception lines", anyLine(printed, "perception: speed: MBAI's sight presets take the game's") and anyLine(printed, "an ordinary enemy in combat had 400")
        and anyLine(printed, "shapes: side rate at least 0.60") and anyLine(printed, "reaction: squad joins after 0.8 s"))
    check("report line", anyLine(printed, "sight: MBAI's side vision follows the game's (Enemy Vision): close 225 deg to 30.0 m, mid 135 deg to 100 m") and anyLine(printed, "12/12 values"))
    -- night falls: Enemy Vision writes its night values; the bridge follows within 5 s
    flats["Senses.PeripheralClose.angle"], flats["Senses.PeripheralClose.range"] = 175, 20
    flats["Senses.PeripheralMedium.angle"], flats["Senses.PeripheralMedium.range"] = 85, 70
    for _ = 1, 4 do events.onUpdate(1.0) end
    check("not before the next check", flats["MBAI.VisionClosePeripheral.angle"] == 225)
    for _ = 1, 2 do events.onUpdate(1.0) end
    print = realPrint
    check("night values followed, but never narrower than MBAI's own (close 175 -> 224, mid 85 -> 136 / 152; ranges 20 m, 70 m)", flats["MBAI.VisionClosePeripheral.angle"] == 224
        and flats["MBAI.VisionClosePeripheral.range"] == 20 and flats["MBAI.VisionStandardMediumPeripheral.angle"] == 136
        and flats["MBAI.VisionHighestMediumPeripheral.angle"] == 152
        and near(flats["MBAI.VisionEliteMediumPeripheral.range"], 70 * 27.2 / 22.4))
    check("the change is logged", anyLine(printed, "close 175 deg to 20.0 m, mid 85 deg to 70 m"))

    local f2 = run({ lmgReady = true, gameRate = 1.0 })
    check("a higher detection rate of the game's is taken over, on every rank", f2["MBAI.VisionStandardMediumPeripheral.detectionMultiplier"] == 1.0
        and f2["MBAI.VisionHighestMediumPeripheral.detectionMultiplier"] == 1.0 and f2["MBAI.VisionClosePeripheral.detectionMultiplier"] == 0.6)
    local _, _, p3 = run({ lmgReady = true, noVision = true })
    check("without MBAI's shapes: says so, nothing else", anyLine(p3, "sight: Much Better AI's sight shapes are not there"))
end

print("--- 11. temperaments: balanced and defensive are their own types again ---")
do
    local flats, names, printed = run({ lmgReady = true })
    check("balanced: its own package and prerequisite", flats["Ability.IsBalanced.abilityPackage"].value == "Ability.IsBalanced_inline1"
        and table.concat(names("Ability.IsBalanced.prereqsForUse"), ",") == "Ability.IsBalanced_inline0")
    check("defensive: its own package and prerequisite", flats["Ability.IsDefensive.abilityPackage"].value == "Ability.IsDefensive_inline1"
        and table.concat(names("Ability.IsDefensive.prereqsForUse"), ",") == "Ability.IsDefensive_inline0")
    check("report: 2/2 restored", anyLine(printed, "temperaments: 2/2 restored"))
    local _, _, p2 = run({ lmgReady = true, noCR = true })
    check("without Combat Revolution's change: left alone, said so", anyLine(p2, "IsBalanced: already its own type"))
end

print("--- 12. entries: chase ticket, push out of cover, flash and smoke ---")
do
    local flats, events, printed = makeWorld({ lmgReady = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)     -- and once more, as after "Reload all mods"
    print = realPrint
    local function names(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    for _, t in ipairs({ "Tickets.CatchUp", "Tickets.CatchUpHard", "Tickets.CatchUpEasy" }) do
        local a = names(t .. ".activationCondition")
        check(t .. ": no longer only the enemy closest to V; its other rule kept", not has(a, "Condition.SquadClosestToCombatTarget")
            and has(a, "Tickets.CatchUp_inline3") and #a == 1, table.concat(a, ", "))   -- all three share that rule
    end
    local stop = names("CoverSprintToTargetNextPhaseOROR.OR")
    check("push out of cover: no longer ends on first sight", not has(stop, "Condition.TargetIsVisible") and not has(stop, "Condition.MinAccuracyValue0dot95"),
        table.concat(stop, ", "))
    check("push out of cover: ends on seen-from-close or next to V, each once", count(stop, "LocalFixes.Push.SeenAndClose") == 1
        and count(stop, "Condition.TargetBelow4m") == 1)
    check("push out of cover: Enemies of NC's other stop rules kept", has(stop, "Condition.PathFindingFailed") and has(stop, "Condition.TargetInVehicle")
        and has(stop, "Condition.AIMoveCommand"))
    check("the stop rule = sees V and within 8 m", table.concat(names("LocalFixes.Push.SeenAndClose.AND"), ",") == "Condition.TargetIsVisible,Condition.TargetBelow8m")
    local t2, t3, t1, tech = names("T2RangedAbilityGrp.abilities"), names("T3FastShotAbilityGrp.abilities"), names("T1RangedAbilityGrp.abilities"), names("T2TechieAbilityGrp.abilities")
    check("rank 2 gunners: flash, once; no smoke", count(t2, "Ability.CanUseFlashbangGrenades") == 1 and not has(t2, "Ability.CanUseSmokeGrenades"))
    check("rank 3 fast shotgunners: flash and smoke, once each", count(t3, "Ability.CanUseFlashbangGrenades") == 1 and count(t3, "Ability.CanUseSmokeGrenades") == 1)
    check("rank 1 gets none; Techies unchanged", not has(t1, "Ability.CanUseFlashbangGrenades") and count(tech, "Ability.CanUseFlashbangGrenades") == 1)
    check("everything Enemies of NC gave rank 2 gunners is still there", has(t2, "Ability.CanUseGrenades") and has(t2, "Ability.CanCatchUp") and has(t2, "Ability.IsTier2Archetype"))
    check("sprint out of cover: 30 -> 8 s, Sandevistan 15 -> 5 s", flats["CoverCatchUpSprintCooldown.duration"] == 8 and flats["CoverCatchUpSandySprintCooldown.duration"] == 5)
    local sc, so = names("MovementActions.SprintToCover_inline1.AND"), names("MovementActions.SprintToCover_inline4.OR")
    check("sprint to cover: 12 / 15 m -> 7 / 7 m, stop 7 / 12 m -> 5 / 8 m, the rest of the lists kept", has(sc, "Condition.TargetAbove7m")
        and has(sc, "Condition.SelectedCoverToTargetAbove7m") and not has(sc, "Condition.TargetAbove12m") and has(sc, "Condition.TargetToOptSelectedCoverBelow160deg")
        and has(so, "Condition.TargetBelow5m") and #so == 2)
    local lc = names("Condition.CatchUpFromCoverCondition.AND")
    check("leave cover to chase (scripts not loaded): chase ticket, not cautious, V lost ~5 s or reckless; Enemies of NC's own kept", has(lc, "LocalFixes.Cover.LeaveWhenLostOrBreacher")
        and has(lc, "Condition.TicketCheckCatchUp") and has(lc, "Condition.NotAbilityIsCautious") and has(lc, "Condition.NotTargetIsVisible") and #lc == 7, table.concat(lc, ", "))
    local lo = names("LocalFixes.Cover.LeaveWhenLostOrBreacher.OR")
    check("... the OR: knowledge < 66 % or reckless", has(lo, "Condition.NotMinAccuracyValue0dot66") and has(lo, "Condition.AbilityIsReckless"), table.concat(lo, ", "))
    local fs = run({ lmgReady = true, breach = true })
    local function namesIn(f, flat) local o = {} for i, r in ipairs(f[flat]) do o[i] = r.value end return o end
    local lc2, lo2 = namesIn(fs, "Condition.CatchUpFromCoverCondition.AND"), namesIn(fs, "LocalFixes.Cover.LeaveWhenLostOrBreacher.OR")
    check("leave cover to chase (scripts loaded): + not wary; the OR takes breachers", has(lc2, "LocalFixes.KillZone.NotWary") and #lc2 == 8
        and has(lo2, "LocalFixes.Breach.RecklessOrBreacher"), table.concat(lc2, ", ") .. " | " .. table.concat(lo2, ", "))
    local pu = names("CoverSprintToTargetActionAND.AND")
    check("push out of cover: V lost ~2 s or a breacher, no more 95 %", has(pu, "LocalFixes.Cover.PushWhenLostOrBreacher") and not has(pu, "Condition.NotMinAccuracyValue0dot95"))
    check("cover numbers: from 5 m of V, new cover every 3 s, 2 s after a push, given up after 2 hits, x6", flats["Condition.SelectedCoverToTargetAbove7m.distance"].X == 5
        and flats["coverSelectionParameters.ThreatDistance.threatMinDistance"] == 5 and flats["coverSelectionParameters.MediumRingThreatDistance.threatMinDistance"] == 5
        and flats["CoverActions.SetDesiredCoverCooldown.duration"] == 3 and flats["CoverCatchUpDelaySelectCoverCooldown.duration"] == 2
        and flats["coverSelectionParameters.UtilityLoss.hitsTakenToClearScoreCover"] == 2 and flats["coverSelectionParameters.UtilityLoss.utilityLossMultiplier"] == 6)
    check("cover: report lines", anyLine(printed, "cover: leave cover to chase: chase ticket, not cautious, V lost (a third of the fade) or a breacher (3 added)")
        and anyLine(printed, "push out of cover: V lost (15 % of the fade) or a breacher - 3/3"))
    check("sprint to cover: report line", anyLine(printed, "sprint to cover: from V 7 m away (game 12)") and anyLine(printed, "- 3 conditions in 2 lists"))
    check("report line", anyLine(printed, "entries: chase ticket no longer closest-only on 3/3 tickets; push out of cover carries on until V is seen within 8 m or is 4 m away; flash / smoke on 9/9 ability groups (14 added)"))
    local f2 = run({ lmgReady = true, sprintCooldown = 6 })
    check("a cooldown already shorter is never raised", f2["CoverCatchUpSprintCooldown.duration"] == 6)
    local _, _, p3 = run({ lmgReady = true, noEncPush = true })
    check("without Enemies of NC's push: said so, the rest applied", anyLine(p3, "push out of cover: Enemies of NC's is not there") and anyLine(p3, "3/3 tickets"))
end

print("--- 13. breach: who takes the instant push ---")
do
    local flats, names, printed = run({ lmgReady = true, breach = true })
    local fast = names("Condition.CatchUpAccuracyCondition_inline0.AND")
    check("instant push: reckless-or-breacher instead of reckless only", has(fast, "LocalFixes.Breach.RecklessOrBreacher")
        and not has(fast, "Condition.AbilityIsReckless") and has(fast, "Condition.NotMinAccuracyValue0dot95") and has(fast, "Condition.TargetIsPlayer"),
        table.concat(fast, ", "))
    check("reckless enemies still qualify", table.concat(names("LocalFixes.Breach.RecklessOrBreacher.OR"), ",") == "Condition.AbilityIsReckless,LocalFixes.Breach.IsBreacher")
    check("breacher = has the marker (not inverted, no leftover camo check)", flats["LocalFixes.Breach.IsBreacher.statusEffect"].value == "BaseStatusEffect.LF_BreachPush"
        and flats["LocalFixes.Breach.IsBreacher.invert"] == false)
    check("the game's camo check itself untouched", flats["Condition.NotCloaked.statusEffect"].value == "BaseStatusEffect.Cloaked" and flats["Condition.NotCloaked.invert"] == true)
    check("still 4/4 lists in the report", anyLine(printed, "4/4 condition lists") and anyLine(printed, "those a breach releases"))
    local mt = names("Condition.MeleeTicketConditions_inline0.AND")
    check("melee ticket: a breacher is never refused for being cautious / defensive and far (one 'not a breacher' added, the rule kept)",
        #mt == 3 and mt[1] == "Condition.MeleeTicketConditions_inline1" and mt[2] == "Condition.MeleeTicketConditions_inline3" and mt[3] == "LocalFixes.Breach.NotBreacher"
        and flats["LocalFixes.Breach.NotBreacher.statusEffect"].value == "BaseStatusEffect.LF_BreachPush" and flats["LocalFixes.Breach.NotBreacher.invert"] == true,
        table.concat(mt, ", "))
    check("melee ticket: report line", anyLine(printed, "melee tickets: 1/1 list (1 change(s))"))

    -- the script half goes missing (did not compile): back to reckless only on the next load
    local flats2, events2, printed2 = makeWorld({ lmgReady = true, breach = true })
    dofile(BRIDGE); events2.onInit(); events2.onUpdate(0.016)
    LFBreachRules = nil
    dofile(BRIDGE); events2.onInit(); events2.onUpdate(0.016)
    print = realPrint
    local fast2 = {} for i, r in ipairs(flats2["Condition.CatchUpAccuracyCondition_inline0.AND"]) do fast2[i] = r.value end
    check("script half gone: reckless only again, once", count(fast2, "Condition.AbilityIsReckless") == 1 and not has(fast2, "LocalFixes.Breach.RecklessOrBreacher"),
        table.concat(fast2, ", "))
    check("and the report says why", anyLine(printed2, "no breach: Breach.reds is not loaded"))
end

print("--- 14. report: script halves, and the Marksmanship warning ---")
do
    local _, _, printed = run({ lmgReady = true, scripts = true, flanks = true })
    check("all script halves reported on", anyLine(printed, "scripts: gait mix on, breach on, faction temperaments on, MBAI flanks unblocked"))
    check("and the four modules", anyLine(printed, "modules: officers on, faction doctrine on, punish pushes on, kill-zone memory on"))
    check("wounded: without Relentless the game's own markers", anyLine(printed, "wounded and rescuers: left out of pushes (Relentless Live Dismemberment not installed"))
    local _, _, pr = run({ lmgReady = true, scripts = true, flanks = true, relentless = true })
    check("wounded: Relentless found", anyLine(pr, "wounded and rescuers: left out of pushes (Relentless Live Dismemberment found"))
    local _, _, pn = run({ lmgReady = true })
    check("wounded: script half missing is said", anyLine(pn, "wounded and rescuers: NOT loaded (Wounded.reds)"))
    check("no warning while MBAI's Marksmanship is off", not anyLine(printed, "WARNING"))
    local _, _, p2 = run({ lmgReady = true, scripts = true, flanks = true, marksmanship = true })
    check("warning when MBAI's Marksmanship is on with the patch in", anyLine(p2, "WARNING: MBAI's Marksmanship is ON"))
    local _, _, p3 = run({ lmgReady = true })
    check("nothing loaded: says so for each", anyLine(p3, "scripts: gait mix NOT loaded, breach NOT loaded, faction temperaments NOT loaded, MBAI flanks still blocked by Immersive Shooting AI"))
    check("MBAI's ability switches are in the report", anyLine(p3, "EnableCapabilityDoctrine=off, CapabilityOpticalCamo=?"))
end

print("--- 15. kill-zone memory: wary enemies hold ---")
do
    local flats, events, printed = makeWorld({ lmgReady = true, breach = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)     -- and once more, as after "Reload all mods"
    local function names(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    local wary = "LocalFixes.KillZone.NotWary"
    check("the condition = does NOT carry the wary marker", flats[wary .. ".statusEffect"].value == "BaseStatusEffect.LF_Wary" and flats[wary .. ".invert"] == true)
    check("catch-up sprint and walk wait while wary, once each", count(names("MovementActions.CatchUpSprint_inline3.AND"), wary) == 1
        and count(names("Condition.CatchUpCondition.AND"), wary) == 1)
    check("the earlier chase rules are still there", has(names("MovementActions.CatchUpSprint_inline3.AND"), "Condition.NotTargetIsVisible")
        and has(names("Condition.CatchUpCondition.AND"), "Condition.NotMinAccuracyValue0dot66"))
    for _, a in ipairs({ "CoverSprintToTargetAction", "CoverWalkToTargetAction", "CoverSandySprintToTargetAction" }) do
        local l = names(a .. "AND.AND")
        check(a .. ": waits while wary, once; Enemies of NC's own conditions kept (its 95 % trigger now the cover rule's)", count(l, wary) == 1
            and has(l, "Condition.AbilityCanSprint") and has(l, "LocalFixes.Cover.PushWhenLostOrBreacher")
            and not has(l, "Condition.NotMinAccuracyValue0dot95"), table.concat(l, ", "))
    end
    check("report line", anyLine(printed, "kill zone: wary enemies hold - no catch-up, and 3/3 of Enemies of NC's ways out of cover"))
    -- the script half goes missing: taken out again on the next load
    LFKillZone = nil
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    print = realPrint
    check("script half gone: the condition is taken out of every list again", count(names("MovementActions.CatchUpSprint_inline3.AND"), wary) == 0
        and count(names("Condition.CatchUpCondition.AND"), wary) == 0 and count(names("CoverWalkToTargetActionAND.AND"), wary) == 0)
    check("and the report says why", anyLine(printed, "kill zone: not wired (KillZone.reds is not loaded)"))
end

print("--- 16. reload discipline and cover spacing ---")
do
    local flats, events, printed = makeWorld({ lmgReady = true, breach = true, reload = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)     -- and once more, as after "Reload all mods"
    print = realPrint
    local function names(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    local mark = "LocalFixes.Reload.Marked"
    check("the condition = DOES carry the reload marker", flats[mark .. ".statusEffect"].value == "BaseStatusEffect.LF_ReloadNow" and flats[mark .. ".invert"] == false)
    local low = names("Condition.AmmoCountBelowHalf.OR")
    check("added once to the game's ammo check; its own two checks kept", count(low, mark) == 1 and #low == 3 and has(low, "Condition.AmmoCountBelowHalf_inline0")
        and has(low, "Condition.AmmoCountBelowHalf_inline1"), table.concat(low, ", "))
    check("report line", anyLine(printed, "reload discipline: a marked enemy may top up early"))
    check("cover spacing raised: 1.5 m never, 4.5 m marked down", flats["coverSelectionParameters.DistanceFromOthers.minimalDistance"] == 1.5
        and flats["coverSelectionParameters.DistanceFromOthers.minimalPreferredDistance"] == 4.5)
    check("and reported with the old values", anyLine(printed, "cover spacing: no cover within 1.5 m of a squadmate (was 0.8), marked down within 4.5 m (was 3.0)"))
    check("melee: five may close at once, raised from Combat Revolution's three", flats["Tickets.MeleeApproach.maxNumberOfTickets"] == 5
        and anyLine(printed, "melee approach: 5 melee enemies may close on V at the same time"))
    -- the script half goes missing: the marker comes out of the ammo check again
    LFReload = nil
    printed = {}
    local _, ev2, p2 = nil, events, nil
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    print = realPrint
    check("script half gone: taken out again", count(names("Condition.AmmoCountBelowHalf.OR"), mark) == 0 and #names("Condition.AmmoCountBelowHalf.OR") == 2)
    -- another mod already spaces them wider: never lowered
    local f3, e3, p3 = makeWorld({ lmgReady = true, breach = true, reload = true, spacingNever = 2.0 })
    dofile(BRIDGE); e3.onInit(); e3.onUpdate(0.016)
    print = realPrint
    check("a wider spacing set by someone else is kept", f3["coverSelectionParameters.DistanceFromOthers.minimalDistance"] == 2.0)
    -- a game without the ammo check or the spacing rule: said, nothing else breaks
    local f4, e4, p4 = makeWorld({ lmgReady = true, breach = true, reload = true, noAmmoCheck = true, noSpacing = true })
    dofile(BRIDGE); e4.onInit(); e4.onUpdate(0.016)
    print = realPrint
    check("no ammo check on this game: said", anyLine(p4, "reload discipline: not wired (the game's ammo check"))
    check("no spacing rule on this game: said", anyLine(p4, "cover spacing: the game's spacing rule was not found"))
    local f5, e5, p5 = makeWorld({ lmgReady = true, breach = true, reload = true, meleeTickets = 8 })
    dofile(BRIDGE); e5.onInit(); e5.onUpdate(0.016)
    print = realPrint
    check("melee: a higher number set by someone else is kept", f5["Tickets.MeleeApproach.maxNumberOfTickets"] == 8)
    local f6, e6, p6 = makeWorld({ lmgReady = true, breach = true, reload = true, noMeleeTicket = true })
    dofile(BRIDGE); e6.onInit(); e6.onUpdate(0.016)
    print = realPrint
    check("melee: no such ticket on this game: said", anyLine(p6, "melee approach: the game's approach ticket was not found"))
end

print("--- 16b. an ordered grenade on open ground ---")
do
    local flats, events, printed = makeWorld({ lmgReady = true, breach = true, reload = true, scripts = true })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)     -- and once more, as after "Reload all mods"
    print = realPrint
    local function names(flat) local o = {} for i, r in ipairs(flats[flat]) do o[i] = r.value end return o end
    local own = names("LocalFixes.Grenade.OrderedThrow.AND")
    check("the ordered throw asks for distance and facing, room behind and a gun - nothing else", #own == 3 and own[1] == "Condition.ThrowGrenadeCondition_inline0"
        and has(own, "Condition.CalculatePathStraightToTarget1mBack") and has(own, "Condition.HasRangedWeapon"), table.concat(own, ", "))
    local all = true
    for _, k in ipairs({ "Frag", "Flash", "EMP", "Biohazard", "Incendiary" }) do
        local l = names("ItemHandling.CommandThrowGrenade" .. k .. "_inline1.AND")
        if not (#l == 2 and has(l, "LocalFixes.Grenade.OrderedThrow") and not has(l, "Condition.ThrowGrenadeCondition") and has(l, "Condition.AbilityCanUse" .. k .. "Grenades")) then all = false end
    end
    check("all five command throws use it, each keeps its own ability check", all)
    check("the game's own condition is untouched (ordinary throws as before)", #names("Condition.ThrowGrenadeCondition.AND") == 5)
    check("report line", anyLine(printed, "ordered grenade: thrown on open ground too - 5/5"))
    LFGrenade = nil                                             -- the script half goes missing: put back
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    print = realPrint
    check("script half gone: the command throws use the game's condition again", has(names("ItemHandling.CommandThrowGrenadeFlash_inline1.AND"), "Condition.ThrowGrenadeCondition")
        and not has(names("ItemHandling.CommandThrowGrenadeFlash_inline1.AND"), "LocalFixes.Grenade.OrderedThrow"))
    local f2, e2, p2 = makeWorld({ lmgReady = true, breach = true, reload = true, scripts = true, noThrow = true })
    dofile(BRIDGE); e2.onInit(); e2.onUpdate(0.016)
    print = realPrint
    check("a game without that condition: said, nothing else breaks", anyLine(p2, "ordered grenade: the game's throw condition was not found"))
end

print("--- 17. report: the four new modules ---")
do
    local _, _, printed = run({ lmgReady = true, scripts = true, flanks = true, mbaiStealth = true })
    check("all four on, check-ins through Much Better AI", anyLine(printed, "modules: breach grenade on, different doors on, reload discipline on, missing check-ins on (alerts go through Much Better AI"))
    local _, _, p2 = run({ lmgReady = true, scripts = true, flanks = true })
    check("without MBAI's stealth stage: the game's own alert", anyLine(p2, "missing check-ins on (the game's own body alert)"))
    local _, _, p3 = run({ lmgReady = true })
    check("script halves missing: said", anyLine(p3, "modules: breach grenade NOT loaded, different doors NOT loaded, reload discipline NOT loaded, missing check-ins NOT loaded"))
    check("melee sprint and evasive approach reported", anyLine(printed, "modules: melee sprint on, evasive approach on")
        and anyLine(p3, "modules: melee sprint NOT loaded, evasive approach NOT loaded"))
end

print("--- 18. review 2026-12-02: Combat Revolution's trigger overwrite, the cover hacks ---")
do
    local _, names = run({ lmgReady = true, crOr = true })
    local acc = names("Condition.CatchUpAccuracyCondition.OR")
    check("CR's overwrite (95 % alone): the instant-push clause put back once, 95 % made the bridge's lost-track rule", count(acc, "Condition.CatchUpAccuracyCondition_inline0") == 1
        and has(acc, "Condition.NotMinAccuracyValue0dot66") and not has(acc, "Condition.NotMinAccuracyValue0dot95"), table.concat(acc, ", "))

    local hacks = { "NetrunnerActions.CoverHackSelector", "NetrunnerActions.CoverHackDeath", "NetrunnerActions.CoverHackBuffCamo" }
    local flats, events, printed = makeWorld({ lmgReady = true, cover = hacks, coverList = { "CoverActions.CoverSuccessWhileHacking",
        "CoverActions.CoverPeekSelector", "NetrunnerActions.CoverHackDeath", "CoverActions.CoverShootSelector", "GenericArchetype.Success" } })
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)
    dofile(BRIDGE); events.onInit(); events.onUpdate(0.016)     -- and once more, as after "Reload all mods"
    print = realPrint
    local c = {} for i, r in ipairs(flats["CoverActions.CoverBehaviorComposite.nodes"]) do c[i] = r.value end
    local peek = idx(c, "CoverActions.CoverPeekSelector")
    check("cover hacks: the missing two right after the peek entry, in the list's order", c[peek + 1] == "NetrunnerActions.CoverHackSelector"
        and c[peek + 2] == "NetrunnerActions.CoverHackBuffCamo", table.concat(c, ", "))
    check("cover hacks: none twice after a reload, nothing else lost", #c == 7 and count(c, "NetrunnerActions.CoverHackDeath") == 1
        and count(c, "NetrunnerActions.CoverHackSelector") == 1 and has(c, "CoverActions.CoverShootSelector") and c[#c] == "GenericArchetype.Success",
        table.concat(c, ", "))
    check("cover hacks: hacks this game lacks are not added", not has(c, "NetrunnerActions.CoverHackOverload"))
    check("cover hacks: reported", anyLine(printed, "cover hacks: 2 of Combat Revolution's hacks back") and anyLine(printed, "cover hacks: all in the cover list already"))

    local f2, e2, p2 = makeWorld({ lmgReady = true, cover = hacks, coverList = { "CoverActions.CoverShootSelector", "GenericArchetype.Success" } })
    dofile(BRIDGE); e2.onInit(); e2.onUpdate(0.016)
    print = realPrint
    check("cover hacks: another mod's layout (no peek entry) is left alone", #f2["CoverActions.CoverBehaviorComposite.nodes"] == 2
        and anyLine(p2, "no peek entry in the cover list"))
end

print(string.format("\n%d passed, %d failed", passes, failures))
if failures > 0 then error("test failures: " .. failures) end
