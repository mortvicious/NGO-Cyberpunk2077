-- StrafeTuning - in-game sliders for enemy strafing and dodging (Settings -> Mods -> NGO - Enemy Tactics MBAI bridge)
-- Tunes the strafe values Combat Revolution sets (r6\tweaks\Combat\EnemyAI\Strafe\Strafe.yaml) and the game's dodge data.
-- Defaults: the strafe cooldowns and the evade angle are Combat Revolution's values; the dodge half is a middle ground
-- of our own, NOT Combat Revolution's (see the comment in DEFAULTS).
-- (2026-12-13, settings declutter) Main page: dodge and dash cooldowns, dodgers at once. "Show advanced settings" adds
-- Advanced and Archived (the three strafe cooldowns - Much Better AI times strafes for most enemies - and the stand-still
-- dodge rest, which Enemy Tactics' in-place avoid rest supersedes). Every setting is still written as before.
-- Applied at startup, re-applied after the EONC loader's compat step (it calls StrafeTuning.apply),
-- and live when a slider changes. Settings are saved to config.json in this folder.

local T = "[StrafeTuning] "

local DEFAULTS = {
    strafeCooldown    = 3.0,   -- seconds between ordinary strafes          (vanilla 15)
    strafeHitCooldown = 1.0,   -- seconds before strafing again after a hit (vanilla 5)
    evadeCooldown     = 0.1,   -- seconds between "you're aiming at me" evades (vanilla 7)
    evadeAngle        = 60,    -- how close your aim must be to trigger an evade, degrees (vanilla 10)

    -- Enemy dodging. Defaults are a balanced middle ground, NOT Combat Revolution's values:
    -- CR's 0.01 s cooldowns + no squad limit + 4x/14x speeds let enemies dodge nearly every shot.
    -- (2026-12-01 21:30, "they hold still too long": livelier, but not CR's every-shot dodging)
    dodgeCooldown     = 0.8,   -- seconds between dodges (HitDodgeCooldown)  CR 0.01, vanilla 1 (melee and collision dodges)
    dashCooldown      = 0.6,   -- seconds between dashes (DashCooldown)      CR 0.01, vanilla 1
    maxDodgers        = 3,     -- enemies allowed to dodge at the same time (0 = no limit); the dives share it
    maxEvaders        = 3,     -- enemies strafing out of V's aim at the same time (Tickets.StrafeEvade)  vanilla 1
    -- The in-place Kerenzikov dodge (the bullet misses although the enemy stays put): its own rest, 0.25 s in the
    -- game. The player: implant users may keep it ("they could realistically avoid"), a little less often.
    stillDodgeRest    = 0.6,
    -- The player (21:50): "dodge, dash, sprint, strafe, cover - a lot - instead of just avoiding". The game tries the
    -- in-place Kerenzikov dodge first and the moving ones after; this puts the moving ones first, so an enemy stands
    -- still and avoids only when it has no room to the side. (The rest above blocks every dodge of that enemy, moving
    -- ones too - so it is kept moderate; the order is the lever for "more moving".)
    moveFirst         = true,
    kerenzikovSpeed   = 3.0,   -- Kerenzikov dodge time multiplier           CR 4, vanilla 2
    sandevistanEvadeSpeed = 10.0, -- Sandevistan side-step time multiplier   CR 14, vanilla 7
}

local DODGE_COOLDOWN = "DashAndDodgeActions.HitDodgeCooldown.duration"
local DASH_COOLDOWN  = "DashAndDodgeActions.DashCooldown.duration"
local DODGE_TICKETS  = "Tickets.Dodge.maxNumberOfTickets"
local EVADE_TICKETS  = "Tickets.StrafeEvade.maxNumberOfTickets"
-- the in-place Kerenzikov dodges: their rest is an inline copy of HitDodgeCooldown (0.25 s) inside each record; the
-- inline's number is found at startup (the one of the record's inlines whose duration is 0.25), not guessed
-- the ranged list and the melee weapons' own copies of it
local DODGE_PACKAGES = { "DashAndDodgeActions", "MeleeFistActions", "MeleeHammerActions", "MeleeKatanaActions", "MeleeKnifeActions",
    "MeleeMantisBladesActions", "MeleeOneHandedActions" }
local STILL_DODGES = {}
for _, pk in ipairs(DODGE_PACKAGES) do
    STILL_DODGES[#STILL_DODGES + 1] = pk .. ".DodgeKerenzikovLeftOnSpotDefinition"
    STILL_DODGES[#STILL_DODGES + 1] = pk .. ".DodgeKerenzikovRightOnSpotDefinition"
end

-- the order the bullet dodge picks from (KerenzikovDodgeSelectorDefinition.actions): moving ones first, or the game's
-- (in place first). Returns how many lists were set.
local function setDodgeOrder(moveFirst)
    local done = 0
    for _, pk in ipairs(DODGE_PACKAGES) do
        local flat = pk .. ".KerenzikovDodgeSelectorDefinition.actions"
        local list = TweakDB:GetFlat(flat)
        if list ~= nil then
            local still = { [tostring(TweakDBID.new(pk .. ".DodgeKerenzikovLeftOnSpotDefinition"))] = true,
                            [tostring(TweakDBID.new(pk .. ".DodgeKerenzikovRightOnSpotDefinition"))] = true }
            local moving, inPlace = {}, {}
            for _, v in ipairs(list) do
                if still[tostring(v)] then inPlace[#inPlace + 1] = v else moving[#moving + 1] = v end
            end
            local out = {}
            local first, second = moving, inPlace
            if not moveFirst then first, second = inPlace, moving end
            for _, v in ipairs(first) do out[#out + 1] = v end
            for _, v in ipairs(second) do out[#out + 1] = v end
            if #inPlace > 0 and TweakDB:SetFlat(flat, out) then done = done + 1 end
        end
    end
    return done
end
local stillFlats = nil
local function findStillFlats(saved)
    stillFlats = {}
    for _, rec in ipairs(STILL_DODGES) do
        for i = 0, 40 do
            local flat = rec .. "_inline" .. i .. ".duration"
            local v = TweakDB:GetFlat(flat)
            -- 0.25 = the game's; or the saved value (a CET "reload all mods" finds what the last run wrote)
            if type(v) == "number" and (math.abs(v - 0.25) < 0.001 or math.abs(v - (saved or 0.25)) < 0.001) then
                stillFlats[#stillFlats + 1] = flat
                break
            end
        end
    end
end
local KERENZIKOV_MULTS = {
    "DashAndDodgeActions.DodgeKerenzikovBackDefinition_inline7.multiplier",
    "DashAndDodgeActions.DodgeMeleeKerenzikovLeftDefinition_inline7.multiplier",
    "DashAndDodgeActions.DodgeMeleeKerenzikovRightDefinition_inline7.multiplier",
}
local SANDEVISTAN_EVADE_MULTS = {
    "MovementActions.SandevistanStrafeLeftEvade_inline1.multiplier",
    "MovementActions.SandevistanStrafeRightEvade_inline1.multiplier",
}

-- angles offered in the menu; only those whose conditions exist in this game version are shown
local ANGLE_CANDIDATES = { 10, 20, 30, 45, 60, 90 }

-- the two Combat Revolution entries whose aim-angle condition the angle setting swaps
local EVADE_ANDS = {
    { list = "MovementActions.StrafeLeftEvade_inline1.AND",  side = "Right" },
    { list = "MovementActions.StrafeRightEvade_inline1.AND", side = "Left"  },
}

local cfg = {}
local angles = {}            -- available angles (numbers)
DEFAULTS.showAdvanced = false   -- (2026-12-13) the menu only: Advanced and Archived shown on the tab
local CONFIG = "config.json"

local function loadConfig()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    local f = io.open(CONFIG, "r")
    if f then
        local ok, data = pcall(json.decode, f:read("*a"))   -- pcall is fine: no TweakDB writes inside
        f:close()
        if ok and type(data) == "table" then
            for k, v in pairs(data) do if DEFAULTS[k] ~= nil then cfg[k] = v end end
        end
    end
end

local function saveConfig()
    local f = io.open(CONFIG, "w")
    if f then f:write(json.encode(cfg)); f:close() end
end

local function povCondition(angle, side)
    return "Condition.TargetPOVBelow" .. tostring(angle) .. "deg" .. side
end

local function findAngles()
    angles = {}
    for _, a in ipairs(ANGLE_CANDIDATES) do
        if TweakDB:GetRecord(povCondition(a, "Left")) ~= nil and TweakDB:GetRecord(povCondition(a, "Right")) ~= nil then
            table.insert(angles, a)
        end
    end
end

-- swap whichever TargetPOVBelow<N>deg<side> condition is in the list for the chosen angle
local function setEvadeAngle(listFlat, side, angle)
    local list = TweakDB:GetFlat(listFlat)
    if list == nil then return false end
    local known = {}
    for _, a in ipairs(ANGLE_CANDIDATES) do known[tostring(TweakDBID.new(povCondition(a, side)))] = true end
    for i, v in ipairs(list) do
        if known[tostring(v)] then
            list[i] = povCondition(angle, side)
            return TweakDB:SetFlat(listFlat, list)
        end
    end
    return false
end

-- No pcall around writes: CET 1.38.1 breaks TweakDB writes inside pcall (issue #1081).
local function apply(reason)
    local ok = 0
    if TweakDB:SetFlat("MovementActions.StrafeCooldown.duration", cfg.strafeCooldown) then ok = ok + 1 end
    if TweakDB:SetFlat("MovementActions.StrafeCooldownHit.duration", cfg.strafeHitCooldown) then ok = ok + 1 end
    if TweakDB:SetFlat("MovementActions.StrafeEvadeCooldown.duration", cfg.evadeCooldown) then ok = ok + 1 end
    local angleOk = 0
    for _, e in ipairs(EVADE_ANDS) do
        if setEvadeAngle(e.list, e.side, cfg.evadeAngle) then angleOk = angleOk + 1 end
    end
    -- enemy dodging
    local dodgeOk, dodgeTotal = 0, 0
    local function put(flat, value)
        dodgeTotal = dodgeTotal + 1
        if TweakDB:GetFlat(flat) ~= nil and TweakDB:SetFlat(flat, value) then dodgeOk = dodgeOk + 1 end
    end
    put(DODGE_COOLDOWN, cfg.dodgeCooldown)
    put(DASH_COOLDOWN, cfg.dashCooldown)
    put(DODGE_TICKETS, (cfg.maxDodgers or 0) > 0 and math.floor(cfg.maxDodgers) or -1)
    put(EVADE_TICKETS, math.floor(cfg.maxEvaders or 1))
    if stillFlats == nil then findStillFlats(cfg.stillDodgeRest) end
    for _, f in ipairs(stillFlats) do put(f, cfg.stillDodgeRest) end
    local ordered = setDodgeOrder(cfg.moveFirst ~= false)
    for _, f in ipairs(KERENZIKOV_MULTS) do put(f, cfg.kerenzikovSpeed) end
    for _, f in ipairs(SANDEVISTAN_EVADE_MULTS) do put(f, cfg.sandevistanEvadeSpeed) end

    -- read back what the game now holds, so the report shows real values, not intended ones
    local line = string.format("%s: cooldowns %d/3 set, angle %d/2 set, dodging %d/%d set | in game now: strafe %s s, after hit %s s, evade %s s, angle %d deg | dodge %s s, dash %s s, max dodgers %s, evaders %s, kerenzikov x%s, sandy evade x%s, stand-still dodge rest %s (%d records found), moving dodges first: %s (%d lists)",
        reason or "apply", ok, angleOk, dodgeOk, dodgeTotal,
        tostring(TweakDB:GetFlat("MovementActions.StrafeCooldown.duration")),
        tostring(TweakDB:GetFlat("MovementActions.StrafeCooldownHit.duration")),
        tostring(TweakDB:GetFlat("MovementActions.StrafeEvadeCooldown.duration")),
        cfg.evadeAngle,
        tostring(TweakDB:GetFlat(DODGE_COOLDOWN)), tostring(TweakDB:GetFlat(DASH_COOLDOWN)),
        tostring(TweakDB:GetFlat(DODGE_TICKETS)), tostring(TweakDB:GetFlat(EVADE_TICKETS)), tostring(TweakDB:GetFlat(KERENZIKOV_MULTS[1])),
        tostring(TweakDB:GetFlat(SANDEVISTAN_EVADE_MULTS[1])), stillFlats[1] and tostring(TweakDB:GetFlat(stillFlats[1])) or "-", #stillFlats, tostring(cfg.moveFirst ~= false), ordered)
    print(T .. line)
    -- prints from settings-menu callbacks don't always reach the CET log, so also keep a small file
    local f = io.open("last_apply.txt", "a")
    if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. "  " .. line .. "\n"); f:close() end
end

-- (2026-12-13, settings declutter) A short main page; "Show advanced settings" adds Advanced and Archived at the bottom of
-- the tab (Native Settings' addSubcategory / removeSubcategory work while the tab is open).
local TAB = "/strafetuning"
local function slider(k) return function(v) cfg[k] = v; saveConfig(); apply("slider") end end

local function mainMenu(ns, dsub)
    ns.addRangeFloat(dsub, "Dodge cooldown", "Seconds before an enemy can dodge again. Combat Revolution: 0.01 (dodges almost every shot). Vanilla: 1.",
        0.0, 6, 0.1, "%.1f", cfg.dodgeCooldown, DEFAULTS.dodgeCooldown, slider("dodgeCooldown"))
    ns.addRangeFloat(dsub, "Dash cooldown", "Seconds before an enemy can dash again. Combat Revolution: 0.01. Vanilla: 1.",
        0.0, 6, 0.1, "%.1f", cfg.dashCooldown, DEFAULTS.dashCooldown, slider("dashCooldown"))
    ns.addRangeInt(dsub, "Enemies dodging at once", "How many enemies in a fight may dodge at the same time. 0 = no limit (Combat Revolution).",
        0, 6, 1, cfg.maxDodgers, DEFAULTS.maxDodgers, slider("maxDodgers"))
end

local function advMenu(ns, sub)
    if #angles > 0 then
        local labels, selected, default = {}, 1, 1
        for i, a in ipairs(angles) do
            labels[i] = tostring(a) .. " deg"
            if a == cfg.evadeAngle then selected = i end
            if a == DEFAULTS.evadeAngle then default = i end
        end
        ns.addSelectorString(sub, "Evade-on-aim trigger angle", "How close your aim must be before an enemy side-steps. Wider = they react earlier. Combat Revolution: 60. Vanilla: 10.",
            labels, selected, default, function(i)
                cfg.evadeAngle = angles[i]; saveConfig(); apply("slider")
            end)
    end
    ns.addRangeInt(sub, "Enemies evading your aim at once", "How many enemies of a squad may strafe out of your aim at the same time. Vanilla: 1.",
        1, 6, 1, cfg.maxEvaders, DEFAULTS.maxEvaders, slider("maxEvaders"))
    ns.addSwitch(sub, "Kerenzikov: move first, stand still only without room", "On: an enemy with a Kerenzikov dodges a shot to the side or forward when there is room, and avoids it standing still only when there is not. Off: the game's order (standing still first).",
        cfg.moveFirst ~= false, DEFAULTS.moveFirst, slider("moveFirst"))
    ns.addRangeFloat(sub, "Kerenzikov dodge speed", "How fast Kerenzikov dodges play out. Combat Revolution: 4. Vanilla: 2.",
        1, 6, 0.5, "%.1f", cfg.kerenzikovSpeed, DEFAULTS.kerenzikovSpeed, slider("kerenzikovSpeed"))
    ns.addRangeFloat(sub, "Sandevistan side-step speed", "How fast Sandevistan users side-step out of your aim. Combat Revolution: 14. Vanilla: 7.",
        2, 16, 1, "%.0f", cfg.sandevistanEvadeSpeed, DEFAULTS.sandevistanEvadeSpeed, slider("sandevistanEvadeSpeed"))
end

local ARCHIVED_STRAFE = " Archived: Much Better AI times strafing for every human enemy fighting you, so this reaches only the others (Enemy Tactics' \"Much Better AI's strafes: timing x\" is the lever that counts)."

local function archivedMenu(ns, sub)
    ns.addRangeFloat(sub, "Strafe cooldown", "Seconds between ordinary combat strafes. Combat Revolution: 3. Vanilla: 15." .. ARCHIVED_STRAFE,
        0.5, 15, 0.5, "%.1f", cfg.strafeCooldown, DEFAULTS.strafeCooldown, slider("strafeCooldown"))
    ns.addRangeFloat(sub, "Strafe cooldown after being hit", "Seconds before an enemy you hit can strafe again. Combat Revolution: 1. Vanilla: 5." .. ARCHIVED_STRAFE,
        0.1, 10, 0.1, "%.1f", cfg.strafeHitCooldown, DEFAULTS.strafeHitCooldown, slider("strafeHitCooldown"))
    ns.addRangeFloat(sub, "Evade-on-aim cooldown", "Seconds between side-steps when you aim at an enemy. Combat Revolution: 0.1. Vanilla: 7." .. ARCHIVED_STRAFE,
        0.05, 5, 0.05, "%.2f", cfg.evadeCooldown, DEFAULTS.evadeCooldown, slider("evadeCooldown"))
    ns.addRangeFloat(sub, "Kerenzikov stand-still dodge rest", "Seconds after an enemy with a Kerenzikov dodged a bullet without moving (the shot misses although your crosshair is on it) before it can do so again. Game: 0.25. Higher = rarer. Archived: Enemy Tactics' \"In-place avoids: rest per enemy\" (1.5 s by default) gates the same dodge and supersedes this below its value.",
        0.25, 3, 0.05, "%.2f", cfg.stillDodgeRest, DEFAULTS.stillDodgeRest, slider("stillDodgeRest"))
end

local MENU_ADVANCED = {
    { "/strafe", "Advanced - Evading your aim, Kerenzikov and Sandevistan", advMenu },
    { "/archived", "Archived", archivedMenu },
}
local menuNs, advShown = nil, {}

-- Advanced and Archived on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole
-- in its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local ns = menuNs
    if ns == nil then return end
    if on then
        if #advShown > 0 then return end
        for _, s in ipairs(MENU_ADVANCED) do
            local path = TAB .. s[1]
            if not ns.pathExists(path) then ns.addSubcategory(path, s[2]) end
            advShown[#advShown + 1] = path
            s[3](ns, path)
        end
    else
        for i = #advShown, 1, -1 do
            ns.removeSubcategory(advShown[i])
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
    menuNs = ns
    if not ns.pathExists(TAB) then ns.addTab(TAB, "NGO - Enemy Tactics MBAI bridge") end
    local dsub = TAB .. "/dodge"
    if not ns.pathExists(dsub) then ns.addSubcategory(dsub, "Enemy dodging (lower cooldown = harder to hit)") end
    mainMenu(ns, dsub)
    ns.addSwitch(dsub, "Show advanced settings", "Shows Advanced (evading your aim, the Kerenzikov and Sandevistan dodges) and Archived (the strafe cooldowns and the stand-still dodge rest, which other mods now decide) at the bottom of this tab. Off hides them again; the values stay as they are and enemies dodge the same either way.", cfg.showAdvanced == true, false,
        function(v) cfg.showAdvanced = v; saveConfig(); showAdvanced(v) end)
    if cfg.showAdvanced == true then showAdvanced(true) end
end

local StrafeTuning = {}
StrafeTuning.apply = apply

registerForEvent("onInit", function()
    loadConfig()
    findAngles()
    local found = {}
    for _, a in ipairs(angles) do found[#found + 1] = tostring(a) end
    print(T .. "evade angles available on this game version: " .. table.concat(found, ", "))
    -- if the saved angle doesn't exist here, fall back to the default
    local valid = false
    for _, a in ipairs(angles) do if a == cfg.evadeAngle then valid = true end end
    if not valid then cfg.evadeAngle = DEFAULTS.evadeAngle end
    apply("startup")
    buildMenu()
end)

return StrafeTuning
