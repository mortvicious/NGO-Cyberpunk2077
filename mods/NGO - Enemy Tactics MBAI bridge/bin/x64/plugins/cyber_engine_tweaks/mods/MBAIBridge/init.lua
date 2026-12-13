-- MBAI Bridge - lets Much Better AI's tactics run next to Enemies of Night City and Combat Revolution (AI only).
-- LOCAL FIX (2026-11-30), part of "Local Fixes - Game 2.5 compatibility". Changes no file of those mods.
-- House rule for this file: values may be tuned harder freely, never easier unless that exact behaviour was
-- reported as a problem.
--
-- 1. FOOTWORK. Much Better AI only switches on its movement (pursue / improve position / contact approach,
--    cover choice; Fireteam flanks use the same driver) if GenericArchetype.MovementPolicyCompositeDefault
--    still lists its nodes in the vanilla order. Enemies of NC rewrites that list before MBAI starts (its own
--    CatchUpSelector, ShotgunnerCatchUpSelector and ring selectors), so MBAI gives up quietly - "native
--    movement retained", a warning that only shows with its debug log - and enemies run ENC / Combat
--    Revolution movement instead. Here the same composition is done against whatever list is there: MBAI's
--    selector goes in front of the first catch-up selector (vanilla or ENC), behind the four "busy" guards
--    (hacking, charging, locomotion malfunction, interruption), which is where MBAI puts it on vanilla.
--    Nothing is touched when MBAI managed on its own.
--
-- 2. CHASING ON KNOWLEDGE, NOT SIGHT. The "accuracy" in the game's catch-up conditions is not hit rate: it is how
--    well the enemy knows where V is (TargetTrackingExtension tracked location; above 0.9 counts as seeing her).
--    For ordinary enemies it fades from 1 to 0 over 15 s after they lose sight of her (TargetTracking.
--    DefaultPreset). Combat Revolution pushed at < 85 % and Enemies of NC at < 95 % for anyone targeting V, so a
--    peek-and-duck got the corner rushed within a second. Now:
--      - nobody runs a catch-up at V while she is in sight; netrunners stay and hack;
--      - while they still know where she is (KNOWLEDGE_TRIGGER, about 5 s after each peek) they hold their
--        angle and MBAI's Footwork looks for a new firing line instead; once they have lost track, up to
--        4 (5 on hard) of the nearest come to clear her spot;
--      - reckless enemies keep Enemies of NC's instant push (< 95 %): they are the entry fraggers.
--    Untouched: shotgunner / reckless rushes of Enemies of NC, moving to best range, Sandevistan dashes,
--    Combat Revolution's 0.01 s squad cooldown, every dodge and strafe value.
--
-- 3. SIDESTEPS. MBAI's "threat hop" (sudden sidestep when V aims at an enemy that is out of cover) triggers in a
--    wider cone (HOP_CONE_DEG: as V swings onto them, not only once her crosshair is on them), and with the script
--    half (r6\scripts\LocalFixes_Game25\MbaiBridge.reds) its per-rank timing is halved. Strafes unchanged.
--
-- 4. V DIAGNOSTICS: vcheck.txt in this folder, and a safety net for invulnerability other mods leave stuck on V
--    (True Cyberpsychosis' "TCP_Rampage", 2026-11-30) - see "V diagnostics" below.
--
-- Runs once on the first frame after every mod's onInit (MBAI and ENC both write these records in theirs),
-- and again after CET's "Reload all mods". Report: lines starting with [MBAI bridge] in scripting.log, and
-- bridge_report.txt in this folder.

-- 5. SIGHT (2026-11-30). MBAI's Tiered Vision gives ordinary enemies its own sight shapes, which do not follow the
--    game's side-vision records - the ones the Enemy Vision mod (and Enemies of NC's "peripheral range") tune. With
--    Tiered Vision on, those settings stopped counting and enemies saw far less to the sides. The bridge copies the
--    live angle and range of Senses.PeripheralClose / PeripheralMedium into MBAI's shapes, keeps MBAI's scaling by
--    rank on top, and follows changes (Enemy Vision's day / night switch) every few seconds.
--
-- 6. TEMPERAMENTS (2026-11-30). Combat Revolution makes "balanced" and "defensive" enemies use the reckless
--    package, so most enemies count as reckless. The bridge points both back at their own records: every enemy is
--    again the type the game gave it. (r6\scripts\LocalFixes_Game25\Temperament.reds adds a faction layer.)
--
-- 7. ENTRIES (2026-11-30). Enemies came for V's cover one at a time through the same gap:
--      - the squad's chase ticket only went to the enemy closest to V (Combat Revolution kept that rule): removed,
--        so the 4 / 5 chasers of point 2 really come together;
--      - Enemies of NC's push out of cover stopped the moment the enemy saw V - in the doorway. It now carries on
--        until the enemy sees V from close up, or is next to her;
--      - only Techies had flash and smoke grenades: ordinary gunners and shotgunners of rank 2 and 3 get them too
--        (MBAI's Fireteam throws a flash ahead of a flanker and smoke for an advancing ally);
--      - a breach (r6\scripts\LocalFixes_Game25\Breach.reds): when V holds one spot unseen, or is blinded, a few
--        enemies are released at the same moment and take the instant push that reckless enemies have.
--      (Officers, faction doctrine, punish pushes and kill-zone memory sit on the breach; their settings and
--      their log are the CET mod EnemyTactics.)
local FIX_FOOTWORK = true
local KNOWLEDGE_CHASE = true
local FAST_HOPS = true
local MIRROR_VISION = true
-- Perception (2026-12-01 22:50, next round item D: "enemies perceive more - wider, farther, faster"). Research found:
--  - Much Better AI's sight presets (MBAI.Vision<Tier><State>) are TweakXL copies of Senses.Relaxed/Alerted/Combat
--    made at load, before Enemies of NC raises the speeds through CET (800 / 1300 / 1800): the copies most likely
--    kept the game's 400 - in combat too, where MBAI's own strength does not apply. PERCEIVE_SPEED copies the
--    live speeds in (x rank below), and follows when they change.
--  - At night Enemy Vision narrows the side shapes (85 deg mid), and the mirror carried that below MBAI's own
--    136-152 deg: the mirror now never writes below MBAI's own shapes.
--  - The sides detect at 0.4 of the forward rate (the real weakness, more than the angle): SIDE_RATE.
--  - Squadmates join a fight 1.5 s after the first spots V, a second call 2.5 s after; every first round waits
--    0.35 s; aiming arms turn 150-180 deg/s. All data, read when used.
local PERCEIVE = true
local VISION_MIN_ANGLE = 100   -- side vision never narrower than this (degrees; + the rank's extra on the mid shape)
local MBAI_CLOSE_ANGLE = 224   -- Much Better AI's own shapes (perception.yaml): never written below these - at night
local MBAI_MID_ANGLE = 136     --   Enemy Vision's 85 / 175 deg had narrowed them (cross-check 2026-12-02 21:55)
local PERCEIVE_SPEED = { Standard = 1.0, Rare = 1.05, Officer = 1.1, Elite = 1.15, Highest = 1.2 }   -- x the game's speed
local SIDE_RATE = 0.6          -- side shapes' share of the forward detection rate (game 0.4)
local CURVE_MIN = 60           -- metres the detection curves reach at least (game 30, Enemies of NC 50)
local FORWARD_RANGE = 1.15     -- x MBAI's forward cone ranges (calm 36-52 m, combat 56-72 m)
local FORWARD_ANGLE = 10       -- + degrees on MBAI's forward cones (calm 90-108, combat 120-136)
local SQUAD_JOIN = 0.8         -- s before the spotter pulls its squad into the fight (game 1.5; also V's
                               --   "dodge on detection" window, which shrinks with it)
local ALLIES_CALL = 1.3        -- s before the second call for allies and security (game 2.5)
local FIRST_ROUND = 0.1        -- s before the first round of a burst (game 0.35; snipers keep theirs; 0.2 until 2026-12-02 21:05)
local ARM_TURN = 360           -- deg/s the aiming arm turns, all weapons but snipers (game 150-180; 260 until 2026-12-02 21:05)
local RESTORE_TEMPERAMENTS = true
local ENTRY_TOOLS = true
-- Reload discipline (Reload.reds): an enemy that carries the reload marker may reload although its magazine is
-- not under half yet. false = the marker is taken out of the game's ammo check again.
local RELOAD_DISCIPLINE = true
-- Cover spacing: when the game scores a cover spot it marks it down for standing close to a squadmate. These
-- are its two distances (vanilla 0.8 m / 3.0 m): no cover closer to a squadmate than "never", and a lower
-- score inside "prefer". Only ever raised. false = left alone. (Much Better AI separately makes enemies that
-- stand in the open closer than 1.5 m step apart.)
local COVER_SPACING = { never = 1.5, prefer = 4.5 }
-- Melee enemies only sprint in to attack while they hold an "approach" ticket; the rest of the squad waits
-- its turn at a distance and is shot there. This is how many may close at the same time (the game: 2, Combat
-- Revolution: 3). Only ever raised. false = left alone. (How many may SWING at once is another ticket, untouched.)
local MELEE_APPROACH_TICKETS = 5
-- The game only lets an enemy throw a grenade at a target it cannot walk straight at ("from 10 m ahead of me there
-- is no straight way to her": she is behind something), and not in the first seconds of a fight. That also holds
-- for a throw that was ORDERED (Grenade.reds; quest scenes use the same order), so on open ground the order ran
-- for its 4 s and nothing came: 3 of 4 on the street on 2026-12-01 20:01, against 6 of 6 among buildings.
-- true = an ordered throw only asks for the distance and facing, a step of room behind, and a gun in hand.
local ORDERED_THROW_IN_THE_OPEN = true

-- How long enemies hold their angle while they still know where V is (knowledge fades 100 % -> 0 in 15 s):
--   "Condition.NotMinAccuracyValue0dot85" ~ 2 s   "Condition.NotMinAccuracyValue0dot66" ~ 5 s (the game's own)
--   "Condition.NotMinAccuracyValue0dot33" ~ 10 s
local KNOWLEDGE_TRIGGER = "Condition.NotMinAccuracyValue0dot66"
-- How far off V's aim (degrees) an enemy still sidesteps; MBAI's own is 10. The game's database has no 20 deg
-- condition, so the bridge makes one (LocalFixes.MBAIBridge.TargetPOVBelow<N>deg, a copy of the 10 deg one).
local HOP_CONE_DEG = 30   -- 20 until 2026-12-01 21:30 ("they hold still too long")

-- Movement lists MBAI rebuilds into its own copies (source, MBAI copy, which readiness flag it belongs to).
local COMPOSITES = {
    { "GenericArchetype.MovementPolicyCompositeDefault", "MBAI.FootworkGenericComposite", "main" },
    { "MovementActions.MovementPolicyCompositeDefault", "MBAI.FootworkMovementComposite", "main" },
    { "Corpo_LightMachineGun.MovementPolicyComposite", "MBAI.FootworkCorpoLMGComposite", "lmg" },
    { "Gang_LightMachineGun.MovementPolicyComposite", "MBAI.FootworkGangLMGComposite", "lmg" },
}
-- must stay in front of MBAI's selector: an enemy that is hacking, charging, crippled or interrupted
-- does not start a footwork move
local GUARDS = {
    "MovementActions.SuccessWhileHacking",
    "MovementActions.SuccessWhileCharging",
    "MovementActions.LocomotionMalfunction",
    "MovementActions.SuccessOnInterruptionSignals",
}
-- MBAI's selector goes in front of the first of these: vanilla's, then Enemies of NC's own
local CATCHUP_SELECTORS = { "MovementActions.CatchUpSelector", "CatchUpSelector", "ShotgunnerCatchUpSelector" }

-- every knowledge threshold the chase lists may hold (so a changed KNOWLEDGE_TRIGGER also applies on a reload)
local KNOWLEDGE_ANY = { "Condition.NotMinAccuracyValue0dot95", "Condition.NotMinAccuracyValue0dot85",
    "Condition.NotMinAccuracyValue0dot66", "Condition.NotMinAccuracyValue0dot33" }
local HOP_CONE_ANY = {}   -- every cone condition the sidestep list may hold: the game's and the bridge's own
for _, deg in ipairs({ 10, 15, 20, 25, 30, 35, 40, 45, 60 }) do
    HOP_CONE_ANY[#HOP_CONE_ANY + 1] = "Condition.TargetPOVBelow" .. deg .. "deg"
    HOP_CONE_ANY[#HOP_CONE_ANY + 1] = "LocalFixes.MBAIBridge.TargetPOVBelow" .. deg .. "deg"
end

-- add = put in if missing; replace = { {old or list of olds}, new }
local CHASE_LISTS = {
    { flat = "MovementActions.CatchUpSprint_inline3.AND", what = "sprint: never while V is in sight; netrunners stay and hack",
      add = { "Condition.NotTargetIsVisible", "Condition.NotAbilityIsNetrunnerArchetype" } },
    { flat = "Condition.CatchUpCondition.AND", what = "walk: never in sight, only once they have lost track of V",
      add = { "Condition.NotTargetIsVisible", "Condition.NotAbilityIsNetrunnerArchetype" },
      replace = { { KNOWLEDGE_ANY, KNOWLEDGE_TRIGGER } } },
    { flat = "Condition.CatchUpAccuracyCondition.OR", what = "sprint trigger: lost track of V, or at once for reckless enemies and breachers",
      add = { "Condition.CatchUpAccuracyCondition_inline0" },   -- (2026-12-02 21:55: Combat Revolution's loader drops it from the list,
      replace = { { KNOWLEDGE_ANY, KNOWLEDGE_TRIGGER } } },     --  which left the instant push for breachers wired to nothing)
    -- (the fourth list, Enemies of NC's instant push, is built in instantPushEntry: reckless enemies, and breachers)
}
-- Sight: MBAI's medium side shape per rank, as a share of its "Standard" one (range) and extra degrees (angle)
local VISION_TIERS = { { "Standard", 1.0, 0 }, { "Rare", 24.0 / 22.4, 4 }, { "Officer", 25.6 / 22.4, 8 },
    { "Elite", 27.2 / 22.4, 12 }, { "Highest", 28.8 / 22.4, 16 } }
local VISION_EVERY = 5.0          -- seconds between checks for a changed side-vision setting

-- Entries. The breach's marker (r6\tweaks\LocalFixes\breach.yaml) and the conditions the bridge builds around it.
local BREACH_EFFECT = "BaseStatusEffect.LF_BreachPush"
local BREACH_COND = "LocalFixes.Breach.IsBreacher"            -- "has the breach marker" (copy of Condition.NotCloaked)
local BREACH_OR = "LocalFixes.Breach.RecklessOrBreacher"
-- Kill-zone memory (KillZone.reds): enemies it tells to hold carry this marker; "not while wary" goes into the
-- game's catch-up and into Enemies of NC's three ways out of cover
local WARY_EFFECT = "BaseStatusEffect.LF_Wary"
local WARY_COND = "LocalFixes.KillZone.NotWary"
local RELOAD_EFFECT = "BaseStatusEffect.LF_ReloadNow"
local RELOAD_COND = "LocalFixes.Reload.Marked"                -- "carries the reload marker" (copy of Condition.NotCloaked)
local AMMO_LOW = "Condition.AmmoCountBelowHalf.OR"            -- the game's "magazine under half": every reload asks it
local SPACING = "coverSelectionParameters.DistanceFromOthers"
local THROW_COND = "Condition.ThrowGrenadeCondition"          -- the game's "may throw from afar"
local ORDERED_COND = "LocalFixes.Grenade.OrderedThrow"        -- the same without "she is behind something" and the opening wait
local ORDERED_KINDS = { "Frag", "Flash", "EMP", "Biohazard", "Incendiary" }
local WARY_COVER_LISTS = { "CoverSprintToTargetActionAND.AND", "CoverWalkToTargetActionAND.AND", "CoverSandySprintToTargetActionAND.AND" }
local PUSH_STOP = "LocalFixes.Push.SeenAndClose"              -- "sees V and is this close": ends a push out of cover
local PUSH_STOP_CLOSE = { "Condition.TargetBelow8m", "Condition.TargetBelow6m", "Condition.TargetBelow10m" }
local PUSH_STOP_NEXT_TO = "Condition.TargetBelow4m"
local FLASH, SMOKE = "Ability.CanUseFlashbangGrenades", "Ability.CanUseSmokeGrenades"
-- Enemies of NC's ability groups that get grenades for an entry (Techies have them already; rank 1 gets none)
local GRENADE_GROUPS = {
    { "T2RangedAbilityGrp", { FLASH } }, { "T2FastRangedAbilityGrp", { FLASH, SMOKE } }, { "T3FastRangedAbilityGrp", { FLASH, SMOKE } },
    { "T2HeavyRangedAbilityGrp", { FLASH } }, { "T3HeavyRangedAbilityGrp", { FLASH, SMOKE } },
    { "T2ShotAbilityGrp", { FLASH } }, { "T2FastShotAbilityGrp", { FLASH } }, { "T3ShotAbilityGrp", { FLASH, SMOKE } },
    { "T3FastShotAbilityGrp", { FLASH, SMOKE } },
}
-- Enemies of NC's cooldowns on leaving cover at a sprint (seconds; only ever lowered)
local PUSH_COOLDOWNS = {
    -- (15 / 8 until 2026-12-02 00:10, "sprint more")
    { flat = "CoverCatchUpSprintCooldown.duration", value = 8, what = "sprint out of cover (Enemies of NC 30 s)" },
    { flat = "CoverCatchUpSandySprintCooldown.duration", value = 5, what = "Sandevistan sprint out of cover (Enemies of NC 15 s)" },
    { flat = "CoverCatchUpWalkCooldown.duration", value = 8, what = "walk out of cover (Enemies of NC 15 s)" },
}
-- Sprint to cover (2026-12-02 00:10, "sprint more"): the game's own cover-to-cover sprint (MovementActions.SprintToCover)
-- needs V more than 12 m away and the new cover more than 15 m from her, and stops when V is seen within 7 m (12 m in
-- front). Its conditions are named records, swapped here for shorter existing ones in whatever inline list holds them.
local SPRINT_COVER = true
-- Cover (2026-12-02, next round item K - "use cover more and a lot"). Research found Enemies of NC took every brake off
-- "leave cover to chase" (Condition.CatchUpFromCoverCondition: the game needed a chase ticket, not cautious, and V
-- lost for ~10 s) - so every enemy dropped its cover alone the moment V ducked; its push out of cover fires ~0.75 s
-- after V ducks and blocks picking a new cover for 10 s; no cover within 7 m of V is ever chosen. What changes:
--  - leaving cover to chase: a chase ticket again (4 / 5 a squad), not cautious, not wary, and V lost ~5 s
--    (COVER_LEAVE_TRIGGER) - or a breacher / reckless enemy, who go at once as before;
--  - Enemies of NC's push out of cover: V lost ~2 s (COVER_PUSH_TRIGGER) - or a breacher / reckless, at once;
--  - after such a push a new cover may be picked after COVER_PICK_AFTER_PUSH s (Enemies of NC 10);
--  - covers from COVER_MIN_DISTANCE m of V (game 7), a new cover looked for every COVER_RESELECT s (game 5), and a
--    cover is given up for another after COVER_HITS hit(s) in it (game 3), scored down x COVER_LOSS (game 4).
-- The breach, the punish rush and the reckless rush are not touched: the squad still comes together.
local COVER_HOLD = true
local COVER_LEAVE_TRIGGER = "Condition.NotMinAccuracyValue0dot66"   -- a third of the fade after V is out of sight (5 s fade: ~1.7 s)
local COVER_PUSH_TRIGGER = "Condition.NotMinAccuracyValue0dot85"    -- 15 % of the fade (5 s fade: ~0.75 s)
local COVER_MIN_DISTANCE = 5
local COVER_RESELECT = 3
local COVER_PICK_AFTER_PUSH = 2
local COVER_HITS = 2   -- (1 until 2026-12-02 22:20: enemies never settled in cover)
local COVER_LOSS = 6
local COVER_LEAVE_OR = "LocalFixes.Cover.LeaveWhenLostOrBreacher"
local COVER_PUSH_OR = "LocalFixes.Cover.PushWhenLostOrBreacher"
local SPRINT_COVER_SWAPS = {
    { "Condition.TargetAbove12m", "Condition.TargetAbove7m" },
    { "Condition.SelectedCoverToTargetAbove15m", "Condition.SelectedCoverToTargetAbove7m" },
    { "Condition.TargetBelow7m", "Condition.TargetBelow5m" },
    { "Condition.TargetBelow12m", "Condition.TargetBelow8m" },
}
-- Squad-wide chase limits (the "CatchUp" ticket: how many of the enemies nearest V may chase at once).
-- Raised: chasing starts once they lose V, so more of them come for her spot together.
local CHASE_VALUES = {
    { flat = "Tickets.CatchUp.maxNumberOfTickets", value = 4, what = "chasers at once (vanilla 2, CR 3)" },
    { flat = "Tickets.CatchUpHard.maxNumberOfTickets", value = 5, what = "chasers at once, hard+ (vanilla 3, CR 4)" },
}

local TAG = "[MBAI bridge] "
local report = {}

local function say(line)
    print(TAG .. line)
    report[#report + 1] = line
end

local function writeReport()
    local f = io.open("bridge_report.txt", "w")
    if not f then return end
    f:write("MBAI bridge report (written on the first frame after the mods loaded)\n\n")
    for _, line in ipairs(report) do f:write(line, "\n") end
    f:close()
end

local function id(name) return TweakDBID.new(name) end

local function exists(name) return TweakDB:GetRecord(id(name)) ~= nil end

local function flag(name)
    local v = TweakDB:GetFlat(name)
    if v == nil then return "missing" end
    return tostring(v)
end

-- same check as MBAI's own storeRecordArray: write, read back, compare
local function storeRecordArray(field, result)
    if TweakDB:GetFlat(field) == nil or TweakDB:SetFlat(field, result) ~= true then return false end
    local stored = TweakDB:GetFlat(field)
    if stored == nil or #stored ~= #result then return false end
    for i, record in ipairs(result) do
        if stored[i].value ~= record.value then return false end
    end
    return true
end

local function contains(list, record)
    for _, r in ipairs(list) do
        if r.value == record.value then return true end
    end
    return false
end

---------------------------------------------------------------------------------------------- footwork --

-- MBAI's Sandevistan harassment selector without the "Success" fallback (as MBAI composes it)
local function composeHarass()
    local current = TweakDB:GetFlat("MovementActions.SandevistanHarassMovementSelector.actions")
    if current == nil or not exists("MBAI.FootworkSandevistanHarassSelector") then return false end
    local success = id("GenericArchetype.Success")
    local actions = {}
    for _, record in ipairs(current) do
        if record.value ~= success.value then actions[#actions + 1] = record end
    end
    return #actions > 0 and storeRecordArray("MBAI.FootworkSandevistanHarassSelector.actions", actions)
end

-- returns ok, note
local function composeMovement(source, target, harassReady)
    local current = TweakDB:GetFlat(source .. ".nodes")
    if current == nil then return false, "list missing" end
    local selector = id("MBAI.FootworkSelector")
    local catchups = {}
    for _, name in ipairs(CATCHUP_SELECTORS) do catchups[id(name).value] = name end
    local at
    for i, record in ipairs(current) do
        if record.value == selector.value then return false, "already holds MBAI's selector" end
        if not at and catchups[record.value] then at = i end
    end
    if not at then return false, "no catch-up selector to anchor on" end
    for _, guard in ipairs(GUARDS) do
        local g, found = id(guard), false
        for i = 1, at - 1 do
            if current[i].value == g.value then found = true end
        end
        if not found then return false, guard .. " is not in front of the catch-up selector" end
    end
    local stockHarass = id("MovementActions.SandevistanHarassMovementSelector")
    local footworkHarass = id("MBAI.FootworkSandevistanHarassSelector")
    local result = {}
    for i, record in ipairs(current) do
        if i == at then result[#result + 1] = selector end
        result[#result + 1] = (harassReady and record.value == stockHarass.value) and footworkHarass or record
    end
    if not storeRecordArray(target .. ".nodes", result) then return false, "write failed" end
    return true, string.format("in front of %s (node %d of %d)", catchups[current[at].value], at, #current)
end

local function fixFootwork()
    say(string.format("MBAI on its own: footwork ready=%s, LMG=%s, melee=%s, dodges/strafes=%s",
        flag("MBAI.FootworkSettings.ready"), flag("MBAI.FootworkSettings.lmgReady"),
        flag("MBAI.MeleeFootworkSettings.ready"), flag("MBAI.EvasionSettings.ready")))
    if not FIX_FOOTWORK then say("footwork: off (FIX_FOOTWORK = false)"); return end
    if not exists("MBAI.FootworkSelector") or TweakDB:GetFlat("MBAI.FootworkSettings.ready") == nil then
        say("footwork: Much Better AI is not installed - nothing to do"); return
    end
    local mainDone = TweakDB:GetFlat("MBAI.FootworkSettings.ready") == true
    local lmgDone = TweakDB:GetFlat("MBAI.FootworkSettings.lmgReady") == true
    if mainDone and lmgDone then say("footwork: MBAI set it up itself - left alone"); return end

    local harassReady = composeHarass()
    local ok = { main = true, lmg = true }
    for _, c in ipairs(COMPOSITES) do
        local group = c[3]
        if (group == "main" and not mainDone) or (group == "lmg" and not lmgDone) then
            local done, note = composeMovement(c[1], c[2], harassReady)
            ok[group] = ok[group] and done
            say(string.format("  %-50s %s: %s", c[1], done and "composed" or "FAILED", note))
        end
    end
    if not mainDone then
        if ok.main and TweakDB:SetFlat("MBAI.FootworkSettings.ready", true) == true then
            say("footwork: ON (repaired for the Enemies of NC movement list)")
        else
            say("footwork: still off - the movement list has a layout this bridge does not know; MBAI keeps native movement")
        end
    end
    if not lmgDone then
        if ok.lmg and TweakDB:SetFlat("MBAI.FootworkSettings.lmgReady", true) == true then
            say("footwork for LMG gunners: ON")
        else
            say("footwork for LMG gunners: still off")
        end
    end
    if not harassReady then say("  (Sandevistan harassment: MBAI's version unavailable, the native one stays)") end
end

---------------------------------------------------------------------------------------- condition lists --

-- returns changed count, list of names that don't exist on this game version, or nil + reason
local function editList(e)
    local current = TweakDB:GetFlat(e.flat)
    if current == nil then return nil, "list missing" end
    local result, changed, missing = {}, 0, {}
    for _, record in ipairs(current) do
        local out = record
        for _, name in ipairs(e.remove or {}) do
            if out ~= nil and record.value == id(name).value then out = nil; changed = changed + 1 end
        end
        for _, pair in ipairs(out ~= nil and e.replace or {}) do
            local olds = type(pair[1]) == "table" and pair[1] or { pair[1] }
            for _, old in ipairs(olds) do
                if old ~= pair[2] and record.value == id(old).value then
                    if exists(pair[2]) then
                        out = id(pair[2]); changed = changed + 1
                    else
                        missing[#missing + 1] = pair[2]
                    end
                end
            end
        end
        if out ~= nil and not contains(result, out) then result[#result + 1] = out end
    end
    for _, name in ipairs(e.add or {}) do
        if exists(name) then
            if not contains(result, id(name)) then result[#result + 1] = id(name); changed = changed + 1 end
        else
            missing[#missing + 1] = name
        end
    end
    if changed > 0 and not storeRecordArray(e.flat, result) then return nil, "write failed" end
    return changed, missing
end

-- returns lists done, total changes
local function editLists(lists)
    local done, total = 0, 0
    for _, e in ipairs(lists) do
        local changed, missing = editList(e)
        if changed == nil then
            say(string.format("  %-48s SKIPPED: %s", e.flat, missing))
        else
            done = done + 1; total = total + changed
            local note = #missing > 0 and ("  (not on this game version: " .. table.concat(missing, ", ") .. ")") or ""
            say(string.format("  %-48s %d change(s) - %s%s", e.flat, changed, e.what, note))
        end
    end
    return done, total
end

----------------------------------------------------------------------------------------------- chasing --

-- The breach marker as an AI condition, and "reckless or breacher". Returns the condition to use, or nil + why.
-- (Breachers also get the reckless stat from the marker; the condition makes sure of it whichever way the game's
-- own reckless check reads an enemy.)
local function ensureBreachCondition()
    if not ENTRY_TOOLS then return nil, "ENTRY_TOOLS = false" end
    if not pcall(function() return LFBreachRules.Hooked() end) then return nil, "Breach.reds is not loaded" end
    if not exists(BREACH_EFFECT) then return nil, "the breach marker is not there (r6\\tweaks\\LocalFixes\\breach.yaml)" end
    if not exists(BREACH_COND) then
        if not exists("Condition.NotCloaked") then return nil, "Condition.NotCloaked missing" end
        if TweakDB:CloneRecord(BREACH_COND, "Condition.NotCloaked") ~= true then return nil, "could not create " .. BREACH_COND end
    end
    if TweakDB:GetFlat(BREACH_COND .. ".statusEffect") == nil or TweakDB:GetFlat(BREACH_COND .. ".invert") == nil then
        return nil, "Condition.NotCloaked is not a status-effect condition on this game version"
    end
    if TweakDB:SetFlat(BREACH_COND .. ".statusEffect", id(BREACH_EFFECT)) ~= true or TweakDB:SetFlat(BREACH_COND .. ".invert", false) ~= true
        or TweakDB:GetFlat(BREACH_COND .. ".invert") ~= false then
        return nil, "could not point " .. BREACH_COND .. " at the marker"
    end
    -- the copied condition must test the marker only: no leftover tag or effect type of the camo check
    if TweakDB:GetFlat(BREACH_COND .. ".gameplayTag") ~= nil then TweakDB:SetFlat(BREACH_COND .. ".gameplayTag", "None") end
    if TweakDB:GetFlat(BREACH_COND .. ".statusEffectType") ~= nil then TweakDB:SetFlat(BREACH_COND .. ".statusEffectType", "") end
    if not exists(BREACH_OR) then
        if not exists("Condition.CatchUpAccuracyCondition") or not exists("Condition.AbilityIsReckless") then return nil, "the game's chase trigger is missing" end
        if TweakDB:CloneRecord(BREACH_OR, "Condition.CatchUpAccuracyCondition") ~= true then return nil, "could not create " .. BREACH_OR end
    end
    if not storeRecordArray(BREACH_OR .. ".OR", { id("Condition.AbilityIsReckless"), id(BREACH_COND) }) then return nil, "could not fill " .. BREACH_OR end
    if TweakDB:GetFlat(BREACH_OR .. ".invert") ~= nil then TweakDB:SetFlat(BREACH_OR .. ".invert", false) end
    return BREACH_OR
end

-- "Does not carry the wary marker" as an AI condition (a copy of the game's "not cloaked"). Returns it, or nil + why.
local function ensureWaryCondition()
    if not ENTRY_TOOLS then return nil, "ENTRY_TOOLS = false" end
    if not pcall(function() return LFKillZone.Hooked() end) then return nil, "KillZone.reds is not loaded" end
    if not exists(WARY_EFFECT) then return nil, "the wary marker is not there (r6\\tweaks\\LocalFixes\\breach.yaml)" end
    if not exists(WARY_COND) then
        if not exists("Condition.NotCloaked") then return nil, "Condition.NotCloaked missing" end
        if TweakDB:CloneRecord(WARY_COND, "Condition.NotCloaked") ~= true then return nil, "could not create " .. WARY_COND end
    end
    if TweakDB:GetFlat(WARY_COND .. ".statusEffect") == nil or TweakDB:GetFlat(WARY_COND .. ".invert") == nil then
        return nil, "Condition.NotCloaked is not a status-effect condition on this game version"
    end
    if TweakDB:SetFlat(WARY_COND .. ".statusEffect", id(WARY_EFFECT)) ~= true or TweakDB:SetFlat(WARY_COND .. ".invert", true) ~= true
        or TweakDB:GetFlat(WARY_COND .. ".invert") ~= true then
        return nil, "could not point " .. WARY_COND .. " at the marker"
    end
    if TweakDB:GetFlat(WARY_COND .. ".gameplayTag") ~= nil then TweakDB:SetFlat(WARY_COND .. ".gameplayTag", "None") end
    if TweakDB:GetFlat(WARY_COND .. ".statusEffectType") ~= nil then TweakDB:SetFlat(WARY_COND .. ".statusEffectType", "") end
    return WARY_COND
end

-- (2026-12-05 21:30) A melee breacher always gets its swing. The game's melee attack ticket (MeleeTicketConditions)
-- refuses a cautious enemy - and a defensive one while V holds a gun - beyond 12 m, or 7 m out of her view, or 9 m when
-- cautious (inline0: an inverted AND of "cautious / defensive vs a gun" and "far"; Much Better AI swaps its own cautious
-- check into inline1 / inline5). Our temperaments make 6th Street, Militech, Arasaka and others defensive, so a melee
-- breacher of theirs was sent in and then refused. A third member "does not carry the breach marker" lets it through.
-- The brawler rush (Rush.reds) needs nothing here: it lets go 2.5 m from V, inside every distance of that rule.
local NOT_BREACHER = "LocalFixes.Breach.NotBreacher"
local function meleeTickets()
    if not ENTRY_TOOLS then say("melee tickets: left as the game sets them (ENTRY_TOOLS = false)"); return end
    local cond, why = ensureBreachCondition()
    if not cond then say("melee tickets: breachers not exempted - " .. tostring(why)); return end
    if not exists(NOT_BREACHER) then
        if TweakDB:CloneRecord(NOT_BREACHER, "Condition.NotCloaked") ~= true then say("melee tickets: could not create " .. NOT_BREACHER); return end
    end
    if TweakDB:SetFlat(NOT_BREACHER .. ".statusEffect", id(BREACH_EFFECT)) ~= true or TweakDB:SetFlat(NOT_BREACHER .. ".invert", true) ~= true
        or TweakDB:GetFlat(NOT_BREACHER .. ".invert") ~= true then
        say("melee tickets: could not point " .. NOT_BREACHER .. " at the marker"); return
    end
    if TweakDB:GetFlat(NOT_BREACHER .. ".gameplayTag") ~= nil then TweakDB:SetFlat(NOT_BREACHER .. ".gameplayTag", "None") end
    if TweakDB:GetFlat(NOT_BREACHER .. ".statusEffectType") ~= nil then TweakDB:SetFlat(NOT_BREACHER .. ".statusEffectType", "") end
    local done, total = editLists({ { flat = "Condition.MeleeTicketConditions_inline0.AND",
        what = "melee attack ticket: a breacher is never refused for being cautious / defensive and far", add = { NOT_BREACHER } } })
    say(string.format("melee tickets: %d/1 list (%d change(s))", done, total))
end

-- a copy of a list edit with one more condition to add (or, when there is none to add, to take out again)
local function entryWith(e, addName, removeName)
    local c = { flat = e.flat, what = e.what, replace = e.replace, add = {}, remove = {} }
    for _, n in ipairs(e.add or {}) do c.add[#c.add + 1] = n end
    for _, n in ipairs(e.remove or {}) do c.remove[#c.remove + 1] = n end
    if addName then c.add[#c.add + 1] = addName end
    if removeName then c.remove[#c.remove + 1] = removeName end
    return c
end

-- Enemies of NC's instant push (knowledge < 95 %, i.e. a second after V is out of sight): who may take it
local function instantPushEntry()
    local cond, why = ensureBreachCondition()
    if cond then
        return { flat = "Condition.CatchUpAccuracyCondition_inline0.AND", what = "instant push (< 95 %): reckless enemies, and those a breach releases",
            add = { cond }, remove = { "Condition.AbilityIsReckless" } }
    end
    return { flat = "Condition.CatchUpAccuracyCondition_inline0.AND", what = "Enemies of NC's instant push (< 95 %): reckless enemies only",
        add = { "Condition.AbilityIsReckless" }, remove = { BREACH_OR } }, why
end

local function knowledgeChase()
    if not KNOWLEDGE_CHASE then say("chasing: left as Combat Revolution / Enemies of NC set it (KNOWLEDGE_CHASE = false)"); return end
    local push, noBreach = instantPushEntry()
    local wary = ensureWaryCondition()
    -- the sprint and the walk also wait while the enemy is wary of a kill zone
    local all = { entryWith(CHASE_LISTS[1], wary, not wary and WARY_COND or nil), entryWith(CHASE_LISTS[2], wary, not wary and WARY_COND or nil),
        CHASE_LISTS[3], push }
    local lists, total = editLists(all)
    if noBreach and ENTRY_TOOLS then say("  (no breach: " .. noBreach .. ")") end
    local values = 0
    for _, v in ipairs(CHASE_VALUES) do
        local before = TweakDB:GetFlat(v.flat)
        if before == nil then
            say(string.format("  %-48s SKIPPED: missing", v.flat))
        elseif TweakDB:SetFlat(v.flat, v.value) == true then
            values = values + 1
            say(string.format("  %-48s %s -> %s - %s", v.flat, tostring(before), tostring(TweakDB:GetFlat(v.flat)), v.what))
        else
            say(string.format("  %-48s write FAILED", v.flat))
        end
    end
    local labels = { ["Condition.NotMinAccuracyValue0dot85"] = "knowledge < 85 %, 15 % of the fade after losing sight (5 s fade: ~0.75 s)",
        ["Condition.NotMinAccuracyValue0dot66"] = "knowledge < 66 %, a third of the fade after losing sight (5 s fade: ~1.7 s)",
        ["Condition.NotMinAccuracyValue0dot33"] = "knowledge < 33 %, two thirds of the fade after losing sight (5 s fade: ~3.3 s)" }
    say(string.format("chasing: on knowledge (%s) - %d/%d condition lists (%d changes), %d/%d squad limits",
        labels[KNOWLEDGE_TRIGGER] or KNOWLEDGE_TRIGGER, lists, #all, total, values, #CHASE_VALUES))
end

--------------------------------------------------------------------------------------------- sidesteps --

-- the game's own cone condition for deg, or a copy of the 10 deg one with the angle changed; returns name or nil, why
local function ensureCone(deg)
    local vanilla = "Condition.TargetPOVBelow" .. deg .. "deg"
    if exists(vanilla) then return vanilla end
    local own = "LocalFixes.MBAIBridge.TargetPOVBelow" .. deg .. "deg"
    local base = "Condition.TargetPOVBelow10deg"
    if not exists(own) then
        if not exists(base) then return nil, base .. " missing" end
        if TweakDB:CloneRecord(own, base) ~= true then return nil, "could not create " .. own end
    end
    local angle = TweakDB:GetFlat(own .. ".coneAngle")
    if angle == nil then return nil, own .. ".coneAngle missing" end
    -- coneAngle is a Vector2 (min, max); only the reading and setting of the field are guarded (no TweakDB write in pcall)
    if not pcall(function() angle.Y = deg end) then return nil, "coneAngle is not a Vector2" end
    if TweakDB:SetFlat(own .. ".coneAngle", angle) ~= true then return nil, "could not set the angle" end
    local back = TweakDB:GetFlat(own .. ".coneAngle")
    local ok, y = pcall(function() return back.Y end)
    if not ok or type(y) ~= "number" or math.abs(y - deg) > 0.01 then return nil, "the angle did not stick" end
    return own
end

local function fastHops()
    if not FAST_HOPS then say("sidesteps: left as MBAI sets them (FAST_HOPS = false)"); return end
    if not exists("MBAI.ThreatHopCommon") then say("sidesteps: Much Better AI is not installed - nothing to do"); return end
    local cone, why = ensureCone(HOP_CONE_DEG)
    local coneNote
    if cone then
        editLists({ { flat = "MBAI.ThreatHopCommon.AND", what = "sidestep trigger cone (MBAI 10 deg)", replace = { { HOP_CONE_ANY, cone } } } })
        local now = TweakDB:GetFlat("MBAI.ThreatHopCommon.AND")
        coneNote = (now ~= nil and contains(now, id(cone))) and (HOP_CONE_DEG .. " deg") or "NOT set (the list did not take it)"
    else
        coneNote = "NOT set (" .. why .. ")"
    end
    local hooked = pcall(function() return LFMBAIBridge.HopHooked() end)
    local okScale, scale = pcall(function() return LFMBAIBridge.HopScale() end)
    local timing = (hooked and okScale and type(scale) == "number")
        and string.format("timing x%.2f of MBAI's (MbaiBridge.reds loaded)", scale)
        or "timing unchanged - MbaiBridge.reds is not loaded (check r6\\scripts\\LocalFixes_Game25 and the redscript log)"
    say(string.format("sidesteps: cone %s, %s", coneNote, timing))
end

------------------------------------------------------------------------------------------------- sight --

local visionKey = nil

-- Copies the game's live side vision into MBAI's shapes. first = part of the start-up report; later calls only
-- write (and log) when the game's values changed. Returns true when something was written.
local function mirrorVision(first)
    if not MIRROR_VISION then
        if first then say("sight: MBAI's own shapes left alone (MIRROR_VISION = false)") end
        return false
    end
    if not exists("MBAI.VisionClosePeripheral") then
        if first then say("sight: Much Better AI's sight shapes are not there - nothing to do") end
        return false
    end
    local ca, cr = TweakDB:GetFlat("Senses.PeripheralClose.angle"), TweakDB:GetFlat("Senses.PeripheralClose.range")
    local ma, mr = TweakDB:GetFlat("Senses.PeripheralMedium.angle"), TweakDB:GetFlat("Senses.PeripheralMedium.range")
    if type(ca) ~= "number" or type(cr) ~= "number" or type(ma) ~= "number" or type(mr) ~= "number" then
        if first then say("sight: the game's side-vision shapes could not be read - MBAI's shapes left alone") end
        return false
    end
    local key = string.format("%.2f|%.2f|%.2f|%.2f", ca, cr, ma, mr)
    if key == visionKey then return false end
    visionKey = key
    local ok, total = 0, 0
    local function put(flat, value)
        total = total + 1
        if TweakDB:GetFlat(flat) ~= nil and TweakDB:SetFlat(flat, value) == true then ok = ok + 1 end
    end
    -- never narrower than VISION_MIN_ANGLE (+ the rank's degrees): the player, 2026-12-01 23:00 - night, rain and fog may
    -- narrow side vision, "to 100 deg; 80 too low" (Enemy Vision's night value is 85)
    put("MBAI.VisionClosePeripheral.angle", math.max(VISION_MIN_ANGLE, MBAI_CLOSE_ANGLE, ca))
    put("MBAI.VisionClosePeripheral.range", math.max(2.5, cr))
    for _, t in ipairs(VISION_TIERS) do
        local shape = "MBAI.Vision" .. t[1] .. "MediumPeripheral"
        put(shape .. ".angle", math.max(VISION_MIN_ANGLE + t[3], MBAI_MID_ANGLE + t[3], math.min(360, ma + t[3])))
        put(shape .. ".range", math.max(22.4 * t[2], mr * t[2]))
    end
    -- how fast a side shape detects: the game's own rate when that is higher than MBAI's (never lower)
    local rate = ""
    for _, pair in ipairs({ { "MBAI.VisionClosePeripheral", "Senses.PeripheralClose" }, { "MBAI.VisionStandardMediumPeripheral", "Senses.PeripheralMedium" } }) do
        local own, game = TweakDB:GetFlat(pair[1] .. ".detectionMultiplier"), TweakDB:GetFlat(pair[2] .. ".detectionMultiplier")
        if type(own) == "number" and type(game) == "number" then
            rate = rate .. string.format(" | %s rate: MBAI %.2f, game %.2f", pair[2]:match("Peripheral(%a+)$"), own, game)
            if game > own + 0.001 then
                local shapes = { pair[1] }
                if pair[2] == "Senses.PeripheralMedium" then
                    shapes = {}
                    for _, t in ipairs(VISION_TIERS) do shapes[#shapes + 1] = "MBAI.Vision" .. t[1] .. "MediumPeripheral" end
                end
                for _, s in ipairs(shapes) do
                    if TweakDB:GetFlat(s .. ".detectionMultiplier") ~= nil then TweakDB:SetFlat(s .. ".detectionMultiplier", game) end
                end
                rate = rate .. " -> game's"
            end
        end
    end
    local top = VISION_TIERS[#VISION_TIERS]
    local line = string.format("sight: MBAI's side vision follows the game's (Enemy Vision): close %.0f deg to %.1f m, mid %.0f deg to %.0f m (highest rank %.0f deg to %.0f m) - %d/%d values%s",
        ca, cr, ma, mr, math.max(VISION_MIN_ANGLE + top[3], MBAI_MID_ANGLE + top[3], math.min(360, ma + top[3])), math.max(22.4 * top[2], mr * top[2]), ok, total, rate)
    if first then say(line) else print(TAG .. line) end
    return true
end

------------------------------------------------------------------------------------- cover hacks --

-- (2026-12-02 22:20, cross-check) Combat Revolution puts the netrunners' cover hacks into the cover behaviour list;
-- Enemies of NC rewrites the whole list after it without them, so hackers in cover never hack. They go back in,
-- right after the peek, where Combat Revolution had them.
local COVER_LIST = "CoverActions.CoverBehaviorComposite.nodes"
local COVER_HACKS = { "NetrunnerActions.CoverHackSelector", "NetrunnerActions.CoverHackSelector_Hard", "NetrunnerActions.CoverHackSelector_VeryHard",
    "NetrunnerActions.CoverHackCyberware", "NetrunnerActions.CoverHackCyberware_Hard", "NetrunnerActions.CoverHackCyberware_VeryHard",
    "NetrunnerActions.CoverHackBuffCamo", "NetrunnerActions.CoverHackBuffICE", "NetrunnerActions.CoverHackDeath", "NetrunnerActions.CoverHackDeath_Hard",
    "NetrunnerActions.CoverHackDeath_VeryHard", "NetrunnerActions.CoverHackOverload", "NetrunnerActions.CoverHackOverload_Hard",
    "NetrunnerActions.CoverHackOverload_VeryHard", "NetrunnerActions.CoverHackOverheat", "NetrunnerActions.CoverHackOverheat_Hard",
    "NetrunnerActions.CoverHackOverheat_VeryHard" }
local COVER_HACKS_ON = true
local function coverHacks()
    if not COVER_HACKS_ON then return end
    local current = TweakDB:GetFlat(COVER_LIST)
    if type(current) ~= "table" then say("cover hacks: the cover list is not there - left alone"); return end
    local want, absent = {}, 0
    for _, name in ipairs(COVER_HACKS) do
        if exists(name) then
            if not contains(current, id(name)) then want[#want + 1] = id(name) end
        else
            absent = absent + 1
        end
    end
    if #want == 0 then say(string.format("cover hacks: all in the cover list already (%d not on this game version)", absent)); return end
    local result, placed = {}, false
    for _, r in ipairs(current) do
        result[#result + 1] = r
        if not placed and r.value == id("CoverActions.CoverPeekSelector").value then
            for _, w in ipairs(want) do result[#result + 1] = w end
            placed = true
        end
    end
    if not placed then
        say("cover hacks: no peek entry in the cover list (another mod's layout) - left alone")
        return
    end
    if storeRecordArray(COVER_LIST, result) then
        say(string.format("cover hacks: %d of Combat Revolution's hacks back in the cover list (Enemies of NC had dropped them; %d not on this game version)", #want, absent))
    else
        say("cover hacks: write FAILED")
    end
end

----------------------------------------------------------------------------------- sprint to cover --

-- swaps the distance conditions inside MovementActions.SprintToCover (and its Sandevistan twin) for shorter ones
local function sprintToCover()
    if not SPRINT_COVER then
        say("sprint to cover: as the game has it (SPRINT_COVER = false)")
        return
    end
    local swaps = {}
    for _, s in ipairs(SPRINT_COVER_SWAPS) do
        if exists(s[2]) then swaps[#swaps + 1] = { id(s[1]).value, s[2] } end
    end
    local swapped, lists = 0, 0
    for _, rec in ipairs({ "MovementActions.SprintToCover", "MovementActions.SprintToCoverWithSandevistan" }) do
        for i = 0, 24 do
            for _, key in ipairs({ ".AND", ".OR" }) do
                local flat = rec .. "_inline" .. i .. key
                local list = TweakDB:GetFlat(flat)
                if type(list) == "table" then
                    local changed = false
                    for j, v in ipairs(list) do
                        for _, sw in ipairs(swaps) do
                            if v.value == sw[1] then list[j] = id(sw[2]); changed = true; swapped = swapped + 1; break end
                        end
                    end
                    if changed and TweakDB:SetFlat(flat, list) then lists = lists + 1 end
                end
            end
        end
    end
    say(string.format("sprint to cover: from V 7 m away (game 12), cover 7 m from her (game 15; cover hold below makes it 5 m); stops when she is seen within 5 m (game 7) or 8 m in front (game 12) - %d conditions in %d lists%s",
        swapped, lists, swapped == 0 and " (none found: already swapped, or the game's records changed)" or ""))
end

----------------------------------------------------------------------------------------- perception --

-- MBAI's own forward cones (perception.yaml), so the widening is written from them and never adds up on a reload
local FORWARD_OWN = { Standard = { 36, 90, 56, 120 }, Rare = { 40, 94, 60, 124 }, Officer = { 44, 98, 64, 128 },
    Elite = { 48, 102, 68, 132 }, Highest = { 52, 108, 72, 136 } }
local speedKey = nil

-- writes when the value differs; returns 1 when it now holds value, 0 when it could not be written, nil when absent
local function setTo(flat, value)
    local cur = TweakDB:GetFlat(flat)
    if type(cur) ~= "number" then return nil end
    if math.abs(cur - value) < 0.0001 then return 1 end
    if TweakDB:SetFlat(flat, value) == true then return 1 end
    return 0
end

-- the game's detection speeds into MBAI's sight presets, x rank. Returns a report text, or nil when nothing changed.
local function perceiveSpeed(first)
    local src = {}
    for _, st in ipairs({ "Relaxed", "Alerted", "Combat" }) do src[st] = TweakDB:GetFlat("Senses." .. st .. ".detectionFactor") end
    if type(src.Relaxed) ~= "number" or type(src.Alerted) ~= "number" or type(src.Combat) ~= "number" then
        return first and "speed: the game's detection speeds could not be read - MBAI's presets left alone" or nil
    end
    local key = string.format("%.1f|%.1f|%.1f", src.Relaxed, src.Alerted, src.Combat)
    if key == speedKey and not first then return nil end
    speedKey = key
    local before = TweakDB:GetFlat("MBAI.VisionStandardCombat.detectionFactor")
    local ok, total = 0, 0
    for _, t in ipairs(VISION_TIERS) do
        for _, st in ipairs({ "Relaxed", "Alerted", "Combat" }) do
            local r = setTo("MBAI.Vision" .. t[1] .. st .. ".detectionFactor", src[st] * (PERCEIVE_SPEED[t[1]] or 1.0))
            if r ~= nil then total = total + 1; ok = ok + r end
        end
    end
    if total == 0 then return first and "speed: MBAI's sight presets are not there - nothing to do" or nil end
    return string.format("speed: MBAI's sight presets take the game's (Enemies of NC's) detection speeds: relaxed %.0f, alerted %.0f, combat %.0f, x1.0 (ordinary) to x%.2f (highest rank); an ordinary enemy in combat had %s - %d/%d values",
        src.Relaxed, src.Alerted, src.Combat, PERCEIVE_SPEED.Highest, tostring(before), ok, total)
end

-- side rate, forward cones, detection reach
local function perceiveShapes()
    local ok, total = 0, 0
    local function count(r) if r ~= nil then total = total + 1; ok = ok + r end end
    local function atLeast(flat, value)
        local cur = TweakDB:GetFlat(flat)
        if type(cur) ~= "number" then return end
        count(setTo(flat, math.max(cur, value)))
    end
    for _, s in ipairs({ "Senses.PeripheralClose", "Senses.PeripheralMedium", "MBAI.VisionClosePeripheral" }) do atLeast(s .. ".detectionMultiplier", SIDE_RATE) end
    for _, t in ipairs(VISION_TIERS) do
        atLeast("MBAI.Vision" .. t[1] .. "MediumPeripheral.detectionMultiplier", SIDE_RATE)
        local own = FORWARD_OWN[t[1]]
        count(setTo("MBAI.Vision" .. t[1] .. "CalmForward.range", own[1] * FORWARD_RANGE))
        count(setTo("MBAI.Vision" .. t[1] .. "CalmForward.angle", own[2] + FORWARD_ANGLE))
        count(setTo("MBAI.Vision" .. t[1] .. "CombatForward.range", own[3] * FORWARD_RANGE))
        count(setTo("MBAI.Vision" .. t[1] .. "CombatForward.angle", own[4] + FORWARD_ANGLE))
    end
    for _, c in ipairs({ "Senses.DefaultDetectionCurve", "Senses.StealthDetectionCurve", "Senses.AttentionDetectionCurve" }) do atLeast(c .. ".maxDistance", CURVE_MIN) end
    return string.format("shapes: side rate at least %.2f, forward cones x%.2f range +%d deg, detection reaches at least %d m - %d/%d values",
        SIDE_RATE, FORWARD_RANGE, FORWARD_ANGLE, CURVE_MIN, ok, total)
end

-- squad join, first round, aiming arm
local function perceiveReaction()
    local ok, total = 0, 0
    local function count(r) if r ~= nil then total = total + 1; ok = ok + r end end
    local function atMost(flat, value)
        local cur = TweakDB:GetFlat(flat)
        if type(cur) ~= "number" then return end
        count(setTo(flat, math.min(cur, value)))
    end
    atMost("AIGeneralSettings.avoidCombatBuffer", SQUAD_JOIN)
    atMost("AIGeneralSettings.callingAlliesToCombatDelay", ALLIES_CALL)
    for _, r in ipairs({ "DefaultSubActionShootWithWeapon", "SimpleSubActionShootWithWeapon", "SubActionShootWithWeaponFromHead",
        "SubActionShootWithWeaponFromHip", "AimlessSubActionShootWithWeapon" }) do
        atMost("ShootActions." .. r .. ".delay", FIRST_ROUND)
    end
    for _, side in ipairs({ "Corpo", "Gang" }) do
        for _, w in ipairs({ "Rifle", "Shotgun", "Handgun", "HMG" }) do
            local flat = "LookatPreset." .. side .. "_" .. w .. "_Arms_LootAt.transitionSpeed"
            local cur = TweakDB:GetFlat(flat)
            if type(cur) == "number" then count(setTo(flat, math.max(cur, ARM_TURN))) end
        end
    end
    return string.format("reaction: squad joins after %s s (game 1.5), second call after %s s (game 2.5), first round after %.2f s (game 0.35), aiming arm %d deg/s (game 150-180) - %d/%d values",
        tostring(TweakDB:GetFlat("AIGeneralSettings.avoidCombatBuffer")), tostring(TweakDB:GetFlat("AIGeneralSettings.callingAlliesToCombatDelay")),
        FIRST_ROUND, ARM_TURN, ok, total)
end

-- first = part of the start-up report; later calls (every VISION_EVERY s) only re-apply, and log what changed
local function perceive(first)
    if not PERCEIVE then
        if first then say("perception: left alone (PERCEIVE = false)") end
        return
    end
    local sp = perceiveSpeed(first)
    local sh = perceiveShapes()
    local re = perceiveReaction()
    if first then
        say("perception: " .. (sp or "speed: unchanged"))
        say("  " .. sh)
        say("  " .. re)
    elseif sp ~= nil then
        print(TAG .. "perception: " .. sp)
    end
end

------------------------------------------------------------------------------------------ temperaments --

-- Finds an ability's own prerequisite ("has the stat") and package ("gives the stat") among its inline records,
-- by what they hold, so nothing is assumed about their numbering. Returns prereq, package (names) or nil.
local function ownTemperRecords(name)
    local stat = id("BaseStats." .. name)
    -- a stat is named by record (a modifier) or by plain name (a prerequisite), depending on the record type
    local function isStat(v)
        if v == nil then return false end
        local ok, val = pcall(function() return v.value end)   -- a read: safe inside pcall
        return ok and (val == stat.value or val == name or val == "BaseStats." .. name)
    end
    local prereq, package, modifiers = nil, nil, {}
    for i = 0, 7 do
        local r = "Ability." .. name .. "_inline" .. i
        if exists(r) then
            local st = TweakDB:GetFlat(r .. ".statType")
            if isStat(st) then
                if TweakDB:GetFlat(r .. ".valueToCheck") ~= nil then prereq = prereq or r
                elseif TweakDB:GetFlat(r .. ".value") ~= nil then modifiers[#modifiers + 1] = id(r) end
            end
        end
    end
    for i = 0, 7 do
        local r = "Ability." .. name .. "_inline" .. i
        local stats = exists(r) and TweakDB:GetFlat(r .. ".stats") or nil
        if type(stats) == "table" then
            for _, m in ipairs(modifiers) do
                if contains(stats, m) then package = package or r end
            end
        end
    end
    return prereq, package
end

local function restoreTemperaments()
    if not RESTORE_TEMPERAMENTS then say("temperaments: left as Combat Revolution set them (RESTORE_TEMPERAMENTS = false)"); return end
    local notes, done = {}, 0
    for _, name in ipairs({ "IsBalanced", "IsDefensive" }) do
        local ab = "Ability." .. name
        local now = TweakDB:GetFlat(ab .. ".abilityPackage")
        local prereq, package = ownTemperRecords(name)
        if not exists(ab) or now == nil then
            notes[#notes + 1] = name .. ": ability missing"
        elseif not prereq or not package then
            notes[#notes + 1] = name .. ": its own records were not found - left as it is"
        elseif now.value == id(package).value then
            notes[#notes + 1] = name .. ": already its own type"; done = done + 1
        elseif TweakDB:SetFlat(ab .. ".abilityPackage", id(package)) == true and storeRecordArray(ab .. ".prereqsForUse", { id(prereq) }) then
            notes[#notes + 1] = name .. ": its own type again (" .. package .. ", " .. prereq .. ")"; done = done + 1
        else
            notes[#notes + 1] = name .. ": write FAILED"
        end
    end
    say(string.format("temperaments: %d/2 restored (Combat Revolution made both act as reckless) - %s", done, table.concat(notes, "; ")))
end

------------------------------------------------------------------------------------------------ entries --

local function entryTools()
    if not ENTRY_TOOLS then say("entries: left as the mods set them (ENTRY_TOOLS = false)"); return end
    -- 1. the squad's chase ticket: not only the enemy closest to V
    local tickets = 0
    for _, t in ipairs({ "Tickets.CatchUp", "Tickets.CatchUpHard", "Tickets.CatchUpEasy" }) do
        local changed = editList({ flat = t .. ".activationCondition", remove = { "Condition.SquadClosestToCombatTarget" } })
        if changed ~= nil then tickets = tickets + 1 end
    end
    -- 2. Enemies of NC's push out of cover: ends on "sees V from close up" or "next to V", not on first sight
    local pushNote = "push out of cover: Enemies of NC's is not there"
    if TweakDB:GetFlat("CoverSprintToTargetNextPhaseOROR.OR") ~= nil then
        local close
        for _, c in ipairs(PUSH_STOP_CLOSE) do if not close and exists(c) then close = c end end
        local ready = close ~= nil and exists("Condition.TargetIsVisible") and exists("Condition.CatchUpAccuracyCondition_inline0")
        if ready and not exists(PUSH_STOP) then ready = TweakDB:CloneRecord(PUSH_STOP, "Condition.CatchUpAccuracyCondition_inline0") == true end
        ready = ready and storeRecordArray(PUSH_STOP .. ".AND", { id("Condition.TargetIsVisible"), id(close) })
        if ready then
            if TweakDB:GetFlat(PUSH_STOP .. ".invert") ~= nil then TweakDB:SetFlat(PUSH_STOP .. ".invert", false) end
            local changed = editList({ flat = "CoverSprintToTargetNextPhaseOROR.OR",
                remove = { "Condition.TargetIsVisible", "Condition.MinAccuracyValue0dot95" }, add = { PUSH_STOP, PUSH_STOP_NEXT_TO } })
            pushNote = changed ~= nil and ("push out of cover carries on until V is seen within " .. close:match("Below(%d+)m") .. " m or is 4 m away")
                or "push out of cover: write FAILED"
        else
            pushNote = "push out of cover: could not build the stop rule - left as Enemies of NC set it"
        end
    end
    -- 3. flash and smoke for ordinary rank 2 / 3 gunners
    local groups, added = 0, 0
    for _, g in ipairs(GRENADE_GROUPS) do
        local changed = editList({ flat = g[1] .. ".abilities", add = g[2] })
        if changed ~= nil then groups = groups + 1; added = added + changed end
    end
    -- 4. sprinting out of cover more often
    local cooled = {}
    for _, c in ipairs(PUSH_COOLDOWNS) do
        local before = TweakDB:GetFlat(c.flat)
        if type(before) == "number" then
            if before > c.value then TweakDB:SetFlat(c.flat, c.value) end
            cooled[#cooled + 1] = string.format("%s %s -> %s s", c.what, tostring(before), tostring(TweakDB:GetFlat(c.flat)))
        end
    end
    say(string.format("entries: chase ticket no longer closest-only on %d/3 tickets; %s; flash / smoke on %d/%d ability groups (%d added)",
        tickets, pushNote, groups, #GRENADE_GROUPS, added))
    if #cooled > 0 then say("  " .. table.concat(cooled, "; ")) end
    -- 5. kill-zone memory: an enemy told to hold does not leave cover towards V either
    local wary, noWary = ensureWaryCondition()
    local held = 0
    for _, flat in ipairs(WARY_COVER_LISTS) do
        local changed = editList({ flat = flat, add = wary and { wary } or {}, remove = wary and {} or { WARY_COND } })
        if changed ~= nil and wary then held = held + 1 end
    end
    say(wary and string.format("  kill zone: wary enemies hold - no catch-up, and %d/%d of Enemies of NC's ways out of cover", held, #WARY_COVER_LISTS)
        or ("  kill zone: not wired (" .. tostring(noWary) .. ")"))
end

-------------------------------------------------------------------------------------------------- cover --

-- "V lost for a while, or a breacher / reckless enemy" as an OR condition (a copy of the game's chase trigger)
local function ensureLostOr(name, trigger)
    if not exists("Condition.CatchUpAccuracyCondition") or not exists(trigger) then return nil end
    if not exists(name) and TweakDB:CloneRecord(name, "Condition.CatchUpAccuracyCondition") ~= true then return nil end
    local bold = ensureBreachCondition() or "Condition.AbilityIsReckless"
    if not exists(bold) then return nil end
    if not storeRecordArray(name .. ".OR", { id(trigger), id(bold) }) then return nil end
    if TweakDB:GetFlat(name .. ".invert") ~= nil then TweakDB:SetFlat(name .. ".invert", false) end
    return name
end

-- writes a number when it differs; returns "old -> new" or nil when the value is not there
local function coverValue(flat, value, lower)
    local before = TweakDB:GetFlat(flat)
    if type(before) ~= "number" then return nil end
    local want = lower and math.min(before, value) or value
    if math.abs(before - want) > 0.0001 then TweakDB:SetFlat(flat, want) end
    return string.format("%s -> %s", tostring(before), tostring(TweakDB:GetFlat(flat)))
end

local function coverHold()
    if not COVER_HOLD then say("cover: as the mods set it (COVER_HOLD = false)"); return end
    local wary = ensureWaryCondition()
    -- 1. leaving cover to chase
    local leave = ensureLostOr(COVER_LEAVE_OR, COVER_LEAVE_TRIGGER)
    local leaveNote = "leave cover to chase: could not build the rule - left as Enemies of NC set it"
    if leave then
        local add = { leave, "Condition.TicketCheckCatchUp", "Condition.NotAbilityIsCautious" }
        if wary then add[#add + 1] = wary end
        local changed, missing = editList({ flat = "Condition.CatchUpFromCoverCondition.AND", add = add })
        if changed == nil then
            leaveNote = "leave cover to chase: " .. tostring(missing)
        else
            leaveNote = string.format("leave cover to chase: chase ticket, not cautious, %sV lost (a third of the fade) or a breacher (%d added%s)",
                wary and "not wary, " or "", changed, #missing > 0 and ("; missing " .. table.concat(missing, ", ")) or "")
        end
    end
    -- 2. Enemies of NC's push out of cover
    local push = ensureLostOr(COVER_PUSH_OR, COVER_PUSH_TRIGGER)
    local pushed, pushLists = 0, 0
    if push then
        for _, flat in ipairs(WARY_COVER_LISTS) do
            local changed = editList({ flat = flat, replace = { { { "Condition.NotMinAccuracyValue0dot95", "Condition.NotMinAccuracyValue0dot85",
                "Condition.NotMinAccuracyValue0dot66" }, push } } })
            if changed ~= nil then pushLists = pushLists + 1; pushed = pushed + changed end
        end
    end
    -- 3. numbers: how near V a cover may be, how often a new one is looked for, when a hit cover is given up
    local values = {}
    local function note(label, r) if r then values[#values + 1] = label .. " " .. r end end
    local near = TweakDB:GetFlat("Condition.SelectedCoverToTargetAbove7m.distance")
    if near ~= nil and pcall(function() near.X = COVER_MIN_DISTANCE end) then
        local before = "7"
        TweakDB:SetFlat("Condition.SelectedCoverToTargetAbove7m.distance", near)
        local back = TweakDB:GetFlat("Condition.SelectedCoverToTargetAbove7m.distance")
        local ok, x = pcall(function() return back.X end)
        if ok then values[#values + 1] = string.format("go to a cover more than %s m from V (game %s)", tostring(x), before) end
    end
    for _, p in ipairs({ "ThreatDistance", "InitialThreatDistance", "MediumRingThreatDistance" }) do
        note(p .. " min", coverValue("coverSelectionParameters." .. p .. ".threatMinDistance", COVER_MIN_DISTANCE, true))
    end
    note("look for a new cover every", coverValue("CoverActions.SetDesiredCoverCooldown.duration", COVER_RESELECT, true))
    note("new cover after a push", coverValue("CoverCatchUpDelaySelectCoverCooldown.duration", COVER_PICK_AFTER_PUSH, true))
    note("hits to give up a cover", coverValue("coverSelectionParameters.UtilityLoss.hitsTakenToClearScoreCover", COVER_HITS, true))
    note("hit cover scored down x", coverValue("coverSelectionParameters.UtilityLoss.utilityLossMultiplier", COVER_LOSS, false))
    say("cover: " .. leaveNote)
    say(string.format("  push out of cover: V lost (15 %% of the fade) or a breacher - %d/%d of Enemies of NC's lists (%d changes)", pushLists, #WARY_COVER_LISTS, pushed))
    say("  " .. (#values > 0 and table.concat(values, "; ") or "no cover numbers found"))
end

-- "Carries the reload marker" as an AI condition (a copy of the game's "not cloaked", turned round). Returns it, or nil + why.
local function ensureReloadCondition()
    if not RELOAD_DISCIPLINE then return nil, "RELOAD_DISCIPLINE = false" end
    if not pcall(function() return LFReload.Hooked() end) then return nil, "Reload.reds is not loaded" end
    if not exists(RELOAD_EFFECT) then return nil, "the reload marker is not there (r6\\tweaks\\LocalFixes\\breach.yaml)" end
    if not exists(RELOAD_COND) then
        if not exists("Condition.NotCloaked") then return nil, "Condition.NotCloaked missing" end
        if TweakDB:CloneRecord(RELOAD_COND, "Condition.NotCloaked") ~= true then return nil, "could not create " .. RELOAD_COND end
    end
    if TweakDB:GetFlat(RELOAD_COND .. ".statusEffect") == nil or TweakDB:GetFlat(RELOAD_COND .. ".invert") == nil then
        return nil, "Condition.NotCloaked is not a status-effect condition on this game version"
    end
    if TweakDB:SetFlat(RELOAD_COND .. ".statusEffect", id(RELOAD_EFFECT)) ~= true or TweakDB:SetFlat(RELOAD_COND .. ".invert", false) ~= true
        or TweakDB:GetFlat(RELOAD_COND .. ".invert") ~= false then
        return nil, "could not point " .. RELOAD_COND .. " at the marker"
    end
    if TweakDB:GetFlat(RELOAD_COND .. ".gameplayTag") ~= nil then TweakDB:SetFlat(RELOAD_COND .. ".gameplayTag", "None") end
    if TweakDB:GetFlat(RELOAD_COND .. ".statusEffectType") ~= nil then TweakDB:SetFlat(RELOAD_COND .. ".statusEffectType", "") end
    return RELOAD_COND
end

-- reload discipline and cover spacing
local function squadDiscipline()
    local cond, why = ensureReloadCondition()
    local changed, missing = editList({ flat = AMMO_LOW, add = cond and { cond } or {}, remove = cond and {} or { RELOAD_COND } })
    if changed == nil then
        say("reload discipline: not wired (the game's ammo check " .. AMMO_LOW .. ": " .. tostring(missing) .. ")")
    elseif cond then
        say("reload discipline: a marked enemy may top up early - added to the game's \"magazine under half\" check (" .. #TweakDB:GetFlat(AMMO_LOW) .. " ways to pass it)")
    else
        say("reload discipline: not wired (" .. tostring(why) .. ")")
    end
    -- melee: more of them may close on V at the same time
    local closers = TweakDB:GetFlat("Tickets.MeleeApproach.maxNumberOfTickets")
    if not MELEE_APPROACH_TICKETS then
        say("melee approach: left as the mods set it (MELEE_APPROACH_TICKETS = false)")
    elseif type(closers) ~= "number" then
        say("melee approach: the game's approach ticket was not found - nothing changed")
    else
        if closers >= 0 and closers < MELEE_APPROACH_TICKETS then TweakDB:SetFlat("Tickets.MeleeApproach.maxNumberOfTickets", MELEE_APPROACH_TICKETS) end
        say(string.format("melee approach: %d melee enemies may close on V at the same time (was %d)", TweakDB:GetFlat("Tickets.MeleeApproach.maxNumberOfTickets"), closers))
    end
    if not COVER_SPACING then say("cover spacing: left as the game has it (COVER_SPACING = false)"); return end
    local never, prefer = TweakDB:GetFlat(SPACING .. ".minimalDistance"), TweakDB:GetFlat(SPACING .. ".minimalPreferredDistance")
    if type(never) ~= "number" or type(prefer) ~= "number" then say("cover spacing: the game's spacing rule was not found - nothing changed"); return end
    if never < COVER_SPACING.never then TweakDB:SetFlat(SPACING .. ".minimalDistance", COVER_SPACING.never) end
    if prefer < COVER_SPACING.prefer then TweakDB:SetFlat(SPACING .. ".minimalPreferredDistance", COVER_SPACING.prefer) end
    say(string.format("cover spacing: no cover within %.1f m of a squadmate (was %.1f), marked down within %.1f m (was %.1f)",
        TweakDB:GetFlat(SPACING .. ".minimalDistance"), never, TweakDB:GetFlat(SPACING .. ".minimalPreferredDistance"), prefer))
end

-- the list a command throw's own conditions are in ("<action>_inlineN.AND"), found by what it holds
local function orderedList(kind)
    for _, inl in ipairs({ "_inline1", "_inline0", "_inline2" }) do
        local flat = "ItemHandling.CommandThrowGrenade" .. kind .. inl .. ".AND"
        local list = TweakDB:GetFlat(flat)
        if type(list) == "table" and (contains(list, id(THROW_COND)) or contains(list, id(ORDERED_COND))) then return flat end
    end
    return nil
end

local function orderedThrow()
    local want = ORDERED_THROW_IN_THE_OPEN and pcall(function() return LFGrenade.Hooked() end)
    local parts = TweakDB:GetFlat(THROW_COND .. ".AND")
    if want and (type(parts) ~= "table" or #parts < 2) then
        say("ordered grenade: the game's throw condition was not found - nothing changed"); return
    end
    if want and not exists(ORDERED_COND) and TweakDB:CloneRecord(ORDERED_COND, THROW_COND) ~= true then
        say("ordered grenade: could not create " .. ORDERED_COND .. " - nothing changed"); return
    end
    if want then
        -- the first entry of the game's list is the distance-and-facing check (15-30 m, within 60 degrees): kept as it is
        local keep = { parts[1] }
        for _, n in ipairs({ "Condition.CalculatePathStraightToTarget1mBack", "Condition.HasRangedWeapon" }) do
            if exists(n) then keep[#keep + 1] = id(n) end
        end
        if not storeRecordArray(ORDERED_COND .. ".AND", keep) then say("ordered grenade: write FAILED - nothing changed"); return end
    end
    local done, found = 0, 0
    for _, kind in ipairs(ORDERED_KINDS) do
        local flat = orderedList(kind)
        if flat then
            found = found + 1
            local changed = editList({ flat = flat, replace = want and { { THROW_COND, ORDERED_COND } } or { { ORDERED_COND, THROW_COND } } })
            if changed ~= nil then done = done + 1 end
        end
    end
    if want then
        say(string.format("ordered grenade: thrown on open ground too - %d/%d of the game's command throws no longer wait for V to be behind something", done, #ORDERED_KINDS))
    else
        say("ordered grenade: as the game has it (" .. (ORDERED_THROW_IN_THE_OPEN and "Grenade.reds is not loaded" or "ORDERED_THROW_IN_THE_OPEN = false") .. ")")
    end
end

-- the script halves (r6\scripts\LocalFixes_Game25): which are compiled and loaded
local function reportScripts()
    local function on(f) local ok, v = pcall(f); return ok and v == true end
    local gait = on(function() return LFGaitMix.Hooked() end)
    local breach = on(function() return LFBreachRules.Hooked() end)
    local temper = on(function() return LFTemperament.Hooked() end)
    local flanks = on(function() return LFMBAIBridge.FlanksUnblocked() end)
    say(string.format("scripts: gait mix %s, breach %s, faction temperaments %s, MBAI flanks %s",
        gait and "on" or "NOT loaded", breach and "on" or "NOT loaded", temper and "on" or "NOT loaded",
        flanks and "unblocked (MBAI no longer steps aside for Immersive Shooting AI)" or "still blocked by Immersive Shooting AI (the patched Compatibility.reds is not in)"))
    say(string.format("  modules: officers %s, faction doctrine %s, punish pushes %s, kill-zone memory %s (settings: Enemy Tactics)",
        on(function() return LFOfficers.Hooked() end) and "on" or "NOT loaded", on(function() return LFDoctrines.Hooked() end) and "on" or "NOT loaded",
        on(function() return LFPunish.Hooked() end) and "on" or "NOT loaded", on(function() return LFKillZone.Hooked() end) and "on" or "NOT loaded"))
    say("  wounded and rescuers: " .. (on(function() return LFWounded.Hooked() end)
        and ("left out of pushes" .. (on(function() return LFWounded.Relentless() end) and " (Relentless Live Dismemberment found: its survivors and rescuers are read from it)"
            or " (Relentless Live Dismemberment not installed: the game's own limb markers only)"))
        or "NOT loaded (Wounded.reds)"))
    say(string.format("  modules: breach grenade %s, different doors %s, reload discipline %s, missing check-ins %s",
        on(function() return LFGrenade.Hooked() end) and "on" or "NOT loaded", on(function() return LFFlank.Hooked() end) and "on" or "NOT loaded",
        on(function() return LFReload.Hooked() end) and "on" or "NOT loaded",
        on(function() return LFCheckIn.Hooked() end) and (on(function() return LFCheckIn.ThroughMbai() end) and "on (alerts go through Much Better AI's camp search)"
            or "on (the game's own body alert)") or "NOT loaded"))
    say(string.format("  modules: melee sprint %s, evasive approach %s",
        on(function() return LFMeleeRush.Hooked() end) and "on" or "NOT loaded", on(function() return LFEvade.Hooked() end) and "on" or "NOT loaded"))
    if flanks and TweakDB:GetFlat("MBAI.NativeSettings.EnableMarksmanship") == true then
        say("  WARNING: MBAI's Marksmanship is ON while its Immersive Shooting AI check is patched out - two mods now decide enemy accuracy. Switch MBAI's Marksmanship off.")
    end
end

------------------------------------------------------------------------------------------ V diagnostics --
-- Why V takes no damage. vcheck() writes V's state to vcheck.txt in this folder (appended): health, the
-- IsInvulnerable stat, the Invulnerable / Immortal god modes with the mods that set them, the state machine's
-- vitals / high level, and every status effect on V with its time left. It runs on the first frame after
-- "Reload all mods" when V is in the world, on demand from CET's console: GetMod("MBAIBridge").vcheck(),
-- and by itself when V has been invulnerable for WATCH_SECONDS in a row (once per stretch).
-- Reads only; changes nothing. (Console prints don't reach scripting.log in this CET, hence the file.)
local WATCH_SECONDS = 8.0

-- Stuck invulnerability. Other mods make V invulnerable for a moment and are meant to take it back; when one of
-- these sources is still on V after its limit, it is stuck: the bridge writes a snapshot and removes that source
-- (only that one - every other god mode is left alone). Seen 2026-11-30: True Cyberpsychosis' rampage ("loss of
-- control" auto-fire, 5-8 s, then 3-5 s to come round) left "TCP_Rampage" on after a Second Heart revive and V took
-- no damage for the rest of the session.
local FIX_STUCK_INVULNERABILITY = true
-- god mode source -> seconds it may legitimately last. TCP_Rampage: 5-8 s rampage + 3-5 s recovery = 13 s at most.
-- (The leak happens after every rampage; while Second Heart is ready the game's own Immortal override masks it,
-- so it only shows once Second Heart has been used.)
local STUCK_LIMITS = { TCP_Rampage = 15.0 }

local function playerNow()
    local ok, p = pcall(function() return Game.GetPlayer() end)
    if ok and p ~= nil then return p end
    return nil
end

local function try(f)
    local ok, r = pcall(f)
    if ok then return tostring(r) end
    return "ERR " .. tostring(r)
end

local function invulnerableNow(p)
    local ok, inv = pcall(function()
        local id = p:GetEntityID()
        return Game.GetStatsSystem():GetStatValue(id, gamedataStatType.IsInvulnerable) > 0
            or Game.GetGodModeSystem():HasGodMode(id, Enum.new("gameGodModeType", "Invulnerable"))
    end)
    return ok and inv == true
end

local function vcheck(why, extra)
    local p = playerNow()
    if p == nil then return "V is not in the world" end
    local id = p:GetEntityID()
    local lines = {}
    local function L(s) lines[#lines + 1] = s end
    L(string.format("=== %s  (%s)", try(function() return os.date("%Y-%m-%d %H:%M:%S") end), why or "check"))
    for _, s in ipairs(extra or {}) do L(s) end
    L("health % " .. try(function() return Game.GetStatPoolsSystem():GetStatPoolValue(id, gamedataStatPoolType.Health, true) end)
        .. " | stat IsInvulnerable " .. try(function() return Game.GetStatsSystem():GetStatValue(id, gamedataStatType.IsInvulnerable) end)
        .. " | blocking " .. try(function() return Game.GetStatsSystem():GetStatValue(id, gamedataStatType.IsBlocking) end))
    for _, t in ipairs({ "Invulnerable", "Immortal" }) do
        L("god mode " .. t .. ": " .. try(function()
            local g = Game.GetGodModeSystem()
            local e = Enum.new("gameGodModeType", t)
            local src = {}
            for _, n in ipairs(g:GetGodModeSources(id, e)) do src[#src + 1] = (n.value or tostring(n)) end
            return tostring(g:HasGodMode(id, e)) .. "  set by: " .. (#src > 0 and table.concat(src, ", ") or "-")
        end))
    end
    L("vitals / high level: " .. try(function()
        local bb = p:GetPlayerStateMachineBlackboard()
        local d = Game.GetAllBlackboardDefs().PlayerStateMachine
        return bb:GetInt(d.Vitals) .. " / " .. bb:GetInt(d.HighLevel)
    end))
    -- The effects come as lines of text from the script (CombatAwareness.reds: EffectLines), never as objects.
    -- This list used to be the effect objects themselves; Lua keeps what it is handed until its memory sweep,
    -- and an effect that ran out meanwhile was destroyed by that sweep - which crashed the game on 2026-12-01
    -- 18:55:49, 24 s after the check of 18:55:25 had listed an effect with 23.7 s left.
    local ok, fx = pcall(function() return LFCombatAwareness.EffectLines(p) end)
    if ok and type(fx) == "table" then
        L("status effects on V: " .. #fx)
        for _, line in ipairs(fx) do L("  " .. tostring(line)) end
    else
        L("status effects: not listed (CombatAwareness.reds is not loaded)")
    end
    local f = io.open("vcheck.txt", "a")
    if f then f:write(table.concat(lines, "\n"), "\n\n"); f:close() end
    print(TAG .. "V check written to MBAIBridge\\vcheck.txt (" .. (why or "check") .. ")")
    return table.concat(lines, "\n")
end

-- seconds each listed source has been on V without a break
local stuckHeld = {}

local function invulnerableSources(p)
    local ok, list = pcall(function()
        local out = {}
        for _, n in ipairs(Game.GetGodModeSystem():GetGodModeSources(p:GetEntityID(), Enum.new("gameGodModeType", "Invulnerable"))) do
            out[#out + 1] = (n.value or tostring(n))
        end
        return out
    end)
    return ok and list or {}
end

local function clearStuck(p, step)
    if not FIX_STUCK_INVULNERABILITY then return end
    local present = {}
    for _, src in ipairs(invulnerableSources(p)) do present[src] = true end
    for src, limit in pairs(STUCK_LIMITS) do
        if present[src] then
            stuckHeld[src] = (stuckHeld[src] or 0) + step
            if stuckHeld[src] >= limit then
                vcheck(string.format("%s invulnerability on V for %.0f s (its limit %.0f s) - removing it", src, stuckHeld[src], limit))
                pcall(function()
                    Game.GetGodModeSystem():RemoveGodMode(p:GetEntityID(), Enum.new("gameGodModeType", "Invulnerable"), CName.new(src))
                end)
                local still = false
                for _, s in ipairs(invulnerableSources(p)) do if s == src then still = true end end
                local line = still and ("could NOT remove stuck invulnerability " .. src)
                    or ("removed stuck invulnerability " .. src .. " - V takes damage again")
                print(TAG .. line)
                local f = io.open("vcheck.txt", "a")
                if f then f:write("--> ", line, "\n\n"); f:close() end
                stuckHeld[src] = 0
            end
        else
            stuckHeld[src] = 0
        end
    end
end

-- Death / revive watch (2026-11-30: "Fenix Rebirth doesn't trigger"). Fenix Rebirth lets Second Heart go first while
-- it is ready, is blocked in scenes / with no-teleport and similar restrictions, and never sees deaths that skip its
-- damage hook (ForceKill and the like). Fenix's own log needs RedLogger, which is not installed. So every revive and
-- every real death is noted in vcheck.txt with what decided it.
local hpSamples = {}                         -- V's health % over the last seconds, newest last
local secondHeartWas, fenixWas = false, false

local function note(line)
    print(TAG .. line)
    local f = io.open("vcheck.txt", "a")
    if f then f:write("--> ", try(function() return os.date("%Y-%m-%d %H:%M:%S") end), "  ", line, "\n\n"); f:close() end
end

local function hasEffect(p, name)
    local ok, r = pcall(function() return StatusEffectSystem.ObjectHasStatusEffect(p, TweakDBID.new(name)) end)
    return ok and r == true
end

local function fenixPending(p)
    local ok, r = pcall(function() return FenixRebirthRuntime.Get(p:GetGame()):IsRebirthPending() end)
    return ok and r == true
end

local function lifeLines(p)
    local id = p:GetEntityID()
    local ready = "?"
    pcall(function()
        local has = Game.GetStatsSystem():GetStatValue(id, gamedataStatType.HasSecondHeart) > 0
        ready = tostring(has and not hasEffect(p, "BaseStatusEffect.SecondHeartCooldown"))
    end)
    local hp = {}
    for _, s in ipairs(hpSamples) do hp[#hp + 1] = string.format("%.0f", s) end
    return {
        "health % over the last seconds: " .. (#hp > 0 and table.concat(hp, " ") or "-"),
        "Second Heart ready: " .. ready .. "   (while it is ready, Fenix Rebirth lets Second Heart revive V instead)",
        "Fenix Rebirth active: " .. try(function() return p:FenixRebirthIsActive() end)
            .. " | blocked by: '" .. try(function() return p:FenixRebirthBlockedBy() end) .. "' (empty = allowed)"
            .. " | rebirth pending: " .. tostring(fenixPending(p)),
        "ForceKill on V: " .. tostring(hasEffect(p, "BaseStatusEffect.ForceKill")) .. "   (a forced kill skips Fenix's damage hook)",
    }
end

local function lifeWatch(p)
    local ok, hp = pcall(function() return Game.GetStatPoolsSystem():GetStatPoolValue(p:GetEntityID(), gamedataStatPoolType.Health, true) end)
    if ok and type(hp) == "number" then
        hpSamples[#hpSamples + 1] = hp
        if #hpSamples > 6 then table.remove(hpSamples, 1) end
    end
    local sh = hasEffect(p, "BaseStatusEffect.SecondHeart")
    if sh and not secondHeartWas then note("Second Heart revived V (Fenix Rebirth steps aside while Second Heart is ready)") end
    secondHeartWas = sh
    local fx = fenixPending(p)
    if fx and not fenixWas then note("Fenix Rebirth started a rebirth") end
    fenixWas = fx
end

local function onPlayerDeath()
    local p = playerNow()
    if p ~= nil then vcheck("V DIED - no revive", lifeLines(p)) end
end

------------------------------------------------------------------------------------- MBAI's live settings --
-- What MBAI's scripts actually read (its settings.json, published as MBAI.NativeSettings.* by its CET part).
local function reportMbaiSettings()
    if TweakDB:GetFlat("MBAI.NativeSettings.Ready") == nil then say("MBAI settings: not published (Much Better AI missing?)"); return end
    local function on(key)
        local v = TweakDB:GetFlat("MBAI.NativeSettings." .. key)
        if v == nil then return key .. "=?" end
        return key .. "=" .. (v == true and "on" or v == false and "off" or tostring(v))
    end
    say("MBAI settings in the game: ready=" .. tostring(TweakDB:GetFlat("MBAI.NativeSettings.Ready")))
    say("  " .. table.concat({ on("EnableFootwork"), on("EnableFireteam"), on("FireteamFlank"), on("FireteamSuppressors"),
        on("FireteamProtectors"), on("FireteamGrenades"), on("FireteamNetrunners") }, ", "))
    say("  " .. table.concat({ on("FireteamGrenadeGlobalGap"), on("FireteamFlankMult"), on("EnableStealth"),
        on("EnableCapabilityDoctrine"), on("EnableMarksmanship") }, ", "))
    say("  " .. table.concat({ on("EnableCapabilityDoctrine"), on("CapabilityOpticalCamo"), on("CapabilityTechCharge"), on("CapabilitySandevistan"),
        on("CapabilityKerenzikov"), on("CapabilityBerserk"), on("CapabilityChargeJump"), on("CapabilityMeleeStyles"), on("CapabilityGrappleEscape"),
        on("CapabilityCEFlashStep"), on("CapabilityCEMedusa"), on("CapabilityAllyNetrunners") }, ", "))
    say("  " .. table.concat({ on("EnableEnvironment"), on("EnvironmentGunners"), on("EnvironmentUploads"), on("EnvironmentHeldGrenades"),
        on("EnvironmentVehicleTakeover"), on("EnvironmentWarnings"), on("EnvironmentAttackInterval"), on("EnvironmentUploadDuration"),
        on("TireTargetingChance") }, ", "))
    say("  " .. table.concat({ on("EnableStealth"), on("StealthDetection"), on("StealthDetectionStrength"), on("StealthInvestigatingMult"),
        on("StealthAlertedMult"), on("StealthTieredVision"), on("StealthTriggers"), on("StealthAlerts"), on("StealthSearch"),
        on("StealthBodies"), on("StealthHitResponse"), on("StealthFreeHits"), on("EnableSensors") }, ", "))
    say("  " .. table.concat({ on("StealthNoise"), on("StealthNoiseReactions"), on("AcousticMovement"), on("AcousticFootsteps"),
        on("AcousticJumpLanding"), on("AcousticTraversal"), on("AcousticInteraction"), on("AcousticDoors"), on("AcousticHandling"),
        on("AcousticDestruction"), on("AcousticBody"), on("AcousticCombat"), on("AcousticEscalation"), on("StealthGunfire"),
        on("StealthTakedowns") }, ", "))
end

-------------------------------------------------------------------------------------------------- run --

local pending = false
local watchTimer, invulnerableFor, watchReported = 0.0, 0.0, false
local visionTimer = 0.0

registerForEvent("onInit", function()
    pending = true   -- the work waits for the first frame: MBAI and Enemies of NC write these records in their onInit
    -- a real death (Second Heart and Fenix Rebirth both keep V from dying, so this only comes when neither did)
    pcall(function() Observe("PlayerPuppet", "OnDeath", function() onPlayerDeath() end) end)
end)

registerForEvent("onUpdate", function(delta)
    if pending then
        pending = false
        report = {}
        fixFootwork()
        knowledgeChase()
        fastHops()
        visionKey = nil
        mirrorVision(true)
        speedKey = nil
        perceive(true)
        sprintToCover()
        restoreTemperaments()
        entryTools()
        coverHold()
        coverHacks()
        squadDiscipline()
        orderedThrow()
        meleeTickets()
        reportScripts()
        reportMbaiSettings()
        writeReport()
        local p0 = playerNow()
        if p0 ~= nil then vcheck("after the mods (re)loaded", lifeLines(p0)) end
        return
    end
    -- invulnerability watch, once a second
    watchTimer = watchTimer + (delta or 0)
    if watchTimer < 1.0 then return end
    local step = watchTimer
    watchTimer = 0.0
    -- the game's side vision changed (Enemy Vision's day / night switch, a slider): MBAI's shapes follow
    visionTimer = visionTimer + step
    if visionTimer >= VISION_EVERY then
        visionTimer = 0.0
        mirrorVision(false)
        perceive(false)
    end
    local p = playerNow()
    if p ~= nil then clearStuck(p, step); lifeWatch(p) end
    if p ~= nil and invulnerableNow(p) then
        invulnerableFor = invulnerableFor + step
        if invulnerableFor >= WATCH_SECONDS and not watchReported then
            watchReported = true
            vcheck(string.format("V invulnerable for %.0f s in a row", invulnerableFor))
        end
    else
        invulnerableFor, watchReported = 0.0, false
    end
end)

return { version = "1.4", vcheck = function() return vcheck("console") end }
