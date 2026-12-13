-- Offline test for NGO - Night Vision's overlay (NGO_NightVision\*.lua; no game needed): the contract's strings
-- parsed (State / Targets / Events, short and bad lines, the optional fields), what is marked in night and in thermal,
-- both designs and both palettes built and switched, "follow System Reaper HUD" with and without an answer, fail-soft
-- with no script half, hidden when off, boot / shutdown, shots on the ring, glitch, removed at session end and on
-- CET's reload, a short log, CET's limits (outside variables per function, locals per chunk) and no game object kept.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_night_vision.lua -> PASS/FAIL lines, exits 1 on a failure
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local DIR = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\NGO_NightVision\]]
local MOD = DIR .. "init.lua"
local REDS_DIR = PKG .. [[\r6\scripts\NGO_NightVision\]]
local FILES = { "init.lua", "nv_parse.lua", "nv_ink.lua", "nv_palette.lua", "nv_common.lua", "nv_reaper.lua", "nv_classic.lua", "nv_modes.lua", "nv_shape.lua",
    "nv_m_fusion.lua", "nv_m_chrome.lua", "nv_m_net.lua", "nv_m_echo.lua", "nv_m_deep.lua" }

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; io.write("PASS  ", name, "\n")
    else failures = failures + 1; io.write("FAIL  ", name, detail and ("  -- " .. tostring(detail)) or "", "\n") end
end
local function readAll(path) local f = io.open(path, "r"); if not f then return nil end local s = f:read("a"); f:close(); return s end

os.remove("night_vision.log")
math.randomseed(11)
package.path = DIR .. "?.lua;" .. package.path

