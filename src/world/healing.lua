-- How alive each patch of land is, from 0 (grey) to 1 (healed), in 8px cells.
-- Healing never goes backwards; it spreads outward from wherever it was given.
-- Columns far from the player are packed into short strings, so the map can grow forever.
local Healing = {}
Healing.__index = Healing

Healing.CELL = 8
local CELL = Healing.CELL
local GROW = 2.4      -- how fast a cell comes to life, per second
local SPREAD = 0.0058 -- delay per pixel from the source, so colour travels as a wave
local MAX_WAIT = 2
local LEVELS = 15

function Healing.new(pixelH, saved)
    local self = setmetatable({ h = math.ceil(pixelH / CELL), cols = {}, last = -1, active = {} }, Healing)
    if saved then
        for i = 1, math.floor(#saved / self.h) do
            self.cols[i - 1] = saved:sub((i - 1) * self.h + 1, i * self.h)
            self.last = i - 1
        end
    end
    return self
end

function Healing:col(cx)
    local c = self.cols[cx]
    if type(c) == "table" then return c end
    local open = { value = {}, target = {}, wait = {}, busy = 0 }
    for cy = 0, self.h - 1 do
        local v = c and (c:byte(cy + 1) - 65) / LEVELS or 0
        open.value[cy], open.target[cy] = v, v
    end
    self.cols[cx] = open
    self.last = math.max(self.last, cx)
    return open
end

local function pack(c, h)
    if not c then return ("A"):rep(h) end
    if type(c) == "string" then return c end
    local out = {}
    for cy = 0, h - 1 do out[cy + 1] = string.char(65 + math.floor(c.target[cy] * LEVELS + 0.5)) end
    return table.concat(out)
end

function Healing:packOutside(cx0, cx1)
    for cx, c in pairs(self.cols) do
        if (cx < cx0 or cx > cx1) and type(c) == "table" and c.busy == 0 then self.cols[cx] = pack(c, self.h) end
    end
end

function Healing:serialize()
    local out = {}
    for cx = 0, self.last do out[cx + 1] = pack(self.cols[cx], self.h) end
    return table.concat(out)
end

function Healing:give(x, y, radius)
    for cx = math.max(0, math.floor((x - radius) / CELL)), math.floor((x + radius) / CELL) do
        local c = self:col(cx)
        for cy = math.max(0, math.floor((y - radius) / CELL)), math.min(self.h - 1, math.floor((y + radius) / CELL)) do
            local dx, dy = (cx + 0.5) * CELL - x, (cy + 0.5) * CELL - y
            local d = math.sqrt(dx * dx + dy * dy)
            local goal = math.min(1, (1 - d / radius) * 2.4)
            if goal > c.target[cy] + 0.01 then
                if not c.wait[cy] then
                    c.wait[cy] = math.min(MAX_WAIT, d * SPREAD)
                    c.busy = c.busy + 1
                    self.active[#self.active + 1] = { cx, cy }
                end
                c.target[cy] = goal
            end
        end
    end
end

-- Heals a whole column. Far away it is done at once; near the player it can be watched.
function Healing:fill(cx, watched)
    if cx < 0 then return end
    if not watched and not (type(self.cols[cx]) == "table" and self.cols[cx].busy > 0) then
        self.cols[cx] = string.char(65 + LEVELS):rep(self.h)
        self.last = math.max(self.last, cx)
        return
    end
    local c = self:col(cx)
    for cy = 0, self.h - 1 do
        if c.target[cy] < 1 then
            c.target[cy] = 1
            if not c.wait[cy] then
                c.wait[cy] = 0
                c.busy = c.busy + 1
                self.active[#self.active + 1] = { cx, cy }
            end
        end
    end
end

-- onHealed(cx, cy) is called as each cell passes the halfway point.
function Healing:update(dt, onHealed)
    local list = self.active
    for k = #list, 1, -1 do
        local cx, cy = list[k][1], list[k][2]
        local c = self.cols[cx]
        if c.wait[cy] > 0 then
            c.wait[cy] = c.wait[cy] - dt
        else
            local before = c.value[cy]
            local v = math.min(c.target[cy], before + GROW * dt)
            c.value[cy] = v
            if onHealed and before < 0.5 and v >= 0.5 then onHealed(cx, cy) end
            if v >= c.target[cy] then
                c.wait[cy] = nil
                c.busy = c.busy - 1
                list[k] = list[#list]
                list[#list] = nil
            end
        end
    end
end

function Healing:cell(cx, cy)
    local c = self.cols[cx]
    if not c then return 0 end
    cy = math.max(0, math.min(self.h - 1, cy))
    if type(c) == "string" then return (c:byte(cy + 1) - 65) / LEVELS end
    return c.value[cy]
end

function Healing:at(x, y)
    return self:cell(math.floor(x / CELL), math.floor(y / CELL))
end

-- A small picture of the healing in view, for the shader.
-- Returns the image, its top-left corner and its size, in game pixels.
function Healing:window(x, y, viewW, viewH)
    local w, h = math.ceil(viewW / CELL) + 4, math.ceil(viewH / CELL) + 4
    if not self.image then
        self.data = love.image.newImageData(w, h)
        self.image = love.graphics.newImage(self.data)
        self.image:setFilter("linear", "linear")
    end
    local cx0, cy0 = math.floor(x / CELL) - 1, math.floor(y / CELL) - 1
    for i = 0, w - 1 do
        for j = 0, h - 1 do self.data:setPixel(i, j, self:cell(cx0 + i, cy0 + j), 0, 0, 1) end
    end
    self.image:replacePixels(self.data)
    return self.image, cx0 * CELL, cy0 * CELL, w * CELL, h * CELL
end

return Healing
