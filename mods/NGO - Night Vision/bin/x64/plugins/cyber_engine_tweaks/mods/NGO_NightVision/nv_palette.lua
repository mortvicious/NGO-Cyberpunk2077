-- NGO - Night Vision: the two palettes, by role, for night and for thermal.
--
--   0 Reaper      System Reaper HUD's own colours (bone / ash / soot, one blood accent, pale amber for "alerted").
--                 Thermal: the instrument goes cold (spectre: bone gone cold) so it never reads as heat; the
--                 heat readings take the warm tones; a cloak's heat ghost is marked in a cold blue that reads on
--                 white-hot bodies and on the dark street alike.
--   1 Night City  the game HUD's colours: its blue for lines and values, its red for captions, combat red for
--                 alerts, yellow for "alerted", orange for heat. Read from HUD Painter when it is installed (a
--                 recoloured game HUD is followed), otherwise the game's stock values (same table as inkutil.lua).
--
--   2 Custom      the player's own colours (Ui(): cMain, cDim, cThreat, cHeat, cWarn, cCold); any role left empty
--                 keeps Reaper's. Derived: faint / captions from dim, the threat's text tone a lighter threat.
--
-- Roles: main (lines, values), dim (secondary), faint (captions, idle), label (caption accent), alert (has a line
-- on V, shot at V), warn (aware of V), heat (heat readings, hot barrels), cold (cloaked: seen by heat only),
-- ok (calibration done). Every call returns fresh tables: the ink cache compares colours by table.

local PAL = {}

local REAPER = {
    main = { 0.84, 0.84, 0.87 }, dim = { 0.56, 0.56, 0.62 }, faint = { 0.42, 0.41, 0.50 }, label = { 0.42, 0.41, 0.50 },
    alert = { 0.80, 0.12, 0.18 }, alertText = { 0.93, 0.36, 0.30 }, warn = { 0.92, 0.80, 0.58 },
    heat = { 0.93, 0.36, 0.30 }, cold = { 0.72, 0.79, 0.88 }, ok = { 0.84, 0.84, 0.87 },
}
local REAPER_THERMAL = {
    main = { 0.72, 0.79, 0.88 }, dim = { 0.50, 0.56, 0.66 }, faint = { 0.34, 0.38, 0.48 }, label = { 0.40, 0.44, 0.56 },
    alert = { 0.97, 0.16, 0.20 }, alertText = { 0.97, 0.30, 0.30 }, warn = { 0.92, 0.80, 0.58 },
    heat = { 0.93, 0.50, 0.30 }, cold = { 0.45, 0.62, 0.95 }, ok = { 0.72, 0.79, 0.88 },
}
-- Night City: which of the game's MainColors stands for each role
local NC_NIGHT = {
    main = "Blue", dim = "DarkBlue", faint = "MildBlue", label = "Red", alert = "CombatRedNoHDR", alertText = "ActiveRed",
    warn = "Yellow", heat = "Warning", cold = "Neutral", ok = "MediumBlue",
}
local NC_THERMAL = {
    main = "Neutral", dim = "DarkBlue", faint = "MildBlue", label = "Red", alert = "CombatRedNoHDR", alertText = "ActiveRed",
    warn = "Yellow", heat = "Warning", cold = "Blue", ok = "Neutral",
}
local STOCK = {
    Red = { 1.1761, 0.3809, 0.3476 }, ActiveRed = { 1.3698, 0.4437, 0.4049 }, MildRed = { 0.6824, 0.2314, 0.2118 },
    CombatRedNoHDR = { 1.0, 0.2437, 0.2049 }, Blue = { 0.3686, 0.9647, 1.0 }, MildBlue = { 0.2039, 0.5686, 0.5922 },
    DarkBlue = { 0.3020, 0.6902, 0.6471 }, MediumBlue = { 0.3216, 0.8667, 0.8745 }, Yellow = { 1.1192, 0.8441, 0.2565 },
    Warning = { 0.9725, 0.4157, 0.1961 }, Neutral = { 0.7529, 0.7843, 0.8118 },
}
PAL.STOCK = STOCK

