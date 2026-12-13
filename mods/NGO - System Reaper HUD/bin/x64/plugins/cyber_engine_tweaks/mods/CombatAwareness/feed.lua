-- Minimap "feed" + STREAM LIVE mover (CombatAwareness).
--
-- Minimap: in a vehicle it is a stable feed. On foot it only locks on after V has stood still for a
-- moment; while V moves it flickers out and shows bodycam-style link errors (CONNECTING..., SIGNAL
-- LOST, ERROR, BLOCKED...). One thing at a time (the player, 2026-12-02): the map OR the link readout, never both
-- over each other. While the link still holds after V starts moving, only the map shows (breaking up), with a small
-- note beside it - like "link established" - not written over it. The status readout is drawn
-- on the HUD layer where Preem Bodycam's STREAM LIVE block sits. Limited HUD's minimap module should be off.
--
-- STREAM LIVE mover: Preem Bodycam's top-right block (REC / STREAM LIVE, timer, trace) is shifted
-- left of the minimap (or hidden) while the minimap corner is in use. Preem Bodycam's files are
-- untouched - its widgets are found on the HUD layer by their text and anchor.

local U = require("inkutil")
local feed = {}

local LOST_MSGS = { "SIGNAL LOST", "DISCONNECTED", "CONNECTION LOST", "ERROR 0x%02X", "BLOCKED", "NO CARRIER", "UPLINK REFUSED" }

local mm = { root = nil }       -- the HUD minimap's root (compound) widget
local st = {
    status = nil, built = false, state = "live", stateT = 0, still = 0, lastPos = nil,
    msg = "", msgT = 0, flickT = 0, mapOp = -1, glitch = {},
}
local mover = { widgets = {}, findT = 0, applied = nil }

-- ---------------------------------------------------------------- minimap hook
function feed.install()
    pcall(function()
        Observe("MinimapContainerController", "OnInitialize", function(self)
            local ok, r = pcall(function() return self:GetRootCompoundWidget() end)
            if ok and r then
                mm.root = r; st.mapOp = -1
                if feed.log then feed.log("minimap hooked (MinimapContainerController.OnInitialize)") end
            end
        end)
    end)
    -- OnInitialize already ran before a CET "Reload all mods"; this one fires again on every load
    pcall(function()
        Observe("MinimapContainerController", "OnPlayerAttach", function(self)
            if U.valid(mm.root) then return end
            local ok, r = pcall(function() return self:GetRootCompoundWidget() end)
            if ok and r then
                mm.root = r; st.mapOp = -1
                if feed.log then feed.log("minimap hooked (MinimapContainerController.OnPlayerAttach)") end
            end
        end)
    end)
    pcall(function()
        Observe("MinimapContainerController", "OnUninitialize", function()
            mm.root = nil
        end)
    end)
end

-- ---------------------------------------------------------------- feed status (bodycam link readout)
-- Drawn on the HUD layer where Preem Bodycam's STREAM LIVE block sits (top-right, its own insets),
-- so it reads as part of the bodycam overlay; the STREAM LIVE block is moved / hidden meanwhile.
--   >> FEED 07 // V.NET UPLINK  [!]          header, dim
--   SIGNAL LOST                              big, state colour, RGB split + scramble while lost
--   ERR 0x3F  [|||||.......]                 code + reacquire progress (fills while you stand still)
--   HOLD STILL TO REACQUIRE  63%             hint, dim
local SEGS = 12
local AMBER = { 1.00, 0.72, 0.25 }
local SPLIT_R = { 1.00, 0.12, 0.30 }
local SPLIT_C = { 0.10, 0.90, 1.00 }
local SCRAMBLE = { "#", "/", "_", "0", "1", "%", "<", ">", "=", "+" }

local function hudParent()
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return nil end
    local vw = layer:GetVirtualWindow()
    return U.valid(vw) and vw or nil
end

