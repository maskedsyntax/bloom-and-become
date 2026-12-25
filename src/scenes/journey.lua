-- The game itself: one endless land, and the lives that heal it.
-- Runs without a window too, so automated players can test it.
local World = require("src.world.world")
local Healing = require("src.world.healing")
local Save = require("src.world.save")
local Life = require("src.life")
local Player = require("src.player")
local Hero = require("src.hero")
local Particles = require("src.particles")
local Camera = require("src.camera")
local Companion = require("src.companion")
local Menu = require("src.menu")
local Input = require("src.input")
local Settings = require("src.settings")

local Journey = {}
Journey.__index = Journey

local TS = World.SIZE
local VW, VH = 320, 180
local GOLD, PETAL, LEAF = { 1, 0.91, 0.55 }, { 0.96, 0.62, 0.67 }, { 0.47, 0.69, 0.31 }
local DUST_GREY, DUST_ALIVE = { 0.62, 0.64, 0.70 }, { 0.71, 0.83, 0.36 }
local SCALE = { 0, 2, 4, 7, 9, 12, 14, 16 } -- pickups climb the song's own scale
local ROOT_HOLD = 1.1
local BURST = 190
local WAKES = { flower = true, vine = true, tree = true, creature = true, knot = true, heart = true }
local HEARTS = 5 -- the story ends with the fifth; hearts after it still heal their land
local FRIENDS = 3 -- at most this many creatures follow at once
local PLACES = {
    meadow = { "The Meadow", "It remembers flowers." }, wood = { "Hollow Wood", "Glowcaps never quite went out." },
    marsh = { "The Marsh", "Step lightly. Lilies tire." }, cliffs = { "Windy Cliffs", "Jump where the air is rising." },
    snow = { "The Snowfield", "Ice is quick. Let it carry you." },
}
local MEMORIES = {
    "Someone once taught a child to plant.",
    "The child grew, and carried a light through the dark wood.",
    "A light is not made smaller by lighting another.",
    "They grew old, and gave their seeds to the wind.",
    "When the last lamp was fading, they gave it to one small seed.",
}
local AUTOSAVE = 15

-- One short line each, shown once. {names} become the player's own keys.
local HINTS = {
    light = "Light heals the land. It is also your life.",
    wake = "Something sleeps here. Give it light.",
    grey = "Grey land drains you. Healed land lets you rest.",
    root = "Hold {root} to take root. Your tree will stay forever.",
    low = "Your light is fading. Rest in healed land, or take root.",
    knot = "Thorns bind this heart. Give light to its three knots.",
    heart = "The heart is free. Bring it your light.",
    ancestor = "Your own tree. Beside it, your light returns.",
    journal = "It is in your journal now. Press {journal} to look.",
}
-- Keys drawn over the seed until they have been used once.
local LESSONS = {
    move = { keys = { "left", "right" } },
    jump = { keys = { "jump" } },
    leap = { keys = { "jump" }, word = "hold" },
    glide = { keys = { "jump" }, word = "hold in the air", done = "glided" },
    burst = { keys = { "give" }, word = "bloom", done = "burst" },
}
local FIRST_LIFE = 0.45 -- the very first seed is drained this gently until it knows its way
local GENTLE = 0.5

local Silent = { play = function() end, update = function() end, region = function() end, quit = function() end }

function Journey.new(opts)
    opts = opts or {}
    local self = setmetatable({ saving = opts.saving ~= false }, Journey)
    self.audio = love.audio and require("src.audio").new("meadow") or Silent
    self.settings = opts.settings or Settings.load(false)
    self.settings:apply(self.audio)
    if love.graphics then self.view = require("src.landscape").new() end
    local saved, usedBackup
    if self.saving and not opts.fresh then saved, usedBackup = Save.load() end
    self:begin(saved, opts.seed)
    if usedBackup then self:say("The last save was damaged. Resuming from the one before.") end
    if opts.title then self:showTitle() end
    return self
end

function Journey:begin(saved, seed)
    saved = saved or {}
    self.seed = saved.seed or seed or math.floor(love.math.random() * 2 ^ 31)
    self.world = World.new(self.seed, saved.pieces, saved.marks)
    self.healing = Healing.new(World.H * TS, saved.healing)
    self.trees = saved.trees or {}
    self.gifts = saved.gifts or {}
    self.seen = saved.seen or {}
    self.total = saved.total or 0
    self.hearts, self.ended = saved.hearts or 0, saved.ended or false
    self.begun = saved.seed ~= nil
    self.other = self.saving and Save.hasOther() -- an earlier land, set aside
    self.journal = saved.journal or { creatures = self:metBefore(), flowers = {} }
    if self.seen.move then self.seen.moved, self.seen.jumped, self.seen.leapt = true, true, true end -- saved before lessons existed
    self.life = Life.new(self.gifts, saved.life)
    self.player = Player.new(saved.x or 4 * TS, saved.y or self.world:top(4) * TS - 14)
    self.hero = Hero.new()
    self.particles = Particles.new()
    self.camera = Camera.new(VW, VH)
    self.companions, self.butterflies, self.rings = {}, {}, {}
    self.sweep, self.pan = nil, 0
    self.time, self.fade, self.mood, self.near = 0, 1, 0, 0
    self.mode, self.modeTime = "play", 0
    self.lastGive, self.combo, self.comboTime, self.rootHold = 0, 0, 0, 0
    self.sinceSave, self.ticks, self.fading = 0, 0, nil
    self.banner, self.hint, self.focusAt = nil, nil, nil
    self.world:focus(math.floor(self.player.x / TS))
    self.camera:snap(self.player, math.huge, World.H * TS)
    local here = self.world.gen:entryAt(math.floor(self.player.x / TS))
    self.region, self.when, self.wasRegion, self.wasWhen, self.blend = here.region, here.time, here.region, here.time, 1
    self.audio:region(self.region, self.when == "night")
    self:applyLife()
    self:findWaiting()
    if self.hearts >= HEARTS and not self.ended then self.endingDue = 2 end -- closed before the end was told
    if not self.begun then
        self:announce("The land has gone quiet.", "You are its last seed.", 5)
    end
