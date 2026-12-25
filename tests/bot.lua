-- An automated player for the endless journey: heads right, jumps what it can,
-- wakes sleeping flowers when a wall is too tall, and tries something else when stuck.
local Bot = {}
Bot.__index = Bot
local TS = 16

function Bot.new(seed, opts)
    return setmetatable({ rng = love.math.newRandomGenerator(seed or 1), best = 0, since = 0, t = 0, opts = opts or {},
        stats = { falls = 0, roots = 0, woken = 0, stuck = 0 } }, Bot)
end

-- Stands the player beside each knot, then the heart. That a newborn can really get there is
-- proven piece by piece in run.lua; this only has to see what happens next.
function Bot:tendHeart(j)
    local p, goal = j.player, nil
    j.world:each(function(t)
        if t.kind == "heart" and not t.done and (not self.opts.stretch or j.world.gen.list[t.piece].stretch == self.opts.stretch) and t.x < p.x + 200 and t.x > p.x - 500 then
            j.world:each(function(k) if k.kind == "knot" and k.piece == t.piece and not k.done then goal = goal or k end end)
            goal = goal or t
        end
    end)
    if not goal then return false end
    if math.abs(goal.x - p.x) > 20 or math.abs(goal.y - p.y - p.h) > 20 then p:place(goal.x - 5, goal.y - p.h) end
    j.life.light = math.max(j.life.light, 50)
    return true
end

function Bot:poll(j)
    self.t = self.t + 1
    local p, w = j.player, j.world
    local s = {}
    if j.mode == "gift" then
        s.leftPressed, s.rightPressed = self.t % 90 == 0, self.t % 90 == 45
        s.jumpPressed = self.t % 200 == 0
        return s
    elseif j.mode == "memory" or j.mode == "ending" then
        s.jumpPressed = not self.opts.slow and self.t % 60 == 0
        return s
    elseif j.mode ~= "play" then return s end
    if self.opts.hearts and self:tendHeart(j) then
        s.givePressed = self.t % 20 == 0
        return s
    end

    local x = p.x + p.w
    if x > self.best + 8 then self.best, self.since = x, 0 else self.since = self.since + 1 end
    if self.since == 120 * 8 then self.stats.stuck = self.stats.stuck + 1 end

    if self.opts.rootAt and j.life.given >= self.opts.rootAt and j:standingOnLand() then
        s.root = true
        return s
    end

    local dir = 1
    if self.since > 120 * 3 then -- back up, then try again
        local phase = (self.since % 480)
        if phase < 100 + self.rng:random(60) then dir = -1 end
    end
    s.right, s.left = dir == 1, dir == -1

    local feet = p.y + p.h
    local front = dir == 1 and p.x + p.w or p.x
    local here = math.floor(feet / TS + 0.1)
    local near = w:top(math.floor((front + dir * 5) / TS))
    local wall = w:top(math.floor((front + dir * 18) / TS))
    local gap = p.grounded and not near and w:get(math.floor((front + dir * 5) / TS), here) ~= "-"
    local step = wall and wall < here and here - wall <= 2

    if p.grounded and (gap or step) then s.jump, s.jumpPressed = true, true end
    -- Keep hold of a jump on the way up, and steer to land on boughs instead of past them.
    if not p.grounded then
        s.jump = p.vy < 0
        local cx = math.floor((p.x + p.w / 2) / TS)
        local under = w:top(cx)
        if p.vy > 0 and under and under >= here and not w:top(cx + dir) then -- small island: brake over it
            s.right, s.left = p.vx < -10, p.vx > 10
        end
        if p.vy > 40 and not w:top(cx) then
            for ty = here, here + 5 do
                if w:get(cx, ty) == "-" then s.right, s.left = p.vx < -10, p.vx > 10 end
            end
        end
    end

    -- Rising air: jump into it and hold on until it has carried us level with what is ahead.
    if w:get(math.floor((p.x + p.w / 2) / TS), here - 1) == "^" and wall and wall < here then
        if p.grounded then s.jump, s.jumpPressed = true, true end
        s.jump = true
    end

    local close = j.target and math.abs(j.target.x - p.x - 5) < 14
    if close and j.target ~= self.gave and (j.target.kind == "flower" or (self.opts.generous and j.life.light > 45)) then
        self.gave = j.target
        self.stats.woken = self.stats.woken + 1
        s.givePressed = true
    elseif self.opts.generous and j.life.form == 4 and j.life.light > 70 and j.near < 0.6 and not j.target then
        s.givePressed = true
    end
    return s
end

return Bot
