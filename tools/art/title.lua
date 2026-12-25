-- The title lettering: the game's own font, grown to three times its size and smoothed,
-- with flowers blooming where the o's would be.
local P = require("paint")
local GLYPHS = require("font").glyphs

-- Scale3x: triples a one-colour drawing while rounding its corners.
local function grow(at, w, h)
    local out = {}
    for y = 0, h - 1 do for x = 0, w - 1 do
        local a, b, c = at(x - 1, y - 1), at(x, y - 1), at(x + 1, y - 1)
        local d, e, f = at(x - 1, y), at(x, y), at(x + 1, y)
        local g, i = at(x - 1, y + 1), at(x + 1, y + 1)
        local k = at(x, y + 1)
        local n = { e, e, e, e, e, e, e, e, e }
        if b ~= k and d ~= f then
            n[1] = d == b and d or e
            n[2] = ((d == b and e ~= c) or (b == f and e ~= a)) and b or e
            n[3] = b == f and f or e
            n[4] = ((d == b and e ~= g) or (d == k and e ~= a)) and d or e
            n[6] = ((b == f and e ~= i) or (k == f and e ~= c)) and f or e
            n[7] = d == k and d or e
            n[8] = ((d == k and e ~= i) or (k == f and e ~= g)) and k or e
            n[9] = k == f and f or e
        end
        for j = 0, 8 do if n[j + 1] then out[(y * 3 + math.floor(j / 3)) * 4096 + x * 3 + j % 3] = true end end
    end end
    return function(x, y) return x >= 0 and y >= 0 and out[y * 4096 + x] or false end
end

local function flower(s, x, y, petal, light)
    for _, o in ipairs({ { 0, -4 }, { 4, -1 }, { 2, 4 }, { -2, 4 }, { -4, -1 } }) do
        s:rect(x + o[1] - 1, y + o[2] - 2, 3, 5, petal)
        s:rect(x + o[1] - 2, y + o[2] - 1, 5, 3, petal)
    end
    for _, o in ipairs({ { 0, -5 }, { 4, -2 }, { -4, -2 } }) do s:rect(x + o[1], y + o[2], 2, 1, light) end
    s:rect(x - 1, y - 2, 3, 5, "gold2") s:rect(x - 2, y - 1, 5, 3, "gold2")
    s:rect(x - 1, y - 1, 2, 2, "gold3")
end

return function(path)
    local words, x, spots, dots = "Bloom & Become", 0, {}, {}
    for i = 1, #words do
        local ch = words:sub(i, i)
        if ch == " " then x = x + 3 else
            local n, w = 0, 0
            for row in GLYPHS[ch]:gmatch("[^/]+") do
                w = #row
                for c = 1, w do if row:sub(c, c) == "#" then dots[n * 512 + x + c - 1] = true end end
                n = n + 1
            end
            if ch == "o" then spots[#spots + 1] = x end
            x = x + w + 1
        end
    end
    local gw, gh = x, 7
    local big = grow(function(a, b) return a >= 0 and b >= 0 and a < gw and b < gh and dots[b * 512 + a] or false end, gw, gh)
    local s = P.new(gw * 3 + 8, gh * 3 + 14)
    local ox, oy = 4, 6
    for y = -3, gh * 3 + 4 do for c = -3, gw * 3 + 3 do -- outline and shadow
        for dy = -2, 2 do for dx = -2, 2 do
            if dx * dx + dy * dy <= 5 and (big(c + dx, y + dy) or big(c + dx, y + dy - 2)) then s:px(ox + c, oy + y, "ink") end
        end end
    end end
    for y = 0, gh * 3 - 1 do for c = 0, gw * 3 - 1 do
        if big(c, y) then
            s:px(ox + c, oy + y, not big(c, y - 1) and "white" or y < 8 and "gold3" or y < 14 and "cream" or y < 18 and "pink4" or "pink3")
        end
    end end
    for i, sx in ipairs(spots) do
        local cx, cy = ox + sx * 3 + 6, oy + 13
        s:rect(cx - 7, cy - 7, 14, 15, "ink")
        flower(s, cx, cy, ({ "pink2", "violet2", "gold1" })[i], ({ "pink3", "white", "gold2" })[i])
    end
    local f = assert(io.open(path, "wb"))
    f:write(s.data:encode("png"):getString()) f:close()
end
