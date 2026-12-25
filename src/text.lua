-- Lettering on the game canvas, always on whole pixels.
local Text = {}
local INK = { 0.12, 0.09, 0.17 }
local CREAM = { 1, 0.97, 0.89 }
Text.HEIGHT = 11

local font
local function get()
    if not font then
        font = love.graphics.newImageFont("assets/fonts/bloom.png", love.filesystem.read("assets/fonts/bloom.txt"), 1)
        font:setFilter("nearest", "nearest")
    end
    return font
end

function Text.width(str, scale) return (get():getWidth(str) - 1) * (scale or 1) end

function Text.print(str, x, y, color, alpha, scale)
    local g = love.graphics
    color, alpha, scale = color or CREAM, alpha or 1, scale or 1
    x, y = math.floor(x), math.floor(y)
    g.setFont(get())
    g.setColor(INK[1], INK[2], INK[3], alpha)
    if scale > 1 then -- large words get a full outline
        for dx = -1, 1 do for dy = -1, 2 do g.print(str, x + dx, y + dy, 0, scale) end end
    else
        g.print(str, x, y + 1)
        g.print(str, x + 1, y + 1)
    end
    g.setColor(color[1], color[2], color[3], alpha)
    g.print(str, x, y, 0, scale)
    g.setColor(1, 1, 1)
end

-- Centred and wrapped to width w. Returns the height used.
function Text.center(str, x, y, w, color, alpha, scale)
    scale = scale or 1
    local _, lines = get():getWrap(str, w / scale)
    for i, line in ipairs(lines) do
        line = line:gsub("%s+$", "")
        Text.print(line, x + (w - Text.width(line, scale)) / 2, y + (i - 1) * Text.HEIGHT * scale, color, alpha, scale)
    end
    return #lines * Text.HEIGHT * scale
end

-- Wrapped from the left.
function Text.wrap(str, x, y, w, color, alpha)
    local _, lines = get():getWrap(str, w)
    for i, line in ipairs(lines) do Text.print(line, x, y + (i - 1) * Text.HEIGHT, color, alpha) end
end

-- A key as a little cap. Returns its width.
function Text.key(label, x, y, pressed)
    local g = love.graphics
    local w = math.max(11, Text.width(label) + 6)
    x, y = math.floor(x), math.floor(y) + (pressed and 1 or 0)
    g.setColor(INK) g.rectangle("fill", x - 1, y - 1, w + 2, pressed and 13 or 14)
    if not pressed then g.setColor(0.60, 0.53, 0.60) g.rectangle("fill", x, y + 11, w, 1) end
    g.setColor(0.97, 0.90, 0.75) g.rectangle("fill", x, y, w, 11)
    g.setFont(get())
    g.setColor(INK) g.print(label, x + math.floor((w - Text.width(label)) / 2), y + 2)
    g.setColor(1, 1, 1)
    return w
end

return Text
