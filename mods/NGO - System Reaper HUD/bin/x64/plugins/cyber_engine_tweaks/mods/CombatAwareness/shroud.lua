-- Optical camo for System Reaper: the "Shroud" (CombatAwareness).
--
-- Knows when V is cloaked, how much of the cloak is left and how it ended, and counts who was put down
-- from inside it. reaper.lua draws it; nothing here touches the screen.
--
-- Cloaked = V carries a status effect with one of the tags below. Every optical camo is built on the
-- game's own camo effect and so carries "CamoActiveOnPlayer": the stock cyberware, and the modded ones
-- (StealthRunner's Lurker and Stamina camos, NightCorp's Black Ops camo, the Blackwall suite's skin, ...).
-- The others are short cloaks from perks.
--   noticing it   the game says when any status effect comes onto V or leaves; then V is asked for the
--                 tags (a handful of calls). As a net under that - events can be missed - the same
--                 question every 3 s, and every 2 s while cloaked.
--   what is left  camos differ, so the cloak itself is asked, 10 times a second while it is on:
--                   on a clock (the stock one, the Blackwall skin): the effect's own seconds
--                   without one (Lurker, Stamina, Black Ops: they run until something stops them): the
--                   camo's charge pool - the bar the game itself shows - and, while that drains, the
--                   seconds it will last at that rate; "holding" while it does not drain
--   after         TORN (a clock cut short), DROPPED (let go with charge to spare) or SPENT; then the
--                 charge pool refilling (read 4 times a second) until READY
--   unseen        kills that tally.lua counted while it was on: this cloak's (the save's total is tally's)

local S = {}
local TAGS = { "CamoActiveOnPlayer", "PerfectCloak", "OpticalCamoSlideCoolPerk", "OpticalCamoGrapple" }
local st = { on = false, phase = nil, tag = nil, t0 = 0, kills = 0, readT = 0, syncT = 0, endT = 0, word = nil, charge = 0,
    dirty = true, heard = false, asked = nil, view = {},
    secs = nil, span = nil, pool = nil, rate = 0, rateT = 0, rateP = nil, timed = nil }
local log
S.clock = os.clock   -- real time: other cyberware slows the game's own clock

local names = {}
local function cname(tag)
    local n = names[tag]
    if n == nil then
        local ok, v = pcall(function() return CName.new(tag) end)
        n = ok and v or tag
        names[tag] = n
    end
    return n
end

-- the tag V is cloaked by, false when not cloaked, nil when the game could not be asked
local function cloakTag(player)
    local found, asked = false, false
    for _, tag in ipairs(TAGS) do
        local ok, yes = pcall(function() return StatusEffectSystem.ObjectHasStatusEffectWithTag(player, cname(tag)) end)
        if ok then
            asked = true
            if yes == true then found = tag; break end
        end
    end
    if not asked then return nil end
    return found
end

-- the cloak itself: seconds left on its own clock (nil when it has none), and its full length
local function readEffect(player, tag)
    local left, total
    -- Two numbers from the script (CombatAwareness.reds: EffectTimes), never the effect itself: an effect object
    -- kept in Lua past its own end crashed the game when Lua let go of it (2026-12-01 18:55).
    pcall(function()
        local t = LFCombatAwareness.EffectTimes(player, cname(tag))
        if type(t) == "table" then left, total = t[1], t[2] end
    end)
    if type(left) ~= "number" or left <= 0 or left > 3600 then return nil, nil end
    if type(total) ~= "number" or total < left or total > 3600 then total = nil end
    return left, total
end

local function readPool(player)
    local v
    pcall(function()
        v = Game.GetStatPoolsSystem():GetStatPoolValue(player:GetEntityID(), gamedataStatPoolType.OpticalCamoCharges, true)
    end)
    if type(v) ~= "number" then return nil end
    return math.max(0, math.min(1, v / 100))
end

local function begin(now, tag)
    if st.on then return end
    st.on, st.phase, st.tag, st.t0, st.kills = true, "on", tag, now, 0
    st.secs, st.span, st.pool, st.rate, st.rateT, st.rateP, st.timed = nil, nil, nil, 0, now, nil, nil
    st.readT, st.syncT = 0, now
end

local function finish(now)
    if not st.on then return end
    st.on = false
    if st.timed then
        st.word = (st.secs or 0) > 0.7 and "TORN" or "SPENT"
    else
        st.word = (st.pool or 0) > 0.12 and "DROPPED" or "SPENT"
    end
    if log then
        log(string.format("shroud: off after %.1f s (%s%s)", now - st.t0, st.word,
            st.kills > 0 and string.format(", %d unseen kill%s", st.kills, st.kills == 1 and "" or "s") or ""))
    end
    st.phase, st.endT, st.charge, st.readT = "after", now, st.pool or 0, 0
end

-- is V cloaked right now? start or end accordingly
local function sync(player, now)
    local tag = cloakTag(player)
    if tag == nil then
        if st.asked ~= false then
            st.asked = false
            if log then log("shroud: V's status effects can't be asked for here - optical camo will not be noticed") end
        end
        return
    end
    st.asked = true
    if tag and not st.on then begin(now, tag)
    elseif not tag and st.on then finish(now) end
end

-- ---------------------------------------------------------------- module
function S.install(logger)
    log = logger
    local function heard() st.dirty = true end
    local okA = pcall(function() ObserveAfter("PlayerPuppet", "OnStatusEffectApplied", heard) end)
    local okR = pcall(function() ObserveAfter("PlayerPuppet", "OnStatusEffectRemoved", heard) end)
    st.heard, st.dirty = okA and okR, true
    if log then
        log(st.heard and "shroud: listening for optical camo"
            or "shroud: the game's status-effect events can't be heard here; optical camo is looked for every second")
    end
end

function S.isOn() return st.on end

-- tally.lua counted a kill: was it from inside the shroud?
function S.kill()
    if not st.on then return false end
    st.kills = st.kills + 1
    return true
end

-- Call while System Reaper is up. Returns what to draw, or nil when there is nothing to draw:
--   { phase = "on" / "after" / "recharge" / "ready",
--     level = 0..1  what is left (of its clock, or of its charge; the charge while it refills),
--     secs          seconds left (on its clock, or at the rate its charge drains); nil while it holds,
--     timed, hold, low, word = "TORN" / "DROPPED" / "SPENT", kills }
function S.tick(player)
    local now = S.clock()
    -- something came onto V or left, or it is time to look anyway
    local every = st.on and 2 or (st.heard and 3 or 1)
    if st.dirty or now - st.syncT >= every or now < st.syncT then
        st.dirty, st.syncT = false, now
        sync(player, now)
    end
    if st.phase == nil then return nil end
    if st.phase == "on" then
        if now - st.readT >= 0.1 or now < st.readT then
            st.readT = now
            local left, total = readEffect(player, st.tag)
            local pool = readPool(player)
            if pool then st.pool = pool end
            if st.timed == nil then
                st.timed = left ~= nil
                if log then
                    log(string.format("shroud: on (%s, %s)", st.tag, st.timed and string.format("on a clock, %.1f s", left)
                        or string.format("no clock - runs on its charge, now %d%%", math.floor((st.pool or 1) * 100 + 0.5))))
                end
            end
            if left then
                st.timed = true
                st.span = math.max(st.span or 0, total or 0, left)
                st.secs = left
            elseif st.timed then
                st.secs = math.max(0, (st.secs or 0) - 0.1)     -- could not be read this once
            else
                -- how fast the charge drains, over the last half second and smoothed
                if st.rateP == nil then st.rateP, st.rateT = st.pool or 1, now end
                if now - st.rateT >= 0.5 then
                    local r = ((st.rateP or 0) - (st.pool or 0)) / (now - st.rateT)
                    st.rate = (st.rate > 0 and r > 0) and (st.rate * 0.6 + r * 0.4) or math.max(0, r)
                    st.rateP, st.rateT = st.pool or 0, now
                end
                st.secs = (st.rate > 0.002 and st.pool) and math.min(999, st.pool / st.rate) or nil
            end
        end
    elseif st.phase == "after" then
        if now - st.endT >= 1.4 or now < st.endT then st.phase, st.readT = "recharge", 0 end
    elseif st.phase == "recharge" then
        if now - st.readT >= 0.25 or now < st.readT then
            st.readT = now
            local f = readPool(player)
            if f == nil or now - st.endT > 240 then st.phase = nil
            elseif f >= 0.995 then st.phase, st.endT, st.charge = "ready", now, 1
            else st.charge = f end
        end
    elseif st.phase == "ready" then
        if now - st.endT >= 1.8 or now < st.endT then st.phase = nil end
    end
    if st.phase == nil then return nil end
    local v = st.view
    v.phase, v.kills, v.word, v.timed = st.phase, st.kills, st.word, st.timed == true
    if st.phase == "on" then
        if st.timed then
            v.secs, v.hold = st.secs, false
            v.level = (st.span and st.span > 0) and math.max(0, math.min(1, (st.secs or 0) / st.span)) or 1
            v.low = (st.secs or 0) <= 3
        else
            v.secs, v.hold = st.secs, st.secs == nil
            v.level = st.pool or 1
            v.low = (st.secs ~= nil and st.secs <= 3) or (st.pool or 1) <= 0.12
        end
    else
        v.secs, v.low, v.hold, v.level = nil, false, false, st.charge or 0
    end
    return v
end

-- another save is being loaded (or the mod starts again): forget, and look whether V is cloaked
function S.reset()
    st.on, st.phase, st.tag, st.kills, st.charge, st.word = false, nil, nil, 0, 0, nil
    st.secs, st.span, st.pool, st.rate, st.rateP, st.timed = nil, nil, nil, 0, nil, nil
    st.dirty, st.syncT, st.readT = true, 0, 0
end

return S
