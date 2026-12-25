-- Runs beside the game, so making music never slows a frame.
require("love.audio") require("love.sound") require("love.timer") require("love.math")
local ffi = require("ffi")
local Engine = require("src.music.engine")
local orders = ...

local engine = Engine.new()
local source = love.audio.newQueueableSource(Engine.RATE, 16, 2, 6)
local data = love.sound.newSoundData(Engine.BLOCK, Engine.RATE, 16, 2)
local out = ffi.cast("int16_t*", data:getFFIPointer())

while true do
    local o = orders:pop()
    while o do
        if o.quit then source:stop() return end
        engine.mood, engine.volume = o.mood or engine.mood, o.volume or engine.volume
        if o.song then engine:play(o.song) end
        o = orders:pop()
    end
    while source:getFreeBufferCount() > 0 do
        engine:block()
        engine:write(out)
        source:queue(data)
    end
    if not source:isPlaying() then source:play() end
    love.timer.sleep(0.02)
end
