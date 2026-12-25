-- A woken creature: keeps the player company for a while and lends its gift,
-- then settles down (or flies off) where it is.
local Companion = {}
Companion.__index = Companion

local TS, GRAVITY = 16, 620
local STAY = 75 -- seconds of company

-- What each one does for you. Journey reads `help`; the numbers here shape how it moves.
Companion.KINDS = {
    rabbit = { lends = "Light drifts to you from further away.", help = "Rabbit: light drifts to you from further away.", hop = 14, pause = 0.18, speed = 150 },
    fox = { lends = "Sniffs out buried light for you.", help = "Fox: it sniffs out buried light for you.", hop = 5, pause = 0, speed = 165 },
    frog = { lends = "You jump higher.", help = "Frog: you jump higher.", hop = 26, pause = 0.3, speed = 150 },
    deer = { lends = "Grey land takes half as much.", help = "Deer: grey land takes half as much from you.", hop = 9, pause = 0.02, speed = 170 },
    owl = { lends = "The land heals beneath its wings.", help = "Owl: the land heals beneath its wings.", flies = true, height = 46, sway = 26 },
    swallow = { lends = "Jump once more in the air.", help = "Swallow: you can jump once more in the air.", flies = true, height = 26, sway = 34 },
}

function Companion.new(species, x, y, longer, place)
    return setmetatable({ species = species, kind = Companion.KINDS[species], x = x, y = y, vx = 0, vy = 0, rest = 0.5, facing = 1,
        left = STAY * (longer or 1), grounded = true, place = place or 1, time = 0 }, Companion)
end

function Companion:following() return self.left > 0 end

-- Returns "lost" when it had to catch up out of sight, "gone" when it has left for good.
function Companion:update(dt, world, player)
    self.left = self.left - dt
    self.rest = self.rest - dt
    self.time = self.time + dt
    local px, feet = player.x + player.w / 2, player.y + player.h
    if not self:following() and math.abs(px - self.x) > 420 then return "gone" end
    if self.kind.flies then return self:fly(dt, px, feet, player) end

    local goal = self:following() and px - player.facing * (6 + 14 * self.place) or self.x
    local dx = goal - self.x
    if self.grounded and self.rest <= 0 and math.abs(dx) > 14 then
        self.facing = dx > 0 and 1 or -1
        self.vx = self.facing * math.min(self.kind.speed, math.abs(dx) * 2.6 + 30)
        -- Hop high enough for whatever is just ahead.
        local here, rise = self.y, self.kind.hop
        for step = 1, 3 do
            local top = world:top(math.floor((self.x + self.facing * step * TS) / TS))
            if top then if top * TS < here then rise = math.max(rise, here - top * TS + 12) end
            else rise = math.max(rise, 22) end
        end
        self.vy = -math.sqrt(2 * GRAVITY * math.min(rise, 100))
        self.grounded = false
    end

    if not self.grounded then
        self.vy = self.vy + GRAVITY * dt
        local nx = self.x + self.vx * dt
        local wall = world:top(math.floor(nx / TS))
        if not wall or self.y <= wall * TS + 2 then self.x = nx end
        self.y = self.y + self.vy * dt
        local top = world:top(math.floor(self.x / TS))
        if top and self.vy > 0 and self.y >= top * TS then
            self.y, self.vy, self.vx = top * TS, 0, 0
            self.grounded, self.rest = true, self.kind.pause * (0.3 + math.random())
        end
    end

    if self:following() and (math.abs(px - self.x) > 230 or self.y > feet + 130) and player.grounded then
        local top = world:top(math.floor(px / TS))
        if top then
            self.x, self.y, self.vx, self.vy = px, top * TS, 0, 0
            self.grounded, self.rest = true, 0.4
            return "lost"
        end
    elseif not self:following() and self.y > feet + 400 then return "gone" end
end

function Companion:fly(dt, px, feet, player)
    self.grounded = false
    local k = self.kind
    local gx = px - player.facing * 12 * self.place + math.sin(self.time * 1.3) * k.sway
    local gy = feet - k.height + math.sin(self.time * 2.1) * 8
    if not self:following() then gx, gy = self.x + 90, self.y - 80 end -- away over the hills
    local dx = gx - self.x
    if math.abs(dx) > 5 then self.facing = dx > 0 and 1 or -1 end
    self.x = self.x + dx * (1 - math.exp(-2.6 * dt))
    self.y = self.y + (gy - self.y) * (1 - math.exp(-3 * dt))
    if not self:following() and self.y < feet - 260 then return "gone" end
end

return Companion
