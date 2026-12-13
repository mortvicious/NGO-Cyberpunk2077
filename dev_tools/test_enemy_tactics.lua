-- Offline test for EnemyTactics\init.lua (no game needed): the settings reach the scripts, a changed setting
-- reaches them at once, the menu has a switch for every module, and events are logged once each.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_enemy_tactics.lua   -> PASS/FAIL lines, exits 1 on a failure
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local MOD = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\init.lua]]
local BREACH = PKG .. [[\r6\scripts\LocalFixes_Game25\Breach.reds]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; print("PASS  " .. name)
    else failures = failures + 1; print("FAIL  " .. name .. (detail and ("  -- " .. tostring(detail)) or "")) end
end
local function readAll(path) local f = assert(io.open(path, "r")); local s = f:read("a"); f:close(); return s end

os.remove("config.json"); os.remove("tactics_log.txt")
-- the script side as CET sees it: records every Configure... call; counts events
local calls, order, events, last = {}, {}, 2, "breach: old"   -- two events happened before this (re)load
local texts = nil   -- when set: the scripts' own record of each event by number (EventText)
local sys = setmetatable({
    Events = function() return events end, LastEvent = function() return last end,
    GaitLine = function() return "gait: walk 4 / run 5 / sprint 2, breaches 1, faction temperaments set: 3" end,
    Status = function() return status end,
    EventText = function(_, i) if texts == nil then error("older scripts: no EventText") end return texts[i] or "" end,
}, { __index = function(_, name)
    if name:sub(1, 9) ~= "Configure" then return nil end
    return function(_, ...) calls[name] = { ... }; order[#order + 1] = name end
end })
local haveScripts = true
-- the game's data as Enhanced Detection Memory leaves it (a 30 s hold, a 30 s fade); counts writes
local flats = { ["TargetTracking.DefaultPreset_inline0.duration"] = 30, ["TargetTracking.DefaultPreset_inline0.accuracyDropCooldown"] = 30,
    ["TargetTracking.PreventionUnitPreset_inline0.duration"] = 30, ["TargetTracking.PreventionUnitPreset_inline0.accuracyDropCooldown"] = 30 }
local flatWrites = 0
TweakDB = { GetFlat = function(_, k) return flats[k] end,
    SetFlat = function(_, k, v) if flats[k] == nil then return false end flats[k] = v; flatWrites = flatWrites + 1; return true end }
status = ""
Game = { GetScriptableSystemsContainer = function() return { Get = function(_, n) if n == "LFBreach" and haveScripts then return sys end return nil end } end }
json = { decode = function() error("no config") end, encode = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return "{" .. n .. " keys}" end }
local menu, handlers = {}, {}
local NS = setmetatable({ pathExists = function() return false end }, { __index = function(_, kind)
    return function(path, label, ...)
        menu[#menu + 1] = { kind = kind, path = path, label = label }
        local args = { ... }
        if type(args[#args]) == "function" then handlers[label] = args[#args] end
    end
end })
GetMod = function(n) if n == "nativeSettings" then return NS end return nil end
local ev, printed = {}, {}
registerForEvent = function(n, f) ev[n] = f end
local realPrint = print
print = function(s) printed[#printed + 1] = tostring(s) end
local function anyLine(pat) for _, l in ipairs(printed) do if l:find(pat, 1, true) then return true end end return false end

dofile(MOD)
ev.onInit()
ev.onUpdate(0.016)
print = realPrint

print("--- 1. settings reach the scripts ---")
check("all seventeen modules configured on the first frame (+ the dodge settings, + the duel in four calls since 2026-12-05, + the brawler rush, + the duel's moves since 23:00, + V's side since 23:50, + commit-rush / two-on-one 12-06, + the duel's reach 12-06, + pursuit 12-06 02:22, + its tail and cut-off 02:55, + the blink 03:10, + its chains 03:20, + Cyber Enemies' chrome 19:00, + how teleports look 19:50, + its body / world / ghosts 20:40, + 10c move up / arrival push 12-07)", #order == 44, table.concat(order, ", "))
check("fade in fights: 5 s and no hold, NCPD too (Enhanced Detection Memory's 30 + 30 replaced)", flats["TargetTracking.DefaultPreset_inline0.duration"] == 5
    and flats["TargetTracking.DefaultPreset_inline0.accuracyDropCooldown"] == 0 and flats["TargetTracking.PreventionUnitPreset_inline0.duration"] == 5
    and flats["TargetTracking.PreventionUnitPreset_inline0.accuracyDropCooldown"] == 0)
check("fade in fights: logged", anyLine("memory: V counts as lost after 5.0 s in fights") or anyLine("memory: V counts as lost after 5 s in fights"))
check("squad share on orders 0.4, open ground within 15 deg of her aim, others out 1.8 s", calls.ConfigureOrders and calls.ConfigureOrders[1] == 0.4
    and calls.ConfigureExpose[6] == 15 and calls.ConfigureStrike[7] == 1.8)
check("report line", anyLine("18/18 modules took their settings"))
-- (2026-12-03) other mods' fights: Streets of Night City's own squads are left to it, and only enemies
-- whose fight is with V are given our orders
-- (2026-12-06 18:40) Streets of Night City's squads take our orders now (Orders.reds, LFForeign; its own loop cannot be wrapped)
check("other mods' fights: Streets of Night City's squads take our orders (18:40), only enemies fighting V on", calls.ConfigureOrders[2] == false and calls.ConfigureOrders[3] == true)
check("the squad look reads characters within 60 m closely (hostiles to the full reach)", calls.ConfigureOrders[4] == 60)
local b = calls.ConfigureBreach
check("breach: on, squad 2, hold 6 s, unseen 2.5 s, rest 20 s, 3 sent / 4 from six", b[1] == true and b[2] == 2 and b[3] == 6.0 and b[4] == 2.5
    and b[5] == 20 and b[6] == 3 and b[7] == 4)
check("breach: V counts as unseen while half the squad or fewer see her", b[8] == 0.5)
local rs, ps = calls.ConfigureResolve, calls.ConfigurePlaystyle
check("commit: on at 25 % health, rest 15 s; fall back: on, 1 left of at least 4", rs[1] == true and rs[2] == 25 and rs[3] == 15 and rs[4] == true and rs[5] == 1 and rs[6] == 4)
check("playstyle: on, with all five postures", ps[1] and ps[2] and ps[3] and ps[4] and ps[5] and ps[6])
local o = calls.ConfigureOfficers
check("officers: on, pace 0.7, +1, shock 6 s, leaderless 30 s at 1.6, go in last, elites no", o[1] == true and o[2] == 0.7 and o[3] == 1 and o[4] == 6
    and o[5] == 30 and o[6] == 1.6 and o[7] == true and o[8] == false)
local p = calls.ConfigurePunish
check("punish: on for reload, heal and hack; 2 within 25 m for 5 s, rest 8 s", p[1] and p[2] and p[3] and p[4] and p[5] == 2 and p[6] == 25 and p[7] == 5.0 and p[8] == 8)
local z = calls.ConfigureKillZone
check("kill zone: on, 2 down within 5 m in 20 s closes it for 25 s", z[1] == true and z[2] == 2 and z[3] == 5.0 and z[4] == 20 and z[5] == 25)
check("doctrine, gait and faction temperaments on", calls.ConfigureDoctrine[1] == true and calls.ConfigureGait[1] == true and calls.ConfigureGait[2] == 8
    and calls.ConfigureTemperaments[1] == true)
check("the maimed and rescuers are left out by default", calls.ConfigureWounded[1] == true)
check("melee sprint: on, from 6 m", calls.ConfigureMelee[1] == true and calls.ConfigureMelee[2] == 6.0)
check("evasive approach: sidestep on, rest 2.5 s, curve on", calls.ConfigureEvade[1] == true and calls.ConfigureEvade[2] == 2.5 and calls.ConfigureEvade[3] == true)
local dg = calls.ConfigureDodge
check("dodge when aimed at: standing too, gap 0.35 s, react 0.25 s, hops x0.3, strafes x0.6", dg and dg[1] == true and dg[2] == 0.35 and dg[3] == 0.25
    and dg[4] == 0.3 and dg[5] == 0.6)
local av = calls.ConfigureAvoid
local mv = calls.ConfigureMoves
local bl = calls.ConfigureBlind
local sk = calls.ConfigureStrike
local ex = calls.ConfigureExpose
local wv = calls.ConfigureWeave
local jg, sn = calls.ConfigureJiggle, calls.ConfigureSnap
local pk = calls.ConfigurePeeks
check("peeks: feint 35 % shown 0.3 s, cross 40 %, two at once 50 % 40 deg, flash first 50 % every 20 s, 1 s lead",
    pk and pk[1] == true and pk[2] == 0.35 and pk[3] == 0.3 and pk[4] == true and pk[5] == 0.4 and pk[6] == true and pk[7] == 0.5
    and pk[8] == 40 and pk[9] == true and pk[10] == 0.5 and pk[11] == 20 and pk[12] == 1.0)
check("micro-strafing: OFF by default (2026-12-05), 4 at once, after 1 s still, steps 0.6-1.6 m, pauses 0.3-1.0 s", jg and jg[1] == false and jg[2] == 4 and jg[3] == 1.0
    and jg[4] == 0.6 and jg[5] == 1.6 and jg[6] == 0.3 and jg[7] == 1.0)
check("snappier peeks: on, x2 for 0.4 s", sn and sn[1] == true and sn[2] == 2.0 and sn[3] == 0.4)
local du, dr, dp, db = calls.ConfigureDuel, calls.ConfigureDuelRank, calls.ConfigureDuelPace, calls.ConfigureDuelBehind
check("duel mode: ON in the main profile (stage 1, 2026-12-05 22:00); 25 m, 6 deg (12-06); reaction 0.4 / 0.25 / 0.15 s; runs 4 / 5 / 6; gaps 4 / 3.5 / 3 s; bursts x1.2 / 1.3 / 1.4; Sandevistan x3; game share 0.35; behind 0.25 / 0.1; fire before the next dodge 0.6 s, stand 0.3 s (main stage 2); Much Better AI held 6 s for duellists; help and lunge on",
    du and dr and dp and db and du[1] == true and du[2] == 25 and du[3] == 6.0 and du[4] == 0.35 and du[5] == 3.0 and du[6] == true and du[7] == true
    and dr[1] == 0.4 and dr[2] == 0.25 and dr[3] == 0.15 and dr[4] == 4 and dr[5] == 5 and dr[6] == 6
    and dp[1] == 4.0 and dp[2] == 3.5 and dp[3] == 3.0 and dp[4] == 1.2 and dp[5] == 1.3 and dp[6] == 1.4 and db[1] == 0.25 and db[2] == 0.1 and db[3] == 0.6 and db[4] == 0.3 and db[5] == 6)
local dm = calls.ConfigureDuelMove
check("duel moves (23:00): strafe legs on after 0.6 s, strafe timers x0.4, snap dodges on - her shot 0.35 / 0.65 / 1.0, a hit 0.5 / 1.0, within 8 deg; log on",
    dm and dm[1] == true and dm[2] == 0.6 and dm[3] == 0.4 and dm[4] == true and dm[5] == 0.35 and dm[6] == 0.65 and dm[7] == 1.0
    and dm[8] == 0.5 and dm[9] == 1.0 and dm[10] == 8 and dm[11] == true, dm and table.concat({ tostring(dm[1]), tostring(dm[2]), tostring(dm[3]) }, " ") or "not called")
local dr2 = calls.ConfigureDuelReach
check("duel reach (12-06): enemies that fired at her within 35 m / 3 s duel, aim never narrower than 1 m, a duel lasts 8 s without a line, ends past 45 m",
    dr2 and dr2[1] == true and dr2[2] == 35 and dr2[3] == 3.0 and dr2[4] == 1.0 and dr2[5] == 8.0 and dr2[6] == 45, dr2 and tostring(dr2[1]) or "not called")
local dc = calls.ConfigureDuelCommit
check("duel items 6 + 9 (12-06): commit-rush on, others 40 %, rest 5 s; two-on-one on, 2 teammates x1.5 for 0.8 s, every 1.5 s",
    dc and dc[1] == true and dc[2] == 0.4 and dc[3] == 5.0 and dc[4] == true and dc[5] == 2 and dc[6] == 1.5 and dc[7] == 0.8 and dc[8] == 1.5, dc and tostring(dc[1]) or "not called")
local pu = calls.ConfigurePursuit
check("pursuit (12-06 02:22): log on, duel kept 8 s / 70 m while she relocates, fire at the mover on, regulars snap 50 %, a move from 3 m/s, logged from 6 m",
    pu and pu[1] == true and pu[2] == true and pu[3] == 8.0 and pu[4] == 70 and pu[5] == true and pu[6] == 0.5 and pu[7] == 3.0 and pu[8] == 6, pu and tostring(pu[1]) or "not called")
local pm = calls.ConfigurePursuitMove
check("pursuit 10b (12-06 02:55): tail on, 2 at once, lead 0.5 s, legs 0.8 s, windows 0.8 s, other elites 50 %; cut-off on, 1 per move, 2 s ahead, from 30 m",
    pm and pm[1] == true and pm[2] == 2 and pm[3] == 0.5 and pm[4] == 0.8 and pm[5] == 0.8 and pm[6] == 0.5 and pm[7] == true and pm[8] == 1 and pm[9] == 2.0 and pm[10] == 30, pm and tostring(pm[1]) or "not called")
local pv = calls.ConfigurePursuitUp
check("pursuit 10c (12-07): move up on, 3 per move, from 25 m, bounds up to 10 m, stop under her aim within 20 deg; arrival push on, after 8 m, hold x0.4 / x0.6 / x1.0",
    pv and pv[1] == true and pv[2] == 3 and pv[3] == 25 and pv[4] == 10 and pv[5] == 20 and pv[6] == true and pv[7] == 8 and pv[8] == 0.4 and pv[9] == 0.6 and pv[10] == 1.0 and pv[11] == nil, pv and tostring(pv[1]) or "not called")
local pb = calls.ConfigurePursuitBlink
check("pursuit blink (12-06 03:10): on, Kerenzikov too, 3 chasers, 6 s rest after a chain, flees after 2.5 s, 4 m aside, +-3 m, from 12 m, half to her aim, squad gives up ~60 s",
    pb and pb[1] == true and pb[2] == true and pb[3] == 3 and pb[4] == 6.0 and pb[5] == 2.5 and pb[6] == 4.0 and pb[7] == 3.0 and pb[8] == 12 and pb[9] == 0.5 and pb[10] == 60 and pb[11] == nil, pb and tostring(pb[1]) or "not called")
local pc = calls.ConfigurePursuitChain
check("blink chains (03:20): 3-4 / 5-10 / 20-40 blinks in a row, 0.4 s between; paused up to 30 s while she fights; 1.5 s to fire after a landing (16:15 / 16:40); lands 0.8 s ahead of her (16:30); every teleport within 20 deg of her view (19:20; 35 until 12-07)", pc and pc[1] == 4 and pc[2] == 10 and pc[3] == 40 and pc[4] == 0.4 and pc[5] == 30 and pc[6] == 1.5 and pc[7] == 0.8 and pc[8] == 20 and pc[9] == nil, pc and tostring(pc[1]) or "not called")
local lk = calls.ConfigureLook or {}
check("how teleports look (19:50): 12 values - vanish everything, appear glitch + flash, trail everything, 0.7 s / 0.5 s, dash in from 7 m at x2.5, path drawn, flash step too, trail on every fast enemy, afterimage every 0.15 s",
    #lk == 12 and lk[1] == 4 and lk[2] == 2 and lk[3] == 5 and lk[4] == 0.7 and lk[5] == 0.5 and lk[6] == true and lk[7] == 7.0 and lk[8] == 2.5 and lk[9] == true and lk[10] == true and lk[11] == true and lk[12] == 0.15,
    table.concat((function() local o = {} for i = 1, 12 do o[i] = tostring(lk[i]) end return o end)(), " "))
local lb = calls.ConfigureLookBody
check("how teleports look, second call (20:40): Blackwall glitch on the body, Blackwall impact in the world, Sandevistan Addons' ghosts on, ESDE's ghost off (the player prefers Sandevistan Addons), body glitch through a trail, every fast move of a Sandevistan owner from 7 m/s (12-07)",
    lb and lb[1] == 1 and lb[2] == 0 and lb[3] == true and lb[4] == false and lb[5] == true and lb[6] == true and lb[7] == 7.0 and lb[8] == nil, lb and tostring(lb[1]) or "not called")
local qu = calls.ConfigureQuiet
-- (2026-12-13) the focus-whoosh mute moved to NGO - personal: four values now
check("V's side: ignored-enemy log on, Deadeye freeze guard on; tough-enemy log on after 6 hits (12-06 18:40); no focus-whoosh value (moved to NGO - personal 12-13)", qu and qu[1] == true and qu[2] == true and qu[3] == true and qu[4] == 6 and qu[5] == nil, qu and tostring(qu[1]) or "not called")
local ru = calls.ConfigureRush
-- (2026-12-06 19:00) Cyber Enemies' chrome (Chrome.reds): 12 values, all on, 60 m, 100 %
local chr = calls.ConfigureChrome or {}
check("chrome: 12 values, on by default (flash, radar, AWACS, threat, bosses; 60 m, 100 %; camo, snap, radar chase, log)", #chr == 12 and chr[1] == true and chr[2] == true and chr[3] == true
    and chr[4] == true and chr[5] == true and chr[6] == true and chr[7] == 60 and chr[8] == 100 and chr[9] == true and chr[10] == true and chr[11] == true and chr[12] == true,
    table.concat((function() local o = {} for i = 1, 12 do o[i] = tostring(chr[i]) end return o end)(), " "))
check("brawler rush: on in both profiles, 4-30 m, lets go at 2.5 m, half the brawlers, Animals x1.25, rest 3 s, zig-zag on",
    ru and ru[1] == true and ru[2] == 4.0 and ru[3] == 30 and ru[4] == 2.5 and ru[5] == 0.5 and ru[6] == 1.25 and ru[7] == 3.0 and ru[8] == true)
-- (2026-12-05 18:45) a call of 21 parameters from Lua killed the game: no call to the scripts may carry more than 12
do
    local src = assert(io.open(MOD, "r")):read("a")
    local worst, name = 0, ""
    for fn, args in src:gmatch("sys:(Configure%w+)(%b())") do
        local n = select(2, args:gsub(",", ",")) + 1
        if n > worst then worst, name = n, fn end
    end
    check("no settings call to the scripts carries more than 12 parameters", worst <= 12, name .. " " .. worst)
end
check("dash and fire: on, 70 %, about 4 s, 2 at once, rest 8 s", wv and wv[1] == true and wv[2] == 0.7 and wv[3] == 4.0 and wv[4] == 2 and wv[5] == 8)
check("no open ground under fire: on, V shooting for 3 s, 1 s grace, rest 4 s, 3 at once", ex and ex[1] == true and ex[2] == 3.0 and ex[3] == 1.0
    and ex[4] == 4 and ex[5] == 3)
check("hit and run: on, rest 12 s, gap 5 s, out 0.9 s, Sandevistan x4, Kerenzikov too", sk and sk[1] == true and sk[2] == 12 and sk[3] == 5
    and sk[4] == 0.9 and sk[5] == 4.0 and sk[6] == true)
check("behind V: on, rest 14 s, gap 4 s, 2 at once, 70 deg, Sandevistan x4, Kerenzikov and dash too", bl and bl[1] == true and bl[2] == 14 and bl[3] == 4
    and bl[4] == 2 and bl[5] == 70 and bl[6] == 4.0 and bl[7] == true and bl[8] == true)
check("sprint more: 70 % of moves without a line of fire sprint, 90 % of the ring moves run", mv and mv[1] == 0.7 and mv[2] == 0.9)
check("in-place avoids (Kerenzikov and running Sandevistan): on, rest 1.5 s, chance 0.5", av and av[1] == true and av[2] == 1.5 and av[3] == 0.5 and av[4] == nil)
local gr, fl, rl, ci = calls.ConfigureGrenade, calls.ConfigureFlank, calls.ConfigureReload, calls.ConfigureCheckIn
check("breach grenade: on, wait 6 s, rest 25 s", gr[1] == true and gr[2] == 6.0 and gr[3] == 25)
check("different doors: on, 8 m, 100 degrees, 7 s, 60 m", fl[1] == true and fl[2] == 8 and fl[3] == 100 and fl[4] == 7 and fl[5] == 60)
check("reload discipline: on, below 0.8, rest 3 s", rl[1] == true and rl[2] == 0.8 and rl[3] == 3.0)
check("missing check-ins: on, 150 s, warning on 30 s before, rest 120 s", ci[1] == true and ci[2] == 150 and ci[3] == true and ci[4] == 30 and ci[5] == 120)

print("--- 2. the same defaults as the scripts start with (Breach.reds: Defaults) ---")
do
    local src = readAll(BREACH)
    local function def(name) return src:match("this%." .. name .. " = ([%w%.]+);") end
    local pairs_ = { { "minFighters", b[2] }, { "holdSeconds", b[3] }, { "unseenSeconds", b[4] }, { "cooldown", b[5] }, { "breachers", b[6] }, { "breachersBig", b[7] },
        { "officerCooldown", o[2] }, { "officerExtra", o[3] }, { "officerShock", o[4] }, { "leaderless", o[5] }, { "leaderlessCooldown", o[6] },
        { "punishPushers", p[5] }, { "punishRange", p[6] }, { "punishSeconds", p[7] }, { "punishCooldown", p[8] },
        { "zoneDeaths", z[2] }, { "zoneRadius", z[3] }, { "zoneWindow", z[4] }, { "zoneLock", z[5] }, { "gaitNear", calls.ConfigureGait[2] },
        { "unseenShare", b[8] }, { "commitHealth", rs[2] }, { "commitCooldown", rs[3] }, { "fallbackLeft", rs[5] }, { "fallbackFrom", rs[6] },
        { "grenadeWait", gr[2] }, { "grenadeRest", gr[3] }, { "flankRadius", fl[2] }, { "flankAngle", fl[3] }, { "flankSeconds", fl[4] }, { "flankMaxPath", fl[5] },
        { "meleeFrom", calls.ConfigureMelee[2] }, { "evadeRest", calls.ConfigureEvade[2] }, { "evadeGap", dg[2] }, { "evadeReact", dg[3] }, { "hopScale", dg[4] }, { "strafeScale", dg[5] }, { "avoidActiveRest", av[2] }, { "gaitBlindSprint", mv[1] }, { "blindRest", bl[2] }, { "strikeRest", sk[2] }, { "exposeQuiet", ex[2] }, { "weaveChance", wv[2] }, { "jiggleMax", jg[2] }, { "jiggleIdle", jg[3] }, { "jiggleMinStep", jg[4] }, { "jiggleMaxStep", jg[5] },
        { "jigglePauseMin", jg[6] }, { "feintChance", pk[2] }, { "feintShow", pk[3] }, { "crossChance", pk[5] }, { "pairChance", pk[7] }, { "pairAngle", pk[8] }, { "peekFlashChance", pk[10] }, { "peekFlashRest", pk[11] }, { "peekFlashLead", pk[12] }, { "jigglePauseMax", jg[7] }, { "snapSpeed", sn[2] }, { "snapTime", sn[3] }, { "weaveTime", wv[3] }, { "weaveMax", wv[4] }, { "weaveRest", wv[5] }, { "exposeGrace", ex[3] }, { "exposeRest", ex[4] }, { "exposeMax", ex[5] }, { "strikeGap", sk[3] }, { "strikeHold", sk[4] }, { "strikeSpeed", sk[5] }, { "blindGap", bl[3] }, { "blindMax", bl[4] }, { "blindAngle", bl[5] }, { "blindSandySpeed", bl[6] }, { "gaitRingRun", mv[2] }, { "reloadBelow", rl[2] }, { "reloadRest", rl[3] }, { "checkSeconds", ci[2] }, { "checkWarnAt", ci[4] }, { "checkRest", ci[5] } }
    local off = {}
    for _, pr in ipairs(pairs_) do
        if tonumber(def(pr[1])) ~= pr[2] then off[#off + 1] = pr[1] .. " " .. tostring(def(pr[1])) .. " vs " .. tostring(pr[2]) end
    end
    check("every number in the menu's defaults equals the script's own default", #off == 0, table.concat(off, "; "))
end

print("--- 3. the menu ---")
-- (2026-12-13, settings declutter) a short main page; every other number behind "Show advanced settings" (Advanced
-- subcategories + Debug at the bottom, added and taken away live)
do
    local VALUE = { addSwitch = true, addRangeInt = true, addRangeFloat = true, addSelectorString = true }
    local function scan(from)
        local subs, switches, values = {}, {}, 0
        for i = from or 1, #menu do
            local m = menu[i]
            if m.kind == "addSubcategory" then subs[#subs + 1] = m.path end
            if m.kind == "addSwitch" then switches[m.label] = true end
            if VALUE[m.kind] then values = values + 1 end
        end
        return subs, switches, values
    end
    local subs, switches, values = scan()
    local MAIN = { "general", "squad", "melee", "evade", "technique", "duel", "pursuit", "look", "chrome" }
    local okMain = #subs == #MAIN
    for i, k in ipairs(MAIN) do okMain = okMain and subs[i] == "/enemytactics/" .. k end
    check("main page: nine subcategories, General first, nothing advanced shown by default", okMain, table.concat(subs, ", "))
    check("main page: 45 settings + the advanced switch", values == 46, values)
    check("main page: every module switch is there", switches["Breach"] and switches["Flank breaches"] and switches["Duel mode"]
        and switches["Blink after her when she flees"] and switches["Cyber Enemies' abilities on more enemies"] and switches["Show advanced settings"])
    local before = #menu
    handlers["Show advanced settings"](true)
    local asubs, aswitches, avalues = scan(before + 1)
    check("advanced on: 27 subcategories added at the bottom, Debug last", #asubs == 27 and asubs[1] == "/enemytactics/advbreach"
        and asubs[26] == "/enemytactics/advexperimental" and asubs[27] == "/enemytactics/debug", table.concat(asubs, ", "))
    check("advanced on: every other setting is there (218 advanced + 9 debug), so all 272 settings are reachable", avalues == 227 and values + avalues == 273, avalues)
    for k in pairs(aswitches) do switches[k] = true end
    check("faction temperaments have their switch again", switches["Temperaments by faction"] == true)
    for _, label in ipairs({ "Breach", "Officers matter", "Faction doctrine", "Punish pushes", "Kill-zone memory", "Gait mix",
        "Commit when V is badly hurt", "Fall back when nearly wiped", "Reading V's playstyle", "Cloaked: nobody is sent", "Time slowed: nobody is sent",
        "Netrunner: get to the hacker", "Marksman: close the distance", "Close-quarters: do not run onto it", "Leave the maimed and rescuers out", "Breach grenade", "Flank breaches", "Reload discipline",
        "Missing check-ins", "Warn on screen", "Melee enemies sprint to close", "Sidestep under the crosshair", "Curved approach",
        "Leave other mods' own squads alone", "Only order enemies whose fight is with V", "Duel mode", "Melee lunge", "Teammates help", "No idle stand: strafe legs", "Snap dodges on her shot and on a hit", "Log every duel", "Commit-rush on her busy moments", "Two on one: teammates fire when her aim settles", "Enemies that fire at her duel",
        "Keep the duel while she relocates", "Fire at the mover", "Log her relocations", "Tail her when she gets away", "Cut her off", "Blink after her when she flees",
        "Micro-strafing", "Freeze guard: Deadeye loop", "Write tactics_log.txt" }) do
        check("a switch for: " .. label, switches[label] == true)
    end
    -- off: taken away, last first; on again: back
    local removed = {}
    local mark = #menu
    handlers["Show advanced settings"](false)
    for i = mark + 1, #menu do if menu[i].kind == "removeSubcategory" then removed[#removed + 1] = menu[i].path end end
    check("advanced off: the 27 taken away, Debug first", #removed == 27 and removed[1] == "/enemytactics/debug" and removed[27] == "/enemytactics/advbreach", #removed)
    mark = #menu
    handlers["Show advanced settings"](true)
    local again = scan(mark + 1)
    check("advanced on again: added again", #again == 27)
end

print("--- 4. a changed setting reaches the scripts at once; nothing is sent every frame ---")
do
    local before = #order
    for _ = 1, 10 do ev.onUpdate(0.1) end                    -- 1 s: nothing due
    check("not every frame", #order == before)
    handlers["Kill-zone memory"](false)                      -- the user switches the module off
    ev.onUpdate(0.016)
    check("switching a module off arrives on the next frame", calls.ConfigureKillZone[1] == false and #order == before + 44)
    handlers["Leave the maimed and rescuers out"](false)
    ev.onUpdate(0.016)
    check("the wounded switch too", calls.ConfigureWounded[1] == false)
    handlers["Temperaments by faction"](false)
    ev.onUpdate(0.016)
    check("faction temperaments: switching off arrives", calls.ConfigureTemperaments[1] == false)
    handlers["Missing check-ins"](false); handlers["A guard is missed after (s)"](300)
    ev.onUpdate(0.016)
    check("check-ins: switch and number arrive", calls.ConfigureCheckIn[1] == false and calls.ConfigureCheckIn[2] == 300)
    handlers["Enemies that rush"](4)
    ev.onUpdate(0.016)
    check("a number too", calls.ConfigurePunish[5] == 4)
end

print("--- 5. the log ---")
do
    os.remove("tactics_log.txt")   -- (the fade setting line of the first frame; checked in part 1)
    for _ = 1, 25 do ev.onUpdate(0.1) end
    local f = io.open("tactics_log.txt", "r"); local early = f and f:read("a") or ""; if f then f:close() end
    events, last = 3, "kill zone: 2 went down within 5 m of each other - that approach is closed for 25 s"
    for _ = 1, 50 do ev.onUpdate(0.1) end
    f = io.open("tactics_log.txt", "r"); local text = f and f:read("a") or ""; if f then f:close() end
    local lines = 0 for _ in text:gmatch("[^\n]+") do lines = lines + 1 end
    check("events from before the load are not logged", early == "")
    check("a new event is logged once, with the gait count", lines == 1 and text:find("kill zone: 2 went down", 1, true) ~= nil
        and text:find("gait: walk 4 / run 5 / sprint 2", 1, true) ~= nil, text)
    -- the status line: in a fight, every 20 s, only when it has changed
    status = "5 fighting (3 see V), 2 could be sent, drilled, posture standard, officer alive | seconds without a breach because: resting 0, squad too small 0, nobody to send 0, officer just fell 0, V keeps moving 12, too many see V 30, fell back 0, V cloaked or time slowed 0, faction waits for a blinded V 0"
    for _ = 1, 450 do ev.onUpdate(0.1) end                    -- 45 s
    f = io.open("tactics_log.txt", "r"); local withStatus = f and f:read("a") or ""; if f then f:close() end
    local statusLines = 0 for l in withStatus:gmatch("[^\n]+") do if l:find("  status  ", 1, true) then statusLines = statusLines + 1 end end
    check("status line written once while it stays the same", statusLines == 1 and withStatus:find("too many see V 30", 1, true) ~= nil, statusLines)
    status = ""                                               -- out of the fight: nothing
    for _ = 1, 250 do ev.onUpdate(0.1) end
    f = io.open("tactics_log.txt", "r"); text = f and f:read("a") or ""; if f then f:close() end
    check("no status line out of a fight", text == withStatus)
    -- two events between two looks: both are written, in order, the gait count on the last
    texts = { [4] = "grenade: not thrown in 4 s (the order was being carried out) - they go in without", [5] = "breach: V held one spot unseen: 2 of 3" }
    events, last = 5, texts[5]
    for _ = 1, 30 do ev.onUpdate(0.1) end
    f = io.open("tactics_log.txt", "r"); local both = f and f:read("a") or ""; if f then f:close() end
    local a, b = both:find("  4  grenade: not thrown in 4 s", 1, true), both:find("  5  breach: V held one spot unseen: 2 of 3 | gait:", 1, true)
    check("two events in one moment: both logged, in order", a ~= nil and b ~= nil and a < b, both:sub(-300))
    text = both
    texts = nil
    handlers["Write tactics_log.txt"](false)
    events, last = 6, "punish: V reloaded - 2 rushed"
    for _ = 1, 30 do ev.onUpdate(0.1) end
    f = io.open("tactics_log.txt", "r"); local after = f and f:read("a") or ""; if f then f:close() end
    check("log switched off: nothing more is written", after == text)
end

print("--- 6. scripts not loaded ---")
do
    haveScripts = false
    printed = {}
    print = function(s) printed[#printed + 1] = tostring(s) end
    for _ = 1, 30 do ev.onUpdate(0.1) end
    print = realPrint
    check("says so once, no error", anyLine("scripts not loaded") and #printed == 1, table.concat(printed, " | "))
end

print("--- 19. fade in fights across a reload of the mods (review 2026-12-02) ---")
do
    -- a json that gives back what it was given (config.json and fade_original.json)
    local store, n = {}, 0
    json = { encode = function(v) n = n + 1; local k = "T" .. n; store[k] = v; return k end,
             decode = function(s) if store[s] == nil then error("not ours") end return store[s] end }
    os.remove("config.json"); os.remove("fade_original.json")
    local D, P = "TargetTracking.DefaultPreset_inline0", "TargetTracking.PreventionUnitPreset_inline0"
    flats[D .. ".duration"], flats[D .. ".accuracyDropCooldown"], flats[P .. ".duration"], flats[P .. ".accuracyDropCooldown"] = 30, 30, 30, 30
    local saved = print
    print = function() end
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    local first = flats[D .. ".duration"] == 5 and flats[D .. ".accuracyDropCooldown"] == 0
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)        -- "Reload all mods": the data still holds our 5 s
    handlers["Fade in fights: V counts as lost after (s)"](0); ev.onUpdate(0.016)
    print = saved
    check("fade: 5 s on start", first)
    check("fade: after a reload, 0 gives back the mods' own 30 s + 30 s hold (not our 5 s)", flats[D .. ".duration"] == 30
        and flats[D .. ".accuracyDropCooldown"] == 30 and flats[P .. ".duration"] == 30 and flats[P .. ".accuracyDropCooldown"] == 30,
        tostring(flats[D .. ".duration"]) .. " / " .. tostring(flats[D .. ".accuracyDropCooldown"]))
    -- a new game start: the mods may have set other values; those are the originals now
    flats[D .. ".duration"], flats[D .. ".accuracyDropCooldown"], flats[P .. ".duration"], flats[P .. ".accuracyDropCooldown"] = 20, 10, 20, 10
    print = function() end
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)        -- the slider is at 0 (saved): as the mods set it
    handlers["Fade in fights: V counts as lost after (s)"](5); ev.onUpdate(0.016)
    handlers["Fade in fights: V counts as lost after (s)"](0); ev.onUpdate(0.016)
    print = saved
    check("fade: a new start takes the mods' current values as the originals", flats[D .. ".duration"] == 20 and flats[D .. ".accuracyDropCooldown"] == 10,
        tostring(flats[D .. ".duration"]) .. " / " .. tostring(flats[D .. ".accuracyDropCooldown"]))
    os.remove("fade_original.json")
end

print("--- 20. Combat Evolved test profile (2026-12-04) ---")
do
    haveScripts = true
    local function write(path, t) local f = assert(io.open(path, "w")); f:write(json.encode(t)); f:close() end
    os.remove("config.json"); os.remove("config_ce_profile.json"); os.remove("tactics_log.txt")
    write("config.json", { breach = true, breachSquad = 3, hopScale = 0.3, memoryFade = 5.0 })
    local mainSaved = readAll("config.json")
    local f = assert(io.open("combat_evolved_profile.txt", "w")); f:write("x"); f:close()
    local saved = print
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    local b, d, a = calls.ConfigureBreach or {}, calls.ConfigureDodge or {}, calls.ConfigureAvoid or {}
    check("profile: modules start off, the player's numbers kept", b[1] == false and b[2] == 3, tostring(b[1]) .. " / " .. tostring(b[2]))
    check("profile: hop / strafe timing x1, avoid gate open", d[4] == 1.0 and d[5] == 1.0 and a[2] == 0.0 and a[3] == 1.0,
        table.concat({ tostring(d[4]), tostring(d[5]), tostring(a[2]), tostring(a[3]) }, " / "))
    check("profile: temperaments and micro-strafing off", (calls.ConfigureTemperaments or {})[1] == false and (calls.ConfigureJiggle or {})[1] == false)
    local g = io.open("config_ce_profile.json", "r")
    check("profile: own settings file written, config.json untouched", g ~= nil and readAll("config.json") == mainSaved)
    if g then g:close() end
    local log = io.open("tactics_log.txt", "r"); local text = log and log:read("a") or ""; if log then log:close() end
    check("profile: says so in tactics_log.txt", text:find("Combat Evolved test profile", 1, true) ~= nil)
    -- a module switched on there stays on at the next start
    write("config_ce_profile.json", { breach = true, breachSquad = 3 })
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    check("profile: its own file wins on later starts", (calls.ConfigureBreach or {})[1] == true)
    -- back in the main profile: config.json as before
    os.remove("combat_evolved_profile.txt")
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    local m, md = calls.ConfigureBreach or {}, calls.ConfigureDodge or {}
    check("main profile: config.json read again (hop timing 0.3)", m[1] == true and m[2] == 3 and md[4] == 0.3, tostring(md[4]))
    -- (2026-12-05 22:00) main stage 1: a config.json saved before it gets duel mode on, once; the player's later "off" stays
    local ms = json.decode(readAll("config.json"))
    check("main stages 1-4: duel mode on, fire wait 0.6 s, stand 0.3 s, Streets of Night City's squads take our orders, teleports within 20 deg + the Sandevistan look on every fast move (12-07) - once over an old config.json, and saved", (calls.ConfigureDuel or {})[1] == true
        and ms.mainStage == 4 and ms.teleportView == 20 and ms.lookFast == true and ms.foreignSquads == false and (calls.ConfigureOrders or {})[2] == false and ms.duel == true and ms.duelFireWait == 0.6 and ms.duelStand == 0.3 and (calls.ConfigureDuelBehind or {})[3] == 0.6)
    ms.duel = false
    ms.duelFireWait = 1.0
    write("config.json", ms)
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    check("main stages: the player's later changes stay (duel off, fire wait 1.0 s)", (calls.ConfigureDuel or {})[1] == false and (calls.ConfigureDuelBehind or {})[3] == 1.0)
    -- (22:40) a config.json saved at stage 1 gets only stage 2: the fire wait, not the duel switch back on
    ms.mainStage = 1
    ms.duelFireWait = 1.5
    write("config.json", ms)
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    check("main stage 2 over a stage-1 config.json: fire wait 0.6 s, the player's duel 'off' kept", (calls.ConfigureDuel or {})[1] == false and (calls.ConfigureDuelBehind or {})[3] == 0.6)
    mainSaved = readAll("config.json")
    os.remove("config_ce_profile.json")
    -- (2026-12-05) the Combat Evolved patch's policy: a newer stage is applied once, a later change of the player's stays
    local function start()
        print = function() end
        calls = {}
        dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
        print = saved
    end
    write("combat_evolved_profile.json", { stage = 1, on = { "jiggle", "strike", "notASetting" }, off = { "breach" }, set = { avoidChance = 0.5 } })
    f = assert(io.open("combat_evolved_profile.txt", "w")); f:write("x"); f:close()
    os.remove("tactics_log.txt")
    start()
    check("patch policy: first start switches its modules on", (calls.ConfigureJiggle or {})[1] == true and (calls.ConfigureBreach or {})[1] == false
        and (calls.ConfigureAvoid or {})[3] == 0.5, tostring((calls.ConfigureJiggle or {})[1]) .. " / " .. tostring((calls.ConfigureAvoid or {})[3]))
    check("patch policy: modules it does not name stay off", (calls.ConfigureTemperaments or {})[1] == false)
    log = io.open("tactics_log.txt", "r"); text = log and log:read("a") or ""; if log then log:close() end
    check("patch policy: the stage is logged", text:find("patch stage 1 applied", 1, true) ~= nil and text:find("jiggle strike", 1, true) ~= nil)
    local saved1 = json.decode(readAll("config_ce_profile.json"))
    check("patch policy: the stage is saved", saved1.ceStage == 1, tostring(saved1.ceStage))
    saved1.jiggle = false
    write("config_ce_profile.json", saved1)
    start()
    check("patch policy: the player's later change stays", (calls.ConfigureJiggle or {})[1] == false)
    write("combat_evolved_profile.json", { stage = 2, on = { "jiggle" } })
    start()
    check("patch policy: a newer stage applies again", (calls.ConfigureJiggle or {})[1] == true)
    -- (2026-12-05) the policy the patch really ships: stage 2 switches micro-strafing off over a stage-1 config
    local shipped = assert(io.open(PKG .. [[\..\_retired\Local Fixes - Combat Evolved patch\bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\combat_evolved_profile.json]], "r"))
    local real = shipped:read("a"); shipped:close()
    -- the test's json is a stand-in (encode stores a table under a key): read the shipped file's stage and lists by pattern
    local function list(name)
        local out = {}
        for k in (real:match('"' .. name .. '"%s*:%s*%[(.-)%]') or ""):gmatch('"([%w_]+)"') do out[#out + 1] = k end
        return out
    end
    write("combat_evolved_profile.json", { stage = tonumber(real:match('"stage"%s*:%s*(%d+)')), on = list("on"), off = list("off") })
    local s1 = json.decode(readAll("config_ce_profile.json")); s1.ceStage = 1; s1.jiggle = true; s1.strike = true
    write("config_ce_profile.json", s1)
    start()
    local s2 = json.decode(readAll("config_ce_profile.json"))
    check("shipped policy: micro-strafing off (stage 2), duel mode on (stage 3), brawler rush on (stage 4), hit and run kept", (calls.ConfigureJiggle or {})[1] == false
        and s2.ceStage == 4 and s2.jiggle == false and s2.strike == true and s2.duel == true and (calls.ConfigureDuel or {})[1] == true
        and s2.rush == true and (calls.ConfigureRush or {})[1] == true, tostring((calls.ConfigureJiggle or {})[1]) .. " / " .. tostring(s2.ceStage))
    os.remove("combat_evolved_profile.json"); os.remove("combat_evolved_profile.txt"); os.remove("config_ce_profile.json")
    check("main profile: config.json untouched by the patch policy", readAll("config.json") == mainSaved)
end

print("--- 21. a fresh install gets the main profile's stage values as defaults (2026-12-13) ---")
do
    haveScripts = true
    local saved = print
    os.remove("config.json"); os.remove("config_ce_profile.json"); os.remove("combat_evolved_profile.txt"); os.remove("tactics_log.txt")
    print = function() end
    calls = {}
    dofile(MOD); ev.onInit(); ev.onUpdate(0.016)
    print = saved
    check("fresh install: duel on, fire wait 0.6 s, stand 0.3 s, Streets of Night City's squads take our orders, teleports within 20 deg, the Sandevistan look on fast moves",
        (calls.ConfigureDuel or {})[1] == true and (calls.ConfigureDuelBehind or {})[3] == 0.6 and (calls.ConfigureDuelBehind or {})[4] == 0.3
        and (calls.ConfigureOrders or {})[2] == false and (calls.ConfigurePursuitChain or {})[8] == 20 and (calls.ConfigureLookBody or {})[6] == true)
end

os.remove("config.json"); os.remove("tactics_log.txt")
print(string.format("\n%d passed, %d failed", passes, failures))
if failures > 0 then error("test failures: " .. failures) end
