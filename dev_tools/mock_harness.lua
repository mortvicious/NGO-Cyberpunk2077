-- Offline mock test for the CombatAwareness HUD code: runs the real Lua files against stand-ins for the
-- game's API and reports errors. It cannot show what the HUD looks like - only that the code runs, what
-- text it would write, and where it would put things.
-- Globals expected: MOD_DIR (folder with the Lua files), OUT (report file).

local MOD_DIR = os.getenv("LF_MOD_DIR")
local OUT = os.getenv("LF_OUT")
package.path = MOD_DIR .. "\\?.lua;" .. package.path
math.atan2 = math.atan2 or math.atan

local report = {}
local function say(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end report[#report + 1] = table.concat(t, " ") end
local fails = 0
local function check(name, fn)
    local ok, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback("", 2) end)
    if ok then say("PASS ", name) else fails = fails + 1; say("FAIL ", name, "\n   ", err) end
end

-- ------------------------------------------------------------ ink widget stand-in
local UNKNOWN = {}
local WAPI = {}
local WMT = { __index = function(t, k)
    local f = WAPI[k]
    if f then return f end
    if type(k) == "string" and (k:match("^Set") or k:match("^Get") or k:match("^Is") or k == "Reparent") then
        UNKNOWN[k] = (UNKNOWN[k] or 0) + 1
        return function() return nil end
    end
    return nil
end }
local ALL = {}
local function widget(cls)
    local w = setmetatable({ kids = {}, tr = { X = 0, Y = 0 }, sc = { X = 1, Y = 1 }, op = 1, vis = true,
        mg = { left = 0, top = 0, right = 0, bottom = 0 }, cls = cls or "inkCanvasWidget" }, WMT)
    ALL[#ALL + 1] = w
    return w
end
WAPI.SetName = function(s, n) s.name = n end
WAPI.GetName = function(s) return { value = s.name } end
WAPI.Reparent = function(s, p, i) s.parent = p; if p then p.kids[#p.kids + 1] = s end end
WAPI.RemoveChild = function(s, c) for i, k in ipairs(s.kids) do if k == c then table.remove(s.kids, i) break end end c.parent = nil end
WAPI.GetNumChildren = function(s) return #s.kids end
WAPI.GetWidgetByIndex = function(s, i) return s.kids[i + 1] end
WAPI.SetTranslation = function(s, v) assert(type(v) == "table" and type(v.X) == "number" and type(v.Y) == "number" and v.X == v.X and v.Y == v.Y, "SetTranslation needs numbers") s.tr = v end
WAPI.GetTranslation = function(s) return s.tr end
WAPI.SetScale = function(s, v) assert(type(v) == "table" and type(v.X) == "number", "SetScale needs a vector") s.sc = v end
WAPI.GetScale = function(s) return s.sc end
WAPI.SetOpacity = function(s, v) assert(type(v) == "number" and v == v, "SetOpacity needs a number") s.op = v end
WAPI.GetOpacity = function(s) return s.op end
WAPI.SetVisible = function(s, v) assert(type(v) == "boolean", "SetVisible needs a boolean, got " .. type(v)) s.vis = v end
WAPI.IsVisible = function(s) return s.vis end
WAPI.GetParentWidget = function(s) return s.parent end
WAPI.GetMargin = function(s) return s.mg end
WAPI.GetRenderTransformPivot = function(s) return s.pv or { X = 0.5, Y = 0.5 } end
WAPI.SetRenderTransformPivot = function(s, v) s.pv = v end
WAPI.SetText = function(s, t) assert(type(t) == "string", "SetText needs a string, got " .. type(t)) s.text = t end
WAPI.GetText = function(s) return s.text end
WAPI.GetClassName = function(s) return { value = s.cls } end
WAPI.SetSize = function(s, a, b)
    if type(a) == "table" then s.size = { a.X, a.Y } else s.size = { a, b } end
    assert(type(s.size[1]) == "number" and type(s.size[2]) == "number" and s.size[1] == s.size[1], "SetSize needs numbers")
end
WAPI.SetRotation = function(s, d) assert(type(d) == "number") s.rot = d end
WAPI.GetSize = function(s) return { X = s.size and s.size[1] or 0, Y = s.size and s.size[2] or 0 } end
WAPI.GetDesiredWidth = function(s) return s.text and #s.text * 13 or 0 end
for _, n in ipairs({ "SetAnchor", "SetInteractive", "SetAnchorPoint", "SetTintColor", "SetFontFamily", "SetFontStyle",
    "SetFontSize", "SetLetterCase", "SetFitToContent", "SetHorizontalAlignment", "GetAnchor", "GetWidgetByPathName", "GetWidget" }) do
    WAPI[n] = function() return nil end
end

-- kept, so a test can see what a widget was last given
WAPI.SetTintColor = function(s, v) assert(type(v) == "table", "SetTintColor needs a colour") s.tint = v end
WAPI.GetTintColor = function(s) return s.tint end
WAPI.SetFontStyle = function(s, v) s.style = v end
WAPI.GetFontStyle = function(s) return s.style end
WAPI.SetLetterCase = function(s, v) s.case = v end
WAPI.GetLetterCase = function(s) return s.case end

WAPI.SetAtlasResource = function(s, v) assert(type(v) == "table" and v.path, "SetAtlasResource needs a resource reference") s.atlas = v.path end
WAPI.SetTexturePart = function(s, v) assert(type(v) == "string" and v ~= "", "SetTexturePart needs a part name") s.part = v end
inkImage = { new = function() return widget("inkImageWidget") end }

inkCanvas = { new = function() return widget("inkCanvasWidget") end }
inkRectangle = { new = function() return widget("inkRectangleWidget") end }
inkText = { new = function() return widget("inkTextWidget") end }
local function enum(name) return setmetatable({}, { __index = function(t, k) local v = { value = k, enum = name }; rawset(t, k, v); return v end }) end
inkEAnchor = enum("inkEAnchor"); textLetterCase = enum("textLetterCase"); textHorizontalAlignment = enum("textHorizontalAlignment")
gamedataStatPoolType = enum("gamedataStatPoolType"); gamedataEquipmentArea = enum("gamedataEquipmentArea")
gamedataStatType = enum("gamedataStatType"); gamePSMCombat = enum("gamePSMCombat")
gamePSMDetailedLocomotionStates = enum("gamePSMDetailedLocomotionStates")
local ENUMN = { Sprint = 7, CrouchSprint = 9, InCombat = 1, Johnny = 1 }
function EnumInt(e) return type(e) == "table" and (ENUMN[e.value] or 0) or 0 end
HDRColor = { new = function(t) return t end }
Vector2 = { new = function(t) return { X = t.X, Y = t.Y } end }
inkMargin = { new = function(t) return t end }
function IsDefined(x) return x ~= nil end
TweakDBID = { new = function(s) return { id = s } end }
ItemID = { IsValid = function() return false end }

-- ------------------------------------------------------------ game stand-in
local VW = widget("inkVirtualWindow")
local LAYER = { GetVirtualWindow = function() return VW end, GetGameControllers = function() return {} end }
local FACTS = {}
local QS = { GetFactStr = function(_, n) return FACTS[n] or 0 end, SetFactStr = function(_, n, v) assert(type(v) == "number", "fact value must be a number") FACTS[n] = v end }
local SYSTEMS = {}
local STATE = { sprint = false, combat = false, hp = 80 }
local PLAYER = {
    GetEntityID = function() return { hash = 1 } end,
    GetWorldPosition = function() return { x = 10, y = 20, z = 3 } end,
    IsPlayer = function() return true end,
    GetActiveWeapon = function() return nil end,
}
local DEFS = { PlayerStateMachine = { LocomotionDetailed = "loco", Combat = "combat" } }
local BB = { GetInt = function(_, id) if id == "loco" then return STATE.sprint and 7 or 0 end if id == "combat" then return STATE.combat and 1 or 0 end return 0 end }
-- the cloak's own clock as the script hands it to Lua: { seconds left, full length } (STATE.camoLeft; -1 = no clock)
LFCombatAwareness = { EffectTimes = function(_, tag)
    if STATE.cloaked == nil or STATE.cloaked ~= tag then return {} end
    return { STATE.camoLeft or -1, -1 }
end }
Game = setmetatable({
    GetInkSystem = function() return { GetLayer = function() return LAYER end } end,
    GetSettingsSystem = function() return { GetVar = function() return { GetValue = function() return "2560x1440" end } end } end,
    GetCameraSystem = function() return { GetActiveCameraForward = function() return { x = 0.3, y = 0.9, z = 0 } end } end,
    NameToString = function(n) return type(n) == "table" and n.value or tostring(n) end,
    GetQuestsSystem = function() return QS end,
    GetScriptableSystemsContainer = function() return { Get = function(_, name) return SYSTEMS[name] end } end,
    GetPlayer = function() return PLAYER end,
    GetAllBlackboardDefs = function() return DEFS end,
    GetBlackboardSystem = function() return { GetLocalInstanced = function() return BB end } end,
    GetStatPoolsSystem = function() return {
        IsStatPoolAdded = function(_, _, t) return t.value == "SandevistanCharge" and STATE.charge ~= nil end,
        GetStatPoolValue = function(_, _, t)
            if t.value == "Health" then return STATE.hp end
            if t.value == "Memory" then return STATE.ram or 4 end
            if t.value == "SandevistanCharge" then return STATE.charge or 0 end
            if t.value == "OpticalCamoCharges" then return STATE.camo or 100 end
            return 4
        end,
        GetStatPoolMaxPointValue = function(_, _, t)
            if t.value == "Health" then return 100 end
            if t.value == "Memory" then return STATE.ramMax or 8 end
            return 8
        end } end,
    GetMountedVehicle = function() return nil end,
    -- the cloak on V, as the game hands it out by tag: its own clock (STATE.camoLeft; -1 = none) and full length
    -- (asking the game for effect objects is an error here: Lua must only get numbers - see LFCombatAwareness below)
    GetStatusEffectSystem = function() return {
        GetAppliedEffectsWithTag = function() error("status-effect objects must not be fetched into Lua") end } end,
    GetStatsSystem = function() return { GetStatValue = function(_, _, t) return t.value == "OpticalCamoDuration" and (STATE.camoDur or 0) or 0 end } end,
    -- time dilation: STATE.dil = nil (time runs normally) or { v = time scale, reason = "sandevistan" / ... }
    GetTimeSystem = function() return {
        IsTimeDilationActive = function(_, r) return STATE.dil ~= nil and (r == nil or r == STATE.dil.reason) end,
        GetActiveTimeDilation = function() return STATE.dil and STATE.dil.v or 1 end } end,
}, { __index = function(_, k) return function() error("Game." .. tostring(k) .. " is not mocked") end end })
TweakDB = { GetRecord = function(_, id) return {
    Affiliation = function() return { Type = function() return { value = id } end } end,
    DisplayName = function() return "name of " .. tostring(id) end,
    IconPath = function() return STATE.icon or "" end,
    Tags = function() return (tostring(id):find("Shard") and { { value = "Shard" } }) or {} end } end }
TDBID = { ToStringDEBUG = function(id) return tostring(id) end }
Game.GetLocalizedTextByKey = function(k) return (tostring(k):gsub("^name of Items%.", "")) end
Game.GetLocalizedText = function(s) return ({ ["LocKey#1210"] = "Street Cred", ["LocKey#40364"] = "Level" })[s] or s end

-- ------------------------------------------------------------ tests
local logs = {}
local function log(s) logs[#logs + 1] = s end
local function textOf(prefix)   -- what the labels whose name starts with prefix say
    local out = {}
    for _, w in ipairs(ALL) do
        if w.name and w.name:sub(1, #prefix) == prefix and not w.name:match("_sh$") and w.text and w.text ~= "" then
            out[#out + 1] = string.format("%s=%q@%d,%d", w.name, w.text, math.floor(w.tr.X), math.floor(w.tr.Y))
        end
    end
    return table.concat(out, "\n      ")
end
local function byName(name) for _, w in ipairs(ALL) do if w.name == name then return w end end end

local U, corpcam, bodyhud, hudfit, tally
check("load modules", function()
    U = require("inkutil"); corpcam = require("corpcam"); bodyhud = require("bodyhud")
    hudfit = require("hudfit"); tally = require("tally")
end)

local cfg = { textScale = 0.65, corpRange = 150, callScale = 0.85, fit = {}, fitOn = true, panelScale = 1, panelOpacity = 0.85,
    panelLift = 70, compassPalette = 0, feedStillTime = 0.5 }
local function ctxOf(over)
    local c = {
        player = PLAYER, blips = { { angle = 0.2, level = 0.5 } }, locText = "JIG-JIG ST", harvest = 3, combat = false, nv = false, log = log,
        heading = 123, trDx = 0, trHidden = false,
        factions = { "Scavengers", "Hostile", "~", "Arasaka", "TygerClaws" },
        situ = { "war|Scavengers|TygerClaws|3|4", "onv|Scavengers||2|", "bodies||5||", "ncpd||2||" },
        last = { "Scav Butcher", "Scavengers", "2", "31", "0.6", "40", "2", "0", "14.2", "2", "10", "20", "5", "1" },
        corp = {},
        comms = { kind = nil, w = 0, h = 0 },
        tally = { total = 412, faction = "Scavengers", count = 87 },
    }
    for i = 1, 9 do
        c.corp[i] = { x = 10 + i * 4, y = 22 + i * 3, z = 3, state = i % 3, fi = (i % 2 == 0) and 0 or 4, hp = 0.1 * i, armor = 20 * i,
            rank = i % 6, weapon = i % 3, netrunner = i == 2, boss = i == 5, level = 20 + i }
    end
    for k, v in pairs(over or {}) do c[k] = v end
    return c
end

check("reaper: build + several updates (full field)", function()
    for _ = 1, 12 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(U.bay and U.bay.x and U.bay.y, "U.bay not set by reaper.build")
    say("   comms bay content origin (px):", U.bay.x, U.bay.y)
    say("   status block:\n     ", textOf("lfr_g"), "\n     ", textOf("lfr_k"), "\n     ", textOf("lfr_l"))
    say("   roster:\n     ", textOf("lfr_r"))
    say("   card:\n     ", textOf("lfr_c"))
end)
check("reaper: call in the bay, then gone (last mark slides and returns)", function()
    local lm = byName("lfr_lmp")
    local y0 = lm.tr.Y
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ comms = { kind = "call", w = 292, h = 289 } })) end
    local plate = byName("lfr_cmp")
    assert(plate.vis == true, "comms plate not shown")
    say("   comms plate:", plate.tr.X, plate.tr.Y, "size", plate.size[1], plate.size[2], "| head:", byName("lfr_cmh").text)
    say("   last mark plate y:", y0, "->", lm.tr.Y)
    assert(lm.tr.Y > y0, "last mark did not slide down")
    assert(lm.tr.Y >= plate.tr.Y + plate.size[2], "last mark overlaps the comms bay")
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ comms = { kind = "ring", w = 420, h = 160 } })) end
    say("   ringing: head", byName("lfr_cmh").text, "| last mark y", lm.tr.Y)
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(plate.vis == false and lm.tr.Y == y0, "bay did not close / last mark did not return")
end)
check("reaper: empty field, no tally, no last mark, night vision on", function()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ corp = {}, tally = false, last = false, situ = {}, nv = true, blips = {} })) end
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ corp = {}, tally = { total = 5 }, situ = {} })) end
    say("   ledger with no single faction:\n     ", textOf("lfr_lslain"), textOf("lfr_kmark"), textOf("lfr_lmark"))
