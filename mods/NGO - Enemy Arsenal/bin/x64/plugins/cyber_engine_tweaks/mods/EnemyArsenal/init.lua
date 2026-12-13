-- Enemy Arsenal (2026-12-03). Part of "Local Fixes - Game 2.5 compatibility".
--
-- The weapon packs add guns for V. Enemies never see them: an enemy draws its weapon from the loadout its character
-- record points at, and those loadouts only list vanilla weapons. This module appends the modded guns to the
-- loadouts enemies actually use - the ones Enemies of NC built as well as the vanilla ones, because it reads each
-- character record's loadout as it stands after every other mod has written (Enemies of NC re-points a hundred of
-- them, and more at runtime through its enemy variety).
--
-- What it does, once per game session (and again whenever a setting changes):
--   1. reads weapons.json (made by dev_tools\scan_modded_weapons.py from the TweakXL files installed in the game)
--      and asks the game for each weapon's type - a weapon whose mod is gone, or that is not a gun, is skipped;
--   2. makes a plain copy of each weapon that is not iconic (an enemy must not drop an iconic): the copy keeps the
--      weapon's own stats and appearance but rolls its quality like any other drop;
--   3. walks the character records, collects the loadout pools of ordinary human enemies (bosses, MaxTac and quest
--      characters left out unless asked), and appends its own entries to every pool whose weapons are of the same
--      kind - with a weight that gives the modded guns the share set below.
--
-- It never removes or replaces anything of the game's or of another mod's: its entries are additions, and they are
-- named LFArsenal.* so they can be taken back out (switch off, or lower the share).
--
-- Settings -> Mods -> NGO - Enemy Arsenal. Saved to config.json here. arsenal_log.txt here says what was found, what was
-- touched and what was skipped. exclude.txt (one weapon record per line) keeps a weapon out of enemy hands.
--
-- TweakDB writes are never made inside pcall (CET 1.38.1 drops them silently), so apply() is called straight from
-- onUpdate, like Boss Fights does.

local T = "[EnemyArsenal] "
local DEFAULTS = {
    on = true,
    share = 25,        -- % of an enemy's loadout roll that lands on a modded weapon
    perPool = 2,       -- how many different modded weapons one loadout offers
    guns = true,       -- rifles, SMGs, shotguns, LMGs
    snipers = true,    -- precision and sniper rifles
    sidearms = true,   -- handguns and revolvers
    melee = false,     -- blades and blunt weapons (their enemies are animated for a few vanilla weapons: off by default)
    maxtac = false,    -- MaxTac: off = they keep exactly the gear the mods gave them
    copies = true,     -- (2026-12-06) copied enemy records follow their original (copies.json)
    log = true,
    showAdvanced = false, -- (2026-12-13) the menu only: Advanced and Debug shown on the tab
}
local CONFIG, LOG, LIST, EXCLUDE = "config.json", "arsenal_log.txt", "weapons.json", "exclude.txt"
-- (2026-12-06 18:50) Copies of enemy records. Reinforcements (both parts), Law Enforcement Overhaul and Cyber Enemies add
-- enemies as TweakXL copies of a game record ($base). TweakXL makes them when the game loads, before the CET mods run, so
-- what Enemies of NC then writes on the game record by name - tier, brain, abilities, loadouts - never reaches the copy:
-- 585 street enemies fought with the game's own. Here each copy takes those fields from its original, except the ones
-- the copying mod sets itself; tags are merged. Before the weapons pass, so the copies share the loadouts it fills.
-- The list is copies.json, made by dev_tools\make_enemy_copies.py - run it again after a mod that adds enemies changes.
local COPIES = "copies.json"
local COPY_FIELDS = { "archetypeData", "rarity", "abilities", "primaryEquipment", "secondaryEquipment", "equipmentItems",
                      "statModifiers", "statModifierGroups" }
local START_AFTER = 3.0      -- seconds after the first frame: every other mod's load has run by then

-- our own records (arsenal.yaml) and the one namespace everything we make lives in
local P = "LFArsenal."
local ENTRY_BASE = P .. "EntryBase"
local ITEM_BASE = { ranged = P .. "Eq.Ranged.Base", sniper = P .. "Eq.Sniper.Base",
                    melee = P .. "Eq.Melee.Base", side = P .. "Eq.Secondary.Base" }

