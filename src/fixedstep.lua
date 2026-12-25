-- Runs the simulation at a constant rate, whatever the display's frame rate.
local FixedStep = {}
FixedStep.__index = FixedStep

FixedStep.DT = 1 / 120
local MAX_FRAME = 0.1 -- after a stall, slow down instead of skipping through walls

function FixedStep.new(step)
    return setmetatable({ acc = 0, step = step }, FixedStep)
end

-- Returns how far we are between the last two steps (0..1), for smooth drawing.
function FixedStep:advance(frameTime)
    self.acc = self.acc + math.min(frameTime, MAX_FRAME)
    while self.acc >= FixedStep.DT - 1e-9 do
        self.step(FixedStep.DT)
        self.acc = self.acc - FixedStep.DT
    end
    return math.max(0, self.acc / FixedStep.DT)
end

return FixedStep
