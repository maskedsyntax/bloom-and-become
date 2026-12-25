-- Small pixel-drawing toolkit shared by the art scripts.
local P = {}

local HEX = {
    ink = "2a2036", plum = "4a3350",
    brown1 = "643f47", brown2 = "8f5a4a", brown3 = "bb7f58", brown4 = "dba873",
    cream = "f7dfa8", white = "fff8e4",
    green0 = "1f3d3f", green1 = "2b5e4b", green2 = "44884c", green3 = "77b04f", green4 = "b4d35d", green5 = "e4ec97",
    sky1 = "6fb3d2", sky2 = "93cbdc", sky3 = "bbe2e0", sky4 = "e3f1da", sky5 = "fbf3d0",
    haze1 = "a3cfd0", haze2 = "86bcb8", haze3 = "6ba89a", haze4 = "4f8f7b",
    pink1 = "a5456c", pink2 = "dc6a88", pink3 = "f59fab", pink4 = "ffd5cd",
    gold1 = "d98a3a", gold2 = "f6c04e", gold3 = "ffe98c",
    violet1 = "6a5aa8", violet2 = "a88fdb", stone = "9a94a6",
}
P.color = {}
for name, hex in pairs(HEX) do
    P.color[name] = {
        tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255,
    }
end

-- A region repaints the shared drawings by giving some colours a new value.
function P.setTheme(map)
    P.theme = {}
    for name, hex in pairs(map or {}) do
        P.theme[name] = { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
    end
end
P.setTheme()

local Sheet = {}
Sheet.__index = Sheet

function P.new(w, h)
    return setmetatable({ data = love.image.newImageData(w, h), w = w, h = h, ox = 0, oy = 0 }, Sheet)
end

-- Draw relative to a cell of the sheet; pixels outside the cell are ignored.
function Sheet:cell(x, y, w, h)
    self.ox, self.oy, self.cw, self.ch = x, y, w, h
end

function Sheet:px(x, y, name)
    x, y = math.floor(x), math.floor(y)
    if x < 0 or y < 0 or x >= (self.cw or self.w) or y >= (self.ch or self.h) then return end
    x, y = x + self.ox, y + self.oy
    if x >= self.w or y >= self.h then return end
    if name == "clear" then
        self.data:setPixel(x, y, 0, 0, 0, 0)
    else
        local c = assert(P.theme[name] or P.color[name], name)
        self.data:setPixel(x, y, c[1], c[2], c[3], 1)
    end
end

function Sheet:rect(x, y, w, h, name)
    for j = y, y + h - 1 do for i = x, x + w - 1 do self:px(i, j, name) end end
end

-- rows of characters, looked up in key; "." is empty
function Sheet:map(x, y, rows, key)
    for j, row in ipairs(rows) do
        for i = 1, #row do
            local ch = row:sub(i, i)
            if ch ~= "." then self:px(x + i - 1, y + j - 1, assert(key[ch], ch)) end
        end
    end
end

function Sheet:save(path)
    local f = assert(io.open(path, "wb"))
    f:write(self.data:encode("png"):getString())
    f:close()
end

function P.hash(x, y, seed)
    local n = math.sin(x * 127.1 + y * 311.7 + (seed or 0) * 74.7) * 43758.5453
    return n - math.floor(n)
end

-- Smooth noise that repeats every (px, py) cells, so textures tile without seams.
function P.noise(x, y, px, py, seed)
    local x0, y0 = math.floor(x), math.floor(y)
    local fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    local function h(i, j) return P.hash(i % px, j % py, seed) end
    local a = h(x0, y0) + (h(x0 + 1, y0) - h(x0, y0)) * fx
    local b = h(x0, y0 + 1) + (h(x0 + 1, y0 + 1) - h(x0, y0 + 1)) * fx
    return a + (b - a) * fy
end

local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
function P.dither(x, y) return (BAYER[(y % 4) * 4 + x % 4 + 1] + 0.5) / 16 end

-- A leafy clump lit from the upper left. ramp runs dark to light.
-- wrap makes it continue around the sheet for looping backgrounds.
function Sheet:clump(cx, cy, r, ramp, seed, opts)
    opts = opts or {}
    local squash = opts.squash or 1
    local rough = opts.rough or 0.16
    for y = math.floor(cy - r * squash - 3), math.ceil(cy + r * squash + 3) do
        for x = math.floor(cx - r - 3), math.ceil(cx + r + 3) do
            local dx, dy = (x + 0.5 - cx) / r, (y + 0.5 - cy) / (r * squash)
            local d = math.sqrt(dx * dx + dy * dy)
            -- Leaf-sized speckle, two pixels wide and staggered per row.
            local leaf = P.hash(math.floor((x + (math.floor(y / 2) % 2)) / 2), math.floor(y / 2), seed)
            if d + (leaf - 0.5) * rough * 2 < 1 and not (opts.flat and y >= cy + opts.flat) then
                local shade = 0.52 - dy * 0.46 - dx * 0.24 + (leaf - 0.5) * (opts.speckle or 0.34)
                local i = math.max(1, math.min(#ramp, math.ceil(shade * #ramp)))
                self:px(opts.wrap and x % opts.wrap or x, y, ramp[i])
            end
        end
    end
end

-- Tapered limb, lit on the left.
function Sheet:limb(x0, y0, x1, y1, w0, w1)
    local n = math.ceil(math.max(math.abs(x1 - x0), math.abs(y1 - y0)) * 2)
    for i = 0, n do
        local t = i / n
        local x, y, w = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w0 + (w1 - w0) * t
        local a = math.floor(x - w / 2 + 0.5)
        local count = math.max(1, math.floor(w + 0.5))
        for k = 0, count - 1 do
            local f = (k + 0.5) / count
            local c = count == 1 and "brown1" or f < 0.3 and "brown3" or f < 0.68 and "brown2" or "brown1"
            if c == "brown2" and P.hash(a + k, math.floor(y / 3), 5) > 0.8 then c = "brown1" end
            self:px(a + k, y, c)
        end
    end
end

return P