-- ---------------------------------------------------------------- ink mock: widgets are plain tables
local widgets = {}
local WM = {}
WM.__index = WM
local function newWidget(kind)
    local w = setmetatable({ kind = kind, children = {}, visible = true, opacity = 1, x = 0, y = 0 }, WM)
    widgets[#widgets + 1] = w
    return w
end
function WM:SetName(n) self.name = n end
function WM:GetName() return self.name end
function WM:SetAnchor(a) self.anchor = a end
function WM:SetInteractive() end
function WM:Reparent(p, idx)
    if self.parent then
        for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i); break end end
    end
    self.parent = p
    if idx == 0 then table.insert(p.children, 1, self) else p.children[#p.children + 1] = self end
end
function WM:SetSize(v, h) if type(v) == "table" then self.w, self.h = v.X, v.Y else self.w, self.h = v, h end end
function WM:SetAnchorPoint() end
function WM:SetRenderTransformPivot() end
function WM:SetTintColor(c) self.tint = { c.Red, c.Green, c.Blue } end
function WM:SetOpacity(a) self.opacity = a end
function WM:SetTranslation(v) self.x, self.y = v.X, v.Y end
function WM:SetVisible(v) self.visible = v end
function WM:SetRotation(d) self.rot = d end
function WM:SetFontFamily() end
function WM:SetFontStyle() end
function WM:SetFontSize(n) self.font = n end
function WM:SetLetterCase() end
function WM:SetFitToContent() end
function WM:SetHorizontalAlignment() end
function WM:SetText(s) self.text = s end
function WM:GetNumChildren() return #self.children end
function WM:GetWidgetByIndex(i) return self.children[i + 1] end
function WM:RemoveChild(c)
    for i, x in ipairs(self.children) do if x == c then table.remove(self.children, i); c.parent = nil; return end end
end
inkCanvas = { new = function() return newWidget("canvas") end }
inkRectangle = { new = function() return newWidget("rect") end }
inkText = { new = function() return newWidget("text") end }
inkEAnchor = { TopLeft = 0, Fill = 1 }
textLetterCase = { UpperCase = 1 }
textHorizontalAlignment = { Right = 2, Center = 1 }
HDRColor = { new = function(t) return t end }
Vector2 = { new = function(t) return t end }
IsDefined = function(w) return w ~= nil end

local hudWin = newWidget("window")
local function rootsInHud()
    local n, r = 0, nil
    for _, c in ipairs(hudWin.children) do if c.name == "ngonv_root" then n = n + 1; r = c end end
    return n, r
end
-- a widget is on screen when it and every parent up to the HUD window are visible
local function onScreen(w)
    while w do
        if not w.visible then return false end
        if w == hudWin then return true end
        w = w.parent
    end
    return false
end
local function find(root, pred, out)
    out = out or {}
    if not root then return out end
    for _, c in ipairs(root.children) do
        if pred(c) then out[#out + 1] = c end
        find(c, pred, out)
    end
    return out
end
local function named(root, name) return find(root, function(w) return w.name == name end)[1] end
local function visibleTexts(root)
    local out = {}
    for _, w in ipairs(find(root, function(w) return w.kind == "text" and not (w.name or ""):find("_sh$") end)) do
        if onScreen(w) and (w.text or "") ~= "" then out[#out + 1] = w.text end
    end
    return table.concat(out, " / ")
end
local function countVisible(root, prefix)
    local n = 0
    for _, w in ipairs(find(root, function(w) return (w.name or ""):sub(1, #prefix) == prefix end)) do if onScreen(w) then n = n + 1 end end
    return n
end

-- ---------------------------------------------------------------- the game the overlay looks at
local game = { player = true, sys = true, state = "", targets = "", events = "", ca = nil, res = "2560x1440" }
local returnTypes, unknownCalls = {}, {}
local function ret(v) returnTypes[type(v)] = true; return v end
local SYS_TAG = {}
local sysObj = setmetatable({ [SYS_TAG] = true }, { __index = function(_, k)
    if k == "State" then return function() if game.throw then error("State failed") end return ret(game.state) end end
    if k == "Targets" then return function() return ret(game.targets) end end
    if k == "Events" then return function() local e = game.events; game.events = ""; return ret(e) end end
    -- optional getters: absent (an error, as a missing method is in CET) until the test sets them
    if k == "Ui" then return function() if game.ui == nil then error("no Ui") end return ret(game.ui) end end
    if k == "Details" then return function(_, id) if game.details == nil then error("no Details") end return ret(game.details[id] or "") end end
    if k == "Links" then return function() if game.links == nil then error("no Links") end return ret(game.links) end end
    if k == "Sounds" then return function() if game.sounds == nil then error("no Sounds") end return ret(game.sounds) end end
    if k == "Tell" then return function(_, d, p) game.told = { d, p } end end
    unknownCalls[#unknownCalls + 1] = tostring(k)
    return function() return nil end
end })
local PLAYER = { isPlayer = true }
local sysAsked = {}
Game = {
    GetPlayer = function() return game.player and PLAYER or nil end,
    GetScriptableSystemsContainer = function() return { Get = function(_, n) sysAsked[n] = true; if game.sys and n == "NGONightVision.NGONVSystem" then return sysObj end return nil end } end,
    GetInkSystem = function() return { GetLayer = function(_, n) if n == "inkHUDLayer" then return { GetVirtualWindow = function() return hudWin end } end end } end,
    GetSettingsSystem = function() return { GetVar = function() return { GetValue = function() return game.res end } end } end,
    NameToString = function(n) return n end,
    GetScriptableServiceContainer = function() error("no HUD Painter") end,
}
TweakDB = setmetatable({}, { __index = function() error("the overlay must not touch TweakDB") end })
GetMod = function(n) if n == "CombatAwareness" then return game.ca end return nil end
local ev = {}
registerForEvent = function(n, f) ev[n] = f end
print = function() end

-- CET's Lua allows 60 outside variables (upvalues) per function: every function of the overlay that runs is measured
local maxUp, maxUpWhere = 0, ""
debug.sethook(function()
    local i = debug.getinfo(2, "Su")
    if i and i.source and i.source:find("NGO_NightVision", 1, true) and i.nups > maxUp then maxUp, maxUpWhere = i.nups, i.short_src .. ":" .. i.linedefined end
end, "c")

local M = dofile(MOD)
local S = M.state
ev.onInit()
local DT = 1 / 60
local function run(seconds) for _ = 1, math.floor(seconds / DT + 0.5) do ev.onUpdate(DT) end end
local function logText() return readAll("night_vision.log") or "" end
-- mode|phase|phaseT|amp|light|exposure|design|palette|opacity|scan|grain|readouts|textScale|flags
local function state(t)
    t = t or {}
    local function v(k, d) if t[k] == nil then return d end return t[k] end
    return table.concat({ v("mode", 1), v("phase", 2), v("phaseT", 5), v("amp", 4), v("light", 0.8), v("exposure", 0.3),
        v("design", 0), v("palette", 0), v("opacity", 1), v("scan", 0), v("grain", 0.4), v("readouts", 1), v("textScale", 1),
        v("flags", "") }, "|") .. (t.extra or "")
end

-- ---------------------------------------------------------------- parsing (pure)
local P = require("nv_parse")
local st = P.state("2|1|0.35|4.5|0.9|0.62|1|2|0.8|2|0.5|0|1.2|HS")
check("State: all 14 fields read", st and st.mode == 2 and st.phase == 1 and math.abs(st.phaseT - 0.35) < 1e-9 and st.amp == 4.5
    and st.light == 0.9 and st.exposure == 0.62 and st.design == 1 and st.palette == 2 and st.opacity == 0.8 and st.scan == 2
    and st.grain == 0.5 and st.readouts == false and st.textScale == 1.2 and st.flags.H and st.flags.S and not st.flags.G)
check("State: optional fields default (aim none, all marks, phase length unsaid)", st.aim == -1 and st.marks == 2 and st.phaseLen == 0)
local st2 = P.state("1|2|3|4|0.5|0.5|0|0|1|0|0|1|1||12.5|1|1.4")
check("State: optional aim / marks / phase length read when sent", st2 and st2.aim == 12.5 and st2.marks == 1 and st2.phaseLen == 1.4 and next(st2.flags) == nil)
local bad, why = P.state("1|2|3")
check("State: a short string is refused with a reason", bad == nil and tostring(why):find("3 of 14", 1, true) ~= nil, why)
check("State: empty / not a string refused", P.state("") == nil and P.state(nil) == nil)
local st3 = P.state("7|-1|x|nan|5|-2|9|9|3|5|2|1|0.01|")
check("State: out-of-range values clamped, junk falls back (mode ids up to 99, palette 3 = custom)", st3 and st3.mode == 7 and st3.phase == 0 and st3.phaseT == 0 and st3.amp == 1
    and st3.light == 1 and st3.exposure == 0 and st3.design == 2 and st3.palette == 3 and st3.opacity == 1 and st3.scan == 2
    and st3.grain == 1 and st3.textScale == 0.4)
local tg, nbad = P.targets("12|H|0.5|0.4|23.5|0.7|SLAW|Arasaka Elite\n\n13|n|-1|-1|40|0.2|A|\nbroken line\n14|D|0.2|0.3|8|0.9|L||175.5\n15|C|0.1|0.1|5|0.3||Name|With|Pipe")
check("Targets: good lines read, bad ones counted", #tg == 4 and nbad == 1, #tg .. " / " .. nbad)
check("Targets: fields and flags", tg[1].id == "12" and tg[1].kind == "H" and tg[1].dist == 23.5 and tg[1].heat == 0.7 and tg[1].flags.S
    and tg[1].flags.L and tg[1].flags.W and tg[1].name == "Arasaka Elite" and tg[1].onScreen and tg[1].bearing == nil)
check("Targets: kind upper-cased, off screen at -1", tg[2].kind == "N" and tg[2].onScreen == false and tg[2].name == "")
check("Targets: a 9th numeric field is the bearing", tg[3].bearing == 175.5 and tg[3].name == "")
check("Targets: a name holding '|' kept whole", tg[4].name == "Name|With|Pipe" and tg[4].bearing == nil, tg[4].name)
local evs = P.events("SHOT|135|40|12|\nhit|270||13|\nLOST|||12|\n")
check("Events: kind, bearing, distance", #evs == 3 and evs[1].kind == "SHOT" and evs[1].bearing == 135 and evs[1].dist == 40
    and evs[2].kind == "HIT" and evs[2].bearing == 270 and evs[3].kind == "LOST" and evs[3].bearing == nil)
local d, p, un = P.resolve(2, 2, nil)
check("follow System Reaper HUD without an answer: Reaper design, Reaper palette, said", d == 0 and p == 0 and un == true)
d, p, un = P.resolve(2, 2, { skin = 3, palette = 2 })
check("follow: System Reaper + Night City -> Reaper design, Night City palette", d == 0 and p == 1 and not un)
d, p = P.resolve(2, 2, { skin = 1, palette = 1 })
check("follow: another bodycam design -> Classic; bone palette -> Reaper", d == 1 and p == 0)
d, p, un = P.resolve(1, 0, nil)
check("explicit design / palette need no answer", d == 1 and p == 0 and not un)

-- what is marked
local CM = require("nv_common")
local MODES = require("nv_modes")
local NIGHT, THERMAL, E0 = MODES.get(1), MODES.get(2), P.ui(nil).e
local function T(line) return P.targets(line)[1] end
check("night: a cloaked enemy is never marked", CM.keep(T("1|H|0.5|0.5|10|0.5|OL|"), NIGHT, 2, E0) == false)
check("thermal: a cloaked enemy is marked (heat only)", CM.keep(T("1|H|0.5|0.5|10|0.5|O|"), THERMAL, 1, E0) == true)
check("night: civilians not marked; thermal: a civilian with a Sandevistan is", CM.keep(T("1|C|0.5|0.5|10|0.5|S|"), NIGHT, 2, E0) == false
    and CM.keep(T("1|C|0.5|0.5|10|0.5|S|"), THERMAL, 2, E0) == true)
check("marks 1: an unaware hostile is left out, an aware one kept", CM.keep(T("1|H|0.5|0.5|10|0.5||"), NIGHT, 1, E0) == false
    and CM.keep(T("1|H|0.5|0.5|10|0.5|A|"), NIGHT, 1, E0) == true)
check("marks 0: nothing", CM.keep(T("1|H|0.5|0.5|10|0.5|L|"), NIGHT, 0, E0) == false)
check("normal vision marks nothing", CM.keep(T("1|H|0.5|0.5|10|0.5|L|"), MODES.get(0), 2, E0) == false)
local many = {}
for i = 1, 20 do many[#many + 1] = string.format("%d|H|%.2f|0.5|%d|0.5|%s|", i, 0.02 + i * 0.045, i, i == 17 and "L" or "") end
local v = CM.view(P.state(state()), P.targets(table.concat(many, "\n")), 2560, 1440, E0, NIGHT)
check("at most 12 marks, a line on V first", #v.marks == CM.SLOTS and v.marks[1].id == "17", #v.marks .. " / " .. tostring(v.marks[1] and v.marks[1].id))
check("counts: lines and aware", v.n.line == 1 and v.n.aware == 0)

-- ---------------------------------------------------------------- fail-soft: no script half
game.sys = false
run(2)
check("no script half: nothing built, nothing on the HUD layer", rootsInHud() == 0 and not S.built)
local _, nMissing = logText():gsub("no NGONightVision%.NGONVSystem", "")
check("no script half: said once in the log", nMissing == 1, nMissing)
check("the system is asked for by its full name", sysAsked["NGONightVision.NGONVSystem"] == true)

-- ---------------------------------------------------------------- night, Reaper design, Reaper palette
game.sys = true
game.state = state({ mode = 1, phase = 2 })
game.targets = table.concat({
    "1|H|0.50|0.50|23|0.6|L|Tyger Claw",          -- aimed at, line on V
    "2|H|0.30|0.40|30|0.5|A|",
    "3|H|0.70|0.45|40|0.4||",
    "4|H|0.60|0.60|12|0.5|O|",                     -- cloaked
    "5|H|-1|-1|18|0.5|L||180",                     -- behind V, a line on her
    "6|C|0.20|0.70|9|0.3||",
}, "\n")
run(1)
local n, root = rootsInHud()
check("found: built once, at the bottom of the HUD layer", n == 1 and hudWin.children[1] == root and S.built)
check("drawn: the overlay is on screen", root and onScreen(root))
check("Reaper design built (OPTIC block)", visibleTexts(root):find("OPTIC", 1, true) ~= nil, visibleTexts(root))
local txt = visibleTexts(root)
check("line on V: LINE and its range under the mark", txt:find("LINE  \194\183  23", 1, true) ~= nil, txt)
check("aimed target: its name and the range beside the crosshair", txt:find("TYGER CLAW", 1, true) ~= nil or txt:find("Tyger Claw", 1, true) ~= nil, txt)
check("night: amplification and darkness in OPTIC", txt:find("4.0\195\151", 1, true) ~= nil and txt:find("DARK 80%", 1, true) ~= nil, txt)
check("night: the cloaked one is not marked (4 marks: 3 hostiles drawn, civilian left out)", S.view and #S.view.marks == 3, S.view and #S.view.marks)
check("off screen with a line: a marker at its bearing", txt:find("LINE  \194\183  18", 1, true) ~= nil, txt)
check("LINES counts every line on V, on screen or not", S.view.n.line == 2 and S.view.n.aware == 1, S.view.n.line)
check("SEEN: the exposure word", txt:find("DIM", 1, true) ~= nil, txt)

-- a shot heard and a hit
game.events = "SHOT|90|30|2|\nHIT|200|20|1|"
run(0.2)
check("shots heard / hits taken: on the ring", countVisible(root, "ngonv_rsa") == 2, countVisible(root, "ngonv_rsa"))
run(3)
check("... and gone after their time", countVisible(root, "ngonv_rsa") == 0)

-- hurt glitch
game.state = state({ flags = "H" })
run(0.1)
local jolted = root.x ~= 0 or root.y ~= 0
run(0.5)
check("hurt (H): the overlay jolts, then settles", jolted and root.x == 0 and root.y == 0, tostring(root.x) .. "," .. tostring(root.y))

-- readouts off
game.state = state({ readouts = 0 })
run(0.2)
check("readouts off: the block goes, marks stay", not onScreen(named(root, "ngonv_ui")) and countVisible(root, "ngonv_rm1c") >= 0
    and visibleTexts(root):find("OPTIC", 1, true) == nil and visibleTexts(root):find("LINE", 1, true) ~= nil)

-- scanlines
game.state = state({ scan = 1 })
run(0.2)
local scan = named(root, "ngonv_scan")
check("scanlines fine: drawn once as a static layer", scan and #scan.children > 100, scan and #scan.children)
game.state = state({ scan = 0 })
run(0.2)
check("scanlines off: the layer is removed", named(root, "ngonv_scan") == nil)

-- ---------------------------------------------------------------- thermal
game.state = state({ mode = 2 })
game.targets = table.concat({
    "1|H|0.50|0.50|23|0.95|LSW|",
    "4|H|0.60|0.60|12|0.5|O|",
    "7|N|0.30|0.30|15|0.9|K|",
}, "\n")
run(1)
n, root = rootsInHud()
txt = visibleTexts(root)
check("thermal: rebuilt (one root)", n == 1)
check("thermal: OPTIC says IR with what is notable (a cloak, a hot barrel)", txt:find("IR", 1, true) ~= nil and txt:find("CAMO 1  \194\183  FIRED 1", 1, true) ~= nil
    and txt:find("SIG", 1, true) == nil, txt)
check("thermal: the cloaked one is marked CAMO", txt:find("CAMO", 1, true) ~= nil and #S.view.marks == 3, #S.view.marks)
check("thermal: chrome and a hot barrel named", txt:find("FIRED", 1, true) ~= nil and txt:find("SANDY", 1, true) ~= nil, txt)
check("thermal: heat columns shown", countVisible(root, "ngonv_rm1hf") + countVisible(root, "ngonv_rm2hf") + countVisible(root, "ngonv_rm3hf") >= 2)
local mainCol = named(root, "ngonv_rtvo").tint
check("thermal: the instrument goes cold (spectre, not bone)", math.abs(mainCol[1] - 0.72) < 1e-6 and math.abs(mainCol[3] - 0.88) < 1e-6, table.concat(mainCol, ","))

-- ---------------------------------------------------------------- Classic design, Night City palette
game.state = state({ mode = 1, design = 1, palette = 1 })
game.targets = "1|H|0.50|0.50|23|0.6|L|\n2|H|0.30|0.40|30|0.5|A|"
run(1)
n, root = rootsInHud()
txt = visibleTexts(root)
check("Classic: one root after the switch", n == 1 and named(root, "ngonv_rtvo") == nil)
check("Classic: Kiroshi frame, amplification ruler, VIS, LOS", txt:find("KIROSHI OPTICS", 1, true) ~= nil and txt:find("AMPLIFICATION", 1, true) ~= nil
    and txt:find("VIS", 1, true) ~= nil and txt:find("LOS 1", 1, true) ~= nil, txt)
check("Classic: RNG under the crosshair", txt:find("RNG 23M", 1, true) ~= nil, txt)
local modeCol = named(root, "ngonv_cmo").tint
check("Night City palette: the game HUD's blue (stock, no HUD Painter)", math.abs(modeCol[1] - 0.3686) < 1e-6 and math.abs(modeCol[2] - 0.9647) < 1e-6, table.concat(modeCol, ","))
local brandCol = named(root, "ngonv_cbr").tint
check("Night City palette: captions in the game HUD's red", math.abs(brandCol[1] - 1.1761) < 1e-6, table.concat(brandCol, ","))
game.state = state({ mode = 2, design = 1, palette = 1 })
game.targets = "1|H|0.50|0.50|23|0.95|LS|\n4|H|0.60|0.60|12|0.5|O|"
run(1)
_, root = rootsInHud()
txt = visibleTexts(root)
check("Classic thermal: heat scale and CAMO / FIRED / CHROME rows", txt:find("THERMAL SCALE", 1, true) ~= nil and txt:find("CAMO 1", 1, true) ~= nil
    and txt:find("CHROME 1", 1, true) ~= nil, txt)
check("Classic thermal: a heat tick per body on the scale", countVisible(root, "ngonv_crh") == 2, countVisible(root, "ngonv_crh"))

-- ---------------------------------------------------------------- follow System Reaper HUD
game.state = state({ design = 2, palette = 2 })
game.ca = { style = function() return 3, 2 end }
S.caT = 99
run(0.5)
check("follow: System Reaper + Night City answered -> Reaper design in Night City colours", S.design == 0 and S.palette == 1
    and named(select(2, rootsInHud()), "ngonv_rtvo") ~= nil)
game.ca = { corpSkin = 1, reaperPalette = 1 }
S.caT = 99
run(0.5)
check("follow: fields accepted too; another design -> Classic, bone -> Reaper palette", S.design == 1 and S.palette == 0)
game.ca = nil
S.caT = 99
run(0.5)
check("follow: no answer -> Reaper / Reaper, said once", S.design == 0 and S.palette == 0 and select(2, logText():gsub("does not answer", "")) == 1)

-- ---------------------------------------------------------------- off, boot, shutdown
game.state = state({ phase = 0, mode = 0 })
run(0.3)
_, root = rootsInHud()
check("off: hidden, kept built", root and not onScreen(root))
game.state = state({ phase = 1, phaseT = 0.1 })
run(0.1)
txt = visibleTexts(root)
check("boot: calibration steps shown, block not yet", onScreen(named(root, "ngonv_boot")) and txt:find("PHOTOCATHODE", 1, true) ~= nil
    and (not onScreen(named(root, "ngonv_ui")) or named(root, "ngonv_ui").opacity < 0.05), txt)
game.state = state({ mode = 2, phase = 1, phaseT = 0.42, extra = "|-1|2|1.2" })
run(0.05)
_, root = rootsInHud()
check("thermal boot: the sensor's shutter flash near 35 %", onScreen(named(root, "ngonv_flash")) and visibleTexts(root):find("NUC", 1, true) ~= nil, visibleTexts(root))
game.state = state({ mode = 2, phase = 2 })
run(0.3)
check("on: boot gone", not onScreen(named(root, "ngonv_boot")))
game.state = state({ mode = 2, phase = 3, phaseT = 0.4, extra = "|-1|2|0.5" })
run(0.05)
check("shutdown: marks faded out", S.view and (function() for _, s in ipairs(S.slots) do if s.a * 1 > 0.5 and onScreen(named(root, "ngonv_rm" .. s.i .. "c")) and named(root, "ngonv_rm" .. s.i .. "c").opacity > 0.3 then return false end end return true end)())

-- ---------------------------------------------------------------- look settings (Ui), custom colours, element switches
-- extras after the 14 fields, as System.reds sends them: aim|marks|phaseLen|ampMax|fromMode|toMode|power|powerState|
-- powerMin|modeName
local function ext(t)
    t = t or {}
    local function v(k, d) if t[k] == nil then return d end return t[k] end
    return "|" .. table.concat({ v("aim", -1), v("marks", 2), v("phaseLen", 0), v("ampMax", 0), v("from", -1), v("to", -1),
        v("power", -1), v("pstate", 0), v("pmin", 15), v("name", "Night") }, "|")
end
local u = P.ui("cMain=FF8000|cHeat=255,128,0|cCold=0.2,0.4,1|e_seen=0|markSize=2|scanLevel=0.5|bogus=1|eNot=1")
check("Ui: colours as RRGGBB / 0-255 / 0-1", u.c.main and math.abs(u.c.main[1] - 1) < 1e-6 and math.abs(u.c.main[2] - 128 / 255) < 1e-3
    and u.c.heat and math.abs(u.c.heat[2] - 128 / 255) < 1e-3 and u.c.cold and math.abs(u.c.cold[3] - 1) < 1e-6)
check("Ui: element switches, levels, unknown keys listed", u.e.seen == false and u.e.marks == true and u.markSize == 2
    and u.scanLevel == 0.5 and #u.unknown == 2, #u.unknown)
check("Ui: nothing sent = every element on, every level 1", P.ui(nil).e.boot and P.ui(nil).markSize == 1 and P.ui("").uiOpacity == 1)

game.ui = nil
game.ca = nil
game.targets = "1|H|0.50|0.50|23|0.6|L|Tyger Claw\n2|H|0.30|0.45|31|0.5|A|\n3|H|0.70|0.55|12|0.4|O|"
game.state = state({ palette = 0, design = 0 })
run(1.0)
check("no Ui(): said once, defaults drawn", select(2, logText():gsub("Ui%(%) is not there", "")) == 1 and visibleTexts(select(2, rootsInHud())):find("DIM", 1, true) ~= nil)
game.ui = "cMain=FF8000|e_seen=0|bogus=1"
game.state = state({ palette = 3, design = 0 })
run(6)
_, root = rootsInHud()
check("Ui() found later: said", logText():find("Ui() found", 1, true) ~= nil)
check("custom palette (3): the main colour is the player's", S.K and math.abs(S.K.C.main[1] - 1) < 1e-6 and math.abs(S.K.C.main[2] - 128 / 255) < 1e-3,
    S.K and table.concat(S.K.C.main, ","))
check("e_seen=0: SEEN is not drawn", not visibleTexts(root):find("DIM", 1, true), visibleTexts(root))
check("an unknown Ui key is said once", select(2, logText():gsub("key bogus is not known", "")) == 1)
game.ui = "e_marks=0"
run(1)
check("e_marks=0: no marks", S.view and #S.view.marks == 0)
game.ui = "e_camo=0"
game.state = state({ mode = 2, palette = 0 })
run(1)
check("e_camo=0: thermal leaves the cloaked one unmarked", S.view and #S.view.marks == 2, S.view and #S.view.marks)
game.ui = "uiOpacity=0.5"
game.state = state({ mode = 2 })
run(1)
check("uiOpacity: the whole overlay at half", math.abs(select(2, rootsInHud()).opacity - 0.5) < 1e-6, select(2, rootsInHud()).opacity)
game.ui = ""

-- ---------------------------------------------------------------- adaptive gain: the optic guards itself against light
game.state = state({ mode = 1, amp = 4 }) .. ext({ ampMax = 4 })
run(1.0)
_, root = rootsInHud()
local opBright = root.opacity
check("gain full: no guard", not visibleTexts(root):find("GUARD", 1, true) and math.abs(opBright - 1) < 1e-6, opBright)
game.state = state({ mode = 1, amp = 1.2 }) .. ext({ ampMax = 4 })
run(0.3)
txt = visibleTexts(root)
check("light hits (gain 4 -> 1.2): OPTIC GUARD shown", txt:find("GUARD", 1, true) ~= nil, txt)
check("... and the overlay dims with the gain (never brighter than the picture)", root.opacity < 0.8, root.opacity)
run(2.5)
check("... the guard ends on its own", not visibleTexts(root):find("GUARD", 1, true))
game.state = state({ mode = 1, amp = 4, design = 1 }) .. ext({ ampMax = 4 })
run(1.0)
game.state = state({ mode = 1, amp = 1.2, design = 1 }) .. ext({ ampMax = 4 })
run(0.3)
_, root = rootsInHud()
check("Classic: LIGHT GUARD beside the amplification ruler", visibleTexts(root):find("LIGHT GUARD", 1, true) ~= nil, visibleTexts(root))
check("thermal has no gain: no guard, full opacity", (function()
    game.state = state({ mode = 2, amp = 1, design = 1 }) .. ext({ ampMax = 4 }); run(0.5)
    return not visibleTexts(select(2, rootsInHud())):find("GUARD", 1, true) and math.abs(select(2, rootsInHud()).opacity - 1) < 1e-6 end)())

-- ---------------------------------------------------------------- one key cycles normal -> night -> thermal -> normal
local function switching(design, from, to, t)
    game.state = state({ mode = from, phase = 4, phaseT = t, design = design }) .. ext({ phaseLen = 0.3, from = from, to = to })
    run(1 / 15)
    local _, r = rootsInHud()
    return r, visibleTexts(r)
end
game.state = state({ mode = 0, phase = 2 })
run(0.3)
check("normal vision: nothing drawn", not onScreen(select(2, rootsInHud())))
root, txt = switching(0, 0, 1, 0.05)
check("normal -> night (Reaper): the switch shows over a torn picture", onScreen(root) and onScreen(named(root, "ngonv_switch")) and txt:find("OPTIC", 1, true) ~= nil, txt)
check("... the mode switching to is the one drawn, said in the log", logText():find("mode 1: NIGHT (switching)", 1, true) ~= nil)
game.state = state({ mode = 1, phase = 2 })
run(0.3)
check("night on: the switch gone", not onScreen(named(root, "ngonv_switch")))
root, txt = switching(1, 1, 2, 0.1)
check("night -> thermal (Classic): OPTICS MODE and THERMAL flicker in", onScreen(named(root, "ngonv_switch")) and txt:find("OPTICS MODE", 1, true) ~= nil
    and txt:find("THERMAL", 1, true) ~= nil, txt)
game.state = state({ mode = 2, phase = 2, design = 1 })
run(0.3)
root, txt = switching(1, 2, 0, 0.1)
check("thermal -> normal: STANDARD OPTICS flashes, no marks, no readouts", txt:find("STANDARD OPTICS", 1, true) ~= nil and S.view and #S.view.marks == 0
    and not onScreen(named(root, "ngonv_ui")), txt)
game.state = state({ mode = 0, phase = 2 })
run(0.3)
check("... then nothing is drawn", not onScreen(select(2, rootsInHud())))
root, txt = switching(0, 2, 0, 0.29)
check("Reaper switch near its end: the name resolves", txt:find("STANDARD", 1, true) ~= nil or txt:find("STAND", 1, true) ~= nil, txt)

-- ---------------------------------------------------------------- an unknown mode: a safe fallback, no error
local errorsBefore = S.errors
game.state = state({ mode = 42, phase = 2, design = 0 })
run(0.5)
_, root = rootsInHud()
txt = visibleTexts(root)
check("unknown mode 42: drawn with its number, no error", S.errors == errorsBefore and onScreen(root) and txt:find("M42", 1, true) ~= nil, txt)
check("... said once in the log", select(2, logText():gsub("mode 42 has no entry", "")) == 1)
game.state = state({ mode = 42, phase = 2, design = 1 })
run(0.3)
check("unknown mode, Classic: its long name in the mode line", visibleTexts(select(2, rootsInHud())):find("OPTIC MODE 42", 1, true) ~= nil)

-- ---------------------------------------------------------------- power: the charge meter, low, refused, drained, locked
game.state = state({ mode = 1, design = 0 }) .. ext({ power = 64 })
run(0.5)
_, root = rootsInHud()
check("no power system (power -1 earlier): no meter; now one", onScreen(named(root, "ngonv_power")) and visibleTexts(root):find("CHARGE 64", 1, true) ~= nil, visibleTexts(root))
game.state = state({ mode = 1, design = 0 }) .. ext({ power = 18, pstate = 1 })
run(0.3)
local capCol, warn = named(root, "ngonv_rpc").tint, S.K.C.warn
check("low charge: the meter turns warning", visibleTexts(root):find("CHARGE 18", 1, true) ~= nil and math.abs(capCol[1] - warn[1]) < 1e-6
    and math.abs(capCol[2] - warn[2]) < 1e-6, table.concat(capCol, ","))
game.state = state({ mode = 1, design = 0 }) .. ext({ power = 4, pstate = 1 })
local flickered = false
for _ = 1, 60 do ev.onUpdate(DT); if root.opacity < 0.5 then flickered = true end end
check("near the end the overlay flickers", flickered)
game.state = state({ mode = 0, phase = 3, phaseT = 0, design = 0, flags = "D" }) .. ext({ power = 0, pstate = 2 })
run(0.1)
txt = visibleTexts(root)
check("drained out (D): the collapse glitch, CHARGE DEPLETED", txt:find("DEPLETED", 1, true) ~= nil or txt:find("COLLAPSE", 1, true) ~= nil, txt)
check("... said in the log", logText():find("drained out", 1, true) ~= nil)
game.state = state({ mode = 0, phase = 0, design = 0 }) .. ext({ power = 6, pstate = 2 })
run(1.5)
txt = visibleTexts(root)
check("locked, optic off: only the charge is drawn, CHARGING 6/100", onScreen(root) and txt:find("CHARGING 6/100", 1, true) ~= nil
    and not onScreen(named(root, "ngonv_ui")) and not onScreen(named(root, "ngonv_marks")), txt)
game.state = state({ mode = 0, phase = 0, design = 0, flags = "R" }) .. ext({ power = 9, pstate = 2 })
run(0.1)
txt = visibleTexts(root)
check("key refused (R): the refused glitch says NEEDS 15", txt:find("NEEDS 15", 1, true) ~= nil, txt)
game.state = state({ mode = 0, phase = 0, design = 1, flags = "R" }) .. ext({ power = 9, pstate = 2 })
run(0.05)
game.state = state({ mode = 0, phase = 0, design = 1 }) .. ext({ power = 9, pstate = 2 })
run(0.05)
game.state = state({ mode = 0, phase = 0, design = 1, flags = "R" }) .. ext({ power = 9, pstate = 2 })
run(0.1)
_, root = rootsInHud()
txt = visibleTexts(root)
check("Classic refused: INSUFFICIENT CHARGE, CHARGING 9/100 and the minimum", txt:find("INSUFFICIENT CHARGE", 1, true) ~= nil and txt:find("MIN 15", 1, true) ~= nil, txt)
game.state = state({ mode = 0, phase = 0, design = 1 }) .. ext({ power = 40, pstate = 0 })
run(1.5)
check("recovered past the minimum, optic off: nothing drawn", not onScreen(select(2, rootsInHud())))
game.state = state({ mode = 1, phase = 2 })
run(0.3)

-- ---------------------------------------------------------------- modes 3-7: each its own colour, marks and readouts
-- target line with the optional tail: id|kind|x|y|dist|heat|flags|name|bearing|link|info
local function tgt(id, kind, x, y, dist, heat, flags, name, link, info)
    return table.concat({ id, kind, x, y, dist, heat, flags or "", name or "", "", link or "", info or "" }, "|")
end
local seenAccents, allBuilt = {}, true
local function inMode(mode, design, targets, extraState)
    game.targets = targets
    game.state = state({ mode = mode, design = design, flags = extraState and extraState.flags or "" }) .. ext({ ampMax = 4 })
    run(0.6)
    local _, r = rootsInHud()
    if not (r and onScreen(r) and S.K and S.K.layerOf == MODES.get(mode).key) then allBuilt = false end
    return r, visibleTexts(r)
end
local P2 = P.targets(tgt(1, "H", 0.5, 0.5, 20, 0.6, "S", "A", "7", "imp=SAN2,KRZ1;trace=0.4"))[1]
check("Targets: 10th field link, 11th field info (k=v;)", P2.link == "7" and P2.info.map.imp == "SAN2,KRZ1" and P2.info.map.trace == "0.4"
    and P2.info.order[1] == "imp" and P2.name == "A")
local rows = P.details("name=Jackie Welles; faction=Valentinos;bounty=2000;flagonly")
check("Details: rows in the order sent, keys as sent, a bare word kept as a flag", #rows == 4 and rows[1].k == "name" and rows[2].v == "Valentinos"
    and rows[4].k == "flagonly" and rows[4].v == "1")

-- Fusion
local root
root, txt = inMode(3, 0, tgt(1, "H", 0.45, 0.5, 18, 0.8, "L", "Gang") .. "\n" .. tgt(2, "H", 0.65, 0.5, 25, 0.5, "O", ""))
seenAccents[3] = S.K.C.accent
check("Fusion (Reaper): OPTIC says FUSION, the gain, edges on the bodies", txt:find("FUSION", 1, true) ~= nil and txt:find("4.0\195\151", 1, true) ~= nil
    and countVisible(root, "ngonv_fe") > 0, txt)
check("Fusion: sees the cloaked one by heat, keeps the night marks", S.view and #S.view.marks == 2 and onScreen(named(root, "ngonv_rm1c")))
root, txt = inMode(3, 1, game.targets)
check("Fusion (Classic): FUSION OPTICS, amplification ruler, EDGES / CAMO rows", txt:find("FUSION OPTICS", 1, true) ~= nil and txt:find("AMPLIFICATION", 1, true) ~= nil
    and txt:find("EDGES 2", 1, true) ~= nil and txt:find("CAMO 1", 1, true) ~= nil, txt)

-- Chrome scan
local chromeT = tgt(1, "H", 0.45, 0.5, 18, 0.7, "S", "Elite", "", "imp=SAN2,KRZ1") .. "\n" .. tgt(2, "N", 0.6, 0.45, 30, 0.4, "", "", "", "imp=GOR0")
    .. "\n" .. tgt(3, "H", 0.3, 0.5, 12, 0.5, "A", "")
root, txt = inMode(4, 0, chromeT)
seenAccents[4] = S.K.C.accent
check("Chrome (Reaper): implant list by state, RUNNING in OPTIC", txt:find("SAN RUN", 1, true) ~= nil and txt:find("KRZ RDY", 1, true) ~= nil
    and txt:find("RUNNING 1", 1, true) ~= nil, txt)
check("Chrome: only chromed bodies, no body marks (halos instead)", #S.view.marks == 2 and not onScreen(named(root, "ngonv_rm1c")) and countVisible(root, "ngonv_xc1r") > 0)
root, txt = inMode(4, 1, chromeT)
check("Chrome (Classic): EM FIELD meter, CHROMED / RUNNING rows", txt:find("EM FIELD", 1, true) ~= nil and txt:find("CHROMED 2", 1, true) ~= nil
    and txt:find("RUNNING 1", 1, true) ~= nil and txt:find("EM CHROME SCAN", 1, true) ~= nil, txt)
game.ui = "e_implants=0"
root, txt = inMode(4, 1, chromeT)
check("e_implants=0: the halos stay, the implant list goes", not txt:find("SAN RUN", 1, true) and countVisible(root, "ngonv_xc1c") > 0, txt)
game.ui = ""

-- Net view
local netT = tgt(10, "T", 0.4, 0.4, 15, 0.1, "", "Camera", "", "dev=CAM;net=SUB2") .. "\n" .. tgt(11, "H", 0.6, 0.45, 20, 0.5, "XT", "Netrunner", "10", "trace=0.5")
    .. "\n" .. tgt(12, "C", 0.2, 0.6, 9, 0.3, "", "")
root, txt = inMode(5, 0, netT)
seenAccents[5] = S.K.C.accent
check("Net (Reaper): devices and netrunners only, TRACE 50% in OPTIC", #S.view.marks == 2 and txt:find("TRACE 50%", 1, true) ~= nil and txt:find("CAM  SUB2", 1, true) ~= nil, txt)
local linkShown, tickShown, toV = false, 0, false
for i = 1, 12 do
    if onScreen(named(root, "ngonv_xn" .. i .. "k")) then linkShown = true end
    if onScreen(named(root, "ngonv_xn" .. i .. "v")) then toV = true end
    for k = 1, 12 do if onScreen(named(root, "ngonv_xn" .. i .. "t" .. k)) then tickShown = tickShown + 1 end end
end
check("Net: the link to its node drawn, a trace ring of 12 ticks, a line to V", linkShown and tickShown == 12 and toV, tostring(linkShown) .. " " .. tickShown)
root, txt = inMode(5, 1, netT)
check("Net (Classic): TRACE meter at 50%, NODES / TRACING rows", txt:find("TRACE", 1, true) ~= nil and txt:find("50%", 1, true) ~= nil
    and txt:find("TRACING 1", 1, true) ~= nil and txt:find("NET VIEW", 1, true) ~= nil, txt)

-- Echo
local echoT = tgt(20, "H", 0.3, 0.5, 14, 0.5, "", "", "", "snd=STEPS;lvl=0.6") .. "\n" .. tgt(21, "N", 0.7, 0.5, 30, 0.4, "", "", "", "")
game.events = "SOUND|90|20|22|STEPS:0.9\nSHOT|200|40|23|"
root, txt = inMode(6, 0, echoT)
seenAccents[6] = S.K.C.accent
check("Echo (Reaper): ripples and the source's kind and range", #S.view.marks == 1 and txt:find("STEPS  14M", 1, true) ~= nil and countVisible(root, "ngonv_xe1r") > 0, txt)
game.events = "SOUND|90|20|22|STEPS:0.9"
run(0.2)
local litSeg = 0
for k = 1, 24 do local r = named(root, "ngonv_xes" .. k); if onScreen(r) and r.opacity > 0.5 then litSeg = litSeg + 1 end end
check("Echo: a sound heard lights the compass where it came from", litSeg >= 1, litSeg)
check("Echo: SOUND events are read, not logged as unknown", not logText():find("kind SOUND", 1, true))
root, txt = inMode(6, 1, echoT)
check("Echo (Classic): NOISE meter, SOURCES row", txt:find("NOISE", 1, true) ~= nil and txt:find("SOURCES 1", 1, true) ~= nil and txt:find("ECHO LOCATOR", 1, true) ~= nil, txt)

-- Deep scan: few windows, the rest as tags, no overlap, Details as sent
local deepT = tgt(31, "H", 0.5, 0.5, 22, 0.6, "L", "Jackie") .. "\n" .. tgt(32, "H", 0.75, 0.3, 35, 0.6, "LW", "Gunner") .. "\n"
    .. tgt(33, "C", 0.3, 0.6, 6, 0.3, "", "Vendor") .. "\n" .. tgt(34, "N", 0.2, 0.3, 28, 0.3, "", "Guard") .. "\n" .. tgt(35, "V", 0.85, 0.7, 40, 0.2, "", "")
game.details = { ["31"] = "name=Jackie Welles;faction=Valentinos;bounty=2000" }
local function windowsShown(r)
    local out = {}
    for j = 1, 6 do local p = named(r, "ngonv_xw" .. j .. "p"); if onScreen(p) then out[#out + 1] = p end end
    return out
end
root, txt = inMode(7, 0, deepT)
seenAccents[7] = S.K.C.accent
local wins = windowsShown(root)
check("Deep (Reaper): three windows - looked-at, most dangerous, nearest", #wins == 3 and txt:find("Jackie Welles", 1, true) ~= nil
    and txt:find("Gunner", 1, true) ~= nil and txt:find("Vendor", 1, true) ~= nil, #wins .. " / " .. txt)
check("Deep: Details shown as sent (name as the title)", txt:find("VALENTINOS", 1, true) ~= nil and txt:find("BOUNTY", 1, true) ~= nil, txt)
check("Deep: without Details, the window shows what Targets() says", txt:find("LINE ON YOU", 1, true) ~= nil, txt)
check("Deep: the rest as small tags", countVisible(root, "ngonv_xt") >= 2 and txt:find("Guard  28M", 1, true) ~= nil, txt)
local overlap = false
for a = 1, #wins do for b = a + 1, #wins do
    local A, B = wins[a], wins[b]
    if A.x < B.x + B.w and A.x + A.w > B.x and A.y < B.y + B.h and A.y + A.h > B.y then overlap = true end
end end
check("Deep: windows never on each other", not overlap)
local inCross = false
for _, w in ipairs(wins) do if w.x < 1280 + 100 and w.x + w.w > 1280 - 100 and w.y < 720 + 100 and w.y + w.h > 720 - 100 then inCross = true end end
check("Deep: windows keep off the crosshair", not inCross)
game.state = state({ mode = 7, design = 0, flags = "C" })
run(0.3)
txt = visibleTexts(root)
check("Deep: in a fight the windows fold to one line", not txt:find("VALENTINOS", 1, true) and txt:find("Jackie Welles  \194\183  22M", 1, true) ~= nil, txt)
game.ui = "deepWindows=1"
root, txt = inMode(7, 1, deepT)
local brackets = 0
for _, w in ipairs(find(root, function(w) return (w.name or ""):match("^ngonv_xw%db%d$") ~= nil end)) do if onScreen(w) then brackets = brackets + 1 end end
check("Deep (Classic): the setting limits the windows (1), corner brackets on it", #windowsShown(root) == 1 and brackets == 4, #windowsShown(root) .. " / " .. brackets)
check("Deep (Classic): OBJECTS / HOSTILE rows, no ruler", txt:find("OBJECTS 5", 1, true) ~= nil and txt:find("HOSTILE 2", 1, true) ~= nil
    and not txt:find("AMPLIFICATION", 1, true), txt)
game.ui = ""
game.details = nil
root, txt = inMode(7, 0, deepT)
check("Deep: no Details() at all - said once, windows still drawn", select(2, logText():gsub("Details%(%) is not there", "")) <= 1 and #windowsShown(root) == 3)

-- ---------------------------------------------------------------- what System.reds actually sends
local se = P.state("1|4|0.12|2.5|0.8|0.3|0|0|1|0|0.4|1|1|CRKQ|12.0|2|0.30|4.00|1|2|64.0|1|20.0|Thermal")
check("System.reds' State: ampMax, from, to, power, powerState, powerMin, name", se and se.ampMax == 4 and se.power == 64
    and se.powerState == 1 and se.fromMode == 1 and se.toMode == 2 and se.powerMin == 20 and se.modeName == "Thermal"
    and se.flags.C and se.flags.K and se.flags.Q and se.phase == 4)
local ue = P.ui("overlay=1|design=0|palette=3|opacity=0.85|markSize=1.20|deepWindows=2|marksMode=2|e_marks=1|e_seen=0|e_edges=1"
    .. "|cMain=1.000,0.500,0.000|cThreat=0.000,0.800,1.000")
check("System.reds' Ui: every key known", #ue.unknown == 0, table.concat(ue.unknown, ","))
check("System.reds' Ui: switches, colours as r,g,b, windows, mark size", ue.e.marks and not ue.e.seen and ue.e.edges and ue.c.main[2] == 0.5
    and ue.c.threat[3] == 1 and ue.deepWindows == 2 and ue.markSize == 1.2)

-- custom palette from System.reds' colours; the threshold in State; Tell(); no charge when Ui says powerOn=0
game.ui = "palette=3|cMain=1.000,0.500,0.000"
game.targets = "1|H|0.50|0.50|23|0.6|L|"
game.state = state({ mode = 1, palette = 3, design = 1 }) .. ext({ power = 12, pstate = 2, pmin = 20 })
run(1)
check("custom palette: main is the player's", S.K and math.abs(S.K.C.main[1] - 1) < 1e-6 and math.abs(S.K.C.main[2] - 0.5) < 1e-6)
check("the switch-on threshold comes from State (powerMin 20)", S.st and S.st.powerMin == 20)
check("Tell(): the resolved design / palette told to the script half", game.told and game.told[1] == 1)
game.ui = "powerOn=0"
run(1)
check("Ui powerOn=0: no charge meter", not onScreen(named(select(2, rootsInHud()), "ngonv_power")))
game.ui = ""

-- refused for want of cybereyes (R + K)
game.state = state({ mode = 0, phase = 0, design = 0, flags = "RK" }) .. ext({ power = 80, pstate = 0 })
run(0.1)
txt = visibleTexts(select(2, rootsInHud()))
check("refused without cybereyes (R K): OPTIC MISSING over the glitch, said in the log", txt:find("MISSING", 1, true) ~= nil and logText():find("no cybereyes", 1, true) ~= nil, txt)
run(0.4)
check("... the words resolve to NO CYBEREYES", visibleTexts(select(2, rootsInHud())):find("NO CYBEREYES", 1, true) ~= nil, visibleTexts(select(2, rootsInHud())))
game.state = state({ mode = 0, phase = 0 }) .. ext({ power = 80 })
run(1.2)

-- Chrome scan from the engine's words
root, txt = inMode(4, 0, "1|H|0.45|0.5|18.0|0.70|SU|Elite|12.0||imp=SAN2,MNT0,FLS0\n2|N|0.6|0.45|30.0|0.40||Guard|40.0||imp=GOR0")
check("Chrome from System.reds' line (empty link, imp= codes): running first, two codes per mark, GOR", txt:find("SAN RUN  FLS", 1, true) ~= nil
    and not txt:find("MNT", 1, true) and txt:find("GOR", 1, true) ~= nil and #S.view.marks == 2, txt)
root, txt = inMode(4, 0, "1|H|0.45|0.5|18.0|0.70|S|Elite|12.0|cw=sandevistan,heart;run=sandevistan")
check("Chrome also reads implant words (cw= / run=)", txt:find("SAN RUN  HRT", 1, true) ~= nil, txt)

-- Net view from devices, net=trace and Links()
game.links = "n1|V|T|0.6000|0.4500|-1|-1\nk1|ap1|N|0.4000|0.4000|0.3000|0.3500"
root, txt = inMode(5, 0, "k1|K|0.4|0.4|15.0|0.10||Camera|10.0|ap1|dev=CAM;on=1;net=lobby_sub\nn1|H|0.6|0.45|20.0|0.50|XT|Netrunner|5.0|V|dev=RUN"
    .. "\np1|H|0.7|0.6|25.0|0.50||Ganger|15.0||dev=NPC")
check("Net from System.reds' lines: CAM on its subnet, a netrunner TRACING, OPTIC says TRACED", txt:find("CAM  LOBBY_SUB", 1, true) ~= nil
    and txt:find("RUNNER  TRACING", 1, true) ~= nil and txt:find("TRACED", 1, true) ~= nil, txt)
check("Net: an ordinary person (dev=NPC) is not a node", not txt:find("NPC", 1, true), txt)
check("Net: Links() drawn - the network link and the trace into V (to the bottom edge)", countVisible(root, "ngonv_xnl") == 2, countVisible(root, "ngonv_xnl"))
local ring = 0
for k = 1, 12 do for i = 1, 12 do local r = named(root, "ngonv_xn" .. i .. "t" .. k); if onScreen(r) and r.opacity > 0.5 then ring = ring + 1 end end end
check("Net: a trace of unknown progress runs four ticks round its netrunner", ring == 4, ring)
game.links = nil

-- Echo from Sounds()
game.events = ""
root, txt = inMode(6, 0, "s7|S|0.62|0.55|12.0|0|I|STEPS|45.0||snd=STEPS;lvl=0.60;age=0.5\ns8|S|-1|-1|30.0|0|I|GUNSHOT|190.0||snd=GUNSHOT;lvl=1.00;age=0.2")
check("Echo from System.reds' S lines: an on-screen source rippling with its kind and range", txt:find("STEPS  12M", 1, true) ~= nil, txt)
check("Echo: an off-screen sound goes to the compass list", S.view and #S.view.away == 1)
game.sounds = "7|footsteps|45.0|12.0|0.5|0.6|0.62|0.55"
root, txt = inMode(6, 0, "")
check("Echo: Sounds() stands in when Targets() has no sound", txt:find("FOOTSTEPS  12M", 1, true) ~= nil, txt)
game.sounds = nil

-- Deep scan: the engine's window choice and its Details keys, worded
game.details = { ["31"] = "name=Hiro;faction=Tyger Claws;threat=Elite lvl 12;health=80% armour 30;weapon=Kenshin;cyberware=Sandevistan (running);status=fighting, sees V;dist=22.0 m;id=31" }
root, txt = inMode(7, 0, "31|H|0.5|0.5|22.0|0.6|L|Hiro|0.0|p=0.90;win=look\n32|H|0.75|0.3|35.0|0.6|A|Gunner|30.0|p=0.70;win=threat\n33|C|0.3|0.6|6.0|0.3||Vendor|-20.0|p=0.20")
check("Deep: the script half's window choice is taken (2 windows, Vendor a tag)", #windowsShown(root) == 2 and txt:find("Vendor  6.0M", 1, true) ~= nil, txt)
check("Deep: System.reds' Details shown (faction, threat, health, cyberware; 6 rows)", txt:find("TYGER CLAWS", 1, true) ~= nil
    and txt:find("ELITE LVL 12", 1, true) ~= nil and txt:find("80% ARMOUR 30", 1, true) ~= nil and txt:find("SANDEVISTAN (RUNNING)", 1, true) ~= nil, txt)
check("Deep: dist and id are not rows (dist is in the sub line)", not txt:find("22.0 M", 1, true) and not txt:find("ID", 1, true), txt)
game.details = nil

-- every mode its own colour, and every mode built in both designs
local distinct = true
for a = 3, 7 do for b = a + 1, 7 do
    local A, B = seenAccents[a], seenAccents[b]
    if not A or not B or (math.abs(A[1] - B[1]) + math.abs(A[2] - B[2]) + math.abs(A[3] - B[3]) < 0.25) then distinct = false end
end end
check("modes 3-7: each its own accent colour", distinct)
check("modes 3-7: each built its own layer in both designs", allBuilt)
-- a switch into a mode with its own layer: the switch names it in its colour
game.state = state({ mode = 4, phase = 4, phaseT = 0.12, design = 1 }) .. ext({ phaseLen = 0.3, from = 4, to = 5 })
run(1 / 15)
_, root = rootsInHud()
check("switch chrome -> net (Classic): OPTICS MODE + NET VIEW, the net's widgets built", visibleTexts(root):find("NET VIEW", 1, true) ~= nil and S.K.layerOf == "net",
    visibleTexts(root))
game.targets = "1|H|0.50|0.50|23|0.6|L|"
game.state = state({ mode = 1, phase = 2 })
run(0.3)

-- ---------------------------------------------------------------- session end, CET reload
game.state = state({ mode = 1, phase = 2 })
run(0.3)
game.player = false
run(0.2)
check("session end: the overlay is removed", rootsInHud() == 0 and not S.built)
game.player = true
run(0.5)
check("next session: built again", rootsInHud() == 1)
ev.onShutdown()
check("CET reload / shutdown: removed", rootsInHud() == 0)
-- a CET reload that left a root behind: the next build removes it
local stale = newWidget("canvas"); stale.name = "ngonv_root"; stale:Reparent(hudWin, 0)
run(0.3)
check("a leftover root of a reload is removed before building", rootsInHud() == 1)

-- ---------------------------------------------------------------- errors, objects, limits
game.targets = "1|H|0.50|0.50|23|0.6|L|"
-- a State() that throws, then one that cannot be read: logged, the overlay hides, nothing breaks
game.throw = true
run(0.2)
check("a State() that throws is logged and hides the overlay", logText():find("error:", 1, true) ~= nil and not onScreen(select(2, rootsInHud())), logText())
game.throw = false
game.state = "1|2|garbage"
run(0.2)
check("a State() that cannot be read is logged once and hides the overlay", select(2, logText():gsub("could not be read", "")) == 1
    and not onScreen(select(2, rootsInHud())))
game.state = state()
run(0.2)
check("... and it comes back when State() is good again", onScreen(select(2, rootsInHud())))

local function holds(t, seen)
    seen = seen or {}
    if type(t) ~= "table" or seen[t] then return false end
    seen[t] = true
    if t == sysObj or t == PLAYER or rawget(t, SYS_TAG) then return true end
    for k, x in pairs(t) do if holds(k, seen) or holds(x, seen) then return true end end
    return false
end
check("the overlay keeps no game object (system, player) between frames", not holds(S))
local onlyPlain = true
for t in pairs(returnTypes) do if t ~= "string" then onlyPlain = false end end
check("the script half is read as strings only", onlyPlain)
check("only the contract's getters are asked of the system", #unknownCalls == 0, table.concat(unknownCalls, ","))

debug.sethook()
check("no function of the overlay near CET's limit of 60 outside variables", maxUp > 0 and maxUp < 45, maxUp .. " at " .. maxUpWhere)
local worst, worstFile = 0, ""
for _, f in ipairs(FILES) do
    local src = readAll(DIR .. f) or ""
    local nloc = 0
    for line in src:gmatch("[^\n]+") do
        local names = line:match("^local%s+([%w_,%s]+)")
        if names and not line:match("^local%s+function") then for _ in names:gmatch("[%w_]+") do nloc = nloc + 1 end
        elseif line:match("^local%s+function") then nloc = nloc + 1 end
    end
    if nloc > worst then worst, worstFile = nloc, f end
end
check("top-level locals per file far under LuaJIT's 200", worst < 120, worst .. " in " .. worstFile)
local nLines = select(2, logText():gsub("\n", ""))
check("the log stays short (a line per thing worth knowing)", nLines > 3 and nLines < 150, nLines)

-- the script half, when it is there: every method Lua calls exists
local redsSrc = ""
local lister = io.popen('dir /b /s "' .. REDS_DIR .. '*.reds" 2>nul')
if lister then
    for f in lister:lines() do redsSrc = redsSrc .. (readAll(f) or "") end
    lister:close()
end
if redsSrc:find("class NGONVSystem", 1, true) then
    local missing = {}
    for _, m in ipairs({ "State", "Targets", "Events" }) do if not redsSrc:find("func " .. m .. "%(") then missing[#missing + 1] = m end end
    check("every method Lua calls exists in the script half", #missing == 0 and redsSrc:find("class NGONVSystem", 1, true) ~= nil, table.concat(missing, ","))
else
    io.write("SKIP  the script half has no NGONVSystem yet: its method names are not checked\n")
end

io.write(string.format("\n%d passed, %d failed\n", passes, failures))
os.remove("night_vision.log")
if failures > 0 then error(failures .. " check(s) failed") end