local function buildStatus(cfg)
    local parent = hudParent()
    if not parent then return false end
    local pal = U.palette(cfg)
    local m = U.metrics(cfg)
    local s = m.s
    U.removeNamed(parent, "lfFeedStatus")   -- leftovers from a CET reload
    local c = U.canvas("lfFeedStatus", parent, inkEAnchor.Fill)
    U.show(c, false)
    st.status, st.parent = c, parent

    local TR = inkEAnchor.TopRight
    local x = -m.IX
    local B = math.floor(m.big * 1.9)
    local small = m.small
    local yHead = m.IY
    local yMain = yHead + math.floor(small * 1.35)
    local yBar = yMain + math.floor(B * 1.12)
    local ySub = yBar + math.floor(small * 1.1)
    st.x, st.yMain = x, yMain

    st.head = U.label("lf_feed_head", c, TR, small, pal.dim, 1, 0, "right")
    U.placeLabel(st.head, x, yHead)
    -- RGB split copies sit under the main text
    st.splitR = U.text("lf_feed_r", c, TR, B, SPLIT_R, 1, 0, "right")
    st.splitC = U.text("lf_feed_c", c, TR, B, SPLIT_C, 1, 0, "right")
    st.text = U.label("lf_feed_txt", c, TR, B, pal.main, 1, 0, "right")
    U.placeLabel(st.text, x, yMain)
    -- thin rule under the main line
    st.rule = U.rect("lf_feed_rule", c, TR, math.floor(B * 7.5), math.max(2, math.floor(3 * s)), pal.dim, 0.55, 1, 0)
    U.place(st.rule, x, yBar - math.floor(small * 0.35))
    -- reacquire bar (right end at the inset), error code left of it
    st.seg = {}
    local segW, segH, segGap = math.floor(18 * s), math.floor(small * 0.55), math.floor(5 * s)
    for i = 1, SEGS do
        local r = U.rect("lf_feed_s" .. i, c, TR, segW, segH, pal.faint, 0.5, 1, 0)
        -- segment 1 is the leftmost
        U.place(r, x - (SEGS - i) * (segW + segGap), yBar + math.floor(small * 0.25))
        st.seg[i] = r
    end
    st.code = U.label("lf_feed_code", c, TR, small, pal.dim, 1, 0, "right")
    U.placeLabel(st.code, x - SEGS * (segW + segGap) - math.floor(14 * s), yBar)
    st.sub = U.label("lf_feed_sub", c, TR, small, pal.dim, 1, 0, "right")
    U.placeLabel(st.sub, x, ySub)
    -- glitch slices across the block
    st.glitch = {}
    for i = 1, 7 do
        st.glitch[i] = U.rect("lf_feed_g" .. i, c, TR, math.floor(300 * s), math.max(2, math.floor(5 * s)), pal.main, 0.5, 1, 0)
        U.show(st.glitch[i], false)
    end
    st.blockH = ySub + small - yHead
    st.yHead = yHead
    st.pal, st.s, st.B, st.built = pal, s, B, true
    st.node = string.format("%02d", math.random(2, 19))

    -- "link established": the map is back on screen by then, so this is not written over it. Two small
    -- lines to the left of the minimap (which is about 350 px wide with its margin on a 1440-line screen).
    U.removeNamed(parent, "lfFeedOk")
    local okc = U.canvas("lfFeedOk", parent, inkEAnchor.Fill)
    U.show(okc, false)
    st.okc = okc
    local okX = -math.floor(350 * m.H / 1440) - math.floor(16 * s)
    local okSize = math.floor(small * 0.9)
    st.ok = U.label("lf_feed_ok", okc, TR, okSize, pal.main, 1, 0, "right")
    U.placeLabel(st.ok, okX, yHead)
    st.ok2 = U.label("lf_feed_ok2", okc, TR, math.floor(small * 0.75), pal.dim, 1, 0, "right")
    U.placeLabel(st.ok2, okX, yHead + math.floor(okSize * 1.25))
    return true
end

-- opacity of the map itself (only when the minimap widget was hooked)
local function setMapOpacity(a)
    if not U.valid(mm.root) then return end
    a = math.floor(a * 20 + 0.5) / 20
    if st.mapOp == a then return end
    st.mapOp = a
    U.children(mm.root, function(child) pcall(function() child:SetOpacity(a) end) end)
end

