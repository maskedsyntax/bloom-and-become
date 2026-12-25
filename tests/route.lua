-- An automated player that crosses a scene from left to right, one goal at a time.
-- Each leg: run until x (in tiles); `jumps` are take-off points; `hold` keeps jump held.
local Route = {}
Route.__index = Route

local ROUTES = {}
ROUTES.testroom = {
    { to = 27, jumps = { 15.6, 18.6 }, name = "steps" },
    { to = 48.5, jumps = { 29.4, 35.4, 42.4 }, name = "gaps" },
    { to = 66, name = "bounce", jumps = {} },
    { to = 76.95, name = "to vine", jumps = {} },
    { climb = 10.2, name = "vine" },
    { to = 99, jumps = { 84.4 }, name = "glide" },
    { to = 104, jumps = {}, name = "to updraft" },
    { rise = 7, name = "updraft" },
    { to = 110, name = "ledge", jumps = {}, hold = true },
    { to = 124, name = "tailwind", jumps = { 113.4 } },
}

function Route.new(name) return setmetatable({ legs = ROUTES[name], i = 1, t = 0, done = {} }, Route) end

function Route:poll(scene)
    local p, leg = scene.player, self.legs[self.i]
    local s = {}
    if not leg then self.finished = true return s end
    self.t = self.t + 1
    local x, y = (p.x + p.w / 2) / 16, (p.y + p.h) / 16
    local nextLeg = false

    if leg.climb then
        s.up = true
        nextLeg = y <= leg.climb
    elseif leg.rise then
        s.jump = true
        s.jumpPressed = p.grounded
        nextLeg = y <= leg.rise + 1.2
    else
        s.right = true
        s.jump = leg.hold or (not p.grounded and (p.vy < 0 or not leg.noGlide))
        for _, j in ipairs(leg.jumps) do
            if p.grounded and x >= j and not self.done[j] then
                self.done[j] = true
                s.jump, s.jumpPressed = true, true
            end
        end
        nextLeg = x >= leg.to
    end
    if nextLeg then
        self.i, self.t = self.i + 1, 0
    elseif self.t > 120 * 12 then
        self.stuck = leg.name
    end
    return s
end

return Route
