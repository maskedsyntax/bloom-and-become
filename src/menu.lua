-- The quiet screens laid over the land: title, pause, settings and the journal.
-- Rules live here without drawing, so tests can work the menus too.
local Input = require("src.input")
local Companion = require("src.companion")
local Life = require("src.life")

local Menu = {}
Menu.__index = Menu

local VW, VH = 320, 180
local REGIONS = { "meadow", "wood", "marsh", "cliffs", "snow" }
Menu.PLACE = { meadow = "Meadow", wood = "Hollow Wood", marsh = "Marsh", cliffs = "Windy Cliffs", snow = "Snowfield" }
Menu.TABS = { "Creatures", "Flowers", "Memories", "Trees" }
Menu.CREATURES = { "rabbit", "fox", "owl", "frog", "swallow", "deer" }
Menu.HOMES = { rabbit = "the Meadow", fox = "the woods and the snow", owl = "the Hollow Wood", frog = "the Marsh", swallow = "the Windy Cliffs", deer = "the Snowfield" }
Menu.FLOWERS = {
    meadow = { "Sunpenny", "Blushbell", "Lilac Eye" }, wood = { "Paleglow", "Lanternwort", "Emberlip" },
    marsh = { "Heronsfoot", "Mirebright", "Reedrose" }, cliffs = { "Cloudthread", "Galefire", "Skybell" },
    snow = { "Winter Sun", "Frostblush", "Hushflower" },
}
local PAGED = { Memories = true, Trees = true }

function Menu.open(j, page)
    local self = setmetatable({ j = j, page = page, at = 1, tab = 1, item = 1, t = 0, stack = {} }, Menu)
    if page == "journal" then self.item = 1 end
    return self
end