local function pickMsg()
    local m = LOST_MSGS[math.random(#LOST_MSGS)]
    if m:find("%%") then m = string.format(m, math.random(16, 255)) end
    st.msg = m
    st.err = string.format("ERR 0x%02X", math.random(16, 255))
end

local function setState(s)
    if st.state ~= s then st.state = s; st.stateT = 0; st.okNote = nil; st.lostMapA = nil; if s == "lost" then pickMsg() end end
end

local function scramble(text, n)
    local chars = {}
    for ch in text:gmatch(".") do chars[#chars + 1] = ch end
    for _ = 1, n do
        local i = math.random(#chars)
        if chars[i] ~= " " then chars[i] = SCRAMBLE[math.random(#SCRAMBLE)] end
    end
    return table.concat(chars)
end

local function setMain(text, color, alpha)
    U.setLabel(st.text, text)
    U.tintLabel(st.text, color)
    st.text.t:SetOpacity(alpha); st.text.sh:SetOpacity(0.75 * alpha)
    if st.splitLast ~= text then st.splitLast = text; st.splitR:SetText(text); st.splitC:SetText(text) end
end

local function setSplit(on, amount)
    U.show(st.splitR, on); U.show(st.splitC, on)
    if on then
        local d = amount * st.s
        U.place(st.splitR, st.x - d, st.yMain + (math.random() - 0.5) * 2 * st.s)
        U.place(st.splitC, st.x + d, st.yMain - (math.random() - 0.5) * 2 * st.s)
        st.splitR:SetOpacity(0.45); st.splitC:SetOpacity(0.45)
    end
end

local function setBar(frac, color)
    local lit = math.floor(SEGS * math.max(0, math.min(1, frac)) + 0.0001)
    if st.segTint == nil then st.segTint = {} end
    for i = 1, SEGS do
        local r = st.seg[i]
        local on = i <= lit
        local key = on and color or st.pal.faint
        if st.segTint[i] ~= key then st.segTint[i] = key; pcall(function() r:SetTintColor(U.color(key)) end) end
        r:SetOpacity(on and 0.95 or 0.35)
    end
end

local function hideGlitch()
    for _, g in ipairs(st.glitch) do U.show(g, false) end
end

-- returns true while the minimap corner is in use (map or feed status showing)
function feed.update(cfg, dt, player, inVehicle, hidden)
    if not cfg.feed then
        if st.mapOp ~= 1 then setMapOpacity(1) end
        if st.status and U.valid(st.status) then U.show(st.status, false) end
        if st.okc and U.valid(st.okc) then U.show(st.okc, false) end
        return not hidden
    end
    if not st.built or not U.valid(st.status) or not U.valid(st.okc) then
        if not buildStatus(cfg) then return false end
    end
    if hidden or not player then U.show(st.status, false); U.show(st.okc, false); return false end

    -- movement: horizontal speed from position change (turning the camera is fine)
    local p = player:GetWorldPosition()
    local speed = 0
    local grace = cfg.feedMoveGrace or 0     -- seconds the map keeps working, glitching, after V starts to move
    if st.lastPos and dt > 0 then
        local dx, dy = p.x - st.lastPos.x, p.y - st.lastPos.y
        speed = math.sqrt(dx * dx + dy * dy) / dt
    end
    st.lastPos = { x = p.x, y = p.y }
    st.stateT = st.stateT + dt

    if inVehicle then
        setState("live")
        st.still = cfg.feedStillTime
    elseif speed > 0.45 then
        st.still = 0
        -- the link does not drop the moment V moves: it holds for a few seconds, breaking up (feedMoveGrace)
        if st.state == "live" and grace > 0 then setState("fading")
        elseif st.state == "fading" then
            if st.stateT >= grace then setState("lost") end
        elseif st.state ~= "lost" then setState("lost") end
    else
        st.still = st.still + dt
        if st.state == "lost" and st.still >= cfg.feedStillTime then setState("live") end
        if st.state == "fading" then
            if st.stateT >= grace then setState("lost")
            elseif st.still >= 0.6 then setState("live"); st.stateT = 1.5 end   -- V stopped in time: the link holds, no "established" note
        end
    end

    st.flickT = st.flickT + dt
    local flickNow = st.flickT >= 0.06
    if flickNow then st.flickT = 0 end
    local pal = st.pal
    local head = ">> FEED " .. st.node .. " // V.NET UPLINK"

    if st.state ~= "live" and st.state ~= "fading" then U.show(st.okc, false) end
    if st.state == "live" then
        -- the map is showing again: the big readout goes, and "link established" is a small note beside
        -- the minimap for a second and a half (fading out), not something written across it
        setMapOpacity(1)
        U.show(st.status, false)
        local showOk = st.stateT < 1.5 and not inVehicle
        U.show(st.okc, showOk)
        if showOk then
            st.ok.t:SetOpacity(1)
            st.okc:SetOpacity(st.stateT < 1.0 and 1 or math.max(0, (1.5 - st.stateT) / 0.5))
            U.setLabel(st.ok, ">> LINK ESTABLISHED")
            U.setLabel(st.ok2, "FEED " .. st.node .. " ONLINE  //  SYNC OK")
        end
    elseif st.state == "connecting" then
        setMapOpacity(0)   -- one thing at a time: the readout only
        U.show(st.status, true); st.status:SetOpacity(1)
        U.setLabel(st.head, head)
        setMain("CONNECTING" .. string.rep(".", 1 + math.floor(st.stateT * 5) % 3), AMBER, 1)
        if flickNow then setSplit(math.random() < 0.3, 3) end
        U.setLabel(st.code, "HANDSHAKE"); U.tintLabel(st.code, AMBER)
        setBar(st.stateT / 0.8, AMBER)
        U.setLabel(st.sub, string.format("SYNCING %d%%", math.floor(math.min(1, st.stateT / 0.8) * 100)))
        hideGlitch()
    elseif st.state == "fading" then
        -- V is moving and the link is going: the map stays, tears more and more often, drops out for a frame now
        -- and then; the readout comes up over it as it goes
        local k = math.min(1, st.stateT / math.max(0.1, grace))      -- 0 -> 1: how far gone
        if flickNow then
            local r = math.random()
            if r < 0.06 + 0.30 * k then setMapOpacity(math.random() * 0.35)
            elseif r < 0.25 + 0.45 * k then setMapOpacity(0.45 + math.random() * 0.35)
            else setMapOpacity(1) end
        end
        -- (2026-12-02) only the map: the big readout no longer comes up over it; a small note beside it instead
        U.show(st.status, false)
        U.show(st.okc, true); st.okc:SetOpacity(1)
        local txt = ">> SIGNAL DEGRADING"
        if flickNow and math.random() < 0.15 + 0.35 * k then txt = scramble(txt, math.random(1, 2 + math.floor(3 * k))) end
        if flickNow or st.okNote ~= "fading" then U.setLabel(st.ok, txt) end
        st.okNote = "fading"
        U.setLabel(st.ok2, string.format("LINK HOLDS  %.1f s", math.max(0, grace - st.stateT)))
        st.ok.t:SetOpacity(0.55 + 0.45 * math.random())
    else -- lost
        -- one thing at a time: a frame shows the map (the hand-over, a rare ghost frame) or the readout, never both
        if flickNow or st.lostMapA == nil then
            if st.stateT < 0.5 then st.lostMapA = math.random() < 0.5 and (0.3 + math.random() * 0.5) or 0
            else st.lostMapA = (math.random() < 0.04) and 0.35 or 0 end   -- rare ghost frame
            setMapOpacity(st.lostMapA)
        end
        st.msgT = st.msgT + dt
        if st.msgT > 1.3 then st.msgT = 0; pickMsg() end
        U.show(st.status, st.lostMapA == 0); st.status:SetOpacity(1)
        local blink = math.floor(st.stateT * 2.5) % 2 == 0
        U.setLabel(st.head, head .. (blink and "  [!]" or ""))
        local reacq = (cfg.feedStillTime > 0) and (st.still / cfg.feedStillTime) or 0
        U.setLabel(st.code, st.err or "ERR"); U.tintLabel(st.code, pal.threat)
        if st.still > 0.05 then
            setBar(reacq, AMBER)
            U.setLabel(st.sub, string.format("REACQUIRING  %d%%", math.floor(math.min(1, reacq) * 100)))
        else
            if flickNow then setBar(math.random() * 0.2, pal.threat) end
            U.setLabel(st.sub, "HOLD STILL TO REACQUIRE")
        end
        if flickNow then
            local a = 0.6 + math.random() * 0.4
            local txt = st.msg
            if math.random() < 0.22 then txt = scramble(txt, math.random(1, 3)) end
            setMain(txt, pal.threat, a)
            setSplit(true, 3 + math.random() * 7)
            for _, g in ipairs(st.glitch) do
                local on = math.random() < 0.35
                U.show(g, on)
                if on then
                    U.size(g, math.floor((80 + math.random() * 460) * st.s), math.max(2, math.floor((2 + math.random() * 7) * st.s)))
                    U.place(g, st.x - math.random() * 260 * st.s, st.yHead + math.random() * st.blockH)
                    g:SetOpacity(0.25 + math.random() * 0.45)
                end
            end
        end
    end
    return true
end

function feed.reset()
    if U.valid(st.status) and U.valid(st.parent) then pcall(function() st.parent:RemoveChild(st.status) end) end
    if U.valid(st.okc) and U.valid(st.parent) then pcall(function() st.parent:RemoveChild(st.okc) end) end
    st.okc = nil
    if U.valid(mm.root) then pcall(function() U.children(mm.root, function(c) c:SetOpacity(1) end) end) end
    st.built, st.status, st.parent, st.mapOp, st.lastPos, st.segTint, st.splitLast = false, nil, nil, -1, nil, nil, nil
    U.resetCache()
end

-- ---------------------------------------------------------------- STREAM LIVE mover
-- Widget names can't be read reliably from CET, so the block is found by what it shows: the
-- inkText reading "STREAM LIVE" (or REC in the other designs) sits in Preem Bodycam's text canvas,
-- and every top-right anchored widget in that canvas is the block (label, shadow, dot, SIG, TRACE).
-- Found widgets are cached and only searched for again once they're gone (overlay rebuilt), so the
-- remembered original positions never pick up our own shift.
local function hudWindow()
    local layer = Game.GetInkSystem():GetLayer("inkHUDLayer")
    if layer == nil then return nil end
    local vw = layer:GetVirtualWindow()
    return U.valid(vw) and vw or nil
end

local function kids(p)
    local t = {}
    U.children(p, function(c) t[#t + 1] = c end)
    return t
end

local function className(w)
    local ok, n = pcall(function() return Game.NameToString(w:GetClassName()) end)
    return ok and n or ""
end

local function textOf(w)
    local cls = className(w)
    if cls ~= "inkTextWidget" and cls ~= "inkText" then return nil end
    local ok, s = pcall(function() return w:GetText() end)
    return ok and type(s) == "string" and s or nil
end

local function isRecText(t)
    if not t then return false end
    local u = t:upper()
    return u == "STREAM LIVE" or u:find("^%W*REC%f[%A]") ~= nil or u:find("^%W*LIVE%f[%A]") ~= nil
end

local function anchorInt(w)
    local ok, v = pcall(function() return EnumInt(w:GetAnchor()) end)
    if ok then return v end
    local ok2, s = pcall(function() return tostring(w:GetAnchor()) end)
    return ok2 and s or nil
end

-- Preem Bodycam's text canvas: exactly vw -> overlay root -> pbc_text -> label. Only that depth counts, so our
-- own overlays (vw -> lfCorpCam -> label, one level less) are never taken for it.
-- Returns the text canvas, its overlay root and the REC / STREAM LIVE label.
local function findRecParent(vw)
    for _, root in ipairs(kids(vw)) do
        if className(root) == "inkCanvasWidget" then
            for _, text in ipairs(kids(root)) do
                if className(text) == "inkCanvasWidget" then
                    for _, c in ipairs(kids(text)) do
                        if isRecText(textOf(c)) then return text, root, c end
                    end
                end
            end
        end
    end
    return nil
end

local function cacheValid()
    if #mover.widgets == 0 then return false end
    for _, e in ipairs(mover.widgets) do
        if not U.valid(e.w) then return false end
    end
    return true
end

local function findBodycamBlock()
    if cacheValid() then return end
    if #mover.widgets > 0 then mover.applied = nil end
    mover.widgets = {}
    mover.how = "no HUD window"
    local vw = hudWindow()
    if not vw then return end
    local parent, root = findRecParent(vw)
    mover.text, mover.root, mover.textHidden = parent, root, nil
    if not parent then mover.how = "no STREAM LIVE text on the HUD layer (bodycam overlay not built yet?)"; return end
    local want
    pcall(function() want = EnumInt(inkEAnchor.TopRight) end)
    if want == nil then pcall(function() want = tostring(inkEAnchor.TopRight) end) end
    local texts = {}
    for _, c in ipairs(kids(parent)) do
        if anchorInt(c) == want then
            local ok, t = pcall(function() return c:GetTranslation() end)
            local okO, op = pcall(function() return c:GetOpacity() end)
            mover.widgets[#mover.widgets + 1] = { w = c, x = ok and t and t.X or 0, y = ok and t and t.Y or 0, op = okO and op or 1 }
            local s = textOf(c)
            if s then texts[#texts + 1] = s end
        end
    end
    if #mover.widgets > 0 then mover.applied = nil end
    -- which design and where its text sits (Sensor Crop moves the insets inwards)
    local all, minX, minY = {}, nil, nil
    for _, c in ipairs(kids(parent)) do
        local t = textOf(c)
        if t then all[t:upper()] = true end
    end
    for _, b in ipairs(mover.widgets) do
        local t = textOf(b.w)
        if t then
            if isRecText(t) and (minX == nil or b.x < minX) then minX = b.x end
            if minY == nil or b.y < minY then minY = b.y end
        end
    end
    local style = "ncpd"
    if all["STREAM LIVE"] then style = "net"
    elseif all["LIVE  TAC-NET"] or all["MAX-TAC // PSYCHO SQUAD"] then style = "maxtac"
    elseif all["TRAUMA TEAM INTERNATIONAL"] then style = "tt"
    elseif all["SENTINEL C3"] then style = "civ" end
    local IX = minX and math.floor(-minX + 0.5) or 150
    local IY = minY and math.floor(minY + 0.5) or 170
    local bc = U.bodycam
    if bc.style ~= style or bc.IX ~= IX or bc.IY ~= IY then
        bc.style, bc.IX, bc.IY = style, IX, IY
        feed.layoutChanged = true
        if feed.log then feed.log(string.format("bodycam design %s, insets %d / %d", style, IX, IY)) end
    end
    mover.how = "found " .. #mover.widgets .. " widgets (" .. table.concat(texts, " / ") .. ")"
end

-- log the mover's lookup result (and the HUD tree) whenever it changes, so it can be read from the trace
local logFn, lastHow = nil, nil
function feed.setLogger(fn) logFn = fn; feed.log = fn end
local function logIfChanged()
    if not logFn or mover.how == lastHow then return end
    lastHow = mover.how
    logFn("STREAM LIVE mover: " .. tostring(mover.how))
    local ok, tree = pcall(feed.debugTree)
    if ok and tree then for _, l in ipairs(tree) do logFn("  " .. l:sub(1, 600)) end end
end

local function describe(w)
    local cls = "?"
    pcall(function() cls = Game.NameToString(w:GetClassName()) end)
    local n = 0
    pcall(function() n = w:GetNumChildren() end)
    local t = textOf(w)
    return cls .. (n > 0 and ("[" .. n .. "]") or "") .. (t and (' "' .. t:sub(1, 24) .. '"') or "")
end

-- for the status report: what the HUD layer holds and what the mover found
function feed.debugTree()
    local out = {}
    local vw = hudWindow()
    if not vw then return { "HUD window: not found" } end
    local top = {}
    for _, c in ipairs(kids(vw)) do top[#top + 1] = describe(c) end
    out[#out + 1] = "HUD layer children (" .. #top .. "): " .. table.concat(top, ", ")
    out[#out + 1] = "STREAM LIVE mover: " .. tostring(mover.how) .. ", applied " .. tostring(mover.applied)
    out[#out + 1] = "minimap root: " .. tostring(U.valid(mm.root)) .. ", feed state " .. tostring(st.state)
    return out
end

-- mode: "move" (left of the minimap), "hide", "off". cornerBusy: minimap corner in use.
-- Every 2 s: is the overlay we hold still the one on screen? A rebuilt one shows up fresh - not hidden although a
-- custom design hides it, or not shifted / hidden although the STREAM LIVE mover moved it. Then drop the cache.
local function staleCheck()
    if #mover.widgets == 0 then return end
    local vw = hudWindow()
    if not vw then return end
    local text, _, rec = findRecParent(vw)
    if not text then return end
    local stale = false
    if mover.textHidden == true then
        local ok, op = pcall(function() return text:GetOpacity() end)
        if ok and op and op > 0.01 then stale = true end
    end
    if not stale and rec and mover.lastWant and mover.lastWant ~= "none" then
        local ok, tr = pcall(function() return rec:GetTranslation() end)
        local okO, op = pcall(function() return rec:GetOpacity() end)
        local recBase
        for _, b in ipairs(mover.widgets) do
            if isRecText(textOf(b.w)) then recBase = recBase or b end
        end
        if mover.lastWant == "move" and ok and tr and recBase and math.abs(tr.X - recBase.x) < 0.5 and (mover.trDx or 0) ~= 0 then stale = true end
        if mover.lastWant == "hide" and okO and op and op > 0.01 then stale = true end
    end
    if stale then
        mover.widgets, mover.applied, mover.textHidden = {}, nil, nil
        if logFn then logFn("bodycam overlay was rebuilt: picked up the new one") end
    end
end

function feed.updateMover(cfg, dt, cornerBusy)
    mover.findT = mover.findT - dt
    mover.staleT = (mover.staleT or 2) - dt
    if mover.staleT <= 0 then mover.staleT = 2; pcall(staleCheck) end
    if mover.findT <= 0 then mover.findT = 1.0; findBodycamBlock(); logIfChanged() end
    local mode = cfg.streamLive or "move"
    local want = (mode ~= "off" and cornerBusy) and mode or "none"
    mover.trDx = (want == "move") and -math.floor(cfg.streamLiveShift or 700) or 0
    mover.trHidden = want == "hide"
    mover.lastWant = want
    local key = want .. ":" .. tostring(cfg.streamLiveShift) .. ":" .. #mover.widgets
    if mover.applied == key then return end
    mover.applied = key
    if feed.log and #mover.widgets > 0 then feed.log("STREAM LIVE mover applied: " .. key) end
    local dx = -math.floor(cfg.streamLiveShift or 700)   -- HUD units, same raw pixels Preem Bodycam places it with
    for _, b in ipairs(mover.widgets) do
        local w = b.w
        if U.valid(w) then
            pcall(function()
                if want == "move" then
                    w:SetTranslation(U.vec2(b.x + dx, b.y)); w:SetOpacity(b.op)
                elseif want == "hide" then
                    w:SetTranslation(U.vec2(b.x, b.y)); w:SetOpacity(0)
                else
                    w:SetTranslation(U.vec2(b.x, b.y)); w:SetOpacity(b.op)
                end
            end)
        end
    end
end

-- where the top-right block sits now (corp designs follow it): x offset, hidden
function feed.topRight() return mover.trDx or 0, mover.trHidden == true end

-- Preem Bodycam's text canvas and its corner brackets on / off (a corp design replaces them).
-- Brackets: the canvas in its overlay root holding exactly 8 rectangles.
function feed.setPreemText(visible)
    if not U.valid(mover.text) then return end
    if mover.textHidden == (not visible) then return end
    if mover.textOp == nil or mover.textHidden == nil then
        local ok, op = pcall(function() return mover.text:GetOpacity() end)
        mover.textOp = (ok and op and op > 0) and op or (mover.textOp or 1)
    end
    mover.textHidden = not visible
    pcall(function() mover.text:SetOpacity(visible and mover.textOp or 0) end)
    if U.valid(mover.root) then
        for _, c in ipairs(kids(mover.root)) do
            local n = 0
            pcall(function() n = c:GetNumChildren() end)
            if n == 8 and className(c) == "inkCanvasWidget" then
                local allRects = true
                for _, k in ipairs(kids(c)) do if className(k) ~= "inkRectangleWidget" then allRects = false end end
                if allRects then pcall(function() c:SetOpacity(visible and 1 or 0) end) end
            end
        end
    end
end

-- ---------------------------------------------------------------- the minimap's own time and place
-- Under the minimap the game writes the time and where V is in its HUD blue - an HDR colour, so it glows.
-- While System Reaper is up the two are re-lettered to match it: bone for the place, ash for the time,
-- Rajdhani Medium, capitals. The words, and where they sit, stay the game's own. The game puts its own
-- colour back when it restyles the minimap, so they are looked at four times a second (three reads);
-- everything goes back as it was when the design goes.
local PLACE, CLOCK = U.REAPER.bone, U.REAPER.ash   -- System Reaper's BONE and ASH, in whichever palette is set
local dress = { on = false, t = 1, items = nil, root = nil }

local function below(w, ...)   -- a widget some levels down, by the names on the way
    for _, n in ipairs({ ... }) do
        if not U.valid(w) then return nil end
        w = U.child(w, n)
    end
    return U.valid(w) and w or nil
end

local function dressItems()
    if dress.items and dress.root == mm.root and U.valid(dress.items[1].w) then return dress.items end
    dress.items, dress.root = nil, nil
    if not U.valid(mm.root) then return nil end
    local items = {}
    local function add(w, color)
        if not w then return end
        local it = { w = w, c = color }
        pcall(function() it.tint = w:GetTintColor() end)
        pcall(function() it.style = w:GetFontStyle() end)
        pcall(function() it.case = w:GetLetterCase() end)
        items[#items + 1] = it
    end
    add(below(mm.root, "location", "locationText"), PLACE)
    add(below(mm.root, "location", "timeAndSMS", "timeText"), CLOCK)
    add(below(mm.root, "location", "timeAndSMS", "timeNoConnectionText"), CLOCK)
    if #items == 0 then
        if feed.log and not dress.noted then dress.noted = true; feed.log("minimap time / place: not found under the minimap, left as they are") end
        return nil
    end
    if feed.log and not dress.noted then dress.noted = true; feed.log("minimap time / place: " .. #items .. " texts re-lettered for System Reaper") end
    dress.items, dress.root = items, mm.root
    return items
end

local function undress()
    for _, it in ipairs(dress.items or {}) do
        if U.valid(it.w) and it.done then
            pcall(function() if it.tint then it.w:SetTintColor(it.tint) end end)
            pcall(function() if it.style then it.w:SetFontStyle(it.style) end end)
            pcall(function() if it.case then it.w:SetLetterCase(it.case) end end)
        end
    end
    dress.items, dress.root, dress.on = nil, nil, false
end

-- on: System Reaper is up (and the setting allows it)
function feed.dress(on, dt)
    if not on then
        if dress.on then undress() end
        return
    end
    dress.t = dress.t + dt
    if dress.t < 0.25 then return end
    dress.t = 0
    local items = dressItems()
    if not items then return end
    dress.on = true
    for _, it in ipairs(items) do
        local cur
        pcall(function() cur = it.w:GetTintColor() end)
        local same = it.done and cur and math.abs((cur.Red or 0) - it.c[1]) < 0.02 and math.abs((cur.Blue or 0) - it.c[3]) < 0.02
        if not same then
            pcall(function() it.w:SetTintColor(U.color(it.c)) end)
            if not it.done then
                it.done = true
                pcall(function() it.w:SetFontStyle("Medium") end)
                pcall(function() it.w:SetLetterCase(textLetterCase.UpperCase) end)
            end
        end
    end
end

-- CET shutdown / "Reload all mods": take our status widget out, give the map full opacity back and
-- put Preem Bodycam's block back where it was.
function feed.shutdown()
    pcall(undress)
    for _, b in ipairs(mover.widgets) do
        local w = b.w
        if U.valid(w) then
            pcall(function() w:SetTranslation(U.vec2(b.x, b.y)); w:SetOpacity(b.op) end)
        end
    end
    feed.setPreemText(true)
    mover.widgets, mover.applied = {}, nil
    feed.reset()
end

return feed
