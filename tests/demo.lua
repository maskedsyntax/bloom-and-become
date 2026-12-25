-- `lovec . --demo [--testroom]`: plays by itself, saves screenshots, then quits.
local Demo = {}
Demo.__index = Demo
Demo.SPEED = 5 -- fast-forward; the simulation step itself is unchanged
local LENGTH = { journey = 120 * 130, testroom = 120 * 30 }
local EVERY = { journey = 520, testroom = 150 }

function Demo.new(name)
    love.window.setTitle("Bloom & Become (demo)")
    local player = name == "testroom" and require("tests.route").new(name)
        or require("tests.bot").new(3, { generous = true, rootAt = 830 })
    return setmetatable({ player = player, name = name, shots = 0, ticks = 0,
        options = { fresh = true, saving = false, seed = 5 } }, Demo)
end

function Demo:poll(scene)
    self.ticks = self.ticks + 1
    local mode = scene.mode
    local moment = mode ~= self.mode and mode ~= "play" -- never miss a change of scene
    self.mode = mode
    if moment then self.soon = 60 end
    if scene.target and scene.target ~= self.saw then self.saw, self.soon = scene.target, 8 end
    if self.soon then self.soon = self.soon - 1 end
    if self.ticks % EVERY[self.name] == 0 or self.soon == 0 or (mode == "rooting" and self.ticks % 170 == 0) then
        self.shots = self.shots + 1
        love.graphics.captureScreenshot(("%s_%02d.png"):format(self.name, self.shots))
    end
    if self.ticks > LENGTH[self.name] or self.player.finished or self.player.stuck then
        self.ending = (self.ending or 0) + 1
        if self.ending == 60 then
            print("finished", self.player.stuck or "ok", self.shots .. " screenshots", love.filesystem.getSaveDirectory())
            love.event.quit()
        end
    end
    return self.player:poll(scene)
end

return Demo
