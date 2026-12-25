-- Draws a journey: backdrop, land, plants, the hero and the interface.
local Healing = require("src.world.healing")
local Life = require("src.life")
local Input = require("src.input")
local Text = require("src.text")

local Landscape = {}
Landscape.__index = Landscape

local TS, VW, VH = 16, 320, 180
local INK, GOLD2, GOLD3 = { 0.165, 0.125, 0.212 }, { 0.965, 0.753, 0.306 }, { 1, 0.914, 0.549 }
local HOURS = { day = { 1, 1, 1 }, dawn = { 1, 0.86, 0.86 }, dusk = { 1.05, 0.76, 0.80 }, night = { 0.42, 0.50, 0.82 } }
local REGIONS = { "meadow", "wood", "marsh", "cliffs", "snow" }
local CREATURE_ROW = { fox = 0, frog = 1, deer = 2, owl = 3, swallow = 4 }
local ANCESTOR_K = { 0.45, 0.72, 1 }

local function hash(a, b)
    local n = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return n - math.floor(n)
end

local function strip(image, x, y, w, h, count)
    local list = {}
    for i = 0, count - 1 do list[i + 1] = love.graphics.newQuad(x + i * w, y, w, h, image:getDimensions()) end
    return list
end

local function treeSheet(name, k)
    local image = love.graphics.newImage("assets/sprites/environment/" .. name .. ".png")
    local w, h = math.floor(112 * k), math.floor(128 * k)
    return { image = image, w = w, h = h, quads = strip(image, 0, 0, w, h, 3) }
end

