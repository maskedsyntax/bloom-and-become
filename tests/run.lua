-- `lovec . --test [group]`: groups are listed in tests/all.sh. No group runs them all.
local T = require("src.tuning")
local Tilemap = require("src.world.tilemap")
local Player = require("src.player")
local FixedStep = require("src.fixedstep")
local DT = FixedStep.DT

local function flat(extra)
    local m = Tilemap.new(60, 20)
    m:fill(0, 15, 60, 5, "#")
    if extra then extra(m) end
    return m
end

local function settle(p, map)
    for _ = 1, 30 do p:update(DT, {}, map) end
end

local function newOn(map, tx)
    local p = Player.new(tx * 16, 15 * 16 - 14)
    settle(p, map)
    return p
end

local function jumpHeight(map, holdSteps)
    local p = newOn(map, 5)
    p.abilities.glide = false
    local start, top = p.y, p.y
    for i = 1, 200 do
        p:update(DT, { jump = i <= holdSteps, jumpPressed = i == 1 }, map)
        top = math.min(top, p.y)
    end
    return start - top
end

local tests, group = {}, "move"
local function test(name, fn) tests[#tests + 1] = { name, fn, group } end

test("full jump clears 2 tiles but not 3; a tap is a small hop", function()
    local full, tap = jumpHeight(flat(), 200), jumpHeight(flat(), 4)
    print(("     full %.1fpx, tap %.1fpx"):format(full, tap))
    assert(full > 36 and full < 48, full)
    assert(tap > 6 and tap < full * 0.5, tap)
end)

test("reaches full speed quickly and stops quickly", function()
    local map = flat()
    local p, n = newOn(map, 5), 0
    while p.vx < T.runSpeed do p:update(DT, { right = true }, map) n = n + 1 end
    assert(n * DT < 0.15, "accel " .. n * DT)
    n = 0
    while p.vx > 0 do p:update(DT, {}, map) n = n + 1 end
    assert(n * DT < 0.12, "stop " .. n * DT)
end)

test("late jump works just after a ledge, not long after", function()
    local function try(delay)
        local map = Tilemap.new(40, 30)
        map:fill(0, 15, 10, 5, "#")
        local p = newOn(map, 7)
        while p.grounded do p:update(DT, { right = true }, map) end
        for _ = 1, math.floor(delay / DT) do p:update(DT, { right = true }, map) end
        p:update(DT, { right = true, jump = true, jumpPressed = true }, map)
        return p.vy < 0
    end
    assert(try(0.07))
    assert(not try(0.14))
end)

test("early jump press is remembered until landing, but not for long", function()
    local function try(early)
        local map = flat()
        local fall = Player.new(80, 150)
        local n = 0
        while not fall.grounded do fall:update(DT, {}, map) n = n + 1 end
        local p = Player.new(80, 150)
        local press = n - math.floor(early / DT)
        for i = 1, n + 5 do
            p:update(DT, { jump = i >= press, jumpPressed = i == press }, map)
            if p.vy < -100 then return true end
        end
        return false
    end
    assert(try(0.08))
    assert(not try(0.2))
end)

test("ceiling corner slides past, full ceiling blocks", function()
    local map = flat(function(m) m:set(6, 12, "#") end)
    local p = newOn(map, 5)
    p.x = 6 * 16 - 10 + 3 -- head overlaps the block by 3px
    local top = p.y
    for i = 1, 60 do p:update(DT, { jump = true, jumpPressed = i == 1 }, map) top = math.min(top, p.y) end
    assert(top < 12 * 16, "blocked at " .. top)
    local p2 = newOn(map, 6)
    p2.x = 6 * 16 + 3
    top = p2.y
    for i = 1, 60 do p2:update(DT, { jump = true, jumpPressed = i == 1 }, map) top = math.min(top, p2.y) end
    assert(top >= 13 * 16, "passed through at " .. top)
end)

test("one-way platform: jump up through, stand, drop down", function()
    local map = flat(function(m) m:fill(3, 13, 6, 1, "-") end)
    local p = newOn(map, 5)
    p.abilities.glide = false
    for i = 1, 150 do p:update(DT, { jump = true, jumpPressed = i == 1 }, map) end
    assert(p.grounded and p.y == 13 * 16 - 14, "not standing, y=" .. p.y)
    p:update(DT, { down = true, jumpPressed = true }, map)
    settle(p, map) settle(p, map)
    assert(p.y == 15 * 16 - 14, "did not drop, y=" .. p.y)
end)

test("never ends up inside a wall under random input", function()
    local map = require("src.scenes.testroom").buildMap()
    local rng = love.math.newRandomGenerator(7)
    for run = 1, 60 do
        local p = Player.new(rng:random(3, 14) * 16, 18 * 16 - 14)
        local s = {}
        for i = 1, 6000 do
            if i % 12 == 1 then
                s = { left = rng:random() < 0.25, right = rng:random() < 0.6, up = rng:random() < 0.2,
                    down = rng:random() < 0.1, jump = rng:random() < 0.6 }
                s.jumpPressed = s.jump
            else
                s.jumpPressed = false
            end
            p:update(DT, s, map)
            assert(not map:hitsSolid(p.x, p.y, p.w, p.h), ("run %d at %.1f,%.1f"):format(run, p.x, p.y))
            if p.y > map.h * 16 + 24 then p:respawn() end
        end
    end
end)

test("falling returns to solid ground", function()
    local map = Tilemap.new(40, 24)
    map:fill(0, 15, 10, 9, "#")
    local p = newOn(map, 5)
    while p.y < 24 * 16 do p:update(DT, { right = true }, map) end
    p:respawn()
    settle(p, map)
    assert(p.grounded and p.x < 160)
end)

test("same result at 30, 60, 144 and 240 fps", function()
    local xs = {}
    for _, fps in ipairs({ 30, 60, 144, 240 }) do
        local map = flat(function(m) m:fill(10, 14, 3, 1, "#") end)
        local p, time, pressed = newOn(map, 5), 0, false
        local clock = FixedStep.new(function(dt)
            p:update(dt, { right = time < 1.5, jump = time >= 0.5 and time < 1,
                jumpPressed = pressed }, map)
            pressed = false
        end)
        for f = 0, fps * 2 - 1 do
            time = f / fps
            if f == fps / 2 then pressed = true end
            clock:advance(1 / fps)
        end
        xs[#xs + 1] = p.x
    end
    print(("     x = %.2f, %.2f, %.2f, %.2f"):format(unpack(xs)))
    -- Input is only seen once per frame, so allow a frame's worth of travel.
    for i = 2, #xs do assert(math.abs(xs[i] - xs[1]) < 4) end
end)

test("the whole test room can be crossed", function()
    local map = require("src.scenes.testroom").buildMap()
    local scene = { player = Player.new(48, 18 * 16 - 14) }
    local route = require("tests.route").new("testroom")
    for i = 1, 120 * 90 do
        scene.player:update(DT, route:poll(scene), map)
        assert(scene.player.y < map.h * 16, "fell during leg " .. route.i)
        assert(not route.stuck, "stuck at " .. tostring(route.stuck))
        if route.finished then print(("     %.1fs"):format(i * DT)) return end
    end
    error("ran out of time")
end)

---------------------------------------------------------------- every piece of land
group = "pieces"
local PIECES = require("src.world.chunks")
local Generator = require("src.world.generator")

-- The piece alone, between two flat shores, with its flowers awake.
local function pieceMap(piece)
    local pad, base = 5, 14
    local m = Tilemap.new(#piece.ground + pad * 2, 28)
    m:fill(0, base, pad, 14, "#")
    local out = base - Generator.exitHeight(piece)
    m:fill(pad + #piece.ground, out, pad, 28 - out, "#")
    local tops = {}
    for k = 1, #piece.ground do
        local h = Generator.heightOf(piece.ground:sub(k, k))
        if h then
            tops[k - 1] = base - h
            m:fill(pad + k - 1, base - h, 1, 28 - base + h, "#")
        end
    end
    for _, t in ipairs(piece.things) do
        if t[1] == "flower" then m:set(pad + t[2], tops[t[2]] - 1, "o")
        elseif t[1] == "ice" then
            m.ice = m.ice or {}
            for x = t[2], t[2] + t[3] - 1 do m.ice[pad + x] = true end
        end
    end
    Generator.tilesOf(piece, function(x, h, tile)
        if m:get(pad + x, base - h) == "." then m:set(pad + x, base - h, tile) end
    end)
    return m, base, out
end

-- Searches real movement (not guesses about it) for a way across.
-- With goalFeet, it must stand at that height within reach of goalX instead of passing it.
local function canCross(map, fromX, fromTop, goalX, goalFeet)
    local dir = goalX > fromX and 1 or -1
    local start = Player.new(fromX, fromTop * 16 - 14)
    settle(start, map)
    local queue, seen, head = { { start.x, start.y, 0 } }, {}, 1
    local moves = {}
    for _, d in ipairs({ dir, -dir }) do
        moves[#moves + 1] = { d, 10 }                 -- walk a little
        for _, held in ipairs({ 200, 45, 25 }) do moves[#moves + 1] = { d, held, true } end -- jump, steering for a while
    end
    while queue[head] do
        local x, y, vx = unpack(queue[head])
        head = head + 1
        if goalFeet then
            if math.abs(y + 14 - goalFeet) < 2 and math.abs(x + 5 - goalX) < 30 then return true end
        elseif (x - goalX) * dir >= 0 then return true end
        for _, mv in ipairs(moves) do
            local p = Player.new(x, y)
            p.abilities.climb, p.abilities.glide = false, false
            p.vx, p.grounded = vx, true
            for i = 1, 420 do
                local on = i <= mv[2]
                p:update(DT, { right = on and mv[1] > 0, left = on and mv[1] < 0,
                    jump = mv[3] and p.vy <= 0, jumpPressed = mv[3] and i == 1 }, map)
                if p.y > map.h * 16 or (p.grounded and i >= (mv[3] and 3 or mv[2])) then break end
            end
            if p.grounded then
                local key = math.floor(p.x / 6) .. ":" .. math.floor(p.y) .. ":" .. math.floor(p.vx / 55 + 0.5)
                if not seen[key] then
                    seen[key] = true
                    queue[#queue + 1] = { p.x, p.y, p.vx }
                end
            end
        end
    end
    return false
end

test("the crossing check itself can fail", function()
    local wide = { ground = "000_______000", things = {} }
    local tall = { ground = "000033333000", things = {} }
    for _, piece in ipairs({ wide, tall }) do
        local map, a = pieceMap(piece)
        assert(not canCross(map, 16, a, (map.w - 3) * 16), "claimed an impossible piece can be crossed")
    end
end)

for _, piece in ipairs(PIECES) do
    group = piece.heart and "hearts" or piece.region and "regions" or "pieces"
    test("a newborn Sprout can cross " .. piece.id .. " both ways", function()
        assert(piece.ground:match("^000") and piece.ground:match("(.)%1%1$"), "needs flat ends")
        for _, t in ipairs(piece.things) do
            assert(t[2] < #piece.ground, "thing outside the piece")
            local floats = t[1] == "mote" or t[1] == "plat" or t[1] == "lily" or t[1] == "draft" or t[1] == "wind" or t[1] == "knot"
            assert(floats or piece.ground:sub(t[2] + 1, t[2] + 1) ~= "_", t[1] .. " stands over a gap")
        end
        local map, a, b = pieceMap(piece)
        local right = (map.w - 2) * 16
        assert(canCross(map, 16, a, right - 16), "cannot be crossed to the right")
        assert(canCross(map, right - 8, b, 24), "cannot be crossed to the left")
        for _, t in ipairs(piece.things) do -- a heart's knots must be within any newborn's reach
            if t[1] == "knot" then
                local x, feet = (5 + t[2]) * 16 + 8, (a - t[3]) * 16
                assert(canCross(map, 16, a, x, feet), "knot at " .. t[2] .. " is out of reach from the left")
                assert(canCross(map, right - 8, b, x, feet), "knot at " .. t[2] .. " is out of reach from the right")
            end
        end
    end)
end

---------------------------------------------------------------- generated land
group = "land"
test("300 long lands are sound, repeatable and complete", function()
    local variety, far = {}, 5200
    for seed = 1, 300 do
        local a, b = Generator.new(seed), Generator.new(seed)
        a:indexAt(far)
        for x = 0, far, 90 do b:indexAt(x) end
        local hearts = {}
        for i, e in ipairs(a.list) do
            local o, before = b.list[i], a.list[i - 1]
            assert(o == nil or (o.piece == e.piece and o.x == e.x and o.region == e.region and o.time == e.time), "not repeatable")
            local exit = e.row - Generator.exitHeight(e.piece)
            assert(exit >= 11 and exit <= 20, ("seed %d piece %d ends at row %d"):format(seed, i, exit))
            for k = 1, e.w do
                local h = Generator.heightOf(e.piece.ground:sub(k, k))
                assert(not h or (e.row - h >= 5 and e.row - h <= 25), "ground leaves the world in " .. e.piece.id)
            end
            for _, t in ipairs(e.piece.things) do
                if t[1] == "knot" then assert(e.row - t[3] >= 3, "knot above the sky in " .. e.piece.id) end
            end
            if before then
                assert(before.piece ~= e.piece, "same piece twice running")
                if e.piece.gate then
                    assert(before.piece.heart == before.region, "gate without its heart")
                    assert(e.region ~= before.region, "region repeats")
                else assert(e.region == before.region, "region changed without a gate") end
            end
            if e.piece.heart then hearts[#hearts + 1] = e.region end
            variety[e.piece.id] = true
        end
        assert(table.concat(hearts, " "):match("^meadow wood marsh cliffs snow"), "wrong order: " .. table.concat(hearts, " "))
    end
    for _, p in ipairs(PIECES) do assert(variety[p.id], p.id .. " is never used") end
    for seed = 1, 400 do for s = 2, 40 do
        assert(Generator.stretchOf(seed, s) ~= Generator.stretchOf(seed, s - 1), "same region twice")
    end end
end)

test("a journey saved before the regions existed keeps its land and goes on", function()
    local old = {}
    for i = 1, 70 do old[i] = i % 2 == 0 and "glade" or "rolling" end
    local g = Generator.new(3, old)
    g:indexAt(g.width + 400)
    for i = 1, 70 do assert(g.list[i].piece.id == old[i] and g.list[i].region == "meadow") end
    assert(g.list[71].piece.id == "heart_meadow" and g.list[72].piece.id == "gate" and g.list[72].region == "wood")
end)

test("land returns exactly as it was left", function()
    local World = require("src.world.world")
    local w = World.new(42)
    w:focus(60)
    local woken
    w:each(function(t) if t.kind == "flower" and not woken then woken = t end end)
    w:mark(woken) w:place(woken)
    local function picture()
        local out = {}
        for x = 0, 120 do for y = 0, 27 do out[#out + 1] = w:get(x, y) end end
        return table.concat(out)
    end
    local before = picture()
    w:focus(3000)
    assert(not w.cols[woken.tx], "far land should be forgotten")
    w:focus(60)
    assert(picture() == before, "land changed")
    assert(w:get(woken.tx, woken.y / 16 - 1) == "o")
end)

test("healing spreads outward, never fades, and survives packing", function()
    local h = require("src.world.healing").new(200)
    h:give(200, 100, 80)
    for _ = 1, 24 do h:update(DT) end
    assert(h:at(200, 100) > h:at(250, 100), "should start at the source")
    local before = h:at(200, 100)
    h:give(200, 100, 20)
    for _ = 1, 600 do h:update(DT) end
    assert(h:at(200, 100) >= before and h:at(200, 100) == 1)
    assert(h:at(110, 100) == 0 and #h.active == 0)
    local edge = h:at(240, 100)
    h:packOutside(9000, 9001)
    assert(type(h.cols[25]) == "string" and math.abs(h:at(240, 100) - edge) < 0.04)
    local again = require("src.world.healing").new(200, h:serialize())
    assert(again:at(200, 100) == 1 and math.abs(again:at(240, 100) - edge) < 0.04)
end)

---------------------------------------------------------------- lives and saving
group = "life"
local Life = require("src.life")
local Save = require("src.world.save")
local Journey = require("src.scenes.journey")

local function clearSaves()
    assert(love.filesystem.getIdentity():match("^bloom%-and%-become%-test"))
    for _, f in ipairs({ Save.FILE, Save.BACKUP, "journey.old" }) do love.filesystem.remove(f) end
end

test("light drains in grey land, rests to half in healed land, fills beside a tree", function()
    local l = Life.new()
    local before = l.light
    l:update(1, 0) assert(l.light < before)
    l.light = 10
    for _ = 1, 60 do l:update(1, 1) end
    assert(l.light == 50)
    for _ = 1, 60 do l:update(1, 0, true) end
    assert(l.light == l:max())
end)

test("a life grows through all four forms in order", function()
    local l, forms = Life.new(), {}
    for _ = 1, 1000 do if l:give(1) then forms[#forms + 1] = l.form end end
    assert(table.concat(forms) == "234")
end)

test("gifts stop at their limits and then stop being offered", function()
    local rng, gifts = love.math.newRandomGenerator(1), {}
    for _ = 1, 60 do
        local offers = Life.new(gifts):offers(rng)
        if #offers == 0 then break end
        assert(#offers < 2 or offers[1] ~= offers[2])
        Life.accept(gifts, offers[1], 2)
    end
    for _, g in ipairs(Life.GIFTS) do assert(gifts[g.id] == g.max) end
    assert(#Life.new(gifts):offers(rng) == 0)
end)

test("saves survive a round trip; damaged ones fall back to the backup", function()
    clearSaves()
    local data = { seed = 7, text = 'quote " and\nline \0 zero', list = { true, false, 3.25 }, deep = { [12] = { [3] = true } } }
    Save.store(data)
    local back = Save.load()
    assert(back.seed == 7 and back.text == data.text and back.list[3] == 3.25 and back.deep[12][3] == true)
    data.seed = 8
    Save.store(data)
    local text = love.filesystem.read(Save.FILE)
    for _, broken in ipairs({ "", "junk", text:sub(1, 60), text:sub(1, -2) .. "?" }) do
        love.filesystem.write(Save.FILE, broken)
        local old, usedBackup = Save.load()
        assert(old and old.seed == 7 and usedBackup, "backup not used")
        Save.store(data) -- a broken file must not replace the good backup
        love.filesystem.write(Save.FILE, broken)
        assert(Save.load().seed == 7, "backup was overwritten by damage")
    end
    love.filesystem.write(Save.BACKUP, "junk")
    assert(Save.load() == nil)
    clearSaves()
end)

test("giving the last light away plants a tree and a new seed carries on", function()
    local j = Journey.new({ fresh = true, saving = false, seed = 9 })
    for _ = 1, 200 do j:step(DT, {}) end
    j.life.given, j.life.light = 300, 0
    for _ = 1, 120 * 6 do j:step(DT, {}) end
    assert(j.mode == "gift", j.mode)
    j:step(DT, { rightPressed = true })
    local chosen = j.offers[2].id
    j:step(DT, { jumpPressed = true })
    for _ = 1, 120 * 4 do j:step(DT, {}) end
    assert(j.mode == "play" and j.life.form == 1 and j.life.light > 60, j.mode)
    assert(#j.trees == 1 and j.trees[1].tier == 2 and j.trees[1].gift == chosen and j.gifts[chosen] == 1)
    assert(math.abs(j.player.x + 5 - j.trees[1].x) < 2 and not j.player.abilities.glide)
end)

test("closing the game at any moment keeps the journey", function()
    clearSaves()
    local first = Journey.new({ fresh = true, seed = 11 })
    local bot = require("tests.bot").new(2, { generous = true })
    for _ = 1, 120 * 40 do first:step(DT, bot:poll(first)) end
    while first.mode ~= "play" do first:step(DT, bot:poll(first)) end
    first:quit()
    local again = Journey.new()
    assert(again.seed == 11 and again.life.form == first.life.form and math.abs(again.life.given - first.life.given) < 0.01)
    assert(again.healing:serialize() == first.healing:serialize(), "healing changed")
    assert(math.abs(again.player.x - first.player.safeX) < 0.01)
    for _ = 1, 120 do again:step(DT, {}) end
    -- Now in the middle of taking root
    again.life.given = 200
    again:takeRoot()
    for _ = 1, 120 do again:step(DT, {}) end
    again:quit()
    local third = Journey.new()
    assert(#third.trees == #again.trees and third.life.form == 1 and third.life.given == 0)
    for _ = 1, 120 do third:step(DT, {}) end
    assert(third.mode == "play" and third.player.grounded)
    clearSaves()
end)

---------------------------------------------------------------- creatures, hearts and the story
group = "story"
local function fresh(seed) return Journey.new({ fresh = true, saving = false, seed = seed or 4 }) end

test("each creature lends its own help, and only while it follows", function()
    local j = fresh()
    for _ = 1, 60 do j:step(DT, {}) end
    local plain = j.player.jumpBoost
    for _, species in ipairs({ "rabbit", "fox", "frog", "deer", "owl", "swallow" }) do
        j:befriend({ species = species, x = j.player.x, y = j.player.y + 14 })
        assert(j:with(species), species)
        assert(#j.companions <= 3)
        if species == "frog" then assert(j.player.jumpBoost > plain) end
    end
    assert(j.player.airJumps == 1 and j.player.jumpBoost == plain, "a replaced creature still helps")
    for _ = 1, 120 * 80 do j.life.light = 50 j:step(DT, {}) end
    assert(j.player.airJumps == 0 and not j:with("swallow"), "it never settled down")
end)

test("a swallow gives exactly one more jump in the air", function()
    local map = flat()
    local function highest(extra)
        local p = newOn(map, 10)
        p.abilities.glide, p.airJumps = false, extra
        local top, jumps = p.y, 0
        for i = 1, 240 do
            p:update(DT, { jump = true, jumpPressed = i % 36 == 1 }, map)
            for _, e in ipairs(p.events) do if e.name == "airjump" then jumps = jumps + 1 end end
            if p.grounded and i > 10 then break end
            top = math.min(top, p.y)
        end
        return top, jumps
    end
    local one, none = highest(0)
    local two, extra = highest(1)
    assert(none == 0 and extra == 1 and two < one - 20)
end)

test("rising air lifts a Sprout; ice lends it speed", function()
    local plain = jumpHeight(flat(), 200)
    local lifted = jumpHeight(flat(function(m) m:fill(4, 3, 3, 12, "^") end), 200)
    assert(lifted > plain * 2, lifted)
    local map = flat()
    map.ice = {} for x = 0, 59 do map.ice[x] = true end
    local p = newOn(map, 5)
    for _ = 1, 100 do p:update(DT, { right = true }, map) end
    assert(p.vx > T.runSpeed * 1.3)
end)

test("a lily holds for a moment, sinks, and comes back", function()
    local ids = { "start", "marsh_pads", "glade" }
    local j = fresh()
    j:begin({ seed = 1, pieces = ids, x = 64, y = 14 * 16, life = { light = 90, given = 0, form = 1 } })
    local lily
    j.world:focus(30)
    j.world:each(function(t) if t.kind == "lily" and not lily then lily = t end end)
    j.player:place(lily.x, lily.y - 14)
    for _ = 1, 100 do j:step(DT, {}) end
    assert(j.player.grounded and j.player.y == lily.y - 14, "it should hold at first")
    for _ = 1, 60 do j:step(DT, {}) end
    assert(lily.under, "it should sink")
    for _ = 1, 400 do j:step(DT, {}) end
    assert(not lily.under and j.world:get(lily.tx, lily.y / 16) == "-", "it should float back")
    assert(j.player.grounded, "a dunked player should be back on land")
end)

test("a heart opens only after its knots, and heals its whole region", function()
    local ids = { "start" }
    for i = 2, 40 do ids[i] = i % 2 == 0 and "rolling" or "glade" end
    ids[41], ids[42] = "heart_meadow", "gate"
    local j = fresh()
    j:begin({ seed = 1, pieces = ids, x = 100, y = 15 * 16 - 14, life = { light = 90, given = 0, form = 1 } })
    j.world:focus(j.world.gen.list[41].x + 10)
    local heart, knots = nil, {}
    j.world:each(function(t) if t.kind == "heart" then heart = t elseif t.kind == "knot" then knots[#knots + 1] = t end end)
    assert(heart and #knots == 3)
    j.player:place(heart.x - 5, heart.y - 14)
    assert(j:sleeperNear() ~= heart, "bound heart must not open")
    for _, k in ipairs(knots) do j:wake(k) end
    assert(j:sleeperNear() == heart)
    j:wake(heart)
    assert(j.hearts == 1 and j.mode == "waking")
    for _ = 1, 120 * 12 do j:step(DT, {}) end
    assert(j.mode == "memory" and not j.sweep, j.mode)
    local x0, x1 = j.world.gen:stretchBounds(41)
    assert(x0 == 0)
    for x = x0, x1 do local top = j.world:top(x) if top then assert(j.healing:at(x * 16 + 8, top * 16 + 4) > 0.99, "grey left at " .. x) end end
    assert(j.healing:at((x1 + 12) * 16, 15 * 16) < 0.5, "healed beyond its region")
    j:step(DT, { jumpPressed = true })
    for _ = 1, 200 do j:step(DT, {}) end
    assert(j.mode == "play")
end)

test("a freed heart calls until it is given light, even after loading", function()
    clearSaves()
    local j = Journey.new({ fresh = true, seed = 4 })
    j.world.gen:indexAt(1400)
    local x
    for i, e in ipairs(j.world.gen.list) do
        if e.piece.heart and not x then
            j.world:focus(e.x + 5)
            j.world:each(function(t) if t.piece == i and t.kind == "heart" then x = t.x end end)
            assert(not j.waiting)
            j.world:each(function(t) if t.piece == i and t.kind == "knot" then j:wake(t, true) end end)
        end
    end
    assert(j.waiting and j.waiting.x == x, "a freed heart is not calling")
    j:quit()
    j = Journey.new()
    assert(j.waiting and j.waiting.x == x, "forgotten after loading")
    j.world:focus(math.floor(x / 16))
    j.world:each(function(t) if t.kind == "heart" and t.x == x then j:wake(t, true) end end)
    assert(not j.waiting and j.hearts == 1)
    clearSaves()
end)

test("five hearts bring the ending once, even if the game was closed first", function()
    clearSaves()
    local j = Journey.new({ fresh = true, seed = 4 })
    j.hearts = 5
    j:quit()
    j = Journey.new()
    assert(j.hearts == 5 and not j.ended)
    for _ = 1, 120 * 5 do j:step(DT, {}) end
    assert(j.mode == "ending", j.mode)
    for _ = 1, 120 * 40 do j:step(DT, {}) end
    assert(j.mode == "play" and j.ended and j.player.abilities.glide)
    j:quit()
    j = Journey.new()
    for _ = 1, 120 * 6 do j:step(DT, {}) end
    assert(j.mode == "play" and j.ended, "the ending repeated")
    clearSaves()
end)

---------------------------------------------------------------- menus, journal and settings
group = "menus"
local Menu, Settings = require("src.menu"), require("src.settings")
local function wait(j, n) for _ = 1, n or 20 do j:step(DT, {}) end end
local function press(j, ...)
    for _, key in ipairs({ ... }) do wait(j) j:step(DT, { [key .. "Pressed"] = true, [key] = true }) end
end
local function pick(j, label)
    wait(j)
    for _ = 1, 10 do
        local rows = j.menu:rows()
        if rows[j.menu.at][1] == label then return press(j, "confirm") end
        press(j, "down")
    end
    error("no menu row called " .. label)
end

test("title, pause and journal open, close, and cost nothing", function()
    clearSaves()
    local j = Journey.new({ seed = 6, title = true })
    assert(j.menu.page == "title" and #j.menu:rows() == 3)
    wait(j, 600)
    assert(j.life.light == 70 and j.banner.left == j.banner.full, "time passed behind the title")
    j:quit()
    assert(not Save.load(), "looking at the title began a journey")
    j = Journey.new({ seed = 6, title = true })
    pick(j, "Begin")
    assert(not j.menu and j.player.vy == 0, "beginning also jumped")
    wait(j, 100)
    press(j, "pause")
    local light = j.life.light
    wait(j, 600)
    assert(j.menu.page == "pause" and j.life.light == light, "resting costs light")
    pick(j, "Journal")
    for tab = 1, 4 do
        assert(j.menu.tab == tab)
        press(j, "down", "up", "right")
    end
    assert(j.menu.tab == 1)
    press(j, "back")
    assert(j.menu.page == "pause")
    press(j, "back")
    assert(not j.menu)
    press(j, "journal")
    assert(j.menu.page == "journal")
    press(j, "journal")
    assert(not j.menu)
    wait(j) -- paused while a seed takes root, then on with it
    j.life.given = 300 j:takeRoot() wait(j, 100)
    press(j, "pause") wait(j, 300)
    assert(j.mode == "rooting" and j.modeTime < 1.2)
    pick(j, "Title screen")
    assert(j.menu.page == "title" and #j.trees == 1 and j.mode == "play" and next(j.gifts), "the tree or its gift was lost")
    clearSaves()
end)

test("a new land sets the old one aside, and both can be returned to", function()
    clearSaves()
    local j = Journey.new({ seed = 6, title = true })
    pick(j, "Begin") wait(j, 60)
    j.total = 1234
    press(j, "pause") pick(j, "Title screen") pick(j, "New land")
    assert(j.menu.rows and j.menu.at == 1, "the safe answer must come first")
    pick(j, "Begin a new land")
    assert(not j.menu and j.total == 0 and j.seed ~= 6)
    local second = j.seed
    wait(j, 60)
    press(j, "pause") pick(j, "Title screen") pick(j, "Earlier land")
    assert(j.seed == 6 and j.total == 1234 and j.menu.page == "title")
    j:quit()
    j = Journey.new({ title = true })
    assert(j.seed == 6)
    pick(j, "Earlier land")
    assert(j.seed == second and j:otherLand())
    clearSaves()
end)

test("settings are heard at once, remembered, and survive a bad file", function()
    love.filesystem.remove(Settings.FILE)
    local s = Settings.load()
    local j = Journey.new({ fresh = true, saving = false, seed = 6, settings = s })
    assert(j.audio.musicVolume == 1)
    press(j, "pause") pick(j, "Settings")
    press(j, "left", "left", "down", "left", "down", "down", "confirm")
    assert(s.music == 8 and s.sounds == 9 and s.gentle and not s.fullscreen)
    assert(j.audio.musicVolume < 0.75 and j.audio.sfxVolume < 0.9 and j:mercy() < 0.3)
    for _ = 1, 15 do j.menu:change("music", -1) end
    assert(s.music == 0 and j.audio.musicVolume == 0)
    j:keypressed("m") j:keypressed("m") j:keypressed("m")
    assert(s.music > 0)
    local again = Settings.load()
    assert(again.sounds == 9 and again.gentle and again.music == s.music)
    for _, bad in ipairs({ "", "junk", Save.encode({ music = "loud", sounds = 99, gentle = 3 }) }) do
        love.filesystem.write(Settings.FILE, bad)
        local b = Settings.load()
        assert(b.music == 10 and b.sounds == 10 and b.gentle == false)
    end
    love.filesystem.remove(Settings.FILE)
end)

test("the mouse can work the menus", function()
    local j = Journey.new({ fresh = true, saving = false, seed = 6 })
    press(j, "pause")
    local x, y = j.menu:rowRect(3, 4)
    j.menu:mouse(x + 5, y + 5, true)
    assert(j.menu.page == "settings")
    x, y = j.menu:rowRect(1, 5)
    j.menu:mouse(152 + 8 * 4, y + 5, true)
    assert(j.settings.music == 4)
    j.menu:mouse(500, -80, true)
    j.menu:go("journal")
    j.menu:mouse(14 + 73 * 3 + 9, 12, true)
    assert(j.menu.tab == 4)
    j.menu:mouse(160, 170, true)
    assert(j.menu.page == "settings")
end)

test("lessons show each key until it is used, one at a time", function()
    local j = Journey.new({ fresh = true, saving = false, seed = 6 })
    wait(j, 120 * 7)
    assert(j.lesson and j.lesson.id == "move")
    for _ = 1, 60 do j:step(DT, { right = true }) end
    assert(not j.lesson, "still teaching to move")
    local bot, saw = require("tests.bot").new(1, {}), {}
    for _ = 1, 120 * 30 do
        j:step(DT, bot:poll(j))
        if j.lesson then saw[j.lesson.id] = true end
        assert(not (j.lesson and j.banner))
    end
    j.life.form, j.life.given, j.banner, j.seen.glided = 3, 400, nil, nil
    for _ = 1, 120 * 40 do j:step(DT, {}) j.life.light = 60 if j.lesson then saw[j.lesson.id] = true end end
    assert(saw.glide and not j.lesson, "the glide prompt nags")
    assert(saw.jump and j.seen.jumped and j.seen.leapt and not j.lesson)
end)

test("the journal records who was woken and what has flowered, even in older saves", function()
    clearSaves()
    local j = Journey.new({ fresh = true, seed = 6 })
    local bot, met = require("tests.bot").new(3, { generous = true }), 0
    for _ = 1, 120 * 150 do j:step(DT, bot:poll(j)) j.life.light = math.max(j.life.light, 60) end
    for _, n in pairs(j.journal.creatures) do met = met + n end
    assert(met > 0 and j.journal.flowers.meadow1 and j.journal.flowers.meadow2 and j.journal.flowers.meadow3, met)
    while j.mode ~= "play" do j:step(DT, bot:poll(j)) end
    j:quit()
    local data = Save.load()
    data.journal, data.seen = nil, { move = true } -- as a journey saved before this version
    Save.store(data)
    local old = Journey.new()
    local count = 0
    for _, n in pairs(old.journal.creatures) do count = count + n end
    assert(count == met, count .. " of " .. met .. " creatures remembered")
    wait(old, 300)
    assert(not old.lesson or old.lesson.id == "glide" or old.lesson.id == "burst", "teaching someone who already knows")
    clearSaves()
end)

test("every word on screen can be written with the game's own letters", function()
    local have = {}
    for ch in love.filesystem.read("assets/fonts/bloom.txt"):gmatch(".") do have[ch] = true end
    for _, file in ipairs({ "src/menu.lua", "src/input.lua", "src/life.lua", "src/companion.lua", "src/scenes/journey.lua", "src/landscape.lua" }) do
        for line in love.filesystem.lines(file) do
            for text in line:gmatch('"([^"]*)"') do
                for ch in text:gmatch("[^{}\\^$|_=%%#%[%]]") do assert(have[ch], file .. ": " .. ch .. " in " .. text) end
            end
        end
    end
end)

test("a saved seed comes back exactly", function()
    clearSaves()
    for _, seed in ipairs({ 2147483647, 1234567891, 7 }) do
        local j = Journey.new({ fresh = true, seed = seed })
        j:quit()
        assert(Journey.new().seed == seed)
    end
    clearSaves()
end)

---------------------------------------------------------------- balance
-- Someone new: hesitates about half of the time, and only wakes what stands in the way.
group = "balance"
local function newcomer(seed, seconds, busy, stumble)
    local j = Journey.new({ fresh = true, saving = false, seed = seed })
    local bot, rng = require("tests.bot").new(seed), love.math.newRandomGenerator(seed)
    local out = { lives = {} }
    local until_, acting, born = 0, false, 0
    for i = 1, 120 * seconds do
        if i >= until_ then acting = rng:random() < busy until_ = i + rng:random(40, 220) end
        local trees = #j.trees
        local input = (acting or not j.player.grounded or j.mode ~= "play") and bot:poll(j) or {}
        j:step(DT, input)
        if stumble and i % (120 * stumble) == 0 and j.mode == "play" then j:fallen() end
        if j.life.form == 2 and not out.vine and trees == 0 then out.vine = i * DT end
        if #j.trees > trees then
            out.lives[#out.lives + 1] = i * DT - born
            out.first = out.first or { at = i * DT, given = j.root.given }
            born = i * DT
        end
    end
    out.tile = math.floor(j.player.x / 16)
    return out
end

local KINDS = {
    balance1 = { "steady newcomer", 420, 0.5, nil, 100, 130 },
    balance2 = { "struggling newcomer, falling every 9 seconds", 300, 0.3, 9, 60, 60 },
}
for id, k in pairs(KINDS) do
    group = id
    test("fair to a " .. k[1], function()
        local bad = {}
        for seed = 1, 6 do
            local o = newcomer(seed, k[2], k[3], k[4])
            local text = {}
            for i, l in ipairs(o.lives) do text[i] = math.floor(l) end
            print(("     seed %d: vine at %ss, first tree %ss gave %s, tile %d, lives %s"):format(seed, o.vine and math.floor(o.vine) or "-",
                o.first and math.floor(o.first.at) or "-", o.first and o.first.given or "-", o.tile, table.concat(text, " ")))
            if o.first and (o.first.at < k[5] or o.first.given < k[6]) then bad[#bad + 1] = seed end
            for i = 2, #o.lives do if o.lives[i] < 25 then bad[#bad + 1] = seed end end
        end
        assert(#bad == 0, "unfair for seeds " .. table.concat(bad, " "))
    end)
end

---------------------------------------------------------------- music
local TARGET = { pad = 0.055, melody = 0.06, harp = 0.05, bass = 0.06, bells = 0.028, perc = 0.035 }
local SOFT_DRUMS = { wood = 0.026, snow = 0.019 }
for _, name in ipairs({ "meadow", "wood", "marsh", "cliffs", "snow" }) do
    group = "music_" .. name
    test(name .. " song: layers balanced, never clips", function()
        local Engine = require("src.music.engine")
        local Songs = require("src.music.songs")
        local function measure(solo, seconds)
            local e = Engine.new()
            e.solo, e.mood = solo, 1
            e:play(name)
            local sum, peak, count = 0, 0, 0
            for b = 1, math.floor(seconds * Engine.RATE / Engine.BLOCK) do
                e:block()
                if b > 40 then
                    for i = 0, Engine.BLOCK - 1 do
                        local l, r = e.left[i], e.right[i]
                        sum, count = sum + l * l + r * r, count + 2
                        peak = math.max(peak, math.abs(l), math.abs(r))
                    end
                end
            end
            return math.sqrt(sum / count), peak
        end
        local _, beats = Songs.notes(Songs[name])
        local length = beats * 60 / Songs[name].bpm
        local bad, fix = false, {}
        for _, l in ipairs(Songs.LAYERS) do
            local rms = measure(l[1], 24)
            local off = (l[1] == "perc" and SOFT_DRUMS[name] or TARGET[l[1]]) / rms
            fix[#fix + 1] = ("%s = %.2f"):format(l[1], off * require("src.music.trim")[name][l[1]])
            if off < 0.8 or off > 1.25 then bad = true end
        end
        local rms, peak = measure(nil, length + 4)
        print(("     %.0fs long, loudness %.3f, peak %.2f;  { %s }"):format(length, rms, peak, table.concat(fix, ", ")))
        assert(length > 45, "song is too short")
        assert(peak < 0.95, "clips")
        assert(not bad, "layers out of balance; suggested levels above")
    end)
end

---------------------------------------------------------------- long journeys
local function endure(name, seed, opts, minutes)
    group = name
    test(("%d-minute automated journey, seed %d"):format(minutes, seed), function()
        local j = Journey.new({ fresh = true, saving = false, seed = seed })
        local bot = require("tests.bot").new(seed, opts)
        local lives, started, longest, slowest = {}, 0, 0, 0
        local grown = {}
        collectgarbage() collectgarbage()
        local early
        for i = 1, 120 * 60 * minutes do
            local before, t0 = #j.trees, love.timer.getTime()
            j:step(DT, bot:poll(j))
            slowest = math.max(slowest, love.timer.getTime() - t0)
            if j.life.form > 1 and not grown[j.life.form] then grown[j.life.form] = i * DT end
            if #j.trees > before then
                lives[#lives + 1] = i * DT - started
                longest = math.max(longest, lives[#lives])
                started = i * DT
            end
            if i == 120 * 60 then collectgarbage() collectgarbage() early = collectgarbage("count") end
        end
        collectgarbage() collectgarbage()
        local data = Save.encode({ marks = j.world.marks, pieces = j.world.gen:ids(), healing = j.healing:serialize(), trees = j.trees })
        local total = 0
        for _, l in ipairs(lives) do total = total + l end
        print(("     reached tile %d (%d pieces), %d lives averaging %.0fs, longest %.0fs, stuck %d times"):format(
            bot.best / 16, #j.world.gen.list, #lives, total / math.max(1, #lives), longest, bot.stats.stuck))
        print(("     first grew at %s/%s/%ss; slowest step %.1fms; memory %.1f -> %.1f MB; save %.0f KB"):format(
            grown[2] and math.floor(grown[2]) or "-", grown[3] and math.floor(grown[3]) or "-", grown[4] and math.floor(grown[4]) or "-",
            slowest * 1000, early / 1024, collectgarbage("count") / 1024, #data / 1024))
        print(("     %d hearts, ended: %s, now in %s at %s"):format(j.hearts, tostring(j.ended), j.region, j.when))
        assert(not opts.hearts or j.ended, "never reached the ending")
        assert(bot.best / 16 > minutes * 60, "made too little progress")
        assert(collectgarbage("count") < early + 1024 * 12, "memory keeps growing")
    end)
end
endure("endure1", 5, { generous = true, hearts = true }, 20)
endure("endure2", 77, {}, 20)

return function(only)
    local failed, ran = 0, 0
    for _, t in ipairs(tests) do
        if not only or t[3] == only then
            ran = ran + 1
            local ok, err = xpcall(t[2], debug.traceback)
            print((ok and "ok   " or "FAIL ") .. t[1])
            if not ok then failed = failed + 1 print(err) end
        end
    end
    print(("%d passed, %d failed"):format(ran - failed, failed))
    return failed == 0 and ran > 0
end
