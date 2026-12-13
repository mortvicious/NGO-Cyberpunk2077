-- CombatAwareness (Local Fixes - Game 2.5 compatibility)
--   * "Cancel stuck combat" hotkey: CET overlay -> Bindings -> CombatAwareness.
--     Resets every enemy locked onto V and leaves combat (PreemBodycam's MaxTac THREAT meter then
--     winds down on its own, since it follows the game's combat state).
--   * Attention indicator: orange arcs around the crosshair pointing at NPCs whose attention on V is
--     growing - like the damage-direction indicator, before combat starts.
-- Game-side helpers: r6\scripts\LocalFixes_Game25\CombatAwareness.reds (LFCombatAwareness).
-- Settings: Settings -> Mods -> NGO - System Reaper HUD (saved to config.json in this folder; Advanced, Debug and Archived behind
-- "Show advanced settings" in General).

local GameUI = require("GameUI")
local compass = require("compass")
local feed = require("feed")
local corpcam = require("corpcam")
local U = require("inkutil")
local bodyhud = require("bodyhud")
local hudfit = require("hudfit")
local tally = require("tally")
local intake = require("intake")
local wire = require("wire")
local shroud = require("shroud")
local cones = require("cones")
local vitals = require("vitals")

local T = "[CombatAwareness] "
local DEFAULTS = {
    -- the whole HUD at once (2026-12-01): 1 shown, 2 everything this mod draws is hidden (the game's HUD is left
    -- as it is, back in its own places), 3 the whole HUD layer is hidden - this mod's, the game's and other mods'
    hudMode       = 1,
    showAdvanced  = false, -- the menu: Advanced, Debug and Archived subcategories shown at the bottom of the tab (menu only)
    -- V's health on the whole HUD (2026-12-02): amber flicks when hurt, red drop-outs when critical (vitals.lua)
    vitals        = true,
    vitalsWarn    = 50,    -- % health at or under which the HUD flicks amber
    vitalsCrit    = 25,    -- % health at or under which it glitches red, dropping away and coming back
    indicator     = true,  -- draw the attention arcs
    minAttention  = 5,     -- % detection before an NPC shows up
    range         = 60,    -- metres scanned
    showAlerted   = false, -- also show NPCs already fully alerted (100%, i.e. in combat)
    radius        = 0.17,  -- ring radius as a fraction of screen height
    opacity       = 1.0,
    -- bodycam compass (top centre, Preem Bodycam overlay style)
    compass        = true,
    compassWithBodycamOnly = true, -- only while Preem Bodycam is active (its overlay is up); the panel has its own (Archived)
    hudInThirdPerson = true,       -- ... and while it steps aside for a third-person camera (it is on, but its overlay is not)
    compassPalette = 0,     -- 0 match the bodycam design, 1 Netrunner, 2 NCPD, 3 MaxTac, 4 Trauma Team, 5 Civilian
    paletteV = 2,
    compassThreats = true,  -- red ticks towards NPCs noticing V
    compassOpacity = 0.85,
    compassScale   = 1.0,
    compassY       = 170,   -- distance from the top edge in pixels (Preem Bodycam's top lines sit at 170)
    textScale      = 0.65,  -- our text size, same units as Preem Bodycam's Text Scale (yours: 0.6)
    compassObjText = true,  -- short objective text next to the objective distance
    compassObjChars = 32,   -- max characters of that text
    compassStreet  = true,  -- street / crossroad / area line (needs Street Location System)
    compassVehicle = true,  -- marker for V's vehicle
    -- minimap feed (Limited HUD's minimap module off - this one owns the minimap)
    feed           = true,  -- on foot the map only locks on after standing still
    feedStillTime  = 1.5,   -- seconds standing still before the map reconnects
    feedMoveGrace  = 3.0,   -- seconds the map keeps working, glitching, after V starts to move (0 = it drops at once)
    streamLive     = "move",-- Preem Bodycam's STREAM LIVE block: "move" left of the map, "hide", "off"
    streamLiveShift = 700,  -- how far left it moves (HUD units at 2160p)
    -- equipment + RAM panel (bottom right)
    panel          = true,
    panelWithBodycamOnly = true,
    panelOpacity   = 0.85,
    panelScale     = 1.0,
    panelLift      = 20,    -- extra gap above Preem Bodycam's bottom-right line (pixels)
    -- corporate bodycam designs (drawn by us instead of Preem Bodycam's text)
    corpSkin       = 3,     -- 0 off (Preem Bodycam's own design), 1 Arasaka, 2 Militech, 3 System Reaper (default since 2026-12-13)
    corpMarkers    = true,  -- (old switch, read once into markMode)
    markMode       = 1,     -- tracked members: 0 no marks, 1 map pin (minimap + world), 2 outline
    outlineColor   = 0,     -- 0 white, 1 pale gold, 2 red, 3 aqua, 4 violet
    outlineGlow    = true,  -- outline: a soft glow now and then instead of always on
    corpThroughWalls = false, -- world markers / outlines through walls
    corpRange      = 120,   -- metres
    reaperFactions = { Hostile = true, Arasaka = true },   -- what System Reaper tracks
    nvHidePanel    = true,  -- a vision mode on (NGO - Night Vision / Preem): hide the equipment panel (its readouts sit there)
    -- System Reaper: other HUD parts make room (hudfit.lua)
    fitOn          = true,  -- move / scale / hide the parts that sit where System Reaper draws
    callScale      = 0.85,  -- size of the call window in the comms bay (1 = the game's own size)
    fit            = {},    -- per part: "auto" (default) / "off" (leave it) / "hide"
    reaperCardY    = 0.39,  -- System Reaper: how far down THE MARK (right side) starts, share of the screen height
    reaperShade    = 0,     -- System Reaper: black backing behind the text blocks (0 = flat, like the Netrunner feed)
    reaperSpine    = 1,     -- (older configs: 0 off, 1 left edge, 2 right edge; read once into the two below)
    -- System Reaper: the emblem that lights up while time is slowed (reaper.lua, emblem.lua)
    reaperEmblem   = 3,     -- 0 off, 1 drawn spine, 2 the installed Sandevistan, 3 spinal coil, 4 spine in profile
    reaperEmblemPlace = 6,  -- 1 left of the crosshair, 2 right of it, 3 bottom centre, 4 left margin, 5 right margin, 6 on the bottom line (left of REAPER-NET)
    reaperEmblemSize = 1.0, -- its size (1 = as designed; on the bottom line 1 = as tall as the RAM brain)
    emblemV        = 2,     -- (which emblem defaults a saved config has seen)
    reaperEmblemIdle = false, -- stay on screen, dim, while time runs normally
    ramBrain       = true,  -- equipment panel: RAM as a brain stem that fills
    reaperMapText  = true,  -- System Reaper: the minimap's own time and place in the design's lettering
    reaperShroud   = true,  -- System Reaper: optical camo on the bottom line (shroud.lua)
    reaperShroudGhost = 0.5, -- ... and how far the rest of the design fades while V is cloaked (1 = not at all)
    reaperPalette  = 1,     -- System Reaper's colours: 1 bone and crimson, 2 Night City (the game HUD's own colours)
    reaperGen      = 2,     -- System Reaper: 1 legacy (reaper.lua), 2 new generation (reaper_ng.lua, 2026-12-02)
    reaperBoss     = true,  -- System Reaper (new generation): the boss health bar, top centre (bossbar.lua, 2026-12-03)
    reaperBossHide = true,  -- ... and the game's own boss bar hidden while ours is up (BossBar.reds)
    reaperSandy      = true, -- System Reaper (new generation): the Sandevistan mod's three meters (spmeters.lua, 2026-12-10)
    reaperSandyPlace = 1,    -- 1 left under INTAKE, 2 right under the target, 3 bottom right above REAPER-NET
    reaperSandyY     = 0,    -- nudge in HUD pixels
    reaperSandyRest  = true, -- dim on screen also when all three are zero
    -- enemy sight on the minimap, as it really is (cones.lua + VisionCones.reds)
    coneMode       = 2,     -- 1 off, 2 when the game shows its own cone (out of combat), 3 every hostile on the map
    coneHideGame   = true,  -- hide the game's own cone picture while the real shapes are drawn
    coneMaxRange   = 45,    -- metres drawn; a shape that reaches further is drawn open
    coneScale      = 0,     -- map pixels per metre; 0 = measured from the markers
    coneTurn       = 1,     -- direction correction: 1 none, 2 +90, 3 +180, 4 +270 degrees
    coneFlip       = false, -- direction mirrored
    coneOpacity    = 0.55,
    coneTone       = 1,     -- 1 bone, 2 amber, 3 red, 4 HUD blue
    coneLog        = false, -- write the calibration line to combat_awareness.log now and then (Debug)
}
-- factions System Reaper can track (gamedataAffiliation names; "Hostile" = anyone hostile to V)
local FACTIONS = { "Hostile", "Arasaka", "Militech", "KangTao", "NCPD", "Maelstrom", "TygerClaws", "Valentinos",
    "SixthStreet", "TheMox", "Animals", "VoodooBoys", "Scavengers", "Wraiths", "Barghest", "NetWatch",
    "Biotechnica", "Aldecaldos", "TraumaTeam" }
local cfg = {}
local CONFIG = "config.json"

local function loadConfig()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    cfg.reaperFactions = { Hostile = true, Arasaka = true }
    cfg.fit = {}
    local f = io.open(CONFIG, "r")
    if f then
        local ok, data = pcall(json.decode, f:read("*a"))
        f:close()
        if ok and type(data) == "table" then
            for k, v in pairs(data) do if DEFAULTS[k] ~= nil then cfg[k] = v end end
            -- older configs picked a palette by hand; switch them to "match the bodycam design" once
            if data.paletteV == nil then cfg.compassPalette = 0 end
            if data.markMode == nil and data.corpMarkers == false then cfg.markMode = 0 end
            if type(cfg.reaperFactions) ~= "table" then cfg.reaperFactions = { Hostile = true, Arasaka = true } end
            if type(cfg.fit) ~= "table" then cfg.fit = {} end
            -- the emblem moved from beside the crosshair to the bottom line: configs saved before that go there once
            if data.emblemV == nil and data.reaperEmblemPlace ~= nil then
                cfg.reaperEmblemPlace, cfg.reaperEmblemSize = DEFAULTS.reaperEmblemPlace, DEFAULTS.reaperEmblemSize
            end
            -- the spine's old setting (off / left edge / right edge), carried over once
            if data.reaperEmblem == nil and data.reaperSpine == 0 then cfg.reaperEmblem = 0 end
            if data.reaperEmblemPlace == nil and data.reaperSpine == 2 then cfg.reaperEmblemPlace = 5 end
        end
    end
end

local function saveConfig()
    local f = io.open(CONFIG, "w")
    if f then f:write(json.encode(cfg)); f:close() end
end

local function trace(line)
    local f = io.open("combat_awareness.log", "a")
    if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. "  " .. line .. "\n"); f:close() end
end

-- ---------------------------------------------------------------- cancel combat
registerHotkey("lf_cancel_combat", "Cancel stuck combat", function()
    local player = Game.GetPlayer()
    if not player then return end
    local n = LFCombatAwareness.CancelCombat(player)
    trace("cancel combat: " .. tostring(n) .. " enemies reset")
end)

-- ---------------------------------------------------------------- status report
-- Read-only snapshot of what can block the phone / keep V "wanted". Every read is pcall'd
-- (reads only - no TweakDB writes), so a function missing on this game/mod version shows "n/a".
local function try(fn, ...)
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
    return nil, "n/a (" .. tostring(a):sub(1, 80) .. ")"
end

local function tdbName(id)
    local s = try(function() return TDBID.ToStringDEBUG(id) end)
    return s or tostring(id)
end

local RESTRICT_WORDS = { "NoPhone", "Phone", "NoCalling", "BlockAllHubMenu", "NoCombat", "NoFastTravel",
    "VehicleScene", "NoWorkspot", "Restriction", "NoQuickHacks" }

local function writeStatusReport()
    local player = Game.GetPlayer()
    local out = {}
    local function add(s) out[#out + 1] = s end
    add("Combat Awareness status report  " .. os.date("%Y-%m-%d %H:%M:%S"))
    if not player then add("no player (load a save first)"); return out end

    -- combat flag: the vanilla phone refuses to open while this is InCombat
    local combat = try(function()
        return player:GetPlayerStateMachineBlackboard():GetInt(Game.GetAllBlackboardDefs().PlayerStateMachine.Combat)
    end)
    local combatNames = { [0] = "Default", [1] = "InCombat", [2] = "OutOfCombat", [3] = "Stealth" }
    add(string.format("PSM combat state: %s (%s)   <- 1 = InCombat blocks the phone", tostring(combat), combatNames[combat or -1] or "?"))
    local high = try(function()
        return player:GetPlayerStateMachineBlackboard():GetInt(Game.GetAllBlackboardDefs().PlayerStateMachine.HighLevel)
    end)
    add("PSM high level (scene tier): " .. tostring(high))
    local phoneOn, perr = try(function()
        return Game.GetScriptableSystemsContainer():Get("PhoneSystem"):IsPhoneEnabled()
    end)
    add("Phone enabled: " .. tostring(phoneOn) .. (perr and ("  " .. perr) or ""))

    -- phone call state: the phone only opens again after the last call reached EndCall / Undefined
    local callInfo = try(function()
        local bb = Game.GetBlackboardSystem():Get(Game.GetAllBlackboardDefs().UI_ComDevice)
        return bb:GetVariant(Game.GetAllBlackboardDefs().UI_ComDevice.PhoneCallInformation)
    end)
    if callInfo then
        add(string.format("Last call: phase %s, mode %s, contact %s, player calling %s",
            tostring((try(function() return callInfo.callPhase end))), tostring((try(function() return callInfo.callMode end))),
            tostring((try(function() return Game.NameToString(callInfo.contactName) end))),
            tostring((try(function() return callInfo.isPlayerCalling end)))))
    else
        add("Last call: no call value")
    end
    add("Engine IsPhoneCallActive: " .. tostring((try(function() return Game.GetPhoneManager():IsPhoneCallActive() end))))
    add("PSM zone (2 = safe zone): " .. tostring((try(function()
        return player:GetPlayerStateMachineBlackboard():GetInt(Game.GetAllBlackboardDefs().PlayerStateMachine.Zones)
    end))))
    for _, fact in ipairs({ "chromepit_in_pit" }) do
        add(string.format("Fact %s = %s", fact, tostring((try(function() return Game.GetQuestsSystem():GetFactStr(fact) end)))))
    end

    -- status effects on V (restriction-looking ones are flagged)
    add("")
    add("Status effects on V:")
    local effects = try(function() return Game.GetStatusEffectSystem():GetAppliedEffects(player:GetEntityID()) end) or {}
    for _, e in ipairs(effects) do
        local rec = try(function() return e:GetRecord() end)
        local name = rec and tdbName(rec:GetID()) or "?"
        local tags = {}
        if rec then
            local tl = try(function() return rec:GameplayTags() end) or {}
            for _, t in ipairs(tl) do
                tags[#tags + 1] = tostring((try(function() return Game.NameToString(t) end)) or (try(function() return t.value end)) or "?")
            end
        end
        local tagStr = table.concat(tags, ",")
        local flag = ""
        for _, w in ipairs(RESTRICT_WORDS) do
            if name:find(w) or tagStr:find(w) then flag = "  <== RESTRICTION"; break end
        end
        add(string.format("  %s  [%s]%s", name, tagStr, flag))
        if flag ~= "" then
            -- who applied it, how many stacks, how long it has left (-1 = infinite)
            local inst = try(function() return e:GetInstigatorEntityID() end)
            local instEnt = inst and try(function() return Game.FindEntityByID(inst) end)
            local instRec = instEnt and try(function() return tdbName(instEnt:GetRecordID()) end)
            local instData = try(function() return tdbName(e:GetInstigatorStaticDataID()) end)
            add(string.format("      source entity %s%s | source data %s | stacks %s | remaining %s s",
                tostring(inst and (try(function() return inst.hash end)) or inst),
                instRec and (" (" .. instRec .. ")") or "",
                tostring(instData), tostring((try(function() return e:GetStackCount() end))),
                tostring((try(function() return e:GetRemainingDuration() end)))))
        end
    end
    if #effects == 0 then add("  (none / could not read)") end
    -- the effect objects are let go NOW, while the game still holds them itself (see CombatAwareness.reds,
    -- EffectTimes: one that runs out while only Lua holds it crashes the game when Lua's sweep destroys it)
    effects = nil
    collectgarbage()

    -- police
    add("")
    local ps = try(function() return Game.GetScriptableSystemsContainer():Get("PreventionSystem") end)
    if ps then
        add("Police heat stage: " .. tostring((try(function() return ps:GetHeatStageAsInt() end))))
        add("Police chasing V: " .. tostring((try(function() return ps:IsChasingPlayer() end))))
        add("Prevention system active: " .. tostring((try(function() return ps:IsActive() end))))
        for _, d in ipairs({ { 1, "Night City" }, { 2, "Dogtown" }, { 3, "Badlands" } }) do
            local v, err = try(function() return ps:GetStickyHeatStageInt(d[1]) end)
            add(string.format("NCPD Duty Expansion sticky heat - %s: %s", d[2], tostring(v or err)))
        end
        -- NCPD Duty Expansion standing: below (Standing Threshold - Hostile, default 5) x Street Cred the
        -- NCPD's idle attitude to V turns Hostile and every officer is switched to hostile.
        local standing = try(function() return ps:CalculateStandingFromProfile() end)
        local cred = try(function() return Game.GetStatsSystem():GetStatValue(player:GetEntityID(), gamedataStatType.StreetCred) end)
        add(string.format("NCPD standing: %s | Street Cred: %s | hostile below ~%s (5 x Street Cred, default setting)",
            tostring(standing), tostring(cred), cred and tostring(math.floor(cred * 5)) or "?"))
        add("NCPD idle attitude to V: " .. tostring((try(function() return ps.NCPDProfile_CurrentIdleAttitude end))))
        local fields = { "fine", "bounty", "bodyCountPolice", "assaultCountPolice", "bodyCountCivilian", "assaultCountCivilian",
            "timesBeingWanted_3", "timesBeingWanted_4", "timesBeingWanted_5", "accountBalance", "IsSubscribed" }
        local parts = {}
        for _, f in ipairs(fields) do
            parts[#parts + 1] = f .. "=" .. tostring((try(function() return ps["NCPDProfile_" .. f] end)))
        end
        add("NCPD profile: " .. table.concat(parts, ", "))
    else
        add("PreventionSystem: not found")
    end
    local inDT = try(function() return Game.GetPreventionSpawnSystem():IsPlayerInDogTown() end)
    add("V in Dogtown: " .. tostring(inDT))
    for _, grp in ipairs({ "barghest", "police", "ncpd", "militech" }) do
        local rel = try(function() return Game.GetAttitudeSystem():GetAttitudeRelation(grp, "player") end)
        add(string.format("Attitude %s -> player: %s", grp, tostring(rel)))
    end

    -- who keeps V in combat
    add("")
    add("HUD (bodycam pieces):")
    local okT, tree = pcall(feed.debugTree)
    if okT and tree then for _, l in ipairs(tree) do add("  " .. l) end else add("  tree failed: " .. tostring(tree)) end
    add("")
    add("Enemies with V on their threat list / fully alerted (<= keep the combat flag on):")
    local pos = player:GetWorldPosition()
    local listed = 0
    local threats = try(function() return player:GetTargetTrackerComponent():GetHostileThreats(false) end) or {}
    for _, t in ipairs(threats) do
        local ent = t.entity
        if ent then
            local rid = try(function() return tdbName(ent:GetRecordID()) end) or "?"
            local ep = try(function() return ent:GetWorldPosition() end)
            local dist = ep and math.sqrt((ep.x - pos.x) ^ 2 + (ep.y - pos.y) ^ 2 + (ep.z - pos.z) ^ 2) or -1
            add(string.format("  threat: %s  %.0f m", rid, dist))
            listed = listed + 1
        end
    end
    local scan = try(function() return LFCombatAwareness.Scan(player, 200.0, 100.0) end) or {}
    for i = 1, #scan - 3, 4 do
        local dx, dy, dz = scan[i] - pos.x, scan[i + 1] - pos.y, scan[i + 2] - pos.z
        add(string.format("  fully alerted NPC at %.0f m", math.sqrt(dx * dx + dy * dy + dz * dz)))
        listed = listed + 1
    end
    if listed == 0 then add("  none") end
    return out
end

local function statusReport(source)
    local ok, lines = pcall(writeStatusReport)
    if not ok then lines = { "report failed: " .. tostring(lines) } end
    local f = io.open("status_report.txt", "w")
    if f then f:write(table.concat(lines, "\n") .. "\n"); f:close() end
    trace("status report written (" .. source .. ")")
    local player = Game.GetPlayer()
    if player then pcall(function() player:SetWarningMessage("Status report written (Combat Awareness)") end) end
end

registerHotkey("lf_status_report", "Write status report", function() statusReport("hotkey") end)

-- ---------------------------------------------------------------- clear police heat
-- Uses NCPD Duty Expansion's own console helpers (its Help() lists them) when it's installed:
-- vanilla heat -> 0, Sticky Heat of the district V is standing in -> 0, outstanding fine cleared.
-- Then resets combat. Sticky Heat is per district (Night City / Dogtown / Badlands): stand in the
-- district that keeps hunting you when you press it.
local function clearPoliceHeat(source)
    local done = {}
    local function step(label, fn)
        local ok, err = pcall(fn)
        done[#done + 1] = label .. (ok and " ok" or (" failed: " .. tostring(err):sub(1, 60)))
    end
    step("vanilla heat", function() NCPDDutyExpansion.SetVanillaHeat(0) end)
    step("sticky heat (this district)", function() NCPDDutyExpansion.SetStickyHeat(0) end)
    step("fine", function() NCPDDutyExpansion.ClearFine() end)
    local player = Game.GetPlayer()
    if player then step("combat", function() LFCombatAwareness.CancelCombat(player) end) end
    trace("clear police heat (" .. source .. "): " .. table.concat(done, "; "))
    if player then pcall(function() player:SetWarningMessage("Police heat cleared (this district)") end) end
end

registerHotkey("lf_clear_heat", "Clear police heat (this district)", function() clearPoliceHeat("hotkey") end)

-- ---------------------------------------------------------------- unblock phone
-- Removes the phone / menu locks a scripted sequence leaves behind when it's interrupted (death,
-- rebirth, teleport, reload). Safe-zone restrictions (NoCombat, walk-only, no vehicle summoning in
-- apartments / bars) are left alone - they clear when you walk out. If a quest or mod still needs a
-- lock it applies it again, so this can't break an active sequence for long.
local PHONE_LOCKS = {
    "BaseStatusEffect.PhoneInterrupted",
    "GameplayRestriction.PhoneInterrupted",
    "GameplayRestriction.NoPhone",
    "GameplayRestriction.BlockAllMenu",
}

local function unblockPhone(source)
    local player = Game.GetPlayer()
    if not player then return end
    local high = try(function()
        return player:GetPlayerStateMachineBlackboard():GetInt(Game.GetAllBlackboardDefs().PlayerStateMachine.HighLevel)
    end)
    if high and high > 1 then
        trace("unblock phone (" .. source .. "): skipped, V is in a scene (tier " .. tostring(high) .. ")")
        pcall(function() player:SetWarningMessage("Not now - you're in a scene") end)
        return
    end
    local removed = {}
    for _, name in ipairs(PHONE_LOCKS) do
        local id = TweakDBID.new(name)
        local n = 0
        while n < 10 and (try(function() return StatusEffectSystem.ObjectHasStatusEffect(player, id) end)) do
            pcall(function() StatusEffectHelper.RemoveStatusEffect(player, id) end)
            n = n + 1
        end
        if n > 0 then removed[#removed + 1] = name .. " x" .. n end
    end
    local phoneOn = try(function() return Game.GetScriptableSystemsContainer():Get("PhoneSystem"):IsPhoneEnabled() end)
    trace("unblock phone (" .. source .. "): removed " .. (#removed > 0 and table.concat(removed, ", ") or "nothing")
        .. " | phone enabled now: " .. tostring(phoneOn))
    pcall(function() player:SetWarningMessage(#removed > 0 and "Phone unblocked" or "No phone locks found") end)
end

registerHotkey("lf_unblock_phone", "Unblock phone (remove stuck phone/menu locks)", function() unblockPhone("hotkey") end)

-- ---------------------------------------------------------------- attention indicator
local blips = {}        -- { angle = radians (0 = ahead, + = right), level = 0..1 }
local scanTimer = 0
local SCAN_EVERY = 0.15
local hidden = true     -- menus, scenes, loading, photo mode, braindance - or switched off by the player (hudMode)
local gameHidden = true -- the same without the player's switch: what the game's own state says
local scanErrors = 0

-- Lua's memory sweep, run on purpose at the two moments a pause is not seen: when a save starts loading and when
-- the session ends. Why (crashes of 2026-12-01 18:55 and 19:18, both seconds after a save had loaded, both
-- inside the destruction of a game object): Lua - one memory for every CET mod - keeps each game object it was
-- ever handed until its sweep gets to it, which can be long after. An object of the session that has just
-- ended is then destroyed by the sweep, in the middle of the new session. Sweeping while the old session is
-- still there lets go of those objects when the game can still take them apart itself.
-- It cannot let go of what another mod keeps on purpose, and it is not known that this was the cause of 19:18.
local wasLoading, sweeps = false, 0
local function sweepLua(why)
    local before = collectgarbage("count")
    collectgarbage(); collectgarbage()      -- (twice: objects with a finaliser are freed on the second pass)
    sweeps = sweeps + 1
    if sweeps <= 5 then trace(string.format("lua sweep (%s): %.0f MB -> %.0f MB", why, before / 1024, collectgarbage("count") / 1024)) end
end

local function updateHidden()
    local loading = GameUI.IsLoading()
    if loading and not wasLoading then pcall(sweepLua, "a save starts loading") end
    wasLoading = loading
    gameHidden = GameUI.IsDetached() or loading or GameUI.IsMenu() or GameUI.IsScene()
        or GameUI.IsPhoto() or GameUI.IsBraindance()
    hidden = gameHidden or (cfg.hudMode or 1) ~= 1
end

-- "Hide everything" (hudMode 3): the HUD layer itself is made see-through - everything on it goes, this mod's
-- pieces, the game's HUD and other mods' overlays alike. Nothing is removed or edited: one opacity on the layer's
-- window, put back the moment the mode changes, on a CET reload and on shutdown. Checked twice a second (the
-- game builds the layer anew with every loaded save).
-- (Kept out of the big functions below on purpose: CET's Lua allows a function 60 outside variables.)
local layerOff, layerT = false, 0
local function hudLayer()
    local ok, vw = pcall(function() return Game.GetInkSystem():GetLayer("inkHUDLayer"):GetVirtualWindow() end)
    return ok and vw or nil
end
local function applyHudLayer(dt, force)
    layerT = layerT + (dt or 0)
    local want = (cfg.hudMode or 1) == 3
    if not force and layerT < 0.5 then return end
    layerT = 0
    if not want and not layerOff then return end          -- nothing of ours to undo: the layer is never touched
    local vw = hudLayer()
    if not vw then return end
    pcall(function() vw:SetOpacity(want and 0.0 or 1.0) end)
    layerOff = want
end
local function restoreHudLayer()
    if layerOff then pcall(function() local vw = hudLayer(); if vw then vw:SetOpacity(1.0) end end) end
    layerOff = false
end
local function setHudMode(mode, how)
    cfg.hudMode = mode
    saveConfig(); updateHidden(); applyHudLayer(0, true)
    trace("whole HUD: " .. ((mode == 3 and "everything hidden") or (mode == 2 and "Combat Awareness hidden") or "shown") .. " (" .. how .. ")")
end
-- (its own function: the update loop is near CET's limit of outside variables)
local function updateVitals(dt)
    local active = not gameHidden and (cfg.hudMode or 1) ~= 3
    pcall(vitals.update, cfg, dt, hudLayer(), active, Game.GetPlayer())
end

local function scan()
    blips = {}
    if hidden or not (cfg.indicator or (cfg.compass and cfg.compassThreats)) then return end
    local player = Game.GetPlayer()
    if not player then return end
    local data = LFCombatAwareness.Scan(player, cfg.range, cfg.minAttention)
    if not data or #data < 4 then return end

    local cam = Game.GetCameraSystem()
    local fwd = cam and cam:GetActiveCameraForward() or player:GetWorldForward()
    local pos = player:GetWorldPosition()
    local flen = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
    if flen < 0.001 then return end
    local fx, fy = fwd.x / flen, fwd.y / flen

    for i = 1, #data - 3, 4 do
        local d = data[i + 3]
        if cfg.showAlerted or d < 100 then
            local dx, dy = data[i] - pos.x, data[i + 1] - pos.y
            local ahead = dx * fx + dy * fy
            local right = dx * fy - dy * fx
            table.insert(blips, { angle = math.atan2(right, ahead), level = math.min(d, 100) / 100 })
        end
    end
end

local function drawArc(dl, cx, cy, r, thick, angle, halfWidth, color)
    local steps = 8
    local a0 = angle - halfWidth
    local step = (2 * halfWidth) / steps
    for k = 0, steps - 1 do
        local s1, s2 = a0 + k * step, a0 + (k + 1) * step
        local x1i, y1i = cx + (r) * math.sin(s1), cy - (r) * math.cos(s1)
        local x1o, y1o = cx + (r + thick) * math.sin(s1), cy - (r + thick) * math.cos(s1)
        local x2i, y2i = cx + (r) * math.sin(s2), cy - (r) * math.cos(s2)
        local x2o, y2o = cx + (r + thick) * math.sin(s2), cy - (r + thick) * math.cos(s2)
        ImGui.ImDrawListAddQuadFilled(dl, x1i, y1i, x1o, y1o, x2o, y2o, x2i, y2i, color)
    end
end

local function drawIndicator()
    if hidden or not cfg.indicator or #blips == 0 then return end   -- arcs; the compass reads blips too
    local w, h = GetDisplayResolution()
    ImGui.SetNextWindowPos(0, 0)
    ImGui.SetNextWindowSize(w, h)
    if ImGui.Begin("##lf_attention", ImGuiWindowFlags.NoTitleBar + ImGuiWindowFlags.NoBackground + ImGuiWindowFlags.NoInputs
        + ImGuiWindowFlags.NoMove + ImGuiWindowFlags.NoResize + ImGuiWindowFlags.NoSavedSettings
        + ImGuiWindowFlags.NoFocusOnAppearing + ImGuiWindowFlags.NoBringToFrontOnFocus + ImGuiWindowFlags.NoScrollbar) then
        local dl = ImGui.GetWindowDrawList()
        local cx, cy = w / 2, h / 2
        local r = h * cfg.radius
        for _, b in ipairs(blips) do
            -- grows wider, thicker and more opaque as attention rises; turns red-orange when fully alerted
            local lvl = b.level
            local g = lvl >= 1 and 0.28 or (0.62 - 0.22 * lvl)
            local alpha = (0.30 + 0.70 * lvl) * cfg.opacity
            local thick = h * (0.006 + 0.008 * lvl)
            local half = math.rad(9 + 9 * lvl)
            drawArc(dl, cx, cy, r, thick + h * 0.004, b.angle, half, ImGui.GetColorU32(0, 0, 0, alpha * 0.35)) -- soft shadow
            drawArc(dl, cx, cy, r + h * 0.002, thick, b.angle, half, ImGui.GetColorU32(1.0, g, 0.08, alpha))
        end
    end
    ImGui.End()
end

-- ---------------------------------------------------------------- settings menu
-- (2026-12-13, settings declutter) One tab, "System Reaper HUD" (its path stays /combatawareness): a short main page -
-- General, Pieces, Sandevistan meters, Marks - and, behind "Show advanced settings", the Advanced subcategories (places,
-- sizes, opacities, the factions, the other HUD parts, feed timings, Tools), Debug and Archived at the bottom of the tab, added and
-- taken away live with Native Settings' addSubcategory / removeSubcategory. Keys, saved values and behaviour are as before.
-- Each subcategory is its own function taking the helper table H (CET's Lua: at most 60 outside variables per function).
local function menu_general(H, p)
    local ns = H.ns
    ns.addSelectorString(p, "HUD", "Show: everything as set in this tab. Hide System Reaper HUD: nothing this mod draws is shown (arcs, compass, System Reaper, minimap feed, equipment panel) and the game's own HUD goes back to its usual places. Hide everything: the whole HUD layer is hidden - the game's HUD, this mod's and other mods' overlays, crosshair, markers, subtitles and dialogue choices included; menus still work. A key for it can be bound in CET's Bindings: Hide / show the whole HUD.",
        { "Show", "Hide System Reaper HUD", "Hide everything" }, cfg.hudMode or 1, DEFAULTS.hudMode,
        function(i) setHudMode(i, "menu") end)
    ns.addSelectorString(p, "Design", "Replaces Preem Bodycam's text overlay with ours while the bodycam is active (its camera, sway and screen effects stay). System Reaper (the default): dark cyber-assassin HUD - sigil, tracked targets with range spread, target card with tactical hints, last mark (scanner-style), situation report. Arasaka: top-tier, animated, threat matrix, corp assets, security log. Militech: military recon. The compass, minimap feed and panel take its colours.",
        { "Off (Preem Bodycam's own)", "Arasaka", "Militech", "System Reaper" }, (cfg.corpSkin or DEFAULTS.corpSkin) + 1, DEFAULTS.corpSkin + 1, function(i) cfg.corpSkin = i - 1; saveConfig() end)
    ns.addSwitch(p, "Only while Preem Bodycam is active", "Show the bodycam compass only while Preem Bodycam's overlay is up. Off: it stays on screen without it. (The designs above always need the overlay; the equipment panel has its own switch under Archived, on by default.)",
        cfg.compassWithBodycamOnly, DEFAULTS.compassWithBodycamOnly, function(v) cfg.compassWithBodycamOnly = v; saveConfig() end)
    ns.addSwitch(p, "HUD in third person", "Preem Bodycam steps aside while another mod holds the camera (third-person view), and its overlay goes. On: our pieces - the bodycam design, the compass, the equipment panel - stay on screen meanwhile. Off: they go with it, as before (which leaves no HUD at all in third person).",
        cfg.hudInThirdPerson, DEFAULTS.hudInThirdPerson, function(v) cfg.hudInThirdPerson = v; saveConfig() end)
    ns.addRangeFloat(p, "Text size (all bodycam pieces)", "Same units as Preem Bodycam's Text Scale. Compass, minimap feed and equipment panel follow it.",
        0.4, 1.2, 0.05, "%.2f", cfg.textScale, DEFAULTS.textScale, function(v) cfg.textScale = v; saveConfig(); compass.reset(); feed.reset(); bodyhud.reset() end)
    local names = { "Match bodycam design" }
    for i, pal in ipairs(U.PALETTES) do names[i + 1] = pal.name end
    ns.addSelectorString(p, "Palette", "Colours of the compass, minimap feed and equipment panel. 'Match bodycam design' follows whatever Preem Bodycam design is showing.",
        names, (cfg.compassPalette or 0) + 1, DEFAULTS.compassPalette + 1, function(i) cfg.compassPalette = i - 1; saveConfig(); compass.reset(); feed.reset(); bodyhud.reset() end)
    ns.addSelectorString(p, "System Reaper: colours", "Bone and crimson = Reaper's own. Night City = the same design in the game HUD's own colours (its red for labels, its blue for values, its combat red for alerts), so calls, quests and the rest of the game HUD sit beside it without a clash; with HUD Painter installed it follows the colours you set there (picked up when the design is rebuilt: on a load, or by flipping this setting). The other way round - the game HUD in Reaper's colours - is the HUD Painter preset \"System Reaper\" that comes with this mod.",
        { "Bone and crimson", "Night City (game HUD colours)" }, cfg.reaperPalette or 1, DEFAULTS.reaperPalette, function(i) cfg.reaperPalette = i; saveConfig(); U.reaperTheme(cfg); feed.layoutChanged = true end)
    ns.addSelectorString(p, "System Reaper: time-slow emblem", "What lights up while time is slowed (Sandevistan, Kerenzikov, focus). It stays still: it turns from bone to red by how much time is slowed, a pulse of red runs up through it, and it glitches; beside it: what slows time, by how much, and the Sandevistan's charge. Sandevistan = the model you have installed. Spinal coil = a spine coiled into a spiral. Spine = a spine in profile. Drawn spine = the earlier one made of strokes, in a margin (also used while the icon archive is not loaded: it needs a game restart after installing). Its place and size: Advanced - System Reaper.",
        { "Off", "Drawn spine", "Sandevistan (installed model)", "Spinal coil", "Spine" }, (cfg.reaperEmblem or 3) + 1, DEFAULTS.reaperEmblem + 1, function(i) cfg.reaperEmblem = i - 1; saveConfig(); corpcam.reset() end)
    ns.addSwitch(p, "System Reaper: optical camo (Shroud)", "While V is cloaked: a hooded glyph on the bottom line, left of the time-slow emblem, that empties as the camo runs out, with the seconds left; who still sees through it; kills made unseen. In its last 3 seconds it turns red and tears; afterwards it shows the recharge until READY. Off: optical camo is not shown.",
        cfg.reaperShroud, DEFAULTS.reaperShroud, function(v) cfg.reaperShroud = v; saveConfig(); corpcam.reset() end)
    ns.addSwitch(p, "Make room for System Reaper", "While System Reaper is up, other HUD parts (call window, pop-ups, quest tracker, hotkey hints, some mods' HUD) are moved, scaled or hidden so they don't sit on top of it. They return to their own place when the design or the bodycam is off. Off: nothing is touched. Each part: Advanced - Other HUD parts.",
        cfg.fitOn, DEFAULTS.fitOn, function(v) cfg.fitOn = v; saveConfig(); hudfit.touch() end)
    ns.addSwitch(p, "Show advanced settings", "Shows Advanced (places, sizes, opacities, the factions to track, each other HUD part, the minimap feed's timings, Tools: cancel stuck combat, unblock phone, clear police heat), Debug (status report, sight-shape calibration) and Archived (older options kept as they were) at the bottom of this tab. Off hides them again; the values stay as they are.",
        cfg.showAdvanced == true, DEFAULTS.showAdvanced, H.toggleAdvanced)
end

local function menu_pieces(H, p)
    local ns = H.ns
    ns.addSwitch(p, "Show attention indicator", "Orange arcs around the crosshair point at NPCs who are noticing you. Brighter and wider as their attention grows.",
        cfg.indicator, DEFAULTS.indicator, function(v) cfg.indicator = v; saveConfig() end)
    ns.addSwitch(p, "Also show fully alerted enemies", "Keep red-orange arcs for enemies already at 100% (in combat). Off: arcs disappear once combat starts.",
        cfg.showAlerted, DEFAULTS.showAlerted, function(v) cfg.showAlerted = v; saveConfig() end)
    ns.addSwitch(p, "Show bodycam compass", "Heading tape at the top of the screen in Preem Bodycam's overlay style: bearing, tracked objective / waypoint with distance, and red ticks towards anyone noticing you. Hidden in vehicles, menus and scenes.",
        cfg.compass, DEFAULTS.compass, function(v) cfg.compass = v; saveConfig() end)
    ns.addSwitch(p, "Compass: street & area line", "Street or crossroad and area under the compass (e.g. JIG-JIG ST & CORPORATION ST  ·  KABUKI). Needs Street Location System (Nexus 32912) enabled.",
        cfg.compassStreet, DEFAULTS.compassStreet, function(v) cfg.compassStreet = v; saveConfig() end)
    ns.addSwitch(p, "Compass: objective text", "Short objective text after the distance, e.g. OBJ 240M · MEET JUDY AT LIZZIE'S.",
        cfg.compassObjText, DEFAULTS.compassObjText, function(v) cfg.compassObjText = v; saveConfig() end)
    ns.addSwitch(p, "Compass: vehicle marker", "Your car / bike on the tape with its distance (shown when it's more than 15 m away).",
        cfg.compassVehicle, DEFAULTS.compassVehicle, function(v) cfg.compassVehicle = v; saveConfig() end)
    ns.addSwitch(p, "Compass: attention ticks", "Red ticks on the tape towards NPCs whose attention on you is rising (same scan and range as the attention indicator).",
        cfg.compassThreats, DEFAULTS.compassThreats, function(v) cfg.compassThreats = v; saveConfig() end)
    ns.addSwitch(p, "Bodycam minimap feed", "In a vehicle the minimap is a stable feed. On foot it drops out with link errors while you move and reconnects after you stand still. Off: the minimap always shows. Turn Limited HUD's minimap module off so the two don't fight.",
        cfg.feed, DEFAULTS.feed, function(v) cfg.feed = v; saveConfig() end)
    ns.addSwitch(p, "Show equipment & RAM", "Bodycam-style readout, bottom right: RAM bar, your 3 weapon slots (drawn one highlighted), magazine, grenade and healing charges.",
        cfg.panel, DEFAULTS.panel, function(v) cfg.panel = v; saveConfig() end)
    ns.addSwitch(p, "RAM brain", "A brain stem left of the heart trace that fills with your RAM: the stem first, then the brain. It flashes and tears when RAM is spent, pulses when a unit comes back, and warns in red when little is left. Needs the icon archive (game restart after installing); without it only the bar is shown.",
        cfg.ramBrain, DEFAULTS.ramBrain, function(v) cfg.ramBrain = v; saveConfig(); bodyhud.reset() end)
    ns.addSwitch(p, "Vitals on the whole HUD", "The whole HUD shows how V is doing: when hurt it takes an amber cast and flicks yellow now and then; when health is critical it turns red and keeps glitching out - dropping away and coming back, more often the lower it goes. Off: the HUD stays as it is.",
        cfg.vitals ~= false, DEFAULTS.vitals, function(v) cfg.vitals = v; saveConfig() end)
    require("bossbar").menu(ns, p, cfg, DEFAULTS, saveConfig, corpcam.reset)   -- (its own file: no new names here)
    cones.menuMain(ns, p, cfg, DEFAULTS, saveConfig)
end

local function menu_sandy(H, p)
    require("spmeters").menu(H.ns, p, cfg, DEFAULTS, saveConfig, corpcam.reset)
end

-- one faction switch of System Reaper's tracking (Marks: "anyone hostile"; Advanced: the named factions)
local function factionSwitch(H, p, f)
    local label = (f == "Hostile") and "Anyone hostile to V" or require("reaper").niceName(f)
    H.ns.addSwitch(p, label, "Track and mark " .. label .. " near V in the System Reaper design.",
        cfg.reaperFactions[f] == true, f == "Hostile" or f == "Arasaka", function(v) cfg.reaperFactions[f] = v; saveConfig() end)
end

local function menu_marks(H, p)
    local ns, ksub = H.ns, p
    ns.addSelectorString(ksub, "Mark tracked factions", "Members of the tracked factions near V (Arasaka / Militech in those designs; System Reaper: the factions below and in Advanced - Marks and factions): a pin on the minimap and over them, or a soft outline. Both also put a diamond on the compass (white calm, amber noticing you, red hostile).",
        { "No marks", "Map pin", "Outline" }, (cfg.markMode or 1) + 1, DEFAULTS.markMode + 1, function(i) cfg.markMode = i - 1; saveConfig() end)
    ns.addSelectorString(ksub, "Outline colour", "Colour of the outline (the game's own outline colours).",
        { "White", "Pale gold", "Red", "Aqua", "Violet" }, (cfg.outlineColor or 0) + 1, DEFAULTS.outlineColor + 1, function(i) cfg.outlineColor = i - 1; saveConfig() end)
    ns.addSwitch(ksub, "Marks through walls", "Pins and outlines stay visible behind walls (off: line of sight only; the minimap shows pins either way).",
        cfg.corpThroughWalls, DEFAULTS.corpThroughWalls, function(v) cfg.corpThroughWalls = v; saveConfig() end)
    ns.addRangeInt(ksub, "Tracking range (m)", "How far around V members are tracked.",
        30, 250, 10, cfg.corpRange, DEFAULTS.corpRange, function(v) cfg.corpRange = v; saveConfig() end)
    ns.addSwitch(ksub, "Night Vision on: hide the panel", "While a vision mode is on (NGO - Night Vision, or Preem Night Vision) its readouts take the bottom-right corner: hide our equipment panel meanwhile. (The custom designs always clear its corners.)",
        cfg.nvHidePanel, DEFAULTS.nvHidePanel, function(v) cfg.nvHidePanel = v; saveConfig() end)
    factionSwitch(H, ksub, "Hostile")
end

local function adv_whole(H, p)
    local ns = H.ns
    ns.addRangeInt(p, "Vitals: hurt at or under (% health)", "Amber cast and yellow flicks from here down.", 20, 90, 5, cfg.vitalsWarn or 50, DEFAULTS.vitalsWarn,
        function(v) cfg.vitalsWarn = v; saveConfig() end)
    ns.addRangeInt(p, "Vitals: critical at or under (% health)", "Red, and the HUD drops away and comes back, from here down.", 5, 60, 5, cfg.vitalsCrit or 25, DEFAULTS.vitalsCrit,
        function(v) cfg.vitalsCrit = v; saveConfig() end)
end

local function adv_attention(H, p)
    local ns = H.ns
    ns.addRangeInt(p, "Minimum attention (%)", "How far an NPC's detection must rise before the arc (and the compass's attention tick) appears.",
        1, 90, 1, cfg.minAttention, DEFAULTS.minAttention, function(v) cfg.minAttention = v; saveConfig() end)
    ns.addRangeInt(p, "Attention range (m)", "How far around V to look for NPCs noticing you. The compass's attention ticks use the same scan, so this range too.",
        10, 150, 5, cfg.range, DEFAULTS.range, function(v) cfg.range = v; saveConfig() end)
    ns.addRangeFloat(p, "Ring size", "Distance of the arcs from the crosshair (share of screen height).",
        0.08, 0.40, 0.01, "%.2f", cfg.radius, DEFAULTS.radius, function(v) cfg.radius = v; saveConfig() end)
    ns.addRangeFloat(p, "Attention indicator opacity", "Overall opacity of the arcs.",
        0.2, 1.0, 0.05, "%.2f", cfg.opacity, DEFAULTS.opacity, function(v) cfg.opacity = v; saveConfig() end)
end

local function adv_compass(H, p)
    local ns = H.ns
    ns.addRangeInt(p, "Objective text length", "Longer objectives are cut at a word boundary.",
        12, 60, 1, cfg.compassObjChars, DEFAULTS.compassObjChars, function(v) cfg.compassObjChars = v; saveConfig() end)
    ns.addRangeFloat(p, "Compass opacity", "Overall opacity of the compass.",
        0.2, 1.0, 0.05, "%.2f", cfg.compassOpacity, DEFAULTS.compassOpacity, function(v) cfg.compassOpacity = v; saveConfig(); compass.reset() end)
    ns.addRangeFloat(p, "Compass size", "Width and text size of the compass.",
        0.6, 1.6, 0.05, "%.2f", cfg.compassScale, DEFAULTS.compassScale, function(v) cfg.compassScale = v; saveConfig(); compass.reset() end)
    ns.addRangeInt(p, "Compass distance from top", "Pixels from the top edge (Preem Bodycam's top lines sit at 170). System Reaper's top-centre cards move with it.",
        40, 700, 5, cfg.compassY, DEFAULTS.compassY, function(v) cfg.compassY = v; saveConfig(); compass.reset() end)
end

local function adv_feed(H, p)
    local ns = H.ns
    ns.addRangeFloat(p, "Stand still to reconnect (s)", "How long V must stand still before the on-foot minimap locks on.",
        0.5, 5.0, 0.1, "%.1f", cfg.feedStillTime, DEFAULTS.feedStillTime, function(v) cfg.feedStillTime = v; saveConfig() end)
    ns.addRangeFloat(p, "Link holds after V starts moving (s)", "On foot the map keeps working for this long once V starts to move, breaking up more and more, before it drops out. Standing still again in time keeps the link. 0 = it drops the moment V moves.",
        0, 10.0, 0.5, "%.1f", cfg.feedMoveGrace, DEFAULTS.feedMoveGrace, function(v) cfg.feedMoveGrace = v; saveConfig() end)
    local modes, labels = { "move", "hide", "off" }, { "Move left of the map", "Hide", "Leave as is" }
    local cur, dflt = 1, 1
    for i, m in ipairs(modes) do
        if m == cfg.streamLive then cur = i end
        if m == DEFAULTS.streamLive then dflt = i end
    end
    ns.addSelectorString(p, "STREAM LIVE block", "Preem Bodycam's top-right block (STREAM LIVE / REC, timer, trace) while the minimap corner is in use.",
        labels, cur, dflt, function(i) cfg.streamLive = modes[i]; saveConfig() end)
    ns.addRangeInt(p, "STREAM LIVE move distance", "How far left the block moves to clear the minimap (only for 'Move left of the map').",
        300, 1400, 10, cfg.streamLiveShift, DEFAULTS.streamLiveShift, function(v) cfg.streamLiveShift = v; saveConfig() end)
end

local function adv_panel(H, p)
    local ns = H.ns
    ns.addRangeFloat(p, "Equipment panel opacity", "Overall opacity of the panel.",
        0.2, 1.0, 0.05, "%.2f", cfg.panelOpacity, DEFAULTS.panelOpacity, function(v) cfg.panelOpacity = v; saveConfig(); bodyhud.reset() end)
    ns.addRangeFloat(p, "Equipment panel size", "Text and bar size (System Reaper's emblem and Shroud on the bottom line follow it).",
        0.6, 1.6, 0.05, "%.2f", cfg.panelScale, DEFAULTS.panelScale, function(v) cfg.panelScale = v; saveConfig(); bodyhud.reset() end)
    ns.addRangeInt(p, "Extra gap above the bottom line", "Pixels of extra space above Preem Bodycam's bottom-right text (UPLINK / battery).",
        0, 400, 5, cfg.panelLift, DEFAULTS.panelLift, function(v) cfg.panelLift = v; saveConfig(); bodyhud.reset() end)
end

local function adv_reaper(H, p)
    local ns = H.ns
    ns.addRangeFloat(p, "System Reaper: THE MARK height", "Where the right-hand target panel (THE MARK and the enemy list under it) starts, as a share of the screen height. 0.39 puts it between the quest tracker and the equipment panel; lower numbers move it up towards the minimap.",
        0.15, 0.75, 0.01, "%.2f", cfg.reaperCardY, DEFAULTS.reaperCardY, function(v) cfg.reaperCardY = v; saveConfig(); corpcam.reset(); hudfit.touch() end)
    ns.addSelectorString(p, "System Reaper: emblem place", "Where the emblem sits. Bottom line = small, at the bottom right, left of the REAPER-NET line, as tall as the RAM brain above it; the middle of the screen stays clear. Beside the crosshair and at the bottom centre it is large; in a margin it is narrow (the drawn spine is always in a margin).",
        { "Left of the crosshair", "Right of the crosshair", "Bottom centre", "Left margin", "Right margin", "Bottom line (left of REAPER-NET)" }, cfg.reaperEmblemPlace or DEFAULTS.reaperEmblemPlace, DEFAULTS.reaperEmblemPlace, function(i) cfg.reaperEmblemPlace = i; saveConfig(); corpcam.reset() end)
    ns.addRangeFloat(p, "System Reaper: emblem size", "Size of the emblem. On the bottom line 1.00 is as tall as the RAM brain; in a margin it is fitted to the margin.",
        0.5, 1.6, 0.05, "%.2f", cfg.reaperEmblemSize, DEFAULTS.reaperEmblemSize, function(v) cfg.reaperEmblemSize = v; saveConfig(); corpcam.reset() end)
    ns.addSwitch(p, "System Reaper: emblem stays at rest", "Off: the emblem is only there while time is slowed. On: it stays on screen, dim, while time runs normally.",
        cfg.reaperEmblemIdle, DEFAULTS.reaperEmblemIdle, function(v) cfg.reaperEmblemIdle = v; saveConfig(); corpcam.reset() end)
    ns.addSwitch(p, "System Reaper: minimap time and place", "The time and the district name under the minimap are the game's own, in its glowing HUD blue. On: while System Reaper is up they are re-lettered to match it (bone and ash, same lettering, capitals). Off: left as the game draws them.",
        cfg.reaperMapText, DEFAULTS.reaperMapText, function(v) cfg.reaperMapText = v; saveConfig() end)
    ns.addRangeFloat(p, "System Reaper: Shroud ghosts the HUD", "While V is cloaked the rest of the design fades to a ghost of itself, as if it cloaked with you; the bottom line stays. This is how much of it remains: 0.50 = half, 1.00 = it does not fade.",
        0.2, 1.0, 0.05, "%.2f", cfg.reaperShroudGhost, DEFAULTS.reaperShroudGhost, function(v) cfg.reaperShroudGhost = v; saveConfig(); corpcam.reset() end)
end

local function adv_sandy(H, p)
    require("spmeters").menuAdvanced(H.ns, p, cfg, DEFAULTS, saveConfig, corpcam.reset)
end

local function adv_marks(H, p)
    H.ns.addSwitch(p, "Outline blinks instead of staying on", "On: the outline fades in for a moment every few seconds (staggered per person). Off: it stays on.",
        cfg.outlineGlow, DEFAULTS.outlineGlow, function(v) cfg.outlineGlow = v; saveConfig() end)
    for _, f in ipairs(FACTIONS) do
        if f ~= "Hostile" then factionSwitch(H, p, f) end
    end
end

-- other HUD parts that sit where System Reaper draws (hudfit.lua): the call size, then one selector per part
local function adv_fit(H, p)
    local ns = H.ns
    ns.addRangeFloat(p, "Call window size", "Size of the call window and the incoming-call popup in the comms bay under the status block (1.00 = the game's own size).",
        0.5, 1.2, 0.05, "%.2f", cfg.callScale, DEFAULTS.callScale, function(v) cfg.callScale = v; saveConfig(); hudfit.touch() end)
    local fmodes = { "auto", "off", "hide" }
    local flabels = { "Auto (fit to System Reaper)", "Leave where it is", "Hide while System Reaper is up" }
    for _, part in ipairs(hudfit.parts()) do
        local dflt, cur = 1, nil
        for i, mode in ipairs(fmodes) do
            if mode == (part.default or "auto") then dflt = i end
            if mode == cfg.fit[part.key] then cur = i end
        end
        ns.addSelectorString(p, part.label, part.tip or "", flabels, cur or dflt, dflt,
            function(i) cfg.fit[part.key] = fmodes[i]; saveConfig(); hudfit.touch() end)
    end
end

local function adv_cones(H, p)
    cones.menuAdvanced(H.ns, p, cfg, DEFAULTS, saveConfig)
end

local function adv_tools(H, p)
    local ns = H.ns
    ns.addButton(p, "Cancel stuck combat", "Resets every enemy locked onto you and leaves combat. For bugged fights that never end. Also bindable: CET overlay -> Bindings -> CombatAwareness.",
        "Cancel combat", 45, function()
            local player = Game.GetPlayer()
            if player then trace("cancel combat (menu): " .. tostring(LFCombatAwareness.CancelCombat(player)) .. " enemies reset") end
        end)
    ns.addButton(p, "Unblock phone", "Removes phone / menu locks left behind by an interrupted scripted sequence (PhoneInterrupted, NoPhone, BlockAllMenu). Safe-zone limits are left alone. Does nothing during a scene. Also bindable in CET's Bindings.",
        "Unblock phone", 45, function() unblockPhone("menu") end)
    ns.addButton(p, "Clear police heat (needs NCPD Duty Expansion)", "Needs NCPD Duty Expansion: clears the wanted level, its Sticky Heat for the district you're in (Night City / Dogtown / Badlands), any outstanding fine, and resets combat. Stand in the district that keeps hunting you. Without that mod only combat is reset. Also bindable in CET's Bindings.",
        "Clear heat", 45, function() clearPoliceHeat("menu") end)
end

local function adv_debug(H, p)
    H.ns.addButton(p, "Write status report", "Saves what may block the phone or keep you wanted (combat state, restrictions, police / sticky heat, enemies locked on) to CombatAwareness\\status_report.txt.",
        "Write report", 45, function() statusReport("menu") end)
    cones.menuDebug(H.ns, p, cfg, DEFAULTS, saveConfig)
end

-- options kept as they were but no longer on the main page or in Advanced (2026-12-13: the player asked to remove none)
local function adv_archived(H, p)
    local ns = H.ns
    ns.addSelectorString(p, "System Reaper: generation", "New generation: the same design in a cleaner shape - fewer words, three tiles instead of the ledger, one target hint, thin drawn bars and meters, smooth fades, no scan sweep. Same colours, emblem, shroud, comms bay and HUD fitting. Legacy: the first version.",
        { "Legacy", "New generation" }, cfg.reaperGen or DEFAULTS.reaperGen, DEFAULTS.reaperGen, function(i) cfg.reaperGen = i; saveConfig(); corpcam.reset(); hudfit.touch() end)
    ns.addRangeFloat(p, "System Reaper: backing shade (legacy only)", "A black backing behind System Reaper's text blocks - drawn by the legacy generation only. 0 = none: flat text with a soft shadow, like Preem Bodycam's Netrunner design. Raise it if the text is hard to read on bright scenes.",
        0.0, 0.5, 0.02, "%.2f", cfg.reaperShade, DEFAULTS.reaperShade, function(v) cfg.reaperShade = v; saveConfig(); corpcam.reset() end)
    ns.addSwitch(p, "Equipment panel only while the bodycam is active", "Show the equipment panel only while Preem Bodycam's overlay is up (the compass follows General's \"Only while Preem Bodycam is active\").",
        cfg.panelWithBodycamOnly, DEFAULTS.panelWithBodycamOnly, function(v) cfg.panelWithBodycamOnly = v; saveConfig() end)
end

local MENU_MAIN = {
    { "general", "General", menu_general },
    { "pieces", "Pieces - what is drawn", menu_pieces },
    { "sandy", "Sandevistan meters (with NGO - Sandevistan)", menu_sandy },
    { "marks", "Marks - tracked factions", menu_marks },
}
local MENU_ADVANCED = {
    { "advwhole", "Advanced - Vitals", adv_whole },
    { "advattention", "Advanced - Attention indicator", adv_attention },
    { "advcompass", "Advanced - Bodycam compass", adv_compass },
    { "advfeed", "Advanced - Minimap feed", adv_feed },
    { "advpanel", "Advanced - Equipment & RAM panel", adv_panel },
    { "advreaper", "Advanced - System Reaper", adv_reaper },
    { "advsandy", "Advanced - Sandevistan meters", adv_sandy },
    { "advmarks", "Advanced - Marks and factions to track", adv_marks },
    { "advfit", "Advanced - Other HUD parts (make room for System Reaper)", adv_fit },
    { "advcones", "Advanced - Enemy sight on the minimap", adv_cones },
    { "advtools", "Advanced - Tools", adv_tools },
    { "debug", "Debug", adv_debug },
    { "archived", "Archived", adv_archived },
}

local menuH = nil          -- the helpers, once the menu is built
local advShown = {}        -- Advanced / Debug subcategories on the tab now, in order

-- Advanced and Debug on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole in
-- its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local H = menuH
    if H == nil then return end
    if on then
        if #advShown > 0 then return end
        for _, s in ipairs(MENU_ADVANCED) do
            local p = H.section(s[1], s[2])
            advShown[#advShown + 1] = p
            s[3](H, p)
        end
    else
        for i = #advShown, 1, -1 do
            H.ns.removeSubcategory(advShown[i])
            advShown[i] = nil
        end
    end
end

local function buildMenu()
    local ns = GetMod("nativeSettings")
    if not ns then return end
    local tab = "/combatawareness"
    if not ns.pathExists(tab) then ns.addTab(tab, "NGO - System Reaper HUD") end
    local H = { ns = ns }
    function H.section(key, title)
        local path = tab .. "/" .. key
        if not ns.pathExists(path) then ns.addSubcategory(path, title) end
        return path
    end
    function H.toggleAdvanced(v)
        cfg.showAdvanced = v
        saveConfig()
        showAdvanced(v)
    end
    menuH = H
    for _, s in ipairs(MENU_MAIN) do s[3](H, H.section(s[1], s[2])) end
    if cfg.showAdvanced then showAdvanced(true) end
end

-- ---------------------------------------------------------------- bodycam compass
local objTimer, objective = 0, nil
local locTimer, locText = 1, nil
local vehTimer, vehicle = 1, nil
local objText = nil

-- the tracked objective's text, shortened to one concise line (UTF-8 safe), or nil
local function readObjectiveText()
    if not cfg.compassObjText then return nil end
    local e = Game.GetJournalManager():GetTrackedEntry()
    if not e then return nil end
    local raw = e:GetDescription()
    if not raw or raw == "" then return nil end
    local txt = Game.GetLocalizedText(raw)
    if not txt or txt == "" then txt = raw end
    txt = txt:gsub("<[^>]->", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local max = cfg.compassObjChars or 32
    if #txt > max then
        local cut = max
        while cut > 1 and txt:byte(cut + 1) and txt:byte(cut + 1) >= 0x80 and txt:byte(cut + 1) < 0xC0 do cut = cut - 1 end
        txt = txt:sub(1, cut):gsub("%s+%S*$", "") .. "..."
    end
    return txt
end
local compassErrors = 0

-- Street / area line from Street Location System (Nexus 32912), if it's installed and enabled.
local function readLocation()
    if not cfg.compassStreet then return nil end
    local sys = Game.GetScriptableSystemsContainer():Get("StreetLogger.System.StreetLocationSystem")
    if not sys then return nil end
    local loc = sys:GetCurrentLocationData()
    if not loc then return nil end
    local street = loc.streetNameShort or ""
    local cross = loc.crossroadShort or ""
    local area = (loc.subDistrict and loc.subDistrict ~= "") and loc.subDistrict or (loc.district or "")
    local where
    if cross ~= "" then where = cross
    elseif street ~= "" and not loc.isIndoor then where = street end
    if where and area ~= "" then return where .. "  ·  " .. area end
    return (where or area) ~= "" and (where or area) or nil
end

-- Is Preem Bodycam's overlay up? Our bodycam pieces (the designs, and the compass and the panel when they
-- are set to "only while the bodycam is active") follow it. Preem Bodycam also steps aside while another
-- mod holds the camera (third person): its own text goes then, and ours used to go with it, leaving no
-- HUD at all. With "HUD in third person" on (the default) ours stays up meanwhile.
-- Returns true, or false and why not.
local function bodycamUp()
    local pb = GetMod("PreemBodycam")
    if pb == nil then return false, "Preem Bodycam is not installed" end
    if pb.active == true then return true end
    if pb.thirdPerson == true then
        if cfg.hudInThirdPerson ~= false then return true end
        return false, "third-person view (\"HUD in third person\" is switched off)"
    end
    return false, "Preem Bodycam is not active: switched off, or held by a menu, a scene, photo mode or a braindance"
end

-- which of GameUI's states keep our pieces hidden right now (for the log)
local function hiddenWhy()
    local t = {}
    for _, f in ipairs({ { GameUI.IsDetached, "no save loaded" }, { GameUI.IsLoading, "loading" }, { GameUI.IsMenu, "menu" },
                         { GameUI.IsScene, "scene" }, { GameUI.IsPhoto, "photo mode" }, { GameUI.IsBraindance, "braindance" } }) do
        local ok, on = pcall(f[1])
        if ok and on then t[#t + 1] = f[2] end
    end
    return #t > 0 and table.concat(t, ", ") or "nothing GameUI admits to"
end

local function compassVisible(player)
    if not cfg.compass or hidden or not player then return false end
    if GameUI.IsScanner() then return false end
    if cfg.compassWithBodycamOnly and not bodycamUp() then return false end
    return true
end

local function updateCompass(dt)
    local player = Game.GetPlayer()
    if not compassVisible(player) then compass.hide(); return end
    objTimer = objTimer + (dt or 0)
    if objTimer >= 0.5 or objective == false then
        objTimer = 0
        local d = LFCombatAwareness.Objective(player)
        objective = (d and #d >= 4) and { d[1], d[2], d[3], d[4] } or nil
        local ok, t = pcall(readObjectiveText)   -- read-only; nil if the journal call isn't available
        objText = ok and t or nil
    end
    locTimer = locTimer + (dt or 0)
    if locTimer >= 1.0 then
        locTimer = 0
        local ok, txt = pcall(readLocation)   -- read-only; missing mod -> nil
        locText = ok and txt or nil
    end
    vehTimer = vehTimer + (dt or 0)
    if vehTimer >= 1.0 then
        vehTimer = 0
        local v = cfg.compassVehicle and LFCombatAwareness.PlayerVehicle(player) or nil
        vehicle = (v and #v >= 3) and { v[1], v[2], v[3] } or nil
    end
    local fwd = Game.GetCameraSystem():GetActiveCameraForward()
    local heading = math.deg(math.atan2(fwd.x, fwd.y)) % 360
    compass.update(cfg, heading, player:GetWorldPosition(), objective, blips, locText, vehicle, objText)
end

-- ---------------------------------------------------------------- minimap feed, STREAM LIVE mover, panel
local hudErrors = 0
local corpList, corpT, corpMarked, corpNames = {}, 1, false, {}
local situ, situT, lastMark, harvest = {}, 1, nil, 0

local function trackedFactions(skin)
    if skin == "arasaka" then return { "Arasaka" } end
    if skin == "militech" then return { "Militech" } end
    local out = {}
    for _, f in ipairs(FACTIONS) do if cfg.reaperFactions[f] then out[#out + 1] = f end end
    return out
end

-- members near V (redscript LFCorpIntel.Track), once a second; keeps their marks in sync.
-- The faction list sent is the tracked ones, then "~" and every other name for display only.
local function scanCorp(dt, player, skin)
    corpT = corpT + dt
    if corpT < 1.0 then return end
    corpT = 0
    local sys = Game.GetScriptableSystemsContainer():Get("LFCorpIntel")
    if not sys then return end
    if skin == nil then
        if corpMarked then sys:Track(player, cfg.corpRange, "", 0, false, 0, false); corpMarked = false end
        corpList = {}
        return
    end
    local names = trackedFactions(skin)
    local all = {}
    for _, f in ipairs(names) do all[#all + 1] = f end
    all[#all + 1] = "~"
    for _, f in ipairs(FACTIONS) do if f ~= "Hostile" then all[#all + 1] = f end end
    corpNames = all
    local mark = cfg.markMode or 1
    local data = sys:Track(player, cfg.corpRange, table.concat(all, ","), mark, cfg.corpThroughWalls == true,
        cfg.outlineColor or 0, cfg.outlineGlow ~= false) or {}
    corpMarked = mark > 0
    corpList = {}
    for i = 1, #data - 10, 11 do
        local flags = math.floor(data[i + 9] + 0.5)
        table.insert(corpList, {
            x = data[i], y = data[i + 1], z = data[i + 2], state = math.floor(data[i + 3] + 0.5),
            fi = math.floor(data[i + 4] + 0.5), hp = data[i + 5], armor = data[i + 6], rank = math.floor(data[i + 7] + 0.5),
            -- flags: 1 netrunner, 2 boss, 4 sees through optical camo
            weapon = math.floor(data[i + 8] + 0.5), netrunner = flags % 2 == 1, boss = flags % 4 >= 2, seesCamo = flags >= 4,
            level = data[i + 10],
        })
    end
    pcall(function() harvest = sys:Harvest() end)
end

-- what is going on around V (every 2 s) and the last NPC V aimed at (4x a second), for the custom designs
local function readSituation(dt, player, skin)
    situT = situT + dt
    local sys = Game.GetScriptableSystemsContainer():Get("LFCorpIntel")
    if not sys then return end
    if skin == "reaper" then
        local ok, l = pcall(function() return sys:LastTarget(player) end)
        lastMark = ok and l or nil
    end
    if situT < 2.0 then return end
    situT = 0
    local ok, recs = pcall(function() return sys:Situation(player, math.max(60, cfg.corpRange or 120)) end)
    situ = ok and recs or {}
end

-- (2026-12-13) NGO - Night Vision first (any mode but Normal, not off / paused); Preem Night Vision as the fallback
local function ngoVisionOn()
    local ok, on = pcall(function()
        local sys = Game.GetScriptableSystemsContainer():Get("NGONightVision.NGONVSystem")
        if not sys then return false end
        local st = sys:State()
        if type(st) ~= "string" then return false end
        local mode, phase = st:match("^(%-?%d+)|(%-?%d+)")
        return (tonumber(mode) or 0) > 0 and (tonumber(phase) or 0) ~= 0
    end)
    return ok and on == true
end

local function nightVisionOn()
    if ngoVisionOn() then return true end
    local ok, m = pcall(GetMod, "preemNightVision")
    return ok and type(m) == "table" and m.active == true
end

-- System Reaper's LEDGER: V's kills from the save (tally.lua), and the count for the one faction being
-- hunted when exactly one is switched on ("anyone hostile" does not count as one). Read twice a second.
local ledger, ledgerT = { total = nil, faction = nil, count = nil }, 1
local intakeLines, intakeT = nil, 1
local wireCard, wireT = nil, 1
local function readLedger(dt)
    ledgerT = ledgerT + dt
    if ledgerT < 0.5 then return ledger end
    ledgerT = 0
    local one, n = nil, 0
    for _, f in ipairs(FACTIONS) do
        if f ~= "Hostile" and cfg.reaperFactions[f] then n = n + 1; one = f end
    end
    ledger.total = tally.total()
    ledger.unseen = tally.unseen()
    ledger.faction = (n == 1) and one or nil
    ledger.count = (n == 1) and tally.faction(one) or nil
    return ledger
end

local downT, downSaid = 0, nil   -- how long the design has been off the screen, and the reason last logged

local function inCombatNow(player)
    local ok, r = pcall(function()
        local defs = Game.GetAllBlackboardDefs().PlayerStateMachine
        local bb = Game.GetBlackboardSystem():GetLocalInstanced(player:GetEntityID(), defs)
        return bb:GetInt(defs.Combat) == EnumInt(gamePSMCombat.InCombat)
    end)
    return ok and r == true
end

local function updateHudPieces(dt)
    local player = Game.GetPlayer()
    local inVehicle = player ~= nil and Game.GetMountedVehicle(player) ~= nil
    local cornerBusy = feed.update(cfg, dt or 0, player, inVehicle, hidden)
    feed.updateMover(cfg, dt or 0, cornerBusy and not hidden)
    -- corporate design: ours instead of Preem Bodycam's text while the bodycam is active
    local skin = (cfg.corpSkin == 1 and "arasaka") or (cfg.corpSkin == 2 and "militech") or (cfg.corpSkin == 3 and "reaper") or nil
    if U.skin ~= skin then U.skin = skin; feed.layoutChanged = true end
    local pbActive, pbWhy = bodycamUp()
    -- A design that stays off the screen for 5 seconds while a save is loaded says why in the log, once,
    -- and says when it is back: "there was no HUD" can then be read from the log instead of guessed.
    if skin and player then
        local why = ((cfg.hudMode or 1) ~= 1 and "the HUD is switched off (Settings -> Mods -> NGO - System Reaper HUD -> General)")
            or (hidden and ("the game is in a state our pieces hide in: " .. hiddenWhy())) or (not pbActive and pbWhy) or nil
        if why then
            downT = downT + (dt or 0)
            if downT >= 5 and downSaid ~= why then
                downSaid = why
                trace("design: not drawn for 5 s - " .. why)
            end
        else
            if downSaid then trace(string.format("design: drawn again (it was off for %.0f s)", downT)) end
            downT, downSaid = 0, nil
        end
    end
    if player and not hidden then
        pcall(scanCorp, dt or 0, player, skin)
        if skin then pcall(readSituation, dt or 0, player, skin) end
    end
    local nv = nightVisionOn()
    local combat = player ~= nil and inCombatNow(player)
    if skin and corpList[1] and player then
        local fwd = Game.GetCameraSystem():GetActiveCameraForward()
        local pos = player:GetWorldPosition()
        local flen = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
        local list = {}
        if flen > 0.001 then
            local fx, fy = fwd.x / flen, fwd.y / flen
            for _, c in ipairs(corpList) do
                local dx, dy = c.x - pos.x, c.y - pos.y
                table.insert(list, { angle = math.atan2(dx * fy - dy * fx, dx * fx + dy * fy), state = c.state })
            end
        end
        compass.corp = list
    else
        compass.corp = nil
    end
    -- V's kill tally lives in the save: read it (and seed it once) only while a save is actually playing
    local playing = player ~= nil and not hidden
    if playing then pcall(tally.tick, dt or 0) end
    -- same HUD in vehicles as on foot (only the minimap differs)
    local reaperUp, wireOn = false, false
    if skin and pbActive and not hidden then
        feed.setPreemText(false)
        local fwd = Game.GetCameraSystem():GetActiveCameraForward()
        local trDx, trHidden = feed.topRight()
        local led, gained, cloak
        if skin == "reaper" and player then
            -- optical camo: nothing is read unless V is cloaked or the camo is recharging (shroud.lua)
            if cfg.reaperShroud ~= false then
                local okS, v = pcall(shroud.tick, player)
                cloak = okS and v or nil
            end
            -- WIRE lines replace Stay Dead's big cards unless that part is set to "Leave" (wire.lua)
            wireOn = cfg.fitOn ~= false and hudfit.mode(cfg, "ncncards") ~= "off"
            if wireOn then
                wireT = wireT + (dt or 0)
                if wireT >= 0.2 then
                    wireT = 0
                    local okW, v = pcall(wire.view)
                    wireCard = okW and v or nil
                end
            end
            local okL, l = pcall(readLedger, dt or 0)
            led = okL and l or nil
            reaperUp = true
            -- INTAKE lines replace the game's loot / money / XP cards unless that part is set to "Leave"
            if cfg.fitOn ~= false and hudfit.mode(cfg, "loot") ~= "off" then
                intakeT = intakeT + (dt or 0)
                if intakeT >= 0.2 then
                    intakeT = 0
                    local okI, v = pcall(intake.view, combat)
                    intakeLines = okI and v or nil
                end
                gained = intakeLines
            end
        end
        corpcam.update(cfg, dt or 0, skin, {
            player = player, blips = blips, corp = corpList, locText = locText, situ = situ, last = lastMark,
            factions = corpNames, harvest = harvest, combat = combat, nv = nv, log = trace,
            heading = math.deg(math.atan2(fwd.x, fwd.y)) % 360, trDx = trDx, trHidden = trHidden,
            comms = hudfit.comms, tally = led, intake = gained, wire = wireOn and wireCard or nil, shroud = cloak,
        })
    else
        corpcam.hide()
        feed.setPreemText(true)
    end
    -- cards are only taken over while they are being replaced; anything waiting is dropped otherwise
    if wire.accept and not wireOn then wire.clear(); wireCard = nil end
    wire.accept = wireOn
    -- other HUD parts make room for System Reaper (and go back when it is not up); 4 checks a second
    hudfit.update(cfg, dt or 0, reaperUp)
    -- the minimap's own time and place, re-lettered to match while the design is up (feed.lua)
    feed.dress(reaperUp and cfg.reaperMapText ~= false, dt or 0)

    if feed.layoutChanged then
        -- the bodycam design or its insets changed: rebuild our pieces to match
        feed.layoutChanged = false
        compass.reset(); feed.reset(); bodyhud.reset(); corpcam.reset()
    end

    local panelOn = cfg.panel and player ~= nil and not hidden and not GameUI.IsScanner()
        and not (nv and cfg.nvHidePanel ~= false)
    if panelOn and cfg.panelWithBodycamOnly then panelOn = pbActive end
    if panelOn then bodyhud.update(cfg, dt or 0, player) else bodyhud.hide() end

end

-- one key for a clean screen: everything hidden <-> shown (the menu's "Hide Combat Awareness" is left to the menu)
registerHotkey("lf_toggle_hud", "Hide / show the whole HUD", function()
    setHudMode(((cfg.hudMode or 1) == 3) and 1 or 3, "hotkey")
end)

-- ---------------------------------------------------------------- events
registerForEvent("onInit", function()
    loadConfig()
    GameUI.Listen(function() updateHidden() end)
    pcall(function() GameUI.OnSessionEnd(function() compass.reset(); feed.reset(); bodyhud.reset(); corpcam.reset(); objective = nil; vehicle = nil; corpList = {}; corpMarked = false; lastMark = nil; situ = {}; hudfit.reset(); tally.reset(); ledger.total = nil; ledgerT = 1; intake.reset(); intakeLines = nil; wire.reset(); wireCard = nil; shroud.reset(); pcall(sweepLua, "the session ends") end) end)
    feed.install()
    feed.setLogger(trace)
    hudfit.install(trace)
    tally.install(trace)
    shroud.install(trace)
    tally.cloaked = shroud.kill     -- a kill counted while V is cloaked is an unseen one
    U.reaperTheme(cfg)              -- System Reaper's colours, before any of its pieces is built
    intake.install(trace)
    wire.onCard = function() hudfit.touch(true) end   -- a card was just built: hide it before it fades in
    wire.install(trace)
    cones.install(trace)
    updateHidden()
    buildMenu()
    print(T .. "ready (indicator " .. (cfg.indicator and "on" or "off") .. ", min " .. cfg.minAttention .. "%, range " .. cfg.range .. " m)")
    trace("ready")
end)

registerForEvent("onUpdate", function(dt)
    applyHudLayer(dt)
    updateVitals(dt)
    -- V's kills are counted whether or not the HUD is shown (updateHudPieces only counts while it is)
    if hidden and not gameHidden and Game.GetPlayer() ~= nil then pcall(tally.tick, dt or 0) end
    -- compass every frame (only moves widgets); its objective lookup runs twice a second
    local cok, cerr = pcall(updateCompass, dt)   -- no TweakDB writes in here, so pcall is safe
    if not cok then
        pcall(compass.hide)
        compassErrors = compassErrors + 1
        if compassErrors <= 3 then trace("compass error: " .. tostring(cerr)) end
    end
    local hok, herr = pcall(updateHudPieces, dt)   -- ink + reads only, pcall is safe
    if not hok then
        hudErrors = hudErrors + 1
        if hudErrors <= 3 then trace("hud error: " .. tostring(herr)) end
    end

    pcall(cones.update, cfg, dt)   -- settings for the minimap's sight shapes (every 2 s; reads and one script call)

    scanTimer = scanTimer + (dt or 0)
    if scanTimer < SCAN_EVERY then return end
    scanTimer = 0
    local ok, err = pcall(scan)   -- reads only, no TweakDB writes, so pcall is safe here
    if not ok then
        blips = {}
        scanErrors = scanErrors + 1
        if scanErrors <= 3 then trace("scan error: " .. tostring(err)) end
    end
end)

-- CET shutdown or "Reload all mods": remove everything we drew so a reload can't double it
registerForEvent("onShutdown", function()
    pcall(compass.reset)
    pcall(bodyhud.reset)
    pcall(corpcam.reset)
    pcall(feed.shutdown)
    pcall(hudfit.shutdown)
    pcall(vitals.restore, hudLayer(), false)
    restoreHudLayer()   -- never leave the screen empty behind a reload
end)

registerForEvent("onDraw", function()
    local ok, err = pcall(drawIndicator)
    if not ok then
        scanErrors = scanErrors + 1
        if scanErrors <= 3 then trace("draw error: " .. tostring(err)) end
    end
end)
