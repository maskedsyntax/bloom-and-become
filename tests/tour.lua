-- `lovec . --demo --tour N`: a short look at region N (1-5), its heart and memory; 6 is night and the ending.
-- Healing grows from grey to alive as it goes. Saves screenshots, then quits.
local Tour = {}
Tour.__index = Tour
Tour.SPEED = 4

function Tour.new(n)
    love.window.setTitle("Bloom & Become (tour)")
    return setmetatable({ n = n, ticks = 0, shots = 0, bot = require("tests.bot").new(3, { generous = true, hearts = true, slow = true, stretch = n }),
        options = { fresh = true, saving = false, seed = 21 } }, Tour)
end

function Tour:goTo(j, wanted)
    local gen = j.world.gen
    local i = 1
    while true do
        gen:indexAt(gen.width)
        while i <= #gen.list do
            local e = gen.list[i]
            if wanted(e) then
                j.world:focus(e.x + 3)
                j.player:place((e.x + 3) * 16, j.world:top(e.x + 3) * 16 - 14)
                j.player.safeX, j.player.safeY = j.player.x, j.player.y
                j.focusAt = nil
                j.world:focus(e.x + 3)
                j.camera:snap(j.player, math.huge, j.world.H * 16)
                self.bot.best = j.player.x
                return
            end
            i = i + 1
        end
    end
end

function Tour:poll(j)
    self.ticks = self.ticks + 1
    local t = self.ticks
    if t == 1 then
        if self.n <= 5 then
            j.hearts = self.n - 1
            self:goTo(j, function(e) return e.stretch == self.n and e.n == 1 end)
            j.life.given, j.life.form = 400, math.min(4, self.n) j:applyLife()
        else self:goTo(j, function(e) return e.stretch > 5 and e.time == "night" and e.region ~= "wood" end) end
    elseif t == 120 * 26 and self.n <= 5 then
        self:goTo(j, function(e) return e.stretch == self.n and e.piece.heart end)
    elseif t == 120 * 14 and self.n == 6 then
        j.hearts, j.endingDue = 5, 0.1
    end
    if self.n <= 5 and t < 120 * 26 then j.life.light = 68 end
    local moment = j.mode ~= self.mode
    self.mode = j.mode
    if moment then self.soon = j.mode == "memory" and 420 or 150 end
    if self.soon then self.soon = self.soon - 1 end
    if (j.mode ~= "memory" and t % 300 == 100) or self.soon == 0 then
        self.shots = self.shots + 1
        love.graphics.captureScreenshot(("tour%d_%02d.png"):format(self.n, self.shots))
    end
    if t == 120 * 50 then print("finished", self.shots .. " screenshots", j.mode, ("%.1f ms a frame at 4x speed"):format(love.timer.getAverageDelta() * 1000)) love.event.quit() end
    if t > 120 * 26 and self.n <= 5 and t < 120 * 28 then return {} end -- look at the bound heart first
    return self.bot:poll(j)
end

return Tour
