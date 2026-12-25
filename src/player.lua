local T = require("src.tuning")
local Tilemap = require("src.world.tilemap")

local Player = {}
Player.__index = Player

local TS = Tilemap.SIZE

function Player.new(x, y)
    local self = setmetatable({
        w = 10, h = 14,
        abilities = { climb = true, glide = true },
        jumpBoost = 1, glideEase = 1, -- gifts from earlier lives
        airJumps = 0, airLeft = 0,    -- lent by a swallow
        facing = 1,
        events = {}, -- what happened this step, for effects and sound
    }, Player)
    self:place(x, y)
    self.safeX, self.safeY = x, y
    return self
end

-- Teleport without smoothing or leftover motion.
function Player:place(x, y)
    self.x, self.y = x, y
    self.px, self.py = x, y
    self.vx, self.vy = 0, 0
    self.grounded, self.climbing, self.gliding = false, false, false
    self.coyote, self.buffer, self.regrab, self.dropping = 0, 0, 0, 0
    self.canCut = false
    self.squash = 0 -- >0 is wide and flat, <0 is tall and thin
    self.runPhase = 0
end

function Player:respawn()
    self:place(self.safeX, self.safeY)
end

function Player:emit(name, value)
    self.events[#self.events + 1] = { name = name, value = value }
end

local function approach(v, target, amount)
    if v < target then return math.min(v + amount, target) end
    return math.max(v - amount, target)
end

function Player:centerTile(map)
    return map:at(self.x + self.w / 2, self.y + self.h / 2)
end

function Player:update(dt, input, map)
    self.px, self.py = self.x, self.y
    self.events = {}
    self.coyote = math.max(0, self.coyote - dt)
    self.buffer = math.max(0, self.buffer - dt)
    self.regrab = math.max(0, self.regrab - dt)
    self.dropping = math.max(0, self.dropping - dt)
    self.squash = self.squash * math.exp(-11 * dt)

    local dir = (input.right and 1 or 0) - (input.left and 1 or 0)
    if dir ~= 0 then self.facing = dir end

    local onVine = self.abilities.climb and self:centerTile(map) == Tilemap.VINE
    if input.jumpPressed or (input.upPressed and not onVine) then
        self.buffer = T.bufferTime
    end

    if self.climbing and not onVine then self.climbing = false end
    if onVine and not self.climbing and self.regrab == 0
        and (input.up or (input.down and not self.grounded)) then
        self.climbing = true
        self.vx, self.vy = 0, 0
        self.canCut = false
        self:emit("grab")
    end

    if self.climbing then
        self:climb(dt, input, dir, map)
    else
        self:run(dt, dir, map)
        self:fall(dt, input, map)
    end
    self:tryJump(input, map)

    self:moveX(self:drift(map) * dt + self.vx * dt, map)
    self:moveY(self.vy * dt, map)
    self:bounce(map)

    if self.grounded then
        self.runPhase = self.runPhase + math.abs(self.vx) * dt
    end
end

function Player:run(dt, dir, map)
    local turning = dir ~= 0 and self.vx * dir < 0
    self.onIce = self.grounded and map:slick(self.x + self.w / 2)
        and map:at(self.x + self.w / 2, self.y + self.h + 1) == Tilemap.SOLID
    local target = dir * (self.onIce and T.iceSpeed or T.runSpeed)
    local rate
    if self.onIce then
        rate = dir == 0 and T.iceFriction or turning and T.iceTurn or T.iceAccel
    elseif not self.grounded and dir ~= 0 and self.vx * dir > T.runSpeed then
        rate = T.carryDrag
    elseif self.grounded then
        rate = dir == 0 and T.groundFriction or turning and T.groundTurn or T.groundAccel
    else
        rate = dir == 0 and T.airFriction or turning and T.airTurn or T.airAccel
    end
    if turning and self.grounded and math.abs(self.vx) > T.runSpeed * 0.8 then
        self:emit("skid")
    end
    self.vx = approach(self.vx, target, rate * dt)
end

function Player:fall(dt, input, map)
    local held = input.jump or input.up

    if self.canCut and self.vy < 0 and not held then
        self.vy = self.vy * T.jumpCut
        self.canCut = false
    end

    local wasGliding = self.gliding
    self.gliding = self.abilities.glide and held and not self.grounded
        and (self.vy > 0 or (wasGliding and self:centerTile(map) == Tilemap.UPDRAFT))
    if self.gliding and not wasGliding then self:emit("glide") end

    if self.gliding then
        if self:centerTile(map) == Tilemap.UPDRAFT then
            self.vy = approach(self.vy, -T.updraftSpeed, T.updraftAccel * dt)
        elseif self.vy > T.glideFall * self.glideEase then
            self.vy = approach(self.vy, T.glideFall * self.glideEase, T.glideBrake * dt)
        else
            self.vy = math.min(self.vy + T.gravity * 0.5 * dt, T.glideFall * self.glideEase)
        end
        return
    end

    local g = self.vy > 0 and T.fallGravity or T.gravity
    if held and not self.grounded and math.abs(self.vy) < T.apexSpeed then
        g = g * T.apexGravity
    end
    if held and not self.grounded and self:centerTile(map) == Tilemap.UPDRAFT then g = g * T.updraftGravity end
    self.vy = math.min(self.vy + g * dt, T.maxFall)
end

function Player:climb(dt, input, dir, map)
    self.gliding = false
    self.vy = ((input.down and 1 or 0) - (input.up and 1 or 0)) * T.climbSpeed
    self.vx = dir * T.climbSideSpeed
    if dir == 0 then
        -- Settle onto the middle of the vine.
        local cx = self.x + self.w / 2
        local vineX = (math.floor(cx / TS) + 0.5) * TS
        self.vx = math.max(-60, math.min(60, (vineX - cx) * 10))
    end
    -- Stop at the top of the vine instead of slipping off it.
    if self.vy < 0 and map:at(self.x + self.w / 2, self.y + self.h / 2 + self.vy * dt) ~= Tilemap.VINE then
        self.vy = 0
    end
end

function Player:tryJump(input, map)
    if self.grounded or self.climbing then self.airLeft = self.airJumps end
    if self.buffer == 0 then return end

    if self.grounded and input.down
        and not map:hitsSolid(self.x, self.y + 1, self.w, self.h) then
        self.buffer, self.coyote = 0, 0
        self.grounded = false
        self.dropping = 0.15
        return
    end

    if self.grounded or self.coyote > 0 or self.climbing then
        if self.climbing then self.regrab = T.regrabDelay end
        self.vy = -T.jumpSpeed * self.jumpBoost
        self.buffer, self.coyote = 0, 0
        self.grounded, self.climbing = false, false
        self.canCut = true
        self.squash = -0.28
        self:emit("jump")
    elseif input.jumpPressed and self.airLeft > 0 and not map:hitsSolid(self.x, self.y + 18, self.w, self.h) then
        self.airLeft = self.airLeft - 1
        self.vy = -T.jumpSpeed * 0.92 * self.jumpBoost
        self.buffer, self.canCut, self.gliding = 0, true, false
        self.squash = -0.28
        self:emit("airjump")
    end
end

-- Sideways push from wind, kept apart from the player's own speed.
function Player:drift(map)
    if self.grounded or self.climbing then return 0 end
    local tile = self:centerTile(map)
    local push = self.gliding and T.windPushGlide or T.windPush
    if tile == Tilemap.WIND_RIGHT then return push end
    if tile == Tilemap.WIND_LEFT then return -push end
    return 0
end

function Player:moveX(dx, map)
    if dx == 0 then return end
    local nx = self.x + dx
    local hit, tx, ty = map:hitsSolid(nx, self.y, self.w, self.h)
    if not hit then
        self.x = nx
        return
    end

    -- Feet almost cleared the ledge: help the player up.
    local lift = self.y + self.h - ty * TS
    if not self.grounded and self.vy >= 0 and lift > 0 and lift <= T.ledgeNudge
        and not map:hitsSolid(nx, self.y - lift, self.w, self.h) then
        self.x, self.y = nx, self.y - lift
        return
    end

    self.x = dx > 0 and tx * TS - self.w or (tx + 1) * TS
    self.vx = 0
end

function Player:moveY(dy, map)
    local wasGrounded = self.grounded
    local impact = self.vy
    local ny = self.y + dy
    local hit, _, ty = map:hitsSolid(self.x, ny, self.w, self.h)
    self.grounded = false

    if dy < 0 then
        if not hit then
            self.y = ny
        else
            for i = 1, T.cornerNudge do
                for _, side in ipairs({ -i, i }) do
                    if not map:hitsSolid(self.x + side, ny, self.w, self.h) then
                        self.x, self.y = self.x + side, ny
                        return
                    end
                end
            end
            self.y = (ty + 1) * TS
            self.vy = 0
        end
    else
        local top = hit and ty * TS or nil
        if not top and self.dropping == 0 and not self.climbing then
            top = map:onewayBetween(self.x, self.w, self.y + self.h, ny + self.h)
        end
        if top then
            self.y = top - self.h
            self.vy = 0
            self.grounded, self.climbing, self.gliding = true, false, false
            self.canCut = false
        else
            self.y = ny
        end
    end

    if self.grounded then
        if not wasGrounded then
            self.squash = math.min(0.32, impact / T.maxFall * 0.34)
            self:emit("land", impact)
        end
        -- Remember solid footing with both feet planted, for returning after a fall.
        local feet = self.y + self.h + 1
        if map:at(self.x - 4, feet) == Tilemap.SOLID
            and map:at(self.x + self.w + 4, feet) == Tilemap.SOLID then
            self.safeX, self.safeY = self.x, self.y
        end
    elseif wasGrounded and self.vy >= 0 and self.dropping == 0 then
        self.coyote = T.coyoteTime
    end
end

function Player:bounce(map)
    if self.vy <= 0 and not self.grounded then return end
    local tx, ty = map:touching(self.x, self.y + self.h - 4, self.w, 4, Tilemap.FLOWER)
    -- The petals fill the lower half of the tile.
    if not tx or self.y + self.h < ty * TS + 7 then return end
    self.vy = -T.bounceSpeed
    self.grounded, self.gliding = false, false
    self.canCut = false
    self.coyote = 0
    self.squash = -0.38
    self:emit("bounce", { tx, ty })
end

return Player
