-- A plain room for judging movement. Each stretch exercises one thing.
local Tilemap = require("src.world.tilemap")
local Player = require("src.player")
local Hero = require("src.hero")
local Particles = require("src.particles")
local Camera = require("src.camera")

local TestRoom = {}
TestRoom.__index = TestRoom

local TS = Tilemap.SIZE
local FLOOR = 18
local DUST = { 0.80, 0.77, 0.70 }

function TestRoom.buildMap()
    local m = Tilemap.new(146, 24)
    local function ground(x, w, top)
        m:fill(x, top or FLOOR, w, m.h - (top or FLOOR), "#")
    end

    ground(0, 30)                       -- run, then low and high steps
    ground(17, 3, FLOOR - 1)
    ground(20, 4, FLOOR - 3)
    ground(32, 4)                       -- gaps of 2, 3 and 4 tiles
    ground(39, 4)
    ground(47, 38)
    m:fill(52, 16, 5, 1, "-")           -- platforms to jump up and drop through
    m:fill(53, 14, 5, 1, "-")
    m:fill(52, 12, 5, 1, "-")
    m:set(63, FLOOR - 1, "o")           -- bounce flower up to a tall ledge
    ground(65, 5, FLOOR - 4)
    ground(78, 7, 11)                   -- climb the vine
    m:fill(77, 9, 1, 8, "|")
    ground(98, 10)                      -- long glide down
    m:fill(103, 7, 3, 11, "^")          -- updraft to a high ledge
    m:fill(107, 9, 7, 1, "#")
    m:fill(114, 5, 8, 12, ">")          -- tailwind over a gap
    ground(122, 24)
    m:fill(127, 15, 3, 1, "#")          -- free play
    m:fill(132, 13, 3, 1, "#")
    m:fill(137, 15, 3, 1, "-")
    m:set(141, FLOOR - 1, "o")
    return m
end

local SIGNS = {
    { 5, 13, "Run: A / D or arrows" },
    { 19, 11, "Tap jump for a hop,\nhold for a high jump" },
    { 36, 12, "Jump the gaps" },
    { 54, 9, "Down + jump\nto drop through" },
    { 63, 12, "Bounce" },
    { 75, 7, "Climb: hold W / Up" },
    { 90, 9, "Hold jump to glide" },
    { 104, 13, "Glide in the updraft" },
    { 118, 7, "Glide with the wind" },
    { 134, 10, "Play freely" },
}

function TestRoom.new()
    local self = setmetatable({}, TestRoom)
    self.map = TestRoom.buildMap()
    self.player = Player.new(3 * TS, FLOOR * TS - 14)
    self.hero = Hero.new()
    self.particles = Particles.new()
    self.camera = Camera.new(320, 180)
    self.camera:snap(self.player, self.map.w * TS, self.map.h * TS)
    self.flowerHit = {}
    self.fade = 0
    self.time = 0
    self.font = love.graphics.newFont(20)
    return self
end

function TestRoom:step(dt, input)
    self.time = self.time + dt
    self.fade = math.max(0, self.fade - dt * 3)
    local p = self.player
    p:update(dt, input, self.map)
    self.hero:update(dt, p)

    local cx, feet = p.x + p.w / 2, p.y + p.h
    for _, e in ipairs(p.events) do
        if e.name == "jump" then
            self.particles:spawn(cx, feet, DUST, 5, { speed = 26, vy = -6 })
        elseif e.name == "land" and e.value > 90 then
            local n = math.floor(e.value / 45)
            self.particles:spawn(cx - 4, feet - 1, DUST, n, { speed = 16, vx = -28, vy = -8 })
            self.particles:spawn(cx + 4, feet - 1, DUST, n, { speed = 16, vx = 28, vy = -8 })
        elseif e.name == "skid" then
            if math.random() < 0.4 then
                self.particles:spawn(cx, feet - 1, DUST, 1, { speed = 14, vy = -12 })
            end
        elseif e.name == "bounce" then
            self.flowerHit[e.value[1]] = 1
            self.particles:spawn(cx, feet, { 1, 0.72, 0.80 }, 12, { speed = 60, vy = -20, gravity = 120 })
        end
    end
    for k, v in pairs(self.flowerHit) do self.flowerHit[k] = v * math.exp(-7 * dt) end
    self.particles:update(dt)

    if p.y > self.map.h * TS + 24 then
        p:respawn()
        self.camera:snap(p, self.map.w * TS, self.map.h * TS)
        self.fade = 1
    end
    self.camera:update(dt, p, self.map.w * TS, self.map.h * TS)
