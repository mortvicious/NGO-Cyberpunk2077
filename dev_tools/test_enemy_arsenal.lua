-- Offline test for EnemyArsenal\init.lua (no game needed): the weapons the mods add reach the loadouts enemies
-- really use (Enemies of NC's own groups as well as the vanilla pools), with the share asked for; bosses, drones,
-- MaxTac, fixed loadouts and dual wielders are left alone; the switch takes everything back out; nothing is written
-- inside pcall.
-- usage (32-bit PowerShell, from an empty folder): luarun32.ps1 test_enemy_arsenal.lua
local PKG = os.getenv("LF_PKG") or [[C:\Users\user\Documents\CP2077_LocalFixes\_union]]
local MOD = PKG .. [[\bin\x64\plugins\cyber_engine_tweaks\mods\EnemyArsenal\init.lua]]
local YAML = PKG .. [[\r6\tweaks\LocalFixes\arsenal.yaml]]

local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1; io.write("PASS  ", name, "\n")
    else failures = failures + 1; io.write("FAIL  ", name, detail and ("  -- " .. tostring(detail)) or "", "\n") end
end
local function readAll(path) local f = io.open(path, "r"); if not f then return nil end local s = f:read("a"); f:close(); return s end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end

os.remove("config.json"); os.remove("arsenal_log.txt"); os.remove("exclude.txt")

-- ---------------------------------------------------------------- the list the scanner makes
local LISTED = { "Items.ModdedAR", "Items.ModdedSMG", "Items.ModdedSniper", "Items.ModdedPistol",
                 "Items.ModdedKatana", "Items.GoneAway", "Items.NotAGun" }
local parts = {}
for _, r in ipairs(LISTED) do parts[#parts + 1] = string.format('{"record":"%s","source":"test"}', r) end
local f = io.open("weapons.json", "w"); f:write('{"weapons":[' .. table.concat(parts, ",") .. "]}"); f:close()

-- ---------------------------------------------------------------- a small TweakDB
local flats, records = {}, {}
local function def(name, t)
    records[name] = true
    for k, v in pairs(t or {}) do flats[name .. "." .. k] = v end
end

-- the weapons (the modded ones are iconic, as the weapon packs make them)
local function weapon(name, itemType, iconic)
    if name ~= "Items.ModdedKatana" then itemType = "ItemType." .. itemType end   -- as the game hands it back
    def(name, { itemType = itemType, displayName = name .. "_name",
        tags = iconic and { "IconicWeapon", "Weapon" } or { "Weapon" },
        statModifiers = iconic and { "Quality.IconicItem", "Items.mystats_damage" } or { "Items.mystats_damage" },
        statModifierGroups = iconic and { "Items.IconicQualityRandomization" } or {},
        quality = iconic and "Quality.Legendary" or "Quality.Random" })
end
weapon("Items.ModdedAR", "Wea_AssaultRifle", true)
weapon("Items.ModdedSMG", "Wea_SubmachineGun", true)
weapon("Items.ModdedSniper", "Wea_PrecisionRifle", true)
weapon("Items.ModdedPistol", "Wea_Handgun", true)
weapon("Items.ModdedKatana", "Wea_Katana", true)
weapon("Items.NotAGun", "Prt_Scope", false)
weapon("Items.Preset_Copperhead_Default", "Wea_AssaultRifle", false)
weapon("Items.Preset_Ashura_Military", "Wea_PrecisionRifle", false)
weapon("Items.Preset_Nue_Arasaka", "Wea_Handgun", false)
weapon("Items.Preset_Katana_Default", "Wea_Katana", false)

-- our own records, as arsenal.yaml defines them
for _, n in ipairs({ "LFArsenal.Eq.Ranged.Base", "LFArsenal.Eq.Sniper.Base", "LFArsenal.Eq.Melee.Base",
                     "LFArsenal.Eq.Secondary.Base" }) do
    def(n, { equipSlot = "AttachmentSlots.WeaponRight", equipCondition = {}, unequipCondition = {} })
end
def("LFArsenal.EntryBase", { items = {}, weight = 1, minLevel = 0 })

-- one loadout: a group -> a pool -> entries -> an item each
local function pool(group, entries)
    local holder = group .. "_pool"
    def(group, { equipmentItems = { holder } })
    local names = {}
    for i, e in ipairs(entries) do
        local entry, items = string.format("%s_e%d", holder, i), {}
        for j, weap in ipairs(e.items) do
            local item = string.format("%s_i%d", entry, j)
            def(item, { item = weap, equipSlot = "AttachmentSlots.WeaponRight",
                equipCondition = e.conditions or {}, unequipCondition = {} })
            items[j] = item
        end
        def(entry, { items = items, weight = e.weight, minLevel = e.minLevel or 0 })
        names[i] = entry
    end
    def(holder, { pool = names })
    return holder
end
local function single(group, weap)
    local item = group .. "_fixed"
    def(item, { item = weap, equipSlot = "AttachmentSlots.WeaponRight" })
    def(group, { equipmentItems = { item } })
end

local function character(name, t) def(name, t) end
-- an ordinary grunt: the vanilla pool, one entry at weight 1 and one at 999 (the game's way of saying "this one")
local gruntPool = pool("Character.grunt_inline0", {
    { items = { "Items.Preset_Copperhead_Default" }, weight = 1 },
    { items = { "Items.Preset_Copperhead_Default" }, weight = 999, minLevel = 17 } })
character("Character.grunt", { archetypeName = "humanoid", rarity = "NPCRarity.Normal",
    primaryEquipment = "Character.grunt_inline0" })
-- a gang leader Enemies of NC promoted to boss rank and gave a loadout of its own
local encPool = pool("TygerSMGPrimaryEquipItemPool_grp", {
    { items = { "Items.Preset_Copperhead_Default" }, weight = 10 } })
character("Character.tyger_leader", { archetypeName = "humanoid", rarity = "NPCRarity.Boss",
    primaryEquipment = "TygerSMGPrimaryEquipItemPool_grp" })
-- a sniper, with the draw conditions snipers have
local sniperPool = pool("Character.sniper_inline0", {
    { items = { "Items.Preset_Ashura_Military" }, weight = 10,
      conditions = { "WeaponConditions.SniperPrimaryWeaponSniperEquipCondition" } } })
character("Character.sniper", { archetypeName = "humanoid", rarity = "NPCRarity.Rare",
    primaryEquipment = "Character.sniper_inline0" })
-- a sidearm pool, reached through secondaryEquipment
local sidePool = pool("Character.grunt_inline2", { { items = { "Items.Preset_Nue_Arasaka" }, weight = 3 } })
flats["Character.grunt.secondaryEquipment"] = "Character.grunt_inline2"
-- a melee enemy
local meleePool = pool("Character.thug_inline0", { { items = { "Items.Preset_Katana_Default" }, weight = 5 } })
character("Character.thug", { archetypeName = "humanoid", rarity = "NPCRarity.Weak",
    primaryEquipment = "Character.thug_inline0" })
-- a dual wielder
local dualPool = pool("Character.valentino_inline0", {
    { items = { "Items.Preset_Nue_Arasaka", "Items.Preset_Nue_Arasaka" }, weight = 4 } })
character("Character.valentino", { archetypeName = "humanoid", rarity = "NPCRarity.Normal",
    primaryEquipment = "Character.valentino_inline0" })
-- left alone: a boss with a fight of its own, a drone, MaxTac, and an enemy whose weapon is fixed
local odaPool = pool("Character.oda_inline0", { { items = { "Items.Preset_Katana_Default" }, weight = 1 } })
character("Character.oda", { archetypeName = "oda", rarity = "NPCRarity.Boss",
    primaryEquipment = "Character.oda_inline0" })
local dronePool = pool("Character.drone_inline0", { { items = { "Items.Preset_Copperhead_Default" }, weight = 1 } })
character("Character.drone", { archetypeName = "drone", rarity = "NPCRarity.Normal",
    primaryEquipment = "Character.drone_inline0" })
local maxtacPool = pool("Character.maxtac_inline0", { { items = { "Items.Preset_Copperhead_Default" }, weight = 1 } })
character("Character.maxtac_rifle", { archetypeName = "humanoid", rarity = "NPCRarity.MaxTac",
    primaryEquipment = "Character.maxtac_inline0" })
single("Character.fixed_inline0", "Items.Preset_Copperhead_Default")
character("Character.fixed", { archetypeName = "humanoid", rarity = "NPCRarity.Normal",
    primaryEquipment = "Character.fixed_inline0" })

local CHARACTERS = { "Character.grunt", "Character.tyger_leader", "Character.sniper", "Character.thug",
    "Character.valentino", "Character.oda", "Character.drone", "Character.maxtac_rifle", "Character.fixed" }

local inPcall, writesInPcall = 0, 0
local realPcall = pcall
pcall = function(fn, ...) inPcall = inPcall + 1; local r = table.pack(realPcall(fn, ...)); inPcall = inPcall - 1; return table.unpack(r, 1, r.n) end
local function wrote() if inPcall > 0 then writesInPcall = writesInPcall + 1 end end

local updates, clones = 0, 0
TweakDB = {
    GetFlat = function(_, k) return flats[k] end,
    SetFlat = function(_, k, v) wrote(); flats[k] = v; return true end,
    SetFlatNoUpdate = function(_, k, v) wrote(); flats[k] = v; return true end,
    Update = function(_, n) updates = updates + 1; return records[n] ~= nil end,
    GetRecord = function(_, n) if records[n] then return { name = n } end return nil end,
    CloneRecord = function(_, new, from)
        wrote()
        if not records[from] then return false end
        clones = clones + 1
        records[new] = true
        local prefix = from .. "."
        for k, v in pairs(flats) do
            if k:sub(1, #prefix) == prefix then
                local copy = v
                if type(v) == "table" then copy = {}; for i, x in ipairs(v) do copy[i] = x end end
                flats[new .. "." .. k:sub(#prefix + 1)] = copy
            end
        end
        return true
    end,
    GetRecords = function(_, kind)
        if kind ~= "gamedataCharacter_Record" then return nil end
        local out = {}
        for i, n in ipairs(CHARACTERS) do out[i] = { GetID = function() return { value = n } end } end
        return out
    end,
}
TweakDBID = { new = function(n) return { value = n } end }

-- a tiny json
local function enc(t)
    local parts2, array = {}, #t > 0
    if array then
        for _, v in ipairs(t) do parts2[#parts2 + 1] = type(v) == "table" and enc(v) or (type(v) == "string" and string.format("%q", v) or tostring(v)) end
        return "[" .. table.concat(parts2, ",") .. "]"
    end
    for k, v in pairs(t) do
        local s = type(v) == "table" and enc(v) or (type(v) == "string" and string.format("%q", v) or tostring(v))
        parts2[#parts2 + 1] = string.format("%q:%s", k, s)
    end
    return "{" .. table.concat(parts2, ",") .. "}"
end
-- a small reader for the shapes this test uses: objects, arrays, strings, numbers, true/false
local function dec(s, i)
    i = i or 1
    local function skip() while i <= #s and s:sub(i, i):match("%s") do i = i + 1 end end
    local value
    local function object()
        local out = {}
        i = i + 1
        skip()
        while s:sub(i, i) ~= "}" do
            local key
            key, i = s:match('^"([^"]*)"()', i)
            skip(); i = i + 1; skip()   -- the colon
            out[key], i = value(i)
            skip()
            if s:sub(i, i) == "," then i = i + 1; skip() end
        end
        return out, i + 1
    end
    local function array()
        local out = {}
        i = i + 1
        skip()
        while s:sub(i, i) ~= "]" do
            out[#out + 1], i = value(i)
            skip()
            if s:sub(i, i) == "," then i = i + 1; skip() end
        end
        return out, i + 1
    end
    value = function(at)
        i = at
        skip()
        local c = s:sub(i, i)
        if c == "{" then return object() end
        if c == "[" then return array() end
        if c == '"' then
            local str
            str, i = s:match('^"([^"]*)"()', i)
            return str, i
        end
        local word = s:match("^[%w%.%+%-]+", i)
        i = i + #word
        if word == "true" then return true, i end
        if word == "false" then return false, i end
        return tonumber(word), i
    end
    return (value(i))
end
json = { encode = enc, decode = dec }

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
GetMod = function(n) if n == "nativeSettings" then return NS end return nil end
local ev = {}
registerForEvent = function(n, fn) ev[n] = fn end
local realPrint = print
print = function() end

-- ---------------------------------------------------------------- (2026-12-06) copies of enemy records
-- Reinforcements' copy of the grunt, made before Enemies of NC wrote the grunt: the game's rank, loadout and abilities,
-- plus a tag of its own; a copy whose mod sets its own rank; one listed but not installed
flats["Character.grunt.tags"] = { "Human", "ENC_Tag" }
flats["Character.grunt.abilities"] = { "Ability.ENC_Sandevistan", "Ability.CanDodge" }
def("Character.GR_grunt", { archetypeName = "humanoid", rarity = "NPCRarity.Weak", primaryEquipment = "Character.GR_grunt_inline0",
    abilities = { "Ability.CanDodge" }, tags = { "Human", "GRModPuppet" } })
def("Character.R_sniper", { archetypeName = "humanoid", rarity = "NPCRarity.Elite", primaryEquipment = "Character.sniper_inline0" })
do
    local cf = io.open("copies.json", "w")
    cf:write(json.encode({ copies = {
        { name = "Character.GR_grunt", base = "Character.grunt", own = { "tags" } },
        { name = "Character.R_sniper", base = "Character.sniper", own = { "rarity" } },
        { name = "Character.Gone_x", base = "Character.missing", own = { "tags" } } } }))
    cf:close()
end

local function run(seconds)
    for _ = 1, math.ceil((seconds or 4.0) / 0.5) do ev.onUpdate(0.5) end
end

dofile(MOD)
ev.onInit()
run(4.0)
print = realPrint

-- ---------------------------------------------------------------- what the loadouts hold now
local function entriesOf(holder) return flats[holder .. ".pool"] or {} end
local function ours(holder)
    local out = {}
    for _, e in ipairs(entriesOf(holder)) do
        if tostring(e):sub(1, 10) == "LFArsenal." then out[#out + 1] = e end
    end
    return out
end
local function weaponOf(entry)
    local items = flats[entry .. ".items"] or {}
    local item = items[1]
    return item and flats[item .. ".item"] or nil
end

check("no TweakDB write inside pcall", writesInPcall == 0, writesInPcall)

local g = ours(gruntPool)
check("the grunt's vanilla pool got 2 modded entries", #g == 2, #g)
-- share 25 % of a pool that weighs 1000, over 2 entries: each (1000 * 0.25) / (2 * 0.75) = 166.67
check("their weight gives the 25 % asked for", near(flats[(g[1] or "x") .. ".weight"], 166.67), flats[(g[1] or "x") .. ".weight"])
check("the vanilla entries are still there", #entriesOf(gruntPool) == 4, #entriesOf(gruntPool))
check("a modded entry can be rolled at any level", flats[(g[1] or "x") .. ".minLevel"] == 0)
local gun1 = weaponOf(g[1] or "x")
check("it holds a copy of a modded gun, not the gun itself", gun1 == "LFArsenal.W_Items_ModdedAR" or gun1 == "LFArsenal.W_Items_ModdedSMG", gun1)
check("the two entries are different weapons", #g == 2 and weaponOf(g[1]) ~= weaponOf(g[2]), tostring(weaponOf(g[1] or "x")))

-- the copy an enemy carries: no longer iconic
local copy = gun1
local function has(list, want)
    for _, v in ipairs(flats[list] or {}) do if tostring(v) == want or (type(v) == "table" and v.value == want) then return true end end
    return false
end
check("the copy is not an iconic weapon", not has(copy .. ".tags", "IconicWeapon"))
check("the copy has no iconic stat modifier", not has(copy .. ".statModifiers", "Quality.IconicItem"))
check("the copy keeps the weapon's own stats", has(copy .. ".statModifiers", "Items.mystats_damage"))
check("the copy rolls its quality like any drop", (flats[copy .. ".quality"] or {}).value == "Quality.Random", tostring((flats[copy .. ".quality"] or {}).value))
check("the copy randomizes quality, not iconic quality", has(copy .. ".statModifierGroups", "Items.QualityRandomization")
    and not has(copy .. ".statModifierGroups", "Items.IconicQualityRandomization"))

check("Enemies of NC's own loadout got modded weapons too", #ours(encPool) == 2, #ours(encPool))
check("the sniper got a sniper rifle", weaponOf(ours(sniperPool)[1] or "x") == "LFArsenal.W_Items_ModdedSniper",
    tostring(weaponOf(ours(sniperPool)[1] or "x")))
local sniperItem = (flats[(ours(sniperPool)[1] or "x") .. ".items"] or {})[1]
check("it is drawn under the conditions snipers use",
    has((sniperItem or "x") .. ".equipCondition", "WeaponConditions.SniperPrimaryWeaponSniperEquipCondition"))
check("the sidearm pool got a handgun", weaponOf(ours(sidePool)[1] or "x") == "LFArsenal.W_Items_ModdedPistol",
    tostring(weaponOf(ours(sidePool)[1] or "x")))
check("melee is off by default: no blade handed out", #ours(meleePool) == 0, #ours(meleePool))
check("a dual wielder is left alone", #ours(dualPool) == 0)
check("a boss with its own fight is left alone", #ours(odaPool) == 0)
check("a drone is left alone", #ours(dronePool) == 0)
check("MaxTac is left alone by default", #ours(maxtacPool) == 0)

local logText = readAll("arsenal_log.txt") or ""
check("log: what was found", logText:find("7 listed, 5 usable", 1, true) ~= nil, logText:match("weapons:[^\n]*"))
check("log: one weapon's mod is gone, one is not a weapon",
    logText:find("1 not in the game, 1 not a weapon", 1, true) ~= nil, logText:match("weapons:[^\n]*"))
check("log: the loadouts seen", logText:find("character records", 1, true) ~= nil and logText:find("one fixed weapon", 1, true) ~= nil,
    logText:match("loadouts:[^\n]*"))
check("log: what was applied", logText:find("loadouts carry modded weapons", 1, true) ~= nil, logText:match("applied:[^\n]*"))

-- ---------------------------------------------------------------- the menu (2026-12-13: main page, Advanced, Debug)
check("menu: the main page - switch, share, copied enemies under Compatibility, the advanced switch", handlers["Enemies use the weapon mods"] and handlers["Modded weapon share (%)"]
    and handlerPath["Copied enemies follow their original"] == "/enemyarsenal/copies" and handlers["Show advanced settings"])
check("menu: Advanced and Debug hidden by default", handlers["Weapons per loadout"] == nil and handlers["MaxTac"] == nil and handlers["Blades and blunt weapons"] == nil
    and handlers["Write arsenal_log.txt"] == nil)
handlers["Show advanced settings"](true)
check("menu: advanced on - per loadout, the four kinds, MaxTac and the log reachable", handlers["Weapons per loadout"] and handlers["Rifles, SMGs, shotguns"]
    and handlers["Precision and sniper rifles"] and handlers["Handguns and revolvers"] and handlers["Blades and blunt weapons"] and handlers["MaxTac"]
    and handlerPath["Write arsenal_log.txt"] == "/enemyarsenal/debug" and menu[#menu].path == "/enemyarsenal/debug")
handlers["Show advanced settings"](false)
check("menu: advanced off - taken away last first", table.concat(removed, ",") == "/enemyarsenal/debug,/enemyarsenal/advanced" and handlers["MaxTac"] == nil, table.concat(removed, ","))
handlers["Show advanced settings"](true)
check("menu: the advanced switch is saved", (readAll("config.json") or ""):find('"showAdvanced":true', 1, true) ~= nil, readAll("config.json"))

-- ---------------------------------------------------------------- the switches
handlers["Modded weapon share (%)"](50)
run(1.0)
local g2 = ours(gruntPool)
check("a new share does not pile up entries", #g2 == 2, #g2)
check("50 %: each entry weighs (1000 x 0.5) / (2 x 0.5) = 500", near(flats[g2[1] .. ".weight"], 500), flats[g2[1] .. ".weight"])

handlers["Weapons per loadout"](1)
run(1.0)
check("one weapon per loadout", #ours(gruntPool) == 1, #ours(gruntPool))

handlers["Blades and blunt weapons"](true)
run(1.0)
check("melee on: the thug gets a blade", weaponOf(ours(meleePool)[1] or "x") == "LFArsenal.W_Items_ModdedKatana",
    tostring(weaponOf(ours(meleePool)[1] or "x")))
handlers["Blades and blunt weapons"](false)
run(1.0)
check("melee off again: the blade is taken back out", #ours(meleePool) == 0, #ours(meleePool))

handlers["MaxTac"](true)
run(1.0)
check("MaxTac on: their pool takes modded weapons", #ours(maxtacPool) == 1, #ours(maxtacPool))
handlers["MaxTac"](false)
run(1.0)
check("MaxTac off again: back to their own gear", #ours(maxtacPool) == 0)

handlers["Enemies use the weapon mods"](false)
run(1.0)
check("switched off: nothing of ours is left in any loadout",
    #ours(gruntPool) == 0 and #ours(encPool) == 0 and #ours(sniperPool) == 0 and #ours(sidePool) == 0)
check("switched off: the vanilla entries are exactly as they were", #entriesOf(gruntPool) == 2, #entriesOf(gruntPool))
handlers["Enemies use the weapon mods"](true)
run(1.0)
check("switched on again: the weapons are back", #ours(gruntPool) == 1, #ours(gruntPool))

-- ---------------------------------------------------------------- (2026-12-06) copies of enemy records
local function listText(v) local o = {} for i, x in ipairs(v or {}) do o[i] = tostring(x) end return table.concat(o, " ") end
check("copies: the copy takes its original's rank", flats["Character.GR_grunt.rarity"] == "NPCRarity.Normal", flats["Character.GR_grunt.rarity"])
check("copies: the copy draws from its original's loadout", flats["Character.GR_grunt.primaryEquipment"] == "Character.grunt_inline0", flats["Character.GR_grunt.primaryEquipment"])
check("copies: the copy takes its original's abilities", listText(flats["Character.GR_grunt.abilities"]) == "Ability.ENC_Sandevistan Ability.CanDodge", listText(flats["Character.GR_grunt.abilities"]))
check("copies: tags merged - its own kept, the original's added", listText(flats["Character.GR_grunt.tags"]) == "Human GRModPuppet ENC_Tag", listText(flats["Character.GR_grunt.tags"]))
check("copies: a field the copying mod sets itself is left alone", flats["Character.R_sniper.rarity"] == "NPCRarity.Elite", flats["Character.R_sniper.rarity"])
local lt = readAll("arsenal_log.txt") or ""
check("copies: logged (2 found, 1 not installed, 1 took changes)", lt:find("copies: 2 enemy copies found (1 listed but not in the game), 1 took", 1, true) ~= nil, lt:match("copies:[^\n]*"))
handlers["Copied enemies follow their original"](false)
run(1.0)
check("copies off: put back as the copying mod made it", flats["Character.GR_grunt.rarity"] == "NPCRarity.Weak"
    and flats["Character.GR_grunt.primaryEquipment"] == "Character.GR_grunt_inline0" and listText(flats["Character.GR_grunt.tags"]) == "Human GRModPuppet",
    tostring(flats["Character.GR_grunt.rarity"]) .. " / " .. listText(flats["Character.GR_grunt.tags"]))
handlers["Copied enemies follow their original"](true)
run(1.0)
check("copies on again: following the original", flats["Character.GR_grunt.rarity"] == "NPCRarity.Normal")
check("copies: no TweakDB write inside pcall", writesInPcall == 0, writesInPcall)

-- ---------------------------------------------------------------- the same enemy is offered the same weapon again
local firstChoice = weaponOf(ours(gruntPool)[1])
os.remove("config.json")
ev = {}
print = function() end
dofile(MOD)
ev.onInit()
run(4.0)
print = realPrint
check("a new session offers that enemy the same weapon", weaponOf(ours(gruntPool)[1]) == firstChoice,
    tostring(firstChoice) .. " -> " .. tostring(weaponOf(ours(gruntPool)[1])))

-- ---------------------------------------------------------------- exclude.txt
local ex = io.open("exclude.txt", "w"); ex:write("# not for enemies\nItems.ModdedAR\nItems.ModdedSMG\n"); ex:close()
os.remove("config.json")
ev = {}
print = function() end
dofile(MOD)
ev.onInit()
run(4.0)
print = realPrint
local after = ours(gruntPool)
check("exclude.txt keeps a weapon out of enemy hands", #after == 0 or
    (weaponOf(after[1]) ~= "LFArsenal.W_Items_ModdedAR" and weaponOf(after[1]) ~= "LFArsenal.W_Items_ModdedSMG"),
    tostring(#after > 0 and weaponOf(after[1]) or "none"))

-- ---------------------------------------------------------------- the records the module needs must be in the yaml
local yaml = readAll(YAML) or ""
for _, n in ipairs({ "LFArsenal.Eq.Ranged.Base", "LFArsenal.Eq.Sniper.Base", "LFArsenal.Eq.Melee.Base",
                     "LFArsenal.Eq.Secondary.Base", "LFArsenal.EntryBase" }) do
    check("arsenal.yaml defines " .. n, yaml:find(n .. ":", 1, true) ~= nil)
end

io.write(string.format("\n%d passed, %d failed\n", passes, failures))
if failures > 0 then error("FAILED") end
