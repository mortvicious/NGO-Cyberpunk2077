-- Offline test for BossFights\init.lua (no game needed): Oda's timers are multiplied from the mods' own values, the
-- switch puts them back, a CET reload does not take our values for the originals, the fight log lines are written.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_boss_fights.lua   -> PASS/FAIL lines, exits 1 on a failure
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local MOD = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\BossFights\init.lua]]
local REDS = PKG .. [[\r6\scripts\LocalFixes_Game25\Bosses.reds]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; io.write("PASS  ", name, "\n")
    else failures = failures + 1; io.write("FAIL  ", name, detail and ("  -- " .. tostring(detail)) or "", "\n") end
end
local function readAll(path) local f = io.open(path, "r"); if not f then return nil end local s = f:read("a"); f:close(); return s end

os.remove("config.json"); os.remove("timers_original.json"); os.remove("boss_log.txt"); os.remove("health_original.json")

-- Oda's timers as Enemies of NC leaves them (dash / charge 15, loops 40 / 30 / 60), the rest vanilla
local function freshFlats()
    local v = { DodgeCooldown = 5, DashBackCooldown = 1.5, AimEscapeCooldown = 5, EmergencyEscapeCooldown = 10,
        ActivateKerenzikovCooldown = 15, CloakCooldown = 15, DashAttackCooldown = 15, DashAttackAmbushCooldown = 7.5,
        ChargeAttackCooldown = 15, LeapAttackCooldown = 15, MeleeAttackCooldown = 3, TurnAttackCooldown = 3,
        SwitchToLoop0Cooldown = 30, SwitchToLoop0CooldownMin = 10, SwitchToLoop0InitCooldown = 20, SwitchToLoop1Cooldown = 40,
        SwitchToLoop1CooldownMin = 30, SwitchToLoop1InitCooldown = 10, SwitchToLoop1InitCooldownMin = 7.5,
        SwitchToLoop2Cooldown = 60, SwitchToLoop2InitCooldown = 60 }
    local t = {}
    for k, d in pairs(v) do t["OdaBoss." .. k .. ".duration"] = d end
    t["Character.Main_boss_oda_stats_inline0.value"] = 3   -- Oda's health multiplier (vanilla, ENC's OdaHP 3)
    return t
end
local flats = freshFlats()
local inPcall = 0
local realPcall = pcall
pcall = function(f, ...) inPcall = inPcall + 1; local r = table.pack(realPcall(f, ...)); inPcall = inPcall - 1; return table.unpack(r, 1, r.n) end
local writesInPcall = 0
TweakDB = { GetFlat = function(_, k) return flats[k] end,
    SetFlat = function(_, k, v) if inPcall > 0 then writesInPcall = writesInPcall + 1 end if flats[k] == nil then return false end flats[k] = v; return true end }

