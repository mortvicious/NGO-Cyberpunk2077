-- WIRE: another mod's big card, written the way System Reaper writes (CombatAwareness).
--
-- Stay Dead (Night City Nemesis) announces things with large art cards top centre: NEW NEMESIS, CAPTAIN
-- PROMOTED, POWER STRUGGLE, NEW GANG BOSS, FLATLINED, DOWN, and the name card of a nemesis who is back.
-- While System Reaper is up those cards are hidden (hudfit.lua, part "ncncards") and the same words are
-- printed as a few flat lines under the compass instead:
--     >> WIRE // FLATLINED
--     AKIRA SATO
--     HE WON'T BE REBUILT THIS TIME.
--     TYGER CLAWS / FORMER CAPTAIN  //  FINAL DEATH
-- Nothing is polled: the mod's own two "show a card" calls are listened to, so exactly what it would have
-- shown, when it would have shown it, is what gets printed. Its pacing (one card at a time, never in a
-- scene or a menu) is therefore kept as it is. One card at a time here too; more wait in line, six at most.
-- Nothing is listened to at all when the mod is not installed.

local wire = {}

local FADE, MAXQ = 0.6, 6
local clock = os.clock or os.time
local queue = {}        -- cards waiting, oldest first
local cur               -- the card being shown: { head, name, lines, meta, hot, hold, t }
local recent = {}       -- key -> time: the mod asks again when its own card could not be built
local out = { lines = {} }
local log
wire.accept = false     -- set by init.lua: System Reaper is up and the cards are being replaced
wire.onCard = nil       -- set by init.lua: called when a card was just built (hide it at once)

local function str(v)
    if type(v) == "string" then return v end
    if v == nil then return "" end
    local s
    pcall(function() s = tostring(v) end)
    return type(s) == "string" and s or ""
end

local function clean(s)
    s = str(s):gsub("[\r\n]+", " "):gsub("%s+", " ")
    return (s:gsub("^ ", ""):gsub(" $", ""))
end

-- break a sentence into at most `rows` lines of about `width` letters, at spaces
local function wrap(s, width, rows)
    local lines, line = {}, ""
    for word in s:gmatch("%S+") do
        if line == "" then
            line = word
        elseif #line + 1 + #word <= width then
            line = line .. " " .. word
        else
            lines[#lines + 1] = line
            line = word
            if #lines == rows then break end
        end
    end
    if #lines < rows and line ~= "" then
        lines[#lines + 1] = line
    elseif #lines == rows and line ~= "" then
        local last = lines[rows]
        if #last > width - 3 then last = last:sub(1, width - 3) end
        lines[rows] = last .. "..."
    end
    return lines
end

-- one card: header ("FLATLINED"), who it is about, what happened (a sentence), the small line under it
function wire.push(head, name, story, meta, hot)
    if not wire.accept then return false end
    head, name, story, meta = clean(head):upper(), clean(name), clean(story), clean(meta)
    if name == "" and story == "" then return false end
    local now = clock()
    local key = head .. "|" .. name .. "|" .. story
    for k, t in pairs(recent) do if now - t > 12 then recent[k] = nil end end
    if recent[key] then return false end
    recent[key] = now
    local chars = #name + #story + #meta
    queue[#queue + 1] = {
        head = head ~= "" and head or "NOTICE", name = name, lines = wrap(story, 62, 2), meta = meta,
        hot = hot == true, hold = math.max(4, math.min(10, 1.5 + chars / 20)),
    }
    while #queue > MAXQ do table.remove(queue, 1) end
    return true
end

local function header(kind, own)
    own = clean(own)
    if own ~= "" then return own end
    return (clean(kind):gsub("_", " "))
end

local function onPopup(_, d)
    if not d then return end
    local kind = str(d.kind)
    wire.push(header(kind, d.header), d.name, d.story, d.meta, kind == "flatlined" or kind == "down")
end

local function onNameCard(_, _, _, head, name, history, meta, red)
    wire.push(header("new_nemesis", head), name, history, meta, red == true)
end

function wire.install(logger)
    log = logger
    -- the mod's CET half is there when the mod is: without it nothing is asked of the game at all
    local okM, mod = pcall(GetMod, "NightCityNemesis")
    if not okM or mod == nil then return end
    local function hook(cls, method, fn)
        local ok = pcall(function()
            ObserveAfter(cls, method, function(...)
                local okC, err = pcall(fn, ...)
                if not okC and log and not wire.failed then
                    wire.failed = true
                    log("wire: " .. method .. " could not be read: " .. tostring(err))
                end
                if wire.accept and wire.onCard then pcall(wire.onCard) end
            end)
        end)
        if not ok and log then log("wire: could not listen to " .. cls .. "." .. method) end
    end
    hook("NightCityNemesis.NcnPopup", "Show", onPopup)
    hook("NightCityNemesis.NcnShowdown", "ShowCardText", onNameCard)
    if log then log("wire: listening to Stay Dead's cards") end
end

-- What to print right now: nil, or { head, name, lines = { .. }, meta, hot, a = opacity }.
-- Call a few times a second at most.
function wire.view()
    local now = clock()
    if cur then
        -- with more waiting, the one up makes way a little sooner
        local hold = (#queue > 0) and math.min(cur.hold, 4) or cur.hold
        if now - cur.t > hold + FADE then cur = nil end
    end
    if not cur and #queue > 0 then
        cur = table.remove(queue, 1)
        cur.t = now
    end
    if not cur then return nil end
    local age = now - cur.t
    local hold = (#queue > 0) and math.min(cur.hold, 4) or cur.hold
    out.head, out.name, out.lines, out.meta, out.hot = cur.head, cur.name, cur.lines, cur.meta, cur.hot
    out.a = age > hold and math.max(0, 1 - (age - hold) / FADE) or math.min(1, age / 0.2 + 0.2)
    return out
end

function wire.clear()
    queue, cur = {}, nil
end

function wire.reset()
    queue, cur, recent = {}, nil, {}
end

-- for the offline test
function wire._clock(fn) clock = fn end
wire._popup, wire._nameCard = onPopup, onNameCard

return wire
