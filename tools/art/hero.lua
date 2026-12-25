-- The hero: a seed with a face and two leaves that react to motion.
-- Frames are assembled from hand-drawn parts so every pose stays on model.
local P = require("paint")

local W, H = 28, 32 -- cell; feet stand on the bottom row, centred
local KEY = {
    o = "ink", l = "cream", b = "brown4", s = "brown3", d = "brown2", w = "white", c = "pink2",
    g = "green1", G = "green3", L = "green4", t = "green2",
    p = "pink1", R = "pink2", F = "pink3", Q = "pink4", y = "gold2",
}

local BODY = {
    normal = {
        "....oooo....",
        "..oolllboo..",
        ".olwlllbbbo.",
        ".olllbbbbbo.",
        "ollbbbobbobo",
        "olbbbbobbobo",
        "obbbbcbbbbco",
        "obbbbbbbbbbo",
        "osbbbbbbbbso",
        ".ossbbbbsso.",
        "..oossssoo..",
        "....oooo....",
    },
    squash = {
        "....oooooo....",
        "..oollllbboo..",
        ".ollwllbbbbbo.",
        "ollllbbbbbbbbo",
        "olbbbbbobbobbo",
        "obbbbbcbbbbcbo",
        "osbbbbbbbbbbso",
        ".osssbbbbssso.",
        "..oooooooooo..",
    },
    tall = {
        "...oooo...",
        "..ollbbo..",
        ".olwlbbbo.",
        ".ollbbbbo.",
        "ollbbobbob",
        "olbbbobbob",
        "olbbcbbbbo",
        "obbbbbbbbo",
        "obbbbbbbbo",
        "osbbbbbbso",
        "osbbbbbbso",
        ".ossbbsso.",
        "..osssso..",
        "...oooo...",
    },
    back = {
        "....oooo....",
        "..oolllboo..",
        ".olwlllbbbo.",
        ".ollllbbbbo.",
        "ollllbbbbbbo",
        "olllbbbbbbbo",
        "ollbbbdbbbbo",
        "obbbbbdbbbbo",
        "osbbbbdbbbso",
        ".ossbbbbsso.",
        "..oossssoo..",
        "....oooo....",
    },
}
-- keep the outline closed beside the far eye
BODY.tall[5], BODY.tall[6] = "ollbbobboo", "olbbbobboo"

local LEAF = { -- ax: column of the stem
    rest = { ax = 6, rows = {
        ".ggg.....ggg",
        "gLLGg...gLLg",
        ".gGGGg.gLGg.",
        "..ggtgggGg..",
        ".....gt.g...",
        "......t.....",
    } },
    sway = { ax = 6, rows = {
        "..........gg",
        ".gggg...ggLg",
        "gLLGGg.gLGGg",
        ".ggGGtggGg..",
        "...ggtg.g...",
        "......t.....",
    } },
    up = { ax = 5, rows = {
        ".gg.....gg.",
        "gLLg...gLLg",
        "gLGg...gLGg",
        "gLGGg.gLGGg",
        ".gGGg.gGGg.",
        "..gGGtGGg..",
        "...ggtgg...",
        ".....t.....",
    } },
    back = { ax = 9, rows = {
        "..gggg.....",
        ".gLLLGgg...",
        "..ggGGGGg..",
        ".ggggggGtg.",
        "gLLGGGGgt..",
        ".ggggggg.t.",
    } },
    back2 = { ax = 9, rows = {
        ".gggg......",
        "gLLLGggg...",
        ".ggGGGGGg..",
        "..gggggGtg.",
        ".gLLGGGgt..",
        "gGgggggg.t.",
        ".g.........",
    } },
    down = { ax = 6, rows = {
        "...ggg.ggg...",
        ".ggGLLgLLGgg.",
        "gGLGGgtgGGLGg",
        "gGGg..t..gGGg",
        ".gg...t...gg.",
    } },
    parasol = { ax = 11, rows = {
        ".......pppppppp........",
        "....pppFFQQQQFFppp.....",
        "..ppFFFpFQQQQFpFFFpp...",
        ".pFQQFpFFQQQQFFpFQQFp..",
        "pFQQQFpFQQQQQQFpFQQQFp.",
        "pFFQFFpFFQQQQFFpFFQFFp.",
        "pRFFFRpRFFFFFFRpRFFFRp.",
        ".pRRRp.pRRRRRRp.pRRRp..",
        "..ppp...ppytpp...ppp...",
        "...........t...........",
        "...........t...........",
    } },
}