end)
check("reaper: rebuild after reset keeps working", function()
    corpcam.reset()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ comms = { kind = "bird", w = 300, h = 110 } })) end
    corpcam.reset()
end)
check("reaper: the spine - rest, Kerenzikov, Sandevistan, menu slow-down, back to rest", function()
    local reaper = require("reaper")
    local now = 100
    reaper.clock = function() return now end
    local function run(sec) for _ = 1, math.floor(sec * 60) do now = now + 1 / 60; corpcam.update(cfg, 1 / 60, "reaper", ctxOf()) end end
    local function last(name) local r; for _, w in ipairs(ALL) do if w.name == name then r = w end end return r end
    local function peak(prefix) local mx = 0; for i = 1, 14 do mx = math.max(mx, last(prefix .. i).op) end return mx end
    corpcam.reset(); STATE.dil = nil; run(1)
    local g = last("lfr_spine"); assert(g, "spine group missing")
    assert(peak("lfr_spt") == 0 and g.sc.X == 1 and last("lfr_spp").op == 0, "spine must rest when time runs normally")
    say("   at rest: group at", g.tr.X, g.tr.Y, "scale", g.sc.X)
    STATE.dil = { v = 0.5, reason = "kereznikov" }; run(2)
    local kGlow, kHalo, kName, kPct = peak("lfr_spt"), peak("lfr_sph"), last("lfr_spn").text, last("lfr_spp").text
    local kScale = 0; for _ = 1, 60 do run(1 / 60); kScale = math.max(kScale, g.sc.X) end
    STATE.dil = nil; run(1.5)
    STATE.dil = { v = 0.15, reason = "sandevistan" }; run(2)
    local sGlow, sHalo, sName, sPct = peak("lfr_spt"), peak("lfr_sph"), last("lfr_spn").text, last("lfr_spp").text
    local sScale, sMin = 0, 9; for _ = 1, 60 do run(1 / 60); sScale = math.max(sScale, g.sc.X); sMin = math.min(sMin, g.sc.X) end
    say(string.format("   Kerenzikov  %s %s: core %.2f halo %.2f, swells to x%.3f", kName, kPct, kGlow, kHalo, kScale))
    say(string.format("   Sandevistan %s %s: core %.2f halo %.2f, throbs x%.3f - x%.3f", sName, sPct, sGlow, sHalo, sMin, sScale))
    assert(kName == "KERENZIKOV" and kPct == "-50%" and sName == "SANDEVISTAN" and sPct == "-85%", "readout wrong")
    assert(kGlow > 0.1 and sGlow > kGlow * 1.8 and sHalo > kHalo * 3, "Sandevistan must glow much more than Kerenzikov")
    assert(sScale > kScale and sScale > 1.1 and sScale < 1.35 and sMin >= 1, "heartbeat swell out of range")
    assert(last("lfr_spp").op > 0.9 and last("lfr_spr11").op > 0, "readout / rails not lit")
    STATE.dil = { v = 0.05, reason = "radial" }; run(1.5)       -- weapon wheel: a menu, not V
    assert(peak("lfr_spt") == 0, "menu time dilation must not light it")
    STATE.dil = nil; run(1.5)
    assert(peak("lfr_spt") == 0 and peak("lfr_sph") == 0 and g.sc.X == 1 and g.tr.X == math.floor(150 * 0.47), "did not return to rest")
    for i = 1, 6 do assert(last("lfr_spg" .. i).op == 0, "glitch slice left on") end
    local spines = 0; for _, w in ipairs(ALL) do if w.name == "lfr_spine" then spines = spines + 1 end end
    cfg.reaperEmblem = 0; corpcam.reset(); STATE.dil = { v = 0.15, reason = "sandevistan" }; run(0.5)   -- switched off
    local after = 0; for _, w in ipairs(ALL) do if w.name == "lfr_spine" then after = after + 1 end end
    assert(after == spines, "switched off, but a spine was built")
    cfg.reaperEmblem, cfg.reaperEmblemPlace = 1, 5; corpcam.reset(); run(0.5); assert(last("lfr_spine").tr.X < 0, "right margin")
    cfg.reaperEmblem, cfg.reaperEmblemPlace = nil, nil; STATE.dil = nil; corpcam.reset()
    reaper.clock = os.clock
end)

