-- Weapon Balance (2026-12-04). Part of "Local Fixes - Game 2.5 compatibility".
--
-- The guns the weapon mods add, brought in line with the vanilla gun each is built on - as that gun stands in this
-- install (HARDCORE22 included), not as the mod's author saw it in vanilla.
--
-- Why: the game makes a bullet's damage from the gun's DPS and its rhythm,
--     damage per bullet = DPS x (magazine x time between shots + reload) / (magazine x pellets)
-- (base_weapon.tweak). Most pistol mods make their gun faster by taking ~0.1-0.3 s off the vanilla time between
-- shots; HARDCORE22 had already cut that same shared value (Unity 0.3 -> 0.1 s), so the two land at zero or below and
-- the game's floor (0.01 s) takes over - and the bullet's damage drops with it, to about half of the HARDCORE22 pistol
-- the gun is built on (MR6, FiveSeven, Glock, Walther, Staccato ...).
--
-- What it does, once per game session (and again whenever a setting changes):
--   1. reads balance.json (dev_tools\make_weapon_balance.py): per modded gun its vanilla base gun, its class, the
--      author's own time between shots and the author's "character" (how much harder or softer per bullet the author
--      made it than its vanilla base - both measured without HARDCORE22);
--   2. measures the gun and its base gun live, from their stat modifiers as every mod left them;
--   3. fire rate: when the gun now fires faster than both its author and its base gun meant, its time between shots is
--      set back to the faster of the two (never below the menu's floor);
--   4. damage: per bullet, at least the base gun's x the author's character (held to the menu's band) x the class
--      slider. Raise only unless "trim" is on. Marksman, precision and sniper rifles keep their own damage (only
--      their class slider applies).
-- It adds two stat modifiers of its own to each modded gun (LFBalance.D_* on DPS, LFBalance.C_* on the time between
-- shots) and only ever changes their values: off = x1.0 and +0.0. Enemy Arsenal's copies (LFArsenal.W_*) get them
-- too, so a gun V picks up from an enemy is balanced the same. What an enemy deals with a gun is the gun's separate
-- enemy data and is not touched.
--
-- HARDCORE22 fixes (one switch, and one each under Advanced): three of its writes hit the wrong thing on game 2.5. Androids lose their dash flag
-- (its +450 health overwrote it), the EMP grenade deals physical damage instead of electric, and SMG gore is spelled
-- "Muliplier" so the game ignores it. Each fix swaps a record of ours (weapon_balance.yaml) in for HARDCORE22's in the
-- owner's list, only when HARDCORE22's write is there; off puts HARDCORE22's back.
--
-- Settings -> Mods -> NGO - Weapon Balance. A gun takes new numbers when it is made: load a save after a change.
-- (2026-12-13, settings declutter) A short main page; "Show advanced settings" adds Advanced, Debug and Archived. The
-- machine-gun and "anything else" class sliders are archived (still settings, still applied): balance.json lists no gun
-- of either class.
-- balance_log.txt here says what was measured and set. No TweakDB write is made inside pcall (CET 1.38.1 drops them).

local T = "[WeaponBalance] "
local CLASSES = { "pistol", "revolver", "smg", "rifle", "shotgun", "lmg", "marksman", "precision", "sniper", "other" }
-- the class sliders under Advanced; lmg and other sit under Archived (2026-12-13: balance.json has no gun of either)
local SLIDER_CLASSES = { "pistol", "revolver", "smg", "rifle", "shotgun", "marksman", "precision", "sniper" }
local ARCHIVED_CLASSES = { "lmg", "other" }
local SHAPED = { pistol = true, revolver = true, smg = true, rifle = true, shotgun = true, lmg = true }
local DEFAULTS = {
    on = true,
    fireRate = true,      -- put back the time between shots when the mod and HARDCORE22 stacked
    minCycle = 0.05,      -- never faster than this (s)
    low = 0.90,           -- the author's character is held to this band ...
    high = 1.35,          -- ... of the base gun's damage per bullet
    trim = false,         -- also bring guns above the band down to it
    hc22 = true,          -- (2026-12-13) the three HARDCORE22 fixes; each also has its own switch (Advanced)
    androidDash = true, empElectric = true, smgGore = true,
    log = true,
    showAdvanced = false, -- the menu only: Advanced and Debug shown on the tab
}
for _, c in ipairs(CLASSES) do DEFAULTS["k_" .. c] = 1.0 end
local CONFIG, LOG, LIST = "config.json", "balance_log.txt", "balance.json"
local START_AFTER = 1.0   -- before Enemy Arsenal copies the guns (3 s), so its copies carry our modifiers
local P = "LFBalance."
local ARSENAL = "LFArsenal.W_"
local WANT = { DPS = true, CycleTimeBase = true, MagazineCapacityBase = true, ReloadTimeBase = true,
               ReloadEndTimeBase = true, ProjectilesPerShotBase = true }

local cfg, state = {}, { attached = false }

-- ---------------------------------------------------------------- small helpers
local function log(line)
    print(T .. line)
    if cfg.log then
        local f = io.open(LOG, "a")
        if f then f:write(os.date("%Y-%m-%d %H:%M:%S"), "  ", line, "\n"); f:close() end
    end
end

-- a flat can come back as a plain value or as an object with .value (TweakDBID, CName, enum)
local function text(v)
    if v == nil then return nil end
    if type(v) == "string" then return v end
    if type(v) == "table" or type(v) == "userdata" then
        local ok, inner = pcall(function() return v.value end)
        if ok and inner ~= nil then return tostring(inner) end
    end
    return tostring(v)
end

local function flat(name) return TweakDB:GetFlat(name) end
local function flatText(name) return text(flat(name)) end

local function exists(name)
    local ok, rec = pcall(function() return TweakDB:GetRecord(name) end)
    return ok and rec ~= nil
end

local function safeName(record) return (record:gsub("[^A-Za-z0-9_]", "_")) end

local function id(name) return TweakDBID.new(name) end

-- ---------------------------------------------------------------- settings
local function loadConfig()
    for k, v in pairs(DEFAULTS) do cfg[k] = v end
    local f = io.open(CONFIG, "r")
    if not f then return end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then cfg[k] = v end
        end
    end
end

local function saveConfig()
    local f = io.open(CONFIG, "w")
    if f then f:write(json.encode(cfg)); f:close() end
end

local function settingsKey()
    local parts = {}
    for _, k in ipairs({ "on", "fireRate", "minCycle", "low", "high", "trim", "hc22", "androidDash", "empElectric", "smgGore" }) do
        parts[#parts + 1] = tostring(cfg[k])
    end
    for _, c in ipairs(CLASSES) do parts[#parts + 1] = tostring(cfg["k_" .. c]) end
    return table.concat(parts, "|")
end

local function readList()
    local f = io.open(LIST, "r")
    if not f then return nil, "balance.json not found - run dev_tools\\make_weapon_balance.py and deploy" end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if not ok or type(data) ~= "table" or type(data.weapons) ~= "table" then return nil, "balance.json is not readable" end
    return data.weapons
end

-- ---------------------------------------------------------------- measuring a gun as it stands
-- a stat modifier -> { stat, "add" | "mul", value } when it is a constant on a stat we need, else false.
-- Combined and curve modifiers (refStat / column) are the game's own formulas and the tier: the same for a gun and
-- its base gun, so they are left out of both. Our own modifiers are left out so a second measure sees the same gun.
local function modOf(cache, name)
    local c = cache[name]
    if c ~= nil then return c end
    c = false
    if name and name:sub(1, #P) ~= P then
        local st, v = flatText(name .. ".statType"), flat(name .. ".value")
        if st and type(v) == "number" and flat(name .. ".refStat") == nil and flat(name .. ".column") == nil then
            local stat = st:gsub("^BaseStats%.", "")
            if WANT[stat] then
                local mt = flatText(name .. ".modifierType")
                if mt == "Additive" then c = { stat, "add", v } elseif mt == "Multiplier" then c = { stat, "mul", v } end
            end
        end
    end
    cache[name] = c
    return c
end

local function measure(cache, record)
    local add, mul = {}, {}
    for k in pairs(WANT) do add[k], mul[k] = 0.0, 1.0 end
    local function take(list)
        for _, v in ipairs(list or {}) do
            local m = modOf(cache, text(v))
            if m then
                if m[2] == "add" then add[m[1]] = add[m[1]] + m[3] else mul[m[1]] = mul[m[1]] * m[3] end
            end
        end
    end
    for _, g in ipairs(flat(record .. ".statModifierGroups") or {}) do take(flat((text(g) or "") .. ".statModifiers")) end
    take(flat(record .. ".statModifiers"))
    local s = {}
    for k in pairs(WANT) do s[k] = add[k] * mul[k] end
    return s
end

local function perBullet(s, cycle)
    local mag, pellets = math.max(s.MagazineCapacityBase, 1), math.max(s.ProjectilesPerShotBase, 1)
    local c = math.max(cycle or s.CycleTimeBase, 0.01)   -- the game's floor for the time between shots
    return s.DPS * (mag * c + s.ReloadTimeBase + s.ReloadEndTimeBase) / (mag * pellets)
end

local function num(v, fallback) return tonumber(v) or fallback end

-- what one gun gets: { cycleAdd, dpsMul, before, after, base, note }
local function plan(cache, w)
    if not exists(w.record) then return nil, "not in the game" end
    if not exists(w.ref or "") then return nil, "its base gun " .. tostring(w.ref) .. " is not in the game" end
    local cur, base = measure(cache, w.record), measure(cache, w.ref)
    if cur.DPS <= 0 or base.DPS <= 0 then return nil, "no damage numbers" end
    local cycleAdd = 0.0
    if cfg.fireRate then
        local want = math.max(math.min(num(w.cycle, cur.CycleTimeBase), base.CycleTimeBase), num(cfg.minCycle, 0.05))
        if cur.CycleTimeBase < want - 0.0005 then cycleAdd = want - cur.CycleTimeBase end
    end
    local before = perBullet(cur)
    local rhythm = perBullet(cur, cur.CycleTimeBase + cycleAdd)   -- the new rhythm at today's DPS
    local target = before
    if SHAPED[w.class] then
        local low, high = num(cfg.low, 0.9), num(cfg.high, 1.35)
        local character = math.max(low, math.min(high, num(w.character, 1.0)))
        target = perBullet(base) * character
        if not cfg.trim then target = math.max(target, before) end
    end
    target = target * num(cfg["k_" .. (w.class or "other")], 1.0)
    local dpsMul = math.max(0.2, math.min(5.0, target / rhythm))
    return { cycleAdd = cycleAdd, dpsMul = dpsMul, before = before, after = rhythm * dpsMul, base = perBullet(base),
             cycleNow = cur.CycleTimeBase }
end

-- ---------------------------------------------------------------- our two modifiers on a gun
local function hasEntry(list, name)
    for _, v in ipairs(list or {}) do
        if text(v) == name then return true end
    end
    return false
end

-- makes LFBalance.D_<gun> / C_<gun> once and puts them in the gun's list (and in Enemy Arsenal's copy, if made)
local function attach(record)
    local key = safeName(record)
    local d, c = P .. "D_" .. key, P .. "C_" .. key
    if not exists(d) and not TweakDB:CloneRecord(d, P .. "DPSBase") then return nil end
    if not exists(c) and not TweakDB:CloneRecord(c, P .. "CycleBase") then return nil end
    for _, holder in ipairs({ record, ARSENAL .. key }) do
        if exists(holder) then
            local list = flat(holder .. ".statModifiers") or {}
            local changed = false
            for _, n in ipairs({ d, c }) do
                if not hasEntry(list, n) then list[#list + 1] = id(n); changed = true end
            end
            if changed then TweakDB:SetFlat(holder .. ".statModifiers", list) end
        end
    end
    return d, c
end

local function setValue(name, v)
    if tonumber(flat(name .. ".value")) ~= v then TweakDB:SetFlat(name .. ".value", v) end
end

local function balanceGuns(list)
    local cache, tally, lines = {}, { set = 0, raised = 0, lowered = 0, rate = 0, missing = 0 }, {}
    for _, w in ipairs(list) do
        local p, why = plan(cache, w)
        if p == nil then
            tally.missing = tally.missing + 1
            lines[#lines + 1] = string.format("  %s: left alone (%s)", tostring(w.record), why)
        else
            local d, c = attach(w.record)
            if d == nil then
                tally.missing = tally.missing + 1
                lines[#lines + 1] = string.format("  %s: left alone (our modifiers could not be made)", w.record)
            else
                local mul, add = p.dpsMul, p.cycleAdd
                if not cfg.on then mul, add = 1.0, 0.0 end
                setValue(d, mul)
                setValue(c, add)
                tally.set = tally.set + 1
                if cfg.on and add > 0 then tally.rate = tally.rate + 1 end
                local after = cfg.on and p.after or p.before
                if after > p.before * 1.005 then tally.raised = tally.raised + 1
                elseif after < p.before * 0.995 then tally.lowered = tally.lowered + 1 end
                lines[#lines + 1] = string.format("  %-9s %-32s per bullet %6.1f -> %6.1f (base gun %6.1f, %.2fx)  between shots %.3f%s  DPS x%.2f",
                    w.class or "?", (w.record:gsub("^Items%.", "")), p.before, after, p.base, after / p.base,
                    math.max(p.cycleNow, 0.01), add > 0 and string.format(" -> %.3f", p.cycleNow + add) or "", mul)
            end
        end
    end
    return tally, lines
end

-- ---------------------------------------------------------------- HARDCORE22 fixes
-- each: the owner's list, HARDCORE22's record in it, how to tell HARDCORE22 wrote it, and ours to put in its place
local FIXES = {
    { key = "androidDash", what = "androids keep their dash",
      owner = "Character.Android_Primary_Stat_ModGroup", theirs = "Character.Android_Primary_Stat_ModGroup_inline30",
      sign = function(r) return flatText(r .. ".statType") == "BaseStats.Health" end,
      ours = { P .. "HC22.AndroidDash", P .. "HC22.AndroidHealth" } },
    { key = "empElectric", what = "EMP grenade deals electric damage",
      owner = "Items.Preset_Grenade_EMP_Default", theirs = "Items.Preset_Grenade_EMP_Default_inline8",
      sign = function(r) return flatText(r .. ".statType") == "BaseStats.PhysicalDamage" end,
      ours = { P .. "HC22.EMPElectric" } },
    { key = "smgGore", what = "SMG gore as HARDCORE22 meant it (x0.05)",
      owner = "Items.Base_Submachinegun_Misc_Stats", theirs = "Items.Base_Submachinegun_Misc_Stats_inline14",
      sign = function(r) return flatText(r .. ".modifierType") == "Muliplier" end,
      ours = { P .. "HC22.SMGGore" } },
}

local function fixOne(fx)
    local list = flat(fx.owner .. ".statModifiers")
    if type(list) ~= "table" then return "its owner is not in the game" end
    local hasTheirs, hasOurs = hasEntry(list, fx.theirs), hasEntry(list, fx.ours[1])
    if not hasTheirs and not hasOurs then return "not found - nothing to do" end
    if not exists(fx.theirs) or not fx.sign(fx.theirs) then
        return "HARDCORE22's write is not there - nothing to do"
    end
    local want = cfg.hc22 == true and cfg[fx.key] == true
    if want == hasOurs and (want ~= hasTheirs) then return want and "on" or "off (HARDCORE22's as it is)" end
    local out, drop = {}, {}
    for _, n in ipairs(fx.ours) do drop[n] = true end
    drop[fx.theirs] = true
    for _, v in ipairs(list) do
        local n = text(v)
        if not drop[n] then
            out[#out + 1] = v
        elseif n == fx.theirs or n == fx.ours[1] then   -- keep the position: the swap goes where it was
            if want then
                for _, o in ipairs(fx.ours) do out[#out + 1] = id(o) end
            else
                out[#out + 1] = id(fx.theirs)
            end
        end
    end
    TweakDB:SetFlat(fx.owner .. ".statModifiers", out)
    return want and "on" or "off (HARDCORE22's as it is)"
end

-- ---------------------------------------------------------------- applying
local applied = nil

local function apply()
    local key = settingsKey()
    if key == applied then return end
    applied = key
    local started = os.clock()
    local list, why = readList()
    if list == nil then
        log("modded guns: not applied - " .. why)
    else
        local tally, lines = balanceGuns(list)
        log(string.format("modded guns: %s - %d set (%d hit harder per bullet, %d softer, %d fire rate put back), %d left alone; band %.2f-%.2f, trim %s, floor %.3f s",
            cfg.on and "on" or "off (x1.0)", tally.set, tally.raised, tally.lowered, tally.rate, tally.missing,
            num(cfg.low, 0.9), num(cfg.high, 1.35), cfg.trim and "on" or "off", num(cfg.minCycle, 0.05)))
        for _, l in ipairs(lines) do log(l) end
    end
    for _, fx in ipairs(FIXES) do
        log(string.format("HARDCORE22 fix, %s: %s", fx.what, fixOne(fx)))
    end
    log(string.format("done in %.2f s - guns take new numbers when they are made: load a save", os.clock() - started))
end

-- ---------------------------------------------------------------- the menu
-- (2026-12-13, settings declutter) A short main page; "Show advanced settings" adds the Advanced subcategories and Debug at
-- the bottom of the tab (Native Settings' addSubcategory / removeSubcategory work while the tab is open).
local TAB = "/weaponbalance"
local function set(k) return function(v) cfg[k] = v; saveConfig() end end

local function gunsMenu(ns, path)
    ns.addSwitch(path, "Balance the modded guns", "Brings the guns the weapon mods add in line with the vanilla gun each is built on, as it stands in this install (with every other mod's changes). Off: every modded gun as its mod made it. Load a save after a change.", cfg.on, DEFAULTS.on, set("on"))
    ns.addSwitch(path, "Put the fire rate back", "Many gun mods take time off the vanilla gun's time between shots. When another mod (HARDCORE22, for one) has already cut that time, the two stack down to the game's floor - and since the game derives each bullet's damage from the fire rate, each bullet then hits for far less. On: the time between shots is set back to the faster of what the mod's author and the base gun meant.", cfg.fireRate, DEFAULTS.fireRate, set("fireRate"))
    ns.addSwitch(path, "HARDCORE22 fixes", "Three of HARDCORE22's changes misfire on game 2.5: androids lose their dash, the EMP grenade deals physical damage, SMG gore is ignored. On: each is fixed (one by one under Advanced). Each fix acts only where HARDCORE22's change is there - without HARDCORE22 this does nothing. Off: HARDCORE22's as it is.", cfg.hc22, DEFAULTS.hc22, set("hc22"))
end

local function bandMenu(ns, path)
    ns.addRangeFloat(path, "Fastest time between shots (s)", "The floor for \"Put the fire rate back\": a modded gun's time between shots is never set below this.", 0.03, 0.15, 0.01, "%.2f", cfg.minCycle, DEFAULTS.minCycle, set("minCycle"))
    ns.addRangeFloat(path, "Band: weakest vs its base gun", "Damage per bullet, as a share of the vanilla gun it is built on. Where the mod's author made a gun softer than its base, it still hits at least this much (0.90 = 90 % of the base gun).", 0.6, 1.0, 0.05, "%.2f", cfg.low, DEFAULTS.low, set("low"))
    ns.addRangeFloat(path, "Band: strongest vs its base gun", "Where the author made it harder, it is raised up to the author's figure, but at most this much of the base gun (1.35 = 135 %).", 1.0, 2.0, 0.05, "%.2f", cfg.high, DEFAULTS.high, set("high"))
    ns.addSwitch(path, "Band: trim the strongest", "Off: nothing gets weaker - guns already above the band keep their damage. On: they are brought down to it too.", cfg.trim, DEFAULTS.trim, set("trim"))
end

local LABEL = { pistol = "Pistols", revolver = "Revolvers", smg = "SMGs", rifle = "Assault rifles", shotgun = "Shotguns",
                lmg = "Machine guns", marksman = "Marksman rifles", precision = "Precision rifles", sniper = "Sniper and .50 rifles",
                other = "Anything else" }

local function classMenu(ns, path)
    for _, c in ipairs(SLIDER_CLASSES) do
        ns.addRangeFloat(path, LABEL[c], "Multiplies the damage per bullet of the modded guns of this kind, after the balance.", 0.5, 2.0, 0.05, "%.2f", cfg["k_" .. c], DEFAULTS["k_" .. c], set("k_" .. c))
    end
end

local function fixMenu(ns, path)
    ns.addSwitch(path, "Androids keep their dash", "Needs \"HARDCORE22 fixes\" on. HARDCORE22's +450 health for androids overwrote their dash ability on game 2.5. On: both - the dash and the +450.", cfg.androidDash, DEFAULTS.androidDash, set("androidDash"))
    ns.addSwitch(path, "EMP grenade deals electric damage", "Needs \"HARDCORE22 fixes\" on. HARDCORE22 turned the EMP's 55 electric into 100 physical (its bonus against machines then multiplies nothing). On: 100 electric.", cfg.empElectric, DEFAULTS.empElectric, set("empElectric"))
    ns.addSwitch(path, "SMG gore as HARDCORE22 meant", "Needs \"HARDCORE22 fixes\" on. HARDCORE22 meant SMGs to gib as little as pistols (x0.05) but misspelled the entry, so the game ignores it. On: x0.05 (fewer limbs come off to SMG fire). Off: SMG gore as the game has it.", cfg.smgGore, DEFAULTS.smgGore, set("smgGore"))
end

local function archivedMenu(ns, path)
    for _, c in ipairs(ARCHIVED_CLASSES) do
        ns.addRangeFloat(path, LABEL[c], "Archived: the list of modded guns this mod ships has no gun of this kind, so today it changes nothing. It still works if a later list has one. Multiplies the damage per bullet of the modded guns of this kind, after the balance.", 0.5, 2.0, 0.05, "%.2f", cfg["k_" .. c], DEFAULTS["k_" .. c], set("k_" .. c))
    end
end

local function debugMenu(ns, path)
    ns.addSwitch(path, "Write balance_log.txt", "What was measured and set, gun by gun (WeaponBalance\\balance_log.txt).", cfg.log, DEFAULTS.log, set("log"))
end

local MENU_ADVANCED = {
    { "/advband", "Advanced - Fire-rate floor and damage band", bandMenu },
    { "/classes", "Advanced - Damage by kind of gun", classMenu },
    { "/hc22", "Advanced - HARDCORE22 fixes one by one", fixMenu },
    { "/debug", "Debug", debugMenu },
    { "/archived", "Archived", archivedMenu },
}
local menuNs, advShown = nil, {}

-- Advanced and Debug on (added at the bottom of the tab) or off (taken away, last first: Native Settings leaves a hole in
-- its list when a subcategory in the middle goes)
local function showAdvanced(on)
    local ns = menuNs
    if ns == nil then return end
    if on then
        if #advShown > 0 then return end
        for _, sub in ipairs(MENU_ADVANCED) do
            local path = TAB .. sub[1]
            if not ns.pathExists(path) then ns.addSubcategory(path, sub[2]) end
            advShown[#advShown + 1] = path
            sub[3](ns, path)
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
    if not ns.pathExists(TAB) then ns.addTab(TAB, "NGO - Weapon Balance") end
    local guns = TAB .. "/guns"
    if not ns.pathExists(guns) then ns.addSubcategory(guns, "Modded guns (load a save after a change)") end
    gunsMenu(ns, guns)
    ns.addSwitch(guns, "Show advanced settings", "Shows Advanced (the fire-rate floor, the damage band, damage by kind of gun, the HARDCORE22 fixes one by one), Debug (the log) and Archived (settings that do nothing with today's gun list) at the bottom of this tab. Off hides them again; the values stay as they are and the guns are the same either way.", cfg.showAdvanced, false,
        function(v) cfg.showAdvanced = v; saveConfig(); showAdvanced(v) end)
    if cfg.showAdvanced then showAdvanced(true) end
end

registerForEvent("onInit", function()
    loadConfig()
    buildMenu()
    print(T .. "ready")
end)

local waited = 0.0

registerForEvent("onUpdate", function(dt)
    if waited < START_AFTER then
        waited = waited + (dt or 0)
        return
    end
    apply()        -- TweakDB writes: outside pcall, and only when a setting changed
end)

return { version = "1.0" }
