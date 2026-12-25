-- Sound effects, nature, and the live music whose layers join as the land comes back to life.
local Songs = require("src.music.songs")

local Audio = {}
Audio.__index = Audio

local EFFECTS = { "step1", "step2", "step3", "jump", "land", "glide", "bounce", "rustle", "light", "bloom", "fall",
    "wake", "evolve", "root", "burst", "nope", "splash", "free", "heart", "rabbit", "fox", "frog", "owl", "swallow", "deer" }
-- Sounds with a melody follow the key of the region's song.
local TUNED = { light = true, bloom = true, fall = true, wake = true, evolve = true, root = true, burst = true, free = true, heart = true }
local NATURE = { meadow = "birds", cliffs = "birds", wood = "crickets", marsh = "crickets" }
local VOICES = 4

function Audio.new(song)
    local self = setmetatable({ effects = {}, musicVolume = 1, sfxVolume = 1, mood = 0, sinceTold = 1, nature = {} }, Audio)
    for _, name in ipairs({ "wind", "birds", "crickets" }) do
        local ok, src = pcall(love.audio.newSource, "assets/audio/music/" .. name .. ".wav", "static")
        if ok then
            src:setLooping(true) src:setVolume(0) src:play()
            self.nature[name] = src
        else print("missing sound: " .. name) end
    end
    for _, name in ipairs(EFFECTS) do
        local ok, src = pcall(love.audio.newSource, "assets/audio/sfx/" .. name .. ".wav", "static")
        if ok then
            local pool = { src, next = 1 }
            for i = 2, VOICES do pool[i] = src:clone() end
            self.effects[name] = pool
        else print("missing sound: " .. name) end
    end
    self.orders = love.thread.newChannel()
    self.thread = love.thread.newThread("src/music/thread.lua")
    self.thread:start(self.orders)
    self:region(song)
    return self
end

function Audio:region(name, night)
    if name == self.song and night == self.night then return end
    self.song, self.night = name, night
    self.tune = 2 ^ (Songs[name].shift / 12)
    self.calls = night and "crickets" or NATURE[name]
    self.orders:push({ song = name })
end

function Audio:play(name, volume, pitch)
    local pool = self.effects[name]
    if not pool then return end
    local src = pool[pool.next]
    pool.next = pool.next % VOICES + 1
    src:stop()
    src:setVolume(math.min(1, (volume or 1) * self.sfxVolume))
    src:setPitch((pitch or 1) * (TUNED[name] and self.tune or 1))
    src:play()
end

-- mood: how healed the land around the player is, 0..1
function Audio:update(dt, mood)
    self.mood = self.mood + (mood - self.mood) * (1 - math.exp(-0.9 * dt))
    self.sinceTold = self.sinceTold + dt
    if self.sinceTold < 0.1 then return end
    self.sinceTold = 0
    self.orders:push({ mood = self.mood, volume = self.musicVolume })
    local m, v = self.mood, self.sfxVolume
    local quiet = math.max(0, math.min(1, (m - 0.1) / 0.7))
    local windy = self.song == "cliffs" and 0.3 or self.song == "snow" and 0.2 or 0.1
    for name, src in pairs(self.nature) do
        local want = name == "wind" and 0.75 - (0.75 - windy) * quiet
            or name == self.calls and math.max(0, math.min(1, (m - 0.55) / 0.4)) * 0.8 or 0
        src:setVolume(src:getVolume() + (want * v - src:getVolume()) * 0.2)
    end
    local err = self.thread:getError()
    if err and not self.told then self.told = true print("music stopped: " .. err) end
end

function Audio:quit()
    self.orders:push({ quit = true })
    self.thread:wait()
end

return Audio