end

-- Creatures woken in a journey saved before the journal existed.
function Journey:metBefore()
    local met, gen = {}, self.world.gen
    for i, marks in pairs(self.world.marks) do
        local e = gen.list[i]
        for n in pairs(marks) do
            local t = e and e.piece.things[n]
            if t and t[1] == "rabbit" then
                local species = World.speciesAt(e.region, e.x + t[2])
                met[species] = (met[species] or 0) + 1
            end
        end
    end
    return met
end

-- The nearest heart whose knots are all free but which still waits for its light: { x, y }
function Journey:findWaiting()
    self.waiting = nil
    for i, e in ipairs(self.world.gen.list) do
        if e.piece.heart then
            local marks, heart, free = self.world.marks[i] or {}, nil, true
            for n, t in ipairs(e.piece.things) do
                if t[1] == "heart" and not marks[n] then heart = t end
                if t[1] == "knot" and not marks[n] then free = false end
            end
            if heart and free then
                local x = (e.x + heart[2]) * TS + TS / 2
                if not self.waiting or math.abs(x - self.player.x) < math.abs(self.waiting.x - self.player.x) then
                    self.waiting = { x = x, y = (self.world.gen.list[i].row - 2) * TS }
                end
            end
        end
    end
end

function Journey:applySettings()
    self.settings:apply(self.audio)
    self.settings:store()
    if love.window and love.window.getFullscreen() ~= self.settings.fullscreen then love.window.setFullscreen(self.settings.fullscreen) end
end

function Journey:showTitle()
    self.menu = Menu.open(self, "title")
    self.pan = 84 -- the seed stands to the left of the menu
    self.camera.pan = self.pan
    self.camera:snap(self.player, math.huge, World.H * TS)
end

function Journey:opened() -- the title has been left
    self.begun = true
    if self.banner then self.banner.left = self.banner.full end
end

function Journey:toTitle()
    self:settle()
    if self.saving then self:begin((Save.load())) end
    self:showTitle()
end

function Journey:otherLand() return self.other end

function Journey:newLand()
    self:settle()
    if self.saving then Save.setAside() end
    self:begin(nil)
    self:save()
    self.menu, self.begun = nil, true
end

function Journey:swapLands()
    self:settle()
    if Save.swap() then self:begin((Save.load())) end
    self:showTitle()
end

function Journey:applyLife()
    local p, l = self.player, self.life
    p.abilities.climb, p.abilities.glide = l.form >= 2, l.form >= 3 or self.ended
    p.jumpBoost, p.glideEase = l:jumpBoost() * (self:with("frog") and 1.14 or 1), l:glideEase()
    p.airJumps = self:with("swallow") and 1 or 0
end

function Journey:with(species)
    for _, c in ipairs(self.companions) do
        if c.species == species and c:following() then return c end
    end
end

function Journey:save()
    if not self.saving or self.mode ~= "play" then return end
    local l, p = self.life, self.player
    Save.store({
        seed = self.seed, pieces = self.world.gen:ids(), marks = self.world.marks, healing = self.healing:serialize(),
        trees = self.trees, gifts = self.gifts, seen = self.seen, total = self.total,
        hearts = self.hearts, ended = self.ended, journal = self.journal,
        life = { light = l.light, given = l.given, form = l.form }, x = p.safeX, y = p.safeY,
    })
    self.sinceSave = 0
end

-- Finishes whatever scene is playing, so nothing earned is lost, and saves.
function Journey:settle()
    while self.sweep do self:stepSweep() end
    if self.mode == "memory" or self.mode == "ending" then self.mode = "play" end
    if self.mode ~= "play" then
        if self.mode == "rooting" and not self.offers then self:makeOffers() end
        if self.offers and self.offers[self.choice] then self:takeGift() end
        self.life = Life.new(self.gifts)
        self.mode = "play"
        self.player.safeX, self.player.safeY = self.root.x - 5, self.root.y - 14
    end
    self:save()
end

function Journey:quit()
    if self.begun or not self.menu then self:settle() end -- looking at the title begins nothing
    self.audio:quit()
end

