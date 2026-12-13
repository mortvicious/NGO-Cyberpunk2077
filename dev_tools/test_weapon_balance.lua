-- Offline test for WeaponBalance\init.lua (no game needed): a modded pistol whose fire rate stacked with HARDCORE22's
-- gets its rhythm and its damage per bullet back, in line with its base gun; rifles inside / above the band, snipers
-- and missing guns are treated as the menu says; Enemy Arsenal's copy carries the same modifiers; the switch and the
-- sliders only change values; nothing is added twice; HARDCORE22's three misfires are swapped and swapped back, and
-- left alone where HARDCORE22 did not write; nothing is written inside pcall.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_weapon_balance.lua
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local MOD = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\WeaponBalance\init.lua]]
local YAML = PKG .. [[\r6\tweaks\LocalFixes\weapon_balance.yaml]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; io.write("PASS  ", name, "\n")
    else failures = failures + 1; io.write("FAIL  ", name, detail and ("  -- " .. tostring(detail)) or "", "\n") end
end
local function readAll(path) local f = io.open(path, "r"); if not f then return nil end local s = f:read("a"); f:close(); return s end
local function near(a, b, tol) return type(a) == "number" and math.abs(a - b) < (tol or 0.01) end

os.remove("config.json"); os.remove("balance_log.txt")

-- ---------------------------------------------------------------- a small TweakDB
local flats, records = {}, {}
local function def(name, t)
    records[name] = true
    for k, v in pairs(t or {}) do flats[name .. "." .. k] = v end
end
local n = 0
local function const(stat, value, mt)
    n = n + 1
    local name = "Items.m" .. n
    def(name, { statType = "BaseStats." .. stat, modifierType = mt or "Additive", value = value })
    return name
end
local function group(name, mods) def(name, { statModifiers = mods }) end

-- the formula's pieces, the way the game keeps them: a group per model, plus the tier / formula modifiers that are
-- combined (refStat) or curves (column) - those must be ignored
local combined = "Items.formula"; def(combined, { statType = "BaseStats.DPS", modifierType = "Multiplier", value = 1.0, refStat = "BaseStats.Quality" })
local curve = "Items.tier"; def(curve, { statType = "BaseStats.DPS", modifierType = "Multiplier", value = 3.4, column = "quality_to_dps" })
def("Quality.IconicItem", { })   -- no statType: not a number we read

-- Unity as HARDCORE22 leaves it: DPS 56 + 80, 0.1 s between shots, 15 rounds, reload 0.75 + 0.35
group("Items.Base_Unity_Technical_Stats", { const("CycleTimeBase", 0.1), const("MagazineCapacityBase", 15), const("ProjectilesPerShotBase", 1) })
group("Items.Base_Unity_Handling_Stats", { const("ReloadTimeBase", 0.75), const("ReloadEndTimeBase", 0.35) })
group("Items.Base_Unity_Damage_Stats", { const("DPS", 56), const("DPS", 80) })
group("Items.Base_Power_Stats", { combined, curve })
local UNITY = { "Items.Base_Unity_Technical_Stats", "Items.Base_Unity_Handling_Stats", "Items.Base_Unity_Damage_Stats", "Items.Base_Power_Stats" }
def("Items.Preset_Unity_Default", { statModifierGroups = UNITY, statModifiers = { const("CycleTimeBase", 0) } })
-- MR6: the mod adds DPS 55, takes 0.18 s off the time between shots (meant against vanilla's 0.3) and adds 9 rounds
def("Items.MR6", { statModifierGroups = UNITY,
    statModifiers = { "Quality.IconicItem", const("DPS", 55), const("CycleTimeBase", -0.18), const("MagazineCapacityBase", 9) } })

-- Copperhead as HARDCORE22 leaves it, and two rifles built on it
group("Items.Base_Copperhead_Technical_Stats", { const("CycleTimeBase", 0.09), const("MagazineCapacityBase", 30), const("ProjectilesPerShotBase", 1) })
group("Items.Base_Copperhead_Handling_Stats", { const("ReloadTimeBase", 2.0), const("ReloadEndTimeBase", 0.3) })
group("Items.Base_Copperhead_Damage_Stats", { const("DPS", 53), const("DPS", 100) })
local COPPER = { "Items.Base_Copperhead_Technical_Stats", "Items.Base_Copperhead_Handling_Stats", "Items.Base_Copperhead_Damage_Stats" }
def("Items.Preset_Copperhead_Default", { statModifierGroups = COPPER, statModifiers = {} })
def("Items.ACR", { statModifierGroups = COPPER, statModifiers = { const("DPS", 40) } })          -- 1.26x its base
def("Items.G3", { statModifierGroups = COPPER, statModifiers = { const("DPS", 100) } })          -- 1.65x its base
def("Items.SR25", { statModifierGroups = COPPER, statModifiers = { const("DPS", 400) } })        -- a marksman rifle
-- a sniper: its own number stays
group("Items.Base_Nekomata_Technical_Stats", { const("CycleTimeBase", 0.6), const("MagazineCapacityBase", 4), const("ProjectilesPerShotBase", 1) })
group("Items.Base_Nekomata_Damage_Stats", { const("DPS", 150) })
local NEKO = { "Items.Base_Nekomata_Technical_Stats", "Items.Base_Nekomata_Damage_Stats" }
def("Items.Preset_Nekomata_Default", { statModifierGroups = NEKO, statModifiers = {} })
def("Items.XPR", { statModifierGroups = NEKO, statModifiers = { const("DPS", 300), const("DPS", 2.0, "Multiplier") } })

-- our own base records, as weapon_balance.yaml defines them
def("LFBalance.DPSBase", { statType = "BaseStats.DPS", modifierType = "Multiplier", value = 1.0 })
def("LFBalance.CycleBase", { statType = "BaseStats.CycleTimeBase", modifierType = "Additive", value = 0.0 })
for _, r in ipairs({ "AndroidDash", "AndroidHealth", "EMPElectric", "SMGGore" }) do def("LFBalance.HC22." .. r, { statType = "BaseStats.X", modifierType = "Additive", value = 1 }) end

-- Enemy Arsenal's copy of MR6, made before us (as after a "reload all mods")
def("LFArsenal.W_Items_MR6", { statModifiers = { "Items.m_copy_dps" } })

-- HARDCORE22's three writes
local function hc22()
    def("Character.Android_Primary_Stat_ModGroup_inline29", { statType = "BaseStats.Armor", modifierType = "Additive", value = 10 })
    def("Character.Android_Primary_Stat_ModGroup_inline30", { statType = "BaseStats.Health", modifierType = "Additive", value = 450 })
    def("Character.Android_Primary_Stat_ModGroup_inline31", { statType = "BaseStats.Evasion", modifierType = "Additive", value = 0 })
    def("Character.Android_Primary_Stat_ModGroup", { statModifiers = { "Character.Android_Primary_Stat_ModGroup_inline29",
        "Character.Android_Primary_Stat_ModGroup_inline30", "Character.Android_Primary_Stat_ModGroup_inline31" } })
    def("Items.Preset_Grenade_EMP_Default_inline8", { statType = "BaseStats.PhysicalDamage", modifierType = "Additive", value = 100 })
    def("Items.Preset_Grenade_EMP_Default", { statModifiers = { "Items.Grenade_base_inline0", "Items.Preset_Grenade_EMP_Default_inline8" } })
    def("Items.Base_Submachinegun_Misc_Stats_inline14", { statType = "BaseStats.HitDismembermentFactor", modifierType = "Muliplier", value = 0.05 })
    def("Items.Base_Submachinegun_Misc_Stats", { statModifiers = { "Items.Base_Submachinegun_Misc_Stats_inline14" } })
end
hc22()

-- the list the generator makes
local LIST = {
    { record = "Items.MR6", ref = "Items.Preset_Unity_Default", class = "pistol", character = 0.87, cycle = 0.12 },
    { record = "Items.ACR", ref = "Items.Preset_Copperhead_Default", class = "rifle", character = 1.75, cycle = 0.09 },
    { record = "Items.G3", ref = "Items.Preset_Copperhead_Default", class = "rifle", character = 2.40, cycle = 0.09 },
    { record = "Items.SR25", ref = "Items.Preset_Copperhead_Default", class = "marksman", character = 5.4, cycle = 0.09 },
    { record = "Items.XPR", ref = "Items.Preset_Nekomata_Default", class = "sniper", character = 7.9, cycle = 0.6 },
    { record = "Items.Gone", ref = "Items.Preset_Unity_Default", class = "pistol", character = 1.0, cycle = 0.2 },
}

local inPcall, writesInPcall = 0, 0
local realPcall = pcall
pcall = function(fn, ...) inPcall = inPcall + 1; local r = table.pack(realPcall(fn, ...)); inPcall = inPcall - 1; return table.unpack(r, 1, r.n) end
local function wrote() if inPcall > 0 then writesInPcall = writesInPcall + 1 end end

local writes = 0
TweakDB = {
    GetFlat = function(_, k)
        local v = flats[k]
        if type(v) == "table" then local copy = {}; for i, x in ipairs(v) do copy[i] = x end; return copy end
        return v
    end,
    SetFlat = function(_, k, v) wrote(); writes = writes + 1; flats[k] = v; return true end,
    SetFlatNoUpdate = function(_, k, v) wrote(); writes = writes + 1; flats[k] = v; return true end,
    Update = function() return true end,
    GetRecord = function(_, name) if records[name] then return { name = name } end return nil end,
    CloneRecord = function(_, new, from)
        wrote()
        if not records[from] then return false end
        records[new] = true
        local prefix = from .. "."
        for k, v in pairs(flats) do
            if k:sub(1, #prefix) == prefix then flats[new .. "." .. k:sub(#prefix + 1)] = v end
        end
        return true
    end,
}
TweakDBID = { new = function(name) return { value = name } end }

-- a tiny json (objects / arrays of strings and numbers)
local function enc(t)
    local parts, array = {}, #t > 0
    local function one(v) return type(v) == "table" and enc(v) or (type(v) == "string" and string.format("%q", v) or tostring(v)) end
    if array then for _, v in ipairs(t) do parts[#parts + 1] = one(v) end; return "[" .. table.concat(parts, ",") .. "]" end
    for k, v in pairs(t) do parts[#parts + 1] = string.format("%q:%s", k, one(v)) end
    return "{" .. table.concat(parts, ",") .. "}"
end
local function dec(s)
    local i = 1
    local function skip() while i <= #s and s:sub(i, i):match("%s") do i = i + 1 end end
    local value
    local function object()
        local out = {}; i = i + 1; skip()
        while s:sub(i, i) ~= "}" do
            local key; key, i = s:match('^"([^"]*)"()', i)
            skip(); i = i + 1; skip()
            out[key] = value(); skip()
            if s:sub(i, i) == "," then i = i + 1; skip() end
        end
        i = i + 1; return out
    end
    local function array()
        local out = {}; i = i + 1; skip()
        while s:sub(i, i) ~= "]" do
            out[#out + 1] = value(); skip()
            if s:sub(i, i) == "," then i = i + 1; skip() end
        end
        i = i + 1; return out
    end
    value = function()
        skip()
        local c = s:sub(i, i)
        if c == "{" then return object() end
        if c == "[" then return array() end
        if c == '"' then local str; str, i = s:match('^"([^"]*)"()', i); return str end
        local word = s:match("^[%w%.%+%-]+", i); i = i + #word
        if word == "true" then return true end
        if word == "false" then return false end
        return tonumber(word)
    end
    return value()
end
json = { encode = enc, decode = dec }

local f = io.open("balance.json", "w"); f:write(enc({ made = "test", weapons = LIST })); f:close()

local menu, handlers, handlerPath, removed = {}, {}, {}, {}
-- Native Settings: a subcategory taken away takes its options with it
local NS = setmetatable({ pathExists = function() return false end,
    removeSubcategory = function(path)
        removed[#removed + 1] = path
        for label, p in pairs(handlerPath) do if p == path then handlers[label] = nil; handlerPath[label] = nil end end
    end }, { __index = function(_, kind)
    return function(path, label, ...)
        menu[#menu + 1] = { kind = kind, path = path, label = label }
        local args = { ... }
        if type(args[#args]) == "function" then handlers[label] = args[#args]; handlerPath[label] = path end
    end
end })
GetMod = function(name) if name == "nativeSettings" then return NS end return nil end
local ev = {}
registerForEvent = function(name, fn) ev[name] = fn end
local realPrint = print
print = function() end
local function run(seconds) for _ = 1, math.ceil((seconds or 2.0) / 0.5) do ev.onUpdate(0.5) end end

dofile(MOD)
ev.onInit()
check("nothing written before the start delay", (function() ev.onUpdate(0.5); return writes == 0 end)())
run(2.0)

-- ---------------------------------------------------------------- the numbers
local function names(list) local out = {}; for _, v in ipairs(list or {}) do out[#out + 1] = type(v) == "table" and v.value or v end; return out end
local function count(list, name) local c = 0; for _, v in ipairs(names(list)) do if v == name then c = c + 1 end end; return c end
local function value(name) return flats[name .. ".value"] end
local function perBullet(dps, cyc, mag, rl) return dps * (mag * math.max(cyc, 0.01) + rl) / mag end

-- MR6: today 191 DPS, -0.08 s (floor 0.01), 24 rounds -> 10.7 per bullet; its base gun 23.6
local before = perBullet(191, -0.08, 24, 1.1)
local base = perBullet(136, 0.1, 15, 1.1)
check("MR6 today, as the game computes it, hits for about half its base gun", near(before, 10.66, 0.05) and near(base, 23.57, 0.05), string.format("%.2f / %.2f", before, base))
check("MR6: time between shots back to 0.10 (the faster of author 0.12 and base 0.10)", near(value("LFBalance.C_Items_MR6"), 0.18, 0.001), value("LFBalance.C_Items_MR6"))
local wantMul = (base * 0.90) / perBullet(191, 0.10, 24, 1.1)   -- character 0.87 held to the band's 0.90
check("MR6: damage per bullet = base gun x 0.90 (the band's floor)", near(value("LFBalance.D_Items_MR6"), wantMul, 0.001), string.format("%.4f vs %.4f", value("LFBalance.D_Items_MR6") or -1, wantMul))
check("MR6 carries both of our modifiers, once", count(flats["Items.MR6.statModifiers"], "LFBalance.D_Items_MR6") == 1 and count(flats["Items.MR6.statModifiers"], "LFBalance.C_Items_MR6") == 1)
check("MR6 keeps its own modifiers", count(flats["Items.MR6.statModifiers"], "Quality.IconicItem") == 1 and #flats["Items.MR6.statModifiers"] == 6, #flats["Items.MR6.statModifiers"])
check("Enemy Arsenal's copy of MR6 carries them too", count(flats["LFArsenal.W_Items_MR6.statModifiers"], "LFBalance.D_Items_MR6") == 1 and count(flats["LFArsenal.W_Items_MR6.statModifiers"], "LFBalance.C_Items_MR6") == 1)

local copper = perBullet(153, 0.09, 30, 2.3)
check("ACR (1.26x its base, author 1.75x): raised to the band's top 1.35x", near(value("LFBalance.D_Items_ACR") * perBullet(193, 0.09, 30, 2.3), copper * 1.35, 0.01), value("LFBalance.D_Items_ACR"))
check("ACR: no fire-rate change (not stacked)", value("LFBalance.C_Items_ACR") == 0.0)
check("G3 (1.65x, above the band): untouched while trim is off", value("LFBalance.D_Items_G3") == 1.0, value("LFBalance.D_Items_G3"))
check("SR25 (marksman): untouched", value("LFBalance.D_Items_SR25") == 1.0)
check("XPR (sniper, with a DPS multiplier of its own): untouched", value("LFBalance.D_Items_XPR") == 1.0)
check("a gun that is not in the game is left alone and gets nothing", records["LFBalance.D_Items_Gone"] == nil)
check("the tier curve and the formula modifiers are not counted (MR6's number does not move with them)", flats["Items.tier.value"] == 3.4)

local logText = readAll("balance_log.txt") or ""
check("log: a summary line", logText:find("modded guns: on %- 5 set %(2 hit harder per bullet, 0 softer, 1 fire rate put back%), 1 left alone") ~= nil, logText:match("modded guns:[^\n]*"))
check("log: MR6's line shows the numbers", logText:find("MR6%s+per bullet%s+10%.7 %->%s+21%.2") ~= nil, logText:match("[^\n]*MR6[^\n]*"))
check("log: the missing gun is named", logText:find("Items.Gone: left alone %(not in the game%)") ~= nil)

-- ---------------------------------------------------------------- HARDCORE22 fixes
local android = names(flats["Character.Android_Primary_Stat_ModGroup.statModifiers"])
check("androids: HARDCORE22's record swapped for the dash + the +450, in its place",
    table.concat(android, ",") == "Character.Android_Primary_Stat_ModGroup_inline29,LFBalance.HC22.AndroidDash,LFBalance.HC22.AndroidHealth,Character.Android_Primary_Stat_ModGroup_inline31", table.concat(android, ","))
check("EMP: electric in place of HARDCORE22's physical", table.concat(names(flats["Items.Preset_Grenade_EMP_Default.statModifiers"]), ",") == "Items.Grenade_base_inline0,LFBalance.HC22.EMPElectric")
check("SMG gore: our spelling in place of HARDCORE22's", table.concat(names(flats["Items.Base_Submachinegun_Misc_Stats.statModifiers"]), ",") == "LFBalance.HC22.SMGGore")
check("log: the three fixes say on", select(2, logText:gsub("HARDCORE22 fix, [^:]+: on", "")) == 3)

-- ---------------------------------------------------------------- the menu (2026-12-13: main page, Advanced, Debug, Archived)
check("menu: the main page - master, fire rate, HARDCORE22 fixes, the advanced switch", handlers["Balance the modded guns"] and handlers["Put the fire rate back"]
    and handlers["HARDCORE22 fixes"] and handlers["Show advanced settings"] and handlerPath["HARDCORE22 fixes"] == "/weaponbalance/guns")
check("menu: Advanced, Debug and Archived hidden by default", handlers["Pistols"] == nil and handlers["Band: weakest vs its base gun"] == nil
    and handlers["Androids keep their dash"] == nil and handlers["Write balance_log.txt"] == nil and handlers["Machine guns"] == nil)
handlers["Show advanced settings"](true)
check("menu: advanced on - Debug then Archived at the bottom", handlerPath["Write balance_log.txt"] == "/weaponbalance/debug"
    and handlerPath["Machine guns"] == "/weaponbalance/archived" and handlerPath["Anything else"] == "/weaponbalance/archived" and menu[#menu].path == "/weaponbalance/archived")
handlers["Show advanced settings"](false)
check("menu: advanced off - taken away last first", table.concat(removed, ",") == "/weaponbalance/archived,/weaponbalance/debug,/weaponbalance/hc22,/weaponbalance/classes,/weaponbalance/advband"
    and handlers["Pistols"] == nil, table.concat(removed, ","))
handlers["Show advanced settings"](true)

-- ---------------------------------------------------------------- settings
local function setting(label, v) handlers[label](v); run(1.0) end
local writesBefore = writes
run(2.0)
check("nothing is written again while no setting changed", writes == writesBefore, writes - writesBefore)

setting("Pistols", 1.2)
check("class slider: MR6 x1.2", near(value("LFBalance.D_Items_MR6"), wantMul * 1.2, 0.001), value("LFBalance.D_Items_MR6"))
check("class slider: rifles unchanged", near(value("LFBalance.D_Items_ACR") * perBullet(193, 0.09, 30, 2.3), copper * 1.35, 0.01))
check("measuring again does not count our own modifiers (and adds nothing twice)", count(flats["Items.MR6.statModifiers"], "LFBalance.D_Items_MR6") == 1 and #flats["Items.MR6.statModifiers"] == 6)
setting("Pistols", 1.0)

setting("Band: trim the strongest", true)
local g3 = perBullet(253, 0.09, 30, 2.3)
check("trim on: G3 brought down to 1.35x its base", near(value("LFBalance.D_Items_G3"), copper * 1.35 / g3, 0.001), value("LFBalance.D_Items_G3"))
check("trim on: the sniper still keeps its own damage", value("LFBalance.D_Items_XPR") == 1.0)
setting("Band: trim the strongest", false)
check("trim off again: G3 back to x1.0", value("LFBalance.D_Items_G3") == 1.0)

setting("Put the fire rate back", false)
check("fire rate off: no change to the time between shots", value("LFBalance.C_Items_MR6") == 0.0)
check("fire rate off: damage still lifted to the band at the stacked rhythm", near(value("LFBalance.D_Items_MR6"), (base * 0.90) / before, 0.001), value("LFBalance.D_Items_MR6"))
setting("Put the fire rate back", true)

setting("Balance the modded guns", false)
check("off: every gun at x1.0 and +0.0", value("LFBalance.D_Items_MR6") == 1.0 and value("LFBalance.C_Items_MR6") == 0.0 and value("LFBalance.D_Items_ACR") == 1.0)
check("off: our modifiers stay in the lists (neutral), so on again needs no list change", count(flats["Items.MR6.statModifiers"], "LFBalance.D_Items_MR6") == 1)
setting("Balance the modded guns", true)
check("on again: MR6 back to its numbers", near(value("LFBalance.C_Items_MR6"), 0.18, 0.001) and near(value("LFBalance.D_Items_MR6"), wantMul, 0.001))

setting("Androids keep their dash", false)
check("android fix off: HARDCORE22's record back in its place, ours out",
    table.concat(names(flats["Character.Android_Primary_Stat_ModGroup.statModifiers"]), ",") == "Character.Android_Primary_Stat_ModGroup_inline29,Character.Android_Primary_Stat_ModGroup_inline30,Character.Android_Primary_Stat_ModGroup_inline31")
setting("EMP grenade deals electric damage", false)
check("EMP fix off: HARDCORE22's back", table.concat(names(flats["Items.Preset_Grenade_EMP_Default.statModifiers"]), ",") == "Items.Grenade_base_inline0,Items.Preset_Grenade_EMP_Default_inline8")
setting("EMP grenade deals electric damage", true)
setting("HARDCORE22 fixes", false)
check("HARDCORE22 fixes off: every fix off though its own switch is on", table.concat(names(flats["Items.Preset_Grenade_EMP_Default.statModifiers"]), ",") == "Items.Grenade_base_inline0,Items.Preset_Grenade_EMP_Default_inline8"
    and table.concat(names(flats["Items.Base_Submachinegun_Misc_Stats.statModifiers"]), ",") == "Items.Base_Submachinegun_Misc_Stats_inline14")
setting("HARDCORE22 fixes", true)
check("HARDCORE22 fixes on again: the switched-on fixes back", table.concat(names(flats["Items.Preset_Grenade_EMP_Default.statModifiers"]), ",") == "Items.Grenade_base_inline0,LFBalance.HC22.EMPElectric"
    and table.concat(names(flats["Items.Base_Submachinegun_Misc_Stats.statModifiers"]), ",") == "LFBalance.HC22.SMGGore")
setting("Machine guns", 1.5)
check("archived slider still a setting: saved", (readAll("config.json") or ""):find('"k_lmg":1.5', 1, true) ~= nil)
setting("Machine guns", 1.0)
-- an install without HARDCORE22: its position holds what the game put there - nothing to fix
flats["Character.Android_Primary_Stat_ModGroup_inline30.statType"] = "BaseStats.CanDash"
setting("Androids keep their dash", true)
check("without HARDCORE22's write: the android list is left as it is",
    table.concat(names(flats["Character.Android_Primary_Stat_ModGroup.statModifiers"]), ",") == "Character.Android_Primary_Stat_ModGroup_inline29,Character.Android_Primary_Stat_ModGroup_inline30,Character.Android_Primary_Stat_ModGroup_inline31")
check("log: says so", (readAll("balance_log.txt") or ""):find("androids keep their dash: HARDCORE22's write is not there") ~= nil)

-- ---------------------------------------------------------------- the rest
check("no TweakDB write inside pcall", writesInPcall == 0, writesInPcall)
local labels = {}
for _, m in ipairs(menu) do labels[m.label] = m.kind end
check("menu: master switch, fire rate, floor, band, trim", labels["Balance the modded guns"] == "addSwitch" and labels["Put the fire rate back"] == "addSwitch"
    and labels["Fastest time between shots (s)"] == "addRangeFloat" and labels["Band: weakest vs its base gun"] == "addRangeFloat" and labels["Band: strongest vs its base gun"] == "addRangeFloat" and labels["Band: trim the strongest"] == "addSwitch")
check("menu: a slider for every kind of gun", labels["Pistols"] and labels["Revolvers"] and labels["SMGs"] and labels["Assault rifles"] and labels["Shotguns"] and labels["Sniper and .50 rifles"] and labels["Marksman rifles"]
    and labels["Precision rifles"] and labels["Machine guns"] and labels["Anything else"])
check("menu: the three HARDCORE22 fixes", labels["Androids keep their dash"] and labels["EMP grenade deals electric damage"] and labels["SMG gore as HARDCORE22 meant"])
local saved = dec(readAll("config.json") or "{}")
check("settings are saved", type(saved) == "table" and saved.on == true and saved.trim == false)

-- the data file defines every record the module clones or swaps in
local yaml = readAll(YAML) or ""
for _, r in ipairs({ "LFBalance.DPSBase", "LFBalance.CycleBase", "LFBalance.HC22.AndroidDash", "LFBalance.HC22.AndroidHealth", "LFBalance.HC22.EMPElectric", "LFBalance.HC22.SMGGore" }) do
    check("weapon_balance.yaml defines " .. r, yaml:find("\n" .. r:gsub("%.", "%%.") .. ":") ~= nil)
end
check("weapon_balance.yaml: the DPS base is a neutral x1.0 multiplier", yaml:find("LFBalance%.DPSBase:%s+%$type: gamedataConstantStatModifier_Record%s+statType: BaseStats%.DPS%s+modifierType: Multiplier%s+value: 1%.0") ~= nil)
check("weapon_balance.yaml: the EMP fix is electric, the gore fix spelled Multiplier",
    yaml:find("LFBalance%.HC22%.EMPElectric:[^\n]*\n[^\n]*\n%s+statType: BaseStats%.ElectricDamage") ~= nil and yaml:find("LFBalance%.HC22%.SMGGore:[^\n]*\n[^\n]*\n[^\n]*\n%s+modifierType: Multiplier") ~= nil)

-- the generated list in the package is readable and complete
local real = dec(readAll(PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\WeaponBalance\balance.json]]) or "{}")
local ok, classes = type(real) == "table" and type(real.weapons) == "table" and #real.weapons > 0, {}
for _, w in ipairs(ok and real.weapons or {}) do
    if type(w.record) ~= "string" or type(w.ref) ~= "string" or type(w.character) ~= "number" or type(w.cycle) ~= "number" then ok = false end
    classes[w.class] = (classes[w.class] or 0) + 1
end
check("the package's balance.json: every gun has a base gun, a class, a character and a rhythm", ok, real and real.weapons and #real.weapons)
check("the package's balance.json: MR6 is a pistol on the Unity", (function()
    for _, w in ipairs(real.weapons or {}) do if w.record == "Items.MR6" then return w.class == "pistol" and w.ref == "Items.Preset_Unity_Default" end end
    return false end)())

print = realPrint
io.write(string.format("\n%d passed, %d failed\n", passes, failures))
if failures > 0 then error(failures .. " checks failed") end
