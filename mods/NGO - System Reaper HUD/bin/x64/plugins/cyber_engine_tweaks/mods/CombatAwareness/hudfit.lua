-- HUD compatibility for System Reaper (CombatAwareness): other HUD parts make room for the design.
--
-- The game and a few mods put things exactly where System Reaper draws. While System Reaper is up, the
-- parts listed below are moved (some scaled) or hidden; they return to their own place when the design or
-- the bodycam is off, and on a CET reload. Nothing of the game or of another mod is edited: only the render
-- transform (offset / scale / opacity) of the finished widget is set, and the original is remembered.
--
-- Units. System Reaper draws on the HUD layer in screen pixels. The game's own HUD is laid out in 3840 x 2160
-- units and drawn under that layer at a scale (2/3 on a 2560 x 1440 screen: logged as "widget scale 0.667" on
-- 2026-11-30). The scale is read off the widgets above each part, so the numbers below, which are the
-- game's layout units from prototype_hud.inkhud, root.inkwidget and new_phone.inkwidget, come out right on
-- any screen.
--
-- What moves where:
--   call window, incoming-call popup   80 / 284 and 68 / 300, on the status block and LAST MARK
--                                       -> the "comms bay" under the status block (reaper.lua frames it and
--                                          slides LAST MARK below it)
--   Songbird's relic call              80 / 300 -> the comms bay
--   health bar + status-effect icons   80 / 110, the icons land on the sigil and the title -> lifted above them
--   loot, money and XP pop-ups         left edge, on LAST MARK -> hidden; reaper.lua prints INTAKE lines instead
--   quest pop-ups                      left edge, 100 above the middle, on LAST MARK -> under INTAKE, at 80 %
--   quest tracker                      under the minimap: stays; THE MARK starts below it (moved under the
--                                      enemy list only when THE MARK is slid up into it)
--   hotkey hints (phone, car, items)   bottom-left, on SECTOR / GPS -> at 70 % under those lines
--   weapon / ammo counter              bottom-right: left alone by default (Auto: left of the equipment panel)
--   QuickHack console text (mod)       36 / 150, on the status block -> under LAST MARK
--   Night City Nemesis cards (mod), Cyberbane threat bars (mod)   top centre, on the compass -> below it
-- The first time a game part is picked up, what sits above it is written to the log ("hud fit: quest is ...").
--
-- Cost: nothing per frame. Game widgets are picked up from their controllers' own events (or one listing of
-- the HUD's controllers after a CET reload); mod widgets by name on the HUD layer, looked for every 2 s.
-- Placement is re-checked 4 times a second, one read per part.
--
-- Per part, Settings -> Mods -> NGO - System Reaper HUD -> "Advanced - Other HUD parts": Auto / Leave / Hide.

local U = require("inkutil")
local fit = { comms = { kind = nil, w = 0, h = 0 } }

local PARTS, ORDER, BYCLASS = {}, {}, {}
local cur = {}            -- part key -> list of { w = widget, saved, key = last placement, ppu, left, top, ... }
local acc, dirty = 0, true
local scanT, scanTries, scanOk = 0, 0, nil
local findT = 0
local noted = {}
local log

local function note(s)
    if noted[s] or not log then return end
    noted[s] = true
    log("hud fit: " .. s)
end