-- Each pose: body, leaf, y (body lift), feet {x, lift, long} relative to centre
local POSES = {
    { "normal", "rest", 0, { { -4, 0 }, { 1, 0 } } },             -- 1-4 idle
    { "normal", "sway", 0, { { -4, 0 }, { 1, 0 } } },
    { "normal", "sway", -1, { { -4, 0 }, { 1, 0 } } },
    { "normal", "rest", -1, { { -4, 0 }, { 1, 0 } } },
    { "normal", "rest", 0, { { -4, 0 }, { 1, 0 } }, blink = true }, -- 5 blink
    { "normal", "back", 0, { { -6, 1 }, { 3, 0 } } },             -- 6-11 run
    { "normal", "back2", -1, { { -4, 2 }, { 2, 0 } } },
    { "normal", "back", 1, { { 0, 2 }, { -1, 0 } } },
    { "normal", "back", 0, { { 3, 0 }, { -6, 1 } } },
    { "normal", "back2", -1, { { 2, 0 }, { -4, 2 } } },
    { "normal", "back", 1, { { -1, 0 }, { 0, 2 } } },
    { "tall", "down", 0, { { -3, 0 }, { 1, 1 } } },               -- 12 rise
    { "normal", "rest", 1, { { -5, 1 }, { 2, 0 } } },             -- 13 peak
    { "normal", "up", 1, { { -5, 0 }, { 3, 1 } } },               -- 14 fall
    { "normal", "up", 1, { { -5, 1 }, { 3, 0 } } },               -- 15 fall
    { "squash", "down", 0, { { -6, 0 }, { 3, 0 } } },             -- 16 land
    { "normal", "parasol", 1, { { -4, 0 }, { 1, 1 } } },          -- 17 glide
    { "normal", "parasol", 1, { { -3, 1 }, { 2, 0 } } },          -- 18 glide
    { "back", "rest", 1, { { -5, 0 }, { 2, 2 } } },               -- 19 climb
    { "back", "sway", 1, { { -5, 2 }, { 2, 0 } } },               -- 20 climb
}

local BUD = { "..R..", ".RFR.", "RFQFR", "RFFFR", "gRRRg", ".ggg." }
local FLOWER = {
    "..ppp.ppp..", ".pFFFpFFFp.", "pFQQFyFQQFp", ".pFQyyyQFp.", "pFQQFyFQQFp", ".pFFFpFFFp.", "..ppp.ppp..",
}

-- form: 1 sprout, 2 vine, 3 bud, 4 bloom
local function sheet(path, form)
    local s = P.new(W * 10, H * 2)
    for i, pose in ipairs(POSES) do
        s:cell(((i - 1) % 10) * W, math.floor((i - 1) / 10) * H, W, H)
        local body, leaf = BODY[pose[1]], LEAF[pose[2]]
        local bw, bh = #body[1], #body
        local bx, by = 14 - bw / 2, H - 1 - bh - pose[3]
        for _, f in ipairs(pose[4]) do
            s:rect(14 + f[1], H - 2 - f[2], 3, 2, "ink")
            s:px(14 + f[1] + 1, H - 2 - f[2], "brown2")
        end
        s:map(14 - leaf.ax, by - #leaf.rows + 1, leaf.rows, KEY)
        s:map(bx, by, body, KEY)
        if form >= 2 then -- a skirt of leaves
            for y = bh - 5, bh - 2 do for x = 0, bw - 1 do
                local ch = body[y + 1]:sub(x + 1, x + 1)
                if ch ~= "." and ch ~= "o" and (y > bh - 5 or x % 3 ~= 0) then
                    s:px(bx + x, by + y, ch == "s" and "green2" or x % 3 == 1 and "green4" or "green3")
                end
            end end
        end
        local lean = pose[2]:sub(1, 4) == "back" and -3 or 0
        if pose[2] ~= "parasol" then
            if form == 2 then -- curling tendril
                s:map(17 + lean, by - 5, { ".gg.", "g..g", "g.g.", ".g..", "g..." }, { g = "green2" })
            elseif form == 3 then s:map(12 + lean, by - 5, BUD, KEY)
            elseif form == 4 then s:map(9 + lean, by - 6, FLOWER, KEY) end
        end
        if pose.blink then
            for _, ex in ipairs({ 6, 9 }) do
                s:px(bx + ex, by + 4, "brown4")
                s:px(bx + ex, by + 5, "ink")
            end
        end
    end
    s:save(path)
end

return function(dir)
    for form = 1, 4 do sheet(dir .. "/hero_" .. form .. ".png", form) end
end