-- the game HUD's colours as HUD Painter has them now: { Red = { r, g, b }, ... }, or nil without that mod
-- (read as numbers; no game object is kept)
function PAL.hudPainter()
    local out, n = {}, 0
    pcall(function()
        local store
        pcall(function() store = HudPainterStorage.Get() end)
        if not store then store = Game.GetScriptableServiceContainer():GetService("HudPainter.HudPainterStorage") end
        for _, it in ipairs(store:GetActivePresetData()) do
            local kind = 0
            pcall(function() kind = EnumInt(it.type) end)
            local name = tostring(it.name):match("^MainColors%.(.+)$")
            if kind == 0 and name then
                local col = it.presetColor
                local r, g, b = tonumber(col.Red), tonumber(col.Green), tonumber(col.Blue)
                if r and g and b then out[name] = { r, g, b }; n = n + 1 end
            end
        end
    end)
    return n >= 20 and out or nil
end

local function copy(src)
    local out = {}
    for k, v in pairs(src) do out[k] = { v[1], v[2], v[3] } end
    return out
end

local function lighter(c, k) return { c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k } end
local function scaled(c, k) return { c[1] * k, c[2] * k, c[3] * k } end

-- the custom palette: Reaper's roles for the mode, the player's colours on top
-- the player's colours over a set of roles (custom palette, or "own overlay colour" over any palette)
local function apply(out, cc)
    if cc.main then out.main, out.ok = cc.main, cc.main end
    if cc.dim then out.dim = cc.dim; out.faint = scaled(cc.dim, 0.75); out.label = out.faint end
    if cc.threat then out.alert = cc.threat; out.alertText = lighter(cc.threat, 0.25) end
    if cc.heat then out.heat = cc.heat end
    if cc.warn then out.warn = cc.warn end
    if cc.cold then out.cold = cc.cold end
    return out
end

local function custom(mode, cc)
    cc = cc or {}
    local out = apply(copy(mode == 2 and REAPER_THERMAL or REAPER), cc)
    local n = 0
    for _ in pairs(cc) do n = n + 1 end
    return out, "Custom (" .. n .. " colour(s) of the player's, the rest Reaper's)"
end

-- palette 0 Reaper / 1 Night City / 2 custom, mode 1 night / 2 thermal; game = HUD Painter's colours or nil;
-- cc = the player's colours (Ui()). Returns roles and a source line.
function PAL.roles(palette, mode, game, cc)
    if palette == 2 then return custom(mode, cc) end
    if palette ~= 1 then
        return copy(mode == 2 and REAPER_THERMAL or REAPER), "Reaper (bone and crimson)"
    end
    local map, out = (mode == 2) and NC_THERMAL or NC_NIGHT, {}
    for role, key in pairs(map) do
        local col = (game and game[key]) or STOCK[key]
        out[role] = { col[1], col[2], col[3] }
    end
    return out, game and "Night City (HUD Painter's colours)" or "Night City (the game HUD's stock colours)"
end

-- every mode's own colour, so a player knows the mode at a glance. Reaper's are muted inks that sit with bone and
-- crimson; Night City's are the game HUD's own family (its blue, yellow, green, magenta - HDR values like its own).
-- Night and thermal take the palette's main / heat role; normal has none.
local ACCENT = {
    [0] = { fusion = { 0.40, 0.86, 0.68 }, chrome = { 0.72, 0.50, 1.00 }, net = { 0.58, 0.95, 0.32 },
            echo = { 0.56, 0.84, 1.00 }, deep = { 0.98, 0.80, 0.42 } },
    [1] = { fusion = { 0.30, 1.05, 0.78 }, chrome = { 1.10, 0.32, 0.90 }, net = { 0.40, 1.10, 0.46 },
            echo = { 0.42, 0.92, 1.15 }, deep = { 1.12, 0.92, 0.32 } },
}
-- "own overlay colour" (System.reds' uiCustom) over the chosen palette: returns the roles and a source line
function PAL.override(roles, cc, src)
    local n = 0
    for _ in pairs(cc or {}) do n = n + 1 end
    if n == 0 then return roles, src end
    return apply(roles, cc), src .. " + " .. n .. " colour(s) of the player's"
end

function PAL.accent(palette, M, roles, cc)
    if cc and cc.accent then return { cc.accent[1], cc.accent[2], cc.accent[3] } end
    local own = ACCENT[palette == 1 and 1 or 0][M.key]
    if own then return { own[1], own[2], own[3] } end
    local r = roles[M.heat and "heat" or (M.plain and "dim" or "main")] or roles.main
    return { r[1], r[2], r[3] }
end

return PAL
