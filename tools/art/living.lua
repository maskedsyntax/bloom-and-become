-- Creatures, withered hearts, gates, lily pads and the painted memories.
local P = require("paint")
local noise, hash, dither = P.noise, P.hash, P.dither
local C = P.color
C.fox1, C.fox2, C.fox3 = { 0.60, 0.27, 0.22 }, { 0.87, 0.47, 0.25 }, { 0.98, 0.70, 0.40 }
C.frog1, C.frog2, C.frog3 = { 0.18, 0.40, 0.33 }, { 0.36, 0.66, 0.36 }, { 0.70, 0.86, 0.45 }
C.deer1, C.deer2, C.deer3 = { 0.42, 0.29, 0.29 }, { 0.66, 0.48, 0.38 }, { 0.86, 0.71, 0.55 }
C.bird1, C.bird2, C.bird3 = { 0.20, 0.27, 0.50 }, { 0.33, 0.47, 0.77 }, { 0.62, 0.78, 0.93 }

-- 24x24 cells: asleep, still, moving, moving 2. Facing right, feet on the last row.
local CREATURES = {
    fox = { key = { o = "ink", a = "fox1", b = "fox2", c = "fox3", w = "white", e = "ink" },
        { "......oooooooo......", "....oobbbbbbbboo....", "...obbbbbbbbbbbboo..", "..obbcbbbbbbabbobbo.", ".obbbbbbbbbabbbbbbbo", ".owwbbbbbbabbeebbwo.", ".owwwbbbbaabbbbbwwo.", "..oowwwwwwwwwwwwoo..", "....oooooooooooo...." },
        { "...............o.o..", "..............oboboo", "..............obbbbo", ".oo..........obbebbo", "obbo.........obbbbwo", "obbbo...oooooobbwwo.", "owwbboobbbbbbbbwoo..", ".owwbobbbcbbbbbwo...", "..ooobbbbbbbbbbwo...", "....obbaabbbabbo....", "....obo.obo.obobo...", "....oao.oao.oaoao..." },
        { "...............o.o..", ".oooo.........oboboo", "obbbboo.......obbbbo", "owwbbbboooooooobbebo", ".oowbbbbbbbbbbbbbbwo", "...oobbbcbbbbbbbwwo.", ".....obbbbbbbbbwoo..", "....obbbaabbbbbwo...", "...obbo.oobbo.obbo..", "..oao.....oao..oao.." },
        { "...............o.o..", "..............oboboo", ".ooooo........obbbbo", "obbbbbbooooooobbbebo", "owwwbbbbbbbbbbbbbbwo", ".ooooobbcbbbbbbbwwo.", ".....obbbbbbbbbwoo..", "......obbabbbbwo....", "......obbooobbo.....", ".......oaoooao......" } },
    frog = { key = { o = "ink", a = "frog1", b = "frog2", c = "frog3", w = "white", e = "ink" },
        { "....oooooo....", "..ooabbbbaoo..", ".obbbbbbbbebo.", "obbabbbbbbbbbo", "ocbbacccccccco", ".oooooooooooo." },
        { "........oo.oo.", ".......owoowo.", "...ooooweoweo.", "..obbbbbbbbbbo", ".obbbabbbbbbbo", "obbbabbcccccco", "oabbbabccccco.", ".oaaoobbooboo.", ".oooo.ooo.oo.." },
        { ".........oo.oo", "........owoowo", "....oooowwoweo", "..oobbbbbbbbbo", ".obbbbbbbbbcco", "obbabbbbcccco.", "obaoobbccooo..", "oao..oboobo...", "oo...oo..oo..." } },
    deer = { key = { o = "ink", a = "deer1", b = "deer2", c = "deer3", w = "white", e = "ink", s = "deer3" },
        { "................s..s..", "................ss.s.s", ".................ssss.", "......ooooooo...osso..", "...oobbbbbbbbooobbbbo.", "..obbcbbcbbbbbbbbebbbo", ".obbbbbbbbcbbbbbbbbbao", ".owbbbcbbbbbbaaooooo..", ".owwbbbbbbbbbbbo......", "..oooooooooooooo......" },
        { "..............s.s.s.s.", "..............ss..sss.", "...............ssss...", "...............obbo...", "..............obbbbo..", "..............obebbbo.", "..............obbbbao.", ".............obbbooo..", "...oooooooooobbbo.....", "..obbbbbbbbbbbbbo.....", ".obbcbbcbbcbbbbbo.....", ".owbbbbbbbbbbbbbo.....", ".owobbbbbbbbbbbo......", "..o.obboaaaobbbo......", "....obo.....obbo......", "....obo.....obo.......", "....oao.....oao.......", "....oao.....oao.......", "....ooo.....ooo......." },
        { "...............s.s.s.s", "...............ss..sss", "................ssss..", "................obbo..", "...............obbbbo.", "...............obebbbo", "...............obbbbao", ".............oobbbooo.", "...ooooooooobbbbbo....", "..obbbbbbbbbbbbbo.....", ".obbcbbcbbcbbbbbo.....", ".owbbbbbbbbbbbbbo.....", ".owobbbbbbbbbbbo......", "..oobbbaaaaobbbbo.....", "...obbo.....oobbbo....", "..obbo........oobbo...", ".oao............oao...", ".ooo............ooo..." } },
    owl = { key = { o = "ink", a = "brown1", b = "brown3", c = "brown4", w = "cream", y = "gold2", e = "ink" },
        { "...oooooo...", "..obbbbbbo..", ".obbbbbbbbo.", ".obwwbbwwbo.", ".obeebbeebo.", ".obbbyybbbo.", ".obccccccbo.", ".oacbccbcao.", ".oaccccccao.", ".oabcbbcbao.", "..obccccbo..", "...oooooo..." },
        { ".oo......oo.", ".oboooooobo.", ".obbbbbbbbo.", ".obwwbbwwbo.", "obwyewwyewbo", "obwyewwyewbo", ".obwwyywwbo.", ".obccccccbo.", ".oacbccbcao.", ".oaccccccao.", ".oabcbbcbao.", "..obccccbo..", "...oyooyo..." },
        { "..oo........oo..", "oobboooooooobboo", "obbbbwwbbwwbbbbo", "oabbwyewwyewbbao", ".oabbwwyywwbbao.", "..oaabccccbaao..", "....obccccbo....", ".....obccbo.....", "......oyyo......" },
        { ".....oooooo.....", "....owwbbwwo....", "...owyewwyewo...", "..oobwwyywwboo..", ".obbbccccccbbbo.", "obbaobccccboabbo", "oba.oobccboo.abo", "oo....oyyo....oo" } },
    swallow = { key = { o = "ink", a = "bird1", b = "bird2", c = "bird3", w = "white", r = "fox2", y = "gold2" },
        { "...oooooo...", "..obbbbbboo.", "oobaabbbbobo", ".oobaabbrrro", "...owwwwwoo.", "....ooooo..." },
        { ".......ooo..", "......obbbo.", "oo...obbobyy", ".oooobbrrro.", "..obabbwwo..", "...oaawwo...", "....oooo....", ".....y.y...." },
        { "....oo.........", "...obbo........", "....obbo..ooo..", "oo...obboobbbo.", ".ooooobbbbbobyy", "...oobbbbrrro..", ".oooo.owwwoo...", ".......ooo....." },
        { "..........ooo..", "oo.....ooobbbo.", ".oooooobbbbobyy", "...oobbbbrrro..", ".oooobbowwoo...", "....obbo.oo....", "...obbo........", "....oo........." } },
}

