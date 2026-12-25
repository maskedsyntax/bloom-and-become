-- The instruments. Each returns fn(t): the sample at t seconds.
-- Shared by the live music and by tools/audio, which makes the sound effects.
local ffi = require("ffi")
local S = {}
S.RATE = 22050
local TAU, sin, exp, floor = math.pi * 2, math.sin, math.exp, math.floor

function S.buffer(n) return ffi.new("double[?]", n), n end
function S.hz(midi) return 440 * 2 ^ ((midi - 69) / 12) end

local rng = love.math.newRandomGenerator(11)
function S.rand() return rng:random() * 2 - 1 end

-- Adds a voice into a looping buffer. fn(t) returns a sample.
function S.add(buf, n, start, seconds, gain, fn, rate)
    rate = rate or S.RATE
    local s0 = floor(start * rate + 0.5)
    for i = 0, floor(seconds * rate) - 1 do
        local k = (s0 + i) % n
        buf[k] = buf[k] + fn(i / rate) * gain
    end
end

-- Same, but stops at the end of the buffer (for one-shot effects).
function S.once(buf, n, start, seconds, gain, fn, rate)
    local s0 = floor(start * rate)
    for i = 0, math.min(floor(seconds * rate), n - s0) - 1 do
        buf[s0 + i] = buf[s0 + i] + fn(i / rate) * gain
    end
end

-- Soft mallet on wood: quick bright knock, warm ringing body.
function S.kalimba(f, decay)
    decay = decay or 1.3
    return function(t)
        local a = math.min(1, t / 0.004)
        return a * (sin(TAU * f * t) * exp(-t / decay * 2.6)
            + 0.30 * sin(TAU * f * 2.0 * t) * exp(-t / decay * 5)
            + 0.14 * sin(TAU * f * 3.01 * t) * exp(-t / decay * 9)
            + 0.10 * sin(TAU * f * 5.4 * t) * exp(-t * 32))
    end
end

function S.harp(f)
    return function(t)
        local v = 0
        for k = 1, 6 do
            v = v + sin(TAU * f * k * (1 + 0.0004 * k * k) * t) * exp(-t * (1.5 + k * 1.15)) / k ^ 1.55
        end
        return v * math.min(1, t / 0.006)
    end
end

function S.bell(f)
    return function(t)
        return math.min(1, t / 0.003) * (sin(TAU * f * t) * exp(-t * 1.5)
            + 0.35 * sin(TAU * f * 2.76 * t) * exp(-t * 3.6)
            + 0.12 * sin(TAU * f * 5.4 * t) * exp(-t * 7))
    end
end

function S.flute(f, len)
    local phase, last, breath = 0, 0, 0
    return function(t)
        local vib = 1 + 0.0045 * sin(TAU * 4.8 * t) * math.min(1, math.max(0, t - 0.25) * 2.5)
        phase = phase + TAU * f * vib * (t - last)
        last = t
        breath = breath + (S.rand() - breath) * 0.25
        local env = math.min(1, t / 0.09) * math.min(1, math.max(0, len - t) / 0.22)
        return env * (sin(phase) + 0.22 * sin(phase * 2) + 0.07 * sin(phase * 3) + breath * 0.05)
    end
end

function S.pad(f, len)
    local d = { 0.9965, 1, 1.0037 }
    return function(t)
        local env = math.min(1, t / 0.9)
        env = env * env * (3 - 2 * env) * math.min(1, math.max(0, len - t) / 1.1)
        local v = 0
        for i = 1, 3 do
            local w = TAU * f * d[i] * t + i * 1.7
            v = v + sin(w) + 0.34 * sin(w * 2) + 0.13 * sin(w * 3) + 0.05 * sin(w * 4)
        end
        return v * env / 3
    end
end

function S.bass(f, len)
    return function(t)
        local env = math.min(1, t / 0.025) * exp(-t * 0.55) * math.min(1, math.max(0, len - t) / 0.12)
        return env * (sin(TAU * f * t) + 0.32 * sin(TAU * f * 2 * t) + 0.10 * sin(TAU * f * 3 * t))
    end
end

-- Filtered noise burst; cutoff values are 0..1 smoothing amounts.
function S.puff(attack, decay, low, high)
    local a, b = 0, 0
    return function(t)
        local x = S.rand()
        a = a + (x - a) * high
        b = b + (a - b) * low
        return (a - b) * math.min(1, t / attack) * exp(-t / decay)
    end
end

-- Drums
function S.shaker() return S.puff(0.012, 0.035, 0.45, 0.95) end
function S.thump()
    return function(t) return sin(TAU * (52 * t + 1.5 * (1 - exp(-t * 26)))) * exp(-t * 13) * math.min(1, t / 0.004) end
end
function S.tap()
    return function(t) return (sin(5000 * t) + 0.4 * sin(7900 * t)) * exp(-t * 42) * math.min(1, t / 0.002) end
end

return S
