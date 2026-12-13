-- NGO - Night Vision: the vision modes, as data. A new mode adds one entry here; the designs ask the entry, never
-- the mode number. An id with no entry gets a plain fallback (marks like night, its number as its name).
--
--   name / long   the short word (Reaper's OPTIC tile, the switch flash) and the long one (Classic's mode line)
--   plain         nothing but the switch is drawn (the eye without enhancement)
--   gain          the picture has an auto-gain (amp / ampMax): gain bar, light guard, fewer sparks when it ducks
--   heat          heat readings: heat columns, chrome / hot barrel / bleeding tags, neutrals with chrome marked
--   cloak         sees optical camo (as heat)
--   coldUI        the palette's thermal variant (the instrument goes cold so no UI line reads as heat)
--   ruler         Classic's top ruler: "amp" (amplification), "heat" (heat scale) or nil
--   flash         where in the boot the sensor's shutter flash falls (0..1), or nil
--   accent        the role the switch flash uses for the mode's name
--   steps / csteps   boot steps, Reaper / Classic
--   optic(V)      -> value, foot, foot role: what Reaper's OPTIC tile says in this mode
--   (modes 3-7 add) layer {build, update, onEvents}: the mode's own widgets; ownMarks: the design's body marks are
--   not drawn; keep / count / priority: what is marked, counted, first; meter(V) -> caption, 0-1, text, role for
--   Classic's top ruler ("meter"); rows(V) -> { {text, role} } for Classic's right column; events: Events kinds the
--   mode reads; away: off-screen targets with a bearing go to V.away; details / pick: Deep scan's windows

local DOT = "  \194\183  "
local TIMES = "\195\151"
local M = {}

local function opticNight(V)
    return string.format("%.1f", V.st.amp) .. TIMES, "DARK " .. math.floor(V.st.light * 100 + 0.5) .. "%", "dim"
end

local function opticThermal(V)
    -- what is notable (a cloak, a hot barrel), else how many bodies the sensor sees
    local n, E, parts = V.n, V.E, {}
    if n.camo > 0 and E.camo then parts[#parts + 1] = "CAMO " .. n.camo end
    if n.hot > 0 and E.fired then parts[#parts + 1] = "FIRED " .. n.hot end
    local role = (n.camo > 0 and E.camo) and "cold" or ((n.hot > 0 and E.fired) and "heat" or "dim")
    if #parts == 0 then parts[1] = "SIG " .. n.sig end
    return "IR", table.concat(parts, DOT), role
end

M.LIST = {
    [0] = { id = 0, key = "normal", name = "STANDARD", long = "STANDARD OPTICS", plain = true, accent = "dim",
            steps = { "", "", "" }, csteps = { "", "", "" }, optic = function() return "", "", "dim" end },
    [1] = { id = 1, key = "night", name = "NIGHT", long = "NIGHT VISION", gain = true, ruler = "amp", accent = "main",
            steps = { "PHOTOCATHODE", "GAIN", "LOCK" }, csteps = { "INTENSIFIER", "GAIN CALIBRATION", "IMAGE LOCK" },
            optic = opticNight },
    [2] = { id = 2, key = "thermal", name = "THERMAL", long = "THERMAL", heat = true, cloak = true, coldUI = true,
            ruler = "heat", flash = 0.35, accent = "heat",
            steps = { "SENSOR COOL", "SHUTTER" .. DOT .. "NUC", "LOCK" },
            csteps = { "SENSOR COOLDOWN", "NON-UNIFORMITY CORRECTION", "IMAGE LOCK" }, optic = opticThermal },
}

-- modes 3-7 live in their own files (data + their own layer of marks): one file per mode
for _, file in ipairs({ "nv_m_fusion", "nv_m_chrome", "nv_m_net", "nv_m_echo", "nv_m_deep" }) do
    local e = require(file).entry
    M.LIST[e.id] = e
end

local fallbacks = {}
-- the entry for a mode id (any number); unknown ids get a plain, safe entry of their own
function M.get(id)
    id = math.floor(tonumber(id) or 0)
    local e = M.LIST[id]
    if e then return e end
    e = fallbacks[id]
    if not e then
        e = { id = id, key = "mode" .. id, name = "MODE " .. id, long = "OPTIC MODE " .. id, unknown = true, accent = "main",
              steps = { "SENSOR", "SYNC", "LOCK" }, csteps = { "SENSOR", "SYNC", "IMAGE LOCK" },
              optic = function() return "M" .. id, "", "dim" end }
        fallbacks[id] = e
    end
    return e
end

return M
