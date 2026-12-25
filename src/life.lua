-- One life: its light, how much it has given, what it has grown into,
-- and the gifts it was left by the lives before it. Pure rules, no drawing.
local Life = {}
Life.__index = Life

Life.FORMS = {
    { name = "Sprout" },
    { name = "Vine", at = 130, gains = "You can climb vines" },
    { name = "Bud", at = 380, gains = "Hold jump in the air to glide" },
    { name = "Bloom", at = 800, gains = "Give light to the empty air: Bloom Burst" },
}
Life.COST = { flower = 8, vine = 8, tree = 12, creature = 6, knot = 8, heart = 15, burst = 22, fall = 10 }
Life.MOTE = 6

Life.GIFTS = {
    { id = "light", name = "Deep Roots", text = "Hold more light", max = 5 },
    { id = "jump", name = "Springy Stem", text = "Jump a little higher", max = 3 },
    { id = "glide", name = "Broad Petals", text = "Glide further", max = 3 },
    { id = "growth", name = "Early Spring", text = "Grow up sooner", max = 4 },
    { id = "steps", name = "Warm Steps", text = "Footsteps heal wider", max = 4 },
    { id = "thrift", name = "Gentle Hand", text = "Waking things costs less", max = 3 },
    { id = "friends", name = "Open Heart", text = "Creatures stay longer", max = 3 },
    { id = "bark", name = "Thick Bark", text = "Grey land takes less", max = 3 },
    { id = "reach", name = "Bright Leaves", text = "Light drifts to you", max = 3 },
}

local DRAIN = 3.4        -- per second in fully grey land
local WEARY = 700        -- giving this much doubles the drain: a life well spent fades sooner
local REST = 3           -- per second in healed land, up to REST_CAP of the maximum
local REST_CAP = 0.5
local TREE_REST = 11     -- beside an ancestor tree, all the way to full
local ALIVE = 0.7        -- land this healed counts as a place to rest

function Life.new(gifts, saved)
    local self = setmetatable({ gifts = gifts or {}, given = 0, form = 1 }, Life)
    self.light = self:max() * 0.7
    if saved then self.given, self.form, self.light = saved.given, saved.form, math.min(saved.light, self:max()) end
    return self
end

function Life:gift(id) return self.gifts[id] or 0 end
function Life:max() return 100 + 12 * self:gift("light") end
function Life:jumpBoost() return 1 + 0.045 * self:gift("jump") end
function Life:glideEase() return 1 - 0.15 * self:gift("glide") end
function Life:stepRadius() return 34 + 7 * self:gift("steps") end

function Life:reach() return 34 + 12 * self:gift("reach") end
function Life:company() return 1 + 0.4 * self:gift("friends") end

function Life:cost(kind)
    local c = Life.COST[kind]
    if kind ~= "fall" then c = c * (1 - 0.18 * self:gift("thrift")) end
    return math.floor(c + 0.5)
end

function Life:threshold(form)
    return Life.FORMS[form].at * (1 - 0.12 * self:gift("growth"))
end

-- How far along to the next form, 0..1
function Life:progress()
    if self.form == #Life.FORMS then return 1 end
    local from = self.form > 1 and self:threshold(self.form) or 0
    return math.max(0, math.min(1, (self.given - from) / (self:threshold(self.form + 1) - from)))
end

-- alive: how healed the nearby land is, 0..1. shelter: how much of the grey reaches you, 1 is all of it.
function Life:update(dt, alive, besideAncestor, shelter)
    if besideAncestor then
        self.light = math.min(self:max(), self.light + TREE_REST * dt)
    elseif alive >= ALIVE then
        local cap = self:max() * REST_CAP
        if self.light < cap then self.light = math.min(cap, self.light + REST * dt) end
    else
        self.light = math.max(0, self.light - DRAIN * (1 - alive) * (1 + self.given / WEARY)
            * (1 - 0.12 * self:gift("bark")) * (shelter or 1) * dt)
    end
end

function Life:gain(n) self.light = math.min(self:max(), self.light + n) end
function Life:spend(n) self.light = math.max(0, self.light - n) end

-- Counts what was given to the land. Returns true when it brings a new form.
function Life:give(n)
    self.given = self.given + n
    if self.form < #Life.FORMS and self.given >= self:threshold(self.form + 1) then
        self.form = self.form + 1
        return true
    end
    return false
end

-- How large a tree this life becomes: 1..3, and how strong a gift it leaves.
function Life:tier()
    return self.given >= 750 and 3 or self.given >= 280 and 2 or 1
end
function Life:giftStrength()
    if self.given < 80 then return 0 end -- too short a life to leave much behind
    return self:tier() == 3 and 2 or 1
end

-- Up to two different gifts the tree can offer, chosen by a random generator.
function Life:offers(rng)
    local open = {}
    for _, g in ipairs(Life.GIFTS) do
        if self:gift(g.id) < g.max then open[#open + 1] = g end
    end
    local out = {}
    while #out < 2 and #open > 0 do out[#out + 1] = table.remove(open, rng:random(#open)) end
    return out
end

function Life.accept(gifts, gift, strength)
    gifts[gift.id] = math.min(gift.max, (gifts[gift.id] or 0) + strength)
end

return Life
