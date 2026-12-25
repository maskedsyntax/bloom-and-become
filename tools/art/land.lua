local P = require("paint")
local noise, hash, dither = P.noise, P.hash, P.dither
local LEAVES = { "green0", "green1", "green2", "green3", "green4" }

local function pick(ramp, v) return ramp[math.max(1, math.min(#ramp, math.ceil(v * #ramp)))] end

-- Ground: 16 columns = which sides are open (1 left, 2 right, 4 top, 8 bottom).
-- Rows: 3 depths x 4 horizontal variants; variants join into one 64px pattern.
local function tiles(path)
    local s = P.new(256, 192)
    for depth = 0, 2 do for v = 0, 3 do for mask = 0, 15 do
        s:cell(mask * 16, (depth * 4 + v) * 16, 16, 16)
        local L, R = mask % 2 >= 1, mask % 4 >= 2
        local T, B = mask % 8 >= 4, mask >= 8
        for y = 0, 15 do for x = 0, 15 do
            local gx = v * 16 + x
            local n = noise(gx / 5, y / 4, 64 / 5 - 0.8, 4, 3) * 0.65 + noise(gx / 2, y / 2, 32, 8, 9) * 0.35
            local deep = depth == 0 and 0 or depth == 1 and y / 16 or 1
            local dark = deep > dither(gx, y)
            local c
            if dark then c = n > 0.66 and "brown1" or "plum" else
                c = n > 0.70 and "brown3" or n < 0.34 and "brown1" or "brown2"
            end
            -- sides
            if (L and x == 0) or (R and x == 15) then c = "ink"
            elseif L and x == 1 and not dark then c = "brown3"
            elseif R and x >= 13 and not dark and c ~= "brown1" then c = "brown1" end
            if B and y >= 14 then c = y == 15 and "ink" or "plum" end
            -- grass cap with hanging blades
            if T then
                local drip = 4 + math.floor(noise(gx / 3, 0, 64 / 3 - 1 / 3, 1, 21) * 4.2 + hash(gx, 0, 4) * 1.6)
                if y < drip then
                    c = y == 0 and (hash(gx, 1, 8) > 0.25 and "green5" or "green4")
                        or y <= 2 and (hash(gx, y, 2) > 0.35 and "green4" or "green3")
                        or y == drip - 1 and "green1"
                        or hash(gx, y, 6) > 0.4 and "green3" or "green2"
                elseif y == drip then c = "plum" end
                if L and x == 0 and y < drip then c = "green1" end
                if R and x == 15 and y < drip then c = "green1" end
                if (L and x + y < 2) or (R and 15 - x + y < 2) then c = "clear" end
            end
            if B and ((L and x + 15 - y < 2) or (R and 30 - x - y < 2)) then c = "clear" end
            s:px(x, y, c)
        end end
    end end end
    s:save(path)
end

local function props(path, region)
    local s = P.new(256, 160)

    -- Row 0: grass tufts, 3 kinds x 3 heights x 2 sway (16x16)
    for kind = 0, 2 do for size = 0, 2 do for sway = 0, 1 do
        s:cell((kind * 6 + size * 2 + sway) % 16 * 16, math.floor((kind * 6 + size * 2 + sway) / 16) * 16, 16, 16)
        for b = 0, 5 + kind do
            local x0 = 2 + (b * 11) / (5 + kind) + hash(b, kind, 1)
            local tall = (3 + hash(b, kind, 2) * 6) * ({ 0.35, 0.7, 1 })[size + 1]
            local lean = (hash(b, kind, 3) - 0.5) * 3 + sway * 1.2
            for i = 0, math.floor(tall) do
                local t = i / math.max(1, tall)
                s:px(x0 + lean * t * t, 15 - i, t < 0.35 and "green2" or t < 0.8 and "green3" or "green4")
            end
        end
    end end end

    -- Row 2: small flowers, 3 kinds x 4 growth stages (16x16)
    local HEADS = {
        { { ".w.w.", "wwyww", ".yoy.", "wwyww", ".w.w." }, { w = "white", y = "gold2", o = "gold1" } },
        { { "r.r.r", "rfrfr", "rfffr", "rrfrr", ".rrr." }, { r = "pink2", f = "pink3" } },
        { { ".vvv.", "vlvlv", "vvyvv", "vlvlv", ".vvv." }, { v = "violet2", l = "violet1", y = "gold3" } },
    }
    for kind = 0, 2 do for stage = 0, 3 do
        s:cell((kind * 4 + stage) * 16, 32, 16, 16)
        local tall = ({ 2, 5, 7, 8 })[stage + 1] + (kind == 1 and stage == 3 and 1 or 0)
        for i = 0, tall do s:px(8, 15 - i, i < 3 and "green1" or "green2") end
        if stage >= 1 then
            s:px(7, 13, "green3") s:px(6, 12, "green3") s:px(9, 12, "green3") s:px(10, 11, "green4")
        end
        local head = HEADS[kind + 1]
        if stage == 1 then s:rect(7, 9, 3, 2, "green3") s:px(8, 8, head[2].r or head[2].v or "white")
        elseif stage == 2 then
            local c = head[2].f or head[2].v or "white"
            s:rect(7, 6, 3, 3, c) s:px(8, 9, "green3") s:px(8, 7, head[2].y or "pink2")
        elseif stage == 3 then s:map(6, 15 - tall - 3, head[1], head[2]) end
    end end

    -- Row 3: bounce flower, 3 poses (40x32)
    for pose = 0, 2 do
        s:cell(pose * 40, 48, 40, 32)
        local cy, rx, ry = ({ 20, 24, 17 })[pose + 1], ({ 15, 17, 13 })[pose + 1], ({ 5.5, 4, 7 })[pose + 1]
        for y = cy, 31 do
            s:px(19, y, "green3") s:px(20, y, "green2") s:px(21, y, "green1")
        end
        for i = 0, 8 do
            local h = math.floor(math.sin(i / 8 * math.pi) * 3)
            for k = 0, h do
                s:px(17 - i, 29 - i / 3 - k, k == h and "green4" or "green3")
                s:px(23 + i, 29 - i / 3 - k, k == h and "green3" or "green2")
            end
        end
        if region == "wood" then -- a glowcap
            s:rect(17, cy, 7, 32 - cy, "pink4") s:rect(22, cy, 2, 32 - cy, "pink3") s:rect(16, 30, 9, 2, "pink3")
            for y = cy - math.floor(ry * 2.1), cy + 1 do
                local half = rx * math.sqrt(math.max(0, 1 - ((cy + 1 - y) / (ry * 2.1 + 1)) ^ 2))
                for x = math.floor(20 - half), math.floor(19 + half) do
                    local spot = (hash(math.floor(x / 4), math.floor((y - cy) / 3) + 20, 3) > 0.74) and y < cy - 2
                    s:px(x, y, y >= cy and "pink1" or spot and "pink4" or x < 20 - half * 0.35 and "pink3" or x > 20 + half * 0.55 and "pink1" or "pink2")
                end
            end
        else
        for y = 0, 31 do for x = 0, 39 do
            local dx, dy = (x + 0.5 - 20) / rx, (y + 0.5 - cy) / ry
            local a, d = math.atan2(dy, dx), math.sqrt(dx * dx + dy * dy)
            local edge = 0.86 + 0.14 * math.abs(math.cos(a * 5))
            if d < edge then
                local seam = math.abs(math.cos(a * 5)) < 0.22 and d > 0.4
                local c = d > edge - 0.12 and (dy > 0.1 and "pink1" or "pink2")
                    or seam and "pink2" or dy < -0.2 and "pink4" or dy < 0.35 and "pink3" or "pink2"
                if d < 0.36 then c = dy < -0.08 and "gold3" or dy < 0.16 and "gold2" or "gold1" end
                s:px(x, y, c)
            end
        end end
        end
    end

    -- Row 3, right: carved seed-stone, plain and glowing (24x32)
    for lit = 0, 1 do
        s:cell(128 + lit * 24, 48, 24, 32)
        for y = 2, 31 do
            local half = 3 + math.floor(math.min(6, (y - 2) * 0.55) + hash(y, 0, 4) * 0.9)
            for x = 12 - half, 11 + half do
                local n = noise(x / 3, y / 3, 99, 99, 14)
                local c = x < 12 - half + 2 and "sky4" or x > 9 + half and "plum" or n > 0.68 and "haze1" or "stone"
                if x == 12 - half or x == 11 + half or y == 2 then c = "ink" end
                if y > 27 - hash(x, 0, 3) * 5 and c ~= "ink" then c = hash(x, y, 1) > 0.5 and "green2" or "green3" end
                s:px(x, y, c)
            end
        end
        local glyph = { "xx....xx", "xxx..xxx", ".xx..xx.", "..xxxx..", "...xx...", "...xx...", "..xxxx..", "..xxxx..", "...xx..." }
        s:map(8, 10, glyph, { x = lit == 1 and "gold3" or "plum" })
    end

    -- Row 3, far right: branch platform left / middle / right (16x16)
    for i = 0, 2 do
        s:cell(176 + i * 16, 48, 16, 16)
        for x = 0, 15 do
            local cap = (i == 0 and x < 2) or (i == 2 and x > 13)
            for y = 0, 6 do
                local c = y == 0 and "green4" or y == 1 and "green3" or y == 6 and "ink"
                    or y == 2 and (hash(x, i, 3) > 0.5 and "green2" or "brown3") or y < 5 and "brown2" or "brown1"
                if not (cap and (y == 0 or y == 6)) then s:px(x, y, cap and x % 15 == 0 and "ink" or c) end
            end
            if hash(x, i, 12) > 0.72 then s:px(x, 7, "green2") s:px(x, 8, "green1") end
        end
    end

    -- Vine: 2 variants + tip (16x16), on the row below
    for v = 0, 2 do
        s:cell(176 + v * 16, 64, 16, 16)
        for y = (v == 2 and 6 or 0), 15 do
            local x = 7 + math.floor(math.sin(y / 16 * math.pi * 2) * 1.4 + 0.5)
            s:px(x, y, "green1") s:px(x + 1, y, "green3") s:px(x + 2, y, "green2")
        end
        local leaf = { ".gg..", "gLLg.", "gLGGg", ".gGg.", "..g.." }
        local key = { g = "green1", G = "green3", L = "green4" }
        if v ~= 1 then s:map(1, 7, leaf, key) end
        if v ~= 2 then s:map(10, v == 0 and 1 or 9, { "..gg.", ".gLLg", "gGGLg", ".gGg.", "..g.." }, key) end
    end

    -- Row 5 (y=80): motes of light (8x8 x4), butterflies (8x8, 2 kinds x2), petals
    for f = 0, 3 do
        s:cell(f * 8, 80, 8, 8)
        local r = ({ 1, 2, 3, 2 })[f + 1]
        for k = 1, r do
            local c = k == r and "gold2" or "gold3"
            s:px(3 - k + 0, 3, c) s:px(4 + k, 4, c) s:px(4, 3 - k, c) s:px(3, 4 + k, c)
        end
        s:rect(2, 3, 4, 2, "gold3") s:rect(3, 2, 2, 4, "gold3") s:rect(3, 3, 2, 2, "white")
    end
    for kind = 0, 1 do
        local key = { a = kind == 0 and "violet2" or "gold2", b = kind == 0 and "pink4" or "gold3", o = "ink" }
        s:cell(32 + kind * 16, 80, 8, 8)
        s:map(0, 1, { "aa...aa.", "abaoaba.", ".abobaa.", "..aoa...", ".ab.ba.." }, key)
        s:cell(40 + kind * 16, 80, 8, 8)
        s:map(0, 1, { "..a.a...", "..aoa...", "..bob...", "..aoa...", "...a...." }, key)
    end

    -- Sleeping bounce flower: a closed bud hanging from a bent stem (40x32)
    s:cell(0, 120, 40, 32)
    for i = 0, 40 do
        local t = i / 40
        local x, y = 19 + math.sin(t * 2.6) * 5 * t + t * 2, 31 - math.sin(t * 2.3) * 17
        s:rect(x, y, 2, 1, "green2") s:px(x + 1, y, "green1")
    end
    for y = 14, 25 do for x = 18, 30 do
        local dx, dy = (x + 0.5 - 24) / 4.6, (y + 0.5 - 20) / 5.8
        if dx * dx + dy * dy < 1 then
            s:px(x, y, dx < -0.45 and "pink3" or (x + 1) % 3 == 0 and "pink1" or "pink2")
        end
    end end
    s:rect(22, 13, 5, 2, "green2") s:px(21, 15, "green2") s:px(27, 15, "green1")
    for i = 0, 5 do s:px(17 - i, 29 + i / 4, "green2") s:px(22 + i, 29 + i / 4, "green1") end

    -- Rabbit: asleep, sitting, hopping (16x12)
    local rk = { o = "ink", b = "cream", s = "brown4", w = "white", p = "pink3", e = "ink", c = "pink3" }
    s:cell(48, 128, 16, 12)
    s:map(1, 5, { "...ooooooo....", ".oobbbbbbboo..", "osbbbopppobbo.", "owsbbboooobbo.", "owwbbbbbbobbo.", ".osssbbbbbbco.", "..ooooooooooo." }, rk)
    s:cell(64, 128, 16, 12)
    s:map(1, 1, { ".....oo.oo....", "....opo.opo...", "....opo.opo...", "....obbobbo...", "...oobbbbbbo..", "..obbbbbbebbo.",
        ".osbbbbbbbbco.", "owosbbbbbbbo..", "owwsbbbbbboo..", ".osssbwwbbbo..", "..oooooooooo.." }, rk)
    s:cell(80, 128, 16, 12)
    s:map(0, 1, { "..oooo..........", ".opppboo.oo.....", "..ooobbbobbo....", "....oobbbbbboo..", "..oobbbbbbbebbo.", "owosbbbbbbbbbco.",
        "owwsbbbbbbbboo..", ".ossswwbbboo....", "ossoooooobbo....", "ooo.....oooo...." }, rk)

    -- Interface: sun, leaf (grown), leaf (not yet)
    s:cell(100, 128, 9, 9)
    s:map(0, 0, { "....y....", ".y..y..y.", "..yyyyy..", "..ywwly..", "yyylllyyy", "..yllly..", "..yyyyy..", ".y..y..y.", "....y...." },
        { y = "gold2", l = "gold3", w = "white" })
    for i = 0, 1 do
        s:cell(112 + i * 8, 128, 8, 8)
        s:map(0, 0, { "....ggg.", "..ggLLg.", ".gLLLGg.", ".gLLGGg.", ".gLGGg..", ".gggg...", "g......." },
            { g = i == 0 and "green1" or "plum", L = i == 0 and "green4" or "plum", G = i == 0 and "green3" or "plum" })
    end

    -- Bushes (48x32 x2)
    for i = 0, 1 do
        s:cell(80 + i * 48, 88, 48, 32)
        for k = 0, 5 do
            local x = 9 + k * 6 + hash(k, i, 1) * 3
            local r = 7 + math.sin((k + 0.5) / 6 * math.pi) * (5 + i * 2)
            s:clump(x, 32 - r * 0.62, r, LEAVES, 30 + k + i * 9, { squash = 0.85 })
        end
        for k = 0, 7 do
            local x, y = 8 + hash(k, i, 7) * 30, 14 + hash(k, i, 8) * 12
            s:rect(x, y, 2, 2, i == 0 and "pink3" or "white") s:px(x, y + 1, i == 0 and "pink2" or "gold2")
        end
    end
    s:save(path)
end

-- Three stages of one tree: bare, in bud, in full leaf (112x128 each at k = 1)
local GREEN = { leaves = LEAVES, bud = { "green1", "green2", "green3", "green4", "green5" }, dark = { "green0", "green0", "green1" },
    dots = { "pink4", "pink3", "pink2" } }
-- Trees that were once the player bloom pink, so they stand out in any land.
local BLOSSOM = { leaves = { "pink1", "pink2", "pink3", "pink3", "pink4" }, bud = { "pink1", "pink2", "pink3", "pink4", "white" },
    dark = { "plum", "pink1", "pink1" }, dots = { "gold3", "gold2", "gold1" } }
local SHAPES = {}
function SHAPES.broad(x, y) return x, y, 1 end
function SHAPES.willow(x, y) return x, y * 0.9 + 4, 0.92 end
function SHAPES.windswept(x, y) return x + (74 - y) * 0.42, y * 0.62 + 34, 0.66 end

local function conifer(path, k)
    local W, H = math.floor(112 * k), math.floor(128 * k)
    local s = P.new(W * 3, H)
    local cx = W / 2
    for stage = 0, 2 do
        s:cell(stage * W, 0, W, H)
        s:limb(cx, H, cx, H * 0.10, 9 * k, 2)
        for i = 0, 8 do
            local y = H * (0.2 + i * 0.075)
            local reach = (6 + i * 4.4) * k
            s:limb(cx, y, cx - reach, y + 7 * k, 2, 1) s:limb(cx, y + 3, cx + reach, y + 10 * k, 2, 1)
        end
        if stage > 0 then
            local tiers = stage == 1 and 4 or 7
            for t = tiers, 1, -1 do
                local top, height = H * (0.02 + (t - 1) * 0.115 * 7 / tiers), H * 0.22
                local half = (10 + t * 5.6 * 7 / tiers) * k * (stage == 1 and 0.62 or 1)
                for y = 0, math.floor(height) do
                    local w = half * (y / height) ^ 0.85
                    for x = math.floor(-w), math.floor(w) do
                        local ragged = hash(math.floor(x / 2), t, 3) * 5 * k
                        if y < height - ragged then
                            local lit = -x / math.max(1, w) * 0.3 + hash(math.floor((cx + x) / 2), math.floor(y / 2) + t * 9, 7) * 0.5
                            local c = y > height - ragged - 3 and "pine1" or lit > 0.38 and "pine3" or "pine2"
                            if y < height * 0.34 + hash(math.floor(x / 2), t, 5) * 7 * k and lit > -0.1 then c = x < 0 and "white" or "green3" end
                            s:px(cx + x, top + y, c)
                        end
                    end
                end
            end
        end
    end
    s:save(path)
end

local function tree(path, k, look, shape)
    if shape == "conifer" then return conifer(path, k) end
    local bend = SHAPES[shape or "broad"]
    local W, H = math.floor(112 * k), math.floor(128 * k)
    local s = P.new(W * 3, H)
    local LIMBS = {
        { 56, 128, 54, 84, 13, 9 }, { 54, 86, 60, 58, 9, 6 },
        { 54, 90, 32, 66, 6, 3 }, { 32, 66, 18, 58, 3, 1 }, { 33, 67, 30, 48, 3, 1 },
        { 59, 78, 80, 62, 5, 3 }, { 80, 62, 96, 58, 3, 1 }, { 80, 62, 84, 44, 3, 1 },
        { 60, 60, 48, 38, 5, 2 }, { 60, 60, 70, 34, 5, 2 }, { 48, 38, 40, 28, 2, 1 }, { 70, 34, 76, 22, 2, 1 },
        { 50, 44, 56, 24, 2, 1 },
    }
    local CROWN = {
        { 28, 66, 15 }, { 88, 64, 15 }, { 56, 62, 17 }, { 40, 56, 17 }, { 74, 56, 17 }, { 20, 56, 12 }, { 96, 54, 11 },
        { 32, 42, 17 }, { 80, 40, 17 }, { 56, 44, 19 }, { 46, 27, 16 }, { 68, 25, 16 }, { 57, 17, 13 }, { 57, 34, 14 },
    }
    for i, l in ipairs(LIMBS) do -- the trunk stays put; branches and crown follow the shape
        if i > 1 then
            local a, b = bend(l[1], l[2]) local c, d = bend(l[3], l[4])
            local f = i == 2 and 0 or 1
            LIMBS[i] = { a * f + l[1] * (1 - f), b * f + l[2] * (1 - f), c, d, l[5], l[6] }
        end
    end
    for i, c in ipairs(CROWN) do
        local x, y, r = bend(c[1], c[2])
        CROWN[i] = { x, y, c[3] * (r + 1) / 2, r }
    end
    local thick = 0.35 + 0.65 * k
    for stage = 0, 2 do
        s:cell(stage * W, 0, W, H)
        if stage == 2 then -- shaded leaves behind the branches
            for i, c in ipairs(CROWN) do s:clump(c[1] * k, (c[2] + 3) * k, (c[3] - 1) * k, look.dark, 60 + i) end
        end
        for _, l in ipairs(LIMBS) do
            s:limb(l[1] * k, l[2] * k, l[3] * k, l[4] * k, math.max(1, l[5] * thick), math.max(1, l[6] * thick))
        end
        for i = 0, 5 do -- roots
            local dx = (i - 2.5) * 4 * k
            s:limb(56 * k + dx * 0.6, H - 7 * k, 56 * k + dx * 1.35, H, 4 * k, 3 * k)
        end
        if stage == 1 then
            for i, l in ipairs(LIMBS) do
                if i > 3 then s:clump(l[3] * k, l[4] * k, (5 + hash(i, 0, 1) * 3) * thick, look.bud, i) end
            end
        elseif stage == 2 then
            for i, c in ipairs(CROWN) do
                s:clump(c[1] * k, c[2] * k, (c[3] - 1) * k, look.leaves, 80 + i, { speckle = 0.42, squash = c[4] })
            end
            if shape == "willow" then -- long hanging strands
                for x = 10, 101 do
                    if hash(x, 1, 4) > 0.42 then
                        local from, len = 58 + math.abs(x - 56) * 0.22, 16 + hash(x, 2, 4) * 26
                        for y = 0, len do
                            local c = y > len - 4 and look.leaves[5] or hash(x, math.floor(y / 3), 6) > 0.5 and look.leaves[3] or look.leaves[4]
                            s:px(x * k + (y % 7 > 3 and 1 or 0), (from + y) * k, c)
                        end
                    end
                end
            end
            for i = 1, math.floor(34 * k) do -- blossom
                local c = CROWN[1 + math.floor(hash(i, 1, 1) * #CROWN)]
                local a, r = hash(i, 2, 2) * 6.28, hash(i, 3, 3) * c[3] * 0.8
                local x, y = (c[1] + math.cos(a) * r) * k, (c[2] + math.sin(a) * r) * k
                s:rect(x, y, 2, 2, look.dots[2]) s:px(x, y, look.dots[1]) s:px(x + 1, y + 1, look.dots[3])
            end
        end
    end
    s:save(path)
end

-- Looping backdrop layers, 640x180 each
local W, H = 640, 180

local function sky(path, sun, extra)
    local s = P.new(320, H)
    local ramp = { "sky1", "sky2", "sky3", "sky4", "sky5" }
    for y = 0, H - 1 do for x = 0, 319 do
        local v = math.max(0, math.min(0.999, y / 150)) * (#ramp - 1)
        local i = math.floor(v)
        local f = math.max(0, math.min(1, (v - i - 0.5) * 2.2 + 0.5)) -- calm bands, short dithered joins
        s:px(x, y, ramp[i + 1 + (f > dither(x, y) and 1 or 0)])
    end end
    if extra then extra(s) end
    if sun then
        local cx, cy, r = sun[1], sun[2], sun[3]
        for y = 0, H - 1 do for x = cx - r * 2, cx + r * 2 do
            local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
            if d < r then s:px(x, y, "white") elseif d < r + 2 then s:px(x, y, "sky5")
            elseif d < r * 1.7 and (r * 1.7 - d) / (r * 0.7) > dither(x, y) then s:px(x, y, "sky4") end
        end end
    end
    s:save(path)
end

local function clouds(path, list)
    local s = P.new(W, H)
    local ramp = { "sky3", "sky4", "white", "white" }
    for i, c in ipairs(list or { { 70, 44, 1 }, { 230, 72, 0.7 }, { 350, 34, 0.8 }, { 480, 60, 1.15 }, { 590, 28, 0.6 } }) do
        for k = 0, 6 do
            local r = (6 + math.sin((k + 0.5) / 7 * math.pi) * 10 + hash(k, i, 1) * 4) * c[3]
            s:clump(c[1] + (k - 3) * 10 * c[3], c[2] - r * 0.35, r, ramp, i * 10 + k,
                { wrap = W, flat = r * 0.35 + 3, rough = 0.03, speckle = 0.05 })
        end
    end
    s:save(path)
end

local function waves(base, list)
    return function(x)
        local y = base
        for _, w in ipairs(list) do y = y + math.sin(x / W * math.pi * 2 * w[1] + w[3]) * w[2] end
        return y
    end
end
-- Flat-topped steps, like weathered rock
local function mesa(base, height, cells, seed)
    return function(x)
        local n = noise(x / W * cells, 0, cells, 1, seed)
        return base - math.floor(n * 5) / 4 * height - hash(math.floor(x / 5), 1, seed) * 2
    end
end
-- Sharp mountain faces
local function peaks(base, height, count, seed)
    return function(x)
        local best = 0
        for i = 0, count - 1 do
            local cx = (i + 0.2 + hash(i, 1, seed) * 0.6) / count * W
            local d = math.abs(x - cx) d = math.min(d, W - d)
            local h = height * (0.5 + hash(i, 2, seed) * 0.5)
            best = math.max(best, h - d * (0.55 + hash(i, 3, seed) * 0.35))
        end
        return base - best - hash(math.floor(x / 3), 2, seed) * 2
    end
end

-- colors: speck, body, lit edge. face(x, y, depth, top) may override a pixel.
local function range(path, top, colors, trees, face, over)
    local s = P.new(W, H)
    if trees then
        for i = 1, trees.count do
            local x = math.floor((i - 1 + hash(i, trees.seed, 1) * 0.9) / trees.count * W)
            if hash(i, trees.seed, 5) < (trees.fill or 0.7) then
                local r, y = trees.r * (0.7 + hash(x, 2, 2) * 0.6), top(x)
                if trees.pine then
                    for row = 0, math.floor(r * 3) do
                        local half = row / 3 * (0.72 + 0.28 * ((row % 6) / 5))
                        for dx = -math.floor(half), math.floor(half) do
                            s:px((x + dx) % W, y - r * 3 + row + 2, trees.ramp[row % 6 < 2 and #trees.ramp or dx < 0 and 2 or 1])
                        end
                    end
                else
                    s:rect(x, y - r, 1, r + 2, trees.ramp[1])
                    s:clump(x, y - r * 1.25, r, trees.ramp, x, { wrap = W, squash = 1.15, rough = 0.12, speckle = 0.2 })
                end
            end
        end
    end
    local seed = trees and trees.seed or 5
    for x = 0, W - 1 do
        local t = math.floor(top(x))
        for y = math.max(0, t), H - 1 do
            local d = y - t
            local n = noise(x / 16, y / 5, 40, 40, seed)
            local c = d < 2 and colors[3] or (d < 7 and dither(x, y) > d / 7) and colors[3] or n > 0.70 and colors[1] or colors[2]
            s:px(x, y, face and face(x, y, d, t) or c)
        end
    end
    if over then over(s, top) end
    s:save(path)
end

-- Rows of tall trunks standing in haze
local function trunks(path, count, width, body, lit, dark, seed, floorY)
    local s = P.new(W, H)
    for i = 0, count - 1 do
        local x = math.floor((i + hash(i, 1, seed) * 0.8) / count * W)
        local w = math.floor(width * (0.6 + hash(i, 2, seed) * 0.8))
        for y = 0, H - 1 do
            local flare = math.max(0, y - floorY + 14) ^ 1.5 * 0.12
            for dx = -math.floor(w / 2 + flare), math.floor(w / 2 + flare) do
                local f = (dx + w / 2) / w
                local bark = hash(math.floor((x + dx) / 2), math.floor(y / 7), seed) > 0.8
                s:px((x + dx) % W, y, f < 0.2 and lit or (f > 0.75 or bark) and dark or body)
            end
        end
        if hash(i, 4, seed) > 0.4 then -- a branch
            local by, side = 30 + hash(i, 5, seed) * 50, hash(i, 6, seed) > 0.5 and 1 or -1
            for k = 0, 22 + w do for t = 0, math.max(1, 3 - k / 12) do s:px((x + side * k) % W, by - k * 0.5 + t, t == 0 and lit or body) end end
        end
    end
    for x = 0, W - 1 do
        for y = math.floor(floorY + math.sin(x / W * math.pi * 6 + seed) * 4), H - 1 do
            s:px(x, y, hash(math.floor(x / 3), y, seed) > 0.86 and lit or y < floorY + 3 and lit or body)
        end
    end
    s:save(path)
end

---------------------------------------------------------------- the five regions
local THEMES = {
    meadow = { trees = "broad" },
    wood = { trees = "broad", colors = {
        green0 = "10263a", green1 = "17454f", green2 = "1f6b5f", green3 = "3c9a70", green4 = "82c77c", green5 = "c6ea9e",
        plum = "2b2140", brown1 = "44304f", brown2 = "66495c", brown3 = "8d6a68", brown4 = "b39480",
        sky1 = "1f3f66", sky2 = "2f6583", sky3 = "4c9399", sky4 = "86c4ac", sky5 = "d2ecb8",
        haze1 = "6db3a8", haze2 = "448a8d", haze3 = "2c6673", haze4 = "1d4a5c",
        pink1 = "23759c", pink2 = "35b3c4", pink3 = "80ead8", pink4 = "dcfff0", violet1 = "b0552f", violet2 = "eb9145" } },
    marsh = { trees = "willow", colors = {
        green0 = "2c2f42", green1 = "46503f", green2 = "6a7440", green3 = "989c48", green4 = "cbc25a", green5 = "f0e694",
        plum = "3a2b45", brown1 = "50404c", brown2 = "6f5a53", brown3 = "93795c", brown4 = "b9a077",
        sky1 = "6f649f", sky2 = "a87ba6", sky3 = "dc9b98", sky4 = "f5c592", sky5 = "fdeab4",
        haze1 = "d9a896", haze2 = "ad838f", haze3 = "806884", haze4 = "5a5173",
        pink1 = "474f9e", pink2 = "6d80d2", pink3 = "a6b8f0", pink4 = "e2e8ff", violet1 = "a5456c", violet2 = "e888a2" } },
    cliffs = { trees = "windswept", colors = {
        green0 = "2a4150", green1 = "3d6459", green2 = "63925c", green3 = "98b965", green4 = "d3db78", green5 = "f6f2aa",
        plum = "5a2f47", brown1 = "80403f", brown2 = "ad5f43", brown3 = "d28a55", brown4 = "f0bd80",
        sky1 = "4690d0", sky2 = "78b6e4", sky3 = "abd8ef", sky4 = "dcf0ee", sky5 = "fef6de",
        haze1 = "c9d3e4", haze2 = "aab3d2", haze3 = "8f91bc", haze4 = "7573a4",
        pink1 = "a33b3f", pink2 = "e0623f", pink3 = "f89c58", pink4 = "ffdca4" } },
    snow = { trees = "conifer", colors = {
        green0 = "3d5580", green1 = "6b8db8", green2 = "9bbcdd", green3 = "c8dff1", green4 = "ecf5fc", green5 = "ffffff",
        plum = "2d3154", brown1 = "414a72", brown2 = "5b6893", brown3 = "7f8db4", brown4 = "a9b6d2",
        sky1 = "6473b6", sky2 = "979cd1", sky3 = "ccb8dd", sky4 = "f2d0d8", sky5 = "feeddd",
        haze1 = "c6cbe6", haze2 = "a3add4", haze3 = "808dbd", haze4 = "5f70a4",
        gold2 = "f6c04e", violet1 = "6a4fae", violet2 = "b08be6" } },
}
P.color.pine1, P.color.pine2, P.color.pine3 = { 0.13, 0.25, 0.33 }, { 0.19, 0.38, 0.42 }, { 0.32, 0.55, 0.51 }
P.color.water1, P.color.water2 = { 0.55, 0.50, 0.68 }, { 0.93, 0.74, 0.66 }

local BACK = {}
function BACK.meadow(at)
    sky(at("sky"), { 236, 34, 13 })
    clouds(at("clouds"))
    range(at("far"), waves(98, { { 2, 13, 0.4 }, { 5, 6, 1.9 }, { 11, 2, 0.6 } }), { "haze1", "haze1", "sky3" },
        { count = 26, r = 4, seed = 3, fill = 0.4, ramp = { "haze2", "haze1", "haze1" } })
    range(at("mid"), waves(120, { { 1, 9, 2.2 }, { 4, 7, 0.3 }, { 9, 2, 1.1 } }), { "haze3", "haze2", "haze1" },
        { count = 30, r = 8, seed = 8, ramp = { "haze4", "haze3", "haze2", "haze1" } })
    range(at("near"), waves(146, { { 2, 6, 1.0 }, { 5, 5, 2.7 }, { 13, 1.5, 0 } }), { "haze4", "haze3", "green3" },
        { count = 26, r = 12, seed = 12, ramp = { "green1", "haze4", "haze3", "green3" } })
end
function BACK.wood(at)
    sky(at("sky"), nil, function(s) -- shafts of light
        for i = 0, 5 do
            local x0, w = 30 + i * 52 + hash(i, 1, 1) * 20, 8 + hash(i, 2, 1) * 14
            for y = 0, 150 do for x = 0, w do
                if dither(math.floor(x0 + x - y * 0.45), y) < 0.34 * (1 - y / 170) then s:px(x0 + x - y * 0.45, y, "sky4") end
            end end
        end
    end)
    trunks(at("clouds"), 22, 7, "haze1", "sky4", "haze1", 4, 138)
    trunks(at("far"), 15, 12, "haze2", "haze1", "haze3", 7, 146)
    trunks(at("mid"), 9, 22, "haze3", "haze2", "haze4", 11, 154)
    local s = P.new(W, H) -- leaves overhead, ferns below
    for i = 0, 46 do
        s:clump(i * 14 + hash(i, 1, 9) * 8, -4 + hash(i, 2, 9) * 14, 12 + hash(i, 3, 9) * 8, { "green0", "haze4", "haze4", "haze3" }, i, { wrap = W })
        s:clump(i * 14 + hash(i, 4, 9) * 8, 176 - hash(i, 5, 9) * 10, 11 + hash(i, 6, 9) * 6, { "green0", "haze4", "green1", "green2" }, 90 + i, { wrap = W })
    end
    for i = 0, 17 do -- distant glowcaps
        local x, y = (i * 37 + hash(i, 1, 2) * 20) % W, 158 + hash(i, 2, 2) * 10
        s:rect(x, y, 5, 2, "pink2") s:rect(x + 1, y - 1, 3, 1, "pink3") s:rect(x + 2, y + 2, 1, 4, "pink4")
    end
    s:save(at("near"))
end
function BACK.marsh(at)
    sky(at("sky"), { 210, 92, 21 })
    clouds(at("clouds"), { { 60, 40, 0.8 }, { 210, 26, 0.6 }, { 380, 52, 1 }, { 540, 34, 0.7 } })
    local function shine(level) -- still water with broken reflections
        return function(x, y, d, t)
            if y < level then return nil end
            local n = noise(x / 22, y / 2, 640 / 22, 90, 17)
            return n > 0.66 and "water2" or n < 0.3 and "haze2" or "water1"
        end
    end
    range(at("far"), waves(116, { { 3, 5, 0.4 }, { 7, 3, 1.9 } }), { "haze1", "haze1", "sky4" },
        { count = 34, r = 5, seed = 3, fill = 0.55, ramp = { "haze2", "haze1", "haze1" } }, shine(122))
    local function reeds(color, tip, count, seed)
        return function(s, top)
            for i = 0, count do
                local x, h = (i * W / count + hash(i, 1, seed) * 9) % W, 9 + hash(i, 2, seed) * 15
                for y = 0, h do s:px((x + (y / h) ^ 2 * 3) % W, top(x) - y + 2, color) end
                if hash(i, 3, seed) > 0.5 then s:rect((x + 2) % W, top(x) - h, 2, 5, tip) end
            end
        end
    end
    range(at("mid"), waves(134, { { 2, 4, 2.2 }, { 5, 4, 0.3 } }), { "haze3", "haze2", "haze1" },
        { count = 18, r = 11, seed = 8, fill = 0.6, ramp = { "haze4", "haze3", "haze2", "haze1" } }, shine(143), reeds("haze3", "haze4", 90, 4))
    range(at("near"), waves(158, { { 3, 5, 1.0 }, { 5, 3, 2.7 } }), { "haze4", "haze3", "green2" }, nil, nil, reeds("haze4", "brown1", 130, 6))
end
function BACK.cliffs(at)
    sky(at("sky"), { 70, 36, 12 })
    clouds(at("clouds"), { { 50, 60, 1.3 }, { 190, 30, 0.7 }, { 330, 78, 1.2 }, { 470, 40, 0.8 }, { 590, 92, 1 } })
    local function strata(a, b, lit)
        return function(x, y, d)
            if d < 2 then return lit end
            local band = math.floor((y + noise(x / 20, 0, 32, 1, 3) * 6) / 7) % 3
            return hash(math.floor(x / 3), math.floor(y / 9), 6) > 0.9 and a or band == 0 and a or b
        end
    end
    range(at("far"), mesa(150, 78, 9, 3), { "haze1", "haze1", "sky4" }, nil, strata("haze1", "sky3", "white"))
    range(at("mid"), mesa(172, 88, 7, 9), { "haze2", "haze2", "haze1" }, nil, strata("haze3", "haze2", "haze1"))
    range(at("near"), mesa(186, 70, 8, 15), { "haze3", "haze3", "haze2" }, nil, function(x, y, d)
        if d < 2 then return "haze2" end
        return strata("haze4", "haze3", "haze3")(x, y, d)
    end)
end
function BACK.snow(at)
    sky(at("sky"), { 250, 58, 11 }, function(s) -- a faint aurora
        for x = 0, 319 do
            local y0 = 22 + math.sin(x / 320 * math.pi * 4) * 9
            for y = 0, 26 do
                if dither(x, y) < (1 - y / 26) * 0.5 * (0.5 + noise(x / 6, 0, 54, 1, 8) * 0.6) then s:px(x, y0 + y, y < 10 and "aurora1" or "aurora2") end
            end
        end
    end)
    clouds(at("clouds"), { { 90, 88, 0.9 }, { 300, 70, 0.6 }, { 500, 96, 1.1 } })
    local function faces(top, lit, shade, rock)
        return function(x, y, d)
            local slope = top((x + 4) % W) - top((x - 4) % W)
            local n = hash(math.floor(x / 3), math.floor(y / 3), 9)
            if d > 26 + n * 22 then return n > 0.5 and rock or shade end
            return slope < 0 and lit or shade
        end
    end
    local a, b = peaks(150, 92, 7, 4), peaks(164, 74, 8, 12)
    range(at("far"), a, { "haze1", "haze1", "white" }, nil, faces(a, "sky5", "haze1", "haze2"))
    range(at("mid"), b, { "haze2", "haze2", "white" }, nil, faces(b, "green4", "haze2", "haze3"))
    range(at("near"), waves(152, { { 2, 6, 1.0 }, { 5, 5, 2.7 } }), { "green3", "green4", "white" },
        { count = 44, r = 11, seed = 12, fill = 0.8, pine = true, ramp = { "haze4", "haze3", "white" } })
end
P.color.aurora1, P.color.aurora2 = { 0.56, 0.88, 0.83 }, { 0.66, 0.70, 0.93 }

return function(dir)
    for name, theme in pairs(THEMES) do
        P.setTheme(theme.colors)
        local function env(what) return ("%s/environment/%s_%s.png"):format(dir, name, what) end
        tiles(env("tiles"))
        props(env("props"), name)
        tree(env("tree"), 1, GREEN, theme.trees)
        tree(env("oak"), 0.62, GREEN, theme.trees)
        BACK[name](function(what) return ("%s/background/%s_%s.png"):format(dir, name, what) end)
    end
    P.setTheme()
    for i, k in ipairs({ 0.45, 0.72, 1 }) do tree(dir .. "/environment/ancestor_" .. i .. ".png", k, BLOSSOM) end
end