-- an item type as the game names it -> the kind of loadout it belongs in
local KIND = {
    Wea_AssaultRifle = "ranged", Wea_SubmachineGun = "ranged", Wea_Shotgun = "ranged", Wea_ShotgunDual = "ranged",
    Wea_LightMachineGun = "ranged", Wea_HeavyMachineGun = "ranged", Wea_Rifle = "ranged",
    Wea_PrecisionRifle = "sniper", Wea_SniperRifle = "sniper",
    Wea_Handgun = "side", Wea_Revolver = "side",
    Wea_Katana = "melee", Wea_Knife = "melee", Wea_LongBlade = "melee", Wea_ShortBlade = "melee",
    Wea_Machete = "melee", Wea_Sword = "melee", Wea_Axe = "melee", Wea_Hammer = "melee",
    Wea_OneHandedClub = "melee", Wea_TwoHandedClub = "melee", Wea_Chainsword = "melee",
}
-- the game hands an item type back as a record name, "ItemType.Wea_Handgun" (the tests once gave it bare, which hid
-- that every weapon was judged "not a weapon" in play, 2026-12-04): both spellings are accepted
local function kindOf(itemType)
    if itemType == nil then return nil end
    return KIND[(tostring(itemType):gsub("^ItemType%.", ""))]
end
local SWITCH = { ranged = "guns", sniper = "snipers", side = "sidearms", melee = "melee" }
-- Who is left out. A real boss has a fight written for it and an archetype of its own (oda, adamsmasher, sasquatch,
-- chimera, exo ...), so "humanoid only" leaves out every boss, drone, mech and turret in one test - the same rule
-- Enemy Tactics uses (Orders.reds, LFBossRule.OwnFight). Enemies of NC promotes gang leaders and quest officers to
-- rank Boss but leaves them humanoid: those are ordinary enemies and stay in. MaxTac has its own switch.

local cfg, state = {}, {}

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

local function safeName(record)
    return (record:gsub("[^A-Za-z0-9_]", "_"))
end

