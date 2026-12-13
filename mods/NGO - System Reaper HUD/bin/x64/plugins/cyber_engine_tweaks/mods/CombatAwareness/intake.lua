-- INTAKE: what V just gained, written the way System Reaper writes (CombatAwareness).
--
-- The game shows items picked up, eddies and experience as its own pop-ups on the left (icon cards, a money
-- plate, progress bars). While System Reaper is up those are hidden (hudfit.lua, part "loot") and the same
-- information is printed as a few flat lines under LAST MARK instead:
--     >> INTAKE
--     + 1,250 E$
--     + UNITY  x2
--     + 85 STREET CRED
-- Nothing is polled: the game's own notification queue is listened to (ItemsNotificationQueue, the three
-- Push... calls it makes for itself), so exactly what it would have shown is what gets listed.
-- Like the game, nothing is printed in the middle of a fight; it appears, summed up, when the fight is over.
-- The same thing arriving again while its line is still up is added to that line.

local intake = {}

local SHOW, FADE, MAX = 6.0, 0.8, 6
local clock = os.clock or os.time
local list = {}          -- entries, oldest first: { key, kind, label, amount, count, t, rare }
local held = false       -- a fight is on: lines wait
local out = {}
local log

local function commas(n)
    local s = tostring(math.floor(math.abs(n) + 0.5))
    local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (r:gsub("^,", ""))
end

local function add(key, kind, label, amount, rare)
    local now = clock()
    for _, e in ipairs(list) do
        if e.key == key then
            e.amount, e.count, e.t = e.amount + amount, e.count + 1, now
            return
        end
    end
    list[#list + 1] = { key = key, kind = kind, label = label, amount = amount, count = 1, t = now, rare = rare }
    if #list > 24 then table.remove(list, 1) end
end

local function nameOf(cn)
    local s
    pcall(function() s = Game.NameToString(cn) end)
    if type(s) ~= "string" then pcall(function() s = cn.value end) end
    return type(s) == "string" and s or ""
end

-- the three calls the game's queue makes for itself
local function onItem(_, itemID, rarity)
    local rec = TweakDB:GetRecord(itemID.id)
    if not rec then return end
    local idName = ""
    pcall(function() idName = TDBID.ToStringDEBUG(itemID.id) end)
    if idName == "Items.money" then return end
    local skip = false
    pcall(function()
        for _, t in ipairs(rec:Tags()) do
            local n = nameOf(t)
            if n == "Shard" or n == "DontShowLooted" then skip = true end
        end
    end)
    if skip then return end
    local label
    pcall(function() label = Game.GetLocalizedTextByKey(rec:DisplayName()) end)
    if type(label) ~= "string" or label == "" then label = (idName:gsub("^Items%.", ""):gsub("_", " ")) end
    if label == "" then return end
    label = label:upper()
    if #label > 30 then label = label:sub(1, 29) .. "." end
    local q = nameOf(rarity)
    add("item:" .. label, "item", label, 1, q:find("Legendary") ~= nil or q:find("Iconic") ~= nil)
end

local function onMoney(_, diff)
    diff = tonumber(diff) or 0
    if diff ~= 0 then add("money", "money", "E$", diff, false) end
end

local function onXp(_, value, remaining, delta, theme, title)
    delta = tonumber(delta) or 0
    if delta <= 0 then return end
    local label
    pcall(function() label = Game.GetLocalizedText(title) end)
    if type(label) ~= "string" or label == "" then label = nameOf(theme) end
    label = (label ~= "" and label or "XP"):upper()
    add("xp:" .. label, "xp", label, delta, false)
end

local function textOf(e)
    if e.kind == "money" then return string.format("%s %s E$", e.amount >= 0 and "+" or "-", commas(e.amount)) end
    if e.kind == "xp" then return string.format("+ %s %s", commas(e.amount), e.label) end
    return "+ " .. e.label .. (e.count > 1 and ("  x" .. e.count) or "")
end

-- ---------------------------------------------------------------- module
function intake.install(logger)
    log = logger
    local function hook(method, fn)
        local ok = pcall(function()
            Observe("ItemsNotificationQueue", method, function(...)
                local okC, err = pcall(fn, ...)
                if not okC and log and not intake.failed then
                    intake.failed = true
                    log("intake: " .. method .. " could not be read: " .. tostring(err))
                end
            end)
        end)
        if not ok and log then log("intake: could not listen to ItemsNotificationQueue." .. method) end
    end
    hook("PushItemNotification", onItem)
    hook("PushCurrencyNotification", onMoney)
    hook("PushXPNotification", onXp)
end

-- What to print right now: up to 6 lines, oldest first, each { text, kind, rare, a = opacity }.
-- inCombat: hold everything back until the fight is over. Call a few times a second at most.
function intake.view(inCombat)
    local now = clock()
    if inCombat then
        held = true
    elseif held then
        held = false
        for _, e in ipairs(list) do e.t = now end   -- the fight is over: everything shows from now
    end
    for i = #list, 1, -1 do
        -- (held lines keep; a line whose time is up goes)
        if not held and now - list[i].t > SHOW + FADE then table.remove(list, i) end
    end
    for i = #out, 1, -1 do out[i] = nil end
    if held then return out end
    local first = math.max(1, #list - MAX + 1)
    for i = first, #list do
        local e = list[i]
        local age = now - e.t
        out[#out + 1] = { text = textOf(e), kind = e.kind, rare = e.rare, a = age > SHOW and math.max(0, 1 - (age - SHOW) / FADE) or 1 }
    end
    return out
end

function intake.reset()
    list, held = {}, false
end

-- for the offline test
function intake._clock(fn) clock = fn end

return intake