local function creatures(path)
    local order = { "fox", "frog", "deer", "owl", "swallow" }
    local s = P.new(96, 24 * #order)
    for row, name in ipairs(order) do
        local c = CREATURES[name]
        for f = 1, 4 do
            local rows = c[f] or c[3] or c[2]
            s:cell((f - 1) * 24, (row - 1) * 24, 24, 24)
            s:map(math.floor(12 - #rows[1] / 2), 24 - #rows, rows, c.key)
        end
    end
    s:save(path)
end

-- Heart 64x64 x3 (bound, freed, healed); below: knot x2, gate, lily pad
local function hearts(path)
    local s = P.new(192, 160)
    for state = 0, 2 do
        s:cell(state * 64, 0, 64, 64)
        local ramps = { { "ink", "plum", "stone", "haze1" }, { "plum", "pink1", "pink2", "pink3" }, { "pink1", "pink2", "gold2", "gold3", "white" } }
        local ramp = ramps[state + 1]
        for i = 0, 6 do -- the roots that hold it up
            local dx = (i - 3) * 7
            s:limb(32 + dx * 0.35, 46, 32 + dx * 1.15, 64, 4, 3)
        end
        for y = 0, 52 do for x = 6, 57 do
            local u, v = (x + 0.5 - 32) / 21, (30 - y) / 21
            local f = (u * u + v * v - 0.62) ^ 3 - u * u * v * v * v * 1.05
            if f < 0 then
                local shade = 0.55 + v * 0.34 - u * 0.24 + (hash(math.floor(x / 2), math.floor(y / 2), 5) - 0.5) * 0.22
                local edge = (u * 1.09) ^ 2 + (v * 1.09) ^ 2
                local g = (edge - 0.62) ^ 3 - (u * 1.09) ^ 2 * (v * 1.09) ^ 3 * 1.05
                s:px(x, y, g > 0 and "ink" or ramp[math.max(1, math.min(#ramp, math.ceil(shade * #ramp)))])
            end
        end end
        if state == 0 then -- wrapped tight in thorns
            for _, w in ipairs({ { 12, 20, 50, 36 }, { 13, 36, 48, 18 }, { 20, 44, 46, 28 } }) do
                for i = 0, 46 do
                    local t = i / 46
                    local x, y = w[1] + (w[3] - w[1]) * t, w[2] + (w[4] - w[2]) * t + math.sin(t * math.pi) * 5
                    s:rect(x, y, 2, 3, "brown1") s:px(x, y, "brown2")
                    if i % 9 == 4 then s:px(x, y - 1, "brown3") s:px(x + 1, y - 2, "brown4") end
                end
            end
        elseif state == 2 then
            for i = 0, 9 do s:rect(14 + hash(i, 1, 1) * 34, 14 + hash(i, 2, 1) * 26, 2, 2, "white") end
            for _, l in ipairs({ { 18, 50, -1 }, { 44, 50, 1 } }) do
                for k = 0, 9 do s:rect(l[1] + l[3] * k, l[2] - k / 2, 2, 3 - math.abs(k - 5) / 3, k < 5 and "green2" or "green4") end
            end
        end
    end
    for lit = 0, 1 do -- knot, 24x24
        s:cell(lit * 24, 64, 24, 24)
        for i = 0, 5 do s:limb(12, 16, 3 + i * 3.6, 24, 3, 2) end
        for a = 0, 40 do
            local t = a / 40 * math.pi * 2
            s:rect(12 + math.cos(t) * 6, 13 + math.sin(t) * 5, 3, 3, a % 7 < 3 and "brown2" or "brown1")
        end
        if lit == 0 then
            s:rect(10, 11, 6, 5, "plum") s:rect(11, 12, 2, 2, "pink1")
            for _, t in ipairs({ { 5, 7 }, { 19, 8 }, { 12, 4 } }) do s:px(t[1], t[2], "brown4") s:px(t[1], t[2] + 1, "brown3") end
        else
            s:map(8, 8, { "..FF.FF..", ".FQQFQQF.", "FQQyyyQQF", ".FFywyFF.", "FQQyyyQQF", ".FQQFQQF.", "..FF.FF.." }, { F = "pink2", Q = "pink4", y = "gold2", w = "white" })
        end
    end
    -- Gate between regions: a leaning old arch, 64x72
    s:cell(48, 64, 64, 72)
    for y = 0, 71 do for x = 0, 63 do
        local dx, dy = x - 31.5, y - 30
        local r = math.sqrt(dx * dx + dy * dy)
        local inside = (y < 30 and r > 19 and r < 30) or (y >= 30 and math.abs(dx) > 19 and math.abs(dx) < 30)
        if inside then
            local block = y < 30 and math.floor((math.atan2(dy, dx) + math.pi) * 3.2) or math.floor(y / 9) + (dx > 0 and 40 or 20)
            local seam = y < 30 and ((math.atan2(dy, dx) + math.pi) * 3.2) % 1 < 0.09 or y >= 30 and y % 9 == 0
            local out = (y < 30 and (r < 20 or r > 29)) or (y >= 30 and (math.abs(dx) < 20 or math.abs(dx) > 29))
            local n = hash(block, 1, 3) * 0.5 + noise(x / 4, y / 4, 50, 50, 4) * 0.5
            local c = out and "ink" or seam and "plum" or n > 0.62 and "haze1" or n > 0.3 and "stone" or "plum"
            if y > 60 - hash(x, 1, 2) * 18 and not out and hash(x, y, 8) > 0.45 then c = "green2" end
            if y < 12 and not out and hash(math.floor(x / 2), y, 5) > 0.5 then c = y < 5 and "green4" or "green3" end
            s:px(x, y, c)
        end
    end end
    s:rect(28, 3, 7, 6, "gold2") s:rect(29, 4, 5, 4, "gold3") s:rect(31, 5, 1, 2, "gold1")
    -- Lily pad, 32x12
    s:cell(112, 64, 32, 12)
    for x = 0, 31 do
        local half = math.sqrt(1 - ((x - 15.5) / 16) ^ 2) * 4
        for y = 0, math.floor(half) do s:px(x, y, y == 0 and "green4" or y < half - 1 and "green3" or "green1") end
    end
    s:map(21, 0, { ".p.p.", "pQpQp", "pQyQp" }, { p = "pink3", Q = "pink4", y = "gold2" })
    s:save(path)
end

---------------------------------------------------------------- memories: 208x117 paintings in lamplight colours
local MW, MH = 208, 117
local AMBER = { "ink", "plum", "brown1", "brown2", "gold1", "gold2", "gold3", "white" }

-- The gardener, at different ages
local CHILD = { "..ooo..", ".ohhho.", ".offfo.", "..fff..", ".ccccc.", "fcccccf", ".ccccc.", ".ccccc.", "..o.o..", "..o.o.." }
local GROWN = { "...hhhh...", "..hhhhhh..", "..hffff...", "..hffff...", "...fff....", "..cccccc..", ".cccccccc.", ".cccccccc.", ".fccccccf.", ".fccccccf.", "..cccccc..", "..cccccc..", "..cccccc..", "..cccccc..", "..cc..cc..", "..cc..cc..", "..oo..oo.." }
local OLD = { "...wwww...", "..wwwwww..", "..wffff...", "...ffff...", "...www....", "..ccccc...", ".ccccccc..", "ccccccccff", "cccccccc.s", "ccccccc..s", ".cccccc..s", ".cccccc..s", ".cccccc..s", ".cccccc..s", ".cc..cc..s", ".oo..oo..s" }
local SEATED = { "...wwww....", "..wwwwww...", "..wffff....", "...ffff....", "...www.....", "..ccccc....", ".ccccccc...", ".cccccccff.", ".ccccccccff", ".cccccccccc", ".oooooooooo" }
local FIGURE = { o = "ink", h = "brown1", f = "brown4", c = "pink1", w = "cream", s = "brown2" }

local function memory(dir, n, light, paint)
    local s = P.new(MW, MH)
    for y = 0, MH - 1 do for x = 0, MW - 1 do -- warm light falling off into the dark
        local d = math.sqrt((x - light[1]) ^ 2 + ((y - light[2]) * 1.25) ^ 2) / light[3]
        local v = math.max(0, 1 - d) * 4.6 + 1
        local i = math.floor(v)
        s:px(x, y, AMBER[math.min(#AMBER - 1, i + (v - i > dither(x, y) and 1 or 0))])
    end end
    paint(s)
    s:save(dir .. "/memories/memory_" .. n .. ".png")
end
local function ground(s, base, c1, c2, bump)
    for x = 0, MW - 1 do
        local t = base + math.floor(math.sin(x * 0.03 + 1) * bump + hash(x, 1, 1) * 2)
        for y = t, MH - 1 do s:px(x, y, y < t + 2 and c2 or c1) end
    end
end
local function glow(s, x, y, r)
    for j = -r, r do for i = -r, r do
        local d = math.sqrt(i * i + j * j) / r
        if d < 0.3 then s:px(x + i, y + j, "white") elseif d < 0.55 then s:px(x + i, y + j, "gold3")
        elseif d < 1 and (1 - d) * 1.8 > dither(x + i, y + j) then s:px(x + i, y + j, "gold2") end
    end end
end
local function lantern(s, x, y) s:rect(x, y, 5, 7, "ink") s:rect(x + 1, y + 1, 3, 5, "gold3") s:rect(x + 2, y - 3, 1, 3, "ink") end

local function memories(dir)
    -- 1: a grown-up and a child plant something small
    memory(dir, 1, { 104, 74, 120 }, function(s)
        ground(s, 88, "plum", "brown1", 3)
        s:map(70, 72, GROWN, FIGURE)
        s:map(120, 80, CHILD, { o = "ink", h = "brown2", f = "brown4", c = "violet1" })
        for i = 0, 9 do s:limb(20 + i * 19, 90, 20 + i * 19 + hash(i, 1, 1) * 6 - 3, 82 - hash(i, 2, 1) * 6, 1, 1) end
        s:rect(100, 86, 9, 4, "ink") glow(s, 104, 83, 7)
        s:rect(104, 80, 1, 5, "green3") s:rect(105, 79, 3, 2, "green4") s:rect(101, 80, 3, 2, "green4")
    end)
    -- 2: walking among great trees with a lantern, animals following
    memory(dir, 2, { 96, 76, 96 }, function(s)
        for i, x in ipairs({ 8, 44, 150, 186 }) do
            local w = 12 + i % 2 * 6
            for y = 0, 100 do for dx = 0, w do s:px(x + dx, y, dx < 2 and x > 100 and "gold1" or dx > w - 3 and x < 100 and "gold1" or "ink") end end
        end
        for i = 0, 16 do s:clump(i * 13, 4 + hash(i, 1, 1) * 8, 13, { "ink", "ink", "plum" }, i) end
        ground(s, 94, "ink", "plum", 2)
        s:map(84, 78, GROWN, FIGURE)
        lantern(s, 96, 86) glow(s, 98, 89, 9) lantern(s, 96, 86)
        s:map(54, 84, CREATURES.fox[2], CREATURES.fox.key)
        s:map(116, 76, CREATURES.deer[2], CREATURES.deer.key)
    end)
    -- 3: giving a light away across dark water
    memory(dir, 3, { 110, 62, 110 }, function(s)
        for y = 80, MH - 1 do for x = 0, MW - 1 do
            local n = noise(x / 14, y / 2, 60, 60, 4)
            s:px(x, y, n > 0.68 and "gold1" or n > 0.52 and "brown1" or "plum")
        end end
        for x = 0, 70 do s:rect(x, 80 + math.floor(x / 14), 1, 40, "ink") end
        for x = 140, MW - 1 do s:rect(x, 84 - math.floor((x - 140) / 18), 1, 40, "ink") end
        s:map(52, 67, GROWN, FIGURE)
        s:map(150, 73, CHILD, { o = "ink", h = "brown3", f = "brown4", c = "green2" })
        s:map(164, 66, GROWN, { o = "ink", h = "ink", f = "brown4", c = "violet1" })
        for i, x in ipairs({ 76, 104, 130 }) do glow(s, x, 82 - i, 5) s:rect(x - 3, 84 - i, 7, 2, "ink") end
        for i = 0, 26 do local x = hash(i, 1, 6) * MW s:limb(x, 117, x + 2, 96 - hash(i, 2, 6) * 12, 1, 1) end
    end)
    -- 4: grown old, letting seeds go on the wind
    memory(dir, 4, { 150, 40, 130 }, function(s)
        for x = 0, 92 do for y = 72 + math.floor(math.max(0, x - 74) ^ 1.5 * 0.4), MH - 1 do s:px(x, y, y < 75 and "brown2" or hash(math.floor(x / 4), math.floor(y / 6), 2) > 0.8 and "plum" or "ink") end end
        s:map(58, 57, OLD, FIGURE)
        for i = 0, 22 do
            local t = i / 22
            local x, y = 72 + t * 126, 62 - math.sin(t * 2.6) * 34 + (hash(i, 1, 3) - 0.5) * 22
            s:px(x, y + 2, "brown2") s:rect(x - 1, y, 3, 1, "white") s:px(x, y - 1, "white") s:px(x, y + 1, "cream")
        end
    end)
    -- 5: the last lamp, the last seed
    memory(dir, 5, { 112, 84, 74 }, function(s)
        ground(s, 94, "stone", "white", 2)
        for i = 0, 60 do s:px(hash(i, 1, 8) * MW, hash(i, 2, 8) * 90, i % 3 == 0 and "white" or "stone") end
        s:map(88, 84, SEATED, FIGURE)
        glow(s, 104, 88, 10)
        s:map(101, 85, { ".oo.", "olbo", "obbo", ".oo." }, { o = "ink", l = "cream", b = "brown4" })
        s:rect(103, 82, 1, 3, "green3") s:rect(104, 82, 2, 1, "green4")
    end)
end

return function(dir)
    creatures(dir .. "/player/creatures.png")
    hearts(dir .. "/environment/hearts.png")
    memories(dir)
end
