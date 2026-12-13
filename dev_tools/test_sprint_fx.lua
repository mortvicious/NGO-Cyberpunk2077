-- Offline test for SprintFX\init.lua (no game needed): sprint and burst read from the script half, the held and pulsed
-- screen effects, the camera shake growing through the burst, the warm cast and the vignette growing from a light start,
-- a jump inside a burst not restarting it, a new burst restarting it, everything let go when the sprint ends, hidden in
-- menus, the master switch, the menu, the config, the log, and no game object ever reaching Lua.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_sprint_fx.lua   -> PASS/FAIL lines, exits 1 on a failure
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local DIR = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\SprintFX\]]
local MOD = DIR .. "init.lua"
local REDS = PKG .. [[\r6\scripts\LocalFixes_Game25\SprintFx.reds]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; io.write("PASS  ", name, "\n")
    else failures = failures + 1; io.write("FAIL  ", name, detail and ("  -- " .. tostring(detail)) or "", "\n") end
end
local function readAll(path) local f = io.open(path, "r"); if not f then return nil end local s = f:read("a"); f:close(); return s end

os.remove("config.json"); os.remove("sprintfx_log.txt")
math.randomseed(7)

-- a small json for config.json (one flat table of numbers, booleans and strings)
json = {
    encode = function(t)
        local parts = {}
        for k, v in pairs(t) do
            parts[#parts + 1] = string.format("%q:%s", k, type(v) == "string" and string.format("%q", v) or tostring(v))
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end,
    decode = function(s)
        local src = s:gsub('"([%w_]+)":', '["%1"]=')
        return load("return " .. src)()
    end,
}

-- the game state the mod looks at
local ui = { menu = false }
local GameUIMock = { listeners = {}, ends = {} }
for _, n in ipairs({ "IsDetached", "IsLoading", "IsScene", "IsPhoto", "IsBraindance" }) do GameUIMock[n] = function() return false end end
GameUIMock.IsMenu = function() return ui.menu end
GameUIMock.Listen = function(f) GameUIMock.listeners[#GameUIMock.listeners + 1] = f end
GameUIMock.OnSessionEnd = function(f) GameUIMock.ends[#GameUIMock.ends + 1] = f end
package.preload["GameUI"] = function() return GameUIMock end

-- the script half: State() as the test sets it, calls recorded; every return is a number, a string or a boolean
local game = { state = 0 }
local calls = {}
local returnTypes = {}
local function rec(name, ...) calls[#calls + 1] = { name, ... } end
local function ret(v) returnTypes[type(v)] = true; return v end
local sys = {
    Hooked = function() return ret(true) end,
    State = function() return ret(game.state) end,
    Speed = function() return ret(game.state >= 1 and 18.0 or 0.0) end,
    Shake = function(_, s) rec("Shake", s) end,
    Start = function(_, n) rec("Start", n) end,
    Release = function(_, n) rec("Release", n) end,
    Stop = function(_, n) rec("Stop", n) end,
    Register = function() rec("Register"); return ret(5) end,
    EffectNames = function() return ret("fx_status_effects: dash falling lf_sfx_anesthesia_light") end,
}
Game = { GetScriptableSystemsContainer = function() return { Get = function(_, n) if n == "LFSprintFx" then return sys end return nil end } end }
-- TweakDB: only reading whether Running Man's burst record exists is allowed (the menu shows the burst page then); any
-- other use fails the run
local records = { ["BaseStatusEffect.DoubleSprint"] = true }
TweakDB = setmetatable({ GetRecord = function(_, name) return records[name] and {} or nil end },
    { __index = function() error("SprintFX must not touch TweakDB") end })

-- ImGui: count what is drawn
local drawn = { begin = 0, rects = {}, quads = 0, lines = 0, quadAlphaMax = 0 }
ImGuiWindowFlags = setmetatable({}, { __index = function() return 1 end })
ImGui = {
    SetNextWindowPos = function() end, SetNextWindowSize = function() end, End = function() end,
    Begin = function() drawn.begin = drawn.begin + 1; return true end,
    GetWindowDrawList = function() return "dl" end,
    GetColorU32 = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end,
    ImDrawListAddRectFilled = function(_, x1, y1, x2, y2, c) drawn.rects[#drawn.rects + 1] = c end,
    ImDrawListAddQuadFilled = function(_, ...) drawn.quads = drawn.quads + 1; local c = select(9, ...); if c.a > drawn.quadAlphaMax then drawn.quadAlphaMax = c.a end end,
    ImDrawListAddLine = function() drawn.lines = drawn.lines + 1 end,
}
local function resetDrawn() drawn = { begin = 0, rects = {}, quads = 0, lines = 0, quadAlphaMax = 0 } end
GetDisplayResolution = function() return 1920, 1080 end

-- Native Settings UI
local menu, handlers = {}, {}
local function nsFactory()
    return setmetatable({ pathExists = function() return false end,
        -- a subcategory taken away takes its options with it
        removeSubcategory = function(path)
            menu[#menu + 1] = { kind = "removeSubcategory", path = path, label = "" }
            for key in pairs(handlers) do if key:sub(1, #path + 1) == path .. "|" then handlers[key] = nil end end
        end }, { __index = function(_, kind)
        return function(path, label, ...)
            menu[#menu + 1] = { kind = kind, path = path, label = label, args = { ... } }
            local args = { ... }
            if type(args[#args]) == "function" then handlers[path .. "|" .. label] = args[#args] end
        end
    end })
end
local NS = nsFactory()
GetMod = function(n) if n == "nativeSettings" then return NS end return nil end
local ev = {}
registerForEvent = function(n, f) ev[n] = f end
print = function() end

local function boot()
    menu, handlers, ev = {}, {}, {}
    GameUIMock.listeners, GameUIMock.ends = {}, {}
    local m = dofile(MOD)
    ev.onInit()
    return m
end

local DT = 1 / 60
local function run(seconds, state)
    if state ~= nil then game.state = state end
    local n = math.floor(seconds / DT + 0.5)
    for _ = 1, n do ev.onUpdate(DT) end
end
local function since(mark, name, arg)
    local out = {}
    for i = mark + 1, #calls do
        local c = calls[i]
        if c[1] == name and (arg == nil or c[2] == arg) then out[#out + 1] = c end
    end
    return out
end

-- ---------------------------------------------------------------- loading and the menu
-- CET's Lua allows 60 outside variables (upvalues) per function: every function of the mod that runs is measured
local maxUp, maxUpWhere = 0, ""
debug.sethook(function()
    local i = debug.getinfo(2, "Su")
    if i and i.source and i.source:find("SprintFX", 1, true) and i.nups > maxUp then maxUp, maxUpWhere = i.nups, i.short_src .. ":" .. i.linedefined end
end, "c")
local M = boot()
local st, cfg = M.state, M.config
check("loads, settings at their defaults", cfg.on == true and cfg.sprintHeld == "falling" and cfg.burstHeld == "lf_sfx_anesthesia_light")
local kinds, tab = {}, false
for _, e in ipairs(menu) do kinds[e.kind] = (kinds[e.kind] or 0) + 1; if e.kind == "addTab" and e.label == "NGO - Sprint FX" then tab = true end end
check("own settings tab \"Sprint FX\"", tab)
-- (2026-12-13) the main page: sprint and the burst page; Advanced and Debug behind "Show advanced settings"
check("main page: master, sprint blur, held effect, streaks, shake and the advanced switch", handlers["/sprintfx/main|Sprint FX"] and handlers["/sprintfx/main|Sprint blur"]
    and handlers["/sprintfx/main|... held effect"] and handlers["/sprintfx/main|Speed streaks"] and handlers["/sprintfx/main|... sprint strength"]
    and handlers["/sprintfx/main|Camera shake"] and handlers["/sprintfx/main|... sprinting"] and handlers["/sprintfx/main|Show advanced settings"])
check("burst page (Running Man's record exists): come-in time first, blur, streaks, warm, dark, shake", handlers["/sprintfx/burst|Burst effects come in over (s)"]
    and handlers["/sprintfx/burst|Burst blur"] and handlers["/sprintfx/burst|... held effect"] and handlers["/sprintfx/burst|Speed streaks added in a burst"]
    and handlers["/sprintfx/burst|Warm colours"] and handlers["/sprintfx/burst|Darkening"] and handlers["/sprintfx/burst|Camera shake at the most"]
    and (function() for _, e in ipairs(menu) do if e.path == "/sprintfx/burst" and e.kind ~= "addSubcategory" then return e.label == "Burst effects come in over (s)" end end end)())
check("Advanced and Debug hidden by default", handlers["/sprintfx/debug|Write sprintfx_log.txt"] == nil and handlers["/sprintfx/advsprint|Fade out (s)"] == nil
    and handlers["/sprintfx/advburst|Warm colours: strength"] == nil)
handlers["/sprintfx/main|Show advanced settings"](true)
check("advanced on: Advanced - Sprint, Advanced - Burst, then Debug at the bottom", handlers["/sprintfx/advsprint|Fade out (s)"] and handlers["/sprintfx/advburst|Warm colours: strength"]
    and handlers["/sprintfx/debug|Write sprintfx_log.txt"] and menu[#menu].path == "/sprintfx/debug")
kinds = {}
for _, e in ipairs(menu) do kinds[e.kind] = (kinds[e.kind] or 0) + 1 end
check("a switch for every piece (master, log, sprint blur, streaks, burst blur, warm, dark, shake, show advanced)", kinds.addSwitch == 9, kinds.addSwitch)
check("effect pickers for held and pulsed effects, sprint and burst", kinds.addSelectorString == 4, kinds.addSelectorString)
check("numbers for every piece (16 sliders)", kinds.addRangeFloat == 16, kinds.addRangeFloat)
-- every number in the defaults has a menu entry whose callback changes it (advanced on: every entry is on the tab)
local touched = {}
local keys = {}
for key in pairs(handlers) do keys[#keys + 1] = key end
for _, key in ipairs(keys) do
    local h = handlers[key]
    local before = {}
    for k, v in pairs(cfg) do before[k] = v end
    local entry
    for _, e in ipairs(menu) do if e.path .. "|" .. e.label == key then entry = e end end
    local tries = { false, true }
    if entry.kind == "addSelectorString" then tries = { 3, 5 }
    elseif entry.kind ~= "addSwitch" then tries = { entry.args[1], entry.args[2] } end
    for _, v in ipairs(tries) do
        h(v)
        for k, x in pairs(cfg) do if before[k] ~= x then touched[k] = true end end
    end
    for k, v in pairs(before) do cfg[k] = v end
end
local missing = {}
for k in pairs(cfg) do if not touched[k] then missing[#missing + 1] = k end end
check("every setting can be changed from the menu", #missing == 0, table.concat(missing, ", "))
local mark0 = #menu
handlers["/sprintfx/main|Show advanced settings"](false)
local gone = {}
for i = mark0 + 1, #menu do if menu[i].kind == "removeSubcategory" then gone[#gone + 1] = menu[i].path end end
check("advanced off: taken away last first", table.concat(gone, ",") == "/sprintfx/debug,/sprintfx/advburst,/sprintfx/advsprint" and handlers["/sprintfx/debug|Write sprintfx_log.txt"] == nil, table.concat(gone, ","))
check("the advanced switch is saved", (readAll("config.json") or ""):find('"showAdvanced":false', 1, true) ~= nil)
-- without Running Man's burst record: no burst page, no Advanced - Burst
records["BaseStatusEffect.DoubleSprint"] = nil
os.remove("config.json")
M = boot()
M.config.showAdvanced = true
handlers["/sprintfx/main|Show advanced settings"](true)
local burstShown = false
for _, e in ipairs(menu) do if e.path == "/sprintfx/burst" or e.path == "/sprintfx/advburst" then burstShown = true end end
check("without Running Man: no burst page and no Advanced - Burst; the rest is there", not burstShown and handlers["/sprintfx/advsprint|Fade out (s)"] ~= nil and handlers["/sprintfx/debug|Write sprintfx_log.txt"] ~= nil)
records["BaseStatusEffect.DoubleSprint"] = true
os.remove("config.json")
M = boot(); st, cfg = M.state, M.config

-- ---------------------------------------------------------------- not sprinting
calls = {}
resetDrawn()
run(1.0, 0)
ev.onDraw()
check("standing: no effect, no shake", #since(0, "Start") == 0 and #since(0, "Shake") == 0)
check("standing: nothing drawn", drawn.begin == 0)
check("the extra effect files are added to V (Register asked)", #since(0, "Register") >= 1)

-- ---------------------------------------------------------------- sprinting
local mark = #calls
run(2.4, 1)
check("sprint: the held effect is started", #since(mark, "Start", "falling") >= 1)
local dashes = #since(mark, "Start", "dash")
check("sprint: the pulse comes about every 1.2 s", dashes >= 2 and dashes <= 3, dashes)
local shakes = since(mark, "Shake")
local maxS = 0
for _, c in ipairs(shakes) do maxS = math.max(maxS, c[2]) end
check("sprint: camera kicks in the stride's rhythm (about every 0.34 s)", #shakes >= 5 and #shakes <= 9, #shakes)
check("sprint: kicks are light", maxS > 0.03 and maxS < 0.08, maxS)
check("sprint: no warm cast, no darkness", st.warm == 0 and st.dark == 0)
resetDrawn(); ev.onDraw()
check("sprint: speed streaks drawn, no vignette", drawn.lines > 8 and drawn.quads == 0, drawn.lines .. " lines, " .. drawn.quads .. " quads")
check("sprint: the burst's held effect is not started", #since(mark, "Start", "lf_sfx_anesthesia_light") == 0)

-- ---------------------------------------------------------------- the burst
mark = #calls
run(0.1, 2)
local darkEarly = st.dark
run(0.4, 2)
check("burst: its held effect is started on top", #since(mark, "Start", "lf_sfx_anesthesia_light") >= 1)
check("burst: the vignette is there from the start, light", darkEarly > 0 and st.dark < 0.35, string.format("%.3f / %.3f", darkEarly, st.dark))
check("burst: warm cast up to its strength within the come-in time", math.abs(st.warm - cfg.warmth) < 0.01, st.warm)
local early = since(mark, "Shake")
run(2.6, 2)
check("burst: darkness grows to the most", math.abs(st.dark - cfg.darkMax) < 0.02, st.dark)
local all = since(mark, "Shake")
local first, last = early[1] and early[1][2] or 0, all[#all][2]
check("burst: the shake starts near its start value", first > 0.10 and first < 0.20, first)
check("burst: the shake grows to near its most", last > 0.35, last)
check("burst: kicks come faster than in the sprint (about every 0.26 s)", #all >= 10, #all)
check("burst: the pulse comes faster", #since(mark, "Start", "dash") >= 6, #since(mark, "Start", "dash"))
resetDrawn(); ev.onDraw()
check("burst: the vignette is drawn (22 rings x 48)", drawn.quads == 22 * 48, drawn.quads)
local tint
for _, c in ipairs(drawn.rects) do if c.r == 1.0 and c.g == 0.50 then tint = c end end
check("burst: the warm cast is drawn over the whole picture", tint ~= nil and math.abs(tint.a - cfg.warmth) < 0.01)
check("burst: the vignette's edge is dark", drawn.quadAlphaMax > 0.6, drawn.quadAlphaMax)

-- a jump inside the burst: V leaves the sprint state for half a second, Chrome Stride carries the burst on after
local tBefore = st.burstT
mark = #calls
run(0.5, 0)
check("jump in a burst: the burst holds", st.burst == true and #since(mark, "Release", "lf_sfx_anesthesia_light") == 0)
check("jump in a burst: no kicks in the air", #since(mark, "Shake") == 0)
run(0.3, 2)
check("jump in a burst: it carries on, not restarted", st.burstT > tBefore, string.format("%.2f > %.2f", st.burstT, tBefore))

-- the burst ends (stamina empty), V keeps sprinting
mark = #calls
run(0.05, 1)
check("burst over: at once, not a second later", st.burst == false)
check("burst over: its held effect is let go, the sprint's stays", #since(mark, "Release", "lf_sfx_anesthesia_light") == 1 and #since(mark, "Release", "falling") == 0)
run(0.6, 1)
check("burst over: colour and darkness fade out", st.warm < 0.01 and st.dark < 0.01, string.format("%.3f / %.3f", st.warm, st.dark))
local s2 = since(#calls - 10, "Shake")
check("burst over: kicks back to the sprint's", s2[#s2] == nil or s2[#s2][2] < 0.08)

-- a new burst right after: starts light again
run(0.2, 2)
check("a new burst starts light again", st.dark < 0.35 and st.burstT < 0.3, string.format("%.3f, %.2f s", st.dark, st.burstT))
run(1.0, 2)

-- the sprint ends
mark = #calls
run(1.0, 0)
check("sprint over: every held effect let go", #since(mark, "Release", "falling") == 1 and #since(mark, "Release", "lf_sfx_anesthesia_light") == 1)
run(1.0, 0)
resetDrawn(); ev.onDraw()
check("sprint over: nothing drawn once faded", drawn.begin == 0 or (drawn.quads == 0 and #drawn.rects == 0 and drawn.lines == 0))
local logText = readAll("sprintfx_log.txt") or ""
check("log: settings line", logText:find("settings  on | sprint blur true %(held falling") ~= nil)
check("log: V's effect list", logText:find("V's effects: fx_status_effects:") ~= nil)
check("log: one line for the burst run", select(2, logText:gsub("\n[^\n]*  burst [%d%.]+ s %(burst", "")) == 1, logText)
check("log: script half reported", logText:find("script half loaded") ~= nil)

-- ---------------------------------------------------------------- hidden in menus
run(1.0, 2)
mark = #calls
ui.menu = true
run(0.6, 2)
resetDrawn(); ev.onDraw()
check("menu: nothing drawn", drawn.begin == 0)
check("menu: held effects let go, no kicks", #since(mark, "Release") >= 1 and #since(mark, "Shake") == 0)
ui.menu = false
run(0.6, 2)
check("menu closed mid-burst: effects back", #since(mark, "Start", "lf_sfx_anesthesia_light") >= 1)

-- ---------------------------------------------------------------- shutdown and the master switch
mark = #calls
ev.onShutdown()
check("CET reload / shutdown: what we started is cut", #since(mark, "Stop") >= 1)
run(1.0, 0)
handlers["/sprintfx/main|Sprint FX"](false)
mark = #calls
run(2.0, 2)
resetDrawn(); ev.onDraw()
check("switched off: no effect, no kick, nothing drawn", #since(mark, "Start") == 0 and #since(mark, "Shake") == 0 and drawn.begin == 0)

-- ---------------------------------------------------------------- config: a picked effect survives a restart
run(2.0, 0)
local logMark = #(readAll("sprintfx_log.txt") or "")
handlers["/sprintfx/main|Sprint FX"](true)
handlers["/sprintfx/main|... held effect"](5)    -- "Anesthesia, light"
handlers["/sprintfx/burst|Camera shake at the most"](0.7)
run(0.5, 0)
handlers["/sprintfx/burst|Camera shake at the most"](0.8)
run(2.0, 0)
local logAfter = (readAll("sprintfx_log.txt") or ""):sub(logMark + 1)
local nLines = select(2, logAfter:gsub("settings  on", ""))
check("a settings change is logged once, after the sliders are still", nLines == 1 and logAfter:find("held lf_sfx_anesthesia_light", 1, true) ~= nil, nLines)
M = boot(); st, cfg = M.state, M.config
check("config: picked effect kept by name", cfg.sprintHeld == "lf_sfx_anesthesia_light", cfg.sprintHeld)
check("config: number kept", math.abs(cfg.shakeBurstMax - 0.8) < 1e-6, cfg.shakeBurstMax)

-- ---------------------------------------------------------------- no game objects in Lua; the script half's names
local onlyPlain = true
for t in pairs(returnTypes) do if t ~= "number" and t ~= "string" and t ~= "boolean" then onlyPlain = false end end
check("the script half hands Lua numbers, strings and booleans only", onlyPlain)
local reds = readAll(REDS) or ""
local names = {}
for _, m in ipairs({ "State", "Speed", "Shake", "Start", "Release", "Stop", "Register", "EffectNames", "Hooked" }) do
    if not reds:find("public func " .. m .. "%(") then names[#names + 1] = m end
end
check("every method Lua calls exists in SprintFx.reds", #names == 0, table.concat(names, ", "))
local mod = readAll(MOD) or ""
local listed = {}
for name in mod:gmatch('"(lf_sfx_[%w_]+)"') do listed[name] = true end
local unregistered = {}
for name in pairs(listed) do if not reds:find('n"' .. name .. '"', 1, true) then unregistered[#unregistered + 1] = name end end
check("every lf_sfx_ effect the menu offers is added by the script", #unregistered == 0, table.concat(unregistered, ", "))
check("burst read from Running Man's DoubleSprint tag, sprint from the state machine",
    reds:find('ObjectHasStatusEffectWithTag(player, n"DoubleSprint")', 1, true) ~= nil and reds:find("gamePSMLocomotionStates.Sprint", 1, true) ~= nil)
check("effects started with \"only if not started\" (no stacking)", reds:find("StartEffectEvent(player, StringToName(name), false, null, true)", 1, true) ~= nil)

debug.sethook()
check("no function of the mod near CET's limit of 60 outside variables", maxUp > 0 and maxUp < 45, maxUp .. " at " .. maxUpWhere)
io.write(string.format("\n%d passed, %d failed\n", passes, failures))
os.remove("config.json"); os.remove("sprintfx_log.txt")
if failures > 0 then error(failures .. " check(s) failed") end