-- a tiny json for the two files (flat tables of numbers / booleans, one level of nesting)
local function enc(t)
    local parts = {}
    for k, v in pairs(t) do
        local s = type(v) == "table" and enc(v) or tostring(v)
        parts[#parts + 1] = string.format("%q:%s", k, s)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end
json = { encode = enc, decode = function(s)
    local src = s:gsub('"([%w_]+)":', '["%1"]='):gsub("%[", "["):gsub("{", "{"):gsub("}", "}")
    local f = load("return " .. src)
    return f()
end }

-- the script side: a boss fight in three looks
local looks = { "", "boss fight: Sandayu Oda (Character.Cyberninja_Oda) - health 100 %, mask on", "", "boss fight over: Sandayu Oda down after 95 s - camo 4" }
local lookN = 0
local sys = { Hooked = function() return true end, Look = function() lookN = lookN + 1; return looks[lookN] or "" end }
-- small bosses (SmallBoss.reds): settings in, log lines out
local smallCalls, smallLines = {}, { "small boss: arasaka_ninja_fmelee3_mantis_ma_elite - health 950 -> 450 (now at 100 %), hit cap 5.0 % -> off\nboss kept: Cyberninja_Oda (a boss with its own fight)" }
local small = { Configure = function(_, on, health, capOff) smallCalls[#smallCalls + 1] = { on, health, capOff } end,
    Take = function() return table.remove(smallLines, 1) or "" end }
Game = { GetScriptableSystemsContainer = function() return { Get = function(_, n)
    if n == "LFBossWatch" then return sys end
    if n == "LFSmallBoss" then return small end
    return nil end } end }
local menu, handlers, handlerPath, removed = {}, {}, {}, {}
-- Native Settings: a subcategory taken away takes its options with it
local NS = setmetatable({ pathExists = function() return false end,
    removeSubcategory = function(path)
        removed[#removed + 1] = path
        for label, p in pairs(handlerPath) do if p == path then handlers[label] = nil; handlerPath[label] = nil end end
    end }, { __index = function(_, kind)
    return function(path, label, ...)
        menu[#menu + 1] = { kind = kind, path = path, label = label }
        local args = { ... }
        if type(args[#args]) == "function" then handlers[label] = args[#args]; handlerPath[label] = path end
    end
end })
GetMod = function(n) if n == "nativeSettings" then return NS end return nil end
local ev = {}
registerForEvent = function(n, f) ev[n] = f end
print = function() end

dofile(MOD)
ev.onInit()
for _ = 1, 5 do ev.onUpdate(0.3) end

local function d(k) return flats["OdaBoss." .. k .. ".duration"] end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.001 end
local function hp() return flats["Character.Main_boss_oda_stats_inline0.value"] end
print = function(s) io.write(tostring(s), "\n") end

check("dodge x0.5 by default: 5 -> 2.5", near(d("DodgeCooldown"), 2.5), d("DodgeCooldown"))
check("Kerenzikov bursts x0.5: 15 -> 7.5", near(d("ActivateKerenzikovCooldown"), 7.5), d("ActivateKerenzikovCooldown"))
check("camo x0.6: 15 -> 9", near(d("CloakCooldown"), 9), d("CloakCooldown"))
check("dash attack from Enemies of NC's 15 (not vanilla 7.5): -> 9", near(d("DashAttackCooldown"), 9), d("DashAttackCooldown"))
check("loop 2 from Enemies of NC's 60: -> 36", near(d("SwitchToLoop2Cooldown"), 36), d("SwitchToLoop2Cooldown"))
check("no TweakDB write inside pcall", writesInPcall == 0, writesInPcall)
check("health x2 by default: 3 -> 6", near(hp(), 6), hp())

local logText = readAll("boss_log.txt") or ""
check("log: the setting line", logText:find("Oda timers sharpened - 21 written, 0 not found", 1, true) ~= nil, logText)
check("log: fight log loaded", logText:find("fight log loaded", 1, true) ~= nil)
check("log: fight start and end lines", logText:find("boss fight: Sandayu Oda", 1, true) ~= nil and logText:find("boss fight over", 1, true) ~= nil)

-- small bosses
for _ = 1, 3 do ev.onUpdate(0.3) end
local last = smallCalls[#smallCalls] or {}
check("small bosses: on, 450, no cap handed to the scripts by default", last[1] == true and last[2] == 450 and math.type(last[2]) == "float" and last[3] == true,
    tostring(last[1]) .. " " .. tostring(last[2]) .. " " .. tostring(last[3]))
logText = readAll("boss_log.txt") or ""
check("small bosses: the scripts' lines reach boss_log.txt, one per line", logText:find("small boss: arasaka_ninja_fmelee3_mantis_ma_elite - health 950 -> 450", 1, true) ~= nil
    and logText:find("\n[^\n]*boss kept: Cyberninja_Oda", 1) ~= nil)

-- the menu
local labels = {}
for _, m in ipairs(menu) do labels[m.label or ""] = m end
check("menu: tab and Oda page", labels["NGO - Boss Fights"] ~= nil and labels["Sandayu Oda (Play It Safe)"] ~= nil)
check("menu: the main page - switch, two sliders, small bosses, the advanced switch", handlers["Sharper Oda"] and handlers["Dodges and escapes x"] and handlers["Dash, charge and leap attacks x"]
    and handlers["Small bosses: soldiers at boss rank"] and handlers["Their health"] and handlers["Show advanced settings"])
check("menu: Advanced and Debug hidden by default", handlers["Health x"] == nil and handlers["Kerenzikov bursts x"] == nil and handlers["Camo vanish x"] == nil
    and handlers["Loop switches: rest x"] == nil and handlers["No cap on damage per hit"] == nil and handlers["Write boss_log.txt"] == nil)
handlers["Show advanced settings"](true)
check("menu: advanced on - health, the three other sliders, the cap and the log switch reachable", handlers["Health x"] and handlers["Kerenzikov bursts x"]
    and handlers["Camo vanish x"] and handlers["Loop switches: rest x"] and handlers["No cap on damage per hit"] and handlers["Write boss_log.txt"])
check("menu: Advanced and Debug at the bottom of the tab", handlerPath["Health x"] == "/bossfights/advoda" and handlerPath["No cap on damage per hit"] == "/bossfights/advsmall"
    and handlerPath["Write boss_log.txt"] == "/bossfights/debug" and menu[#menu].path == "/bossfights/debug")
check("menu: the advanced switch is saved", (readAll("config.json") or ""):find('"showAdvanced":true', 1, true) ~= nil)
handlers["Show advanced settings"](false)
check("menu: advanced off - taken away last first", table.concat(removed, ",") == "/bossfights/debug,/bossfights/advsmall,/bossfights/advoda" and handlers["Health x"] == nil, table.concat(removed, ","))
handlers["Show advanced settings"](true)
check("menu: advanced on again - everything back once", handlers["Health x"] and handlers["Write boss_log.txt"] and #removed == 3)

-- a slider moves: applied at once, from the originals (not from our last value)
handlers["Camo vanish x"](0.4)
ev.onUpdate(0.016)
check("camo slider 0.4: 15 -> 6 (from the original)", near(d("CloakCooldown"), 6), d("CloakCooldown"))
handlers["Health x"](3.0)
ev.onUpdate(0.016)
check("health slider 3: 3 -> 9 (from ENC's value, not ours)", near(hp(), 9), hp())
-- Enemies of NC writes its own value again (its settings changed): that becomes the new base
flats["Character.Main_boss_oda_stats_inline0.value"] = 4
ev.onUpdate(0.5)
check("ENC rewrite: not noticed before 2 s", near(hp(), 4), hp())
for _ = 1, 5 do ev.onUpdate(0.5) end
check("ENC rewrite: 4 x 3 = 12 after the 2 s look", near(hp(), 12), hp())
check("log: the health line", (readAll("boss_log.txt") or ""):find("Enemies of NC changed it", 1, true) ~= nil)
-- the switch off: everything back
handlers["Sharper Oda"](false)
ev.onUpdate(0.016)
check("off: dodge back to 5", near(d("DodgeCooldown"), 5), d("DodgeCooldown"))
check("off: dash attack back to Enemies of NC's 15", near(d("DashAttackCooldown"), 15), d("DashAttackCooldown"))
check("off: health back to ENC's 4", near(hp(), 4), hp())
handlers["Sharper Oda"](true)
ev.onUpdate(0.016)
check("menu: small bosses page, switch, health, cap", labels["Small bosses"] ~= nil and handlers["Small bosses: soldiers at boss rank"] and handlers["Their health"] and handlers["No cap on damage per hit"])
handlers["Their health"](500)
ev.onUpdate(0.016)
last = smallCalls[#smallCalls] or {}
check("small bosses: a new health goes to the scripts at once", last[2] == 500, last[2])
handlers["Small bosses: soldiers at boss rank"](false)
ev.onUpdate(0.016)
last = smallCalls[#smallCalls] or {}
check("small bosses: off goes to the scripts", last[1] == false)
handlers["Small bosses: soldiers at boss rank"](true)
handlers["Their health"](450)
ev.onUpdate(0.016)

-- CET "Reload all mods": the data still holds our values; the originals must come from the file
local before = d("DashAttackCooldown")
ev = {}
menu, handlers, handlerPath = {}, {}, {}
dofile(MOD)
ev.onInit()
ev.onUpdate(0.016)
check("reload: dash attack stays 9 (not 9 x 0.6)", near(d("DashAttackCooldown"), 9), tostring(before) .. " -> " .. tostring(d("DashAttackCooldown")))
check("reload: camo 6 kept from the saved slider", near(d("CloakCooldown"), 6), d("CloakCooldown"))
check("reload: health stays 12 (not 12 x 3)", near(hp(), 12), hp())
check("reload: advanced settings shown again from the saved switch", handlers["Health x"] ~= nil and handlerPath["Write boss_log.txt"] == "/bossfights/debug")

-- a new game start (fresh data) with an old originals file: the data no longer holds what we wrote -> fresh originals
flats = freshFlats()
flats["OdaBoss.CloakCooldown.duration"] = 20   -- say Enemies of NC changed it in an update
ev = {}
dofile(MOD)
ev.onInit()
ev.onUpdate(0.016)
check("restart with changed mod data: camo from the new 20 (x0.4 = 8)", near(d("CloakCooldown"), 8), d("CloakCooldown"))
check("restart: health from the fresh 3 (x3 = 9)", near(hp(), 9), hp())

-- the script half: every record name the Lua side writes exists in the game's Oda file (checked against the source)
local reds = readAll(REDS) or ""
check("Bosses.reds: the watcher Lua asks for", reds:find("class LFBossWatch extends ScriptableSystem", 1, true) ~= nil
    and reds:find("public func Look() -> String", 1, true) ~= nil and reds:find("public func Hooked() -> Bool", 1, true) ~= nil)

local small = readAll(REDS:gsub("Bosses%.reds$", "SmallBoss.reds")) or ""
check("SmallBoss.reds: what Lua asks for", small:find("class LFSmallBoss extends ScriptableSystem", 1, true) ~= nil
    and small:find("public func Configure(on: Bool, health: Float, capOff: Bool) -> Void", 1, true) ~= nil and small:find("public func Take() -> String", 1, true) ~= nil)
local list = readAll(REDS:gsub("Bosses%.reds$", "SmallBossList.reds")) or ""
check("SmallBossList.reds: Oda, Smasher, the cyberpsychos are known bosses", list:find('"main_boss_oda"', 1, true) ~= nil and list:find('"Smasher"', 1, true) ~= nil
    and list:find('"ma_cct_dtn_03_cyberpsycho"', 1, true) ~= nil and list:find('"MTC_Psycho_Mantis"', 1, true) ~= nil and list:find('"arasaka_ninja', 1, true) == nil)

io.write(string.format("\n%d passed, %d failed\n", passes, failures))
if failures > 0 then error("FAILED") end
