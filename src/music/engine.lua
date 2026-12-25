-- Plays the songs: mixes notes into a stereo stream, a block at a time.
-- Each note is synthesised once, then reused, so a whole song needs little work.
local ffi = require("ffi")
local S = require("src.music.instruments")
local Songs = require("src.music.songs")

local Engine = {}
Engine.__index = Engine
Engine.RATE = S.RATE
Engine.BLOCK = 2048
local RATE, BLOCK = S.RATE, Engine.BLOCK
local FADE = 2.2 -- seconds to leave one song for the next

-- Loudness, side (-1 left, 1 right) and how much room each layer has.
-- tests/run.lua measures the layers of every song and suggests these levels.
local MIX = {
    pad = { 0.30, 0, 0.5 }, melody = { 0.55, 0.08, 0.42 }, harp = { 0.50, -0.28, 0.32 },
    bass = { 0.34, 0, 0.08 }, bells = { 0.36, 0.34, 0.6 }, perc = { 0.62, 0.12, 0.12 },
}
local TRIM = require("src.music.trim")

function Engine.new()
    local self = setmetatable({ voices = {}, cache = {}, layers = {}, mood = 0, volume = 1, songGain = 0 }, Engine)
    for _, l in ipairs(Songs.LAYERS) do self.layers[l[1]] = { lo = l[2], hi = l[3], now = 0 } end
    self.left, self.right, self.send = ffi.new("double[?]", BLOCK), ffi.new("double[?]", BLOCK), ffi.new("double[?]", BLOCK)
    self.room = {}
    for i, d in ipairs({ 743, 911, 1103, 1327 }) do self.room[i] = { buf = ffi.new("double[?]", d), len = d, pos = 0, low = 0 } end
    return self
end

function Engine:start(name)
    self.name = name
    self.song = Songs[name]
    self.notes, self.beats = Songs.notes(self.song)
    self.perBeat = 60 / self.song.bpm * RATE
    self.next, self.clock, self.lap = 1, 0, 0 -- clock counts samples since the song began
    self.cache = {}
end

-- Asks for a song; the current one fades out first.
function Engine:play(name)
    if name ~= self.name then self.wanted = name else self.wanted = nil end
end

function Engine:render(instrument, midi, beats)
    local key = instrument .. midi .. ":" .. beats
    local note = self.cache[key]
    if note then return note end
    local f, held = S.hz(midi), beats * self.perBeat / RATE
    local fn, seconds
    if instrument == "pad" then seconds = held + 1 fn = S.pad(f, seconds)
    elseif instrument == "flute" then seconds = held + 0.1 fn = S.flute(f, seconds)
    elseif instrument == "bass" then seconds = held fn = S.bass(f, seconds)
    elseif instrument == "kalimba" then seconds = 2.4 fn = S.kalimba(f, 1.5)
    elseif instrument == "harp" then seconds = 2.2 fn = S.harp(f)
    elseif instrument == "bell" then seconds = 2.8 fn = S.bell(f)
    else seconds = 0.35 fn = S[instrument]() end
    local n = math.floor(seconds * RATE)
    note = { n = n, buf = ffi.new("float[?]", n) }
    local tail = math.min(400, n)
    for i = 0, n - 1 do note.buf[i] = fn(i / RATE) * math.min(1, (n - i) / tail) end
    self.cache[key] = note
    return note
end

local function rise(v, lo, hi)
    local k = math.max(0, math.min(1, (v - lo) / (hi - lo)))
    return k * k * (3 - 2 * k)
end

local function mix(buf, from, out, at, n, gain, slope)
    for i = 0, n - 1 do out[at + i] = out[at + i] + buf[from + i] * (gain + slope * i) end
end

