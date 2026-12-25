local S = require("synth")
local RATE, TAU = 44100, math.pi * 2
local sin, exp, min, max = math.sin, math.exp, math.min, math.max

return function(dir)
    local function make(name, seconds, peak, build, wet)
        local n = math.floor(seconds * RATE)
        local b = S.buffer(n)
        build(function(start, len, gain, fn) S.once(b, n, start, len, gain, fn, RATE) end)
        local ch = { b }
        if wet then ch = { S.reverb(b, n, wet, { rate = RATE, loop = false, feedback = 0.74 }) } end
        for _, c in ipairs(ch) do -- fade the ends so nothing clicks
            for i = 0, 1500 do c[n - 1 - i] = c[n - 1 - i] * i / 1500 end
            for i = 0, 40 do c[i] = c[i] * i / 40 end
        end
        S.level(ch, n, peak)
        S.save(dir .. "/" .. name .. ".wav", ch, n, RATE)
    end
    -- A tone sliding from f0 to f1
    local function slide(f0, f1, time, decay, attack)
        local phase, last = 0, 0
        return function(t)
            local k = min(1, t / time)
            phase = phase + TAU * (f0 + (f1 - f0) * (1 - (1 - k) ^ 2)) * (t - last)
            last = t
            return (sin(phase) + 0.18 * sin(phase * 2)) * exp(-t / decay) * min(1, t / (attack or 0.006))
        end
    end

    for i = 1, 3 do -- soft step: grass brush over a small thud
        make("step" .. i, 0.14, 0.22, function(add)
            add(0, 0.12, 0.7, S.puff(0.006, 0.022 + i * 0.003, 0.10, 0.34 + i * 0.05))
            add(0, 0.10, 0.30, slide(130 + i * 12, 75, 0.05, 0.022))
        end)
    end
    make("jump", 0.32, 0.34, function(add)
        add(0, 0.28, 0.6, slide(300, 560, 0.13, 0.075, 0.008))
        add(0, 0.16, 0.35, S.puff(0.01, 0.04, 0.12, 0.4))
    end)
    make("land", 0.26, 0.40, function(add)
        add(0, 0.24, 0.8, slide(135, 58, 0.09, 0.055, 0.003))
        add(0, 0.16, 0.7, S.puff(0.004, 0.036, 0.08, 0.30))
    end)
    make("glide", 0.55, 0.26, function(add)
        add(0, 0.12, 0.4, slide(240, 380, 0.07, 0.035))
        local puff = S.puff(0.07, 0.15, 0.08, 0.25)
        add(0, 0.52, 1, puff)
    end)
    make("bounce", 0.6, 0.42, function(add)
        add(0, 0.5, 0.6, slide(170, 460, 0.18, 0.13, 0.004))
        add(0.02, 0.5, 0.35, S.kalimba(S.hz(74), 0.5))
        add(0.08, 0.5, 0.30, S.kalimba(S.hz(81), 0.5))
    end, 0.2)
    make("rustle", 0.24, 0.24, function(add)
        for i = 0, 3 do add(i * 0.035, 0.1, 0.6 - i * 0.1, S.puff(0.008, 0.02, 0.2, 0.55)) end
    end)
    make("light", 1.0, 0.34, function(add) -- pitched by the game to notes of the song
        add(0, 0.95, 0.6, S.kalimba(S.hz(74), 0.8))
        add(0.05, 0.9, 0.22, S.bell(S.hz(86)))
    end, 0.35)
    make("bloom", 2.4, 0.42, function(add) -- a patch of land waking up
        for i, m in ipairs({ 62, 69, 74, 78, 81, 86 }) do
            add((i - 1) * 0.075, 2, 0.34, S.kalimba(S.hz(m), 1.4))
            add((i - 1) * 0.075 + 0.02, 2, 0.10, S.bell(S.hz(m + 12)))
        end
        add(0, 1.4, 0.35, function(t) return S.rand() * 0.12 * min(1, t / 0.4) * exp(-t * 2.4) end)
    end, 0.55)
    make("fall", 0.9, 0.30, function(add) -- returned to safe ground
        for i, m in ipairs({ 74, 69, 66, 62 }) do add((i - 1) * 0.09, 0.6, 0.4, S.kalimba(S.hz(m), 0.5)) end
    end, 0.35)

    make("wake", 1.3, 0.38, function(add) -- light given away: a warm rising pair
        add(0, 1, 0.4, S.kalimba(S.hz(66), 1.0))
        add(0.10, 1, 0.4, S.kalimba(S.hz(74), 1.0))
        add(0.20, 1, 0.3, S.bell(S.hz(81)))
        add(0, 0.6, 0.5, S.puff(0.2, 0.15, 0.06, 0.3))
    end, 0.45)
    make("evolve", 2.2, 0.42, function(add)
        for i, m in ipairs({ 57, 62, 66, 69, 74, 78, 81 }) do add((i - 1) * 0.06, 1.8, 0.3, S.harp(S.hz(m))) end
        for i, m in ipairs({ 74, 78, 81 }) do add(0.5, 1.6, 0.16, S.bell(S.hz(m))) end
    end, 0.5)
    make("root", 4.5, 0.42, function(add) -- a life given to the land: slow, low and settled
        for i, m in ipairs({ 50, 57, 62, 66, 69 }) do add(0.02 * i, 4.2, 0.20, S.pad(S.hz(m), 4.2)) end
        for i, m in ipairs({ 78, 76, 74, 69, 66, 62 }) do add(0.3 + i * 0.36, 2, 0.24, S.kalimba(S.hz(m), 1.6)) end
    end, 0.5)
    make("burst", 1.8, 0.45, function(add)
        add(0, 0.6, 0.7, slide(90, 48, 0.2, 0.16, 0.004))
        add(0, 1.4, 0.8, S.puff(0.05, 0.35, 0.05, 0.4))
        for i, m in ipairs({ 74, 81, 86, 90 }) do add(0.03 * i, 1.5, 0.22, S.bell(S.hz(m))) end
    end, 0.5)
    make("nope", 0.25, 0.22, function(add) add(0, 0.2, 0.5, slide(210, 160, 0.1, 0.05)) end)

    make("splash", 0.8, 0.36, function(add)
        add(0, 0.7, 0.9, S.puff(0.01, 0.12, 0.10, 0.5))
        for i, f in ipairs({ 520, 700, 610, 880 }) do add(0.06 + i * 0.07, 0.12, 0.25, slide(f, f * 1.7, 0.06, 0.03)) end
    end, 0.25)
    make("free", 1.4, 0.40, function(add) -- a thorn knot lets go
        for i = 0, 4 do add(i * 0.03, 0.08, 0.7, S.puff(0.002, 0.012, 0.25, 0.9)) end
        add(0.05, 0.3, 0.5, slide(150, 70, 0.1, 0.07))
        for i, m in ipairs({ 62, 69, 74 }) do add(0.14 + i * 0.07, 1.1, 0.3, S.kalimba(S.hz(m), 1)) end
    end, 0.4)
    make("heart", 5, 0.5, function(add) -- two beats, then everything opens
        for _, at in ipairs({ 0, 0.26, 1.0, 1.26 }) do add(at, 0.4, at % 1 == 0 and 0.9 or 0.6, slide(74, 44, 0.12, 0.10, 0.004)) end
        for i, m in ipairs({ 50, 57, 62, 66, 69, 74, 78 }) do add(1.7 + i * 0.07, 3.1, 0.16, S.pad(S.hz(m), 3)) end
        for i, m in ipairs({ 74, 78, 81, 86, 90, 93 }) do add(1.9 + i * 0.12, 2.4, 0.16, S.bell(S.hz(m))) end
    end, 0.6)
    -- Voices
    make("rabbit", 0.3, 0.2, function(add) add(0, 0.1, 0.5, slide(900, 1300, 0.05, 0.03)) add(0.1, 0.1, 0.4, slide(1000, 1400, 0.05, 0.03)) end, 0.2)
    make("fox", 0.5, 0.3, function(add) add(0, 0.16, 0.6, slide(620, 980, 0.05, 0.05)) add(0.17, 0.2, 0.6, slide(1000, 560, 0.12, 0.06)) end, 0.25)
    make("frog", 0.6, 0.3, function(add)
        for i = 0, 1 do add(i * 0.24, 0.2, 0.8, function(t) return sin(TAU * 190 * t) * (0.5 + 0.5 * sin(TAU * 46 * t)) * sin(math.pi * min(1, t / 0.18)) end) end
    end, 0.2)
    make("owl", 1.3, 0.34, function(add)
        for _, h in ipairs({ { 0, 0.22 }, { 0.36, 0.7 } }) do
            add(h[1], h[2], 0.6, function(t) return sin(TAU * (370 * t - 18 * t * t)) * sin(math.pi * min(1, t / h[2])) end)
        end
    end, 0.5)
    make("swallow", 0.6, 0.24, function(add)
        for i, f in ipairs({ 3000, 3700, 3200, 4100 }) do add((i - 1) * 0.09, 0.08, 0.5, slide(f, f * 1.25, 0.05, 0.03)) end
    end, 0.35)
    make("deer", 1.0, 0.3, function(add) add(0, 0.8, 0.6, function(t) return (sin(TAU * (250 * t + 30 * t * t)) + 0.4 * sin(TAU * 2 * (250 * t + 30 * t * t))) * sin(math.pi * min(1, t / 0.7)) ^ 1.5 end) end, 0.5)

    -- Wind over dead land. Every movement completes whole cycles in the loop.
    local secs = 16
    local n = secs * S.RATE
    local ch = {}
    for side = 1, 2 do
        local b = S.buffer(n)
        local lo, band = 0, 0
        for pass = 1, 2 do -- the second pass settles the filter
            for i = 0, n - 1 do
                local t = i / n
                local gust = 0.55 + 0.25 * sin(TAU * (t + side * 0.12)) + 0.2 * sin(TAU * (3 * t + side * 0.21))
                local f = 2 * sin(math.pi * (240 + 330 * gust) / S.RATE)
                local hi = S.rand() - lo - 0.55 * band
                band = band + f * hi
                lo = lo + f * band
                b[i] = band * (0.35 + 0.65 * gust)
            end
        end
        local fade = 4000 -- crossfade the seam
        for i = 0, fade - 1 do
            local k = i / fade
            b[n - fade + i] = b[n - fade + i] * math.sqrt(1 - k) + b[fade - 1 - i] * math.sqrt(k)
        end
        ch[side] = b
    end
    S.level(ch, n, 0.5, 0.07)
    S.save(dir .. "/../music/wind.wav", ch, n)

    -- Birds: a few short whistled phrases with long rests
    local b = S.buffer(n)
    local function chirp(at, f0, f1, len, gain)
        S.add(b, n, at, len, gain, function(t)
            local k = t / len
            return sin(TAU * (f0 * t + (f1 - f0) * t * k * 0.5)) * sin(math.pi * k) ^ 1.5
        end)
    end
    for _, p in ipairs({ { 0.8, 2900 }, { 4.6, 3500 }, { 6.1, 2700 }, { 10.2, 3300 }, { 13.0, 2950 } }) do
        for i = 0, 2 + math.floor(p[1]) % 3 do
            chirp(p[1] + i * 0.17, p[2] + i * 120, p[2] + 650 - i * 180, 0.10 + (i % 2) * 0.04, 0.3)
        end
    end
    local l, r = S.reverb(b, n, 0.8)
    S.level({ l, r }, n, 0.16)
    S.save(dir .. "/../music/birds.wav", { l, r }, n)

    -- Evening: crickets near and far
    local c = S.buffer(n)
    for _, voice in ipairs({ { 4100, 0.8, 0.05 }, { 4550, 1.6, 0.03 }, { 3800, 2, 0.02 } }) do
        for at = 0, secs - 0.01, voice[2] do
            for pulse = 0, 3 do
                S.add(c, n, at + voice[2] * 0.13 + pulse * 0.055, 0.045, voice[3] * 6, function(t) return sin(TAU * voice[1] * t) * sin(math.pi * t / 0.045) end)
            end
        end
    end
    local cl, cr = S.reverb(c, n, 0.6)
    S.level({ cl, cr }, n, 0.09)
    S.save(dir .. "/../music/crickets.wav", { cl, cr }, n)
end
