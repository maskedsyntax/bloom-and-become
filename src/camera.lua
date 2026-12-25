local Camera = {}
Camera.__index = Camera

function Camera.new(viewW, viewH)
    return setmetatable({ lift = 0, pan = 0, w = viewW, h = viewH, x = 0, y = 0, px = 0, py = 0, look = 0, floorY = 0 }, Camera)
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

function Camera:target(player, mapW, mapH)
    local x = player.x + player.w / 2 + self.look + self.pan - self.w / 2
    local y = self.floorY - self.h * 0.64 - self.lift
    return clamp(x, 0, mapW - self.w), clamp(y, 0, mapH - self.h)
end

function Camera:snap(player, mapW, mapH)
    self.look = 0
    self.floorY = player.y + player.h
    self.x, self.y = self:target(player, mapW, mapH)
    self.px, self.py = self.x, self.y
end

function Camera:update(dt, player, mapW, mapH)
    self.px, self.py = self.x, self.y
    local moving = math.abs(player.vx) > 20
    local want = moving and player.facing * 30 or self.look
    self.look = self.look + (want - self.look) * (1 - math.exp(-2.2 * dt))

    -- Stay level during ordinary jumps; follow only landings, climbs and big moves.
    local feet = player.y + player.h
    if self.hold then
        self.floorY = self.hold
    elseif player.grounded or player.climbing or player.gliding then
        self.floorY = feet
    else
        self.floorY = clamp(self.floorY, feet - 20, feet + 56)
    end

    local tx, ty = self:target(player, mapW, mapH)
    self.x = self.x + (tx - self.x) * (1 - math.exp(-9 * dt))
    self.y = self.y + (ty - self.y) * (1 - math.exp(-6 * dt))
end

function Camera:at(alpha)
    return self.px + (self.x - self.px) * alpha, self.py + (self.y - self.py) * alpha
end

return Camera