check("reaper: the emblem from the icon texture - small on the bottom line and still (colour and glitches only), large places, installed Sandevistan", function()
    local reaper, emblem, icons = require("reaper"), require("emblem"), require("reaper_icons")
    local now = 300
    reaper.clock = function() return now end
    local combat = false
    local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do now = now + 1 / 60; corpcam.update(cfg, 1 / 60, "reaper", ctxOf({ combat = combat })) end end
    local function last(name) local r; for _, w in ipairs(ALL) do if w.name == name then r = w end end return r end
    local function count(name) local n = 0; for _, w in ipairs(ALL) do if w.name == name then n = n + 1 end end return n end
    local function hot() local mx = 0; for i = 1, 16 do mx = math.max(mx, last("lfr_em_h" .. i).op) end return mx end
    local function depot(name) return { GetResourceDepot = function() return { ResourceExists = function(_, r) return r.path == name end } end } end
    ResRef = { FromString = function(s) return { path = s } end }
    local m = U.metrics(cfg)
    local brainH = math.floor(math.floor(m.gap * (cfg.panelScale or 1)) * 2.9)   -- as bodyhud.lua sizes the RAM brain
    -- the archive is not loaded: the drawn spine stands in, and the log says why, once
    cfg.reaperEmblem, cfg.reaperEmblemPlace = 3, nil
    GameInstance = nil; emblem.forget()
    local spines = count("lfr_spine")
    corpcam.reset(); STATE.dil = nil; run(0.5)
    assert(count("lfr_spine") == spines + 1 and count("lfr_em") == 0, "without the texture the drawn spine must be used")
    local why; for i = 1, #logs do if logs[i]:find("^emblem:") then why = logs[i] end end
    assert(why, "the log must say why the drawn spine is used")
    say("   archive missing ->", tostring(why))
    -- the archive of an earlier build holds an atlas of another name: it must count as not there
    GameInstance = depot("localfixes\\reaper\\reaper_icons.inkatlas"); emblem.forget()
    corpcam.reset(); run(0.5)
    assert(icons.atlas ~= "localfixes\\reaper\\reaper_icons.inkatlas" and count("lfr_spine") == spines + 2 and count("lfr_em") == 0,
        "an archive of an earlier build must not be used")
    -- the archive is there: by default the small coil on the bottom line, just left of the REAPER-NET text
    GameInstance = depot(icons.atlas); emblem.forget()
    corpcam.reset(); run(1)
    local g, line = last("lfr_em"), last("lfr_br")
    assert(g and count("lfr_spine") == spines + 2, "emblem not built, or the spine built as well")
    assert(last("lfr_em_b1").part == "coil_s_b00" and last("lfr_em_h16").part == "coil_s_b15" and last("lfr_em_gl").part == "coil_s_glow"
        and last("lfr_em_sa").part == "coil_s" and last("lfr_em_b1").atlas == icons.atlas, "wrong texture parts")
    assert(count("lfr_em_t1") == 0 and count("lfr_em_tr") == 0, "no after-images may be built")
    local disp, half = g.sc.X, 56 * g.sc.X
    local edge = -(m.IX + line:GetDesiredWidth())      -- where the line's text starts, from the right edge
    say(string.format("   bottom line: coil %.0f px tall (RAM brain %.0f), middle %.0f / %.0f from the bottom-right corner; the line's text starts at %.0f",
        112 * disp, brainH, g.tr.X, g.tr.Y, edge))
    assert(math.abs(112 * disp - brainH) < 0.01, "not as tall as the RAM brain")
    assert(line.text == "REAPER-NET  ::  SILENT RUNNING" and g.tr.X + half < edge and g.tr.X + half > edge - 40, "not just left of the bottom line's text")
    assert(g.tr.Y + half >= -m.IY and g.tr.Y + half <= -m.IY + 6, "does not stand on the bottom line")
    assert(last("lfr_em_b1").op == 0 and hot() == 0 and last("lfr_em_gl").op == 0 and last("lfr_eml").op == 0, "must be gone while time runs normally")
    assert(last("lfr_eml").tr.X < g.tr.X - half and last("lfr_eml").tr.Y == -m.IY, "the readout must continue the line, left of the glyph")
    -- a fight makes the line longer: the glyph makes room, and comes back
    local x0 = g.tr.X
    combat = true; run(1)
    assert(line.text == "REAPER-NET  ::  HARVEST IN PROGRESS" and g.tr.X < x0 and g.tr.X + half < -(m.IX + line:GetDesiredWidth()), "must move left when the line grows")
    combat = false; run(1)
    assert(g.tr.X == x0, "must come back when the line shrinks")
    -- a dodge warms it, a Sandevistan sets it ablaze; it never turns or swells
    STATE.dil = { v = 0.5, reason = "kereznikov" }; run(2)
    local kHot, kGlow, kBase, kText = hot(), last("lfr_em_gl").op, last("lfr_em_b1").op, nil
    for _ = 1, 40 do run(1 / 60); local t = last("lfr_eml").text; if t == "KERENZIKOV  //  -50%" then kText = t end end
    STATE.dil = nil; run(1.5)
    assert(hot() == 0 and last("lfr_em_b1").op == 0 and g.sc.X == disp, "must be gone again after the dodge")
    STATE.charge = 64
    STATE.dil = { v = 0.15, reason = "sandevistan" }; run(2)
    local sHot, sGlow = hot(), last("lfr_em_gl").op
    local still, torn, split, sText, garbled, reach = true, false, false, nil, false, 0
    for _ = 1, 180 do
        run(1 / 60)
        if g.sc.X ~= disp or g.sc.Y ~= disp or g.rot ~= nil then still = false end
        for i = 1, 16 do
            local dx = math.abs(last("lfr_em_h" .. i).tr.X + 56)
            if dx > 0 then torn = true; reach = math.max(reach, dx) end
        end
        if last("lfr_em_sa").op > 0 then split = true end
        local t = last("lfr_eml").text
        if t == "SANDEVISTAN  //  -85%" then sText = t elseif t ~= "" then garbled = true end
    end
    local bar, fill = last("lfr_emt"), last("lfr_emf")
    say(string.format("   Kerenzikov %s: bands %.2f over bone %.2f, halo %.2f", tostring(kText), kHot, kBase, kGlow))
    say(string.format("   Sandevistan %s: bands %.2f, halo %.2f, bands torn up to %.0f of 112 px, charge bar %.0f of %.0f px",
        tostring(sText), sHot, sGlow, reach, fill.size[1], bar.size[1]))
    assert(kText and sText, "readout wrong")
    assert(kHot > 0.1 and kBase > 0.5 and sHot > kHot * 1.8 and sGlow > kGlow * 3, "a Sandevistan must glow much more than a Kerenzikov")
    assert(still, "the emblem must not turn or swell")
    assert(torn and split and garbled and reach < 30, "no glitch seen in three seconds of Sandevistan, or bands torn too far")
    assert(math.abs(fill.size[1] - 0.64 * bar.size[1]) <= 1 and fill.op > 0.9, "charge bar wrong")
    assert(bar.tr.X + bar.size[1] <= g.tr.X - half and bar.tr.Y > -m.IY, "the charge bar must sit under the readout, left of the glyph")
    STATE.dil = { v = 0.05, reason = "radial" }; run(1.5)       -- weapon wheel: a menu, not V
    assert(hot() == 0, "menu time dilation must not light it")
    STATE.dil = nil; run(1.5)
    assert(hot() == 0 and last("lfr_em_gl").op == 0 and last("lfr_em_sa").op == 0 and last("lfr_eml").op == 0
        and fill.op == 0 and g.sc.X == disp and g.tr.X == x0, "did not return to rest")
    for i = 1, 16 do assert(last("lfr_em_h" .. i).tr.X == -56 and last("lfr_em_b" .. i).tr.X == -56, "a band was left torn") end
    -- set to stay on screen: dim at rest, and still
    cfg.reaperEmblemIdle = true; corpcam.reset(); run(1.5)
    g = last("lfr_em")
    assert(last("lfr_em_b3").op > 0.3 and hot() == 0 and g.rot == nil, "at rest it must be dim and still")
    cfg.reaperEmblemIdle = nil
    -- the Sandevistan that is installed
    cfg.reaperEmblem = 2
    SYSTEMS["EquipmentSystem"] = { GetItemInEquipSlot = function(_, _, area) if area.value == "SystemReplacementCW" then return { id = "Items.Sandy" } end end }
    local oldValid = ItemID.IsValid
    ItemID.IsValid = function(id) return id ~= nil end
    STATE.icon = "cw_system_sandevistanc2"
    corpcam.reset(); run(0.5)
    assert(last("lfr_em_b1").part == "imp2_s_b00" and last("lfr_em_gl").part == "imp2_s_glow" and last("lfr_em_sa").part == "imp2_s", "installed model not shown: " .. tostring(last("lfr_em_b1").part))
    STATE.icon = "cw_system_sandevistanedgerunner"; run(6)
    assert(last("lfr_em_b1").part == "impe_s_b00", "a swapped implant must be picked up within a few seconds")
    SYSTEMS["EquipmentSystem"], ItemID.IsValid, STATE.icon = nil, oldValid, nil
    -- the spine in profile is thin: on the bottom line it stands a little taller than the brain
    cfg.reaperEmblem = 4; corpcam.reset(); run(0.5)
    g = last("lfr_em")
    say(string.format("   bottom line, spine: %.0f x %.0f px", 80 * g.sc.X, 160 * g.sc.X))
    assert(last("lfr_em_b1").part == "spine_s_b00" and 160 * g.sc.X > brainH * 1.2 and 160 * g.sc.X < brainH * 1.4, "spine on the bottom line: wrong size")
    -- the large places are still there, and as still: the coil left of the crosshair
    cfg.reaperEmblem, cfg.reaperEmblemPlace = 3, 1
    corpcam.reset(); run(0.5)
    g = last("lfr_em")
    local d1 = g.sc.X
    say(string.format("   left of the crosshair: coil middle at %.0f / %.0f, %.0f px", g.tr.X, g.tr.Y, 320 * d1))
    assert(g.tr.X == math.floor(2560 * 0.37) and g.tr.Y == 720 and last("lfr_em_b1").part == "coil_b00", "not left of the crosshair")
    STATE.dil = { v = 0.15, reason = "sandevistan" }; run(2)
    still = true
    for _ = 1, 60 do run(1 / 60); if g.sc.X ~= d1 or g.rot ~= nil then still = false end end
    assert(still and hot() > 0.5 and last("lfr_eml").op > 0.9, "the large coil must light up and stay still")
    -- the spine in profile, in the right margin: narrow, two short lines under it
    cfg.reaperEmblem, cfg.reaperEmblemPlace = 4, 5
    corpcam.reset(); run(2)
    g = last("lfr_em")
    say(string.format("   spine in the right margin: middle at %.0f, %.0f px wide, readout %s / %s", g.tr.X, 176 * g.sc.X, last("lfr_eml").text, last("lfr_emn").text))
    assert(g.tr.X > 2560 - 150 and 176 * g.sc.X <= 150 and last("lfr_em_b1").part == "spine_b00", "spine not fitted into the margin")
    assert(last("lfr_emn").text == "SANDEVISTAN", "margin readout wrong")
    cfg.reaperEmblem, cfg.reaperEmblemPlace = nil, nil
    STATE.dil, STATE.charge = nil, nil
    GameInstance = nil; emblem.forget(); corpcam.reset()
    reaper.clock = os.clock
end)

