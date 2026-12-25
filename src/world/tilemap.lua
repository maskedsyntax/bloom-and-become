-- A grid of single-character tiles. Tile coordinates start at 0.
local Tilemap = {}
Tilemap.__index = Tilemap

Tilemap.SIZE = 16
Tilemap.AIR = "."
Tilemap.SOLID = "#"
Tilemap.ONEWAY = "-"
Tilemap.VINE = "|"
Tilemap.FLOWER = "o"
Tilemap.UPDRAFT = "^"
Tilemap.WIND_RIGHT = ">"
Tilemap.WIND_LEFT = "<"

local TS = Tilemap.SIZE

function Tilemap.new(w, h)
    return setmetatable({ w = w, h = h, tiles = {} }, Tilemap)
end

function Tilemap.fromRows(rows)
    local map = Tilemap.new(#rows[1], #rows)
    for y, row in ipairs(rows) do
        for x = 1, #row do map:set(x - 1, y - 1, row:sub(x, x)) end
    end
    return map
end

function Tilemap:set(x, y, t)
    if x >= 0 and y >= 0 and x < self.w and y < self.h then
        self.tiles[y * self.w + x] = t
    end
end

function Tilemap:fill(x, y, w, h, t)
    for ty = y, y + h - 1 do
        for tx = x, x + w - 1 do self:set(tx, ty, t) end
    end
end

-- The sides of the map are walls; above and below are open.
function Tilemap:get(x, y)
    if x < 0 or x >= self.w then return Tilemap.SOLID end
    if y < 0 or y >= self.h then return Tilemap.AIR end
    return self.tiles[y * self.w + x] or Tilemap.AIR
end

function Tilemap:at(px, py)
    return self:get(math.floor(px / TS), math.floor(py / TS))
end

-- Is the ground at this pixel column ice?
function Tilemap:slick(px)
    return self.ice ~= nil and self.ice[math.floor(px / TS)] == true
end

-- Inclusive range of tiles touched by a span; exact edge contact does not count.
local function span(a, size)
    return math.floor(a / TS), math.ceil((a + size) / TS) - 1
end

function Tilemap:hitsSolid(x, y, w, h)
    local x0, x1 = span(x, w)
    local y0, y1 = span(y, h)
    for ty = y0, y1 do
        for tx = x0, x1 do
            if self:get(tx, ty) == Tilemap.SOLID then return true, tx, ty end
        end
    end
    return false
end

-- Finds a tile of the given type touching the box.
function Tilemap:touching(x, y, w, h, t)
    local x0, x1 = span(x, w)
    local y0, y1 = span(y, h)
    for ty = y0, y1 do
        for tx = x0, x1 do
            if self:get(tx, ty) == t then return tx, ty end
        end
    end
end

-- Top of a one-way platform crossed by feet moving from oldFeet to newFeet.
function Tilemap:onewayBetween(x, w, oldFeet, newFeet)
    local ty = math.floor(newFeet / TS)
    local top = ty * TS
    if oldFeet > top + 0.001 or newFeet < top then return nil end
    local x0, x1 = span(x, w)
    for tx = x0, x1 do
        if self:get(tx, ty) == Tilemap.ONEWAY then return top end
    end
end

return Tilemap
