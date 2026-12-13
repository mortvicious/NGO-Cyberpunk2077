-- Glyphs from System Reaper's own icon texture, built so they can be animated (CombatAwareness).
--
-- The texture (archive\pc\mod\LocalFixes_ReaperIcons.archive, described by reaper_icons.lua) holds every
-- glyph three ways: whole, cut into horizontal bands, and as a soft halo. A glyph on screen is one small
-- group of images:
--     glow     the halo
--     base     the bands in the resting colour
--     hot      the same bands in the lit colour, on top: their opacities are the animation (a level that
--              fills, a pulse that runs through, a glow that follows a value)
--     split    two whole copies shown a few pixels apart for an instant (colour split)
-- Bands can be torn sideways (glitch). The group can swell about its middle. Nothing turns or trails.
-- Nothing here runs by itself: the owner (reaper.lua, bodyhud.lua) sets opacities when it has a reason to.
-- The game reads archives when it starts: until the archive is in place E.available() says no and the
-- owners draw what they drew before.

local U = require("inkutil")
local ICONS = require("reaper_icons")
local E = { glyphs = ICONS.glyphs }

local ready, atlasRef, atlasPath
E.why, E.version = nil, nil

local function exists(path)
    local ok, yes = pcall(function() return GameInstance.GetResourceDepot():ResourceExists(ResRef.FromString(path)) end)
    if not ok then
        ok, yes = pcall(function() return Game.GetResourceDepot():ResourceExists(ResRef.FromString(path)) end)
    end
    return ok, ok and yes == true
end

-- Is the texture there? (asked once; a game restart is the only thing that changes the answer)
-- The archive of this build is looked for first, then those of earlier builds: parts are only ever added,
-- so an older archive that is still loaded serves every glyph it has (E.has says which).
function E.available()
    if ready ~= nil then return ready end
    atlasPath, atlasRef, E.version, E.why = nil, nil, nil, nil
    local ok, yes = exists(ICONS.atlas)
    if yes then
        atlasPath, E.version = ICONS.atlas, ICONS.v or 0
    elseif ok then
        for _, o in ipairs(ICONS.older or {}) do
            local _, has = exists(o.atlas)
            if has then atlasPath, E.version = o.atlas, o.v or 0; break end
        end
    end
    ready = atlasPath ~= nil
    if not ok then E.why = "the game's resource list can't be asked here (Codeware)"
    elseif not ready then E.why = "LocalFixes_ReaperIcons.archive is not loaded (new archives need a game restart)"
    elseif E.version < (ICONS.v or 0) then E.why = "an earlier LocalFixes_ReaperIcons.archive is loaded: the newer glyphs come with the next game start" end
    return ready
end

-- is this glyph in the texture that is loaded?
function E.has(key)
    local gp = ICONS.glyphs[key]
    return gp ~= nil and E.available() and (gp.v or 0) <= (E.version or 0)
end

function E.forget() ready, atlasPath, atlasRef, E.why, E.version = nil, nil, nil, nil, nil end

-- ax / ay: which point of the image its position names (0 / 0 = its top-left corner, 0.5 / 0.5 = its middle)
local function image(name, parent, part, w, h, color, alpha, ax, ay)
    local im = inkImage.new()
    im:SetName(name)
    im:SetAnchor(inkEAnchor.TopLeft)
    pcall(function() im:SetInteractive(false) end)
    if not atlasRef then atlasRef = ResRef.FromString(atlasPath or ICONS.atlas) end
    im:SetAtlasResource(atlasRef)
    im:SetTexturePart(part)
    U.size(im, w, h)
    U.anchorPoint(im, ax or 0, ay or 0)
    im:SetTintColor(U.color(color))
    im:SetOpacity(alpha or 0)
    im:Reparent(parent, -1)
    return im
end

