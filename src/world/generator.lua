-- Chooses which piece of land comes next. The same seed always gives the same land.
local PIECES = require("src.world.chunks")

local Generator = {}
Generator.__index = Generator

Generator.ROWS = 28
Generator.FIRST_ROW = 16           -- ground row where the journey begins
local HIGHEST, LOWEST = 11, 20     -- the ground wanders between these rows
local STONE_EVERY = 13
-- A gentle opening that meets each idea once.
local OPENING = { "start", "rolling", "small_gap", "ledge", "warren", "lookout", "stairs_up", "hops", "old_tree", "glade" }

-- The five regions in story order; afterwards they return shuffled, at other times of day.
Generator.ORDER = { "meadow", "wood", "marsh", "cliffs", "snow" }
local TIMES = { "day", "dawn", "dusk", "night" }
local STRETCH = 40 -- pieces before a region's heart

local byId = {}
for _, p in ipairs(PIECES) do byId[p.id] = p end
Generator.byId = byId

function Generator.heightOf(ch)
    if ch == "_" then return nil end
    local n = ch:byte()
    if n >= 97 then return -(n - 96) end
    return n - 48
end

function Generator.exitHeight(piece)
    return Generator.heightOf(piece.ground:sub(-1))
end

-- Calls fn(column, height, tile) for the tiles a piece always has besides its ground.
function Generator.tilesOf(piece, fn)
    local function ground(x) return Generator.heightOf(piece.ground:sub(x + 1, x + 1)) end
    for _, t in ipairs(piece.things) do
        local kind, x = t[1], t[2]
        if kind == "plat" then for i = x, x + t[4] - 1 do fn(i, t[3], "-") end
        elseif kind == "lily" then fn(x, t[3], "-") fn(x + 1, t[3], "-")
        elseif kind == "cap" then fn(x, ground(x) + 1, "o") end
    end
    for _, t in ipairs(piece.things) do -- air comes last, and only where nothing else is
        local kind, x = t[1], t[2]
        if kind == "draft" then
            for i = x, x + t[4] - 1 do for h = (ground(i) or -4) + 1, t[3] do fn(i, h, "^") end end
        elseif kind == "wind" then
            for i = x, x + t[4] - 1 do for h = math.max(t[5], (ground(i) or -4) + 1), t[6] do fn(i, h, t[3] > 0 and ">" or "<") end end
        end
    end
end

-- Which region a stretch of the journey is, its time of day, and whose land visits it.
function Generator.stretchOf(seed, s)
    if s <= #Generator.ORDER then return Generator.ORDER[s], "day" end
    local function round(r)
        local list = { unpack(Generator.ORDER) }
        if r == 0 then return list end
        local rng = love.math.newRandomGenerator(seed % 2 ^ 31, 7000 + r)
        for i = #list, 2, -1 do
            local k = rng:random(i)
            list[i], list[k] = list[k], list[i]
        end
        return list
    end
    local r, i = math.floor((s - 1) / 5), (s - 1) % 5 + 1
    local list, before = round(r), round(r - 1)
    -- Never the same region twice running. (Rounds only swap their first two, so their ends are settled.)
    if list[1] == before[5] then list[1], list[2] = list[2], list[1] end
    local rng = love.math.newRandomGenerator(seed % 2 ^ 31, 8000 + s)
    return list[i], TIMES[rng:random(#TIMES)], list[i % 5 + 1]
end

function Generator.new(seed, ids)
    local self = setmetatable({ seed = seed, list = {}, width = 0 }, Generator)
    -- Saved journeys keep their exact land even if later versions add pieces.
    for _, id in ipairs(ids or {}) do self:append(byId[id] or byId.glade) end
    return self
end

function Generator:append(piece)
    local last = self.list[#self.list]
    local row = last and last.row - Generator.exitHeight(last.piece) or Generator.FIRST_ROW
    local stretch = (last and last.stretch or 1) + (piece.gate and 1 or 0)
    local same = last and last.stretch == stretch
    local region, time, guest
    if same then region, time, guest = last.region, last.time, last.guest else region, time, guest = Generator.stretchOf(self.seed, stretch) end
    self.list[#self.list + 1] = { piece = piece, x = self.width, row = row, w = #piece.ground,
        stretch = stretch, n = same and last.n + 1 or 1, region = region, time = time, guest = guest }
    self.width = self.width + #piece.ground
end

function Generator:choose(i)
    if OPENING[i] then return byId[OPENING[i]] end
    local last = self.list[i - 1]
    if last.piece.heart then return byId.gate end
    if last.n >= STRETCH then return byId["heart_" .. last.region] end
    if last.piece.gate then -- each region first shows what is new about it
        for _, p in ipairs(PIECES) do
            local after = last.row - Generator.exitHeight(p)
            if p.region == last.region and p.level == 1 and after >= HIGHEST and after <= LOWEST then return p end
        end
    end
    if i % STONE_EVERY == 0 then return byId.stone end

    local rng = love.math.newRandomGenerator(self.seed % 2 ^ 31, i)
    local hardest = last.stretch == 1 and math.min(3, 1 + math.floor(i / 14)) or last.n < 12 and 2 or 3
    local rest = i % 4 == 0 -- a quiet place after every few challenges
    local row = last.row - Generator.exitHeight(last.piece)
    local options, total = {}, 0
    for _, p in ipairs(PIECES) do
        local after = row - Generator.exitHeight(p)
        local fits = after >= HIGHEST and after <= LOWEST
        local allowed = not p.once and not p.rare and (rest and p.level == 0 or not rest and p.level > 0 and p.level <= hardest)
        local fresh = true
        for back = 1, rest and 4 or 5 do
            local e = self.list[i - back]
            if e and e.piece == p then fresh = false end
        end
        local home = p.region == last.region
        if fits and allowed and fresh and (not p.region or home or p.region == last.guest) then
            local weight = (1 + p.level * math.min(1.5, i / 40)) * (home and 3.5 or 1)
            options[#options + 1] = { p, weight }
            total = total + weight
        end
    end
    local pick = rng:random() * total
    for _, o in ipairs(options) do
        pick = pick - o[2]
        if pick <= 0 then return o[1] end
    end
    return options[#options] and options[#options][1] or byId.glade
end

-- Index of the piece covering tile column tx, making more land as needed.
function Generator:indexAt(tx)
    while self.width <= tx do self:append(self:choose(#self.list + 1)) end
    local lo, hi = 1, #self.list
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if self.list[mid].x <= tx then lo = mid else hi = mid - 1 end
    end
    return lo
end

function Generator:entryAt(tx) return self.list[self:indexAt(math.max(0, tx))] end

-- Tile columns covered by the stretch that piece i belongs to, as far as it has been made.
function Generator:stretchBounds(i)
    local a, b = i, i
    while self.list[a - 1] and self.list[a - 1].stretch == self.list[i].stretch do a = a - 1 end
    while self.list[b + 1] and self.list[b + 1].stretch == self.list[i].stretch do b = b + 1 end
    return self.list[a].x, self.list[b].x + self.list[b].w - 1
end

function Generator:ids()
    local out = {}
    for i, e in ipairs(self.list) do out[i] = e.piece.id end
    return out
end

return Generator