-- The rows of the page being shown: { label, act = function } or { label, slider = name } or { label, switch = name }
function Menu:rows()
    local j, page = self.j, self.page
    if page == "title" then
        local rows = { { j.begun and "Continue" or "Begin", act = function() self:close() end } }
        if j.begun then rows[#rows + 1] = { "Journal", act = function() self:go("journal") end } end
        rows[#rows + 1] = { "Settings", act = function() self:go("settings") end }
        if j.begun then rows[#rows + 1] = { "New land", act = function() self:go("new") end } end
        if j:otherLand() then rows[#rows + 1] = { "Earlier land", act = function() j:swapLands() end } end
        rows[#rows + 1] = { "Quit", act = function() love.event.quit() end }
        return rows
    elseif page == "pause" then
        return {
            { "Continue", act = function() self:close() end },
            { "Journal", act = function() self:go("journal") end },
            { "Settings", act = function() self:go("settings") end },
            { "Title screen", act = function() j:toTitle() end },
        }
    elseif page == "settings" then
        return {
            { "Music", slider = "music" }, { "Sounds", slider = "sounds" },
            { "Fullscreen", switch = "fullscreen" }, { "Gentle light", switch = "gentle" },
            { "Back", act = function() self:back() end },
        }
    elseif page == "new" then
        return { { "Stay here", act = function() self:back() end }, { "Begin a new land", act = function() j:newLand() end } }
    end
    return {}
end

function Menu:go(page)
    self.stack[#self.stack + 1] = { self.page, self.at }
    self.page, self.at, self.item = page, 1, 1
end

function Menu:close()
    self.j.menu = nil
    if self.page == "title" then self.j:opened() end
end

function Menu:back()
    local last = table.remove(self.stack)
    if last then self.page, self.at = last[1], last[2]
    elseif self.page == "title" then self.at = #self:rows() -- a second press quits
    else self:close() end
end

-- How many pages the current journal tab has
function Menu:pages()
    local name = Menu.TABS[self.tab]
    return name == "Memories" and 5 or name == "Trees" and math.max(1, #self.j.trees) or 1
end

function Menu:setTab(n)
    self.tab = (n - 1) % #Menu.TABS + 1
    self.item = Menu.TABS[self.tab] == "Trees" and self:pages() or 1 -- the newest tree first
end

function Menu:change(name, by)
    local s = self.j.settings
    if type(s[name]) == "boolean" then s[name] = not s[name]
    else s[name] = math.max(0, math.min(10, s[name] + by)) end
    self.j:applySettings()
end

function Menu:step(dt, input)
    self.t = self.t + dt
    if self.t < 0.12 then return end -- the press that opened it is not also an answer
    local a, before = self.j.audio, self.page .. self.at .. self.tab .. self.item
    if self.page == "journal" then
        if input.leftPressed then self:setTab(self.tab - 1) elseif input.rightPressed then self:setTab(self.tab + 1) end
        if input.upPressed then self.item = math.max(1, self.item - 1) elseif input.downPressed then self.item = math.min(self:pages(), self.item + 1) end
        if input.backPressed or input.journalPressed then self:back() end
    else
        local rows = self:rows()
        if input.upPressed then self.at = (self.at - 2) % #rows + 1 elseif input.downPressed then self.at = self.at % #rows + 1 end
        local row = rows[self.at]
        local by = input.leftPressed and -1 or input.rightPressed and 1
        if by and not row.act then
            self:change(row.slider or row.switch, by)
            a:play("light", 0.6)
        elseif input.confirmPressed then
            if row.act then row.act() a:play("light", 0.6)
            elseif row.switch then self:change(row.switch) a:play("light", 0.6) end
            return
        elseif input.backPressed then self:back() end
    end
    if before ~= self.page .. self.at .. self.tab .. self.item then a:play("step1", 0.5, 1.3) end
end

-- Where each row is drawn: x, y, w, h
function Menu:rowRect(i, count)
    if self.page == "title" then return 176, 80 + (i - 1) * 14, 112, 13 end
    if self.page == "settings" then return 60, 52 + (i - 1) * 18 + (i == count and 4 or 0), 200, 14 end
    if self.page == "new" then return 100, 104 + (i - 1) * 16, 120, 13 end
    return 100, 66 + (i - 1) * 16, 120, 13
end

-- The mouse, in canvas pixels. Moving selects; clicking answers.
function Menu:mouse(x, y, clicked)
    if self.page == "journal" then
        if not clicked then return end
        if y < 24 then self:setTab(math.max(1, math.min(4, math.floor((x - 14) / 73) + 1)))
        elseif y > 164 then self:back()
        elseif self:pages() > 1 then self.item = math.max(1, math.min(self:pages(), self.item + (x < VW / 2 and -1 or 1))) end
        return
    end
    local rows = self:rows()
    for i, row in ipairs(rows) do
        local rx, ry, rw, rh = self:rowRect(i, #rows)
        if x >= rx and x < rx + rw and y >= ry - 1 and y < ry + rh + 1 then
            self.at = i
            if clicked then
                if row.act then row.act()
                elseif row.switch then self:change(row.switch)
                else
                    local s = self.j.settings
                    self:change(row.slider, math.floor((x - 152) / 8 + 0.5) - s[row.slider])
                end
                self.j.audio:play("light", 0.6)
            end
            return
        end
    end
end

---------------------------------------------------------------- drawing

local GOLD, CREAM, DIM = { 1, 0.91, 0.55 }, { 1, 0.97, 0.89 }, { 0.62, 0.58, 0.68 }
local TIP = {
    settings = { [4] = "Grey land drains your light half as fast." },
}

local function panel(x, y, w, h, alpha)
    local g = love.graphics
    g.setColor(0.10, 0.08, 0.15, alpha or 0.88) g.rectangle("fill", x, y, w, h)
    g.setColor(0.45, 0.36, 0.50) g.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    g.setColor(1, 1, 1)
end

function Menu:drawRows(Text, view)
    local g, rows = love.graphics, self:rows()
    for i, row in ipairs(rows) do
        local x, y, w = self:rowRect(i, #rows)
        local on = i == self.at
        local color = on and GOLD or CREAM
        if on then
            g.setColor(0.24, 0.17, 0.30, 0.9) g.rectangle("fill", x, y, w, 13) g.setColor(1, 1, 1)
            g.draw(view.props, view.q.leaf[1], x + 3, y + 2 + math.floor(math.sin(self.t * 5) * 0.9))
        end
        if row.act then
            if self.page == "title" then Text.print(row[1], x + 16, y + 2, color) else Text.center(row[1], x, y + 2, w, color) end
        else
            Text.print(row[1], x + 16, y + 2, color)
            local value = self.j.settings[row.slider or row.switch]
            if row.switch then Text.print(value and "On" or "Off", 152, y + 2, value and GOLD or DIM)
            else
                g.setColor(0.17, 0.13, 0.21) g.rectangle("fill", 151, y + 4, 82, 6)
                g.setColor(on and GOLD or { 0.86, 0.70, 0.40 }) g.rectangle("fill", 152, y + 5, value * 8, 4)
                g.setColor(1, 1, 1)
                Text.print(tostring(value), 239, y + 2, color)
            end
        end
    end
    local tip = TIP[self.page] and TIP[self.page][self.at]
    if tip then Text.center(tip, 60, 151, 200, DIM) end
end

function Menu:drawFlowers(Text, view)
    local g, seen = love.graphics, self.j.journal.flowers
    for c, region in ipairs(REGIONS) do
        local x = 11 + (c - 1) * 60
        Text.center(Menu.PLACE[region], x, 30, 58, DIM)
        for n = 1, 3 do
            local y = 44 + (n - 1) * 39
            local known = seen[region .. n]
            g.setColor(0.20, 0.15, 0.26) g.rectangle("fill", x + 17, y, 24, 24)
            g.setColor(known and { 1, 1, 1 } or { 0.10, 0.08, 0.15 })
            g.draw(view.sets[region].props, view.q.blossom[n * 4], x + 13, y - 8, 0, 2, 2)
            Text.center(known and Menu.FLOWERS[region][n] or "?", x - 2, y + 26, 62, known and CREAM or DIM)
        end
    end
end

function Menu:drawCreatures(Text, view)
    local g = love.graphics
    for i, species in ipairs(Menu.CREATURES) do
        local x, y = 12 + (i - 1) % 2 * 150, 32 + math.floor((i - 1) / 2) * 43
        local times = self.j.journal.creatures[species]
        g.setColor(0.20, 0.15, 0.26) g.rectangle("fill", x, y, 30, 34)
        g.setColor(times and { 1, 1, 1 } or { 0.10, 0.08, 0.15 })
        view:creature(species, times and math.floor(self.t * 1.5 + i * 0.4) % 5 == 0 and 3 or 2, x + 15, y + 31, 1)
        g.setColor(1, 1, 1)
        if times then
            Text.print(species:sub(1, 1):upper() .. species:sub(2), x + 35, y, GOLD)
            if times > 1 then Text.print("x" .. times, x + 90, y, DIM) end
            Text.wrap(Companion.KINDS[species].lends, x + 35, y + 12, 108, CREAM)
        else
            Text.print("?", x + 35, y, DIM)
            Text.wrap("Asleep in " .. Menu.HOMES[species], x + 35, y + 12, 108, DIM)
        end
    end
end

function Menu:drawMemories(Text, view, story)
    local g, i = love.graphics, self.item
    g.setColor(0.60, 0.42, 0.24) g.rectangle("line", 55.5, 27.5, 209, 117)
    g.setColor(1, 1, 1)
    if i <= self.j.hearts then
        g.draw(view.memories[i], 56, 28)
        Text.center(story[i], 20, 150, 280, CREAM)
    else
        g.setColor(0.13, 0.10, 0.19) g.rectangle("fill", 56, 28, 208, 116) g.setColor(1, 1, 1)
        g.draw(view.hearts, view.heartQuads[1], 128, 50)
        Text.center("A withered heart keeps this memory in the " .. Menu.PLACE[REGIONS[i]] .. ".", 20, 150, 280, DIM)
    end
end

function Menu:drawTrees(Text, view)
    local j = self.j
    local t = j.trees[self.item]
    if not t then
        Text.center("No trees yet.", 40, 74, 240, CREAM)
        Text.center("When a life ends, it takes root and stays here forever.", 40, 90, 240, DIM)
    else
        local sheet = view.ancestors[t.tier]
        love.graphics.draw(sheet.image, sheet.quads[3], math.floor(84 - sheet.w / 2), 158 - sheet.h)
        Text.print(("Tree %d of %d"):format(self.item, #j.trees), 160, 44, GOLD)
        Text.print("Grew in the " .. Menu.PLACE[j.world.gen:entryAt(math.floor(t.x / 16)).region], 160, 62)
        if t.given then Text.print(("Healed %d steps"):format(t.given), 160, 76) end
        local gift
        for _, one in ipairs(Life.GIFTS) do if one.id == t.gift then gift = one end end
        if gift then
            Text.print("Gave the next seed", 160, 98, DIM)
            Text.print(gift.name, 160, 111, GOLD)
            Text.print(gift.text, 160, 123)
        end
    end
end

function Menu:drawJournal(Text, view, story)
    local g = love.graphics
    panel(4, 4, VW - 8, VH - 8, 0.95)
    for i, name in ipairs(Menu.TABS) do
        local x = 14 + (i - 1) * 73
        if i == self.tab then g.setColor(0.30, 0.21, 0.36) g.rectangle("fill", x, 8, 72, 14) g.setColor(1, 1, 1) end
        Text.center(name, x, 11, 72, i == self.tab and GOLD or DIM)
    end
    Menu["draw" .. Menu.TABS[self.tab]](self, Text, view, story)
    if PAGED[Menu.TABS[self.tab]] and self:pages() > 1 then
        Text.key(Input.name("up"), 12, 72) Text.key(Input.name("down"), 12, 87)
    end
end

function Menu:draw(view, story)
    local Text, g = require("src.text"), love.graphics
    if self.page == "title" then
        g.setColor(0.10, 0.08, 0.15, 0.30) g.rectangle("fill", 0, 0, VW, VH) g.setColor(1, 1, 1)
        g.draw(view.title, math.floor((VW - view.title:getWidth()) / 2), 14 + math.floor(math.sin(self.t * 1.2) * 1.5))
        self:drawRows(Text, view)
        local j = self.j
        if j.begun then
            Text.print(("%d steps healed"):format(j.total), 8, 158)
            Text.print(("%d %s   %d %s"):format(j.hearts, j.hearts == 1 and "heart" or "hearts", #j.trees, #j.trees == 1 and "tree" or "trees"), 8, 169 - 1)
        end
        return
    end
    g.setColor(0.08, 0.06, 0.12, 0.62) g.rectangle("fill", 0, 0, VW, VH) g.setColor(1, 1, 1)
    if self.page == "journal" then return self:drawJournal(Text, view, story) end
    if self.page == "settings" then
        panel(48, 24, 224, 142) Text.center("Settings", 48, 32, 224, GOLD)
    elseif self.page == "new" then
        panel(50, 46, 220, 98)
        Text.center("Begin a new land?", 60, 56, 200, GOLD)
        Text.center(self.j:otherLand() and "This land will be set aside. The land set aside before it will be lost." or "This land will be set aside. You can return to it from the title.", 62, 72, 196)
    else
        panel(90, 42, 140, 94) Text.center("Resting", 90, 50, 140, GOLD)
        local x = 62
        for _, k in ipairs({ { "give", "give light" }, { "root", "take root" }, { "journal", "journal" } }) do
            x = x + Text.key(Input.name(k[1]), x, 146) + 4
            Text.print(k[2], x, 148) x = x + Text.width(k[2]) + 12
        end
    end
    self:drawRows(Text, view)
end

return Menu
