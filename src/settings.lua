-- The player's preferences, kept apart from the journey so a new land keeps them.
local Save = require("src.world.save")

local Settings = {}
Settings.__index = Settings
Settings.FILE = "settings.dat"
local DEFAULTS = { music = 10, sounds = 10, fullscreen = false, gentle = false }

function Settings.load(keep)
    local self = setmetatable({ keep = keep ~= false }, Settings)
    local text = self.keep and love.filesystem.read(Settings.FILE)
    local saved = text and Save.decode(text) or {}
    for name, value in pairs(DEFAULTS) do
        self[name] = type(saved[name]) == type(value) and saved[name] or value
    end
    self.music, self.sounds = math.max(0, math.min(10, self.music)), math.max(0, math.min(10, self.sounds))
    return self
end

function Settings:store()
    if not self.keep then return end
    local out = {}
    for name in pairs(DEFAULTS) do out[name] = self[name] end
    love.filesystem.write(Settings.FILE, Save.encode(out))
end

-- Sliders run 0-10; hearing is not linear, so neither is the volume.
function Settings:apply(audio)
    audio.musicVolume, audio.sfxVolume = (self.music / 10) ^ 1.6, (self.sounds / 10) ^ 1.6
end

return Settings
