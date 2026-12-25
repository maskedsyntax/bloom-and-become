-- Chooses and draws the hero's animation frame from what the player is doing.
local Hero = {}
Hero.__index = Hero

local W, H = 28, 32
local STRIDE = 7 -- pixels travelled per run frame

function Hero.new()
    local self = setmetatable({ time = 0, quads = {}, runFrame = 0 }, Hero)
    if not love.graphics then return self end
    self.images = {}
    for form = 1, 4 do self.images[form] = love.graphics.newImage("assets/sprites/player/hero_" .. form .. ".png") end
    for i = 0, 19 do
        self.quads[i + 1] = love.graphics.newQuad((i % 10) * W, math.floor(i / 10) * H, W, H, self.images[1]:getDimensions())
    end
    return self
end

-- Returns true on the moment a foot touches the ground.
function Hero:update(dt, p)
    self.time = self.time + dt
    local t = self.time
    local before = self.runFrame
    self.runFrame = math.floor(p.runPhase / STRIDE) % 6
    local running = p.grounded and math.abs(p.vx) > 14

    if p.climbing then
        self.frame = 19 + math.floor(p.y / 7) % 2
    elseif p.grounded then
        if p.squash > 0.10 then self.frame = 16
        elseif running then self.frame = 6 + self.runFrame
        elseif t % 3.7 < 0.13 then self.frame = 5
        else self.frame = 1 + math.floor(t * 3.2) % 4 end
    elseif p.gliding then self.frame = 17 + math.floor(t * 5) % 2
    elseif p.vy < -70 then self.frame = 12
    elseif p.vy < 60 then self.frame = 13
    else self.frame = 14 + math.floor(t * 9) % 2 end

    return running and before ~= self.runFrame and self.runFrame % 3 == 0
end

-- x, y: top-left of the player's body on the canvas
function Hero:draw(p, x, y, form)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(self.images[form or 1], self.quads[self.frame or 1], x + p.w / 2, y + p.h, 0, p.facing, 1, W / 2, H)
end

return Hero