-- a steady number from a name, so the same kind of enemy is offered the same weapons every session
-- (no bit operators: CET's Lua is 5.1)
local function hash(s)
    local h = 5381
    for i = 1, #s do
        h = (h * 33 + s:byte(i)) % 4294967296
    end
    return h
end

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
    return table.concat({ tostring(cfg.on), tostring(cfg.share), tostring(cfg.perPool), tostring(cfg.guns),
        tostring(cfg.snipers), tostring(cfg.sidearms), tostring(cfg.melee), tostring(cfg.maxtac), tostring(cfg.copies) }, "|")
end

-- ---------------------------------------------------------------- copies of enemy records (2026-12-06)
local function sameFlat(a, b)
    if type(a) == "table" and type(b) == "table" then
        if #a ~= #b then return false end
        for i = 1, #a do
            if text(a[i]) ~= text(b[i]) then return false end
        end
        return true
    end
    return text(a) == text(b)
end

local function readCopies()
    local f = io.open(COPIES, "r")
    if not f then return nil, "copies.json not found - run dev_tools\\make_enemy_copies.py and deploy" end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if not ok or type(data) ~= "table" or type(data.copies) ~= "table" then return nil, "copies.json is not readable" end
    return data.copies
end

-- the original's tags the copy lacks, appended (the copying mods add a tag of their own to the original's list)
local function mergeTags(name, base, t)
    local mine, theirs = flat(name .. ".tags"), flat(base .. ".tags")
    if type(mine) ~= "table" or type(theirs) ~= "table" then return end
    local have, out, added = {}, {}, 0
    for i, v in ipairs(mine) do out[i] = v; have[text(v)] = true end
    for _, v in ipairs(theirs) do
        if not have[text(v)] then out[#out + 1] = v; have[text(v)] = true; added = added + 1 end
    end
    if added > 0 then
        local key = name .. ".tags"
        if state.copySaved[key] == nil then state.copySaved[key] = mine end
        TweakDB:SetFlat(key, out)
        t.writes = t.writes + 1
        t.field.tags = (t.field.tags or 0) + 1
    end
end

-- TweakDB writes: called from apply() (onUpdate), never inside pcall
local function syncCopies()
    local want = cfg.copies == true
    if state.copiesOn == want then return end
    state.copiesOn = want
    state.copySaved = state.copySaved or {}
    if not want then
        local n = 0
        for key, value in pairs(state.copySaved) do TweakDB:SetFlat(key, value); n = n + 1 end
        state.copySaved = {}
        log(string.format("copies: off - %d values put back as their mods made them (enemies spawned from now on)", n))
        return
    end
    local list, why = readCopies()
    if not list then log("copies: " .. why); return end
    local t = { copies = 0, gone = 0, synced = 0, writes = 0, own = 0, field = {}, sample = {} }
    for _, c in ipairs(list) do
        local name, base = c.name, c.base
        if type(name) == "string" and type(base) == "string" and exists(name) and exists(base) then
            t.copies = t.copies + 1
            local own, changed = {}, {}
            for _, k in ipairs(c.own or {}) do own[k] = true end
            for _, k in ipairs(COPY_FIELDS) do
                if own[k] then
                    t.own = t.own + 1
                else
                    local key = name .. "." .. k
                    local from, to = flat(base .. "." .. k), flat(key)
                    if from ~= nil and to ~= nil and not sameFlat(from, to) then
                        if state.copySaved[key] == nil then state.copySaved[key] = to end
                        TweakDB:SetFlat(key, from)
                        t.writes = t.writes + 1
                        t.field[k] = (t.field[k] or 0) + 1
                        changed[#changed + 1] = k
                    end
                end
            end
            mergeTags(name, base, t)
            if #changed > 0 then
                t.synced = t.synced + 1
                if #t.sample < 3 then t.sample[#t.sample + 1] = name .. " <- " .. base .. " (" .. table.concat(changed, ", ") .. ")" end
            end
        else
            t.gone = t.gone + 1
        end
    end
    local parts = {}
    for _, k in ipairs(COPY_FIELDS) do
        if t.field[k] then parts[#parts + 1] = k .. " " .. t.field[k] end
    end
    if t.field.tags then parts[#parts + 1] = "tags " .. t.field.tags end
    log(string.format("copies: %d enemy copies found (%d listed but not in the game), %d took their original's changes (%s), %d writes; fields the copying mod sets itself left alone: %d",
        t.copies, t.gone, t.synced, #parts > 0 and table.concat(parts, ", ") or "none", t.writes, t.own))
    for _, line in ipairs(t.sample) do log("copies: e.g. " .. line) end
end

-- ---------------------------------------------------------------- the weapons the mods added
local function readList()
    local f = io.open(LIST, "r")
    if not f then return nil, "weapons.json not found - run dev_tools\\scan_modded_weapons.py and deploy" end
    local ok, data = pcall(json.decode, f:read("*a"))
    f:close()
    if not ok or type(data) ~= "table" or type(data.weapons) ~= "table" then return nil, "weapons.json is not readable" end
    return data.weapons
end

local function readExcluded()
    local out = {}
    local f = io.open(EXCLUDE, "r")
    if not f then return out end
    for line in f:lines() do
        local name = line:gsub("%s+", "")
        if name ~= "" and name:sub(1, 1) ~= "#" then out[name] = true end
    end
    f:close()
    return out
end

-- a record name as the game wants it in a flat (the values read back are TweakDBIDs, so a new one is made the same way)
local function id(name)
    local ok, made = pcall(function() return TweakDBID.new(name) end)
    if ok and made ~= nil then return made end
    return name
end

-- everything the array held except the named entries, the values left as the game gave them
local function without(array, drop)
    local out = {}
    for _, v in ipairs(array or {}) do
        if not drop[text(v)] then out[#out + 1] = v end
    end
    return out
end

-- a copy of the weapon that an enemy may carry and drop: the same gun, without the iconic flags
-- (an enemy must not drop an iconic weapon - the game expects to hand those out once, by hand)
local function plainCopy(record)
    local copy = P .. "W_" .. safeName(record)
    if exists(copy) then return copy end
    if not TweakDB:CloneRecord(copy, record) then return nil end
    local groups, randomized = without(flat(copy .. ".statModifierGroups"), { ["Items.IconicQualityRandomization"] = true }), false
    for _, v in ipairs(groups) do
        if text(v) == "Items.QualityRandomization" then randomized = true end
    end
    if not randomized then groups[#groups + 1] = id("Items.QualityRandomization") end
    TweakDB:SetFlatNoUpdate(copy .. ".tags", without(flat(copy .. ".tags"), { IconicWeapon = true }))
    TweakDB:SetFlatNoUpdate(copy .. ".statModifiers", without(flat(copy .. ".statModifiers"), { ["Quality.IconicItem"] = true }))
    TweakDB:SetFlatNoUpdate(copy .. ".statModifierGroups", groups)
    TweakDB:SetFlatNoUpdate(copy .. ".quality", id("Quality.Random"))
    TweakDB:Update(copy)
    return copy
end

-- weapons.json -> { kind = { {record, copy, name}, ... } }, and a note of what was left out
local function buildCandidates()
    local listed, why = readList()
    if not listed then return nil, why end
    local excluded = readExcluded()
    local out, missing, notGun, skipped, count = { ranged = {}, sniper = {}, side = {}, melee = {} }, 0, 0, 0, 0
    for _, w in ipairs(listed) do
        local record = w.record
        if excluded[record] then
            skipped = skipped + 1
        elseif not exists(record) then
            missing = missing + 1
        else
            local kind = kindOf(flatText(record .. ".itemType"))
            if kind == nil then
                notGun = notGun + 1
            else
                local copy = plainCopy(record)
                if copy == nil then
                    notGun = notGun + 1
                else
                    local bucket = out[kind]
                    bucket[#bucket + 1] = { record = record, copy = copy }
                    count = count + 1
                end
            end
        end
    end
    for _, bucket in pairs(out) do
        table.sort(bucket, function(a, b) return a.record < b.record end)
    end
    state.note = string.format("weapons: %d listed, %d usable (%d guns, %d snipers, %d sidearms, %d melee); %d not in the game, %d not a weapon, %d excluded",
        #listed, count, #out.ranged, #out.sniper, #out.side, #out.melee, missing, notGun, skipped)
    return out
end

-- ---------------------------------------------------------------- the loadouts enemies use
-- One NPCEquipmentItem of a pool is our template: it carries the slot and the draw conditions the game expects for
-- that kind of weapon in that kind of loadout. Pools that share a template share our equipment records.
local function signature(template)
    local parts = { flatText(template .. ".equipSlot") or "-" }
    for _, key in ipairs({ ".equipCondition", ".unequipCondition" }) do
        local names = {}
        for _, v in ipairs(flat(template .. key) or {}) do names[#names + 1] = text(v) end
        table.sort(names)
        parts[#parts + 1] = table.concat(names, ",")
    end
    return table.concat(parts, "|")
end

local function equipmentRecord(weapon, kind, template, sig)
    state.sigs = state.sigs or {}
    state.items = state.items or {}
    local index = state.sigs[sig]
    if index == nil then
        index = (state.sigCount or 0) + 1
        state.sigCount, state.sigs[sig] = index, index
    end
    local name = P .. "I" .. index .. "_" .. safeName(weapon.record)
    if state.items[name] then return name end
    if not exists(name) then
        if not TweakDB:CloneRecord(name, ITEM_BASE[kind] or ITEM_BASE.ranged) then return nil end
    end
    TweakDB:SetFlatNoUpdate(name .. ".item", weapon.copy)
    local slot = flat(template .. ".equipSlot")
    if slot ~= nil then TweakDB:SetFlatNoUpdate(name .. ".equipSlot", slot) end
    for _, key in ipairs({ ".equipCondition", ".unequipCondition" }) do
        TweakDB:SetFlatNoUpdate(name .. key, flat(template .. key) or {})
    end
    TweakDB:Update(name)
    state.items[name] = true
    return name
end

-- what a pool holds: its entries (ours apart), the weight they add up to, the kind of weapon, a template item
local function readPool(pool)
    local entries = flat(pool .. ".pool")
    if type(entries) ~= "table" or #entries == 0 then return nil end
    local keep, weight, kinds, template, dual, had = {}, 0.0, {}, nil, false, false
    for _, e in ipairs(entries) do
        local name = text(e)
        if name:sub(1, #P) == P then
            had = true   -- one of ours from an earlier apply: left out, so a new share replaces the old one
        else
            keep[#keep + 1] = name
            weight = weight + (tonumber(flat(name .. ".weight")) or 1.0)
            local items = flat(name .. ".items")
            if type(items) == "table" then
                if #items > 1 then dual = true end
                local item = text(items[1])
                if item then
                    template = template or item
                    local kind = kindOf(flatText((flatText(item .. ".item") or "") .. ".itemType"))
                    if kind then kinds[kind] = (kinds[kind] or 0) + 1 end
                end
            end
        end
    end
    local best, votes = nil, 0
    for kind, n in pairs(kinds) do
        if n > votes then best, votes = kind, n end
    end
    return { keep = keep, weight = weight, kind = best, template = template, dual = dual, had = had }
end

-- every pool an ordinary human enemy draws from, as the records stand now (Enemies of NC's included)
local function discoverPools()
    local ok, records = pcall(function() return TweakDB:GetRecords("gamedataCharacter_Record") end)
    if not ok or type(records) ~= "table" then return nil, "the game did not list its character records" end
    local pools, order, seen, chars, left, groups, singles, maxtac = {}, {}, {}, 0, 0, 0, 0, 0
    for _, record in ipairs(records) do
        local name = nil
        local got, who = pcall(function() return record:GetID().value end)
        if got then name = who end
        if name then
            chars = chars + 1
            -- humanoid only: that leaves out every boss with a fight of its own, and the drones, mechs and turrets
            if (flatText(name .. ".archetypeName") or "humanoid") ~= "humanoid" then
                left = left + 1
            else
                local elite = (flatText(name .. ".rarity") or ""):gsub("^NPCRarity%.", "") == "MaxTac"
                for _, slot in ipairs({ ".primaryEquipment", ".secondaryEquipment" }) do
                    local group = flatText(name .. slot)
                    if group and group ~= "" and not seen[group] then
                        seen[group] = true
                        groups = groups + 1
                        local items = flat(group .. ".equipmentItems")
                        local holder = type(items) == "table" and text(items[1]) or nil
                        if holder == nil then
                            -- nothing to read
                        elseif flat(holder .. ".pool") ~= nil then
                            if pools[holder] == nil then
                                order[#order + 1] = holder
                                pools[holder] = elite
                                if elite then maxtac = maxtac + 1 end
                            elseif pools[holder] and not elite then
                                pools[holder] = false   -- ordinary enemies draw from it as well
                                maxtac = maxtac - 1
                            end
                        else
                            singles = singles + 1   -- one fixed weapon: nothing can be added to it
                        end
                    end
                end
            end
        end
    end
    state.seen = string.format("loadouts: %d character records, %d left out (a boss with its own fight, a drone or a mech), %d different loadouts, %d of them a pool we can add to (%d MaxTac's own), %d one fixed weapon",
        chars, left, groups, #order, maxtac, singles)
    return order, pools
end

-- ---------------------------------------------------------------- putting them in
local function pick(pool, bucket, many)
    local out, n = {}, #bucket
    if n == 0 then return out end
    local start = hash(pool) % n
    for i = 0, math.min(many, n) - 1 do
        out[#out + 1] = bucket[((start + i) % n) + 1]
    end
    return out
end

local function fill(pool, info, candidates, tally, elite)
    local share = math.max(0.0, math.min(0.9, (tonumber(cfg.share) or 0) / 100.0))
    local bucket = info.kind and candidates[info.kind] or nil
    local wanted = bucket ~= nil and #bucket > 0 and info.template ~= nil and not info.dual
        and SWITCH[info.kind] ~= nil and cfg[SWITCH[info.kind]] == true and share > 0
        and (cfg.maxtac or not elite)
    if info.dual then tally.dual = tally.dual + 1 end
    if not wanted then
        if info.had and #info.keep > 0 then
            TweakDB:SetFlat(pool .. ".pool", info.keep)   -- takes ours back out when a kind is switched off
            tally.cleaned = tally.cleaned + 1
        end
        tally.skipped = tally.skipped + 1
        return
    end
    local chosen = pick(pool, bucket, tonumber(cfg.perPool) or 1)
    local each = (info.weight * share) / (#chosen * (1.0 - share))
    local sig, entries = signature(info.template), {}
    for i = 1, #info.keep do entries[i] = info.keep[i] end
    for i, weapon in ipairs(chosen) do
        local item = equipmentRecord(weapon, info.kind, info.template, sig)
        if item then
            local entry = P .. "E_" .. safeName(pool) .. "_" .. i
            if exists(entry) or TweakDB:CloneRecord(entry, ENTRY_BASE) then
                TweakDB:SetFlatNoUpdate(entry .. ".items", { item })
                TweakDB:SetFlatNoUpdate(entry .. ".weight", each)
                TweakDB:SetFlatNoUpdate(entry .. ".minLevel", 0)
                TweakDB:Update(entry)
                entries[#entries + 1] = entry
                tally.entries = tally.entries + 1
            end
        end
    end
    TweakDB:SetFlat(pool .. ".pool", entries)
    tally.touched = tally.touched + 1
    tally.kinds[info.kind] = (tally.kinds[info.kind] or 0) + 1
    if tally.sample == nil then
        local names = {}
        for _, w in ipairs(chosen) do names[#names + 1] = w.record:gsub("^Items%.", "") end
        tally.sample = string.format("sample: %s (%s, weight %.1f) + %s at weight %.2f each",
            pool, info.kind, info.weight, table.concat(names, ", "), each)
    end
end

local function removeOurs(pools)
    local cleaned = 0
    for _, pool in ipairs(pools) do
        local info = readPool(pool)
        if info and info.had and #info.keep > 0 then
            TweakDB:SetFlat(pool .. ".pool", info.keep)
            cleaned = cleaned + 1
        end
    end
    return cleaned
end

local applied = nil

local function apply()
    local key = settingsKey()
    if key == applied then return end
    local started = os.clock()
    applied = key
    syncCopies()   -- (2026-12-06) before the pools are read: copies then point at their original's loadouts
    if state.pools == nil then
        local pools, elite = discoverPools()
        if pools == nil then
            log("not applied: " .. (elite or "no loadouts found"))
            return
        end
        state.pools, state.elite = pools, elite
        log(state.seen)
    end
    if not cfg.on then
        log(string.format("off: taken back out of %d loadouts", removeOurs(state.pools)))
        return
    end
    if state.candidates == nil then
        local candidates, why = buildCandidates()
        if candidates == nil then
            log("not applied: " .. (why or "no weapons"))
            return
        end
        state.candidates = candidates
        log(state.note)
    end
    local tally = { touched = 0, skipped = 0, dual = 0, entries = 0, cleaned = 0, kinds = {} }
    for _, pool in ipairs(state.pools) do
        local info = readPool(pool)
        if info then fill(pool, info, state.candidates, tally, state.elite[pool] == true) end
    end
    log(string.format("applied: %d loadouts carry modded weapons (%d guns, %d snipers, %d sidearms, %d melee), %d entries written, %d left as they were (%d dual-wield, %d cleared); share %d %%, %d per loadout; %.2f s",
        tally.touched, tally.kinds.ranged or 0, tally.kinds.sniper or 0, tally.kinds.side or 0, tally.kinds.melee or 0,
        tally.entries, tally.skipped, tally.dual, tally.cleaned, tonumber(cfg.share) or 0, tonumber(cfg.perPool) or 0,
        os.clock() - started))
    if tally.sample then log(tally.sample) end
end

-- ---------------------------------------------------------------- the menu
-- (2026-12-13, settings declutter) A short main page; "Show advanced settings" adds the Advanced subcategory and Debug at
-- the bottom of the tab (Native Settings' addSubcategory / removeSubcategory work while the tab is open).
local TAB = "/enemyarsenal"
local function set(k) return function(v) cfg[k] = v; saveConfig() end end

local function mainMenu(ns, path)
    ns.addSwitch(path, "Enemies use the weapon mods", "Appends the weapons your weapon mods add to the loadouts enemies draw from - the ones Enemies of NC builds as well as the vanilla ones. Off: the entries are taken back out at once; enemies carry what the mods gave them.", cfg.on, DEFAULTS.on, set("on"))
    ns.addRangeInt(path, "Modded weapon share (%)", "How much of each enemy loadout's weapon roll lands on a modded weapon. 25 = about one enemy in four carries one. Applies to enemies spawned after the change.", 0, 80, 5, cfg.share, DEFAULTS.share, set("share"))
end

local function compatMenu(ns, path)
    ns.addSwitch(path, "Copied enemies follow their original", "Reinforcements, Law Enforcement Overhaul and Cyber Enemies add enemies as copies of a game enemy, made before Enemies of NC writes its tiers, brains, abilities and loadouts - so they fought with the game's own. On: each copy takes those from its original (what the copying mod sets itself stays). Off: put back at once; enemies spawned from then on fight as the copying mod made them.", cfg.copies, DEFAULTS.copies, set("copies"))
end

local function advMenu(ns, path)
    ns.addRangeInt(path, "Weapons per loadout", "How many different modded weapons one kind of enemy may carry. The choice per enemy type stays the same from session to session.", 1, 5, 1, cfg.perPool, DEFAULTS.perPool, set("perPool"))
    ns.addSwitch(path, "Rifles, SMGs, shotguns", "Modded primary guns in enemy hands.", cfg.guns, DEFAULTS.guns, set("guns"))
    ns.addSwitch(path, "Precision and sniper rifles", "For the enemies that hold an angle at range.", cfg.snipers, DEFAULTS.snipers, set("snipers"))
    ns.addSwitch(path, "Handguns and revolvers", "Sidearms, and the enemies whose main weapon is a handgun.", cfg.sidearms, DEFAULTS.sidearms, set("sidearms"))
    ns.addSwitch(path, "Blades and blunt weapons", "Melee. Off by default: an enemy's melee animations are made for a few vanilla weapons, so a modded blade can look wrong.", cfg.melee, DEFAULTS.melee, set("melee"))
    ns.addSwitch(path, "MaxTac", "Who gets them: MaxTac too. Off: MaxTac keeps exactly the gear the mods gave it. Bosses with a fight of their own - Oda, Smasher, Sasquatch, the mechs and drones - are always left alone, however this is set; the gang leaders and quest officers Enemies of NC promotes to boss rank count as ordinary enemies and take modded weapons.", cfg.maxtac, DEFAULTS.maxtac, set("maxtac"))
end

local function debugMenu(ns, path)
    ns.addSwitch(path, "Write arsenal_log.txt", "What was found, what was touched and what was skipped (EnemyArsenal\\arsenal_log.txt).", cfg.log, DEFAULTS.log, set("log"))
end

local MENU_ADVANCED = {
    { "/advanced", "Advanced - Weapon kinds, MaxTac", advMenu },
    { "/debug", "Debug", debugMenu },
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
    if not ns.pathExists(TAB) then ns.addTab(TAB, "NGO - Enemy Arsenal") end
    local main = TAB .. "/main"
    if not ns.pathExists(main) then ns.addSubcategory(main, "Modded weapons in enemy hands") end
    mainMenu(ns, main)
    ns.addSwitch(main, "Show advanced settings", "Shows Advanced (weapons per loadout, which kinds of weapon, MaxTac) and Debug (the log) at the bottom of this tab. Off hides them again; the values stay as they are and enemies are armed the same either way.", cfg.showAdvanced, false,
        function(v) cfg.showAdvanced = v; saveConfig(); showAdvanced(v) end)
    local cp = TAB .. "/copies"
    if not ns.pathExists(cp) then ns.addSubcategory(cp, "Compatibility") end
    compatMenu(ns, cp)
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