check("reaper: the shroud - camos on a clock and camos that run on their charge; the HUD ghosts; who sees through; low, torn / dropped / spent, recharge, ready", function()
    local reaper, emblem, icons, shroud = require("reaper"), require("emblem"), require("reaper_icons"), require("shroud")
    local now = 700
    reaper.clock = function() return now end
    shroud.clock = function() return now end
    local hooks, oldObserve = {}, ObserveAfter
    ObserveAfter = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
    -- V's status effects, as the game answers for them: STATE.cloaked = the tag V is cloaked by (or nil),
    -- STATE.camoLeft = seconds on the cloak's own clock (-1: it has none), STATE.camo = its charge pool in %
    StatusEffectSystem = { ObjectHasStatusEffectWithTag = function(_, tag) return STATE.cloaked ~= nil and STATE.cloaked == tag end }
    shroud.install(log)
    local applied, removed = hooks["PlayerPuppet.OnStatusEffectApplied"], hooks["PlayerPuppet.OnStatusEffectRemoved"]
    assert(applied and removed, "status-effect hooks not registered")
    local function foes(seers)
        local t = {}
        for i = 1, 5 do
            t[i] = { x = 10 + i * 4, y = 22 + i * 3, z = 3, state = 2, fi = 0, hp = 0.5, armor = 20, rank = 1, weapon = 2, level = 20,
                seesCamo = seers[i] == true }
        end
        return t
    end
    local corp, combat, view = foes({}), false, nil
    local function run(sec)
        for _ = 1, math.floor(sec * 60 + 0.5) do
            now = now + 1 / 60
            if STATE.cloaked then
                if (STATE.camoLeft or -1) > 0 then STATE.camoLeft = math.max(0.001, STATE.camoLeft - 1 / 60) end
                if STATE.camoDrain then STATE.camo = math.max(0, STATE.camo - STATE.camoDrain / 60) end
            end
            view = shroud.tick(PLAYER)
            corpcam.update(cfg, 1 / 60, "reaper", ctxOf({ combat = combat, shroud = view, corp = corp,
                tally = { total = 412, faction = "Scavengers", count = 87, unseen = 3 } }))
        end
    end
    local function last(name) local r; for _, w in ipairs(ALL) do if w.name == name then r = w end end return r end
    local function count(name) local n = 0; for _, w in ipairs(ALL) do if w.name == name then n = n + 1 end end return n end
    local function depot(name) return { GetResourceDepot = function() return { ResourceExists = function(_, r) return r.path == name end } end } end
    local function roster() local t = {}; for i = 1, 5 do t[#t + 1] = last("lfr_r" .. i).text end return table.concat(t, " | ") end
    local function said(what, from) for i = from or 1, #logs do if logs[i]:find(what, 1, true) then return logs[i] end end end
    local function cloak(tag, left, pool) STATE.cloaked, STATE.camoLeft, STATE.camo, STATE.camoDrain = tag, left, pool or 100, nil; applied(PLAYER, {}) end
    local function uncloak() STATE.cloaked = nil; removed(PLAYER, {}) end
    local TAG = "CamoActiveOnPlayer"
    ResRef = { FromString = function(s) return { path = s } end }
    GameInstance = depot(icons.atlas); emblem.forget()
    local m = U.metrics(cfg)
    cfg.reaperEmblem, cfg.reaperEmblemPlace = 3, nil
    STATE.camo, STATE.camoLeft, STATE.cloaked, STATE.camoDrain, STATE.dil = 100, 10, nil, nil, nil
    shroud.reset(); corpcam.reset(); run(1)
    local root, over, hood, line = last("lfCorpCam"), last("lfCorpCamOver"), last("lfr_sh"), last("lfr_br")
    local function hidden() return last("lfr_sh_b1").op == 0 and last("lfr_sh_h16").op == 0 and last("lfr_sh_gl").op == 0 end
    assert(hood and hidden() and last("lfr_shl").op == 0 and root.op == 1 and view == nil, "nothing may show without camo")
    assert(last("lfr_sh_b1").part == "hood_s_b00" and last("lfr_sh_gl").part == "hood_s_glow", "wrong glyph")
    assert(line.parent == over and hood.parent == over and last("lfr_em").parent == over and last("lfr_title").parent == root,
        "the bottom line, the emblem and the shroud belong on the upper layer, the rest under it")
    assert(last("lfr_lstealth").text:find("UNSEEN 0003", 1, true), "the save's unseen kills must show on the STEALTH row: " .. tostring(last("lfr_lstealth").text))
    assert(said("shroud: on the bottom line, with its hood"), "the log must say that the shroud is there")
    -- some other status effect is not a cloak
    applied(PLAYER, {}); run(0.5)
    assert(view == nil and hidden(), "another status effect must not start it")
    -- the stock camo: on a clock of its own (10 s here)
    local from = #logs
    cloak(TAG, 10); run(1)
    assert(view and view.phase == "on" and view.timed, "the camo's status effect must start it")
    local half = 56 * hood.sc.X
    local x0 = hood.tr.X
    say(string.format("   cloaked (on a clock): %s | %s | hood %.0f px, middle %.0f / %.0f from the corner | HUD at %.2f, dock at %.2f | title %s",
        last("lfr_shl").text, line.text, 112 * hood.sc.X, hood.tr.X, hood.tr.Y, root.op, over.op, last("lfr_title").text))
    assert(said("shroud: on (CamoActiveOnPlayer, on a clock", from), "the log must say what kind of camo came on")
    assert(last("lfr_sh_b1").op > 0.2 and last("lfr_shl").text:match("^SHROUD  //  0[89]%.%dS$") and last("lfr_shl").op == 1, "readout wrong: " .. tostring(last("lfr_shl").text))
    assert(line.text == "REAPER-NET  ::  UNSEEN" and last("lfr_title").text == ">> SYSTEM // GHOST", "the line and the title must name the shroud")
    assert(math.abs(root.op - 0.5) < 0.001 and over.op == 1, "the HUD must ghost to half, the dock must not")
    assert(x0 + half < -(m.IX + line:GetDesiredWidth()) and hood.tr.Y + half >= -m.IY and hood.tr.Y + half <= -m.IY + 6, "the hood must stand on the line, left of its text")
    assert(math.abs(112 * hood.sc.X - 112 * last("lfr_em").sc.X) < 0.01, "the hood must be as tall as the emblem")
    assert(last("lfr_shl").tr.X < x0 - half and last("lfr_shu").tr.Y < last("lfr_shl").tr.Y, "readout left of the hood, the second line above it")
    -- it empties from the top with its own clock, and wavers
    STATE.camoLeft = 6.2; run(0.2)
    local wavers = false
    for _ = 1, 30 do run(1 / 60); for i = 1, 16 do if last("lfr_sh_h" .. i).tr.X ~= -56 then wavers = true end end end
    say(string.format("   %.1f s of 10 left: %s, bar %.0f of %.0f px, top band %.2f, bottom band %.2f", STATE.camoLeft, last("lfr_shl").text,
        last("lfr_shf").size[1], last("lfr_sht").size[1], last("lfr_sh_h1").op, last("lfr_sh_h16").op))
    assert(last("lfr_shl").text:match("^SHROUD  //  05%.[4-7]S$"), "seconds left must be the cloak's own: " .. last("lfr_shl").text)
    assert(last("lfr_sh_h1").op == 0 and last("lfr_sh_h16").op > 0.9 and wavers, "the hood must empty from the top and waver")
    assert(math.abs(last("lfr_shf").size[1] - 0.55 * last("lfr_sht").size[1]) <= 4, "bar wrong")
    -- who sees through it, and kills made unseen
    assert(last("lfr_shu").text == "" and not roster():find("EYE", 1, true), "nobody sees through yet")
    corp = foes({ [2] = true, [4] = true }); run(0.5)
    say("   two see through:", last("lfr_shu").text, "| roster:", roster())
    assert(last("lfr_shu").text:match("^!!  2 SEE THROUGH  ::  %d+M$") and last("lfr_shu").op == 1, "the warning line is wrong: " .. last("lfr_shu").text)
    local _, eyes = roster():gsub("EYE  ", "")
    assert(eyes >= 1, "the enemy list must mark who sees through")
    corp = foes({}); assert(shroud.kill() and shroud.kill(), "kills while cloaked must count"); run(0.5)
    assert(last("lfr_shu").text == "REAPED UNSEEN  02", "this cloak's kills: " .. last("lfr_shu").text)
    -- a Sandevistan at the same time: the emblem takes its place, the hood moves left of it and comes back
    STATE.camoLeft = 9
    STATE.dil = { v = 0.15, reason = "sandevistan" }; run(1)
    local em = last("lfr_em")
    assert(hood.tr.X < x0 - 100 and em.tr.X > hood.tr.X and last("lfr_eml").op > 0.9, "the hood must make room for the lit emblem")
    assert(hood.tr.X + half < last("lfr_eml").tr.X - 100, "the hood must clear the emblem's readout")
    STATE.dil = nil; run(1.5)
    assert(hood.tr.X == x0, "the hood must come back when the emblem goes out")
    -- the last 3 seconds: red
    STATE.camoLeft = 2.4; run(0.5)
    assert(view.low == true and last("lfr_shl").tint.Red == U.REAPER.ember[1] and last("lfr_sh_h16").tint.Red == U.REAPER.blood[1], "low must turn it red")
    -- another effect ending is nothing; the cloak cut short is TORN, the HUD comes back, it refills to READY and goes
    removed(PLAYER, {}); run(0.1)
    assert(view and view.phase == "on", "another effect ending must not end it")
    from = #logs
    uncloak(); run(0.6)
    assert(view.phase == "after" and last("lfr_shl").text == "SHROUD  //  TORN" and last("lfr_shu").text == "REAPED UNSEEN  02", "must say TORN: " .. last("lfr_shl").text)
    assert(root.op == 1 and last("lfr_title").text == ">> SYSTEM // REAPER" and line.text == "REAPER-NET  ::  SILENT RUNNING", "the HUD must come back")
    assert(said("(TORN, 2 unseen kills)", from), "the log must say how it ended")
    for i = 1, 16 do assert(last("lfr_sh_h" .. i).op == 0, "no band may stay lit") end
    STATE.camo = 43; run(1.5)
    say("   after:", last("lfr_shl").text, string.format("| bands lit %.2f / %.2f", last("lfr_sh_h16").op, last("lfr_sh_h1").op))
    assert(view.phase == "recharge" and last("lfr_shl").text == "SHROUD  //  RECHARGING 43%" and last("lfr_sh_h16").op > 0.3 and last("lfr_sh_h1").op == 0, "recharge wrong: " .. last("lfr_shl").text)
    for i = 1, 16 do assert(last("lfr_sh_h" .. i).tr.X == -56, "a band was left torn") end
    STATE.camo = 100; run(0.5)
    assert(view.phase == "ready" and last("lfr_shl").text == "SHROUD  //  READY" and last("lfr_sh_gl").op > 0, "must say READY")
    run(2)
    assert(view == nil and hidden() and last("lfr_shl").op == 0 and last("lfr_shf").op == 0, "must be gone after READY")
    -- run to the end of its clock: SPENT
    cloak(TAG, 0.5); run(0.4)
    uncloak(); run(0.3)
    assert(last("lfr_shl").text == "SHROUD  //  SPENT", "must say SPENT: " .. last("lfr_shl").text)
    run(4)
    assert(view == nil, "must finish")

    -- a modded camo without a clock (StealthRunner's Lurker and Stamina camos, NightCorp's Black Ops camo):
    -- it holds while its charge does not drain ...
    from = #logs
    cloak(TAG, -1, 100); run(1.5)
    say("   no clock, charge full:", last("lfr_shl").text, string.format("| bar %.0f of %.0f px", last("lfr_shf").size[1], last("lfr_sht").size[1]))
    assert(view and view.phase == "on" and not view.timed and view.hold, "a camo without a clock must be recognised")
    assert(said("no clock - runs on its charge", from), "the log must say that it runs on its charge")
    assert(last("lfr_shl").text == "SHROUD  //  HOLDING" and last("lfr_sh_h1").op > 0.9 and last("lfr_shf").size[1] == last("lfr_sht").size[1], "holding wrong: " .. last("lfr_shl").text)
    -- ... and while the charge drains (5 % a second here) shows how long it will last, and empties with it
    STATE.camoDrain = 5; run(3)
    say(string.format("   no clock, draining 5%% a second, %.0f%% left: %s, bar %.0f of %.0f px", STATE.camo, last("lfr_shl").text, last("lfr_shf").size[1], last("lfr_sht").size[1]))
    local secs = tonumber(last("lfr_shl").text:match("^SHROUD  //  (%d+)S$"))
    assert(secs and math.abs(secs - STATE.camo / 5) <= 3, "seconds at the rate the charge drains: " .. last("lfr_shl").text)
    assert(math.abs(last("lfr_shf").size[1] - STATE.camo / 100 * last("lfr_sht").size[1]) <= 3 and last("lfr_sh_h1").op < 0.9, "the bar and the hood must follow the charge")
    -- let go with charge to spare: DROPPED; nearly empty: low, then SPENT
    uncloak(); run(0.3)
    assert(last("lfr_shl").text == "SHROUD  //  DROPPED", "must say DROPPED: " .. last("lfr_shl").text)
    STATE.camo = 100; run(4)
    cloak(TAG, -1, 30); STATE.camoDrain = 10; run(2.2)
    assert(view.low == true, "little charge left must be low")
    STATE.camo = 3; run(0.3)
    uncloak(); run(0.3)
    assert(last("lfr_shl").text == "SHROUD  //  SPENT", "an emptied charge must say SPENT: " .. last("lfr_shl").text)
    STATE.camo, STATE.camoDrain = 100, nil; run(4)
    -- a perk's short cloak carries another tag
    cloak("OpticalCamoGrapple", 2); run(0.5)
    assert(view and view.phase == "on", "a perk cloak must count")
    uncloak(); run(5)

    -- events can be missed: an end is noticed within 2 seconds, a start within 3; after a load V is asked at once
    cloak(TAG, 10); run(0.5)
    STATE.cloaked = nil; run(2.2)
    assert(view and view.phase ~= "on", "a missed end must be noticed")
    STATE.camo = 100; run(6)
    STATE.cloaked, STATE.camoLeft = TAG, 10; run(3.2)
    assert(view and view.phase == "on", "a missed start must be noticed within 3 seconds")
    uncloak(); run(6)
    shroud.reset(); STATE.cloaked, STATE.camoLeft = TAG, 10; run(0.3)
    assert(view and view.phase == "on", "a cloak that is already running must be found after a load")
    uncloak(); STATE.camo = 100; run(6)
    -- how far it ghosts is a setting; 1 = not at all
    cfg.reaperShroudGhost = 1; corpcam.reset(); run(0.3)
    cloak(TAG, 10); run(1)
    assert(last("lfCorpCam").op == 1 and last("lfr_shl").op == 1, "ghosting set to 1 must leave the HUD alone")
    uncloak(); run(6)
    cfg.reaperShroudGhost = nil
    -- an icon archive from before the hood: everything else is drawn from it, the shroud works without its glyph
    GameInstance = depot("localfixes\\reaper\\reaper_icons_v2.inkatlas"); emblem.forget()
    local hoods = count("lfr_sh")
    corpcam.reset(); run(0.5)
    assert(last("lfr_em_b1").atlas == "localfixes\\reaper\\reaper_icons_v2.inkatlas" and last("lfr_em_b1").part == "coil_s_b00", "the earlier archive must serve the glyphs it has")
    assert(count("lfr_sh") == hoods, "the hood is not in the earlier archive: it must not be built")
    cloak(TAG, 10); run(1)
    assert(last("lfr_shl").text:match("^SHROUD  //  ") and last("lfr_shl").op == 1 and last("lfCorpCam").op < 1, "the shroud must work without its glyph")
    uncloak(); run(6)
    assert(said("an earlier LocalFixes_ReaperIcons") and said("shroud: on the bottom line, without its hood"), "the log must say that an earlier archive is loaded")
    -- switched off: nothing is built, nothing ghosts, and the log says so
    GameInstance = depot(icons.atlas); emblem.forget()
    local labels = count("lfr_shl")
    hoods = count("lfr_sh")
    cfg.reaperShroud = false; corpcam.reset(); run(0.3)
    cloak(TAG, 10); run(1)
    assert(last("lfCorpCam").op == 1 and last("lfr_title").text == ">> SYSTEM // REAPER", "switched off, but the HUD ghosted")
    assert(count("lfr_sh") == hoods and count("lfr_shl") == labels, "switched off, but built")
    assert(said("shroud: switched off"), "the log must say that the shroud is switched off")
    uncloak(); run(0.5)
    cfg.reaperShroud = nil
    -- the game cannot be asked: said once, nothing breaks
    StatusEffectSystem = nil
    shroud.reset(); corpcam.reset(); run(4)
    assert(view == nil and said("can't be asked"), "a game that can't be asked must be reported, not crash")
    cfg.reaperEmblem, cfg.reaperEmblemPlace = nil, nil
    STATE.camo, STATE.camoLeft, STATE.cloaked, STATE.camoDrain = nil, nil, nil, nil
    ObserveAfter = oldObserve
    shroud.reset(); GameInstance = nil; emblem.forget(); corpcam.reset()
    reaper.clock, shroud.clock = os.clock, os.clock
end)

check("palette: Night City takes the game HUD's colours (HUD Painter's when it is there), bone and crimson comes back", function()
    local function last(name) local r; for _, w in ipairs(ALL) do if w.name == name then r = w end end return r end
    cfg.reaperPalette = 2
    HudPainterStorage = nil
    local src = U.reaperTheme(cfg)
    say("   without HUD Painter:", src)
    assert(U.REAPER.bone[1] == 0.3686 and U.REAPER.ash[1] == 1.1761 and U.REAPER.crimson[1] == 1.0, "stock game colours not taken")
    assert(U.PALETTES[8].main == U.REAPER.main and U.PALETTES[8].main[3] == 1.0, "the panel's palette must follow")
    -- HUD Painter's active preset (its Johnny colours are another theme and must be left out)
    local items = {}
    local names = { "Red", "ActiveRed", "MildRed", "CombatRedNoHDR", "Blue", "MildBlue", "DarkBlue", "MediumBlue", "Yellow", "Warning", "Neutral" }
    for i = 1, 14 do names[#names + 1] = "Filler" .. i end
    for i, n in ipairs(names) do
        items[#items + 1] = { name = "MainColors." .. n, type = { value = "Default" }, presetColor = { Red = i / 100, Green = 0.2, Blue = 0.3 } }
    end
    items[#items + 1] = { name = "MainColors.Blue", type = { value = "Johnny" }, presetColor = { Red = 9, Green = 9, Blue = 9 } }
    HudPainterStorage = { Get = function() return { GetActivePresetData = function() return items end } end }
    src = U.reaperTheme(cfg)
    say("   with HUD Painter:", src, string.format("| bone %.2f (its Blue), ash %.2f (its Red)", U.REAPER.bone[1], U.REAPER.ash[1]))
    assert(src:find("HUD Painter", 1, true) and U.REAPER.bone[1] == 0.05 and U.REAPER.ash[1] == 0.01 and U.REAPER.amber[1] == 0.09, "HUD Painter's colours not taken")
    corpcam.reset()
    for _ = 1, 12 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(last("lfr_title").tint.Red == 0.05 and last("lfr_kslain").tint.Red == 0.01, "the design must be drawn in the palette that is set")
    local told; for i = 1, #logs do if logs[i]:find("^palette: Night City") then told = true end end
    assert(told, "the log must name the palette")
    cfg.reaperPalette = nil; HudPainterStorage = nil
    src = U.reaperTheme(cfg)
    assert(src == "bone and crimson" and U.REAPER.bone[1] == 0.84 and U.REAPER.blood[1] == 0.97 and U.PALETTES[8].threat[1] == 0.70, "bone and crimson not restored")
    corpcam.reset()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(last("lfr_title").tint.Red == 0.84, "rebuilt in bone again")
    corpcam.reset()
end)

check("intake: loot, money and XP become Reaper lines; held during a fight; merged; faded out", function()
    local intake = require("intake")
    local hooks = {}
    Observe = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
    local now = 500
    intake._clock(function() return now end)
    intake.reset()
    intake.install(log)
    local q = {}
    local item, money, xp = hooks["ItemsNotificationQueue.PushItemNotification"], hooks["ItemsNotificationQueue.PushCurrencyNotification"], hooks["ItemsNotificationQueue.PushXPNotification"]
    assert(item and money and xp, "the three listeners must be registered")
    item(q, { id = "Items.Unity" }, { value = "Rare" }); item(q, { id = "Items.Unity" }, { value = "Rare" })
    item(q, { id = "Items.Skippy" }, { value = "LegendaryPlus" })
    item(q, { id = "Items.money" }, { value = "Common" }); item(q, { id = "Items.SomeShard" }, { value = "Common" })   -- never listed
    money(q, 1000, 5000); money(q, 250, 5250); money(q, 0, 5250)
    xp(q, 10, 90, 85, { value = "StreetCred" }, "LocKey#1210", nil, 3, false)
    assert(#intake.view(true) == 0, "nothing may be printed during a fight")
    now = now + 20
    local v = intake.view(false)
    local texts = {}
    for i, e in ipairs(v) do texts[i] = e.text .. (e.rare and " [rare]" or "") end
    say("   lines after the fight: " .. table.concat(texts, " | "))
    assert(#v == 4, "expected 4 lines, got " .. #v)
    assert(texts[1] == "+ UNITY  x2" and texts[2] == "+ SKIPPY [rare]" and texts[3] == "+ 1,250 E$" and texts[4] == "+ 85 STREET CRED", "wrong lines")
    money(q, -300, 4950)
    assert(intake.view(false)[3].text == "+ 950 E$", "money must merge into its line")
    now = now + 6.4; local f = intake.view(false); assert(f[1].a < 1 and f[1].a > 0, "old lines must be fading")
    now = now + 10; assert(#intake.view(false) == 0, "lines must go away")
    -- on screen through Reaper
    money(q, 42, 1); corpcam.reset()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ intake = intake.view(false) })) end
    local head, l1
    for _, w in ipairs(ALL) do if w.name == "lfr_inh" then head = w elseif w.name == "lfr_in1" then l1 = w end end
    say("   on screen: " .. tostring(head.text) .. " / " .. tostring(l1.text) .. " at " .. l1.tr.X .. "," .. l1.tr.Y)
    assert(head.text == ">> INTAKE" and l1.text == "+ 42 E$", "INTAKE not drawn")
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(head.text == "" and l1.text == "", "INTAKE must clear when there is nothing")
    intake._clock(os.clock); intake.reset(); corpcam.reset()
end)

check("wire: Stay Dead's cards become Reaper lines under the compass; queued, deduped, wrapped, faded out", function()
    local wire = require("wire")
    local hooks = {}
    ObserveAfter = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
    GetMod = function() return nil end
    wire.install(log)
    assert(next(hooks) == nil, "nothing may be listened to when the mod is not installed")
    GetMod = function(n) if n == "NightCityNemesis" then return {} end end
    local now = 900
    wire._clock(function() return now end)
    wire.reset()
    local touched = 0
    wire.onCard = function() touched = touched + 1 end
    wire.install(log)
    local pop, card = hooks["NightCityNemesis.NcnPopup.Show"], hooks["NightCityNemesis.NcnShowdown.ShowCardText"]
    assert(pop and card, "the two listeners must be registered")
    local d = { kind = "flatlined", gang = "tyger_claws", name = "Akira Sato", story = "He won't be rebuilt\nthis time.",
        meta = "TYGER CLAWS / FORMER CAPTAIN  //  FINAL DEATH", header = "" }
    wire.accept = false
    pop({}, d, 1.0)
    assert(wire.view() == nil and touched == 0, "nothing may be taken while the mod's own cards are left on")
    wire.accept = true
    pop({}, d, 1.0); pop({}, d, 1.0)    -- the mod asks again when its own card could not be built
    card({}, {}, "maelstrom", "Back for more", "Rook Vance", "BURNED. SHOT. BACK. " .. string.rep("He remembers every one of them and he has been counting. ", 3),
        "MAELSTROM / CAPTAIN  //  THREAT: 05", true, 1.0)
    pop({}, { kind = "down", name = "Mei", story = "No pulse... for now.", meta = "TYGER CLAWS / CAPTAIN", header = "Spared" }, 1.0)
    assert(touched == 4, "each card built must ask for an immediate look, got " .. touched)
    local v = wire.view()
    assert(v and v.head == "FLATLINED" and v.name == "Akira Sato" and v.hot == true and #v.lines == 1
        and v.lines[1] == "He won't be rebuilt this time.", "first card wrong")
    now = now + 4.3; v = wire.view()
    assert(v.head == "FLATLINED" and v.a < 1 and v.a > 0, "with more waiting, the first card must be fading after 4 s")
    now = now + 0.4; v = wire.view()
    assert(v.head == "BACK FOR MORE" and #v.lines == 2 and v.lines[2]:sub(-3) == "..." and #v.lines[1] <= 62 and #v.lines[2] <= 62, "second card / wrapping wrong")
    say("   second card: " .. v.head .. " / " .. v.name .. " / " .. v.lines[1] .. " / " .. v.lines[2] .. " / " .. v.meta)
    -- on screen through Reaper
    corpcam.reset()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ wire = wire.view() })) end
    local head, name, l2, meta
    for _, w in ipairs(ALL) do
        if w.name == "lfr_wih" then head = w elseif w.name == "lfr_win" then name = w elseif w.name == "lfr_wi2" then l2 = w elseif w.name == "lfr_wim" then meta = w end
    end
    say(string.format("   on screen: %s / %s at y %d, small print at y %d, others pushed down %d px", tostring(head.text), tostring(name.text), name.tr.Y, meta.tr.Y, U.bay.wireDrop or -1))
    assert(head.text == ">> WIRE // BACK FOR MORE" and name.text == "Rook Vance" and l2.text ~= "" and meta.text:find("THREAT"), "WIRE not drawn")
    assert(head.tr.X == 0 and meta.tr.Y > l2.tr.Y and (U.bay.wireDrop or 0) > 0, "WIRE layout wrong")
    now = now + 4.7; v = wire.view()
    assert(v.head == "SPARED" and v.hot == true, "a card's own header must win over its kind")
    now = now + 30; assert(wire.view() == nil, "cards must go away")
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(head.text == "" and name.text == "" and U.bay.wireDrop == 0, "WIRE must clear when there is nothing")
    wire._clock(os.clock); wire.reset(); wire.accept = false; wire.onCard = nil; corpcam.reset()
end)

check("feed: the minimap's own time and place are re-lettered for Reaper, kept that way, and put back", function()
    local feed = require("feed")
    local hooks = {}
    Observe = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
    feed.install()
    feed.setLogger(log)
    local root = widget()
    local loc = widget(); loc.name = "location"; loc:Reparent(root)
    local blob = widget("inkImageWidget"); blob.name = "shadowBlob"; blob:Reparent(loc)
    local place = widget("inkTextWidget"); place.name = "locationText"; place:Reparent(loc)
    local panel = widget(); panel.name = "timeAndSMS"; panel:Reparent(loc)
    local time = widget("inkTextWidget"); time.name = "timeText"; time:Reparent(panel)
    local BLUE = { Red = 0.37, Green = 0.96, Blue = 1.18, Alpha = 1 }
    local REG, LOWER = { value = "Regular" }, { value = "OriginalCase" }
    for _, w in ipairs({ place, time }) do w.tint, w.style, w.case = BLUE, REG, LOWER end
    feed.dress(true, 0.3)   -- no minimap yet: nothing to do, nothing breaks
    hooks["MinimapContainerController.OnInitialize"]({ GetRootCompoundWidget = function() return root end })
    feed.dress(true, 0.3)
    assert(place.tint.Red == 0.84 and time.tint.Red == 0.56, "time / place not re-coloured")
    assert(place.style == "Medium" and place.case.value == "UpperCase" and blob.tint == nil, "lettering not changed, or the wrong widget touched")
    place.tint = BLUE; feed.dress(true, 0.1)
    assert(place.tint == BLUE, "looked again too soon")
    feed.dress(true, 0.2)
    assert(place.tint.Red == 0.84, "the game's colour must be replaced again")
    feed.dress(false, 0.1)
    assert(place.tint == BLUE and time.tint == BLUE and place.style == REG and place.case == LOWER, "not put back when the design goes")
    feed.dress(true, 0.3); assert(time.tint.Red == 0.56)
    feed.shutdown()
    assert(place.tint == BLUE and time.style == REG, "not put back on shutdown")
    hooks["MinimapContainerController.OnUninitialize"]()
    feed.dress(true, 0.3)
end)

check("feed: the map holds for 3 s after V starts moving, breaking up, then drops; stopping in time keeps the link", function()
    local feed = require("feed")
    local hooks = {}
    Observe = function(cls, method, fn) hooks[cls .. "." .. method] = fn end
    feed.install()
    local root = widget()
    local map = widget(); map.name = "MiniMapContainer"; map:Reparent(root)
    hooks["MinimapContainerController.OnInitialize"]({ GetRootCompoundWidget = function() return root end })
    local pos = { x = 0, y = 0 }
    local player = { GetWorldPosition = function() return { x = pos.x, y = pos.y, z = 0 } end }
    local c = {}
    for k, v in pairs(cfg) do c[k] = v end
    c.feed, c.feedStillTime, c.feedMoveGrace = true, 0.5, 3.0
    local function step(move) if move then pos.x = pos.x + 0.3 end; feed.update(c, 0.1, player, false, false); return map.op end
    for _ = 1, 10 do step(false) end
    assert(map.op == 1, "standing still: the map is on")
    local status, note = byName("lfFeedStatus"), byName("lfFeedOk")
    -- moving for 2.8 s: the map is still there most of the time, but no longer steady
    local shown, steady = 0, 0
    for _ = 1, 28 do
        local op = step(true); if op >= 0.45 then shown = shown + 1 end; if op == 1 then steady = steady + 1 end
        -- one thing at a time (2026-12-02): while the link holds, no readout over the map; a note beside it
        assert(not status.vis, "while the link holds the readout must not cover the map")
        assert(note.vis, "while the link holds a small note sits beside the map")
    end
    assert(shown >= 15, "the map must mostly stay on while the link holds (" .. shown .. "/28 frames)")
    assert(steady < 28, "the map must break up while the link holds")
    -- 4 s and more of moving: gone (a ghost frame now and then, never the full map)
    for _ = 1, 12 do step(true) end
    local gone = 0
    for _ = 1, 30 do
        local op = step(true); assert(op <= 0.35, "after the hold the map must be off, was " .. tostring(op)); if op == 0 then gone = gone + 1 end
        assert(not (op > 0 and status.vis), "the map and the readout must never show on the same frame")
        assert(op > 0 or status.vis, "a frame without the map shows the readout")
    end
    assert(gone >= 20, "after the hold the map must be off nearly all the time (" .. gone .. "/30)")
    -- stand still: it comes back; move for 1 s and stop: the link holds, the map is steady again
    for _ = 1, 8 do step(false) end
    assert(map.op == 1, "standing still again: the map is back")
    for _ = 1, 10 do step(true) end
    for _ = 1, 8 do step(false) end
    assert(map.op == 1, "stopped inside the hold: the link must hold")
    for _ = 1, 10 do assert(step(false) == 1, "and stay steady") end
    -- hold switched off (0): the old behaviour, it drops at once
    c.feedMoveGrace = 0
    for _ = 1, 8 do step(true) end
    assert(map.op <= 0.35, "hold 0: the map drops as soon as V moves")
    say("   map hold while moving: shown in", shown, "of 28 frames, steady in", steady, "; after the hold off in", gone, "of 30")
    feed.reset()
    hooks["MinimapContainerController.OnUninitialize"]()
end)

check("vitals: nothing when healthy, amber flicks when hurt, red drop-outs when critical, plain again after", function()
    local vitals = require("vitals")
    local c = { vitals = true, vitalsWarn = 50, vitalsCrit = 25, hudMode = 1 }
    local vw = widget("inkVirtualWindow")
    STATE.hp = 80
    for _ = 1, 30 do vitals.update(c, 0.05, vw, true, PLAYER) end
    assert(vw.op == 1 and vw.tint == nil, "healthy: the layer is not touched")
    STATE.hp = 40
    local dim, amber = 0, 0
    for _ = 1, 120 do
        vitals.update(c, 0.05, vw, true, PLAYER)
        if vw.op < 1 then dim = dim + 1 end
        if vw.tint and vw.tint.Blue < 0.9 and vw.tint.Red > 0.9 then amber = amber + 1 end
        assert(vw.op > 0.5, "hurt: the HUD flicks, it never drops away")
    end
    assert(amber == 120, "hurt: an amber cast all the time (" .. amber .. "/120)")
    assert(dim >= 3 and dim <= 60, "hurt: short yellow flicks now and then (" .. dim .. "/120 frames dimmed)")
    STATE.hp = 12
    local off, red = 0, 0
    for _ = 1, 120 do
        vitals.update(c, 0.05, vw, true, PLAYER)
        if vw.op == 0 then off = off + 1 end
        if vw.tint and vw.tint.Green < 0.6 then red = red + 1 end
    end
    assert(red == 120, "critical: red all the time")
    assert(off >= 6 and off <= 70, "critical: the HUD keeps dropping away and coming back (" .. off .. "/120 frames gone)")
    STATE.hp = 80
    vitals.update(c, 0.05, vw, true, PLAYER)
    assert(vw.op == 1 and vw.tint.Red == 1 and vw.tint.Green == 1 and vw.tint.Blue == 1, "healthy again: plain")
    -- "Hide everything" on while critical: the tint goes, the layer's opacity is left to that setting
    STATE.hp = 12
    for _ = 1, 20 do vitals.update(c, 0.05, vw, true, PLAYER) end
    vw:SetOpacity(0.0)
    c.hudMode = 3; vitals.update(c, 0.05, vw, false, PLAYER)
    assert(vw.op == 0 and vw.tint.Green == 1, "Hide everything: opacity left to it, tint plain")
    c.hudMode = 1; c.vitals = false; vw:SetOpacity(1.0); vitals.update(c, 0.05, vw, true, PLAYER)
    assert(vw.op == 1, "switched off: the layer is left alone")
    STATE.hp = 80
    say("   vitals: hurt dimmed", dim, "of 120 frames; critical gone", off, "of 120")
end)

-- ------------------------------------------------------------ System Reaper, new generation (reaper_ng.lua)
local function lastNamed(name) local f for _, w in ipairs(ALL) do if w.name == name then f = w end end return f end
local function ngTexts()   -- every text the new generation shows now
    local out = {}
    for _, w in ipairs(ALL) do
        if w.name and w.name:sub(1, 4) == "lfn_" and not w.name:match("_sh$") and w.text and w.text ~= "" and w.parent then out[#out + 1] = w.text end
    end
    return out
end
check("reaper NG: build + updates (full field): tiles, target, roster, layout handed to hudfit, no ASCII", function()
    corpcam.reset()
    cfg.reaperGen = 2
    for _ = 1, 16 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    local b = U.bay
    for _, k in ipairs({ "x", "y", "left", "top", "blockRight", "lmBottom", "intakeBottom", "cardTop", "rosterBottom", "panelW", "compassDrop", "IX", "IY", "gap" }) do
        assert(type(b[k]) == "number", "U.bay." .. k .. " missing")
    end
    assert(lastNamed("lfn_title").text == "REAPER", "title")
    assert(lastNamed("lfn_tvk").text == "0412" and lastNamed("lfn_tfk").text:find("SCAVS", 1, true), "kills tile: " .. tostring(lastNamed("lfn_tfk").text))
    assert(lastNamed("lfn_ch").text:find("TARGET", 1, true), "target head")
    assert(lastNamed("lfn_rn1").text ~= "", "roster row 1")
    for _, t in ipairs(ngTexts()) do
        assert(not t:find(">>", 1, true) and not t:find("::", 1, true) and not t:find("[|", 1, true) and not t:find("//", 1, true), "old-style text: " .. t)
    end
    say("   NG header / tiles:\n     ", textOf("lfn_t"), "\n     ", textOf("lfn_sub"), "\n     ", textOf("lfn_sit"))
    say("   NG target / roster:\n     ", textOf("lfn_c"), "\n     ", textOf("lfn_r"))
    say("   NG last contact / bottom:\n     ", textOf("lfn_lm"), "\n     ", textOf("lfn_b"))
    say("   NG U.bay: x", b.x, "y", b.y, "lmBottom", b.lmBottom, "cardTop", b.cardTop, "rosterBottom", b.rosterBottom)
end)
check("reaper NG: things glide - the card fades in, the bars grow to their value, a new target fades in again", function()
    corpcam.reset()
    cfg.reaperGen = 2
    corpcam.update(cfg, 0.3, "reaper", ctxOf())
    corpcam.update(cfg, 0.04, "reaper", ctxOf())
    local d, fill = lastNamed("lfn_cd"), lastNamed("lfn_chpf")
    local a1, w1 = d.op, fill.size[1]
    for _ = 1, 30 do corpcam.update(cfg, 0.04, "reaper", ctxOf()) end
    local a2, w2 = d.op, fill.size[1]
    assert(a1 < a2 and a2 > 0.95, "card did not fade in: " .. a1 .. " -> " .. a2)
    assert(w2 > w1, "integrity bar did not grow: " .. w1 .. " -> " .. w2)
    say("   card opacity", string.format("%.2f -> %.2f", a1, a2), "| integrity bar px", w1, "->", w2)
    -- the field empties: the card fades out (not cut)
    corpcam.update(cfg, 0.3, "reaper", ctxOf({ corp = {} }))
    corpcam.update(cfg, 0.04, "reaper", ctxOf({ corp = {} }))
    local mid = d.op
    for _ = 1, 40 do corpcam.update(cfg, 0.04, "reaper", ctxOf({ corp = {} })) end
    assert(mid > 0 and mid < 1 and (d.vis == false or d.op < 0.01), "card did not fade out: " .. mid .. " / " .. d.op)
end)
check("reaper NG: comms bay - LAST CONTACT slides below a call and comes back", function()
    corpcam.reset()
    cfg.reaperGen = 2
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    local acc = lastNamed("lfn_lma")
    local y0 = acc.tr.Y
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ comms = { kind = "call", w = 292, h = 289 } })) end
    assert(acc.tr.Y > y0, "last contact did not slide down")
    say("   NG comms: LAST CONTACT", y0, "->", acc.tr.Y, "| bay top", U.bay.y)
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ comms = { kind = "ring", w = 420, h = 160 } })) end
    assert(lastNamed("lfn_cmh").text == "INCOMING CALL", "comms head: " .. tostring(lastNamed("lfn_cmh").text))
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(acc.tr.Y == y0, "last contact did not return")
end)
check("reaper NG: empty field, nothing tallied, night vision; the shroud turns the title to GHOST and back", function()
    corpcam.reset()
    cfg.reaperGen = 2
    for _ = 1, 8 do corpcam.update(cfg, 0.1, "reaper", ctxOf({ corp = {}, tally = false, last = false, situ = {}, nv = true, blips = {} })) end
    assert(lastNamed("lfn_tfk").text == "" and lastNamed("lfn_tvk").text == "----", "empty ledger")
    local reaper = require("reaper")
    local now = 900
    reaper.clock = function() return now end
    for _ = 1, 20 do now = now + 0.05; corpcam.update(cfg, 0.05, "reaper", ctxOf({ shroud = { phase = "on", level = 0.6, secs = 4.2, timed = true } })) end
    assert(lastNamed("lfn_title").text == "GHOST", "title while cloaked: " .. tostring(lastNamed("lfn_title").text))
    assert(lastNamed("lfn_brl").text:find("UNSEEN", 1, true), "bottom line while cloaked")
    for _ = 1, 20 do now = now + 0.05; corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(lastNamed("lfn_title").text == "REAPER", "title after the cloak")
    reaper.clock = os.clock
end)
check("reaper NG: boss bar - appears and decodes, glitches on a hit, hides the game's bar, FLATLINED, folds away", function()
    local line = "100.00|1|1|1|14|50.0|Sandayu Oda"
    local hides, polls = {}, 0
    SYSTEMS["LFBossBar"] = { Bar = function() polls = polls + 1; return line end, HideGameBar = function(_, on) hides[#hides + 1] = on end }
    corpcam.reset()
    cfg.reaperGen, cfg.reaperBoss, cfg.reaperBossHide = 2, true, true
    for _ = 1, 40 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    local nm, pc, tg, ti = lastNamed("lfb_nm"), lastNamed("lfb_pc"), lastNamed("lfb_tg"), lastNamed("lfb_ti")
    assert(nm and nm.text == "SANDAYU ODA  \194\183  BLADES", "name after the decode: " .. tostring(nm and nm.text))
    assert(pc.text == "100", "percent: " .. tostring(pc.text))
    assert(tg.text == "MASK", "tags: " .. tostring(tg.text))
    assert(ti.text:find("BOSS", 1, true) and ti.text:find("14 M", 1, true), "tier line: " .. tostring(ti.text))
    assert(polls >= 8 and hides[#hides] == true, "polled " .. polls .. " times, hide said " .. tostring(hides[#hides]))
    local trk = lastNamed("lfb_trk")
    assert(trk.vis ~= false and lastNamed("lfb_fil").op > 0.5, "bar not shown")
    local full = lastNamed("lfb_fil").size[1]
    -- a hit of 12 %: the fill drops at once, the trail waits, the bar glitches
    line = "88.00|1|3|2|9|50.0|Sandayu Oda"
    local glitched, trailAbove = false, false
    for _ = 1, 8 do
        corpcam.update(cfg, 0.05, "reaper", ctxOf())
        local gh = lastNamed("lfb_gh")
        if gh.text ~= "" then glitched = true end
        if lastNamed("lfb_trl").size[1] > lastNamed("lfb_fil").size[1] + 2 then trailAbove = true end
    end
    assert(glitched, "no glitch on the hit")
    assert(trailAbove, "the trail did not lag behind the fill")
    for _ = 1, 40 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(pc.text == "88" and nm.text:find("SMG", 1, true), "after the hit: " .. tostring(pc.text) .. " / " .. tostring(nm.text))
    assert(lastNamed("lfb_tg").text:find("CAMO", 1, true), "camo tag: " .. tostring(lastNamed("lfb_tg").text))
    local after = lastNamed("lfb_fil").size[1]
    assert(after < full, "fill did not shrink: " .. full .. " -> " .. after)
    say("   boss bar:", nm.text, "|", pc.text, "|", ti.text, "|", lastNamed("lfb_tg").text, "| fill px", full, "->", after)
    -- death: FLATLINED held, then gone
    line = "0.00|1|64|0|9|50.0|Sandayu Oda"
    for _ = 1, 30 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    line = ""
    for _ = 1, 4 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(nm.text == "FLATLINED", "death: " .. tostring(nm.text))
    for _ = 1, 80 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(trk.vis == false, "bar did not fold away")
    -- switched off: nothing is asked, the game's bar is left alone
    cfg.reaperBoss = false
    corpcam.reset()
    hides, polls = {}, 0
    line = "50.00|0|0|0|20||Gang Boss"
    for _ = 1, 10 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(polls == 0 and #hides == 0, "switched off but still polled")
    cfg.reaperBoss = nil
    -- no script half (Bar missing): nothing breaks
    SYSTEMS["LFBossBar"] = nil
    corpcam.reset()
    for _ = 1, 10 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    corpcam.reset()
end)
check("reaper NG: Sandevistan meters - rest, live past 80, through a point, come-down, gone without the mod", function()
    local line = "0.00|100.0|80.0|100.0|0|0.000|0.000|0|0"
    local polls = 0
    SYSTEMS["SandevistanProtocol.SPSystem"] = { Meters = function() polls = polls + 1; return line end }
    corpcam.reset()
    cfg.reaperGen, cfg.reaperSandy = 2, true
    for _ = 1, 30 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    local ttl, stt, v1, v2, v3 = lastNamed("lfs_ttl"), lastNamed("lfs_stt"), lastNamed("lfs_v1"), lastNamed("lfs_v2"), lastNamed("lfs_v3")
    assert(ttl and ttl.text == "SANDEVISTAN", "title: " .. tostring(ttl and ttl.text))
    assert(stt.text == "INSIGHT 0" and v1.text == "0" and v2.text == "0.00", "at rest: " .. tostring(stt.text) .. " / " .. tostring(v1.text) .. " / " .. tostring(v2.text))
    assert(lastNamed("lfs_t1").vis ~= false and lastNamed("lfs_t1").op < 0.2, "at rest it should be dim, opacity " .. tostring(lastNamed("lfs_t1").op))
    assert(polls >= 4, "polled " .. polls)
    -- running past 80, Phase in degree I
    line = "92.40|100.0|80.0|140.0|0|1.250|0.300|1|13"
    for _ = 1, 30 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(v1.text == "92" and stt.text:find("LIVE", 1, true) and stt.text:find("INSIGHT 13", 1, true), "live: " .. v1.text .. " / " .. stt.text)
    local MD = "  " .. string.char(194, 183) .. "  "   -- the middle dot between words
    assert(v2.text == "I" .. MD .. "1.25", "phase text: " .. tostring(v2.text))
    local fil = lastNamed("lfs_f1").size[1]
    local trk = lastNamed("lfs_t1").size[1]
    assert(fil > trk * 0.85 and fil < trk * 0.97, "Overdrive fill " .. fil .. " of " .. trk)
    assert(lastNamed("lfs_m1").vis ~= false, "the 80 mark is hidden")
    -- through Point I: the block tears, the numeral shows
    line = "105.00|140.0|80.0|140.0|1|1.300|0.300|1|14|0.255"
    local tore = false
    for _ = 1, 8 do corpcam.update(cfg, 0.05, "reaper", ctxOf()); if lastNamed("lfs_sl1").vis or lastNamed("lfs_sl2").vis or lastNamed("lfs_sl3").vis then tore = true end end
    assert(tore, "no tear through the point")
    assert(stt.text:find("x0.26", 1, true) and stt.text:find("OC I", 1, true), "overclock state: " .. tostring(stt.text))
    assert(v1.text == "105" .. MD .. "I", "point text: " .. tostring(v1.text))
    -- come-down
    line = "140.00|200.0|80.0|140.0|1|1.400|0.310|2|15"
    for _ = 1, 20 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(stt.text:find("COME-DOWN", 1, true), "come-down: " .. stt.text)
    say("   sandevistan meters:", ttl.text, "|", stt.text, "|", v1.text, "|", v2.text, "|", v3.text, "| place", (lastNamed("lfs_t1").tr.X .. "," .. lastNamed("lfs_t1").tr.Y))
    -- switched off: not asked
    cfg.reaperSandy = false
    corpcam.reset(); polls = 0
    for _ = 1, 10 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(polls == 0, "switched off but still polled")
    cfg.reaperSandy = nil
    -- no mod: nothing breaks, nothing shows
    SYSTEMS["SandevistanProtocol.SPSystem"] = nil
    corpcam.reset()
    for _ = 1, 20 do corpcam.update(cfg, 0.05, "reaper", ctxOf()) end
    assert(lastNamed("lfs_t1").vis == false, "drawn without the mod")
    corpcam.reset()
end)
check("sandevistan meters: parse", function()
    local M = require("spmeters")
    local t = M.parse("12.50|100.0|80.0|140.0|0|0.400|2.100|3|7")
    assert(t.od == 12.5 and t.next == 100 and t.cap == 140 and t.dist == 2.1 and t.running and t.comedown and t.insight == 7, "fields")
    assert(M.parse("") == nil and M.parse("1|2|3") == nil and M.parse("a|b|c|d|e|f|g|h|i") == nil, "bad lines")
end)
check("boss bar: parse - flags, thresholds, a name with a bar in it", function()
    local B = require("bossbar")
    local t = B.parse("42.50|2|226|0|31|33.0,66.0|Max|Tac Unit")
    assert(t.pct == 42.5 and t.tier == 2 and t.dist == 31 and t.name == "Max|Tac Unit", "fields")
    assert(t.camo and t.immune and t.dead and t.down and not t.mask and not t.sandy, "flags 226")
    assert(#t.thr == 2 and t.thr[2] == 66, "thresholds")
    assert(B.parse("") == nil and B.parse("garbage") == nil, "bad lines")
end)
check("reaper NG: switching generation rebuilds (new -> legacy -> new)", function()
    cfg.reaperGen = 1
    for _ = 1, 4 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(lastNamed("lfr_title") and lastNamed("lfr_title").parent and lastNamed("lfr_title").text == ">> SYSTEM // REAPER", "legacy back")
    cfg.reaperGen = 2
    for _ = 1, 4 do corpcam.update(cfg, 0.1, "reaper", ctxOf()) end
    assert(lastNamed("lfn_title").parent, "new generation back")
    cfg.reaperGen = nil
    corpcam.reset()
end)

check("other designs still build (arasaka, militech)", function()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "arasaka", ctxOf()) end
    corpcam.reset()
    for _ = 1, 6 do corpcam.update(cfg, 0.1, "militech", ctxOf()) end
    corpcam.reset()
end)

check("bodyhud: heart trace - rest, sprint, fight, hurt, critical", function()
    local lamp
    local function run(sec) for _ = 1, math.floor(sec * 60) do bodyhud.update(cfg, 1 / 60, PLAYER) end end
    run(3)
    lamp = byName("lfp_lamp"); assert(lamp, "beat lamp missing")
    STATE.sprint = true; run(6)
    STATE.sprint = false; STATE.combat = true; run(4)
    STATE.combat = false; STATE.hp = 45; run(4)
    STATE.hp = 10; run(8)
    STATE.hp = 100; run(4)
    local nan = false
    for _, w in ipairs(ALL) do if w.name and w.name:match("^lfp_e") and (w.tr.Y ~= w.tr.Y) then nan = true end end
    assert(not nan, "ECG produced NaN positions")
    bodyhud.reset()
end)

check("bodyhud: the RAM brain fills from the stem up, flashes and tears when RAM is spent, warns when little is left", function()
    local emblem = require("emblem")
    local function last(name) local r; for _, w in ipairs(ALL) do if w.name == name then r = w end end return r end
    local function count(name) local n = 0; for _, w in ipairs(ALL) do if w.name == name then n = n + 1 end end return n end
    local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do bodyhud.update(cfg, 1 / 60, PLAYER) end end
    local function lit() local n = 0; for i = 1, 16 do if last("lfp_brain_h" .. i).op > 0.5 then n = n + 1 end end return n end
    local function torn() for i = 1, 16 do if last("lfp_brain_h" .. i).tr.X ~= -56 then return true end end return false end
    -- without the icon archive: the bar alone, as before
    GameInstance = nil; emblem.forget()
    bodyhud.reset(); run(0.5)
    assert(count("lfp_brain") == 0, "no brain may be built without its texture")
    ResRef = { FromString = function(s) return { path = s } end }
    GameInstance = { GetResourceDepot = function() return { ResourceExists = function() return true end } end }
    emblem.forget()
    STATE.ram, STATE.ramMax = 6, 8
    bodyhud.reset(); run(2)
    local g, bar1 = last("lfp_brain"), last("lfp_s1")
    assert(g and g.vis ~= false and last("lfp_brain_b1").part == "brain_b00", "brain not built")
    say(string.format("   brain: middle at %.0f / %.0f, %.0f px tall; leftmost RAM segment at %.0f; RAM 6/8 lights %.0f of 16 bands",
        g.tr.X, g.tr.Y, 112 * g.sc.X, bar1.tr.X, lit()))
    assert(lit() == 12 and last("lfp_brain_h16").op > 0.9 and last("lfp_brain_h1").op == 0, "6 of 8 RAM must light the lower 12 bands")
    assert(g.tr.X + 56 * g.sc.X < bar1.tr.X and last("lfp_brain_gl").op == 0 and not torn(), "brain must sit left of the bar, at rest")
    STATE.ram = 2; run(0.3)       -- a quickhack went out
    local flash, tear = last("lfp_brain_gl").op, torn()
    assert(flash > 0.3 and last("lfp_brain_gl").tint.Red > 0.6 and tear, "spending RAM must flash in the warning colour and tear")
    run(2)
    assert(lit() == 4 and not torn() and g.sc.X == last("lfp_brain").sc.X, "must settle at 2 of 8")
    STATE.ram = 1; run(1.5)        -- an eighth left: the halo blinks red
    local lo, hi = 9, 0
    for _ = 1, 60 do run(1 / 60); local a = last("lfp_brain_gl").op; lo, hi = math.min(lo, a), math.max(hi, a) end
    assert(lo > 0 and hi > lo and lit() == 2, "low RAM must blink the halo")
    STATE.ram = 8; run(3)
    assert(lit() == 16 and last("lfp_brain_gl").op == 0, "full RAM: all lit, halo off")
    cfg.ramBrain = false; bodyhud.reset(); local n = count("lfp_brain"); run(0.5)
    assert(count("lfp_brain") == n, "switched off, but built")
    cfg.ramBrain = nil; STATE.ram, STATE.ramMax = nil, nil
    GameInstance = nil; emblem.forget(); bodyhud.reset()
end)

do
    local T = { check = check, say = say, widget = widget, VW = VW, U = U, corpcam = corpcam, hudfit = hudfit, cfg = cfg, ctxOf = ctxOf, log = log }
    dofile(os.getenv("LF_TOOLS") .. "\\mock_hudfit.lua")(T)
    T.SYSTEMS, T.MOD_DIR, T.ALL = SYSTEMS, MOD_DIR, ALL
    LF_INIT_TEST = function() dofile(os.getenv("LF_TOOLS") .. "\\mock_init.lua")(T) end
end

check("tally: counts once per NPC, per faction, seeds from They Will Remember", function()
    local kill
    ObserveAfter = function(cls, method, fn) if method == "RewardKiller" then kill = fn end end
    tally.install(log)
    assert(kill, "kill hook not registered")
    SYSTEMS["TheyWillRemember.Factions.KillCounts"] = { m_totalKills = { 5, 0, 2, 40, 1, 0, 0, 7, 3, 0, 0, 0, 9, 4 } }
    local function npc(id, aff) return { GetEntityID = function() return { hash = id } end, GetRecordID = function() return aff end } end
    assert(tally.total() == 0, "fresh save should start at 0")
    tally.tick(11)
    say("   after seeding: total", tally.total(), "scavs", tally.faction("Scavengers"), "arasaka", tally.faction("Arasaka"))
    assert(tally.total() == 71 and tally.faction("Scavengers") == 40, "seed wrong")
    kill(npc(100, "Scavengers"), PLAYER); kill(npc(100, "Scavengers"), PLAYER)          -- same NPC twice
    kill(npc(101, "ScavengersAndroid"), PLAYER); kill(npc(102, "TheMox"), PLAYER)
    kill(npc(103, "Arasaka"), { IsPlayer = function() return false end }); kill(npc(104, "Arasaka"), nil)
    assert(tally.total() == 74, "total " .. tostring(tally.total()))
    assert(tally.faction("Scavengers") == 42 and tally.faction("TheMox") == 1 and tally.faction("Arasaka") == 7, "faction counts wrong")
    assert(FACTS.lf_reaper_kills == 74 and FACTS.lf_reaper_kills_Scavengers == 42 and FACTS.lf_reaper_seeded == 2, "facts not written")
    tally.cloaked = function() return true end
    kill(npc(200, "Arasaka"), PLAYER); kill(npc(201, "Arasaka"), PLAYER)
    tally.cloaked = function() return false end
    kill(npc(202, "Arasaka"), PLAYER)
    tally.cloaked = nil
    assert(tally.unseen() == 2 and FACTS.lf_reaper_unseen == 2 and tally.total() == 77, "kills made while cloaked: " .. tostring(tally.unseen()))
    tally.reset(); tally.tick(11)
    assert(tally.total() == 77 and tally.unseen() == 2, "a second load must not seed again, and must keep the unseen count")
    say("   facts:", FACTS.lf_reaper_kills, FACTS.lf_reaper_kills_Scavengers, FACTS.lf_reaper_kills_TheMox, "unseen", FACTS.lf_reaper_unseen)
end)

if LF_INIT_TEST then LF_INIT_TEST() end
say("")
for _, l in ipairs(logs) do say("log:", l) end
local unk = {}
for k, n in pairs(UNKNOWN) do unk[#unk + 1] = k .. " x" .. n end
table.sort(unk)
say("widget methods used that the stand-in does not know (check spelling):", #unk > 0 and table.concat(unk, ", ") or "none")
say(fails == 0 and "ALL PASSED" or ("FAILED: " .. fails))
local f = io.open(OUT, "w")
f:write(table.concat(report, "\n") .. "\n")
f:close()