-- A part:
--   key, label, tip      id, name and help text in the settings
--   hooks                { { class, method }, ... }: the controller's root widget is taken when one fires
--   classes              controller classes, to find already built ones among the HUD's controllers
--   up = { left, top }   move the ancestor that has this margin (a HUD slot) instead of the widget itself
--   find = { names }     mod widgets: children of the HUD layer with these names
--   inside = name        ... or children of the HUD-layer widget with this name, instead of the layer itself
--   multi = true         several widgets of this controller class can be up at once (one per message)
--   origin = { left, top }, to = function(b, cfg) -> x, y, scale
--                        put its top-left corner at x / y (b = System Reaper's layout, see reaper.lua);
--                        origin = where the game puts it, used when it can't be read from the widget
--                        (fixed = true: never read it from the widget, its slot is not anchored top-left)
--   rel = function(b, cfg, ppu) -> dx, dy, scale     or: move it by this much from its own place
--   box = { w, h, ox, oy }, comms = name             comms bay only: content size, content start, state name
--   hide = true          Auto hides it (nothing to move it to)
--   default              "auto" / "off" / "hide" when the user has not chosen (default auto)
local function def(p)
    PARTS[p.key] = p
    ORDER[#ORDER + 1] = p.key
    for _, c in ipairs(p.classes or {}) do BYCLASS[c] = p.key end
end

local function toBay(b, cfg) return b.x, b.y, cfg.callScale or 0.85 end

def({ key = "call", label = "Call window (holocall / audio call)", comms = "call",
    tip = "The game's call window sits top-left, on the status block and LAST MARK. Auto: into the comms bay under the status block.",
    box = { 515, 510, 0, 0 }, origin = { 80, 284 }, to = toBay,
    hooks = { { "HoloAudioCallLogicController", "OnInitialize" }, { "HoloAudioCallLogicController", "Show" } } })
def({ key = "ring", label = "Incoming call popup", comms = "ring",
    tip = "The ringing popup with the answer / reject keys. Auto: into the comms bay.",
    box = { 740, 280, 60, -30 }, origin = { 68, 300 }, to = toBay,
    hooks = { { "IncomingCallLogicController", "SetCallInfo" } } })
def({ key = "bird", label = "Songbird's relic call", comms = "bird",
    tip = "Phantom Liberty: Songbird's call plate. Auto: into the comms bay.",
    box = { 560, 200, 0, 0 }, origin = { 80, 300 }, to = toBay, classes = { "HudPhoneGameController" },
    hooks = { { "HudPhoneGameController", "SetPhoneFunction" } } })
def({ key = "status", label = "Health bar and status-effect icons",
    tip = "The game's top-left corner: health bar and the buff / cooldown icons under it. The icons land on the sigil and the title. Auto: lifted into the strip above the title.",
    classes = { "healthbarWidgetGameController", "inkCooldownGameController", "gameuiCooldownGameController" },
    -- the icons' row ends about 280 units down (110, the 50-unit bar, a 20 gap, 100-unit icons)
    rel = function(b, cfg, ppu) return 0, math.min(0, (b.top - 30) - 280 * ppu), 1 end,
    hooks = { { "healthbarWidgetGameController", "OnInitialize" }, { "healthbarWidgetGameController", "OnPlayerAttach" },
              { "inkCooldownGameController", "OnInitialize" } } })
def({ key = "loot", label = "Loot, money and XP pop-ups (Auto also turns on INTAKE lines)", hide = true,
    tip = "The game's own cards for items picked up, eddies and experience. Auto: hidden, and System Reaper prints the same things as its own INTAKE lines under LAST MARK. Leave: the game's cards stay and INTAKE is not printed.",
    classes = { "ItemsNotificationQueue" },
    hooks = { { "ItemsNotificationQueue", "OnPlayerAttach" }, { "ItemsNotificationQueue", "PushItemNotification" },
              { "ItemsNotificationQueue", "PushCurrencyNotification" }, { "ItemsNotificationQueue", "PushXPNotification" } } })
def({ key = "notes", label = "Quest pop-ups (new quest, track key, updates)",
    tip = "The game's left-hand quest pop-ups, which land on LAST MARK. They keep the game's look (the track key has to stay readable). Auto: under the INTAKE lines, in line with the left column and a little smaller.",
    classes = { "JournalNotificationQueue" },
    -- the game starts them 100 units above the middle of the left edge, 80 units in
    rel = function(b, cfg, ppu) return b.left - 80 * ppu, ((b.intakeBottom or b.lmBottom) + 14) - 980 * ppu, 0.8 end,
    hooks = { { "JournalNotificationQueue", "OnPlayerAttach" }, { "JournalNotificationQueue", "OnInitialize" } } })
def({ key = "quest", label = "Quest tracker",
    tip = "Sits under the minimap. THE MARK now starts below it, so Auto leaves it there; only if you slide THE MARK up into it does Auto move it under the enemy list.",
    classes = { "QuestTrackerGameController" },
    -- the game puts its top about 460 units down (80, the 450-unit minimap, its 30 / -100 margins) and it
    -- is some 210 units tall with a quest name and two or three objectives
    rel = function(b, cfg, ppu)
        if b.cardTop >= 670 * ppu then return 0, 0, 1 end
        return 0, (b.rosterBottom + 34) - 460 * ppu, 1
    end,
    hooks = { { "QuestTrackerGameController", "OnInitialize" }, { "QuestTrackerGameController", "UpdateTrackerData" } } })
def({ key = "hotkeys", label = "Hotkey hints (phone / car / items)",
    tip = "The bottom-left hotkey row, which lands on SECTOR / GPS. Auto: smaller, tucked under those lines.",
    classes = { "HotkeysWidgetController" },
    -- 930 x 300 units, its bottom edge 72 units above the screen's. At 70 % it fits under our bottom lines;
    -- where it doesn't, it goes above them at full size.
    rel = function(b, cfg, ppu)
        if b.IY - 12 >= 300 * ppu * 0.7 then return 0, 372 * ppu - b.IY + 8, 0.7 end
        return 0, 72 * ppu - b.IY - 4 * b.gap - 16, 1
    end,
    hooks = { { "HotkeysWidgetController", "OnInitialize" }, { "HotkeysWidgetController", "OnPlayerAttach" } } })
def({ key = "ammo", label = "Weapon and ammo counter", default = "off",
    tip = "The game's bottom-right weapon / ammo readout, next to the equipment panel. Left alone unless you choose otherwise: Auto moves it left of the panel, Hide removes it (the panel already shows magazine and reserve).",
    classes = { "WeaponRosterGameController" },
    rel = function(b) return -b.panelW * 0.62, 0, 1 end,
    hooks = { { "WeaponRosterGameController", "OnInitialize" }, { "WeaponRosterGameController", "OnPlayerAttach" } } })
def({ key = "qhstream", label = "QuickHack console text (mod)",
    tip = "QuickHack's scrolling console, top-left on the status block. Auto: under LAST MARK.",
    find = { "quickhack_stream" }, origin = { 36, 150 },
    to = function(b) return b.left, b.lmBottom + 26, 1 end })
def({ key = "sms", label = "Text message pop-up", comms = "sms", multi = true,
    tip = "The game's pop-up for a new text: also what Cyberbane (set to Phone) and Stay Dead text you with. It comes up left of centre, on LAST MARK and INTAKE. Auto: into the comms bay, like a call.",
    -- its slot is anchored to the middle of the left edge, 68 units in; what you see of the 1100 x 450
    -- item starts about 70 / 28 units inside it
    box = { 720, 290, 70, 28 }, origin = { 68, 1080 }, fixed = true, stack = true,
    -- a text can arrive during a call: then it sits under the call instead of on it
    to = function(b, cfg)
        local c = fit.comms
        local under = (c.kind and c.kind ~= "sms") and ((c.first or 0) + 16) or 0
        return b.x, b.y + under, cfg.callScale or 0.85
    end,
    hooks = { { "MessengerNotification", "SetNotificationData" } } })
def({ key = "ncn", label = "Stay Dead: where its HUD sits (mod)",
    tip = "Everything Stay Dead (Night City Nemesis) draws on the HUD, top centre on the compass: its strips, and its cards when they are left on. Auto: below the compass.",
    find = { "NcnHudRoot" }, rel = function(b) return 0, b.compassDrop, 1 end })
def({ key = "ncncards", label = "Stay Dead: big cards (mod; Auto also turns on WIRE lines)", hide = true, inside = "NcnHudRoot",
    tip = "NEW NEMESIS, FLATLINED, DOWN, promotions, and the name card of a nemesis who is back. Auto: the art cards are hidden and System Reaper prints the same words as its own WIRE lines under the compass. Leave: the mod's cards stay and WIRE is not printed.",
    find = { "NcnPopup", "NcnShowdownCard" } })
def({ key = "ncnboard", label = "Stay Dead: 'while you were out' board (mod)", hide = true, inside = "NcnHudRoot",
    tip = "The paged report on the left after a load, which lands on the status block. Auto: hidden; its heaviest stories still come as WIRE cards and all of it is on the Most Wanted site's STREET NEWS page. Leave: stays where the mod puts it.",
    find = { "NcnRecapBoard" } })
def({ key = "cyberbane", label = "Cyberbane hunt line and threat bars (mod)",
    tip = "The hunt line and the Rival / boss health rows while they hunt you, top centre on the compass. Auto: below the compass, and below a WIRE card while one is up.",
    find = { "cyberbaneThreatRow", "cyberbaneHuntStatus" },
    rel = function(b) return 0, b.compassDrop + 110 + (b.wireDrop or 0), 1 end })

-- ---------------------------------------------------------------- helpers
local function get(w, name)
    local v
    pcall(function() v = w[name](w) end)
    return v
end

local function xy(v, d)
    if v then return v.X or d or 0, v.Y or d or 0 end
    return d or 0, d or 0
end

local function parentOf(w)
    local p
    pcall(function() p = w:GetParentWidget() end)
    return U.valid(p) and p or nil
end

local function onScreen(w)
    local ok, v = pcall(function() return w:IsVisible() and w:GetOpacity() > 0.05 end)
    return ok and v == true
end

local function alive(e) return U.valid(e.w) and parentOf(e.w) ~= nil end

-- the widget itself or the nearest ancestor with this margin (a HUD slot)
local function climb(w, up)
    local q = w
    for _ = 1, 7 do
        local mg = get(q, "GetMargin")
        if mg and math.abs((mg.left or 0) - up[1]) < 0.5 and math.abs((mg.top or 0) - up[2]) < 0.5 then return q end
        q = parentOf(q)
        if not q then return nil end
    end
    return nil
end

-- What the widget looks like untouched, and the scale it is drawn with relative to System Reaper's own
-- widgets (the product of the scales on the widgets above it; normally 1).
local function measure(e, p)
    local s, q = 1, e.w
    for _ = 1, 16 do
        q = parentOf(q)
        if not q then break end
        local sc = get(q, "GetScale")
        if sc and sc.Y and sc.Y > 0.05 and sc.Y < 4 and math.abs(sc.Y - 1) > 0.001 then s = s * sc.Y end
    end
    e.ppu = s
    if p.origin then
        local left, top = p.origin[1], p.origin[2]
        local own = get(e.w, "GetMargin")
        local par = parentOf(e.w)
        local pm = par and get(par, "GetMargin")
        if p.fixed then -- as given
        elseif own and ((own.left or 0) ~= 0 or (own.top or 0) ~= 0) then left, top = own.left, own.top
        elseif pm and ((pm.left or 0) ~= 0 or (pm.top or 0) ~= 0) then left, top = pm.left, pm.top end
        e.left, e.top = left, top
    end
    local tx, ty = xy(get(e.w, "GetTranslation"))
    local sx, sy = xy(get(e.w, "GetScale"), 1)
    local px, py = xy(get(e.w, "GetRenderTransformPivot"), 0.5)
    e.saved = { tx, ty, sx, sy, px, py, get(e.w, "GetOpacity") or 1 }
end

local function apply(e, tx, ty, sx, sy, px, py, op)
    pcall(function()
        e.w:SetRenderTransformPivot(U.vec2(px, py))
        e.w:SetScale(U.vec2(sx, sy))
        e.w:SetTranslation(U.vec2(tx, ty))
        if op then e.w:SetOpacity(op) end
    end)
end

-- Telling widgets apart. Two Lua references to the same game widget don't compare equal, so every widget we
-- take over gets a number, and that number is written into the widget itself: its transform pivot becomes
-- (number / 100000, 0). The pivot is top-left for all practical purposes (the fraction moves a scaled
-- widget by a hundredth of a unit at most), and the game's own pivots (0.5 / 0.5) never look like one.
local STAMP = 0.00001
local serial = 0
local function newEntry(w)
    for _ = 1, 500 do
        serial = serial % 500 + 1
        local used = false
        for _, list in pairs(cur) do
            for _, e in ipairs(list) do if e.n == serial then used = true end end
        end
        if not used then break end
    end
    return { w = w, n = serial }
end

local function stampOf(w)
    local px, py = xy(get(w, "GetRenderTransformPivot"), 0.5)
    if math.abs(py) > 0.0000001 or px <= 0 or px > 0.0051 then return nil end
    return math.floor(px / STAMP + 0.5)
end

local function modeOf(cfg, p)
    local v = type(cfg.fit) == "table" and cfg.fit[p.key] or nil
    v = v or p.default or "auto"
    if v == "auto" and p.hide then v = "hide" end
    return v
end

-- put one widget of a part where it belongs right now (on = System Reaper is up)
local function place(p, e, on, cfg)
    local b = U.bay
    local mode = (on and b) and modeOf(cfg, p) or "off"
    if mode == "off" then
        if e.key then
            local s = e.saved
            apply(e, s[1], s[2], s[3], s[4], s[5], s[6], e.hid and s[7] or nil)
            e.key, e.hid = nil, nil
        end
        e.pw, e.ph = nil, nil
        return
    end
    if not e.saved then measure(e, p) end
    local s = e.saved
    local tx, ty, sc = s[1], s[2], 1
    if mode == "hide" then
        e.pw, e.ph = nil, nil   -- stays where it is, drawn fully transparent
    elseif p.to then
        local x, y, k = p.to(b, cfg)
        sc = k or 1
        local ox, oy = p.box and p.box[3] or 0, p.box and p.box[4] or 0
        tx = x / e.ppu - e.left - ox * sc
        ty = y / e.ppu - e.top - oy * sc
        if p.box then e.pw, e.ph = p.box[1] * sc * e.ppu, p.box[2] * sc * e.ppu end
    elseif p.rel then
        local dx, dy, k = p.rel(b, cfg, e.ppu)
        sc = k or 1
        tx, ty = s[1] + (dx or 0) / e.ppu, s[2] + (dy or 0) / e.ppu
    end
    local want = string.format("%s:%.1f:%.1f:%.3f", mode, tx, ty, sc)
    -- the game's own show / hide animations can put it back: look, and set it again when they did
    local cx, cy = xy(get(e.w, "GetTranslation"))
    local back = math.abs(cx - tx) > 0.6 or math.abs(cy - ty) > 0.6
    if mode == "hide" then back = (get(e.w, "GetOpacity") or 0) > 0.01 end
    if e.key ~= want or back then
        if mode == "hide" then
            pcall(function()
                e.w:SetRenderTransformPivot(U.vec2(e.n * STAMP, 0))
                e.w:SetOpacity(0)
            end)
            e.hid = true
        else
            apply(e, tx, ty, s[3] * sc, s[4] * sc, e.n * STAMP, 0, e.hid and s[7] or nil)
            e.hid = nil
        end
        if e.key ~= want and log then
            -- once per part and kind of move: the game rebuilds HUD parts all the time (vehicles, scenes,
            -- fights), and each rebuilt widget is placed again
            local line = string.format("hud fit: %s -> %s (moved %.0f / %.0f units, scale %.2f, widget scale %.3f)",
                p.key, mode, tx - s[1], ty - s[2], sc, e.ppu)
            p.logged = p.logged or {}
            if not p.logged[line] then
                p.logged[line] = true
                log(line)
            end
        end
        e.key = want
    end
end

-- for the log, once per part: what sits above a widget (class, name, margin, size, scale), nearest first.
-- This is how the real HUD tree is learnt without the game's editor.
local function chain(w)
    local out, q = {}, w
    for _ = 1, 9 do
        local cls, nm = "?", U.nameOf(q)
        pcall(function() cls = Game.NameToString(q:GetClassName()) end)
        local mg, sz, sc = get(q, "GetMargin"), get(q, "GetSize"), get(q, "GetScale")
        out[#out + 1] = string.format("%s '%s' m%.0f/%.0f %sx%s s%.2f", (cls:gsub("^ink", ""):gsub("Widget$", "")), nm,
            mg and mg.left or 0, mg and mg.top or 0, sz and string.format("%.0f", sz.X or 0) or "?",
            sz and string.format("%.0f", sz.Y or 0) or "?", sc and sc.Y or 1)
        q = parentOf(q)
        if not q then break end
    end
    return table.concat(out, " < ")
end

-- take a controller's widget for a part: one widget per controller class at a time
local function grab(key, ctrl, cls)
    local p = PARTS[key]
    pcall(function()
        local list = cur[key]
        if not list then list = {}; cur[key] = list end
        local w = ctrl:GetRootWidget()
        if not U.valid(w) then return end
        if p.multi then
            -- one widget per message, and more than one can be up: ours already carries its number, and
            -- one taken a moment ago and not placed yet is this same one being filled in
            local n = stampOf(w)
            for _, e in ipairs(list) do
                if (n and e.n == n) or (not e.key and e.cls == cls and alive(e)) then return end
            end
        else
            for _, e in ipairs(list) do
                if e.cls == cls and alive(e) then return end   -- the same widget again
            end
        end
        if p.up then
            w = climb(w, p.up)
            if not w then note(key .. ": its HUD slot was not found, left alone"); return end
        end
        local e = newEntry(w)
        e.cls = cls
        list[#list + 1] = e
        dirty = true
        local okC, txt = pcall(chain, w)
        if okC then note(key .. " is " .. txt) end
    end)
end

-- controllers that were built before we started watching (CET "Reload all mods"): one listing of the HUD's
-- controllers, tried a few times while something is still missing
local function scanControllers()
    local list
    pcall(function() list = Game.GetInkSystem():GetLayer("inkHUDLayer"):GetGameControllers() end)
    if type(list) ~= "table" then
        note("the HUD's controllers can't be listed here; game parts are picked up as they appear")
        scanOk = false
        return
    end
    scanOk = true
    for _, c in ipairs(list) do
        local cls
        pcall(function() cls = Game.NameToString(c:GetClassName()) end)
        local key = cls and BYCLASS[cls]
        if key then grab(key, c, cls) end
    end
end

-- has every controller class of every part been seen?
local function classesMissing()
    for cls, key in pairs(BYCLASS) do
        local found = false
        for _, e in ipairs(cur[key] or {}) do
            if e.cls == cls then found = true end
        end
        if not found then return true end
    end
    return false
end

-- mod widgets: children of the HUD layer, by name. Several can share a name, and they come and go; one we
-- already hold is recognised by its stamp.
local function scanNamed(cfg)
    local wanted, nested, any = {}, {}, false
    for _, key in ipairs(ORDER) do
        local p = PARTS[key]
        if p.find and modeOf(cfg, p) ~= "off" then
            local into = wanted
            if p.inside then
                nested[p.inside] = nested[p.inside] or {}
                into = nested[p.inside]
            end
            for _, n in ipairs(p.find) do into[n] = key; any = true end
        end
    end
    if not any then return end
    local vw
    pcall(function() vw = Game.GetInkSystem():GetLayer("inkHUDLayer"):GetVirtualWindow() end)
    if not U.valid(vw) then return end
    local function take(c, key)
        local list = cur[key]
        if not list then list = {}; cur[key] = list end
        local n = stampOf(c)
        if n then
            for _, e in ipairs(list) do
                if e.n == n then return end   -- ours already
            end
        end
        list[#list + 1] = newEntry(c)
        dirty = true
    end
    U.children(vw, function(c, nm)
        if wanted[nm] then take(c, wanted[nm]) end
        local inner = nested[nm]
        if inner then
            U.children(c, function(cc, cnm)
                if inner[cnm] then take(cc, inner[cnm]) end
            end)
        end
    end)
end

-- ---------------------------------------------------------------- module
function fit.parts()
    local out = {}
    for _, k in ipairs(ORDER) do out[#out + 1] = PARTS[k] end
    return out
end

-- look again on the next update; now = a mod widget was just built, look for it at once
function fit.touch(now)
    dirty = true
    if now then findT = 0 end
end

-- what the user (or the part's default) says about one part: "auto" / "off" / "hide"
function fit.mode(cfg, key)
    local p = PARTS[key]
    return p and modeOf(cfg, p) or "off"
end

function fit.install(logger)
    log = logger
    for _, key in ipairs(ORDER) do
        for _, h in ipairs(PARTS[key].hooks or {}) do
            local k, cls = key, h[1]
            pcall(function() ObserveAfter(cls, h[2], function(self) grab(k, self, cls) end) end)
        end
    end
end

-- reaperUp: the System Reaper design is on screen. fit.comms says what sits in the comms bay.
function fit.update(cfg, dt, reaperUp)
    acc = acc + dt
    if not dirty and acc < 0.25 then return end
    local step = acc
    acc, dirty = 0, false
    local on = reaperUp and cfg.fitOn ~= false
    if on then
        if scanOk ~= false and scanTries < 6 then
            scanT = scanT - step
            if scanT <= 0 then
                scanT, scanTries = 5, scanTries + 1
                if classesMissing() then scanControllers() end
            end
        end
        findT = findT - step
        if findT <= 0 then
            findT = 2
            pcall(scanNamed, cfg)
        end
    end
    local kind, pw, ph, more = nil, nil, nil, 0
    for _, key in ipairs(ORDER) do
        local list = cur[key]
        if list then
            local p = PARTS[key]
            for i = #list, 1, -1 do
                local e = list[i]
                if not alive(e) then
                    table.remove(list, i)
                else
                    local ok, err = pcall(place, p, e, on, cfg)
                    if not ok then note(key .. " failed: " .. tostring(err)) end
                    if on and p.comms and e.pw and onScreen(e.w) then
                        if not kind then
                            kind, pw, ph = p.comms, e.pw, e.ph
                        elseif p.stack and kind ~= p.comms then
                            -- under what is already in the bay: the bay is that much taller
                            more = math.max(more, e.ph + 16)
                            pw = math.max(pw, e.pw)
                        end
                    end
                    -- a mod widget we are not holding in place carries no stamp: forget it, the next look
                    -- on the HUD layer finds it again
                    -- (the same for a message pop-up we leave alone: the next message brings it back)
                    if (p.find or p.multi) and not e.key then table.remove(list, i) end
                end
            end
        end
    end
    local c = fit.comms
    c.kind, c.w, c.h, c.first = kind, pw or 0, (ph or 0) + more, ph or 0
end

-- a new session: every widget we knew is gone
function fit.reset()
    cur = {}
    fit.comms.kind = nil
    scanT, scanTries, findT, dirty = 0, 0, 0, true
end

-- CET shutdown / "Reload all mods": everything back where it was
function fit.shutdown()
    for key, list in pairs(cur) do
        for _, e in ipairs(list) do
            if U.valid(e.w) then pcall(place, PARTS[key], e, false, {}) end
        end
    end
    cur = {}
    fit.comms.kind = nil
end

return fit
