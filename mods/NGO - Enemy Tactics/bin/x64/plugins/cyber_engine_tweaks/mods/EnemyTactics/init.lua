-- Enemy Tactics - the settings and the log of the enemy-tactics modules (2026-11-30).
-- Part of "Local Fixes - Game 2.5 compatibility". The modules themselves are game scripts in
-- r6\scripts\LocalFixes_Game25 (one file each); this mod only tells them what to do and writes down what they did:
--   Breach.reds       several enemies go in together            Officers.reds   an officer alive / down changes the squad
--   Doctrine.reds     each faction breaches its own way         Punish.reds     a rush when V reloads, heals or hacks
--   KillZone.reds     the squad avoids where its people died    GaitMix.reds    walk / run / sprint near V
--   Temperament.reds  temperaments by faction                   Resolve.reds    V badly hurt: all commit; nearly wiped: they hold
--   Playstyle.reds    the squad reads how V fights              Wounded.reds    the maimed and their rescuers are left out
--   Grenade.reds      a breach is led by a grenade              Flank.reds      every second breacher comes from the side
--   Reload.reds       top-ups out of V's sight, one at a time   CheckIn.reds    a guard taken down quietly is missed
-- Settings -> Mods -> Enemy Tactics: a main page with each module's switch, and behind "Show advanced settings" every
-- number of every module plus Debug (2026-12-13); a change applies at once (no restart). Saved to config.json in this folder. The scripts forget their settings with every loaded save and
-- start from the same defaults as below, so they are handed over every 2 seconds.
-- tactics_log.txt in this folder: one line per event (breach, punish, kill zone, officer down) with the running
-- gait count. Without this mod the scripts run on their defaults and nothing is logged.

