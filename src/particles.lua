local Particles = {}
Particles.__index = Particles

local MAX = 400

function Particles.new()
    return setmetatable({ pool = {} }, Particles)
end

-- opts: speed, vx, vy, gravity, life, size
function Particles:spawn(x, y, color, count, opts)
    opts = opts or {}
    local speed = opts.speed or 40
    for _ = 1, count or 10 do
        if #self.pool >= MAX then return end
        local angle, force = math.random() * math.pi * 2, math.random() * speed
        local life = (opts.life or 0.4) * (0.6 + math.random() * 0.8)
        self.pool[#self.pool + 1] = {
            x = x, y = y,
            dx = math.cos(angle) * force + (opts.vx or 0),
            dy = math.sin(angle) * force + (opts.vy or 0),
            gravity = opts.gravity or 0,
            life = life, maxLife = life,
            color = color or { 1, 1, 1 },
            size = opts.size or 2,
        }
    end
end

function Particles:update(dt)
    for i = #self.pool, 1, -1 do
        local p = self.pool[i]
        p.dy = p.dy + p.gravity * dt
        p.x, p.y = p.x + p.dx * dt, p.y + p.dy * dt
        p.life = p.life - dt
        if p.life <= 0 then
            self.pool[i] = self.pool[#self.pool]
            self.pool[#self.pool] = nil
        end
    end
end

function Particles:draw()
    for _, p in ipairs(self.pool) do
        local size = p.life / p.maxLife > 0.4 and p.size or 1
        love.graphics.setColor(p.color)
        love.graphics.rectangle("fill", math.floor(p.x), math.floor(p.y), size, size)
    end
    love.graphics.setColor(1, 1, 1)
end

return Particles
