-- Saves the journey as a checked, compressed file, keeping the previous one as a backup.
local Save = {}

Save.VERSION = 1
Save.FILE, Save.BACKUP, Save.OTHER = "journey.dat", "journey.bak", "journey.old"
local MAGIC = "BLOOM"

local function write(v, out)
    local t = type(v)
    if t == "table" then
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            out[#out + 1] = type(k) == "number" and ("[%d]="):format(k) or ("[%q]="):format(k)
            write(x, out)
            out[#out + 1] = ","
        end
        out[#out + 1] = "}"
    elseif t == "string" then out[#out + 1] = ("%q"):format(v)
    elseif t == "number" then
        assert(v == v and math.abs(v) < math.huge, "bad number in save")
        out[#out + 1] = (v % 1 == 0 and "%.0f" or "%.6g"):format(v) -- whole numbers exactly, above all the seed
    elseif t == "boolean" then out[#out + 1] = tostring(v)
    else error("cannot save a " .. t) end
end

function Save.encode(data)
    local out = {}
    write(data, out)
    local packed = love.data.compress("string", "zlib", table.concat(out))
    local sum = love.data.encode("string", "hex", love.data.hash("md5", packed))
    return ("%s %d %s\n"):format(MAGIC, Save.VERSION, sum) .. packed
end

function Save.decode(text)
    local version, sum, body = text:match("^" .. MAGIC .. " (%d+) (%x+)\n(.*)$")
    if not version then return nil, "not a save file" end
    if love.data.encode("string", "hex", love.data.hash("md5", body)) ~= sum then return nil, "damaged" end
    if tonumber(version) > Save.VERSION then return nil, "from a newer version" end
    local ok, source = pcall(love.data.decompress, "string", "zlib", body)
    if not ok then return nil, "damaged" end
    local fn = loadstring("return " .. source)
    if not fn then return nil, "damaged" end
    local good, data = pcall(setfenv(fn, {})) -- plain data only: no functions to call
    if not good or type(data) ~= "table" then return nil, "damaged" end
    return data
end

local function read(name)
    local text = love.filesystem.read(name)
    if not text then return nil end
    return Save.decode(text), text
end

function Save.store(data)
    local text = Save.encode(data)
    -- Only a good save may become the backup.
    local current, currentText = read(Save.FILE)
    if current then love.filesystem.write(Save.BACKUP, currentText) end
    return love.filesystem.write(Save.FILE, text)
end

-- Returns the journey, or nil if there is none. Second value: true if the backup was used.
function Save.load()
    local data = read(Save.FILE)
    if data then return data, false end
    local backup = read(Save.BACKUP)
    if backup then return backup, true end
end

-- One earlier land can be set aside and returned to.
function Save.hasOther() return read(Save.OTHER) ~= nil end

function Save.setAside()
    local current, text = read(Save.FILE)
    if current then assert(love.filesystem.write(Save.OTHER, text)) end
end

function Save.swap()
    local other, otherText = read(Save.OTHER)
    if not other then return false end
    local current, text = read(Save.FILE)
    if not current then
        return love.filesystem.write(Save.FILE, otherText) and love.filesystem.remove(Save.OTHER)
    end
    -- The land being left is written first, so stopping halfway never loses both.
    love.filesystem.write(Save.BACKUP, otherText)
    if not love.filesystem.write(Save.OTHER, text) then return false end
    return love.filesystem.write(Save.FILE, otherText)
end

return Save