-- A group without a size turns and scales about its own origin, so the origin is the glyph's middle and
-- everything in it is placed around that (the way System Reaper's drawn spine was built).
local function group(name, parent, anchor)
    local c = U.canvas(name, parent, anchor or inkEAnchor.TopLeft)
    pcall(function() c:SetRenderTransformPivot(U.vec2(0, 0)) end)
    return c
end

local function bandName(key, i) return string.format("%s_b%02d", key, i - 1) end

-- o: base / hot / glow / split = { r, g, b } (a layer is left out when its colour is),
--    baseA = resting opacity of the bands, anchor = ink anchor of the group
function E.build(name, parent, key, o)
    local gp = ICONS.glyphs[key]
    if not gp or not E.has(key) then return nil end
    local g = { key = key, w = gp.w, h = gp.h, k = gp.k, bh = gp.bh, gm = gp.gm, base = {}, hot = {}, dx = {},
        x = 0, y = 0, s = 1, baseA = o.baseA or 0.4 }
    g.left, g.top = -gp.w / 2, -gp.h / 2
    g.root = group(name, parent, o.anchor)
    if o.glow then
        g.glow = image(name .. "_gl", g.root, key .. "_glow", gp.w + 2 * gp.gm, gp.h + 2 * gp.gm, o.glow, 0, 0.5, 0.5)
        U.place(g.glow, 0, 0)
    end
    for i = 1, gp.k do
        local part, y = bandName(key, i), g.top + (i - 1) * gp.bh
        g.base[i] = image(name .. "_b" .. i, g.root, part, gp.w, gp.bh, o.base, g.baseA)
        U.place(g.base[i], g.left, y)
        if o.hot then
            g.hot[i] = image(name .. "_h" .. i, g.root, part, gp.w, gp.bh, o.hot, 0)
            U.place(g.hot[i], g.left, y)
        end
    end
    if o.split then
        g.splitA = image(name .. "_sa", g.root, key, gp.w, gp.h, o.split[1], 0, 0.5, 0.5)
        g.splitB = image(name .. "_sb", g.root, key, gp.w, gp.h, o.split[2], 0, 0.5, 0.5)
        U.place(g.splitA, 0, 0); U.place(g.splitB, 0, 0)
    end
    return g
end

-- every widget of the glyph that sits directly on the parent (for a caller that hides groups of widgets)
function E.roots(g) return { g.root } end

-- middle of the glyph at cx / cy (in the parent's units, from its anchor), drawn s times its texture size
function E.place(g, cx, cy, s)
    g.x, g.y, g.s = cx, cy, s or g.s
    g.nx, g.ny, g.pk = nil, nil, 1
    U.place(g.root, cx, cy)
    g.root:SetScale(U.vec2(g.s, g.s))
end

-- swell: k times the placed size; nudge: a few pixels off its place for an instant
-- (nothing is sent to the game when neither has changed)
function E.pose(g, k, nx, ny)
    k = k or 1
    if k ~= g.pk then
        g.pk = k
        g.root:SetScale(U.vec2(g.s * k, g.s * k))
    end
    if nx ~= g.nx or ny ~= g.ny then
        g.nx, g.ny = nx, ny
        U.place(g.root, g.x + (nx or 0), g.y + (ny or 0))
    end
end

-- band i (1 = top) torn dx texture pixels sideways (nil / 0 = back in line)
function E.tear(g, i, dx)
    dx = dx or 0
    if (g.dx[i] or 0) == dx then return end
    g.dx[i] = dx
    local y = g.top + (i - 1) * g.bh
    U.place(g.base[i], g.left + dx, y)
    if g.hot[i] then U.place(g.hot[i], g.left + dx, y) end
end

function E.mend(g)
    for i = 1, g.k do if (g.dx[i] or 0) ~= 0 then E.tear(g, i, 0) end end
end

-- another colour for the lit bands and the halo (a state that changed, not something to animate)
function E.tint(g, color)
    if g.hotC == color then return end
    g.hotC = color
    local c = U.color(color)
    for i = 1, g.k do if g.hot[i] then g.hot[i]:SetTintColor(c) end end
    if g.glow then g.glow:SetTintColor(c) end
end

-- another glyph of the same size in the same widgets (the Sandevistan models)
function E.swap(g, key)
    local gp = ICONS.glyphs[key]
    if g.key == key or not gp or gp.w ~= g.w or gp.h ~= g.h or not E.has(key) then return false end
    g.key = key
    for i = 1, g.k do
        local part = bandName(key, i)
        g.base[i]:SetTexturePart(part)
        if g.hot[i] then g.hot[i]:SetTexturePart(part) end
    end
    if g.glow then g.glow:SetTexturePart(key .. "_glow") end
    if g.splitA then g.splitA:SetTexturePart(key); g.splitB:SetTexturePart(key) end
    return true
end

return E
