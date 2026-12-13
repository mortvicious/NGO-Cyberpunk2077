-- Persistent kill tally for System Reaper (CombatAwareness).
--
-- Counts everyone V takes down (killed or knocked out; each NPC once) and keeps the numbers in the save
-- itself, as quest facts: "lf_reaper_kills" and "lf_reaper_kills_<Affiliation>". Every save has its own
-- count, and reloading after a death does not count anyone twice.
--
-- The first time a save is seen the counts start from They Will Remember's lifetime totals when that mod is
-- installed (KillCounts.m_totalKills - it has counted V's kills per faction since it was added): its 14
-- factions seed the per-faction counts, and their sum seeds the total. From then on this file counts on its
-- own, including everyone They Will Remember does not follow (Mox, Aldecaldos, NetWatch, the unaffiliated...).
--
-- Event driven: one small callback when an NPC goes down (ScriptedPuppet.RewardKiller), nothing per frame.

local tally = {}

local FACT, SEED = "lf_reaper_kills", "lf_reaper_seeded"
local UNSEEN = "lf_reaper_unseen"   -- of those, the ones made while V was cloaked (tally.cloaked says when)
-- They Will Remember: faction index (KillCounts.GetFactionIndex) -> gamedataAffiliation name
local TWR = { [0] = "Maelstrom", "TygerClaws", "Animals", "Scavengers", "Valentinos", "VoodooBoys", "SixthStreet",
    "Arasaka", "Militech", "KangTao", "TraumaTeam", "Wraiths", "Barghest", "NCPD" }

local st = { total = nil, by = {}, seen = {}, order = {}, seeded = nil, seedT = 10, tries = 0 }
local log

local function getFact(name)
    local ok, v = pcall(function() return Game.GetQuestsSystem():GetFactStr(name) end)
    return ok and tonumber(v) or 0
end

local function setFact(name, v)
    pcall(function() Game.GetQuestsSystem():SetFactStr(name, v) end)
end

local function load()
    st.total = getFact(FACT)
    st.by = {}
    st.seeded = getFact(SEED)   -- 0 never looked, 1 looked and found nothing to take over, 2 taken over
end

-- the NPC's affiliation as the game names it ("Arasaka", "Scavengers", ...); androids count with their gang
local function affiliation(npc)
    local name
    pcall(function()
        local t = TweakDB:GetRecord(npc:GetRecordID()):Affiliation():Type()
        name = t.value
        if type(name) ~= "string" or name == "" then name = tostring(t):match(":%s*([%w_]+)") end
    end)
    if type(name) ~= "string" or name == "" then return "Unaffiliated" end
    return (name:gsub("Android$", ""))
end

local function onKill(npc, killer)
    if killer == nil or not IsDefined(killer) or not killer:IsPlayer() then return end
    if st.total == nil then load() end
    -- a knocked-out NPC that is finished later reports twice: count each one once
    local id
    pcall(function() id = tostring(npc:GetEntityID().hash) end)
    if id then
        if st.seen[id] then return end
        st.seen[id] = true
        st.order[#st.order + 1] = id
        if #st.order > 128 then st.seen[table.remove(st.order, 1)] = nil end
    end
    local aff = affiliation(npc)
    local key = FACT .. "_" .. aff
    st.total = st.total + 1
    st.by[aff] = (st.by[aff] or getFact(key)) + 1
    setFact(FACT, st.total)
    setFact(key, st.by[aff])
    -- from inside the shroud? (init.lua points tally.cloaked at shroud.lua, which also counts this cloak's)
    local hidden = false
    if tally.cloaked then pcall(function() hidden = tally.cloaked() == true end) end
    if hidden then
        st.unseen = (st.unseen or getFact(UNSEEN)) + 1
        setFact(UNSEEN, st.unseen)
    end
end

-- They Will Remember's lifetime totals per faction, as a plain Lua list of 14 numbers, or nil and why not.
-- Read as a copy of its saved array (never indexed on the game's side, so an array that is not filled yet
-- can't be read out of range); its own getter is only used once the mod says it has finished starting up.
local function twrTotals()
    local kc
    pcall(function() kc = Game.GetScriptableSystemsContainer():Get("TheyWillRemember.Factions.KillCounts") end)
    if not kc then return nil, "They Will Remember's kill system was not found" end
    local arr
    pcall(function() arr = kc.m_totalKills end)
    if type(arr) == "table" and #arr >= 14 then return arr, "read from its saved totals" end
    local ready = false
    pcall(function() ready = Game.GetScriptableSystemsContainer():Get("TheyWillRemember.TheyWillRememberCore").m_ready == true end)
    if ready then
        local out = {}
        for i = 0, 13 do
            local ok, n = pcall(function() return kc:GetTotalKillsByIndex(i) end)
            out[i + 1] = ok and tonumber(n) or 0
        end
        return out, "read through its own counter"
    end
    return nil, string.format("They Will Remember's totals are not readable yet (%s, %d entries)", type(arr), type(arr) == "table" and #arr or 0)
end

-- Start from They Will Remember's totals. Only what it has on top of our own count is added, so doing this
-- twice, or after we have counted for a while, never counts anyone double (both count the same kills).
-- The save remembers how it went: fact 1 = nothing to take over yet, 2 = taken over.
local function seed()
    local arr, how = twrTotals()
    if not arr and st.tries < 3 and st.seeded == 0 then return end   -- other mods may still be starting: again in 10 s
    local added, used = 0, 0
    if arr then
        for i = 0, 13 do
            local n = tonumber(arr[i + 1]) or 0
            local key = FACT .. "_" .. TWR[i]
            local mine = st.by[TWR[i]] or getFact(key)
            if n > mine then
                added = added + (n - mine)
                setFact(key, n)
                st.by[TWR[i]] = n
                used = used + 1
            end
        end
        if added > 0 then
            st.total = st.total + added
            setFact(FACT, st.total)
        end
    end
    local was = st.seeded
    st.seeded = arr and 2 or 1
    setFact(SEED, st.seeded)
    if log and (was == 0 or arr) then
        log(string.format("kill tally: this save stands at %d (%s%s)", st.total, how or "",
            arr and string.format("; %d kills in %d factions taken over", added, used) or "; counting from here"))
    end
end

-- ---------------------------------------------------------------- module
function tally.install(logger)
    log = logger
    pcall(function()
        ObserveAfter("ScriptedPuppet", "RewardKiller", function(self, killer)
            pcall(onKill, self, killer)
        end)
    end)
end

-- call while a save is loaded and playing; dt in seconds. Looks for They Will Remember's totals 10 s in
-- (so other mods are up), a few times; a save that found nothing before is looked at once more each session.
function tally.tick(dt)
    if st.total == nil then load() end
    if st.seeded == 2 or st.tries >= 4 then return end
    if st.seeded == 1 and st.tries >= 1 then return end
    st.seedT = st.seedT - dt
    if st.seedT > 0 then return end
    st.seedT, st.tries = 10, st.tries + 1
    seed()
end

function tally.total()
    if st.total == nil then load() end
    return st.total
end

function tally.faction(name)
    if st.total == nil then load() end
    if st.by[name] == nil then st.by[name] = getFact(FACT .. "_" .. name) end
    return st.by[name]
end

-- how many of V's kills were made while cloaked (kept in the save, like the rest)
function tally.unseen()
    if st.unseen == nil then st.unseen = getFact(UNSEEN) end
    return st.unseen
end

-- another save is being loaded: forget what we read
function tally.reset()
    st.total, st.by, st.seen, st.order, st.seeded, st.seedT, st.tries = nil, {}, {}, {}, nil, 10, 0
    st.unseen = nil
end

return tally