function Journey:announce(title, text, seconds) self.banner = { title = title, text = text, left = seconds or 4, full = seconds or 4 } end
function Journey:say(text) self.hint = { text = text, left = 6.5 } end
function Journey:teach(id)
    if self.seen[id] or (self.hint and self.hint.left > 0) then return end
    self.seen[id] = true
    self:say((HINTS[id]:gsub("{(%w+)}", Input.name)))
end

---------------------------------------------------------------- giving

function Journey:give(n)
    self.total = self.total + n
    if not self.life:give(n) then return end
    self:applyLife()
    local form, p = Life.FORMS[self.life.form], self.player
    self:announce(form.name, form.gains, 4.5)
    self.audio:play("evolve", 0.9)
    self.life:gain(25)
    self.particles:spawn(p.x + 5, p.y + 4, GOLD, 30, { speed = 90, life = 0.9 })
    self.particles:spawn(p.x + 5, p.y + 4, LEAF, 20, { speed = 70, life = 0.9, gravity = 60 })
    self:ring(p.x + 5, p.y + 7, 90)
    self.healing:give(p.x + 5, p.y + p.h, 120)
end

function Journey:ring(x, y, size) self.rings[#self.rings + 1] = { x = x, y = y, size = size, t = 0 } end

function Journey:sleeperNear()
    local p, best, bestD = self.player, nil, 34
    local cx, feet = p.x + p.w / 2, p.y + p.h
    self.world:each(function(t)
        if WAKES[t.kind] and not t.done and math.abs(feet - t.y) < 46 then
            local d = math.abs(cx - t.x)
            if t.kind == "heart" then
                local free, all = self.world:knots(t)
                if free < all then d = math.huge end
            end
            if d < bestD then best, bestD = t, d end
        end
    end)
    return best
end

function Journey:wake(t, free)
    if not free then self.life:spend(self.life:cost(t.kind)) end
    self.world:mark(t)
    self.world:place(t)
    t.age = 0
    if t.kind == "heart" then return self:healHeart(t) end
    self.audio:play(t.kind == "knot" and "free" or "wake", 0.8)
    self.particles:spawn(t.x, t.y - 10, GOLD, 18, { speed = 60, vy = -20, life = 0.7 })
    self.healing:give(t.x, t.y, t.kind == "tree" and 120 or 66)
    self:give(8)
    if t.kind == "creature" then self:befriend(t) end
    if t.kind == "knot" then
        self.world:each(function(h)
            if h.kind == "heart" and h.piece == t.piece then
                local free, all = self.world:knots(h)
                if free == all then
                    self:ring(h.x, h.y - 30, 120)
                    self.seen.heart = true
                    self:findWaiting()
                    self:say(HINTS.heart)
                end
            end
        end)
    end
end

function Journey:befriend(t)
    t.gone = true
    self:record("creatures", t.species)
    if #self.companions >= FRIENDS then table.remove(self.companions, 1) end
    self.companions[#self.companions + 1] = Companion.new(t.species, t.x, t.y, self.life:company(), #self.companions + 1)
    self.audio:play(t.species, 0.8)
    self:applyLife()
    self:say(Companion.KINDS[t.species].help)
end

---------------------------------------------------------------- hearts, memories and the ending

function Journey:healHeart(t)
    self.hearts = self.hearts + 1
    self:findWaiting()
    self.audio:play("heart", 1)
    self.life:gain(1000)
    self:ring(t.x, t.y - 32, 150) self:ring(t.x, t.y - 32, 260)
    self.particles:spawn(t.x, t.y - 34, PETAL, 60, { speed = 140, life = 1.4, gravity = 40 })
    self.particles:spawn(t.x, t.y - 34, GOLD, 40, { speed = 100, life = 1.2 })
    -- Its whole region comes back to life, outward from here.
    local x0, x1 = self.world.gen:stretchBounds(t.piece)
    local cx = math.floor(t.x / Healing.CELL)
    self.sweep = { left = cx, right = cx + 1, first = x0 * 2, last = x1 * 2 + 1 }
    self.hint, self.banner = nil, nil
    self:give(40)
    self.mode, self.modeTime = "waking", 0
end

function Journey:stepSweep()
    local s = self.sweep
    local here = math.floor(self.player.x / Healing.CELL)
    for _ = 1, 2 do
        if s.left >= s.first then self.healing:fill(s.left, math.abs(s.left - here) < 50) s.left = s.left - 1 end
        if s.right <= s.last then self.healing:fill(s.right, math.abs(s.right - here) < 50) s.right = s.right + 1 end
    end
    if s.left < s.first and s.right > s.last then self.sweep = nil end
end

-- The moment after a heart opens: watch the colour run, then remember.
function Journey:stepWaking(dt)
    self.modeTime = self.modeTime + dt
    if self.modeTime < 3.4 then return end
    if self.hearts <= HEARTS then
        self.mode, self.modeTime, self.memory = "memory", 0, { index = self.hearts, text = MEMORIES[self.hearts] }
    else
        self.mode = "play"
        self:announce("Another heart beats.", ("%d hearts now."):format(self.hearts), 4)
        self:save()
    end
end

function Journey:stepMemory(dt, input)
    self.modeTime = self.modeTime + dt
    if self.memory.leaving then
        self.memory.leaving = self.memory.leaving - dt
        if self.memory.leaving <= 0 then
            self.mode = "play"
            self:save()
            if self.hearts >= HEARTS and not self.ended then self.endingDue = 2.5 end
        end
    elseif self.modeTime > 2.5 and (input.jumpPressed or input.givePressed) or self.modeTime > 14 then
        self.memory.leaving = 1
    end
end

function Journey:beginEnding()
    self.mode, self.modeTime, self.endingDue = "ending", 0, nil
    self.hint, self.banner = nil, nil
    local trees = #self.trees
    self.cards = {
        { "The last lamp went into the last seed." },
        { "That seed was you." },
        { ("%d steps of land are alive again."):format(math.floor(self.total)),
            trees > 0 and ("%d %s where your lives came to rest."):format(trees, trees == 1 and "tree stands" or "trees stand") or "You did it all in a single life." },
        { "What you give outlives you." },
        { "There is always more grey beyond the hill.", "The journey goes on for as long as you like. From now on, every seed is born knowing how to glide." },
    }
    self.card, self.cardTime = 1, 0
    self.audio:play("root", 0.8)
end

local CARD = 6
function Journey:stepEnding(dt, input)
    self.modeTime = self.modeTime + dt
    self.cardTime = self.cardTime + dt
    self.pan = self.pan - 13 * dt -- look back over the land that was healed
    if math.random() < dt * 5 then
        self.particles:spawn(self.camera.x + math.random(0, VW), self.camera.y - 4, PETAL, 1, { speed = 8, vx = -14, vy = 24, life = 4 })
    end
    if self.cardTime > CARD or self.cardTime > 1.2 and (input.jumpPressed or input.givePressed) then
        self.card, self.cardTime = self.card + 1, 0
        if self.card > #self.cards then
            self.mode, self.ended, self.pan, self.fade = "play", true, 0, 1
            self.camera.pan = 0
            self.camera:snap(self.player, math.huge, World.H * TS)
            self:applyLife()
            self:save()
        end
    end
end

function Journey:burst()
    local p = self.player
    local x, y = p.x + p.w / 2, p.y + p.h / 2
    self.seen.burst = true
    self.life:spend(self.life:cost("burst"))
    self.audio:play("burst", 1)
    self:ring(x, y, BURST)
    self.particles:spawn(x, y, PETAL, 50, { speed = 170, life = 0.9, gravity = 40 })
    self.particles:spawn(x, y, GOLD, 25, { speed = 120, life = 0.8 })
    self.healing:give(x, y + 7, BURST)
    local asleep = {}
    self.world:each(function(t)
        if WAKES[t.kind] and t.kind ~= "heart" and not t.done and (t.x - x) ^ 2 + (t.y - y) ^ 2 < BURST ^ 2 then asleep[#asleep + 1] = t end
    end)
    for _, t in ipairs(asleep) do self:wake(t, true) end
end

---------------------------------------------------------------- taking root

function Journey:standingOnLand()
    local p = self.player
    return p.grounded and self.world:at(p.x + p.w / 2, p.y + p.h + 2) == "#"
end

function Journey:takeRoot()
    local p, l = self.player, self.life
    if not self:standingOnLand() then p:respawn() end
    self.mode, self.modeTime, self.rootHold, self.fading = "rooting", 0, 0, nil
    self.root = { x = math.floor(p.x + p.w / 2), y = p.y + p.h, tier = l:tier(), given = math.floor(l.given), size = 0 }
    self.trees[#self.trees + 1] = self.root
    self.offers, self.choice = nil, 1
    self.hint = nil
    p.vx, p.vy = 0, 0
    self.audio:play("root", 0.95)
end

function Journey:stepRooting(dt)
    local r, before = self.root, self.modeTime
    self.modeTime = before + dt
    local t = self.modeTime
    local function passed(at) return before < at and t >= at end
    if t < 1.4 and math.random() < dt * 40 then
        self.particles:spawn(r.x, r.y - 6, GOLD, 1, { speed = 22, vy = -34, life = 0.8 })
    end
    r.size = math.max(0, math.min(3, (t - 0.9) * 1.6))
    self.camera.lift = self.camera.lift + (r.tier * 7 - self.camera.lift) * (1 - math.exp(-2 * dt))
    if passed(1.5) then
        self.healing:give(r.x, r.y, 110 + r.tier * 60)
        self:ring(r.x, r.y - 20, 110 + r.tier * 60)
    end
    if passed(2.4) then
        self.particles:spawn(r.x, r.y - 26 * r.tier - 12, PETAL, 40, { speed = 70, life = 1.6, gravity = 26 })
        self:announce("What you gave lives on.", ("You healed %d steps of land."):format(r.given), 4)
    end
    if t >= 5.2 then
        self:makeOffers()
        if #self.offers > 0 then self.mode, self.modeTime, self.banner = "gift", 0, nil else self:newSeed() end
    end
end

function Journey:makeOffers()
    self.offers = self.life:giftStrength() > 0 and self.life:offers(love.math.newRandomGenerator(self.seed, #self.trees)) or {}
end

function Journey:takeGift()
    local gift = self.offers[self.choice]
    Life.accept(self.gifts, gift, self.life:giftStrength())
    self.root.gift = gift.id
    self.offers = nil
    return gift
end

function Journey:stepGift(dt, input)
    self.modeTime = self.modeTime + dt
    if self.modeTime < 0.35 then return end
    if input.leftPressed then self.choice = 1 end
    if input.rightPressed then self.choice = #self.offers end
    if input.jumpPressed or input.givePressed then
        local gift = self:takeGift()
        self.audio:play("light", 0.8, 2 ^ (7 / 12))
        self:newSeed(gift)
    end
end

function Journey:newSeed(gift)
    local p, r = self.player, self.root
    self.life = Life.new(self.gifts)
    self.mode, self.modeTime = "birth", 0
    p:place(r.x - p.w / 2, r.y - p.h - ({ 34, 56, 76 })[r.tier])
    p.safeX, p.safeY = r.x - p.w / 2, r.y - p.h
    p.abilities.glide = true -- drifts down once, whatever its form
    self:announce("A new seed", gift and ("Gift: %s. %s."):format(gift.name, gift.text) or "It carries on from here.", 4)
end

---------------------------------------------------------------- each step

local NOTHING = {}

function Journey:step(dt, input)
    if self.menu then
        self.menu:step(dt, input)
        if self.menu then return self:idle(dt) end
        input = NOTHING -- the press that closed the menu is not also a jump
    elseif input.pausePressed or input.journalPressed then
        self.menu = Menu.open(self, input.journalPressed and "journal" or "pause")
        return self:idle(dt)
    end
    self.time = self.time + dt
    self.ticks = self.ticks + 1
    self.fade = math.max(0, self.fade - dt * 1.6)
    self:tickText(dt)

    if self.mode == "rooting" then self:stepRooting(dt)
    elseif self.mode == "gift" then self:stepGift(dt, input)
    elseif self.mode == "waking" then self:stepWaking(dt)
    elseif self.mode == "memory" then self:stepMemory(dt, input)
    elseif self.mode == "ending" then self:stepEnding(dt, input)
    else self:stepPlayer(dt, self.mode == "birth" and { jump = true } or input) end

    if self.mode == "play" then self:stepLife(dt, input) end
    if self.mode ~= "rooting" then self.camera.lift = self.camera.lift * math.exp(-1.5 * dt) end

    if self.sweep then self:stepSweep() end
    self:stepThings(dt)
    self:stepCompanions(dt)
    self.healing:update(dt, function(cx, cy)
        if self.mode == "play" and self.world:top(math.floor(cx / 2)) == cy / 2 then self:give(0.5) end
    end)
    self.particles:update(dt)
    for i = #self.rings, 1, -1 do
        self.rings[i].t = self.rings[i].t + dt * 1.5
        if self.rings[i].t > 1 then table.remove(self.rings, i) end
    end
    self.camera.hold = self.mode == "birth" and self.root.y or nil -- watch the seed drift down
    if self.mode ~= "ending" then self.pan = self.pan * math.exp(-2.5 * dt) end
    self.camera.pan = self.pan
    self.camera:update(dt, self.player, math.huge, World.H * TS)
    self.blend = math.min(1, self.blend + dt * 0.7)
    self:senseLand(dt)
    self.audio:update(dt, self.mood)
end

-- Behind a menu nothing is lost or gained; behind the title the land still breathes.
function Journey:idle(dt)
    self.fade = math.max(0, self.fade - dt * 1.6)
    if self.menu.stack[1] and self.menu.stack[1][1] == "title" or self.menu.page == "title" then
        self.time, self.ticks = self.time + dt, self.ticks + 1
        self.particles:update(dt)
        self.player:update(dt, NOTHING, self.world)
        self.hero:update(dt, self.player)
        self.camera:update(dt, self.player, math.huge, World.H * TS)
        self:senseLand(dt)
    end
    self.audio:update(dt, self.mood)
end

function Journey:tickText(dt)
    if self.banner then
        self.banner.left = self.banner.left - dt
        if self.banner.left <= 0 then self.banner = nil end
    end
    if self.hint then
        self.hint.left = self.hint.left - dt
        if self.hint.left <= 0 then self.hint = nil end
    end
end

function Journey:stepPlayer(dt, input)
    local p, a = self.player, self.audio
    p:update(dt, input, self.world)
    local cx, feet = p.x + p.w / 2, p.y + p.h
    local dust = self.healing:at(cx, feet + 4) > 0.5 and DUST_ALIVE or DUST_GREY

    if self.hero:update(dt, p) then
        a:play("step" .. math.random(3), 0.5, 0.94 + math.random() * 0.14)
        self.particles:spawn(cx - p.facing * 3, feet - 1, dust, 2, { speed = 12, vx = -p.vx * 0.15, vy = -14, gravity = 60, life = 0.3 })
    end
    for _, e in ipairs(p.events) do
        if e.name == "airjump" then
            a:play("jump", 0.7, 1.3)
            self.particles:spawn(cx, feet, GOLD, 10, { speed = 40, vy = 20, life = 0.4 })
        elseif e.name == "jump" then
            a:play("jump", 0.7, 0.96 + math.random() * 0.1)
            self.particles:spawn(cx, feet, dust, 6, { speed = 26, vy = -8, gravity = 60 })
        elseif e.name == "land" and e.value > 60 then
            local force = math.min(1, e.value / 235)
            a:play("land", 0.35 + force * 0.5, 1.12 - force * 0.16)
            self.particles:spawn(cx - 4, feet - 1, dust, 2 + force * 4, { speed = 16, vx = -28, vy = -12, gravity = 60 })
            self.particles:spawn(cx + 4, feet - 1, dust, 2 + force * 4, { speed = 16, vx = 28, vy = -12, gravity = 60 })
            self.healing:give(cx, feet, self.life:stepRadius() + force * 20)
        elseif e.name == "bounce" then
            a:play("bounce", 0.9)
            self.particles:spawn(cx, feet, PETAL, 14, { speed = 62, vy = -30, gravity = 110, life = 0.7 })
            self.healing:give(cx, feet, 80)
            self.world:each(function(t) if (t.kind == "flower" or t.kind == "cap") and t.tx == e.value[1] then t.hit = 0 end end)
        elseif e.name == "glide" then a:play("glide", 0.7)
        elseif e.name == "grab" then a:play("rustle", 0.8) end
    end

    if (p.grounded or p.climbing) and math.abs(cx + p.y - self.lastGive) > 6 then
        self.lastGive = cx + p.y
        self.healing:give(cx, p.climbing and p.y or feet + 2, self.life:stepRadius())
    end

    local tx = math.floor(cx / TS)
    if tx ~= self.focusAt then
        self.focusAt = tx
        self.world:focus(tx)
        local here = self.world.gen:entryAt(tx)
        if here.region ~= self.region or here.time ~= self.when then self:enter(here) end
        if tx % 8 == 0 then self.healing:packOutside(tx * 2 - 90, tx * 2 + 90) end
    end

    if self.mode == "birth" and p.grounded then
        self.mode = "play"
        self:applyLife()
        self:save()
    end

    local col = self.world:col(tx)
    if col and col.water and feet > col.water * TS + 14 then
        a:play("splash", 0.8)
        self.particles:spawn(cx, col.water * TS + 6, { 0.85, 0.84, 0.95 }, 26, { speed = 60, vy = -70, gravity = 260, life = 0.7 })
        return self:fallen()
    end
    -- Below every ledge in reach: this is a gap, not a drop.
    if p.y > p.safeY + 40 and not self.world:top(tx) then
        local deepest = 0
        for x = tx - 5, tx + 5 do deepest = math.max(deepest, self.world:top(x) or 0) end
        if p.y > deepest * TS + 40 then
            a:play("fall", 0.7)
            self:fallen()
        end
    end
end

function Journey:fallen()
    local p = self.player
    p:respawn()
    self.world:focus(math.floor(p.x / TS))
    self.camera:snap(p, math.huge, World.H * TS)
    self.fade = 1
    self.life:spend(self.life:cost("fall"))
end

-- Crossing from one region into the next (or back).
function Journey:enter(entry)
    self.wasRegion, self.wasWhen, self.blend = self.region, self.when, 0
    self.region, self.when = entry.region, entry.time
    self.audio:region(self.region, self.when == "night")
    local place, hour = PLACES[entry.region], entry.time ~= "day" and (" at " .. entry.time) or ""
    self:announce(place[1] .. hour, place[2], 4.5)
end

function Journey:stepCompanions(dt)
    for i = #self.companions, 1, -1 do
        local c = self.companions[i]
        local before = c:following()
        c.place = i
        local news = c:update(dt, self.world, self.player)
        if news == "lost" then self.particles:spawn(c.x, c.y - 6, GOLD, 8, { speed = 30 }) end
        if before and not c:following() then self:applyLife() end
        if news == "gone" then table.remove(self.companions, i)
        elseif self.mode == "play" and c:following() then
            c.work = (c.work or 0) + dt
            if c.species == "owl" and c.work > 0.4 then
                c.work = 0
                local top = self.world:top(math.floor(c.x / TS))
                if top then self.healing:give(c.x, top * TS + 2, 60) end
            elseif c.species == "fox" and c.work > 7 and c.grounded then
                c.work = 0
                self.life:gain(Life.MOTE)
                self.audio:play("light", 0.5, 0.75)
                self.particles:spawn(c.x + c.facing * 8, c.y - 3, GOLD, 16, { speed = 40, vy = -50, gravity = 90, life = 0.7 })
                self.healing:give(c.x, c.y, 50)
            end
        end
    end
end

function Journey:stepLife(dt, input)
    local p, l = self.player, self.life
    local cx, feet = p.x + p.w / 2, p.y + p.h

    self.beside = nil
    for _, t in ipairs(self.trees) do
        if math.abs(t.x - cx) < 26 + t.tier * 12 and math.abs(t.y - feet) < 90 then self.beside = t end
    end
    l:update(dt, self.near, self.beside, (self:with("deer") and 0.5 or 1) * self:mercy())
    if self.beside and #self.trees > 0 and self.modeTime == 0 then self:teach("ancestor") end

    if self.endingDue then
        self.endingDue = self.endingDue - dt
        if self.endingDue <= 0 and p.grounded then return self:beginEnding() end
    end

    self.target = self:sleeperNear()
    if input.givePressed then
        if self.target then self:wake(self.target)
        elseif l.form == 4 then self:burst()
        else self.audio:play("nope", 0.7) end
    end

    if input.root and self:standingOnLand() and math.abs(p.vx) < 30 then
        self.rootHold = self.rootHold + dt
        if self.rootHold >= ROOT_HOLD then return self:takeRoot() end
    else
        self.rootHold = math.max(0, self.rootHold - dt * 3)
    end

    if l.light <= 0 or self.fading then
        self.fading = (self.fading or 0) + dt
        if self:standingOnLand() or self.fading > 2 then return self:takeRoot() end
    end

    if self.waiting and math.random() < dt * 9 then -- light drifts toward the heart that waits
        local way = self.waiting.x > cx and 1 or -1
        self.particles:spawn(cx + way * 14, feet - 12, PETAL, 1, { speed = 10, vx = way * 90, vy = -6, life = 0.9 })
    end
    self:stepLesson(dt)
    if next(self.journal.creatures) then self:teach("journal") end
    if self.target and self.target.kind == "knot" then self:teach("knot")
    elseif self.target and self.target.kind == "heart" then self:teach("heart") elseif self.target then self:teach("wake") end
    if self.time > 22 and self.near < 0.5 then self:teach("grey") end
    if l.given > 90 and not self.banner then self:teach("root") end
    if l.light < 20 then self:teach("low") end

    self.sinceSave = self.sinceSave + dt
    if self.sinceSave > AUTOSAVE and p.grounded then self:save() end
end

function Journey:mercy()
    local first = #self.trees == 0 and self.life.form == 1 and FIRST_LIFE or 1
    return first * (self.settings.gentle and GENTLE or 1)
end

-- Which key to show over the seed, if any. Each is shown only until it has been used.
function Journey:stepLesson(dt)
    local p, s = self.player, self.seen
    if math.abs(p.vx) > 60 then s.moved = true end
    if p.vy < -60 and not p.climbing then
        s.jumped = true
        self.rising = (self.rising or 0) + dt
        if self.rising > 0.16 then s.leapt = true end
    else self.rising = 0 end
    if p.gliding then s.glided = true end

    local ahead = false -- something to jump: a wall or a gap within two steps
    if p.grounded and not (s.jumped and s.leapt) then
        local tx, here = math.floor((p.x + p.w / 2) / TS), math.floor((p.y + p.h) / TS + 0.1)
        for x = tx + 1, tx + 3 do
            local top = self.world:top(x)
            if not top or top < here then ahead = true end
        end
    end
    local want
    if not s.moved then want = self.time > 1.2 and "move"
    elseif not s.jumped then want = (ahead or self.time > 9) and "jump"
    elseif not s.leapt then want = ahead and "leap"
    elseif self.life.form == 3 and not s.glided then want = "glide"
    elseif self.life.form == 4 and not s.burst and not self.target and self.life.light > 40 then want = "burst" end
    if self.banner or self.target and s.jumped then want = nil end -- one thing at a time
    want = want or nil
    if want ~= (self.lesson and self.lesson.id) then
        self.lesson = want and { id = want, keys = LESSONS[want].keys, word = LESSONS[want].word, t = 0 } or nil
    end
    if self.lesson then
        self.lesson.t = self.lesson.t + dt
        local done = LESSONS[self.lesson.id].done -- extras do not nag
        if done then
            self.nagged = (self.nagged or 0) + dt
            if self.nagged > 7 then s[done], self.nagged = true, 0 end
        end
    end
end

-- Meeting something for the first time puts it in the journal.
function Journey:record(kind, name)
    local list = self.journal[kind]
    list[name] = kind == "creatures" and (list[name] or 0) + 1 or true
end

function Journey:stepThings(dt)
    local p = self.player
    local cx, cy = p.x + p.w / 2, p.y + p.h / 2
    self.comboTime = self.comboTime - dt
    if self.comboTime <= 0 then self.combo = 0 end
    local reach = self.life:reach() + (self:with("rabbit") and 40 or 0)
    local slow = self.ticks % 4 == 0
    local sdt = dt * 4

    self.world:each(function(t)
        local kind = t.kind
        if kind == "mote" then
            if t.done or self.mode ~= "play" then return end
            local dx, dy = cx - t.x, cy - t.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 11 then
                self.world:mark(t)
                self.life:gain(Life.MOTE)
                self.combo = math.min(self.combo + 1, #SCALE)
                self.comboTime = 2.5
                self.audio:play("light", 0.7, 2 ^ (SCALE[self.combo] / 12))
                self.particles:spawn(t.x, t.y, GOLD, 14, { speed = 70, life = 0.5 })
                self.healing:give(t.x, t.y + 14, 66)
                self:teach("light")
            elseif d < reach then -- light leans toward you, more so with a companion
                t.x, t.y = t.x + dx / d * 78 * dt, t.y + dy / d * 78 * dt
            end
        elseif kind == "tuft" or kind == "blossom" then
            if slow and kind == "blossom" and t.size >= t.max and not t.known and math.abs(t.x - cx) < 140 and math.abs(t.y - cy) < 90 then
                t.known = true
                self:record("flowers", self.world:region(math.floor(t.x / TS)) .. t.n + 1)
            end
            if slow and t.size < t.max and self.healing:at(t.x + 8, t.y + 2) > 0.45 then
                t.size = math.min(t.max, t.size + sdt * (2.2 + World.hash(t.x, 4) * 3))
            end
        elseif kind == "stone" then
            if not t.done and self.mode == "play" and math.abs(cx - t.x) < 16 and math.abs(p.y + p.h - t.y) < 20 then
                self.world:mark(t)
                self.audio:play("bloom", 1)
                self.life:gain(1000)
                self.particles:spawn(t.x, t.y - 18, GOLD, 40, { speed = 95, life = 1 })
                self:ring(t.x, t.y - 16, 230)
                self.healing:give(t.x, t.y, 230)
            end
        elseif kind == "oak" then
            if slow and t.size < 2 and self.healing:at(t.x, t.y - 8) > 0.7 then
                if t.size == 0 then self.healing:give(t.x, t.y - 44, 72) end
                local before = math.floor(t.size)
                t.size = math.min(2, t.size + sdt * 1.5)
                if math.floor(t.size) > before then
                    self.particles:spawn(t.x, t.y - 48, LEAF, 20, { speed = 60, gravity = 45, life = 0.9 })
                end
            end
        elseif t.age then
            if t.done then t.age = t.age + dt
            elseif slow and math.random() < sdt * 1.4 then
                self.particles:spawn(t.x + math.random(-6, 6), t.y - math.random(4, 18), GOLD, 1, { speed = 3, vy = -9, life = 1, size = 1 })
            end
            if t.hit then t.hit = t.hit + dt end
        elseif kind == "lily" then
            local on = p.grounded and math.abs(p.y + p.h - t.y) < 1 and p.x + p.w > t.tx * TS and p.x < (t.tx + 2) * TS
            if t.under then
                t.under = t.under - dt
                if t.under <= 0 then t.under, t.wet = nil, 0 self.world:sink(t, false) end
            else
                t.wet = on and t.wet + dt or math.max(0, t.wet - dt * 1.5)
                if t.wet > 1.1 then
                    t.under = 1.8
                    self.world:sink(t, true)
                end
            end
        elseif kind == "cap" then
            t.hit = t.hit and t.hit + dt
        elseif kind == "creature" and not t.done and slow and math.random() < sdt * 1.2 then
            self.particles:spawn(t.x + math.random(-5, 5), t.y - 10, GOLD, 1, { speed = 3, vy = -9, life = 1, size = 1 })
        end
    end)

    for _, t in ipairs(self.trees) do
        if math.abs(t.x - cx) < 220 and (t.size or 3) >= 3 and math.random() < dt * 0.8 then
            self.particles:spawn(t.x + math.random(-14, 14) * t.tier, t.y - 24 * t.tier - 10, PETAL, 1, { speed = 6, vx = -12, vy = 16, life = 2.6 })
        end
    end

    if self.mood > 0.5 and self.region ~= "snow" and #self.butterflies < 5 and math.random() < dt * 0.6 then
        self.butterflies[#self.butterflies + 1] = { x = self.camera.x + math.random(20, 300), y = self.camera.y - 6,
            baseY = self.camera.y + math.random(60, 100), seed = math.random() * 9, kind = math.random(0, 1) }
    end
    for i = #self.butterflies, 1, -1 do
        local b = self.butterflies[i]
        local t = self.time + b.seed
        b.x = b.x + (math.sin(t * 0.7) * 22 + math.sin(t * 2.3) * 10) * dt
        b.y = b.y + ((b.baseY + math.sin(t * 1.9) * 14) - b.y) * dt * 1.4
        if math.abs(b.x - cx) > 280 then table.remove(self.butterflies, i) end
    end
end

-- How alive the land is: in view (sky, music, wildlife) and close by (your light).
function Journey:senseLand(dt)
    if self.ticks % 4 ~= 0 then return end
    dt = dt * 4
    local function average(x0, x1)
        local sum, n = 0, 0
        for x = math.max(4, x0), x1, 16 do
            local top = self.world:top(math.floor(x / TS))
            if top then sum, n = sum + self.healing:at(x, top * TS + 4), n + 1 end
        end
        return n > 0 and sum / n or 0
    end
    local cx = self.player.x + 5
    local seen = average(self.camera.x + 8, self.camera.x + VW)
    self.mood = self.mood + (seen - self.mood) * (1 - math.exp(-1.6 * dt))
    self.near = average(cx - 104, cx + 104)
end

---------------------------------------------------------------- window

function Journey:keypressed(key)
    if key == "m" then -- hush, and back again
        local set = self.settings
        self.loud = set.music > 0 and set.music or self.loud
        set.music = set.music > 0 and 0 or self.loud or 10
        self:applySettings()
    end
end

function Journey:pause()
    if not self.menu then self.menu = Menu.open(self, "pause") end
end

function Journey:draw(alpha)
    self.view:draw(self, self.menu and self.menu.page ~= "title" and 1 or alpha)
    if self.menu then self.menu:draw(self.view, MEMORIES) end
end

return Journey
