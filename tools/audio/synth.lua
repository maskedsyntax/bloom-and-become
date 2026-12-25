-- Reverb and WAV output for the effects; the instruments come from the game itself.
local ffi = require("ffi")
local root = love.filesystem.getSource():gsub("\\", "/"):gsub("/tools/audio/?$", "")
local S = dofile(root .. "/src/music/instruments.lua")
local floor = math.floor

-- Stereo reverb. The input is played round twice so the tail wraps into the loop start.
function S.reverb(dry, n, wet, opts)
    opts = opts or {}
    local rate = opts.rate or S.RATE
    local scale = rate / 22050
    local L, R = S.buffer(n), S.buffer(n)
    local len, lines, lp, pos = {}, {}, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
    for i, d in ipairs({ 743, 911, 1103, 1327 }) do
        len[i] = floor(d * scale)
        lines[i] = S.buffer(len[i])
    end
    local fb, damp = opts.feedback or 0.80, opts.damp or 0.42
    for pass = 1, opts.loop == false and 1 or 2 do
        for k = 0, n - 1 do
            local a, b = lines[1][pos[1]], lines[2][pos[2]]
            local c, d = lines[3][pos[3]], lines[4][pos[4]]
            local half = (a + b + c + d) * 0.5
            local x = dry[k]
            local out = { a, b, c, d }
            for i = 1, 4 do
                lp[i] = lp[i] + (out[i] - half - lp[i]) * (1 - damp)
                lines[i][pos[i]] = x * 0.5 + lp[i] * fb
                pos[i] = pos[i] + 1
                if pos[i] >= len[i] then pos[i] = 0 end
            end
            L[k] = x + (a - c) * wet
            R[k] = x + (b - d) * wet
        end
    end
    return L, R
end

-- Loudness report and gentle normalisation to a peak.
function S.stats(ch, n)
    local peak, sum = 0, 0
    for _, b in ipairs(ch) do
        for i = 0, n - 1 do
            peak = math.max(peak, math.abs(b[i]))
            sum = sum + b[i] * b[i]
        end
    end
    return peak, math.sqrt(sum / (n * #ch))
end

function S.level(ch, n, peakTarget, rmsTarget)
    local peak, rms = S.stats(ch, n)
    local g = math.min(peakTarget / peak, rmsTarget and rmsTarget / rms or math.huge)
    for _, b in ipairs(ch) do for i = 0, n - 1 do b[i] = b[i] * g end end
end

local function u16(v) return string.char(v % 256, floor(v / 256) % 256) end
local function u32(v) return u16(v % 65536) .. u16(floor(v / 65536)) end

function S.save(path, ch, n, rate)
    rate = rate or S.RATE
    local c = #ch
    local out = ffi.new("int16_t[?]", n * c)
    for i = 0, n - 1 do
        for j = 1, c do
            out[i * c + j - 1] = floor(math.max(-1, math.min(1, ch[j][i])) * 32767 + 0.5)
        end
    end
    local bytes = n * c * 2
    local f = assert(io.open(path, "wb"))
    f:write("RIFF", u32(36 + bytes), "WAVEfmt ", u32(16), u16(1), u16(c), u32(rate), u32(rate * c * 2),
        u16(c * 2), u16(16), "data", u32(bytes), ffi.string(out, bytes))
    f:close()
    local peak, rms = S.stats(ch, n)
    local seam = 0
    for _, b in ipairs(ch) do seam = math.max(seam, math.abs(b[0] - b[n - 1])) end
    print(("%-28s %6.2fs  peak %.2f  rms %.3f  seam %.3f"):format(path:match("[^/]+$"), n / rate, peak, rms, seam))
end

return S
