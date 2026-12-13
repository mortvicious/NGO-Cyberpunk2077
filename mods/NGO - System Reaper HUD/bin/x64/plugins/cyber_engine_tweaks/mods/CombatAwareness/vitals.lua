-- Vitals on the whole HUD (CombatAwareness, 2026-12-02).
--
-- The player: the whole HUD should tell how V is doing - "yellow flicking" when hurt, "red, strong glitching,
-- disappear-reappear" when health is low, more dynamic.
-- What: the HUD layer as a whole (the game's HUD, this mod's pieces and other mods' overlays - the same window the
-- "Hide everything" setting makes see-through) is tinted and flickered by V's health:
--   above "hurt"      nothing - the layer is left exactly as it is;
--   hurt (<= 50 %)    a warm amber cast that deepens as health falls, and every 0.8-1.8 s a short yellow flick
--                     (stronger tint, the layer dims for a moment);
--   critical (<= 25 %) red, and the HUD keeps glitching out: it drops away for a few frames and comes back, more
--                     often the lower health goes; between drops it shivers in brightness.
-- Health is read as numbers only (stat pools). Off in menus, scenes, photo mode and while "Hide everything" is on;
-- put back to plain on a CET reload and on shutdown. Settings: Combat Awareness -> Whole HUD.

local U = require("inkutil")
local vitals = {}

local AMBER = { 1.00, 0.78, 0.25 }
local RED = { 1.00, 0.18, 0.15 }
local st = { applied = false, op = -1, tint = nil, t = 0, nextFlick = 1.0, flickLeft = 0, nextDrop = 0.6, dropLeft = 0, hp = 1 }

local function mix(a, b, k)
    return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end

local function setLayer(vw, op, tint)
    op = math.floor(op * 20 + 0.5) / 20
    if st.op ~= op then st.op = op; pcall(function() vw:SetOpacity(op) end) end
    local key = string.format("%.2f|%.2f|%.2f", tint[1], tint[2], tint[3])
    if st.tint ~= key then st.tint = key; pcall(function() vw:SetTintColor(U.color(tint)) end) end
end

-- V's health 0..1 from the stat pools (numbers only)
local function health(player)
    local ok, v = pcall(function()
        local sp = Game.GetStatPoolsSystem()
        local id = player:GetEntityID()
        local cur = sp:GetStatPoolValue(id, gamedataStatPoolType.Health, false)
        local max = sp:GetStatPoolMaxPointValue(id, gamedataStatPoolType.Health)
        if type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return nil end
        return math.max(0, math.min(1, cur / max))
    end)
    return ok and v or nil
end

-- back to plain; keepOpacity = the layer's opacity belongs to someone else now ("Hide everything")
function vitals.restore(vw, keepOpacity)
    if not st.applied then return end
    st.applied = false
    if vw then
        pcall(function() vw:SetTintColor(U.color({ 1, 1, 1 })) end)
        if not keepOpacity then pcall(function() vw:SetOpacity(1.0) end) end
    end
    st.op, st.tint = -1, nil
end

-- every frame. active = the HUD may be touched (not hidden, not in a menu, "Hide everything" off)
function vitals.update(cfg, dt, vw, active, player)
    dt = dt or 0
    if not cfg.vitals or not active or not vw or not player then
        vitals.restore(vw, cfg.hudMode == 3)
        return
    end
    local hp = health(player)
    if hp == nil then return end
    st.hp = hp
    local warn = (cfg.vitalsWarn or 50) / 100
    local crit = math.min(warn - 0.01, (cfg.vitalsCrit or 25) / 100)
    if hp > warn or hp <= 0 then
        vitals.restore(vw, false)
        return
    end
    st.applied = true
    st.t = st.t + dt
    if hp > crit then
        -- hurt: amber cast, deeper as health falls, with short yellow flicks
        local k = (warn - hp) / math.max(0.01, warn - crit)              -- 0 at "hurt" .. 1 at "critical"
        local base = mix({ 1, 1, 1 }, AMBER, 0.20 + 0.30 * k)
        st.nextFlick = st.nextFlick - dt
        if st.flickLeft > 0 then
            st.flickLeft = st.flickLeft - dt
            setLayer(vw, 0.70 + 0.15 * math.random(), mix({ 1, 1, 1 }, AMBER, 0.85))
        else
            setLayer(vw, 1.0, base)
            if st.nextFlick <= 0 then
                st.flickLeft = 0.10 + math.random() * 0.15
                st.nextFlick = 1.8 - 1.0 * k + math.random() * 0.6
            end
        end
    else
        -- critical: red, the HUD keeps dropping away and coming back
        local k = math.max(0, math.min(1, (crit - hp) / math.max(0.01, crit)))   -- 0 at "critical" .. 1 near death
        local base = mix({ 1, 1, 1 }, RED, 0.60 + 0.30 * k)
        st.nextDrop = st.nextDrop - dt
        if st.dropLeft > 0 then
            st.dropLeft = st.dropLeft - dt
            setLayer(vw, math.random() < 0.25 and 0.25 or 0.0, RED)
        else
            setLayer(vw, 0.75 + 0.25 * math.random(), base)
            if st.nextDrop <= 0 then
                st.dropLeft = 0.05 + math.random() * (0.10 + 0.15 * k)
                st.nextDrop = (0.9 - 0.6 * k) * (0.4 + math.random() * 0.8)
            end
        end
    end
end

function vitals.state() return st end

return vitals