function Landscape.new()
    local self, g = setmetatable({}, Landscape), love.graphics
    self.sets = {}
    for _, name in ipairs(REGIONS) do
        local set = { layers = {} }
        for _, l in ipairs({ { "sky", 0, 0 }, { "clouds", 0.08, name == "wood" and 0 or 3 }, { "far", 0.14, 0 }, { "mid", 0.28, 0 }, { "near", 0.46, 0 } }) do
            set.layers[#set.layers + 1] = { image = g.newImage("assets/sprites/background/" .. name .. "_" .. l[1] .. ".png"), speed = l[2], drift = l[3] }
        end
        set.tiles = g.newImage("assets/sprites/environment/" .. name .. "_tiles.png")
        set.props = g.newImage("assets/sprites/environment/" .. name .. "_props.png")
        set.tree, set.oak = treeSheet(name .. "_tree", 1), treeSheet(name .. "_oak", 0.62)
        self.sets[name] = set
    end
    self.tiles, self.props = self.sets.meadow.tiles, self.sets.meadow.props
    self.beasts = g.newImage("assets/sprites/player/creatures.png")
    self.beastQuads = {}
    for name, row in pairs(CREATURE_ROW) do self.beastQuads[name] = strip(self.beasts, 0, row * 24, 24, 24, 4) end
    self.hearts = g.newImage("assets/sprites/environment/hearts.png")
    self.heartQuads, self.knotQuads = strip(self.hearts, 0, 0, 64, 64, 3), strip(self.hearts, 0, 64, 24, 24, 2)
    self.archQuad, self.lilyQuad = strip(self.hearts, 48, 64, 64, 72, 1)[1], strip(self.hearts, 112, 64, 32, 12, 1)[1]
    self.memories = {}
    for i = 1, 5 do self.memories[i] = g.newImage("assets/sprites/memories/memory_" .. i .. ".png") end
    self.ancestors = {}
    for i, k in ipairs(ANCESTOR_K) do self.ancestors[i] = treeSheet("ancestor_" .. i, k) end
    self.tileQuads = {}
    for row = 0, 11 do self.tileQuads[row] = strip(self.tiles, 0, row * 16, 16, 16, 16) end
    local p = self.props
    local tufts = strip(p, 0, 0, 16, 16, 16)
    for _, q in ipairs(strip(p, 0, 16, 16, 16, 2)) do tufts[#tufts + 1] = q end
    self.q = {
        tuft = tufts, blossom = strip(p, 0, 32, 16, 16, 12), flower = strip(p, 0, 48, 40, 32, 3), bud = strip(p, 0, 120, 40, 32, 1)[1],
        stone = strip(p, 128, 48, 24, 32, 2), branch = strip(p, 176, 48, 16, 16, 3), vine = strip(p, 176, 64, 16, 16, 3),
        mote = strip(p, 0, 80, 8, 8, 4), butterfly = strip(p, 32, 80, 8, 8, 4), bush = strip(p, 80, 88, 48, 32, 2),
        rabbit = strip(p, 48, 128, 16, 12, 3), sun = strip(p, 100, 128, 9, 9, 1)[1], leaf = strip(p, 112, 128, 8, 8, 2),
    }
    self.back, self.front, self.next = g.newCanvas(VW, VH), g.newCanvas(VW, VH), g.newCanvas(VW, VH)
    self.shader = require("src.greyshader")()
    self.title = g.newImage("assets/sprites/title.png")
    return self
end

function Landscape:drawBackdrop(j, camX, camY, region, hour)
    local g = love.graphics
    for i, l in ipairs(self.sets[region].layers) do
        local w = l.image:getWidth()
        local x = -math.floor(camX * l.speed + j.time * l.drift) % w
        local y = (i <= 2 or region == "wood") and 0 or math.floor(math.max(0, 210 - camY) * l.speed * 0.25)
        g.draw(l.image, x, y)
        if x > 0 then g.draw(l.image, x - w, y) end
        if i == 1 and hour == "night" and region ~= "wood" then
            for k = 1, 46 do
                local sx, sy = hash(k, 1) * VW, hash(k, 2) ^ 1.4 * 110
                g.setColor(1, 1, 1, 0.55 + 0.45 * math.sin(j.time * 1.5 + k * 2))
                g.rectangle("fill", math.floor(sx), math.floor(sy), k % 9 == 0 and 2 or 1, k % 9 == 0 and 2 or 1)
            end
            g.setColor(1, 1, 1)
        end
    end
end

-- One creature, standing with its feet at x, y. pose: 1 asleep, 2 still, 3 and 4 moving.
function Landscape:creature(species, pose, x, y, facing)
    local g = love.graphics
    x, y = math.floor(x), math.floor(y)
    if species == "rabbit" then
        g.draw(self.props, self.q.rabbit[math.min(pose, 3)], x, y - 11, 0, facing or 1, 1, 8, 0)
    else
        g.draw(self.beasts, self.beastQuads[species][pose], x, y - 23, 0, facing or 1, 1, 12, 0)
    end
end

local function drawTree(sheet, stage, x, y)
    love.graphics.draw(sheet.image, sheet.quads[stage], math.floor(x - sheet.w / 2), y - sheet.h + 1)
end

function Landscape:drawLand(j, ix, iy)
    local g, q, world, sets = love.graphics, self.q, j.world, self.sets
    local time = j.time
    local function visible(x, margin) return x > ix - margin and x < ix + VW + margin end

    world:each(function(t)
        if t.kind == "oak" and visible(t.x, 40) then drawTree(sets[t.region].oak, math.floor(t.size) + 1, t.x, t.y)
        elseif t.kind == "tree" and visible(t.x, 60) then
            drawTree(sets[t.region].tree, not t.done and 1 or t.age < 0.5 and 2 or 3, t.x, t.y)
        end
    end)
    world:each(function(t)
        if t.kind == "bush" and visible(t.x, 50) then g.draw(sets[t.region].props, q.bush[t.look], t.x - 24, t.y - 31)
        elseif t.kind == "stone" and visible(t.x, 20) then g.draw(self.props, q.stone[1], t.x - 12, t.y - 31)
        elseif t.kind == "arch" and visible(t.x, 40) then g.draw(self.hearts, self.archQuad, t.x - 32, t.y - 71)
        elseif t.kind == "heart" and not t.done and visible(t.x, 40) then
            local free, all = world:knots(t)
            if free < all then g.draw(self.hearts, self.heartQuads[1], t.x - 32, t.y - 63) end
        end
    end)

    local function solid(x, y) local top = world:top(x) return x < 0 or (top and y >= top) end
    local x0, x1 = math.floor(ix / TS), math.floor((ix + VW) / TS)
    local y0, y1 = math.floor(iy / TS), math.min(world.h - 1, math.floor((iy + VH) / TS))
    for tx = math.max(0, x0), x1 do
        local top = world:top(tx)
        local col = world:col(tx)
        local props = sets[col.region].props
        if col.water and tx * TS < ix + VW then
            local x, y = tx * TS, col.water * TS + 6
            g.setColor(0.36, 0.37, 0.58, 0.94) g.rectangle("fill", x, y, TS, world.h * TS - y)
            for k = 0, 3 do -- ripples, moving slowly along
                local wx = (tx * 7 + k * 5 + math.floor(time * (2 + k))) % 16
                g.setColor(k % 2 == 0 and 0.93 or 0.55, k % 2 == 0 and 0.74 or 0.56, 0.72, 0.8 - k * 0.12)
                g.rectangle("fill", x + math.min(wx, 11), y + 4 + k * 7, 5, 1)
            end
            g.setColor(0.86, 0.80, 0.88) g.rectangle("fill", x, y, TS, 1)
            g.setColor(1, 1, 1)
        end
        for ty = math.max(0, y0), y1 do
            local t, x, y = world:get(tx, ty), tx * TS, ty * TS
            if t == "#" then
                local mask = (solid(tx - 1, ty) and 0 or 1) + (solid(tx + 1, ty) and 0 or 2) + (ty > top and 0 or 4)
                local depth = ty - top
                g.draw(sets[col.region].tiles, self.tileQuads[(depth < 2 and 0 or depth == 2 and 1 or 2) * 4 + tx % 4][mask + 1], x, y)
                if col.ice and depth == 0 then
                    g.setColor(0.60, 0.80, 0.94) g.rectangle("fill", x, y, TS, 6)
                    g.setColor(0.42, 0.62, 0.84) g.rectangle("fill", x, y + 6, TS, 1)
                    g.setColor(0.93, 0.98, 1) g.rectangle("fill", x, y, TS, 1)
                    g.rectangle("fill", x + 3 + tx * 5 % 7, y + 2, 4, 1) g.rectangle("fill", x + 1 + tx * 5 % 7, y + 4, 2, 1)
                    g.setColor(1, 1, 1)
                end
            elseif t == "-" and ty ~= col.water then
                g.draw(props, q.branch[world:get(tx - 1, ty) ~= "-" and 1 or world:get(tx + 1, ty) ~= "-" and 3 or 2], x, y)
            end
        end
    end

    world:each(function(t)
        if not t.y or not visible(t.x, 30) then return end
        local props = sets[t.region or world:region(math.floor(t.x / TS))].props
        if t.kind == "vine" then
            local base = t.y / TS
            if not t.done then
                g.draw(props, q.vine[3], t.x - 8, t.y - TS)
            else -- grows upward from the ground
                local height = math.min(base - t.high, math.floor(t.age * 14) + 1)
                for n = 1, height do g.draw(props, q.vine[n == height and 3 or n % 2 + 1], t.x - 8, t.y - n * TS) end
            end
        elseif t.kind == "flower" then
            if not t.done then
                g.draw(props, q.bud, t.x - 20, t.y - 31)
            else
                local b = t.hit or 9
                local pose = (b < 0.07 or t.age < 0.12) and 2 or (b < 0.18 or t.age < 0.3) and 3 or b < 0.26 and 2 or 1
                g.draw(props, q.flower[pose], t.x - 20, t.y - 31)
            end
        elseif t.kind == "tuft" then
            local sway = math.sin(time * 1.7 + t.x * 0.05) > 0.2 and 1 or 0
            g.draw(props, q.tuft[t.n * 6 + math.floor(t.size) * 2 + sway + 1], t.x, t.y - 15)
        elseif t.kind == "blossom" and t.size > 0 then
            g.draw(props, q.blossom[t.n * 4 + math.floor(t.size) + 1], t.x - 8, t.y - 15)
        elseif t.kind == "cap" then
            local b = t.hit or 9
            g.draw(sets.wood.props, q.flower[b < 0.07 and 2 or b < 0.18 and 3 or b < 0.26 and 2 or 1], t.x - 20, t.y - 31)
        elseif t.kind == "lily" then
            local sunk = t.under and math.min(14, (1.8 - t.under) * 60, t.under * 40) or math.floor(t.wet * 3)
            local bob = math.sin(time * 1.6 + t.x) > 0.3 and 1 or 0
            if sunk < 10 then g.draw(self.hearts, self.lilyQuad, t.x - 8, t.y - 3 + sunk + (t.wet == 0 and bob or 0)) end
        elseif t.kind == "knot" and not t.done then g.draw(self.hearts, self.knotQuads[1], t.x - 12, t.y - 23)
        elseif t.kind == "creature" and not t.done then self:creature(t.species, 1, t.x, t.y)
        end
    end)
end

-- Things that keep their colour even in dead land.
function Landscape:drawLiving(j, alpha, ix, camX)
    local g, q, props = love.graphics, self.q, self.props
    for _, t in ipairs(j.trees) do
        local size = t.size or 3
        if size > 0 and math.abs(t.x - ix - 160) < 260 then
            drawTree(self.ancestors[t.tier], math.max(1, math.min(3, math.floor(size) + 1)), t.x, t.y)
        end
    end
    j.world:each(function(t)
        if t.kind == "stone" and t.done then g.draw(props, q.stone[2], t.x - 12, t.y - 31)
        elseif t.kind == "creature" and t.done and not t.gone and CREATURE_ROW[t.species] ~= 4 then self:creature(t.species, 2, t.x, t.y)
        elseif t.kind == "knot" and t.done then g.draw(self.hearts, self.knotQuads[2], t.x - 12, t.y - 23)
        elseif t.kind == "heart" then self:drawHeart(j, t)
        elseif t.kind == "draft" then self:drawAir(j, t, 0, -1)
        elseif t.kind == "wind" then self:drawAir(j, t, t.dir, 0)
        elseif t.kind == "mote" and not t.done and t.x > ix - 10 and t.x < ix + VW + 10 then
            local x, y = math.floor(t.x), math.floor(t.y + math.sin(j.time * 2 + t.seed * 6) * 2.5)
            g.setColor(1, 0.91, 0.55, 0.16)
            g.circle("fill", x, y, 8)
            g.setColor(1, 1, 1)
            g.draw(props, q.mote[math.floor(j.time * 6 + t.seed * 6) % 4 + 1], x - 4, y - 4)
        end
    end)
    for _, b in ipairs(j.butterflies) do
        g.draw(props, q.butterfly[b.kind * 2 + math.floor((j.time + b.seed) * 9) % 2 + 1], math.floor(b.x), math.floor(b.y))
    end
    for _, c in ipairs(j.companions) do
        local moving = not c.grounded
        local pose = moving and 3 + math.floor(c.time * (c.kind.flies and 7 or 9)) % 2 or 2
        self:creature(c.species, pose, c.x, c.y + (c.kind.flies and 12 or 0), c.facing)
    end

    local p = j.player
    local x, y = p.px + (p.x - p.px) * alpha, p.py + (p.y - p.py) * alpha
    local hx, hy = ix + math.floor(x - camX + 0.5), math.floor(y + 0.5)
    local bright = j.life.light / j.life:max()
    if j.mode ~= "rooting" and j.mode ~= "gift" then
        g.setColor(1, 0.91, 0.55, 0.05 + bright * 0.09)
        g.circle("fill", hx + 5, hy + 7, 13 + bright * 9)
        g.circle("fill", hx + 5, hy + 7, 8 + bright * 6)
        j.hero:draw(p, hx, hy, j.life.form)
    elseif j.mode == "rooting" and j.modeTime < 1.5 then
        -- Eyes closed, settling into the earth
        local sink = math.floor(math.max(0, j.modeTime - 0.35) * 16)
        j.hero.frame = 5
        local sx, sy = g.transformPoint(hx - 20, hy - 40)
        g.setScissor(math.max(0, sx), math.max(0, sy), 50, 54)
        j.hero:draw(p, hx, hy + sink, j.life.form)
        g.setScissor()
    end
    for _, r in ipairs(j.rings) do
        g.setColor(1, 0.95, 0.7, (1 - r.t) * 0.8)
        g.circle("line", math.floor(r.x), math.floor(r.y), r.size * (1 - (1 - r.t) ^ 2))
    end
    g.setColor(1, 1, 1)
    j.particles:draw()
    if j.rootHold > 0 then
        g.setColor(INK) g.rectangle("fill", hx - 6, hy - 18, 22, 4)
        g.setColor(GOLD2) g.rectangle("fill", hx - 5, hy - 17, 20 * math.min(1, j.rootHold / 1.1), 2)
        g.setColor(1, 1, 1)
    end
end

function Landscape:drawHeart(j, t)
    local g = love.graphics
    local free, all = j.world:knots(t)
    local x, y = t.x - 32, t.y - 63
    local pulse = math.max(0, math.sin(j.time * 3.2)) ^ 6
    if free == all then
        g.setColor(1, t.done and 0.86 or 0.55, t.done and 0.45 or 0.6, 0.10 + pulse * 0.10)
        g.circle("fill", t.x, t.y - 33, 34 + pulse * 5)
        g.setColor(1, 1, 1)
        g.draw(self.hearts, self.heartQuads[t.done and 3 or 2], x, y - math.floor(pulse * 1.9))
    end
    if not t.done then -- how many of its knots are free
        for i = 1, all do
            local px = math.floor(t.x + (i - (all + 1) / 2) * 9)
            g.setColor(INK) g.rectangle("fill", px - 3, y - 11, 6, 6)
            if i <= free then g.setColor(0.96, 0.62, 0.67) else g.setColor(0.36, 0.33, 0.44) end
            g.rectangle("fill", px - 2, y - 10, 4, 4)
        end
        g.setColor(1, 1, 1)
    end
end

-- Moving air: pale streaks that drift the way it pushes.
function Landscape:drawAir(j, t, dx, dy)
    local g = love.graphics
    local x0, w, h = t.tx * TS, t.w, t.y1 - t.y0
    for k = 1, math.floor(w * h / 420) + 3 do
        local speed = 40 + hash(k, 3) * 40
        local along = dy ~= 0 and h or w
        local at = (hash(k, 1) * along + j.time * speed) % along
        local fade = math.sin(at / along * math.pi) * 0.75
        g.setColor(1, 1, 1, fade)
        if dy ~= 0 then g.rectangle("fill", math.floor(x0 + hash(k, 2) * w + math.sin(at * 0.08 + k) * 2), math.floor(t.y1 - at), 1, 7)
        else g.rectangle("fill", math.floor(dx > 0 and x0 + at or x0 + w - at), math.floor(t.y0 + hash(k, 2) * h), 9, 1) end
    end
    g.setColor(1, 1, 1)
end

-- What hangs in the air: snow, or fireflies in dim places.
function Landscape:drawWeather(j, camX, camY)
    local g = love.graphics
    local function amount(region, hour, want)
        return want(region, hour) and 1 or 0
    end
    local function blend(want)
        local a, b = amount(j.wasRegion, j.wasWhen, want), amount(j.region, j.when, want)
        return a + (b - a) * j.blend
    end
    local snow = blend(function(r) return r == "snow" end)
    if snow > 0 then
        for k = 1, 60 do
            local near = 0.6 + hash(k, 3) * 0.8
            local x = (hash(k, 1) * 340 - camX * near + math.sin(j.time * 0.8 + k) * 9 - j.time * 9 * near) % 340 - 10
            local y = (hash(k, 2) * 200 - camY * near + j.time * 22 * near) % 200 - 10
            g.setColor(1, 1, 1, snow * (0.4 + near * 0.35))
            g.rectangle("fill", math.floor(x), math.floor(y), near > 1.15 and 2 or 1, near > 1.15 and 2 or 1)
        end
    end
    local flies = blend(function(r, h) return r ~= "snow" and (h == "night" or r == "wood" or r == "marsh") end) * math.min(1, j.mood * 1.6)
    if flies > 0.02 then
        for k = 1, 22 do
            local x = (hash(k, 4) * 360 - camX * 0.8 + math.sin(j.time * 0.5 + k * 3) * 16) % 360 - 20
            local y = 50 + hash(k, 5) * 100 + math.sin(j.time * 0.7 + k * 5) * 10
            local glow = math.max(0, math.sin(j.time * 1.1 + k * 4)) * flies
            g.setColor(1, 0.93, 0.5, glow * 0.22) g.rectangle("fill", math.floor(x) - 1, math.floor(y) - 1, 3, 3)
            g.setColor(1, 0.95, 0.65, glow) g.rectangle("fill", math.floor(x), math.floor(y), 1, 1)
        end
    end
    g.setColor(1, 1, 1)
end

function Landscape:drawMemory(j)
    local g = love.graphics
    local m = j.memory
    local a = math.min(1, j.modeTime / 1.2) * (m.leaving and math.max(0, m.leaving) or 1)
    g.setColor(0.07, 0.05, 0.10, 0.93 * a) g.rectangle("fill", 0, 0, VW, VH)
    local b = math.min(1, math.max(0, j.modeTime - 0.7) / 1.4) * (m.leaving and math.max(0, m.leaving) or 1)
    g.setColor(0.60, 0.42, 0.24, b) g.rectangle("line", 53.5, 13.5, 213, 122)
    g.setColor(1, 1, 1, b) g.draw(self.memories[m.index], 56, 16)
    g.setColor(1, 1, 1)
end

function Landscape:drawInterface(j)
    local g, l = love.graphics, j.life
    local low = l.light < 20 and math.sin(j.time * 7) > 0
    g.setColor(0.10, 0.08, 0.15, 0.38) g.rectangle("fill", 3, 3, math.floor(l:max() * 0.55) + 20, 25, 3)
    g.setColor(1, 1, 1)
    g.draw(self.props, self.q.sun, 6, 6)
    local w = math.floor(l:max() * 0.55)
    g.setColor(INK) g.rectangle("fill", 18, 7, w + 2, 7)
    if l.light > 0 then
        local fill = math.ceil(w * l.light / l:max())
        g.setColor(low and { 0.86, 0.42, 0.53 } or GOLD2) g.rectangle("fill", 19, 8, fill, 5)
        g.setColor(low and { 0.96, 0.62, 0.67 } or GOLD3) g.rectangle("fill", 19, 8, fill, 2)
    end
    g.setColor(1, 1, 1)
    for i = 1, 4 do -- leaves fill with colour as this life grows
        local x = 7 + (i - 1) * 10
        g.setColor(1.9, 1.9, 1.9) g.draw(self.props, self.q.leaf[2], x, 17) g.setColor(1, 1, 1)
        local full = i <= l.form and 1 or i == l.form + 1 and l:progress() or 0
        local h = math.floor(8 * full + 0.01)
        if h > 0 then
            g.setScissor(x, 17 + 8 - h, 8, h)
            g.draw(self.props, self.q.leaf[1], x, 17)
            g.setScissor()
        end
    end
end

function Landscape:draw(j, alpha)
    local g = love.graphics
    local target = g.getCanvas()
    local camX, camY = j.camera:at(alpha)
    local ix, iy = math.floor(camX), math.floor(camY)
    self.ix, self.iy = ix, iy

    g.setColor(1, 1, 1)
    g.setCanvas(self.back)
    if j.blend < 1 then
        self:drawBackdrop(j, camX, camY, j.wasRegion, j.wasWhen)
        g.setCanvas(self.next)
        self:drawBackdrop(j, camX, camY, j.region, j.when)
        g.setCanvas(self.back)
        g.setColor(1, 1, 1, j.blend)
        g.draw(self.next)
        g.setColor(1, 1, 1)
    else
        self:drawBackdrop(j, camX, camY, j.region, j.when)
    end
    g.setCanvas(self.front)
    g.clear(0, 0, 0, 0)
    g.push()
    g.translate(-ix, -iy)
    self:drawLand(j, ix, iy)
    g.pop()

    local mask, mx, my, mw, mh = j.healing:window(ix, iy, VW, VH)
    g.setCanvas(target)
    g.setBlendMode("alpha", "premultiplied")
    g.setShader(self.shader)
    self.shader:send("mask", mask)
    self.shader:send("maskOrigin", { mx, my })
    self.shader:send("maskSize", { mw, mh })
    self.shader:send("camera", { ix, iy })
    self.shader:send("view", { VW, VH })
    local was, now, k = HOURS[j.wasWhen], HOURS[j.when], j.blend
    self.shader:send("tint", { was[1] + (now[1] - was[1]) * k, was[2] + (now[2] - was[2]) * k, was[3] + (now[3] - was[3]) * k })
    self.shader:send("ambient", math.min(1, j.mood ^ 1.5 * 1.1))
    g.draw(self.back)
    self.shader:send("ambient", -1)
    g.draw(self.front)
    g.setShader()
    g.setBlendMode("alpha")

    g.push()
    g.translate(-ix, -iy)
    self:drawLiving(j, alpha, ix, camX)
    g.pop()
    self:drawWeather(j, camX, camY)
    if j.mode == "memory" then self:drawMemory(j)
    elseif j.mode == "ending" then
        g.setColor(0.10, 0.08, 0.15, 0.32 * math.min(1, j.modeTime))
        g.rectangle("fill", 0, 0, VW, VH)
        g.setColor(1, 1, 1)
    elseif not (j.menu and j.menu.page == "title") then self:drawInterface(j) end
    self:drawWords(j)

    if j.fade > 0 then
        g.setColor(0.10, 0.11, 0.15, j.fade)
        g.rectangle("fill", 0, 0, VW, VH)
        g.setColor(1, 1, 1)
    end
end

---------------------------------------------------------------- words

local LIFT = { creature = 38, knot = 40, heart = 92 }

function Landscape:drawWords(j)
    local g = love.graphics
    local playing = j.mode == "play" and not j.menu
    local t = j.target
    if t and playing then
        local label = Input.name("give")
        local w = math.max(11, Text.width(label) + 6)
        Text.key(label, t.x - self.ix - w / 2, t.y - self.iy - (LIFT[t.kind] or 48), j.time % 1.2 > 1)
    end

    -- A freed heart out of sight beats at the edge of the screen until it is given light.
    if j.waiting and playing and (j.waiting.x < self.ix + 10 or j.waiting.x > self.ix + VW - 10) then
        local left = j.waiting.x < self.ix
        local beat = math.sin(j.time * 5) > 0.3 and 1 or 0
        local x, y = left and 12 or VW - 21, 84
        g.setColor(INK) g.rectangle("fill", x - 3, y - 3, 15, 15)
        g.setColor(0.96, 0.62, 0.67)
        for row, w in ipairs({ { 1, 3, 5, 3 }, { 0, 9 }, { 0, 9 }, { 1, 7 }, { 2, 5 }, { 3, 3 }, { 4, 1 } }) do
            for i = 1, #w, 2 do g.rectangle("fill", x + w[i], y + row - 1 - beat, w[i + 1], 1) end
        end
        for i = 0, 3 do g.rectangle("fill", left and x - 5 - i - beat or x + 14 + i + beat, y + 1 + i - 0, 1, 7 - i * 2) end
        g.setColor(1, 1, 1)
    end

    if j.lesson and playing then
        local l, total = j.lesson, 0
        for _, k in ipairs(l.keys) do total = total + math.max(11, Text.width(Input.name(k)) + 6) + 4 end
        local word = l.word and Text.width(l.word) + 4 or 0
        local x = j.player.x + 5 - self.ix - (total + word - 4) / 2
        x = math.max(4, math.min(VW - total - word, x))
        local y = j.player.y - self.iy - 30
        if l.word then Text.print(l.word, x, y + 2) x = x + word end
        for i, k in ipairs(l.keys) do
            x = x + Text.key(Input.name(k), x, y, math.floor(l.t * 1.6) % (#l.keys + 1) == i) + 4
        end
    end

    if j.banner and not j.menu then
        local b = j.banner
        local alpha = math.min(1, b.left * 1.5, (b.full - b.left) * 2)
        g.setColor(0.10, 0.08, 0.15, 0.55 * alpha)
        g.rectangle("fill", 0, 32, VW, 38)
        Text.center(b.title, 0, 36, VW, nil, alpha, 2)
        Text.center(b.text, 0, 56, VW, nil, alpha)
    end
    if j.hint and playing then
        local alpha = math.min(1, j.hint.left * 1.5, (6.5 - j.hint.left) * 2)
        local w = Text.width(j.hint.text) + 14
        g.setColor(0.10, 0.08, 0.15, 0.55 * alpha)
        g.rectangle("fill", math.floor((VW - w) / 2), 161, w, 14)
        Text.center(j.hint.text, 0, 164, VW, nil, alpha)
    end

    if j.mode == "gift" then
        g.setColor(0.10, 0.08, 0.15, 0.55)
        g.rectangle("fill", 0, 42, VW, 78)
        Text.center("Your tree offers a gift to the next seed", 0, 48, VW)
        local n = #j.offers
        for i, gift in ipairs(j.offers) do
            local cw, ch = 128, 34
            local x, y = math.floor(VW / 2 + (i - (n + 1) / 2) * 138 - cw / 2), 62
            local on = i == j.choice
            g.setColor(on and GOLD3 or { 0.45, 0.42, 0.50 }) g.rectangle("fill", x, y, cw, ch)
            g.setColor(on and { 0.24, 0.17, 0.30 } or { 0.14, 0.11, 0.19 }) g.rectangle("fill", x + 1, y + 1, cw - 2, ch - 2)
            Text.center(gift.name, x, y + 6, cw, on and GOLD3 or nil, on and 1 or 0.7)
            Text.center(gift.text, x, y + 19, cw, nil, on and 1 or 0.7)
        end
        local x = 122
        if n > 1 then x = 104 x = x + Text.key(Input.name("left"), x, 102) + 3 x = x + Text.key(Input.name("right"), x, 102) + 12 end
        x = x + Text.key(Input.name("jump"), x, 102) + 4
        Text.print("accept", x, 104)
    elseif j.mode == "memory" then
        local b = math.min(1, math.max(0, j.modeTime - 1.6)) * (j.memory.leaving and math.max(0, j.memory.leaving) or 1)
        Text.center(j.memory.text, 20, 145, VW - 40, nil, b)
        if j.modeTime > 4 and not j.memory.leaving then Text.key(Input.name("jump"), VW - 42, 162) end
    elseif j.mode == "ending" and j.cards[j.card] then
        local card = j.cards[j.card]
        local b = math.min(1, j.cardTime * 1.2, math.max(0, 6 - j.cardTime) * 1.5)
        g.setColor(0.10, 0.08, 0.15, 0.55 * b)
        g.rectangle("fill", 0, 54, VW, card[2] and 74 or 58)
        local used = Text.center(card[1], 20, 62, VW - 40, nil, b, 2)
        if card[2] then Text.center(card[2], 40, 66 + used, VW - 80, nil, b) end
    end
end

return Landscape
