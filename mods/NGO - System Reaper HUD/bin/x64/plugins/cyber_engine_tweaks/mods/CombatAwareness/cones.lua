-- Enemy sight on the minimap (2026-11-30): the settings half. The drawing is done in the game's own marker script
-- (r6\scripts\LocalFixes_Game25\VisionCones.reds); this hands it the settings every couple of seconds (the script
-- side starts switched off with every loaded save) and writes its calibration line to combat_awareness.log.
local M = {}

M.MODES = { "Off", "As the game shows its cone", "Every hostile on the map" }
M.TONES = { "Bone", "Amber", "Red", "HUD blue" }
M.TURNS = { 0, 90, 180, 270 }

local PUSH_EVERY, LOG_EVERY = 2.0, 20.0
local pushT, logT, lastDiag, said = PUSH_EVERY, LOG_EVERY, nil, false
local trace = function() end

function M.install(logger) trace = logger or trace end

-- cfg -> the script. Returns true when the script half is there.
function M.push(cfg)
    local ok, sys = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFVisionCones") end)
    if not ok or sys == nil then
        if not said then said = true; trace("cones: VisionCones.reds is not loaded - no enemy sight on the minimap") end
        return false
    end
    said = false
    local mode = math.max(0, math.min(2, (cfg.coneMode or 2) - 1))
    return pcall(function()
        sys:Configure(mode, cfg.coneHideGame == true, cfg.coneMaxRange or 45, cfg.coneScale or 0, M.TURNS[cfg.coneTurn or 1] or 0,
            cfg.coneFlip == true, cfg.coneOpacity or 0.55, math.max(0, (cfg.coneTone or 1) - 1))
    end)
end

-- every frame; cheap: acts every PUSH_EVERY seconds
function M.update(cfg, dt)
    pushT = pushT + (dt or 0)
    logT = logT + (dt or 0)
    if pushT < PUSH_EVERY then return end
    pushT = 0
    if not M.push(cfg) then return end
    if not cfg.coneLog or logT < LOG_EVERY then return end
    local ok, line = pcall(function() return Game.GetScriptableSystemsContainer():Get("LFVisionCones"):Diag() end)
    if ok and type(line) == "string" and line ~= "" and line ~= lastDiag then
        lastDiag = line
        logT = 0
        trace("cones: " .. line)
    end
end

function M.now(cfg) pushT = PUSH_EVERY; M.push(cfg) end     -- a setting changed: hand it over at once

-- Settings -> Mods -> NGO - System Reaper HUD (init.lua's menu hands each part its subcategory path):
-- main page (Pieces), Advanced - Enemy sight on the minimap, Debug (the calibration)
local function setter(cfg, save, key) return function(v) cfg[key] = v; save(); M.now(cfg) end end
function M.menuMain(ns, sub, cfg, defaults, save)
    ns.addSelectorString(sub, "Real sight shapes on the minimap", "Draws what each enemy really sees on its minimap marker: every shape of its current sense preset (the wide side vision, the forward wedge or cones), at its real angle and range, turned the way it faces. \"As the game shows its cone\": out of combat, for enemies that could notice you. \"Every hostile on the map\": also in a fight.",
        M.MODES, cfg.coneMode, defaults.coneMode, setter(cfg, save, "coneMode"))
    ns.addSwitch(sub, "Hide the game's own cone", "The game's cone is one fixed picture per enemy; with the real shapes drawn it only gets in the way.",
        cfg.coneHideGame, defaults.coneHideGame, setter(cfg, save, "coneHideGame"))
end
function M.menuAdvanced(ns, sub, cfg, defaults, save)
    ns.addRangeInt(sub, "Range drawn (m)", "A shape that reaches further than this is drawn open: its edges up to here, no far arc. Keeps 100 m side vision from covering the whole map.",
        15, 150, 5, cfg.coneMaxRange, defaults.coneMaxRange, setter(cfg, save, "coneMaxRange"))
    ns.addRangeFloat(sub, "Sight shapes opacity", "How strong the outlines are.", 0.15, 1.0, 0.05, "%.2f", cfg.coneOpacity, defaults.coneOpacity, setter(cfg, save, "coneOpacity"))
    ns.addSelectorString(sub, "Sight shapes colour", "Colour of the outlines.", M.TONES, cfg.coneTone, defaults.coneTone, setter(cfg, save, "coneTone"))
end
function M.menuDebug(ns, sub, cfg, defaults, save)
    ns.addRangeFloat(sub, "Sight shapes: map scale (pixels per metre)", "0 = measured from the enemy markers themselves (it follows the map's zoom). Set a number only if the shapes come out too big or too small; the measured value is in combat_awareness.log (\"cones: scale ...\", with Log calibration on).",
        0, 20, 0.1, "%.1f", cfg.coneScale, defaults.coneScale, setter(cfg, save, "coneScale"))
    ns.addSelectorString(sub, "Sight shapes: direction correction", "If the shapes point the wrong way: turn them by a quarter at a time.",
        { "None", "+90 deg", "+180 deg", "+270 deg" }, cfg.coneTurn, defaults.coneTurn, setter(cfg, save, "coneTurn"))
    ns.addSwitch(sub, "Sight shapes: mirror direction", "If the shapes turn the opposite way to the enemy.", cfg.coneFlip, defaults.coneFlip, setter(cfg, save, "coneFlip"))
    ns.addSwitch(sub, "Sight shapes: log calibration", "Writes the measured scale and one marker's readings to combat_awareness.log every 20 s (lines starting with \"cones:\").",
        cfg.coneLog, defaults.coneLog, setter(cfg, save, "coneLog"))
end
function M.reset() pushT, logT, lastDiag, said = PUSH_EVERY, LOG_EVERY, nil, false end

return M
