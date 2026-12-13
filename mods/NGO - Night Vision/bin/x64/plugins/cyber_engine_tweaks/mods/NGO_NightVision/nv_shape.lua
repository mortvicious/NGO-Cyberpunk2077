-- NGO - Night Vision: shapes the modes share, drawn in the chosen design's hand. Reaper turns outlines into diamonds
-- (its marks are diamonds); Classic keeps them square (its marks are corner brackets).
--   outline(name, parent, th, col, design)   a square outline in its own canvas; diamond when design is 0
--   size(o, d) / tint(o, col) / at(o, x, y, a) / hide(o)
--   line(name, parent, th, col)              a thin bar, placed between two points by between(l, x1, y1, x2, y2, a)

local I = require("nv_ink")
local SH = {}
local atan2 = math.atan2 or math.atan       -- LuaJIT (the game) / Lua 5.3 (the offline test)

function SH.outline(name, parent, th, col, design)
    local o = { th = th, d = 0 }
    o.cv = I.canvas(name, parent)
    o.cv:SetAnchor(inkEAnchor.TopLeft)
    I.anchorPoint(o.cv, 0.5, 0.5)
    pcall(function() o.cv:SetRenderTransformPivot(I.vec2(0.5, 0.5)) end)
    o.e = {}
    for i = 1, 4 do o.e[i] = I.rect(name .. "e" .. i, o.cv, 4, 4, col, 1, 0, 0) end
    if design == 0 then I.rot(o.cv, 45); I.rot(o.cv, 45) end      -- (the first call only finds out whether it works)
    I.show(o.cv, false)
    return o
end

function SH.size(o, d)
    d = math.max(4, math.floor(d + 0.5))
    if o.d == d then return end
    o.d = d
    I.resize(o.cv, d, d)
    local th = o.th
    I.resize(o.e[1], d, th); I.place(o.e[1], 0, 0)
    I.resize(o.e[2], d, th); I.place(o.e[2], 0, d - th)
    I.resize(o.e[3], th, d); I.place(o.e[3], 0, 0)
    I.resize(o.e[4], th, d); I.place(o.e[4], d - th, 0)
end

function SH.tint(o, col) for _, e in ipairs(o.e) do I.tint(e, col) end end
function SH.at(o, x, y, a) I.place(o.cv, x, y); I.alpha(o.cv, a); I.show(o.cv, a > 0.01) end
function SH.hide(o) I.show(o.cv, false) end

function SH.line(name, parent, th, col)
    local l = I.rect(name, parent, 4, th, col, 1, 0.5, 0.5)
    pcall(function() l:SetRenderTransformPivot(I.vec2(0.5, 0.5)) end)
    I.show(l, false)
    return l
end

-- a bar from (x1, y1) to (x2, y2): its centre at the midpoint, turned to the direction (screen y runs down, ink turns
-- clockwise, so atan2 in screen space is the angle)
function SH.between(l, x1, y1, x2, y2, a, th)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 2 or a <= 0.01 then I.show(l, false); return end
    I.resize(l, len, th or 2)
    I.place(l, (x1 + x2) / 2, (y1 + y2) / 2)
    I.rot(l, math.floor(math.deg(atan2(dy, dx)) * 2 + 0.5) / 2)
    I.alpha(l, a)
    I.show(l, true)
end

return SH