local function reverb(room, input, left, right)
    local a, b, c, d = room[1], room[2], room[3], room[4]
    for k = 0, BLOCK - 1 do
        local va, vb, vc, vd = a.buf[a.pos], b.buf[b.pos], c.buf[c.pos], d.buf[d.pos]
        local half, x = (va + vb + vc + vd) * 0.5, input[k] * 0.5
        a.low = a.low + (va - half - a.low) * 0.58
        b.low = b.low + (vb - half - b.low) * 0.58
        c.low = c.low + (vc - half - c.low) * 0.58
        d.low = d.low + (vd - half - d.low) * 0.58
        a.buf[a.pos], b.buf[b.pos] = x + a.low * 0.8, x + b.low * 0.8
        c.buf[c.pos], d.buf[d.pos] = x + c.low * 0.8, x + d.low * 0.8
        a.pos, b.pos = (a.pos + 1) % a.len, (b.pos + 1) % b.len
        c.pos, d.pos = (c.pos + 1) % c.len, (d.pos + 1) % d.len
        left[k], right[k] = left[k] + va - vc, right[k] + vb - vd
    end
end

-- Fills self.left and self.right with the next block.
function Engine:block()
    ffi.fill(self.left, BLOCK * 8) ffi.fill(self.right, BLOCK * 8) ffi.fill(self.send, BLOCK * 8)
    local step = BLOCK / RATE / FADE
    if self.wanted then
        self.songGain = self.songGain - step
        if self.songGain <= 0 or not self.song then
            self.songGain, self.voices = 0, {}
            self:start(self.wanted)
            self.wanted = nil
        end
    else
        self.songGain = math.min(1, self.songGain + step)
    end
    if not self.song then return end

    -- Notes that begin during this block
    while true do
        local n = self.notes[self.next]
        local at = math.floor((n[1] + self.lap * self.beats) * self.perBeat) - self.clock
        if at >= BLOCK then break end
        local note = self:render(n[3], n[4], n[5])
        self.voices[#self.voices + 1] = { note = note, pos = 0, delay = math.max(0, at), gain = n[6], layer = n[2] }
        self.next = self.next + 1
        if self.next > #self.notes then self.next, self.lap = 1, self.lap + 1 end
    end
    self.clock = self.clock + BLOCK

    for name, l in pairs(self.layers) do
        local want = (self.solo and self.solo ~= name) and 0 or rise(self.mood, l.lo, l.hi) * self.songGain * self.volume
        l.from, l.now = l.now, l.now + (want - l.now) * 0.25
    end
    for i = #self.voices, 1, -1 do
        local v = self.voices[i]
        local l, m = self.layers[v.layer], MIX[v.layer]
        local n = math.min(BLOCK - v.delay, v.note.n - v.pos)
        local loud = v.gain * m[1] * TRIM[self.name][v.layer]
        local slope = (l.now - l.from) / BLOCK
        local gain = (l.from + slope * v.delay) * loud
        slope = slope * loud
        if l.from > 0 or l.now > 0 then
            mix(v.note.buf, v.pos, self.left, v.delay, n, gain * (1 - math.max(0, m[2])), slope * (1 - math.max(0, m[2])))
            mix(v.note.buf, v.pos, self.right, v.delay, n, gain * (1 + math.min(0, m[2])), slope * (1 + math.min(0, m[2])))
            mix(v.note.buf, v.pos, self.send, v.delay, n, gain * m[3], slope * m[3])
        end
        v.pos, v.delay = v.pos + n, 0
        if v.pos >= v.note.n then
            self.voices[i] = self.voices[#self.voices]
            self.voices[#self.voices] = nil
        end
    end
    reverb(self.room, self.send, self.left, self.right)
end

-- Writes the block as 16-bit stereo, easing off instead of ever clipping.
function Engine:write(out)
    local left, right = self.left, self.right
    for i = 0, BLOCK - 1 do
        local l, r = left[i], right[i]
        if l > 0.7 then l = 0.7 + 0.28 * (1 - math.exp(-(l - 0.7) / 0.28)) elseif l < -0.7 then l = -0.7 - 0.28 * (1 - math.exp((l + 0.7) / 0.28)) end
        if r > 0.7 then r = 0.7 + 0.28 * (1 - math.exp(-(r - 0.7) / 0.28)) elseif r < -0.7 then r = -0.7 - 0.28 * (1 - math.exp((r + 0.7) / 0.28)) end
        out[i * 2], out[i * 2 + 1] = l * 32767, r * 32767
    end
end

return Engine