end

function TestRoom:keypressed(key)
    if key == "r" then
        self.player:place(3 * TS, FLOOR * TS - 14)
        self.camera:snap(self.player, self.map.w * TS, self.map.h * TS)
    end
end

function TestRoom:drawTile(tx, ty, t)
    local g = love.graphics
    local x, y = tx * TS, ty * TS
    if t == "#" then
        g.setColor(0.33, 0.35, 0.42)
        g.rectangle("fill", x, y, TS, TS)
        if self.map:get(tx, ty - 1) ~= "#" then
            g.setColor(0.62, 0.66, 0.68)
            g.rectangle("fill", x, y, TS, 3)
        end
    elseif t == "-" then
        g.setColor(0.62, 0.50, 0.40)
        g.rectangle("fill", x, y, TS, 4)
    elseif t == "|" then
        g.setColor(0.36, 0.60, 0.36)
        g.rectangle("fill", x + 7, y, 2, TS)
        g.rectangle("fill", x + (ty % 2 == 0 and 3 or 9), y + 5, 4, 3)
    elseif t == "o" then
        local dip = math.floor((self.flowerHit[tx] or 0) * 5)
        g.setColor(0.36, 0.60, 0.36)
        g.rectangle("fill", x + 7, y + 10, 2, 6)
        g.setColor(0.93, 0.46, 0.58)
        g.rectangle("fill", x + 1, y + 7 + dip, 14, 4)
        g.setColor(1, 0.80, 0.48)
        g.rectangle("fill", x + 5, y + 6 + dip, 6, 2)
    elseif t == "^" then
        g.setColor(1, 1, 1, 0.35)
        local o = (self.time * 50 + tx * 7) % TS
        g.rectangle("fill", x + (tx * 5) % 13, y + math.floor(TS - o), 1, 5)
    elseif t == ">" or t == "<" then
        if (tx + ty) % 2 == 0 then
            g.setColor(1, 1, 1, 0.35)
            local o = (self.time * 60 + ty * 9) % TS
            if t == "<" then o = TS - o end
            g.rectangle("fill", x + math.floor(o), y + (ty * 7) % 13, 6, 1)
        end
    end
end

function TestRoom:draw(alpha)
    local g = love.graphics
    local camX, camY = self.camera:at(alpha)
    local ix, iy = math.floor(camX), math.floor(camY)
    self.drawX, self.drawY = ix, iy

    g.clear(0.71, 0.77, 0.80)
    g.setColor(0.65, 0.71, 0.75)
    for i = -1, 6 do
        g.rectangle("fill", i * 64 - math.floor(camX * 0.3) % 64, 60 + (i % 2) * 14, 34, 180)
    end

    g.push()
    g.translate(-ix, -iy)
    for ty = math.floor(iy / TS), math.floor((iy + 180) / TS) do
        for tx = math.max(0, math.floor(ix / TS)), math.min(self.map.w - 1, math.floor((ix + 320) / TS)) do
            local t = self.map:get(tx, ty)
            if t ~= "." then self:drawTile(tx, ty, t) end
        end
    end

    -- Horizontally, round relative to the camera so the hero never jitters while it follows.
    local p = self.player
    local x = p.px + (p.x - p.px) * alpha
    local y = p.py + (p.y - p.py) * alpha
    self.hero:draw(p, ix + math.floor(x - camX + 0.5), math.floor(y + 0.5))
    self.particles:draw()
    g.pop()

    if self.fade > 0 then
        g.setColor(0.10, 0.11, 0.15, self.fade)
        g.rectangle("fill", 0, 0, 320, 180)
    end
    g.setColor(1, 1, 1)
end

-- Crisp text, drawn at the window's own resolution.
function TestRoom:drawOverlay(scale, ox, oy)
    local g = love.graphics
    g.setFont(self.font)
    g.setColor(0.17, 0.19, 0.25)
    for _, s in ipairs(SIGNS) do
        local x = ox + (s[1] * TS + 8 - self.drawX) * scale
        local y = oy + (s[2] * TS - self.drawY) * scale
        g.printf(s[3], math.floor(x - 200), math.floor(y), 400, "center")
    end
    g.print("R: back to start    F11: fullscreen    Esc: quit", ox + 12, oy + 8)
    g.setColor(1, 1, 1)
end

return TestRoom
