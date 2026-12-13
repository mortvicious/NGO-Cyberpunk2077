-- NGO - Night Vision: the script half's strings -> plain Lua tables (Night Vision - design\CONTRACT.md).
-- Pure functions, no game calls: the offline test feeds them strings directly.
--
-- State()   mode|phase|phaseT|amp|light|exposure|design|palette|opacity|scan|grain|readouts|textScale|flags
--           + optional (System.reds sends all): aim|marks|phaseLen|ampMax|fromMode|toMode|power|powerState|powerMin|
--           modeName. phase 4 = switching modes; flags R refused, D drained out, K refused for want of cybereyes,
--           C in combat, Q V moving fast, U resumed, P paused, E look effects missing.
-- Ui()      key=value pairs, "|"-separated, any order (asked for under "Requests"): colour overrides, element
--           switches, look levels. Every key has a default here, so the overlay works without it.
-- Targets() one per line: id|kind|x|y|dist|heat|flags|name   (+ optional: bearing)
-- Events()  one per line: kind|bearing|dist|id|text            (the format asked for under "Requests"; any line
--           that does not fit is kept as { kind = <first field> } and ignored by the drawing)

local P = {}

local function num(s, default, lo, hi)
    local v = tonumber(s)
    if v == nil or v ~= v then return default end          -- missing or NaN
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    return v
end
P.num = num

