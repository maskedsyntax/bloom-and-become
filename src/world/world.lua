-- The endless land: builds pieces near the player and forgets them when far away.
-- What the player changed (`marks`) is kept, so everything returns as it was left.
local Tilemap = require("src.world.tilemap")
local Generator = require("src.world.generator")

local World = setmetatable({}, { __index = Tilemap })
World.__index = World

local TS = Tilemap.SIZE
World.H = Generator.ROWS

function World.new(seed, ids, marks)
    return setmetatable({
        h = World.H,
        gen = Generator.new(seed, ids),
        marks = marks or {},  -- [piece index][thing index] = true once woken or taken
        cols = {},            -- [tx] = { top = row or nil, [row] = tile }
        loaded = {},          -- [piece index] = list of things
    }, World)
end

local function hash(a, b)
    local n = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return n - math.floor(n)
end
World.hash = hash

-- Who sleeps where
local CREATURES = { meadow = { "rabbit" }, wood = { "fox", "owl" }, marsh = { "frog" }, cliffs = { "swallow" }, snow = { "deer", "fox" } }
World.CREATURES = CREATURES
function World.speciesAt(region, tx)
    local kinds = CREATURES[region]
    return kinds[1 + math.floor(hash(tx, 3) * #kinds)]
end

function World:load(i)
    local e = self.gen.list[i]
    local things = {}
    self.loaded[i] = things
    for k = 1, e.w do
        local h = Generator.heightOf(e.piece.ground:sub(k, k))
        self.cols[e.x + k - 1] = { top = h and e.row - h or nil, region = e.region }
    end
    Generator.tilesOf(e.piece, function(x, h, tile)
        local c = self.cols[e.x + x]
        if c and not c[e.row - h] then c[e.row - h] = tile end
    end)
    self:flood(e)
    for n, t in ipairs(e.piece.things) do
        local kind, tx = t[1], e.x + t[2]
        local col = self.cols[tx]
        local thing = {
            kind = kind, region = e.region, piece = i, index = n, tx = tx, x = tx * TS + TS / 2, seed = hash(tx, n),
            done = self.marks[i] and self.marks[i][n] or false,
        }
        if kind == "mote" then
            thing.y = (e.row - t[3]) * TS - 2
        elseif kind == "knot" or kind == "lily" then
            thing.y, thing.wet = (e.row - t[3]) * TS, 0
        elseif kind == "draft" then
            thing.y0, thing.w = (e.row - t[3]) * TS, t[4] * TS
            thing.y1 = (col.top or e.row + 4) * TS
        elseif kind == "wind" then
            thing.dir, thing.w, thing.y0, thing.y1 = t[3], t[4] * TS, (e.row - t[6]) * TS, (e.row - t[5]) * TS
        elseif kind == "ice" then
            for x = tx, tx + t[3] - 1 do self.cols[x].ice = true end
        elseif kind == "rabbit" then
            thing.kind, thing.species = "creature", World.speciesAt(e.region, tx)
            thing.y = col.top * TS
        elseif kind ~= "plat" then
            thing.y = (col.top or e.row) * TS
            thing.look = t[3]
        end
        if kind == "vine" then thing.high = e.row - t[3] end
        if kind == "oak" then thing.size = thing.done and 2 or 0 end
        if kind == "tree" or kind == "flower" or kind == "vine" or kind == "knot" or kind == "heart" then thing.age = thing.done and 99 or 0 end
        if thing.done then self:place(thing) end
        things[#things + 1] = thing
    end
    -- Grass and flowers, unless something already stands there.
    for tx = e.x, e.x + e.w - 1 do
        local top, busy = self.cols[tx].top, false
        for _, t in ipairs(things) do
            if (t.kind == "flower" or t.kind == "vine" or t.kind == "cap" or t.kind == "knot") and t.tx == tx then busy = true end
            if t.kind == "creature" and math.abs(t.tx - tx) <= 1 then busy = true end
        end
        if top and not busy and not self.cols[tx].ice then
            if hash(tx, 1) < 0.8 then
                things[#things + 1] = { kind = "tuft", x = tx * TS, y = top * TS, n = math.floor(hash(tx, 5) * 3), size = 0, max = 2 }
            end
            if hash(tx, 2) < 0.6 then
                things[#things + 1] = { kind = "blossom", x = tx * TS + 2 + math.floor(hash(tx, 9) * 7), y = top * TS,
                    n = math.floor(hash(tx, 6) * 3), size = 0, max = 3 }
            end
        end
    end
end

-- Marsh gaps, and any gap with lilies, hold water level with their lower bank.
function World:flood(e)
    local wet = e.region == "marsh"
    for _, t in ipairs(e.piece.things) do wet = wet or t[1] == "lily" end
    if not wet then return end
    local bank
    for x = e.x, e.x + e.w - 1 do
        local c = self.cols[x]
        if c.top then bank = c.top else
            local far = x
            while self.cols[far] and not self.cols[far].top do far = far + 1 end
            c.water = math.max(bank, self.cols[far].top)
        end
    end
end

-- A lily sinks after holding someone for a moment, and floats back later.
function World:sink(t, under)
    for x = t.tx, t.tx + 1 do self.cols[x][t.y / TS] = not under and "-" or nil end
end

function World:slick(px)
    local c = self:col(math.floor(px / TS))
    return c ~= nil and c.ice == true
end

function World:region(tx) return self.gen:entryAt(tx).region end

-- The three knots around a heart: how many are free, and how many there are.
function World:knots(heart)
    local free, all = 0, 0
    for _, t in ipairs(self.loaded[heart.piece] or {}) do
        if t.kind == "knot" then all = all + 1 if t.done then free = free + 1 end end
    end
    return free, all
end

-- Puts the tiles of a woken thing into the land.
function World:place(t)
    if t.kind == "flower" then
        self.cols[t.tx][t.y / TS - 1] = "o"
    elseif t.kind == "vine" then
        for row = t.high, t.y / TS - 1 do self.cols[t.tx][row] = "|" end
    elseif t.kind == "tree" then
        local base = t.y / TS
        for step = 1, 3 do
            local from = step % 2 == 1 and -3 or 1
            for x = t.tx + from, t.tx + from + 2 do
                if self.cols[x] then self.cols[x][base - step * 2] = "-" end
            end
        end
    end
end

function World:mark(t)
    t.done = true
    self.marks[t.piece] = self.marks[t.piece] or {}
    self.marks[t.piece][t.index] = true
end

-- Keep the land around tile column tx built, and drop what is far behind.
function World:focus(tx)
    local first = self.gen:indexAt(math.max(0, tx - 40))
    local last = self.gen:indexAt(math.max(0, tx + 40))
    for i = first, last do
        if not self.loaded[i] then self:load(i) end
    end
    for i in pairs(self.loaded) do
        if i < first - 1 or i > last + 1 then
            local e = self.gen.list[i]
            for x = e.x, e.x + e.w - 1 do self.cols[x] = nil end
            self.loaded[i] = nil
        end
    end
end

function World:col(tx)
    local c = self.cols[tx]
    if tx < 0 then return nil end
    if not c then
        self:load(self.gen:indexAt(tx))
        c = self.cols[tx]
    end
    return c
end

-- Left of the beginning is a wall; the sky and the depths are open.
function World:get(tx, ty)
    if tx < 0 then return "#" end
    if ty < 0 or ty >= self.h then return "." end
    local c = self:col(tx)
    if c.top and ty >= c.top then return "#" end
    return c[ty] or "."
end

function World:top(tx)
    if tx < 0 then return 0 end
    return self:col(tx).top
end

-- Calls fn(thing) for everything currently built.
function World:each(fn)
    for _, things in pairs(self.loaded) do
        for _, t in ipairs(things) do fn(t) end
    end
end

return World
