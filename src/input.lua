-- Turns keyboard and gamepad into one plain state table read by the simulation.
-- Presses are remembered until a simulation step has seen them, so none get lost.
local Input = {}
Input.__index = Input

local KEYS = {
    left = { "a", "left" },
    right = { "d", "right" },
    up = { "w", "up" },
    down = { "s", "down" },
    jump = { "space", "j" },
    give = { "e", "x" },
    root = { "q" },
    -- Menus
    confirm = { "return", "kpenter", "space", "e" },
    back = { "escape", "backspace" },
    pause = { "escape", "p" },
    journal = { "tab" },
}
local PAD = {
    left = "dpleft", right = "dpright", up = "dpup", down = "dpdown", jump = "a", give = "x", root = "y",
    confirm = "a", back = "b", pause = "start", journal = "back",
}
-- What to call each action on screen
Input.NAMES = {
    keys = { left = "A", right = "D", up = "W", down = "S", jump = "Space", give = "E", root = "Q", confirm = "Space", back = "Esc", journal = "Tab", pause = "Esc" },
    pad = { left = "<", right = ">", up = "Up", down = "Down", jump = "A", give = "X", root = "Y", confirm = "A", back = "B", journal = "Back", pause = "Start" },
}
Input.device = "keys" -- whichever was used last
local DEADZONE = 0.35

function Input.name(action) return Input.NAMES[Input.device][action] end

function Input.new()
    return setmetatable({ pending = {}, state = {}, stick = {} }, Input)
end

function Input:keypressed(key)
    Input.device = "keys"
    for action, keys in pairs(KEYS) do
        for _, k in ipairs(keys) do
            if k == key then self.pending[action] = true end
        end
    end
end

function Input:gamepadpressed(button)
    Input.device = "pad"
    for action, b in pairs(PAD) do
        if b == button then self.pending[action] = true end
    end
end

-- x, y: the left stick. Pushing it counts as a press too, so it can work the menus.
function Input:tilt(x, y)
    local tilted = { left = x < -DEADZONE, right = x > DEADZONE, up = y < -0.6, down = y > 0.6 }
    for action, on in pairs(tilted) do
        if on and not self.stick[action] then
            self.pending[action] = true
            Input.device = "pad"
        end
        self.stick[action] = on
        self.state[action] = self.state[action] or on
    end
end

function Input:poll()
    local s = self.state
    for action, keys in pairs(KEYS) do
        s[action] = love.keyboard.isDown(unpack(keys))
    end
    for _, pad in ipairs(love.joystick.getJoysticks()) do
        if pad:isGamepad() then
            for action, b in pairs(PAD) do
                s[action] = s[action] or pad:isGamepadDown(b)
            end
            self:tilt(pad:getGamepadAxis("leftx"), pad:getGamepadAxis("lefty"))
            break -- one player, one pad
        end
    end
    for action in pairs(KEYS) do s[action .. "Pressed"] = self.pending[action] or false end
    return s
end

-- Call after each simulation step.
function Input:consume()
    self.pending = {}
    for action in pairs(KEYS) do self.state[action .. "Pressed"] = false end
end

return Input