-- split on "|" keeping empty fields ("a||b" -> "a", "", "b")
local function split(s)
    local out, i = {}, 1
    while true do
        local j = s:find("|", i, true)
        if not j then out[#out + 1] = s:sub(i); break end
        out[#out + 1] = s:sub(i, j - 1)
        i = j + 1
    end
    return out
end
P.split = split

local function lines(s)
    local out = {}
    for l in (s .. "\n"):gmatch("([^\n]*)\n") do
        l = l:gsub("\r$", "")
        if l:find("%S") then out[#out + 1] = l end
    end
    return out
end
P.lines = lines

-- a set of flag letters: "SLA" -> { S = true, L = true, A = true }
local function flagSet(s)
    local f = {}
    for c in tostring(s or ""):gmatch("%a") do f[c] = true end
    return f
end
P.flagSet = flagSet

-- State() -> table, or nil and a reason when the string cannot be read at all
function P.state(s)
    if type(s) ~= "string" or s == "" then return nil, "empty" end
    local f = split(s)
    if #f < 14 then return nil, "only " .. #f .. " of 14 fields" end
    local st = {
        mode      = math.floor(num(f[1], 0, 0, 99)),  -- 0 normal / 1 night / 2 thermal / more later (nv_modes.lua)
        phase     = math.floor(num(f[2], 0, 0, 4)),   -- 0 off / 1 boot / 2 on / 3 shutdown / 4 switching modes
        phaseT    = num(f[3], 0, 0),
        amp       = num(f[4], 1, 0),
        light     = num(f[5], 0, 0, 1),
        exposure  = num(f[6], 0, 0, 1),
        design    = math.floor(num(f[7], 2, 0, 2)),
        palette   = math.floor(num(f[8], 2, 0, 3)),   -- 0 Reaper, 1 Night City, 2 follow, 3 custom
        opacity   = num(f[9], 1, 0, 1),
        scan      = math.floor(num(f[10], 0, 0, 2)),
        grain     = num(f[11], 0, 0, 1),
        readouts  = num(f[12], 1) ~= 0,
        textScale = num(f[13], 1, 0.4, 3),
        flagStr   = f[14] or "",
        aim       = num(f[15], -1),            -- requested: range to what the crosshair rests on, -1 none
        marks     = math.floor(num(f[16], 2, 0, 2)),   -- requested: 0 no marks, 1 hostiles that know of V, 2 all
        phaseLen  = num(f[17], 0, 0),          -- requested: seconds the current boot / shutdown lasts (0 = not said)
        ampMax    = num(f[18], 0, 0),          -- the gain ceiling the player set (amp is the live auto-gain)
        fromMode  = math.floor(num(f[19], -1, -1, 99)),   -- the mode left (read during a switch)
        toMode    = math.floor(num(f[20], -1, -1, 99)),   -- the mode coming (read during a switch; -1 = mode)
        power     = num(f[21], -1, -1, 100),   -- charge 0-100 (-1 = no power system: no meter)
        powerState = math.floor(num(f[22], 0, 0, 2)),     -- 0 ok / 1 low / 2 cannot start (locked until powerMin)
        powerMin  = num(f[23], 15, 0, 100),    -- the charge needed to switch on again
        modeName  = f[24] or "",               -- the script half's name for the mode (log only: the overlay has its own)
    }
    st.flags = flagSet(st.flagStr)
    return st
end

-- Targets() -> list of targets (bad lines are skipped and counted)
-- "k=v;k=v" (Targets' info field, Details()): a map plus the order the pairs came in. Values are trimmed; a pair
-- with no "=" is kept as a flag (value "1").
P.NO_INFO = { map = {}, order = {} }          -- shared and read-only by agreement: a target with no info
function P.kv(s)
    local m, order = {}, {}
    if type(s) ~= "string" then return { map = m, order = order } end
    for part in s:gmatch("[^;]+") do
        local k, v = part:match("^%s*([^=]-)%s*=%s*(.-)%s*$")
        if not k then k, v = part:match("^%s*(.-)%s*$"), "1" end
        if k and k ~= "" and m[k] == nil then m[k] = v; order[#order + 1] = k end
    end
    return { map = m, order = order }
end
-- Links(): idA|idB|kind|ax|ay|bx|by - Net view's links (kind N network, T a trace into V; idB "V" = V, usually
-- below the screen). Screen positions 0-1, -1 off screen.
function P.links(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for _, l in ipairs(lines(s)) do
        local f = split(l)
        if #f >= 7 then
            out[#out + 1] = { a = f[1], b = f[2], kind = (f[3] or "N"):upper(), ax = num(f[4], -1), ay = num(f[5], -1),
                              bx = num(f[6], -1), by = num(f[7], -1) }
        end
    end
    return out
end
-- Sounds(): id|kind|bearing|dist|age|loud|x|y - Echo's sounds (age in seconds, loud 0-1, screen 0-1 or -1)
function P.sounds(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for _, l in ipairs(lines(s)) do
        local f = split(l)
        if #f >= 8 and f[1] ~= "" then
            out[#out + 1] = { id = f[1], kind = (f[2] or ""):upper(), bearing = tonumber(f[3]), dist = num(f[4], 0, 0),
                              age = num(f[5], 0, 0), loud = num(f[6], 0.5, 0, 1), x = num(f[7], -1), y = num(f[8], -1) }
        end
    end
    return out
end

-- Details(id): a target's data for Deep scan's windows, rows { k, v } in the order the script half sent them (Deep
-- scan chooses, words and orders what it shows)
function P.details(s)
    local kv = P.kv(s)
    local rows = {}
    for _, k in ipairs(kv.order) do rows[#rows + 1] = { k = k, v = kv.map[k] } end
    return rows
end

function P.targets(s)
    local out, bad = {}, 0
    if type(s) ~= "string" then return out, 0 end
    for _, l in ipairs(lines(s)) do
        local f = split(l)
        local x, y = tonumber(f[3]), tonumber(f[4])
        if #f >= 7 and f[1] ~= "" and x and y then
            -- the name is the 8th field; a bearing (requested) the 9th when it is a number
            -- 8 name, 9 bearing, then optional fields: one holding "=" is the info (k=v;k=v - what the mode knows
            -- of it: System.reds sends it 10th), one without is a link (the id of the node it hangs on). A 9th field
            -- that is neither empty nor a number means the name itself held "|": kept whole.
            local name, bearing, link, info = f[8] or "", nil, nil, nil
            if #f >= 9 then
                if #f <= 11 and (f[9] == "" or tonumber(f[9])) then
                    bearing = tonumber(f[9])
                    for k = 10, #f do
                        local x = f[k]
                        if x and x ~= "" then
                            if x:find("=", 1, true) then info = P.kv(x) else link = x end
                        end
                    end
                else
                    name = table.concat(f, "|", 8, #f)
                end
            end
            local t = {
                id = f[1], kind = (f[2] or ""):sub(1, 1):upper(),
                x = x, y = y, dist = num(f[5], 0, 0), heat = num(f[6], 0, 0, 1),
                flagStr = f[7] or "", name = name, bearing = bearing, link = link, info = info or P.NO_INFO,
            }
            t.flags = flagSet(t.flagStr)
            t.onScreen = x >= 0 and x <= 1 and y >= 0 and y <= 1
            out[#out + 1] = t
        else
            bad = bad + 1
        end
    end
    return out, bad
end

-- Events() -> list of { kind, bearing, dist, id, text }
function P.events(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for _, l in ipairs(lines(s)) do
        local f = split(l)
        out[#out + 1] = {
            kind = (f[1] or ""):upper(), bearing = tonumber(f[2]), dist = tonumber(f[3]),
            id = f[4] or "", text = f[5] or "",
        }
    end
    return out
end

-- which design / palette to draw: the setting, or System Reaper HUD's when the setting says "follow" (2).
-- ca: { skin = corpSkin (3 = System Reaper), palette = reaperPalette (1 bone / 2 Night City) } or nil
-- returns design (0 Reaper / 1 Classic), palette (0 Reaper / 1 Night City / 2 custom), and whether a follow went
-- unanswered
function P.resolve(design, palette, ca)
    local unanswered = false
    if palette == 3 then palette = -1 end           -- custom: kept out of the follow branch below
    if design == 2 then
        if ca and ca.skin then design = (ca.skin == 3) and 0 or 1 else design = 0; unanswered = true end
    end
    if palette == 2 then
        if ca and ca.palette then palette = (ca.palette == 2) and 1 or 0 else palette = 0; unanswered = true end
    end
    if palette == -1 then palette = 2 end
    return design, palette, unanswered
end

-- a colour: "RRGGBB" / "#RRGGBB" hex or "r,g,b" (0-1, or 0-255 when any part is above 1); nil when empty / bad
function P.color(s)
    s = tostring(s or ""):gsub("%s", "")
    if s == "" then return nil end
    local hex = s:match("^#?(%x%x%x%x%x%x)$")
    if hex then
        return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
    end
    local r, g, b = s:match("^([%d%.]+),([%d%.]+),([%d%.]+)$")
    r, g, b = tonumber(r), tonumber(g), tonumber(b)
    if not (r and g and b) then return nil end
    if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
    return { math.min(1, r), math.min(1, g), math.min(1, b) }
end

-- System.reds' Ui() names for some switches, its colour keys, and the keys it also sends in State()
local ENGINE_ELEMENT = { reticle = "range", names = "names", heat = "heat", edges = "edges", gauge = "gain",
    exposure = "seen", boot = "boot" }
local ENGINE_COLOUR = { uiR = true, uiG = true, uiB = true, uiAR = true, uiAG = true, uiAB = true }
local ENGINE_SAME = { overlay = true, design = true, palette = true, opacity = true, scan = true, grain = true,
    readouts = true, textScale = true, marks = true, marksMode = true, reticleSize = true }

-- the element switches (1 on / 0 off), all on by default
P.ELEMENTS = { "marks", "behind", "count", "seen", "chrome", "heat", "camo", "fired", "bleed", "shots", "range", "mode",
    "gain", "boot", "glitch",
    -- the modes' own pieces: Fusion's heat edges, Chrome scan's implant list, Net view's links and trace, Echo's
    -- ripples and compass, Deep scan's windows and tags
    "edges", "implants", "links", "trace", "ripples", "compass", "windows", "tags", "names" }
P.COLOURS = { "main", "dim", "threat", "heat", "warn", "cold", "accent" }

-- Ui() -> { c = { main = {r,g,b} | nil, ... }, e = { marks = true, ... }, markSize, uiOpacity, scanLevel, grainLevel,
--           colourKey } ; unknown keys are listed in .unknown (logged once by init.lua)
function P.ui(s)
    local u = { c = {}, e = {}, markSize = 1, uiOpacity = 1, scanLevel = 1, grainLevel = 1, deepWindows = 3, unknown = {},
                custom = false, powerOn = true, powerMin = 15, powerLow = 25 }
    local eng = {}
    for _, k in ipairs(P.ELEMENTS) do u.e[k] = true end
    if type(s) == "string" then
        for _, pair in ipairs(split(s)) do
            local k, v = pair:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
            if k then
                local colour = k:match("^c(%u%l+)$")
                local elem = k:match("^e_(%l+)$")
                if colour and P.isColour(colour:lower()) then   -- cMain, cDim, cThreat, cHeat, cWarn, cCold
                    u.c[colour:lower()] = P.color(v)
                elseif elem and u.e[elem] ~= nil then u.e[elem] = num(v, 1) ~= 0
                elseif k == "markSize" then u.markSize = num(v, 1, 0.4, 3)
                elseif k == "uiOpacity" then u.uiOpacity = num(v, 1, 0, 1)
                elseif k == "scanLevel" then u.scanLevel = num(v, 1, 0, 2)
                elseif k == "grainLevel" then u.grainLevel = num(v, 1, 0, 2)
                elseif k == "deepWindows" then u.deepWindows = math.floor(num(v, 3, 1, 6))
                -- System.reds' keys: element switches by its names, its own colours, the charge's numbers
                elseif ENGINE_ELEMENT[k] then u.e[ENGINE_ELEMENT[k]] = num(v, 1) ~= 0
                elseif k == "uiCustom" then u.custom = num(v, 0) ~= 0
                elseif ENGINE_COLOUR[k] then eng[k] = num(v, 0, 0, 4)
                elseif k == "powerOn" then u.powerOn = num(v, 1) ~= 0
                elseif k == "powerMin" then u.powerMin = num(v, 15, 0, 100); u.powerMinSent = true
                elseif k == "powerLow" then u.powerLow = num(v, 25, 0, 100)
                elseif ENGINE_SAME[k] then -- (also in State(): State wins)
                else u.unknown[#u.unknown + 1] = k end
            end
        end
    end
    -- System.reds' "own overlay colour": main and alert as 0-1 channels, used while uiCustom=1
    if eng.uiR or eng.uiG or eng.uiB then u.engMain = { eng.uiR or 1, eng.uiG or 1, eng.uiB or 1 } end
    if eng.uiAR or eng.uiAG or eng.uiAB then u.engThreat = { eng.uiAR or 1, eng.uiAG or 0, eng.uiAB or 0 } end
    if u.custom then
        u.c.main = u.c.main or u.engMain
        u.c.threat = u.c.threat or u.engThreat
    end
    local parts = {}
    for _, k in ipairs(P.COLOURS) do
        local c = u.c[k]
        parts[#parts + 1] = c and string.format("%.3f,%.3f,%.3f", c[1], c[2], c[3]) or "-"
    end
    u.colourKey = table.concat(parts, ";") .. string.format(";%.2f;%s", u.markSize, u.custom and "c" or "-")
    return u
end
function P.isColour(k) for _, c in ipairs(P.COLOURS) do if c == k then return true end end return false end

return P