local T = "[EnemyTactics] "
local DEFAULTS = {
    -- breach
    breach = true, breachSquad = 2, breachHold = 6.0, breachUnseen = 2.5, breachCooldown = 20, breachers = 3, breachersBig = 4,
    breachUnseenShare = 0.5,
    -- the maimed (a limb gone, still alive) and the comrades dragging them away are not sent and not counted as
    -- fighters (Wounded.reds; made for Relentless Live Dismemberment, works without it)
    wounded = true,
    -- breach grenade
    grenade = true, grenadeWait = 6.0, grenadeRest = 25,
    -- different doors
    flank = true, flankRadius = 8, flankAngle = 100, flankSeconds = 7, flankMaxPath = 60,
    -- reload discipline
    reload = true, reloadBelow = 0.8, reloadRest = 3.0,
    -- missing check-ins
    checkIn = true, checkSeconds = 150, checkWarn = true, checkWarnAt = 30, checkRest = 120,
    -- commit or fall back
    commit = true, commitHealth = 25, commitCooldown = 15, fallback = true, fallbackLeft = 1, fallbackFrom = 4,
    -- reading V's playstyle
    style = true, styleSniper = true, styleClose = true, styleHacker = true, styleCloak = true, styleSlow = true,
    -- officers
    officers = true, officerPace = 0.7, officerExtra = 1, officerShock = 6, officerLeaderless = 30, officerLeaderlessPace = 1.6,
    officersBack = true, officerElites = false,
    -- faction doctrine
    doctrine = true,
    -- punish pushes
    punish = true, punishReload = true, punishHeal = true, punishHack = true, punishPushers = 2, punishRange = 25, punishSeconds = 5.0,
    punishCooldown = 8,
    -- kill-zone memory
    zone = true, zoneDeaths = 2, zoneRadius = 5.0, zoneWindow = 20, zoneLock = 25,
    -- gait mix
    gait = true, gaitNear = 8, gaitWalk = 1.0, gaitSprint = 1.0,
    -- (2026-12-02, "sprint more") moves without a line of fire sprint, ring moves around V run
    gaitBlindSprint = 0.7, gaitRingRun = 0.9,
    -- melee enemies sprint to close (Melee.reds)
    melee = true, meleeFrom = 6.0,
    -- evasive approach (Evade.reds)
    evadeHop = true, evadeRest = 2.5, evadeBend = true,
    -- the dodge when V aims (Evade.reds: standing enemies too; MbaiBridge.reds: Much Better AI's hop and strafe timing)
    evadeAim = true, evadeGap = 0.35, evadeReact = 0.25, hopScale = 0.3, strafeScale = 0.6,
    -- Sandevistan users avoid bullets in place (SandyAvoid.reds); Kerenzikov users have the game's own (Strafe Tuning)
    -- (2026-12-04) one gate for every in-place avoid, Kerenzikov too: a rest per enemy and a chance per shot
    avoidSandy = true, avoidActiveRest = 1.5, avoidChance = 0.5,
    -- behind V while she is not looking (Blindside.reds, 2026-12-02)
    blind = true, blindRest = 14, blindGap = 4, blindMax = 2, blindAngle = 70, blindSandySpeed = 4.0, blindKeren = true, blindDash = true,
    -- techniques: hit and run from cover (Strike.reds, 2026-12-02)
    strike = true, strikeRest = 12, strikeGap = 5, strikeHold = 0.9, strikeSpeed = 4.0, strikeKeren = true, strikeHoldOther = 1.8,
    -- no open ground under fire (Discipline.reds, 2026-12-02)
    expose = true, exposeQuiet = 3.0, exposeGrace = 1.0, exposeRest = 4, exposeMax = 3, exposeAim = 15,
    -- (Orders.reds, 2026-12-02 22:20) at most this share of the fighters on our orders at once
    orderShare = 0.4,
    -- (Orders.reds, 2026-12-03) other mods' fights: leave another mod's own squads to it (Streets of Night City
    -- runs its own squad engine on the squads it spawns), and only give orders to enemies whose fight is with V
    -- (faction fights leave enemies in combat and hostile to V while they shoot at each other)
    foreignSquads = false, onlyFightingV = true,   -- (12-06 18:40) Streets of Night City's squads take our orders (main stage 3)
    -- (Squad.reds, 2026-12-03 23:45) how far the general character search of the squad look reaches; hostiles are
    -- always searched to the full look (about 80 m). Lower = cheaper on a crowded street.
    lookNear = 60,
    -- (2026-12-02 22:20) seconds until V counts as lost after she breaks sight, in fights (0 = as the mods set it:
    -- the game 15, Enhanced Detection Memory 30 + a 30 s hold). Every "V lost" rule of the AI mods waits on it.
    memoryFade = 5.0,
    -- dash and fire in the open (Weave.reds, 2026-12-02)
    weave = true, weaveChance = 0.7, weaveTime = 4.0, weaveMax = 2, weaveRest = 8,
    -- micro-strafing (Jiggle.reds) and snappier peeks (2026-12-02)
    jiggle = false, jiggleMax = 4,   -- jiggle off since 2026-12-05 (the player: no purposeless orders while V is unseen)
    jiggleIdle = 1.0, jiggleMinStep = 0.6, jiggleMaxStep = 1.6, jigglePauseMin = 0.3, jigglePauseMax = 1.0,
    snap = true, snapSpeed = 2.0, snapTime = 0.4,
    -- duel mode (Duel.reds, 2026-12-05): on (since 2026-12-05 22:00, the player: "check whether ENC CR will be harder with brains")
    duel = true, duelNear = 25, duelAimAngle = 6.0,
    -- (2026-12-06, the player: "widen who is in a duel") enemies that fire at V start one; a duel survives losing her 8 s
    duelEngaged = true, duelEngagedRange = 35, duelEngagedWindow = 3.0, duelAimWidth = 1.0, duelLostTime = 8.0, duelFar = 45,
    duelReactRookie = 0.4, duelReactRegular = 0.25, duelReactElite = 0.15,
    duelChainRookie = 4, duelChainRegular = 5, duelChainElite = 6,
    duelGapRookie = 4.0, duelGapRegular = 3.5, duelGapElite = 3.0,
    duelBurstRookie = 1.2, duelBurstRegular = 1.3, duelBurstElite = 1.4, duelSandySpeed = 3.0,
    -- (2026-12-13) fire wait 0.6 s / stand 0.3 s: the main profile's stage 2 (2026-12-05 22:40) made the defaults
    duelGameShare = 0.35, duelBehindMelee = 0.25, duelBehindOther = 0.1, duelHelp = true, duelLunge = true, duelFireWait = 0.6, duelStand = 0.3, duelMbaiHold = 6,
    -- (23:00) duel, second build: no idle stand (strafe legs facing V), strafe timers x0.4 for duellists, snap dodges on
    -- her shot / a hit, one log line per duel
    duelStrafe = true, duelIdle = 0.6, duelStrafeScale = 0.4, duelShotReact = true,
    duelShotRookie = 0.35, duelShotRegular = 0.65, duelShotElite = 1.0, duelHitRegular = 0.5, duelHitElite = 1.0,
    duelShotAngle = 8, duelLog = true,
    -- (2026-12-06) Phase 4 items 6 + 9: commit-rush on her busy moments, teammates fire when her aim settles on a duellist
    duelCommit = true, duelCommitChance = 0.4, duelCommitRest = 5.0,
    duelPin = true, duelPinCount = 2, duelPinSpeed = 1.5, duelPinTime = 0.8, duelPinRest = 1.5,
    -- (2026-12-06 02:22) item 10 Pursuit, first part: V's relocations logged, a duel kept through her move, fire at the mover
    pursuitLog = true, pursuitKeep = true, pursuitKeepTime = 8.0, pursuitKeepFar = 70, pursuitFire = true, pursuitSnapChance = 0.5,
    pursuitStartSpeed = 3.0, pursuitMinLog = 6,
    -- (2026-12-06 02:55) 10b: the tail (Sandevistan / Kerenzikov owners home on her with windows to fire) and the cut-off
    pursuitTail = true, pursuitTailMax = 2, pursuitTailLead = 0.5, pursuitTailLeg = 0.8, pursuitTailWindow = 0.8, pursuitTailChance = 0.5,
    pursuitCut = true, pursuitCutMax = 1, pursuitCutLead = 2.0, pursuitCutRange = 30,
    -- (2026-12-07) 10c: the far ones move up while she runs; the breach pushes her landing spot sooner
    pursuitUp = true, pursuitUpMax = 3, pursuitUpFar = 25, pursuitUpLen = 10, pursuitUpView = 20,
    pursuitArrive = true, pursuitArriveMin = 8, pursuitArriveFast = 0.4, pursuitArriveStreet = 0.6, pursuitArriveCautious = 1.0,
    -- (2026-12-06 03:10) the blink: Sandevistan / Kerenzikov owners teleported beside her or her aim point when she flees; each chase gives up at random
    pursuitBlink = true, pursuitBlinkKeren = true, pursuitBlinkMax = 3, pursuitBlinkRest = 6.0, pursuitBlinkFlee = 2.5, pursuitBlinkSide = 4.0,
    pursuitBlinkSpread = 3.0, pursuitBlinkFar = 12, pursuitBlinkAim = 0.5, pursuitBlinkGiveUp = 60,
    -- (03:20) chains of blinks back to back, by rank and implant
    pursuitChainLow = 4, pursuitChainMid = 10, pursuitChainHigh = 40, pursuitChainGap = 0.4, pursuitChainHold = 30, pursuitChainFire = 1.5, pursuitBlinkLead = 0.8,
    -- (2026-12-06 19:20, the player: no teleport behind V) every teleport lands within this many deg of her view; 0 = anywhere
    teleportView = 20,   -- (12-07 00:30) 35 was the edge of the screen while V ran
    -- (19:50) how a teleport and a sped-up enemy look (Look.reds): pickers 0-based - vanish / appear 0 flash, 1 glitch, 2 glitch + flash,
    -- 3 cloak shimmer, 4 everything; trail 0 off, 1 Sandevistan, 2 Oda's trail, 3 afterimages, 4 Oda's + afterimages, 5 everything
    lookVanishFx = 4, lookAppearFx = 2, lookTrailFx = 5, lookVanishTime = 0.7, lookAppearTime = 0.5, lookDashIn = true, lookDashSide = 7.0,
    lookDashSpeed = 2.5, lookPath = true, lookFlashStep = true, lookTrailAll = true, lookTrailGap = 0.15,
    -- (20:40) body glitch 0 off, 1 Blackwall, 2 cyberware malfunction, 3 electric arcs, 4 optics, 5 overheat, 6 EMP; world glitch 0 Blackwall
    -- impact, 1 Blackwall zap, 2 electric sparks, 3 Johnny's glitch; Sandevistan Addons' ghosts, ESDE's ghost, body glitch through a trail
    lookBodyFx = 1, lookWorldFx = 0, lookGhosts = true, lookEsde = false, lookBodyTrail = true, lookFast = true, lookFastSpeed = 7.0,   -- (20:50) the player prefers Sandevistan Addons' look to ESDE's
    -- (23:50) a log line for an enemy V hit or aims at that does not fight her (2026-12-13: the focus-whoosh mute moved to NGO - personal)
    ignoredLog = true, toughLog = true, toughHits = 6,
    -- (2026-12-06 00:10) freeze guard: the Deadeye loop of 12-05 23:24
    deadeyeGuard = true,
    -- (2026-12-06 19:00) Cyber Enemies' chrome on more enemies, and our modules aware of it (Chrome.reds)
    chrome = true, chromeFlash = true, chromeRadar = true, chromeAwacs = true, chromeThreat = true, chromeMerge = true,
    chromeReach = 60, chromeShare = 100, chromeCamoUnseen = true, chromeFlashSnap = true, chromeRadarChase = true, chromeLog = true,
    -- brawler rush (Rush.reds, 2026-12-05 21:30): enemies with no gun sprint at V, both profiles
    rush = true, rushFrom = 4.0, rushReach = 30, rushRelease = 2.5, rushShare = 0.5, rushJuice = 1.25, rushRest = 3.0, rushZig = true,
    -- four ways to peek, on top of hit and run (Peek.reds, 2026-12-02)
    feint = true, feintChance = 0.35, feintShow = 0.3, cross = true, crossChance = 0.4,
    pair = true, pairChance = 0.5, pairAngle = 40, peekFlash = true, peekFlashChance = 0.5, peekFlashRest = 20, peekFlashLead = 1.0,
    -- faction temperaments (off for a few hours on 2026-12-01; back, rewritten on status effects - see Temperament.reds)
    temperaments = true,
    -- log
    log = true,
    logStatus = true,   -- every 20 s in a fight: what the squad looks like and why no breach started
    -- (2026-12-05) the Combat Evolved patch's policy stage these settings were last given (see PROFILE_POLICY)
    ceStage = 0,
    -- (2026-12-05 22:00) the main profile's own stage (MAIN_STAGE below)
    mainStage = 0,
    -- (2026-12-13) the menu: Advanced and Debug shown (Lua only, not handed to the scripts)
    showAdvanced = false,
}
local cfg = {}
local CONFIG = "config.json"
-- (2026-12-04) The Combat Evolved test profile in Vortex deploys its own copy of this package plus the Combat Evolved
-- patch, which puts the file combat_evolved_profile.txt in this folder (2026-12-05: the patch ships it, not the copy). There Combat Evolved runs the squads the way its author made them:
-- every module starts OFF, the adjustments that work even with a module off go neutral (Much Better AI's hop and
-- strafe timing x1, the in-place avoid gate open), and the settings live in config_ce_profile.json - so the main
-- profile's config.json is never touched. A module switched on in the menu there stays on (for trying ours on top).
local PROFILE_FLAG = "combat_evolved_profile.txt"
local PROFILE_CONFIG = "config_ce_profile.json"
local PROFILE_OFF = { "breach", "wounded", "grenade", "flank", "reload", "checkIn", "commit", "fallback", "style", "officers",
    "doctrine", "punish", "zone", "gait", "melee", "evadeHop", "evadeBend", "evadeAim", "avoidSandy", "blind", "strike",
    "expose", "weave", "jiggle", "snap", "feint", "cross", "pair", "peekFlash", "temperaments", "duel" }
local PROFILE_NEUTRAL = { hopScale = 1.0, strafeScale = 1.0, avoidChance = 1.0, avoidActiveRest = 0.0 }
local ceProfile = false
-- (2026-12-05) The Combat Evolved patch (its own Vortex mod, "Local Fixes - Combat Evolved patch") ships the marker
-- above and combat_evolved_profile.json: which modules it switches on / off in that profile, a few numbers, and a
-- stage number. A stage newer than the one config_ce_profile.json was last given is applied once and saved; a switch
-- the player moves afterwards stays theirs until the patch brings a newer stage.
local PROFILE_POLICY = "combat_evolved_profile.json"
local policyStage = nil
local policyOn = ""
-- Defaults that changed since a config.json may have been saved (it holds every setting, touched or not): a saved
-- value still equal to the OLD default takes the new one; a value the player moved stays theirs.
local OLD_DEFAULTS = {
    grenadeWait = 4.0,   -- 2026-12-01 23:55: 4 -> 6 s (the street: throws came at 7 s)
    evadeRest = 4.0,     -- 2026-12-01 21:30: 4 -> 2.5 s
    fallbackLeft = 2,    -- 2026-12-02 22:20: 2 -> 1 (the holders were passive; now they keep peeking)
    gaitRingRun = 0.5,   -- 2026-12-02 21:05: 0.5 -> 0.9 (the player: "slow-walked around in the open")
    avoidActiveRest = 0.5, -- 2026-12-04: 0.5 -> 1.5 s, now for Kerenzikov avoids too (the player: "too much in-place avoiding")
    duelNear = 15,       -- 2026-12-06: 15 -> 25 m (the player: widen who is in a duel; 8-20 % of fight time was)
    duelAimAngle = 4.0,  -- 2026-12-06: 4 -> 6 deg
    pursuitChainFire = 1.2, -- 2026-12-06 16:40: 1.2 -> 1.5 s (gun chasers fired after 1 of 12 landings)
    pursuitBlinkGiveUp = 18, -- 2026-12-06 03:20: 18 -> 60 s (the player: chains of up to 20-40 blinks, real chasing)
    duelFireWait = 1.5,  -- 2026-12-13: 1.5 -> 0.6 s (the main profile's stage 2 of 2026-12-05 made the default)
    duelStand = 0.8,     -- 2026-12-13: 0.8 -> 0.3 s (same)
}
-- (2026-12-05 22:00) Switches the main profile turns on ONCE for a config.json saved before (it holds every switch, so a
-- new default alone would never reach it); a switch the player moves afterwards stays theirs.
-- stage 1 (22:00): duel mode in the main profile (Much Better AI's hops held for duellists)
-- stage 2 (22:40, the player: "make them faster"): a duellist dodges again after 0.6 s, not 1.5 s, when it has not fired -
-- the enemies here fire short bursts with pauses, so the wait ran out every time (after its shot 0, after the wait 9) and
-- they stood aiming; and 0.3 s after a move that did fire (Combat Evolved's aim-settle reason for 0.8 s is not here)
-- (2026-12-13: the defaults are these values now, so the stages change nothing on a fresh install; kept for old config files)
-- stage 3 (2026-12-06 18:40, the player: "all enemies on the streets processed"): Streets of Night City's squads take our
-- orders (its own loop may still send one of them a move over ours: it cannot be wrapped)
local MAIN_STAGE = 4
local MAIN_STAGES = {
    { on = { "duel" } },
    { set = { duelFireWait = 0.6, duelStand = 0.3 } },
    { set = { foreignSquads = false } },
    -- stage 4 (2026-12-07 00:30, the player: no teleport seen landing; some moves with the Sandevistan look, some without)
    { set = { teleportView = 20 }, on = { "lookFast" } },
}
local mainStageText = ""
local mainStageApplied = nil
local PUSH_EVERY = 2.0

-- reads a saved config over cfg; false when the file is not there
local function readConfig(path)
    local f = io.open(path, "r")
    if not f then return false end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
                local old = OLD_DEFAULTS[k]
                if old ~= nil and type(v) == "number" and math.abs(v - old) < 0.0001 then v = DEFAULTS[k] end
                cfg[k] = v
            end
        end
    end
    return true
end

local function saveConfig()
    local f = io.open(CONFIG, "w")
    if f then f:write(json.encode(cfg)); f:close() end
end

-- the patch's policy over cfg, when its stage is newer; returns the stage applied, or nil
local function applyPolicy()
    local f = io.open(PROFILE_POLICY, "r")
    if not f then return nil end
    local ok, p = pcall(json.decode, f:read("*a"))
    f:close()
    if not ok or type(p) ~= "table" or type(p.stage) ~= "number" then return nil end
    if (cfg.ceStage or 0) >= p.stage then return nil end
    local on = {}
    for _, k in ipairs(p.on or {}) do
        if type(DEFAULTS[k]) == "boolean" then cfg[k] = true; on[#on + 1] = k end
    end
    for _, k in ipairs(p.off or {}) do
        if type(DEFAULTS[k]) == "boolean" then cfg[k] = false end
    end
    for k, v in pairs(p.set or {}) do
        if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then cfg[k] = v end
    end
    cfg.ceStage = p.stage
    policyOn = table.concat(on, " ")
    return p.stage
end

local function loadConfig()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    local flag = io.open(PROFILE_FLAG, "r")
    ceProfile = flag ~= nil
    if flag then flag:close() end
    if not ceProfile then
        CONFIG = "config.json"
        readConfig(CONFIG)
        if (cfg.mainStage or 0) < MAIN_STAGE then
            local parts = {}
            for n = (cfg.mainStage or 0) + 1, MAIN_STAGE do
                local st = MAIN_STAGES[n]
                for _, k in ipairs(st.on or {}) do cfg[k] = true; parts[#parts + 1] = k .. " on" end
                for k, v in pairs(st.set or {}) do cfg[k] = v; parts[#parts + 1] = k .. " " .. tostring(v) end
            end
            table.sort(parts)
            mainStageText = table.concat(parts, ", ")
            cfg.mainStage = MAIN_STAGE
            mainStageApplied = MAIN_STAGE
            saveConfig()
        end
        return
    end
    CONFIG = PROFILE_CONFIG
    if readConfig(CONFIG) then
        policyStage = applyPolicy()
        if policyStage then saveConfig() end
        return
    end
    -- first start in the test profile: the player's numbers, every module off, the always-on parts neutral, then
    -- the patch's policy on top
    readConfig("config.json")
    for _, k in ipairs(PROFILE_OFF) do cfg[k] = false end
    for k, v in pairs(PROFILE_NEUTRAL) do cfg[k] = v end
    cfg.ceStage = 0
    policyStage = applyPolicy()
    saveConfig()
end

local function system()
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFBreach") end)
    if ok then return sys end
    return nil
end

-- cfg -> the scripts. Returns how many of the eighteen modules (2026-12-06: + Cyber Enemies' chrome) took their settings, or nil when the scripts are not there.
local function push()
    local sys = system()
    if sys == nil then return nil end
    local taken = 0
    local function hand(f) if pcall(f) then taken = taken + 1 end end
    hand(function() sys:ConfigureBreach(cfg.breach, cfg.breachSquad, cfg.breachHold, cfg.breachUnseen, cfg.breachCooldown, cfg.breachers, cfg.breachersBig,
        cfg.breachUnseenShare) end)
    hand(function() sys:ConfigureResolve(cfg.commit, cfg.commitHealth, cfg.commitCooldown, cfg.fallback, cfg.fallbackLeft, cfg.fallbackFrom) end)
    hand(function() sys:ConfigurePlaystyle(cfg.style, cfg.styleSniper, cfg.styleClose, cfg.styleHacker, cfg.styleCloak, cfg.styleSlow) end)
    hand(function() sys:ConfigureOfficers(cfg.officers, cfg.officerPace, cfg.officerExtra, cfg.officerShock, cfg.officerLeaderless,
        cfg.officerLeaderlessPace, cfg.officersBack, cfg.officerElites) end)
    hand(function() sys:ConfigureDoctrine(cfg.doctrine) end)
    hand(function() sys:ConfigurePunish(cfg.punish, cfg.punishReload, cfg.punishHeal, cfg.punishHack, cfg.punishPushers, cfg.punishRange,
        cfg.punishSeconds, cfg.punishCooldown) end)
    hand(function() sys:ConfigureKillZone(cfg.zone, cfg.zoneDeaths, cfg.zoneRadius, cfg.zoneWindow, cfg.zoneLock) end)
    hand(function()
        sys:ConfigureGait(cfg.gait, cfg.gaitNear, cfg.gaitWalk, cfg.gaitSprint)
        sys:ConfigureMoves(cfg.gaitBlindSprint, cfg.gaitRingRun)
    end)
    hand(function() sys:ConfigureMelee(cfg.melee, cfg.meleeFrom) end)
    hand(function()
        sys:ConfigureEvade(cfg.evadeHop, cfg.evadeRest, cfg.evadeBend)
        sys:ConfigureDodge(cfg.evadeAim, cfg.evadeGap, cfg.evadeReact, cfg.hopScale, cfg.strafeScale)
        sys:ConfigureAvoid(cfg.avoidSandy, cfg.avoidActiveRest, cfg.avoidChance)
        sys:ConfigureBlind(cfg.blind, cfg.blindRest, cfg.blindGap, cfg.blindMax, cfg.blindAngle, cfg.blindSandySpeed, cfg.blindKeren, cfg.blindDash)
        sys:ConfigureStrike(cfg.strike, cfg.strikeRest, cfg.strikeGap, cfg.strikeHold, cfg.strikeSpeed, cfg.strikeKeren, cfg.strikeHoldOther)
        sys:ConfigureExpose(cfg.expose, cfg.exposeQuiet, cfg.exposeGrace, cfg.exposeRest, cfg.exposeMax, cfg.exposeAim)
        sys:ConfigureOrders(cfg.orderShare, cfg.foreignSquads, cfg.onlyFightingV, cfg.lookNear)
        sys:ConfigureWeave(cfg.weave, cfg.weaveChance, cfg.weaveTime, cfg.weaveMax, cfg.weaveRest)
        sys:ConfigureJiggle(cfg.jiggle, cfg.jiggleMax, cfg.jiggleIdle, cfg.jiggleMinStep, cfg.jiggleMaxStep, cfg.jigglePauseMin, cfg.jigglePauseMax)
        sys:ConfigureSnap(cfg.snap, cfg.snapSpeed, cfg.snapTime)
        -- (2026-12-05 18:45) never more than a few parameters per call: one call of 21 killed the game at the main menu
        sys:ConfigureDuel(cfg.duel, cfg.duelNear, cfg.duelAimAngle, cfg.duelGameShare, cfg.duelSandySpeed, cfg.duelHelp, cfg.duelLunge)
        sys:ConfigureDuelRank(cfg.duelReactRookie, cfg.duelReactRegular, cfg.duelReactElite, cfg.duelChainRookie, cfg.duelChainRegular, cfg.duelChainElite)
        sys:ConfigureDuelPace(cfg.duelGapRookie, cfg.duelGapRegular, cfg.duelGapElite, cfg.duelBurstRookie, cfg.duelBurstRegular, cfg.duelBurstElite)
        sys:ConfigureDuelBehind(cfg.duelBehindMelee, cfg.duelBehindOther, cfg.duelFireWait, cfg.duelStand, cfg.duelMbaiHold)
        sys:ConfigureDuelMove(cfg.duelStrafe, cfg.duelIdle, cfg.duelStrafeScale, cfg.duelShotReact, cfg.duelShotRookie, cfg.duelShotRegular, cfg.duelShotElite, cfg.duelHitRegular, cfg.duelHitElite, cfg.duelShotAngle, cfg.duelLog)
        sys:ConfigureDuelReach(cfg.duelEngaged, cfg.duelEngagedRange, cfg.duelEngagedWindow, cfg.duelAimWidth, cfg.duelLostTime, cfg.duelFar)
        sys:ConfigureDuelCommit(cfg.duelCommit, cfg.duelCommitChance, cfg.duelCommitRest, cfg.duelPin, cfg.duelPinCount, cfg.duelPinSpeed, cfg.duelPinTime, cfg.duelPinRest)
        sys:ConfigureQuiet(cfg.ignoredLog, cfg.deadeyeGuard, cfg.toughLog, cfg.toughHits)
        sys:ConfigurePursuit(cfg.pursuitLog, cfg.pursuitKeep, cfg.pursuitKeepTime, cfg.pursuitKeepFar, cfg.pursuitFire, cfg.pursuitSnapChance, cfg.pursuitStartSpeed, cfg.pursuitMinLog)
        sys:ConfigurePursuitMove(cfg.pursuitTail, cfg.pursuitTailMax, cfg.pursuitTailLead, cfg.pursuitTailLeg, cfg.pursuitTailWindow, cfg.pursuitTailChance,
            cfg.pursuitCut, cfg.pursuitCutMax, cfg.pursuitCutLead, cfg.pursuitCutRange)
        sys:ConfigurePursuitUp(cfg.pursuitUp, cfg.pursuitUpMax, cfg.pursuitUpFar, cfg.pursuitUpLen, cfg.pursuitUpView,
            cfg.pursuitArrive, cfg.pursuitArriveMin, cfg.pursuitArriveFast, cfg.pursuitArriveStreet, cfg.pursuitArriveCautious)
        sys:ConfigurePursuitBlink(cfg.pursuitBlink, cfg.pursuitBlinkKeren, cfg.pursuitBlinkMax, cfg.pursuitBlinkRest, cfg.pursuitBlinkFlee, cfg.pursuitBlinkSide,
            cfg.pursuitBlinkSpread, cfg.pursuitBlinkFar, cfg.pursuitBlinkAim, cfg.pursuitBlinkGiveUp)
        sys:ConfigurePursuitChain(cfg.pursuitChainLow, cfg.pursuitChainMid, cfg.pursuitChainHigh, cfg.pursuitChainGap, cfg.pursuitChainHold, cfg.pursuitChainFire, cfg.pursuitBlinkLead, cfg.teleportView)
        sys:ConfigureLook(cfg.lookVanishFx, cfg.lookAppearFx, cfg.lookTrailFx, cfg.lookVanishTime, cfg.lookAppearTime, cfg.lookDashIn, cfg.lookDashSide,
            cfg.lookDashSpeed, cfg.lookPath, cfg.lookFlashStep, cfg.lookTrailAll, cfg.lookTrailGap)
        sys:ConfigureLookBody(cfg.lookBodyFx, cfg.lookWorldFx, cfg.lookGhosts, cfg.lookEsde, cfg.lookBodyTrail, cfg.lookFast, cfg.lookFastSpeed)
        sys:ConfigurePeeks(cfg.feint, cfg.feintChance, cfg.feintShow, cfg.cross, cfg.crossChance, cfg.pair, cfg.pairChance, cfg.pairAngle,
            cfg.peekFlash, cfg.peekFlashChance, cfg.peekFlashRest, cfg.peekFlashLead)
    end)
    hand(function() sys:ConfigureChrome(cfg.chrome, cfg.chromeFlash, cfg.chromeRadar, cfg.chromeAwacs, cfg.chromeThreat, cfg.chromeMerge,
        cfg.chromeReach, cfg.chromeShare, cfg.chromeCamoUnseen, cfg.chromeFlashSnap, cfg.chromeRadarChase, cfg.chromeLog) end)
    hand(function() sys:ConfigureRush(cfg.rush, cfg.rushFrom, cfg.rushReach, cfg.rushRelease, cfg.rushShare, cfg.rushJuice, cfg.rushRest, cfg.rushZig) end)
    hand(function() sys:ConfigureTemperaments(cfg.temperaments) end)
    hand(function() sys:ConfigureWounded(cfg.wounded) end)
    hand(function() sys:ConfigureGrenade(cfg.grenade, cfg.grenadeWait, cfg.grenadeRest) end)
    hand(function() sys:ConfigureFlank(cfg.flank, cfg.flankRadius, cfg.flankAngle, cfg.flankSeconds, cfg.flankMaxPath) end)
    hand(function() sys:ConfigureReload(cfg.reload, cfg.reloadBelow, cfg.reloadRest) end)
    hand(function() sys:ConfigureCheckIn(cfg.checkIn, cfg.checkSeconds, cfg.checkWarn, cfg.checkWarnAt, cfg.checkRest) end)
    return taken
end

-- the log: every new event of the scripts, once
local seen = -1
local function logEvents()
    local sys = system()
    if sys == nil then return end
    local ok, n = pcall(function() return sys:Events() end)
    if not ok or type(n) ~= "number" then return end
    if seen >= 0 and n > seen and cfg.log then
        local okl, last = pcall(function() return sys:LastEvent() end)
        local okg, gait = pcall(function() return sys:GaitLine() end)
        local f = io.open("tactics_log.txt", "a")
        if f then
            -- every event since the last look (the scripts keep the last 32), not only the newest: two in one moment
            -- used to leave one line (2026-12-01: "grenade: not thrown" was lost behind the breach it preceded)
            for i = math.max(seen + 1, n - 31), n do
                local okt, text = pcall(function() return sys:EventText(i) end)
                if not okt or type(text) ~= "string" or text == "" then text = (i == n and okl) and tostring(last) or nil end
                if text then
                    f:write(os.date("%Y-%m-%d %H:%M:%S"), "  ", tostring(i), "  ", text, i == n and (" | " .. (okg and tostring(gait) or "")) or "", "\n")
                end
            end
            f:close()
        end
    end
    seen = n
end

-- the status line: every STATUS_EVERY seconds while V is in a fight, when it has changed
local STATUS_EVERY = 20.0
local statusTimer, lastStatus = 0, nil
local function logStatus(step)
    statusTimer = statusTimer + step
    if statusTimer < STATUS_EVERY or not (cfg.log and cfg.logStatus) then return end
    local sys = system()
    if sys == nil then return end
    local ok, line = pcall(function() return sys:Status() end)
    if not ok or type(line) ~= "string" or line == "" or line == lastStatus then return end
    statusTimer, lastStatus = 0, line
    local f = io.open("tactics_log.txt", "a")
    if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  status  ", line, "\n"); f:close() end
end

local pushTimer, state = PUSH_EVERY, nil
local function tick(dt)
    pushTimer = pushTimer + (dt or 0)
    if pushTimer < PUSH_EVERY then return end
    pushTimer = 0
    local taken = push()
    local now = taken == nil and "scripts not loaded" or (taken .. "/18 modules took their settings")
    if now ~= state then
        state = now
        print(T .. now)
    end
    logEvents()
    logStatus(PUSH_EVERY)
end

-- (2026-12-13, settings declutter) The menu: a short main page - each module's switch and the few numbers people reach for -
-- and, behind "Show advanced settings", one Advanced subcategory per module plus Debug at the bottom (added and taken away
-- live with Native Settings' addSubcategory / removeSubcategory). Keys, values and the calls to the scripts are as before.
-- Each subcategory is its own function taking the helper table W (CET's Lua: at most 60 outside variables per function).
local LOOK = {
    fx = { "Sandevistan flash", "Glitch", "Glitch + Sandevistan flash", "Cloak shimmer", "Everything" },
    trail = { "Off", "Sandevistan", "Oda's trail", "Glitch afterimages", "Oda's trail + afterimages", "Everything" },
    body = { "Off", "Blackwall glitch", "Cyberware malfunction", "Electric arcs", "Optics glitch", "Overheat", "EMP" },
    world = { "Blackwall impact", "Blackwall zap", "Electric sparks", "Johnny's glitch" },
}

local function main_general(W, p)
    W.float(p, "memoryFade", "Fade in fights: V counts as lost after (s)", "How long after V breaks their sight the enemies stop knowing where she is - and start to hunt her: chase, leave cover, push out of cover, sprint to catch up all wait on it. The game: 15 s; Enhanced Detection Memory: 30 s plus a 30 s hold. 5 = about how long a person keeps a fix on someone who ducked away. 0 = as the mods set it. Their memory THAT she is there stays as Enhanced Detection Memory sets it. Takes hold on enemies that start a fight after the change.", 0, 30, 0.5)
    W.float(p, "orderShare", "At most this share of a squad on tactics at once", "Flank, behind V, hit and run, out of her line, dash and fire, grenades: the rest fight by their own AI (at least 2 may always be out). 1 = no limit.", 0.2, 1.0, 0.05, "%.2f")
    W.ns.addSwitch(p, "Show advanced settings", "Shows Advanced (every number of every module, the experimental micro-strafing) and Debug (logs, the effects test) at the bottom of this tab. Off hides them again; the values stay as they are and the enemies fight the same either way.", cfg.showAdvanced, false, W.toggleAdvanced)
end

local function main_squad(W, p)
    W.switch(p, "breach", "Breach", "When V holds one spot unseen, or is blinded, a few enemies are released at the same moment: Sandevistan users first, then the nearest; never netrunners, marksmen or bosses. Off: no breaches (officers, faction doctrine and kill-zone memory then have nothing to act on; punish pushes still work).")
    W.switch(p, "wounded", "Leave the maimed and rescuers out", "An enemy with a limb shot off that is still alive (crawling, propped up, one-armed - Relentless Live Dismemberment keeps them going for a long time) is no longer counted as a fighter and is never sent on a breach or a punish push; losing the limb counts as going down for the kill-zone memory and for \"officer down\". A comrade who is dragging one away still counts but is not sent either. Off: they are treated like everyone else.")
    W.switch(p, "grenade", "Breach grenade", "When a breach is ready, one enemy is first ordered to throw a grenade at V and the others go the moment it is in the air. The thrower is picked for what it will throw: a flash first, then smoke, then anything else it carries; it must stand 11-28 m away. If nothing is thrown in time they go in anyway. Off: breaches start at once, as before.")
    W.switch(p, "flank", "Flank breaches", "Every second enemy of a breach is first sent to a spot off to V's side and goes in from there a few seconds after the first group - by whatever ground route the game finds, if it is not much longer than the straight way. Never officers, and never the first one released. Off: all breachers find their own (the same, shortest) way.")
    W.switch(p, "punish", "Punish pushes", "The moment V starts one of the things below, the nearest bold enemies (reckless, aggressive or balanced; no officers that go in last) rush her as soon as she is out of their sight.")
    W.switch(p, "commit", "Commit when V is badly hurt", "At or under the health below, a breach starts at once - whatever the rest, the hold time, the squad's size or its faction's way say - with one more enemy than usual.")
    W.switch(p, "fallback", "Fall back when nearly wiped", "When a squad that was big is down to its last few, they stop coming: no breach, no rush, no catch-up, no push out of cover. V has to go and get them. Reckless enemies carry on as they are.")
    W.switch(p, "zone", "Kill-zone memory", "When enough of them go down close together in a short time, that spot is closed for a while: no breach on a held corner (one still starts when V is blinded), and every enemy whose straight way to V runs through it holds instead of pushing. Enemies with another way in are still sent.")
    W.switch(p, "officers", "Officers matter", "While an officer is alive the squad breaches sooner and with more people; when the officer goes down nobody calls a breach for a moment and the squad stays slower for a while. Officers: the game's Officer rank (the same one Much Better AI and Enemies of NC use), bosses, and Cyberbane's Rivals and apex squads.")
    W.switch(p, "doctrine", "Faction doctrine", "By the faction most of the squad belongs to. Maelstrom, Animals, Wraiths: sooner, more often, one more. Tyger Claws: a little sooner. Arasaka, Militech, Kang Tao, Barghest, NCPD, Trauma Team: later on their own, at once when V is blinded, one more, only from three up. 6th Street: a little later. Voodoo Boys, NetWatch: much later on their own and with longer rests. Scavengers: only from three up. Off: every squad uses the breach settings as they are.")
    W.switch(p, "temperaments", "Temperaments by faction", "An enemy the game left at its default temperament (balanced, or none) takes its faction's: Maelstrom, Animals, Wraiths, Tyger Claws and MaxTac aggressive; 6th Street, Militech, Arasaka, Biotechnica, NCPD, Trauma Team and the Mox defensive; Voodoo Boys, NetWatch and Kang Tao cautious; everyone else stays balanced. Enemies the game deliberately gave a temperament, and bosses, keep theirs. It decides who pushes, who keeps to cover and how they move (the game's AI, Enemies of NC, Much Better AI and the gait mix all read it). Off: nobody new is changed; an enemy already changed keeps it until it is gone.")
    W.switch(p, "style", "Reading V's playstyle", "Once a second the squad takes a posture from what V is doing. It changes only the breach numbers and the gait mix. Off: always standard.")
    W.switch(p, "gait", "Gait mix", "Enemies moving on V pick walk, run or sprint per move, by temperament (balanced: 40 % walk, 40 % run, 20 % sprint near V). Off: the walk-only moves of Much Better AI and Enemies of NC stay walks.")
    W.switch(p, "reload", "Reload discipline", "While nobody of the squad is reloading, the one enemy that cannot see V and has the emptiest magazine tops it up - one at a time - so the squad's magazines drift apart and V finds them full when she shows herself. Needs NGO - Enemy Tactics MBAI bridge (it wires the marker into the game's ammo check). Off: enemies reload only under half, as the game has it.")
    W.switch(p, "checkIn", "Missing check-ins", "A guard taken down quietly is missed: after the time below (twice as long when the body is hidden in a container) the rest of his group goes on alert and looks where he was, body found or not. Only out of combat; only guards whose group is still calm. With Much Better AI the alert is handed to its camp search. Off: only a found body alerts anyone.")
    W.switch(p, "checkWarn", "Warn on screen", "A line on screen before the group comes looking, and one when it does.")
end

local function main_melee(W, p)
    W.switch(p, "melee", "Melee enemies sprint to close", "An enemy with a blade, a bat or its fists that is farther from V than the distance below and moving towards her sprints - also while it waits for its turn to attack, which is when the game has it walk and Much Better AI has it jog. Inside that distance nothing is changed, so attacks start as before; the crippled and the maimed cannot sprint. NGO - Enemy Tactics MBAI bridge also lets five of them close at the same time instead of three. Off: melee enemies approach as the game and the mods set it.")
    W.switch(p, "rush", "Brawler rush", "An enemy with no gun in its hands (a blade, a bat, its fists) sprints straight at V from the distance below, zig-zags while her crosshair is on it, and lets go when it is close enough for its own attack. Animals get a short burst of their own time on top. At most the share below of a squad's brawlers rush at once. A duel hands its brawler over to the rush. Off: brawlers close as the game and the mods set it (the gait mix's melee sprint still applies).")
end

local function main_evade(W, p)
    W.switch(p, "evadeHop", "Sidestep under the crosshair", "An enemy that is running at V in the open, 6 to 45 m away, dives to the side when she has her crosshair on it (about 2 m; Kerenzikov users do it quicker). The same enemy again only after the rest below. Off: runners are left to the game and Much Better AI.")
    W.switch(p, "evadeAim", "Standing enemies dodge too", "An enemy standing or strafing 4 to 45 m away dives to the side once V's crosshair has rested on it for the reaction time below - so V misses because it moved. Never an enemy in cover (it ducks) or one on an order (flank, grenade). The game's own in-place Kerenzikov dodge is separate (Strafe Tuning). Off: only runners sidestep.")
    W.switch(p, "avoidSandy", "Sandevistan users avoid bullets", "While an enemy's Sandevistan is running (not before it switches it on), it can make a shot miss without moving - the crosshair is on it, the bullet goes past - at most once per the rest below. Enemies with a Kerenzikov do this by the game's own rule (its rest is in Strafe Tuning). Off: only Kerenzikov users avoid.")
end

local function main_technique(W, p)
    W.switch(p, "blind", "Behind V", "An enemy with its Sandevistan running, a Kerenzikov or a dash runs for a spot about 6 m behind V while her camera is not on it (well off the screen, or behind a wall), 6-30 m away. Sandevistan users do it in their own sped-up time with the Sandevistan trail; Kerenzikov users with a short reflex burst (one at a time); dash users at a sprint from 12 m or closer. On arrival they open fire. Only routes on V's floor that the game itself can walk. Off: nobody does this.")
    W.switch(p, "strike", "Hit and run from cover", "An enemy with its Sandevistan running (or a Kerenzikov) that knows where V is but has a wall between them, 8-25 m away, dashes a few metres to the side to where it has a line on her, fires for a moment - sped up, so fast bullets - and dashes back behind its cover before she can react. Sandevistan: the whole thing in about 1.5 s. One at a time in the squad.")
    W.switch(p, "expose", "No open ground under fire", "While V is shooting, an enemy she could shoot right now - on her screen, nothing in the way - that is not in cover and has no purpose out there (breach, rush, flank, run behind her, hit and run, grenade; reckless enemies and melee enemies closing in are left alone) gets out of her line: it sprints to the nearest spot a few metres away where a wall breaks her line. When she has not fired for a while, open ground is fine again.")
    W.switch(p, "weave", "Dash and fire in the open", "An enemy caught in V's line under her fire with no sheltered spot near: fire, dash 1.5-3 m across her line, fire, dash - mostly zig-zag, sometimes two dashes in a row, pauses of different length (one bullet or a burst) - for a few seconds, gaining ground towards a farther shelter if there is one and finishing there. Implant users get a short speed burst on each dash. Needs \"No open ground under fire\" on.")
end

local function main_duel(W, p)
    W.switch(p, "duel", "Duel mode", "An enemy V's crosshair lands on, that she fires at, or that is near her with a clear line, fights her one on one: Oda's footwork. When her aim rests on it for its reaction time it dodges - the game's own dive or Kerenzikov slide part of the time, a quick hop of ours otherwise - fires a short burst, and dodges again while she keeps aiming, several times in a row, then a short gap. Hops cross her aim (zig-zag), drift toward its weapon's range, go toward her when it is bold or she is busy (reload, heal, hack), back when it is hurt or shaken. Speed: Sandevistan running = Oda speed, Kerenzikov x1.6, everyone else a short burst by rank. Melee enemies zig-zag in and lunge when she is busy or looks away. Some go for her back when she looks away; teammates come to help. Ends when it lost her 3 s or settles in cover. With Much Better AI, its own hops are held for duellists (Advanced - Much Better AI timing).")
    W.switch(p, "duelCommit", "Commit-rush on her busy moments", "When V reloads, heals, starts a quickhack or runs her Sandevistan, a duellist with a shotgun / SMG sprints to about 4.5 m of her, a rifle / pistol to about 8 m (at most 10 m in one go, a little across her line), with a burst of its own time - Sandevistan owners at Sandevistan speed - and fires from the end of it. Bold ones and elites always, the others by the chance below; not when badly hurt or shaken; not snipers. One that is that close already stays and fires instead of dodging.")
    W.switch(p, "duelPin", "Two on one: teammates fire when her aim settles", "When V's aim has rested on a duellist for its reaction time, up to the number below of its teammates that have a line on her and are off her aim turn and fire sooner: a short burst of their own time and V as their target. She is punished for tracking one enemy. Not those on another order of ours, mid-dodge, or with a melee weapon.")
    W.switch(p, "duelHelp", "Teammates help", "A teammate near a duellist that is not fighting her itself runs to a spot with a line on her from another side (crossfire). Helpers count toward the share of a squad on tactics; the duellists do not.")
end

local function main_pursuit(W, p)
    W.switch(p, "pursuitKeep", "Keep the duel while she relocates", "A duellist that saw V or fired at her in the last 2 s does not let go when she dashes or sprints past the duel's far limit: it stays in its duel (its dodges, commit rush, fire-before-dodge) for the time and distance below. Before, her Sandevistan dash ended several duels at once.")
    W.switch(p, "pursuitFire", "Fire at the mover", "While V runs between covers, a duellist with a gun and a line on her keeps it on her: no commit rush, run behind her or strafe leg (our move orders stop its fire). It still dodges when she aims at it. The first one with a line on her in each move fires sooner: elites always, regulars by the chance below, rookies never.")
    W.switch(p, "pursuitTail", "Tail her when she gets away", "A duellist with a Sandevistan or a Kerenzikov (other elites by the chance below) that V gets away from runs short legs at where she will be a moment later, with a burst of its own speed, and stops after each for a window to fire (an enemy on our move order does not shoot). Sandevistan owners 4 legs per move of hers, others 2. Only while someone saw her in the last 1.5 s; not onto roofs.")
    W.switch(p, "pursuitCut", "Cut her off", "While V runs between covers, an enemy that does not see her and is on no other order sprints to a spot in its weapon's range of where she will be (by her speed), on its own side - she runs into its line. It stops when it gets a line on her, fires sooner and duels. Sandevistan owners first, then Kerenzikov, elites, regulars; no rookies, no snipers or melee.")
    W.switch(p, "pursuitUp", "Move up while she runs", "While V runs between covers and someone saw her a moment ago, enemies far behind her with no line on her make one sprint of 6-10 m toward where she will land - to a spot behind a wall from her if there is one near the line, else in the open. They stop the moment she stops, or when her crosshair comes onto them with a line. Guns only, no snipers or melee.")
    W.switch(p, "pursuitArrive", "Push her landing spot sooner", "After V runs a long way to a new spot, the squad's push on it (the breach) waits only a share of its usual hold time there. A push still needs most of them not to see her for a moment, the squad big enough and the breach's rest over.")
    W.switch(p, "pursuitBlink", "Blink after her when she flees", "When V keeps running (2.5 s+) and changes level, pulls away from them or will not stop, a Sandevistan owner left behind vanishes with the Sandevistan effect and appears beside her, or beside where her crosshair points - as if it saw where she was going. It arrives facing her, fires sooner and duels. How it vanishes, comes in and appears: the section \"How teleports and fast enemies look\". Not in cover or a vehicle, not a sniper; only where they can stand (most roofs have no walkable surface for them).")
    W.int(p, "teleportView", "Teleports land where V can see them (deg)", "Every teleport - these blinks and Cyber Enemies' flash step - lands at most this far left or right of where V looks (and within 30 deg up or down), with a line from her eyes, never behind her, so she has a moment to react; a blink's dash-in starts up to 15 deg wider. A flash step that lands out of view is moved into it 4-8 m from her (or undone). 0 = anywhere. 35 is the edge of the screen; 20 lands well inside it.", 0, 60, 5)
end

local function main_look(W, p)
    W.pick(p, "lookVanishFx", "Vanishing effect", "What V sees where a blinking enemy leaves: a glitch burst on the spot, the cloak shimmer (the game's camo shader fading it out, with its sound), the Sandevistan's flash on the enemy - or all of them.", LOOK.fx)
    W.pick(p, "lookAppearFx", "Appearing effect", "What V sees where it lands. With the cloak shimmer chosen it stays shimmering through the dash in and fades in on its spot; without it, it is plainly visible from the moment it comes in.", LOOK.fx)
    W.pick(p, "lookTrailFx", "Trail", "Behind a blinking enemy on its dash in, and - with the switch below - behind every enemy whose own time runs fast. Sandevistan: the game's own effect on the enemy (faint on ordinary enemies). Oda's trail: Oda's Sandevistan trail fitted to the enemy. Afterimages: glitches left where it was, every few tenths of a second.", LOOK.trail)
    W.pick(p, "lookBodyFx", "Glitch on the enemy's body", "The 'glitch' of the vanishing and appearing effects, played on the enemy itself: the game's own hack visuals, which every human enemy carries (a quickhack on it shows them).", LOOK.body)
    W.switch(p, "lookGhosts", "Sandevistan Addons' ghost copies", "If Sandevistan Addons is installed: its frozen ghost copies of the enemy (its colours and its own settings) behind every enemy in fast time and every blink - ours included, which it does not see by itself. Its own switch must be on: Sandevistan Addons -> Enemy Sandevistan trails. Needs Sandevistan Addons.")
end

local function main_chrome(W, p)
    W.switch(p, "chrome", "Cyber Enemies' abilities on more enemies", "Cyber Enemies gives its abilities per enemy type (about 260 types and 40 named enemies); everyone else had none. With this on, enemies within the reach below get the ones that fit their rank and role, once each, as a bonus of their own (no record is changed; off takes them back off). Its own loop then uses them as it does for its own enemies. Needs Cyber Enemies; its own settings (Mod Settings) still decide whether an ability works at all.")
end

local function adv_advbreach(W, p)
    W.int(p, "breachSquad", "Squad size needed", "No breach by fewer enemies than this.", 2, 8)
    W.float(p, "breachHold", "V holds a spot for (s)", "How long V must stay within 6 m of one spot before they come in on their own.", 2, 20, 0.5)
    W.float(p, "breachUnseen", "... unseen for (s)", "And for how long no more than the share below of the squad has had her in sight.", 0.5, 10, 0.5)
    W.float(p, "breachUnseenShare", "Share of the squad that may see her", "V counts as unseen while no more than this share of the squad has her in sight. 0.5 = half of them. Higher = breaches start more easily.", 0.1, 1.0, 0.05, "%.2f")
    W.int(p, "breachCooldown", "Rest between breaches (s)", "Seconds before the next breach. Officers and faction doctrine scale this.", 5, 90, 5)
    W.int(p, "breachers", "Enemies sent", "How many go in together.", 2, 5)
    W.int(p, "breachersBig", "... from a squad of six or more", "How many go in together when six or more are fighting.", 2, 6)
end

local function adv_advgrenade(W, p)
    W.float(p, "grenadeWait", "Wait for the throw (s)", "How long the breach waits for the grenade before going in without it. A throw that comes later still goes out (it lands among the attackers).", 2, 10, 0.5)
    W.int(p, "grenadeRest", "Rest between grenade breaches (s)", "Seconds before another breach may be led by a grenade. Breaches in between start at once.", 0, 120, 5)
end

local function adv_advflank(W, p)
    W.int(p, "flankRadius", "Distance of the side spot from V (m)", "How far from V the spot lies that they run to before going in.", 5, 15)
    W.int(p, "flankAngle", "How far round (degrees)", "Angle between the first breacher's line to V and the side spot, left and right in turn. 90 = square from the side, 180 = from behind.", 45, 170, 5)
    W.int(p, "flankSeconds", "Go in at the latest after (s)", "An enemy that has not reached its side spot by then goes in from where it is.", 3, 15)
    W.int(p, "flankMaxPath", "Longest way round (m)", "A side spot that takes a longer route than this is not used.", 20, 120, 5)
end

local function adv_advpunish(W, p)
    W.switch(p, "punishReload", "Punish pushes: when V reloads", "", nil)
    W.switch(p, "punishHeal", "Punish pushes: when V heals", "Healing items and healing cyberware.")
    W.switch(p, "punishHack", "Punish pushes: when V uploads a quickhack", "")
    W.int(p, "punishPushers", "Enemies that rush", "How many are sent.", 1, 4)
    W.int(p, "punishRange", "Within (m)", "Only enemies this close are sent.", 10, 40, 5)
    W.float(p, "punishSeconds", "They keep coming for (s)", "How long the rush lasts.", 2, 9, 0.5)
    W.int(p, "punishCooldown", "Rest between rushes (s)", "So that it is a risk and not a rule.", 2, 30)
end

local function adv_advresolve(W, p)
    W.int(p, "commitHealth", "V's health at or under (%)", "", 5, 60, 5)
    W.int(p, "commitCooldown", "Rest between commits (s)", "", 5, 60, 5)
    W.int(p, "fallbackLeft", "Fall back: enemies left", "They hold when this many or fewer are left ...", 1, 4)
    W.int(p, "fallbackFrom", "Fall back: of a squad of at least", "... and the squad had at least this many in this fight.", 3, 10)
end

local function adv_advzone(W, p)
    W.int(p, "zoneDeaths", "Enemies down", "How many must go down.", 2, 4)
    W.float(p, "zoneRadius", "Within (m) of each other", "How close together.", 2, 10, 0.5)
    W.int(p, "zoneWindow", "Inside (s)", "In how short a time.", 5, 60, 5)
    W.int(p, "zoneLock", "Approach closed for (s)", "How long they stay away from it.", 5, 90, 5)
end

local function adv_advofficers(W, p)
    W.float(p, "officerPace", "Pace with an officer", "Multiplies the hold time and the rest between breaches while an officer is alive. 0.7 = 30 % quicker.", 0.4, 1.0, 0.05, "%.2f")
    W.int(p, "officerExtra", "Extra enemies sent with an officer", "Added to the breach while an officer is alive.", 0, 2)
    W.int(p, "officerShock", "No breach after the officer falls (s)", "The squad's moment of confusion.", 0, 20)
    W.int(p, "officerLeaderless", "Leaderless for (s)", "How long the squad stays slower afterwards (and sends one fewer).", 0, 90, 5)
    W.float(p, "officerLeaderlessPace", "Pace while leaderless", "Multiplies the rest between breaches during that time. 1.6 = 60 % slower.", 1.0, 3.0, 0.1)
    W.switch(p, "officersBack", "Officers go in last", "An officer is only sent into a breach when nobody else is left to send (Enemies of NC's officers carry a Sandevistan, and Sandevistan users are otherwise sent first), and never on a punish push.")
    W.switch(p, "officerElites", "Elites count as officers", "Also treat the Elite rank as leading the squad.")
end

local function adv_advstyle(W, p)
    W.switch(p, "styleCloak", "Cloaked: nobody is sent", "While V's optical camo is on (modded camos and perk cloaks too) no breach, commit or rush starts.")
    W.switch(p, "styleSlow", "Time slowed: nobody is sent", "While V's Sandevistan runs.")
    W.switch(p, "styleHacker", "Netrunner: get to the hacker", "Two quickhack uploads within 20 s: 60 % of the hold time, 30 % less rest, half as many again sprint.")
    W.switch(p, "styleSniper", "Marksman: close the distance", "V holds a sniper or precision rifle: 60 % of the hold time, enemies up to 20 m further out are sent, fewer walk, more sprint.")
    W.switch(p, "styleClose", "Close-quarters: do not run onto it", "V holds a shotgun or a melee weapon: 40 % more hold time, one fewer sent, more walk, fewer sprint.")
end

local function adv_advgait(W, p)
    W.int(p, "gaitNear", "\"Near V\" reaches (m)", "Inside this the shares apply as they are; further away half as many walk.", 4, 20)
    W.float(p, "gaitWalk", "Walk share x", "Multiplies the share of moves that stay a walk. 0 = nobody walks, 2 = twice as many.", 0, 2, 0.1)
    W.float(p, "gaitSprint", "Sprint share x", "Multiplies the share that sprints. 0 = nobody sprints, 2 = twice as many.", 0, 2, 0.1)
    W.float(p, "gaitBlindSprint", "Sprint when they have no line of fire", "Share of Much Better AI's moves to find a firing line again or to reach where V was last seen that are a sprint instead of a run. They cannot shoot her during those anyway. 0 = Much Better AI's runs. Needs Much Better AI.", 0, 1, 0.05, "%.2f")
    W.float(p, "gaitRingRun", "Moves that keep a line on V: run share", "Share of the squad's moves around V (keeping their line of sight) that run instead of walk. Running enemies can still shoot; they never sprint on these. 0 = the game's walk.", 0, 1, 0.05, "%.2f")
end

local function adv_advreload(W, p)
    W.float(p, "reloadBelow", "Top up below this share of the magazine", "0.8 = an enemy with 80 % or less left may be told to top up.", 0.55, 0.95, 0.05, "%.2f")
    W.float(p, "reloadRest", "Seconds between two top-ups", "How long after one enemy was told to top up the next may be.", 1, 10, 0.5)
end

local function adv_advcheckin(W, p)
    W.int(p, "checkSeconds", "A guard is missed after (s)", "Seconds a guard may be down before his group comes looking.", 60, 600, 10)
    W.int(p, "checkWarnAt", "Warning this many seconds before", "How early the first line comes.", 10, 90, 5)
    W.int(p, "checkRest", "Rest after an alarm (s)", "Seconds before another missed check-in can raise the alarm.", 30, 600, 10)
end

local function adv_advmelee(W, p)
    W.float(p, "meleeFrom", "Melee sprint: while farther than (m)", "Melee enemies sprint only while they are farther from V than this.", 3, 15, 0.5)
    W.float(p, "rushFrom", "Brawler rush: from at least (m)", "Closer than this it does not start: its attack is near already.", 2, 10, 0.5)
    W.int(p, "rushReach", "Brawler rush: up to (m)", "", 8, 60, 1)
    W.float(p, "rushRelease", "Brawler rush: lets go at (m)", "Its own attack takes over here. 2-3 m is the reach of a lunge.", 1.5, 4, 0.1)
    W.float(p, "rushShare", "Brawler rush: share of a squad's brawlers at once", "0.5 = half of them (always at least one).", 0.1, 1, 0.05, "%.2f")
    W.float(p, "rushJuice", "Brawler rush: Animals' speed x", "Their own time during a rush and the first second after it (1 = none). Skipped when something else already sets its speed (a Sandevistan, a Kerenzikov, another order).", 1, 1.6, 0.05, "%.2f")
    W.float(p, "rushRest", "Brawler rush: same enemy again after (s)", "", 0, 15, 0.5)
    W.switch(p, "rushZig", "Brawler rush: zig-zag while aimed at", "Short legs across her aim, gaining ground on every leg, while her crosshair is on it; straight at her when she looks away.")
end

local function adv_advevade(W, p)
    W.float(p, "evadeReact", "Reaction time (s)", "How long the crosshair must rest on a standing enemy before it moves. Lower = jumpier.", 0.0, 1.5, 0.05, "%.2f")
    W.float(p, "evadeGap", "Between two enemies' sidesteps (s)", "At most one enemy sidesteps in this time, so a squad does not hop in step.", 0.1, 2.0, 0.05, "%.2f")
    W.float(p, "evadeRest", "Rest before the same enemy sidesteps again (s)", "Shorter = harder to keep an enemy in the sights.", 1.0, 12, 0.5)
    W.switch(p, "evadeBend", "Curved approach", "A melee enemy sprinting at V from more than 12 m, and a gunman the gait mix sends running or sprinting at her, is routed round a patch of expensive ground beside the middle of the straight line: an arc, left for some and right for others. Where there is only one way they take it. Experimental: it uses the game's route-cost circle, and how strongly the game follows it is not known. Off: straight lines, as before.")
    W.float(p, "avoidActiveRest", "In-place avoids: rest per enemy (s)", "Every avoid without moving - the Kerenzikov one and the Sandevistan one above: one enemy makes at most one shot miss this way per this many seconds. Lower = more misses.", 0.2, 5, 0.1)
    W.float(p, "avoidChance", "In-place avoids: chance per shot", "Each shot such an enemy could avoid is avoided with this chance (a miss lets the next 0.3 s of shots through). 1 = every time the rest allows. A Kerenzikov bullet dodge always makes the shot miss, also when it plays a short move - so this holds those back too; the dives, dashes and strafes are not touched.", 0, 1, 0.05, "%.2f")
end

local function adv_advmbai(W, p)
    W.float(p, "hopScale", "Much Better AI's hops: timing x", "Multiplies the rest between Much Better AI's threat hops (by rank: trash 14 s ... MaxTac 2 s, already halved by its own setting). 0.3 = 3x as often. They need V to aim down sights and the enemy to stand and strafe. 1 = Much Better AI's own.", 0.1, 1.0, 0.05, "%.2f")
    W.float(p, "strafeScale", "Much Better AI's strafes: timing x", "Multiplies the rest between strafes, which Much Better AI times for every enemy fighting V (it replaces the game's and Combat Revolution's - Strafe Tuning's strafe sliders only reach the others). 0.6 = 40 % sooner. 1 = Much Better AI's own.", 0.1, 1.0, 0.05, "%.2f")
    W.float(p, "duelStrafeScale", "Strafe timers for duellists x", "The game's and Much Better AI's own strafes (they move with the gun up and keep firing) come this much sooner for an enemy in a duel. 1 = as the mods set them.", 0.1, 1, 0.05, "%.2f")
    W.float(p, "duelMbaiHold", "Much Better AI's own hops held for duellists (s)", "An enemy in a duel dodges on the duel's timing: Much Better AI's hop timer starts at least this long for it, so its own hops do not cut into the duel's runs and shots. Its strafes are not held (see the strafe timers below). 0 = Much Better AI keeps its own timing. Needs Much Better AI.", 0, 15, 0.5, "%.1f")
end

local function adv_advblind(W, p)
    W.int(p, "blindRest", "Same enemy again after (s)", "", 5, 60, 1)
    W.int(p, "blindGap", "Between two runs of the squad (s)", "", 1, 20, 1)
    W.int(p, "blindMax", "Runs at once", "", 1, 4)
    W.int(p, "blindAngle", "\"Not looking\" from (degrees off the centre of the view)", "Lower = they go for it even when V only looks a little away.", 40, 120, 5)
    W.float(p, "blindSandySpeed", "Sandevistan speed x", "How much faster a Sandevistan user's own time runs on the way (the game's own Sandevistan moves use 4-7). While V's time is slowed it is 2, as in the game.", 1.5, 7, 0.5)
    W.switch(p, "blindKeren", "Kerenzikov users too", "Combat Revolution gives most ordinary enemies a Kerenzikov: at most one of them runs at a time.")
    W.switch(p, "blindDash", "Dash users too", "Melee and shotgun enemies that can dash, from 12 m or closer.")
end

local function adv_advstrike(W, p)
    W.float(p, "strikeHold", "Out and shooting for (s)", "How long a Sandevistan user stays out (V's time). Longer = more bullets, more time to hit it.", 0.3, 2.5, 0.1)
    W.float(p, "strikeHoldOther", "Others out for (s)", "Kerenzikov users and the ordinary partner of a two-at-once peek: without a running Sandevistan they need longer to bring the gun round and fire.", 0.5, 3.5, 0.1)
    W.float(p, "strikeSpeed", "Sandevistan speed x", "How much faster a Sandevistan user's own time runs during the strike (x2 while V's time is slowed, as in the game).", 1.5, 7, 0.5)
    W.int(p, "strikeRest", "Same enemy again after (s)", "", 4, 60, 1)
    W.int(p, "strikeGap", "Between two strikes of the squad (s)", "", 1, 30, 1)
    W.switch(p, "strikeKeren", "Kerenzikov users too", "A short reflex burst on each dash instead of a Sandevistan.")
    W.switch(p, "feint", "Peek: feint", "Out to the first spot, shown for a moment without firing, back behind the wall, a short pause, then out at a different spot for the real shot.")
    W.float(p, "feintChance", "Peek: feint - how often", "Share of the strikes.", 0, 1, 0.05, "%.2f")
    W.float(p, "feintShow", "Peek: feint - shown for (s)", "", 0.1, 1, 0.05, "%.2f")
    W.switch(p, "cross", "Peek: cross to another cover", "After the shot it does not go back where it came from, but on across V's line to a different spot a wall hides from her - so the next peek comes from a new angle.")
    W.float(p, "crossChance", "Peek: cross - how often", "Share of the strikes.", 0, 1, 0.05, "%.2f")
    W.switch(p, "pair", "Peek: two at once", "A second hidden squadmate peeks at the same moment from another side, so V cannot face both. It may be an ordinary enemy (no implant): it sprints instead.")
    W.float(p, "pairChance", "Peek: two at once - how often", "Share of the strikes.", 0, 1, 0.05, "%.2f")
    W.int(p, "pairAngle", "Peek: two at once - at least (degrees apart, seen from V)", "", 15, 120, 5)
    W.switch(p, "peekFlash", "Peek: flash first", "A squadmate 11-28 m from V throws a flash (or a grenade - never smoke) at her first; the strikers wait behind their wall and come out a moment after it is in the air (after 4 s without it they go anyway). Never while the breach grenade is ordered.")
    W.float(p, "peekFlashChance", "Peek: flash first - how often", "Share of the strikes, when a thrower is free.", 0, 1, 0.05, "%.2f")
    W.int(p, "peekFlashRest", "Peek: flash first - at most every (s)", "", 5, 90, 1)
    W.float(p, "peekFlashLead", "Peek: flash first - they come out after it is thrown by (s)", "A flash goes off about a second after the throw.", 0.2, 3, 0.1)
    W.switch(p, "snap", "Snappier peeks", "As an enemy of hit and run or dash and fire arrives to fire, its own time runs faster for a moment: its arm comes round and its first round goes sooner. Sandevistan strikes are fast already.")
    W.float(p, "snapSpeed", "Snappier peeks: speed x", "", 1.2, 4, 0.1)
    W.float(p, "snapTime", "Snappier peeks: for (s)", "", 0.1, 1.5, 0.05, "%.2f")
end

local function adv_advexpose(W, p)
    W.float(p, "exposeQuiet", "V counts as shooting for (s) after her last shot", "", 1, 8, 0.5)
    W.float(p, "exposeGrace", "An enemy may stand in her line for (s)", "Lower = they react sooner.", 0, 3, 0.25, "%.2f")
    W.int(p, "exposeRest", "The same enemy moved again after (s)", "", 1, 15)
    W.int(p, "exposeMax", "Moves at once", "", 1, 6)
    W.int(p, "exposeAim", "Only within (degrees of her aim)", "Only an enemy V is aiming at or near moves; the others in her line keep shooting. Higher = more of them duck out.", 5, 90, 5)
end

local function adv_advweave(W, p)
    W.float(p, "weaveChance", "How often (share of the cases)", "1 = every enemy with nowhere near to go; 0.7 = most of them.", 0, 1, 0.05, "%.2f")
    W.float(p, "weaveTime", "Goes on for about (s)", "", 2, 8, 0.5)
    W.int(p, "weaveMax", "At once", "", 1, 4)
    W.int(p, "weaveRest", "The same enemy again after (s)", "", 2, 30)
end

local function adv_advduel(W, p)
    W.int(p, "duelNear", "Starts within (m) with a clear line", "Also starts at any range when her crosshair lands on it.", 5, 30, 1)
    W.float(p, "duelAimAngle", "'Aimed at' within (degrees of the view's centre)", "Besides the game's own look-at target. Higher = they dodge when she only aims near them.", 1, 15, 0.5)
    W.float(p, "duelAimWidth", "'Aimed at' never narrower than (m either side of her aim)", "Up close a few degrees is only an arm's width; this keeps 'aimed at' at least this wide in metres. 0 = the angle alone.", 0, 3, 0.1, "%.1f")
    W.switch(p, "duelEngaged", "Enemies that fire at her duel", "An enemy that fired at V within the time below, from within the range below, with a clear line to her, starts a duel too - not only the one under her crosshair or near her.")
    W.int(p, "duelEngagedRange", "... within (m)", "", 10, 60, 1)
    W.float(p, "duelEngagedWindow", "... its last round at her at most (s) ago", "", 0.5, 10, 0.5, "%.1f")
    W.float(p, "duelLostTime", "A duel ends after this long without a line on her (s)", "A duellist that lost sight of her stays one this long - it looks for a line again instead of going back to the ordinary fight.", 1, 20, 0.5, "%.1f")
    W.int(p, "duelFar", "... or when it is farther than (m)", "And her aim has not been on it for 2 s.", 15, 100, 1)
    W.float(p, "duelGameShare", "Share of dodges asked of the game", "The game's own dive (the Kerenzikov slide for Kerenzikov owners): looks natural, but the game picks the way and may refuse - then it goes back to firing. The rest are our hops.", 0, 1, 0.05, "%.2f")
    W.float(p, "duelSandySpeed", "Dodge speed with a Sandevistan running x", "x2 while V's time is slowed, as in the game. Combat Evolved's own Sandevistan is left as it runs.", 1.5, 7, 0.5)
    W.float(p, "duelFireWait", "Fire before the next dodge: wait at most (s)", "After every move a duellist must fire at her before it dodges again (Combat Evolved's shot record, or ours - every round an enemy fires at a V it sees); if no shot came, it may dodge again after this long.", 0.3, 4, 0.1, "%.1f")
    W.float(p, "duelStand", "Fire before the next dodge: stand at least (s)", "After a move it holds still this long before it may dodge again, even if it already fired - with Combat Evolved its aim is off right after a move and settles in about half a second.", 0, 2, 0.1, "%.1f")
    W.switch(p, "duelStrafe", "No idle stand: strafe legs", "A duellist with a gun that has stood still without firing at her for the time below (or 2.5x that long in one spot while firing) takes a short leg of 1.2-2.5 m across her line, walking or running, turned toward her - toward its weapon's range, and with a wall between, to the side that opens a line. Her aim on it ends the leg and the dodge decides.")
    W.float(p, "duelIdle", "... after standing (s)", "Lower = they never settle.", 0.2, 3, 0.1, "%.1f")
    W.switch(p, "duelShotReact", "Snap dodges on her shot and on a hit", "When V fires with her aim on a duellist (or within the angle below), or hits it, it dodges at once - no reaction time, no waiting for its own shot. Chances by rank below; at most one snap dodge per 0.8 s per enemy; a melee enemy at contact range attacks instead.")
    W.float(p, "duelShotAngle", "... her shot counts within (degrees of her aim)", "Besides the enemy her crosshair is on.", 1, 20, 0.5, "%.1f")
    W.switch(p, "duelLunge", "Melee lunge", "A melee duellist sprints at her with a burst when she reloads, heals, hacks, looks away or aims at it - Sandevistan owners from 15 m, others from 8 m. Within 4 m a melee duellist does not dodge at all: its own attack goes.")
    W.float(p, "duelBehindMelee", "Melee duellists that go for her back", "Share, decided per duel: when she looks away, it runs for a spot behind her.", 0, 1, 0.05, "%.2f")
    W.float(p, "duelBehindOther", "Other duellists that go for her back", "", 0, 1, 0.05, "%.2f")
    W.float(p, "duelCommitChance", "Commit-rush: chance for the others", "Regulars and rookies that are not bold.", 0, 1, 0.05, "%.2f")
    W.float(p, "duelCommitRest", "Commit-rush: one try per enemy every (s)", "", 1, 15, 0.5, "%.1f")
    W.int(p, "duelPinCount", "Two on one: teammates at once", "", 1, 6)
    W.float(p, "duelPinSpeed", "Two on one: their own time x", "", 1, 3, 0.05, "%.2f")
    W.float(p, "duelPinTime", "Two on one: for (s)", "", 0.2, 3, 0.1, "%.1f")
    W.float(p, "duelPinRest", "Two on one: at most once every (s), whole squad", "", 0.3, 6, 0.1, "%.1f")
end

local function adv_advrank(W, p)
    W.float(p, "duelReactElite", "Reaction: elite / officer / chrome (s)", "How long her aim must rest on it before it moves (x0.85-1.3 random each time).", 0.05, 1.5, 0.05, "%.2f")
    W.float(p, "duelReactRegular", "Reaction: regular (s)", "", 0.05, 1.5, 0.05, "%.2f")
    W.float(p, "duelReactRookie", "Reaction: rookie (s)", "", 0.05, 1.5, 0.05, "%.2f")
    W.int(p, "duelChainElite", "Dodges in a row: elite / officer / chrome", "Oda: 3.", 1, 12)
    W.int(p, "duelChainRegular", "Dodges in a row: regular", "", 1, 12)
    W.int(p, "duelChainRookie", "Dodges in a row: rookie", "", 1, 12)
    W.float(p, "duelGapElite", "Gap after a run: elite / officer / chrome (s)", "Oda: 5 s.", 0.5, 10, 0.5)
    W.float(p, "duelGapRegular", "Gap after a run: regular (s)", "", 0.5, 10, 0.5)
    W.float(p, "duelGapRookie", "Gap after a run: rookie (s)", "", 0.5, 10, 0.5)
    W.float(p, "duelBurstElite", "Dodge burst speed (no implant): elite / officer x", "Their own time on a hop. Kerenzikov owners x1.6, a running Sandevistan the speed below.", 1, 2, 0.05, "%.2f")
    W.float(p, "duelBurstRegular", "Dodge burst speed (no implant): regular x", "", 1, 2, 0.05, "%.2f")
    W.float(p, "duelBurstRookie", "Dodge burst speed (no implant): rookie x", "", 1, 2, 0.05, "%.2f")
    W.float(p, "duelShotElite", "Snap dodges on her shot: elite / officer / chrome", "Chance per shot of hers.", 0, 1, 0.05, "%.2f")
    W.float(p, "duelShotRegular", "Snap dodges on her shot: regular", "", 0, 1, 0.05, "%.2f")
    W.float(p, "duelShotRookie", "Snap dodges on her shot: rookie", "", 0, 1, 0.05, "%.2f")
    W.float(p, "duelHitElite", "Snap dodges on a hit: elite / officer / chrome", "Dodges instead of flinching. Rookies always flinch.", 0, 1, 0.05, "%.2f")
    W.float(p, "duelHitRegular", "Snap dodges on a hit: regular", "", 0, 1, 0.05, "%.2f")
end

local function adv_advpursuit(W, p)
    W.float(p, "pursuitStartSpeed", "A move of hers starts above (m/s)", "Her speed on the ground, held 0.3 s - it starts the cut-offs, fire at the mover and the relocation log. A walk is about 1.5-2, a run 4, a sprint 6+.", 1.5, 8, 0.5, "%.1f")
    W.float(p, "pursuitKeepTime", "Keep the duel: for at most (s)", "", 1, 30, 0.5, "%.1f")
    W.int(p, "pursuitKeepFar", "Keep the duel: up to (m)", "", 30, 150, 5)
    W.float(p, "pursuitSnapChance", "Fire at the mover: regulars fire sooner by chance", "", 0, 1, 0.05, "%.2f")
    W.int(p, "pursuitTailMax", "Tail: at most at once", "", 1, 6)
    W.float(p, "pursuitTailLead", "Tail: lead her by (s)", "Where a leg runs: her position plus her speed times this.", 0, 1.5, 0.1, "%.1f")
    W.float(p, "pursuitTailLeg", "Tail: a leg lasts (s)", "", 0.3, 2, 0.1, "%.1f")
    W.float(p, "pursuitTailWindow", "Tail: then a window to fire (s)", "Elites x0.75.", 0.3, 3, 0.1, "%.1f")
    W.float(p, "pursuitTailChance", "Tail: other elites tail by chance", "Per move of hers.", 0, 1, 0.05, "%.2f")
    W.int(p, "pursuitCutMax", "Cut-off: runners per move of hers", "", 1, 4)
    W.float(p, "pursuitCutLead", "Cut-off: to where she will be in (s)", "At most 20 m ahead of her.", 0.5, 4, 0.25, "%.2f")
    W.int(p, "pursuitCutRange", "Cut-off: from at most (m)", "", 10, 60, 5)
    W.int(p, "pursuitUpMax", "Move up: at most per move of hers", "", 1, 6)
    W.int(p, "pursuitUpFar", "Move up: only enemies at least this far from her (m)", "", 10, 60, 5)
    W.int(p, "pursuitUpLen", "Move up: one bound of up to (m)", "", 6, 20, 1)
    W.int(p, "pursuitUpView", "Move up: stop when her aim comes within (deg)", "", 5, 45, 5)
    W.int(p, "pursuitArriveMin", "Landing push: after a move of at least (m)", "", 4, 30, 1)
    W.float(p, "pursuitArriveFast", "Landing push: wait x - drilled, loud, ex-military or bold squads", "Corps, police, Maelstrom, Animals, Wraiths, 6th Street, or a squad half reckless / aggressive.", 0.1, 1, 0.05, "%.2f")
    W.float(p, "pursuitArriveStreet", "Landing push: wait x - other squads", "", 0.1, 1, 0.05, "%.2f")
    W.float(p, "pursuitArriveCautious", "Landing push: wait x - cautious squads", "Mostly defensive / cautious, or a netrunner crew.", 0.1, 1, 0.05, "%.2f")
end

local function adv_advblink(W, p)
    W.switch(p, "pursuitBlinkKeren", "Kerenzikov owners too", "")
    W.int(p, "pursuitBlinkMax", "Chasers at once", "Each runs its own chain of blinks; two start in the same second at most, one left and one right.", 1, 6)
    W.float(p, "pursuitBlinkRest", "Each rests after its chain (s)", "", 1, 60, 1, "%.0f")
    W.int(p, "pursuitChainLow", "Blinks in a row: Kerenzikov regulars", "One less to this many, drawn per chase.", 1, 20)
    W.int(p, "pursuitChainMid", "Blinks in a row: Sandevistan regulars, Kerenzikov officers / elites", "Half to all of this, drawn per chase.", 1, 50)
    W.int(p, "pursuitChainHigh", "Blinks in a row: Sandevistan officers / elites", "Half to all of this, drawn per chase.", 1, 100)
    W.float(p, "pursuitChainGap", "Between blinks (s)", "After landing it fires; when V has got away again (out of its weapon's reach, above it or out of its line) it blinks again after this. The long chains x0.75.", 0, 3, 0.1, "%.1f")
    W.float(p, "pursuitBlinkLead", "Land ahead of V by (s)", "A blink lands where V will be in this many seconds at her current speed - at 15 m/s, 0.8 s is 12 m ahead.", 0, 2, 0.1, "%.1f")
    W.float(p, "pursuitChainFire", "Time to fire after a landing (s)", "A chaser that lands with a line on V fires before it looks again: up to this long, or until its first round.", 0, 5, 0.1, "%.1f")
    W.int(p, "pursuitChainHold", "A chain waits while V stands and fights (s)", "When V stops, the chasers fight and keep their blinks left; if she runs again within this time they go on blinking. Their time and the squad's give-up do not run meanwhile.", 0, 180, 5)
    W.float(p, "pursuitBlinkFlee", "She flees after running (s)", "", 0.5, 10, 0.5, "%.1f")
    W.float(p, "pursuitBlinkAim", "Share to her crosshair's point", "The rest land around her own position (a little wider).", 0, 1, 0.05, "%.2f")
    W.float(p, "pursuitBlinkSide", "This far to her left / right (m)", "", 1.5, 10, 0.5, "%.1f")
    W.float(p, "pursuitBlinkSpread", "Nearer / farther by up to (m)", "", 0, 8, 0.5, "%.1f")
    W.int(p, "pursuitBlinkFar", "Only enemies this far from her (m)", "Or 3 m+ below her.", 6, 60, 1)
    W.int(p, "pursuitBlinkGiveUp", "The squad gives up a chase after about (s)", "Drawn per chase: half to one and a half of this. Then no blinks, tails or cut-offs until she has stopped fleeing for 6 s. Each chaser also stops when its own drawn number of blinks is used.", 4, 300, 5)
end

local function adv_advlook(W, p)
    W.float(p, "lookVanishTime", "Vanishing: it takes (s)", "It stands (or dashes off 3.5 m) for this long, fading out, before it moves. Longer = easier to see, and the chase is slower.", 0.1, 2, 0.1, "%.1f")
    W.float(p, "lookAppearTime", "Appearing: it takes (s)", "After landing it needs this long before it fights (its first round, the snap).", 0.1, 2, 0.1, "%.1f")
    W.switch(p, "lookPath", "Draw the way it came", "Before it shows up, a quick line of glitch afterimages runs to where it comes in: up the wall below a roof when it comes from the street, down from above, else in from the side. It does not climb - this only shows the way.")
    W.switch(p, "lookDashIn", "Come in from the side", "It appears this far to the left or right of its spot - inside V's view, on the same level, with a clear line - and sprints onto the spot at the speed below with its trail. Off: it appears on the spot.")
    W.float(p, "lookDashSide", "... from this far to the side (m)", "", 3, 15, 0.5, "%.1f")
    W.float(p, "lookDashSpeed", "... its speed on that dash (x own time)", "", 1, 5, 0.25, "%.2f")
    W.switch(p, "lookFlashStep", "Cyber Enemies' flash step looks the same", "The vanishing effect where it takes off, the appearing effect where it lands (after being moved into V's view) and a short trail. Cyber Enemies moves it itself, so no dash in.")
    W.switch(p, "lookTrailAll", "Trail on every enemy in fast time", "One look for every Sandevistan and Kerenzikov move: the game's own, Enemies of NC's and Combat Evolved's, and every burst of ours (hit and run, behind V, dash and fire, duels, rushes, blinks). Checked every 0.1 s in a fight.")
    W.float(p, "lookTrailGap", "Trail: an afterimage every (s)", "Shorter = a denser trail (each is a small effect).", 0.05, 1, 0.05, "%.2f")
    W.switch(p, "lookFast", "Trail on every fast move of a Sandevistan owner", "Every enemy that owns a Sandevistan gets the trail (and Sandevistan Addons' ghosts) whenever it moves faster than the speed below - a dash, hop, dodge or sprint-in of ours, Much Better AI's or the game's - not only when its own time is sped up.")
    W.float(p, "lookFastSpeed", "... from this speed (m/s)", "A sprint is about 6 m/s. Lower = more moves show it.", 4, 20, 0.5, "%.1f")
    W.switch(p, "lookBodyTrail", "Body glitch through its trail too", "While an enemy runs in fast time (with the trail switch above), it glitches the whole time.")
    W.pick(p, "lookWorldFx", "Glitch in the world", "Spawned where it leaves and where it comes in, and as the trail's afterimages. Johnny's glitch most likely only draws on Johnny's own body.", LOOK.world)
    W.switch(p, "lookEsde", "ESDE's dash ghost on enemies", "If ESDE is installed: its dash ghost fitted to the enemy's own meshes, fired every 0.35 s while it is fast. Made for V and Oda. Off by default: Sandevistan Addons' ghosts look better on enemies.")
end

local function adv_advchrome(W, p)
    W.switch(p, "chromeFlash", "Flash step for every Sandevistan owner", "4-25 m from V and facing her, the enemy vanishes and reappears 1 m past her, turned round to face her (Cyber Enemies' own move, 15 s rest). Enemies of NC hands Sandevistans to officers and fast tiers, so this is many more of them.")
    W.switch(p, "chromeRadar", "Radar for netrunners and corp / police / military officers", "Before a fight, V inside its range (Cyber Enemies' setting) is pinged and after 8 s known to it - the fight starts with them knowing where she is. Radar users take 25 % more electric damage, as with Cyber Enemies' own.")
    W.switch(p, "chromeAwacs", "AWACS for corp / police / military officer netrunners", "Radar with more range; it strengthens its faction around it and, in a fight, tags V so they keep her position.")
    W.switch(p, "chromeThreat", "Threat detector for officers and better already hostile to V", "Before a fight, V's crosshair on it (or a few glances at it) starts the fight. Only enemies already hostile to V get ours, so no neutral street gang is turned on her by this.")
    W.switch(p, "chromeMerge", "Cyber Enemies' abilities on Enemies of NC's bosses", "Brigitte, the five Voodoo elders and three security guards: Enemies of NC gives them boss brains of its own after Cyber Enemies gave them abilities, and the abilities were lost. The boss brain stays and gets Cyber Enemies' abilities added; Brigitte gets Cyber Enemies' high health back. Off: from the next game start.")
    W.int(p, "chromeReach", "Look this far round V (m)", "Enemies are looked at once each when they are within this distance (every 2 s, in and out of fights).", 20, 120, 5)
    W.int(p, "chromeShare", "Share of those who qualify that get each (%)", "Drawn once per enemy and ability. 100 = all.", 0, 100, 5)
    W.switch(p, "chromeCamoUnseen", "Camo users count as unseen for the run behind V", "An enemy under optical camo may run behind V even with her camera on it.")
    W.switch(p, "chromeFlashSnap", "Fire at once after a flash step", "As a flash step lands, the enemy's own time runs faster for a moment (the snap of hit and run), so its first round comes before V has turned.")
    W.switch(p, "chromeRadarChase", "Radar keeps the chase going", "While a radar or AWACS owner fights within 60 m of V, or AWACS has tagged her, the pursuit does not give up: they know where she is.")
end

local function adv_advorders(W, p)
    W.switch(p, "onlyFightingV", "Only order enemies whose fight is with V", "A turf war, a gang against the police, Cyberbane's rivals: those enemies are in combat and hostile to V while they shoot at each other, so they reach our squad count. With this on, an enemy is only ordered once V is on its own list of enemies - nobody is dragged out of a fight across the street to breach V's cover. An enemy that is tracking nobody yet (the first moment of a fight) counts as V's.")
    W.switch(p, "foreignSquads", "Leave other mods' own squads alone", "Streets of Night City spawns gang, corpo and police squads and moves them with a squad engine of its own (cover, flanks, melee runs and grenades every few seconds; squad tactics for corpo, police and 6th Street squads). Off (default): its people take our orders like anyone else; its engine may still send one of them a move of its own over ours now and then. On: none of our orders is given to one of its people; it keeps everything else (the gait mix, temperaments, the sidestep, the HUD) and fights V with its own tactics only.")
    W.int(p, "lookNear", "Look closely for fighters within (m)", "The squad check looks at every living character this near to V - on a street full of people (Streets of Night City, Street Life, the crowd mods) that is where its cost comes from, and the game's own search stops at 128 characters, which can push a real fighter out of the list. Enemies hostile to V are searched to the full reach (about 80 m) whatever this says, everyone shooting at V is in her own threat list, and last second's fighters are kept, so lowering this does not lose a fighter.", 30, 80, 5)
    W.switch(p, "deadeyeGuard", "Freeze guard: Deadeye loop", "The freeze of 5 Dec 23:24: the game re-applied the Deadeye perk's two effects on V over and over inside one frame until it was closed. With this on, at most 8 Deadeye applies / removes on V go through per frame; Deadeye itself works as before. A stopped loop is written to r6\\storages\\LocalFixes\\status_flood.log.")
end

local function adv_advexperimental(W, p)
    W.switch(p, "jiggle", "Micro-strafing", "Off by default (2026-12-05): it kept enemies busy with small moves while they could not see V, instead of being ready to shoot. An enemy that has stood still in the open (not in cover) for a moment, 5-45 m from V, with nothing else to do, steps left and right across her line - short steps of random length with pauses of random length, firing in the pauses - for 5-9 s, then rests 3 s. Ends at once when it moves off on its own, takes cover, or a tactic takes it.")
    W.int(p, "jiggleMax", "... enemies at once", "", 1, 8)
    W.float(p, "jiggleIdle", "... after standing still for (s)", "", 0.3, 4, 0.1)
    W.float(p, "jiggleMinStep", "... step length from (m)", "", 0.3, 2, 0.1)
    W.float(p, "jiggleMaxStep", "... to (m)", "", 0.5, 3, 0.1)
    W.float(p, "jigglePauseMin", "... pause from (s)", "", 0.1, 2, 0.1)
    W.float(p, "jigglePauseMax", "... to (s)", "", 0.2, 3, 0.1)
end

local function adv_debug(W, p)
    W.switch(p, "log", "Write tactics_log.txt", "One line per breach, punish push, kill zone, fallen officer, fall-back and change of posture, in this mod's folder (EnemyTactics\\tactics_log.txt).")
    W.switch(p, "logStatus", "... and a status line every 20 s in a fight", "How many are fighting and see V, how many could be sent, the faction's way and the posture, and where the seconds without a breach went (resting, squad too small, V keeps moving, too many see V, ...). This is the line to read when breaches do not happen.")
    W.switch(p, "duelLog", "Log every duel", "One line per duel in tactics_log.txt: who, how it started and ended, how long her aim was on it, how long it stood idle, its moves, its rounds and hits on her, her hits on it.")
    W.switch(p, "pursuitLog", "Log her relocations", "One line per move of hers between covers in tactics_log.txt: how far and fast, rounds and hits on her on the way, how many saw her, how soon the first round came after she stopped, and a landing guess's error. Also: enemies' charge leaps, and when she is high above them, whether they could get to her.")
    W.int(p, "pursuitMinLog", "... logged from (m)", "", 2, 30, 1)
    W.switch(p, "ignoredLog", "Log enemies that ignore V", "2.5 s after V hits a living character, and when her crosshair rests on one in a fight that is not counted as a fighter, one line in tactics_log.txt says why it is not fighting her: attitude, group, state, threat list, Streets of Night City / crowd / civilian marks. At most 40 lines per load. Log only.")
    W.switch(p, "toughLog", "Log enemies that will not go down", "When V has hit a living enemy this many times (or twice in the head) and it still stands, one line in tactics_log.txt says who it is and what kept it up: its record and rank, how much of its health each hit took (a cap shows as every hit the same size), its max health, armour and evasion, god mode, and whose it is (Cyberbane's Rivals and squads, Streets of Night City, a Reinforcements copy). Log only.")
    W.int(p, "toughHits", "... after this many hits", "How many of V's hits an enemy takes before it is logged as one that will not go down (2 headshots log it sooner).", 2, 30, 1)
    W.switch(p, "chromeLog", "Log who got Cyber Enemies' chrome", "One line per enemy given an ability (at most 30 per load) and one for the bosses, in tactics_log.txt; counts on the gait line.")
    W.ns.addButton(p, "Test the effects", "Close the menu and look at any person (a civilian will do; the one nearest your crosshair is taken): 3 s later 17 effects play on them, 2.5 s apart, each named on screen - 1-6 glitches on the body, 7-10 glitches in the world, 11 landing dust, 12 cloak shimmer, 13 the game's Sandevistan effect, 14-15 Oda's trail, 16 ESDE's ghost, 17 Sandevistan Addons' ghost copies (walk around them). Note which numbers you saw. Each step is written to tactics_log.txt.",
        "Play", 45, function()
            local sys = system()
            if sys then pcall(function() sys:LookTest() end) end
        end)
end

local MENU_MAIN = {
    { "general", "General", main_general },
    { "squad", "Squad - breaches, pushes, who leads", main_squad },
    { "melee", "Melee enemies", main_melee },
    { "evade", "Dodging when V aims", main_evade },
    { "technique", "Techniques - more than a random dodge", main_technique },
    { "duel", "Duel - close combat footwork", main_duel },
    { "pursuit", "Pursuit - when V relocates", main_pursuit },
    { "look", "How teleports and fast enemies look", main_look },
    { "chrome", "Cyber Enemies' chrome", main_chrome },
}
local MENU_ADVANCED = {
    { "advbreach", "Advanced - Breach", adv_advbreach },
    { "advgrenade", "Advanced - Breach grenade", adv_advgrenade },
    { "advflank", "Advanced - Flank breaches", adv_advflank },
    { "advpunish", "Advanced - Punish pushes", adv_advpunish },
    { "advresolve", "Advanced - Commit or fall back", adv_advresolve },
    { "advzone", "Advanced - Kill-zone memory", adv_advzone },
    { "advofficers", "Advanced - Officers", adv_advofficers },
    { "advstyle", "Advanced - Playstyle", adv_advstyle },
    { "advgait", "Advanced - Gait mix", adv_advgait },
    { "advreload", "Advanced - Reload discipline", adv_advreload },
    { "advcheckin", "Advanced - Missing check-ins", adv_advcheckin },
    { "advmelee", "Advanced - Melee enemies", adv_advmelee },
    { "advevade", "Advanced - Dodging when V aims", adv_advevade },
    { "advmbai", "Advanced - Much Better AI timing", adv_advmbai },
    { "advblind", "Advanced - Behind V", adv_advblind },
    { "advstrike", "Advanced - Hit and run", adv_advstrike },
    { "advexpose", "Advanced - No open ground under fire", adv_advexpose },
    { "advweave", "Advanced - Dash and fire", adv_advweave },
    { "advduel", "Advanced - Duel", adv_advduel },
    { "advrank", "Advanced - Duel by rank", adv_advrank },
    { "advpursuit", "Advanced - Pursuit", adv_advpursuit },
    { "advblink", "Advanced - Blink", adv_advblink },
    { "advlook", "Advanced - How teleports and fast enemies look", adv_advlook },
    { "advchrome", "Advanced - Cyber Enemies' chrome", adv_advchrome },
    { "advorders", "Advanced - Orders, other mods, stability", adv_advorders },
    { "advexperimental", "Advanced - Experimental", adv_advexperimental },
    { "debug", "Debug - logs and tests", adv_debug },
}

local menuW = nil          -- the helpers, once the menu is built
local advShown = {}        -- Advanced / Debug subcategories on the tab now, in order

-- Advanced and Debug on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole in
-- its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local W = menuW
    if W == nil then return end
    if on then
        if #advShown > 0 then return end
        for _, s in ipairs(MENU_ADVANCED) do
            local p = W.section(s[1], s[2])
            advShown[#advShown + 1] = p
            s[3](W, p)
        end
    else
        for i = #advShown, 1, -1 do
            W.ns.removeSubcategory(advShown[i])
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
    local tab = "/enemytactics"
    if not ns.pathExists(tab) then ns.addTab(tab, "Enemy Tactics") end
    local W = { ns = ns }
    function W.section(key, title)
        local path = tab .. "/" .. key
        if not ns.pathExists(path) then ns.addSubcategory(path, title) end
        return path
    end
    function W.set(key) return function(v) cfg[key] = v; saveConfig(); pushTimer = PUSH_EVERY end end
    function W.switch(path, key, label, text) ns.addSwitch(path, label, text, cfg[key], DEFAULTS[key], W.set(key)) end
    function W.int(path, key, label, text, lo, hi, step) ns.addRangeInt(path, label, text, lo, hi, step or 1, cfg[key], DEFAULTS[key], W.set(key)) end
    function W.float(path, key, label, text, lo, hi, step, fmt)
        ns.addRangeFloat(path, label, text, lo, hi, step, fmt or "%.1f", cfg[key], DEFAULTS[key], W.set(key))
    end
    -- pickers are 0-based in the settings, 1-based in Native Settings
    function W.pick(path, key, label, text, list)
        local put = W.set(key)
        ns.addSelectorString(path, label, text, list, (cfg[key] or 0) + 1, DEFAULTS[key] + 1, function(i) put(i - 1) end)
    end
    function W.toggleAdvanced(v)
        cfg.showAdvanced = v
        saveConfig()
        showAdvanced(v)
    end
    menuW = W
    for _, s in ipairs(MENU_MAIN) do s[3](W, W.section(s[1], s[2])) end
    if cfg.showAdvanced then showAdvanced(true) end
end

registerForEvent("onInit", function()
    loadConfig()
    buildMenu()
    if ceProfile then
        local line = "Combat Evolved test profile: settings in " .. PROFILE_CONFIG .. " (modules start off; config.json untouched)"
        if policyStage then
            line = line .. "; Combat Evolved patch stage " .. tostring(policyStage) .. " applied, switched on: " .. policyOn
        end
        print(T .. line)
        local f = io.open("tactics_log.txt", "a")
        if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  setting  ", line, "\n"); f:close() end
    elseif mainStageApplied then
        local line = "main profile stage " .. tostring(mainStageApplied) .. " applied: " .. mainStageText
        print(T .. line)
        local f = io.open("tactics_log.txt", "a")
        if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  setting  ", line, "\n"); f:close() end
    end
    print(T .. "ready")
end)

-- (2026-12-02 22:20) the fade in fights. Enhanced Detection Memory makes V's position stay "known" 30 s (a 30 s hold, then
-- a 30 s fade; the game: no hold, 15 s); every "V lost" rule of the AI mods waits on it. The slider sets the fade and
-- drops the hold; 0 puts back what the mods set. Their threat memory (how long V stays a threat) is left alone.
local FADE_RECORDS = { "TargetTracking.DefaultPreset_inline0", "TargetTracking.PreventionUnitPreset_inline0" }
local FADE_FILE = "fade_original.json"
local fadeOriginal, fadeApplied = nil, nil
-- (22:40, review) a reload of the CET mods keeps the game's data: the values read then are OUR last ones. The file
-- keeps the mods' own values and what we last wrote; when the data still holds what we wrote, the file's originals win.
local function fadeOriginals()
    local now, saved = {}, nil
    for _, r in ipairs(FADE_RECORDS) do
        now[r] = { duration = TweakDB:GetFlat(r .. ".duration"), hold = TweakDB:GetFlat(r .. ".accuracyDropCooldown") }
    end
    local f = io.open(FADE_FILE, "r")
    if f then
        local ok, data = pcall(json.decode, f:read("*a"))
        f:close()
        if ok and type(data) == "table" and type(data.original) == "table" and type(data.applied) == "table" then saved = data end
    end
    if saved then
        local ours = true
        for _, r in ipairs(FADE_RECORDS) do
            local a, o = saved.applied[r], saved.original[r]
            if type(a) ~= "table" or type(o) ~= "table" or a.duration ~= now[r].duration or a.hold ~= now[r].hold then ours = false end
        end
        if ours then return saved.original end
    end
    return now
end
local function saveFade(applied)
    local f = io.open(FADE_FILE, "w")
    if f then f:write(json.encode({ original = fadeOriginal, applied = applied })); f:close() end
end
-- (2026-12-07) TargetTracking.BossPreset has no fade record of its own - it points at the Default one - so the slider
-- reaches Oda and the other bosses too. Kept so on purpose (the player: a short fade gives stealth a chance against Oda).
local function applyFade()
    local want = tonumber(cfg.memoryFade) or 0
    if fadeApplied == want then return end
    fadeApplied = want
    if fadeOriginal == nil then fadeOriginal = fadeOriginals() end
    local done, notes = 0, {}
    for _, r in ipairs(FADE_RECORDS) do
        local o = fadeOriginal[r]
        local d, h = want, 0.0
        if want <= 0 then d, h = o.duration, o.hold end
        if type(d) == "number" and TweakDB:SetFlat(r .. ".duration", d) == true then done = done + 1 end
        if type(h) == "number" and TweakDB:SetFlat(r .. ".accuracyDropCooldown", h) == true then done = done + 1 end
        notes[#notes + 1] = string.format("%s %s s + hold %s s", r:match("%.(%a+)Preset"), tostring(TweakDB:GetFlat(r .. ".duration")), tostring(TweakDB:GetFlat(r .. ".accuracyDropCooldown")))
    end
    local applied = {}
    for _, r in ipairs(FADE_RECORDS) do
        applied[r] = { duration = TweakDB:GetFlat(r .. ".duration"), hold = TweakDB:GetFlat(r .. ".accuracyDropCooldown") }
    end
    saveFade(applied)
    local line = string.format("memory: V counts as lost after %s in fights - %s (%d values)", want > 0 and (tostring(want) .. " s") or "what the mods set", table.concat(notes, ", "), done)
    print(T .. line)
    if cfg.log then
        local f = io.open("tactics_log.txt", "a")
        if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  setting  ", line, "\n"); f:close() end
    end
end

registerForEvent("onUpdate", function(dt)
    applyFade()       -- (TweakDB writes: outside pcall; only when the slider changed)
    pcall(tick, dt)   -- reads and script calls only: no TweakDB writes in here
end)

return { version = "1.3" }
