-- `lovec . --screens`: photographs the title, the first lessons, every menu page, and words on screen.
local Menu = require("src.menu")
local Screens = {}
Screens.__index = Screens
Screens.SPEED = 1

function Screens.new()
    love.window.setTitle("Bloom & Become (screens)")
    return setmetatable({ t = 0, at = 0, bot = require("tests.bot").new(3, { generous = true }),
        options = { fresh = true, saving = false, seed = 5, title = true } }, Screens)
end

local function open(page, tab, item)
    return function(j)
        j.menu = Menu.open(j, page)
        j.menu.tab, j.menu.item = tab or 1, item or 1
    end
end

local SHOTS = {
    { "title_new", function() end, 0.6 },
    { "first_move", function(j) j.menu = nil j:opened() end, 1.9 },
    { "first_jump", function(j) j.seen.moved = true j.banner = nil j.time = 10 end, 0.5 },
    { "leap", function(j)
        j.seen.jumped = true
        j.player:place(38 * 16, j.world:top(38) * 16 - 14) j.camera:snap(j.player, math.huge, 448)
        j.world:focus(38)
        for tx = 20, 60 do
            local a, b = j.world:top(tx), j.world:top(tx + 2)
            if a and b and b < a then j.player:place(tx * 16, a * 16 - 14) j.camera:snap(j.player, math.huge, 448) break end
        end
    end, 0.5 },
    { "wake", function(j)
        j.world:each(function(t) if t.kind == "flower" and not j.placed then j.placed = true j.player:place(t.x - 20, t.y - 14) end end)
        j.camera:snap(j.player, math.huge, 448)
    end, 1 },
    { "glide", function(j) j.seen.leapt, j.life.given, j.life.form, j.hint = true, 380, 3, nil j:applyLife() j:announce("Bud", "Hold jump in the air to glide", 1) j.player:place(j.player.x - 60, j.player.y) end, 1.6 },
    { "heart_waits", function(j) j.hint = nil j.waiting = { x = 0, y = 0 } j.player:place(j.player.x + 40, j.player.y - 20) end, 1 },
    { "pause", function(j) j.waiting = nil open("pause")(j) end, 0.4 },
    { "settings", function(j) open("settings")(j) j.menu.at = 4 end, 0.4 },
    { "creatures_some", function(j) j.journal.creatures = { rabbit = 3, fox = 1, owl = 1 } open("journal", 1)(j) end, 0.4 },
    { "flowers", function(j)
        for r, n in pairs({ meadow = 3, wood = 3, marsh = 3, cliffs = 3, snow = 3 }) do for i = 1, n do j.journal.flowers[r .. i] = true end end
        open("journal", 2)(j)
    end, 0.4 },
    { "memory", function(j) j.hearts = 5 open("journal", 3, 2)(j) end, 0.4 },
    { "memory_locked", function(j) j.hearts = 1 open("journal", 3, 4)(j) end, 0.4 },
    { "trees_none", open("journal", 4), 0.4 },
    { "tree", function(j)
        j.trees = { { x = 300, y = 0, tier = 1, given = 212, gift = "jump" }, { x = 900, y = 0, tier = 3, given = 1040, gift = "light" } }
        open("journal", 4, 2)(j)
    end, 0.4 },
    { "creatures_all", function(j) for _, s in ipairs(Menu.CREATURES) do j.journal.creatures[s] = 2 end open("journal", 1)(j) end, 0.4 },
    { "gift", function(j)
        j.menu, j.trees = nil, {}
        j.life.given = 300 j:takeRoot() j.modeTime = 5
    end, 1.2 },
    { "title_later", function(j)
        j.mode, j.offers, j.begun, j.other = "play", nil, true, true
        for cx = 0, 400 do j.healing:fill(cx, false) end
        j.mood, j.hearts, j.total = 1, 2, 3410
        j:showTitle()
    end, 1.2 },
    { "new", function(j) j.menu:go("new") end, 0.4 },
}

function Screens:poll(j)
    self.t = self.t + 1 / 120
    local shot = SHOTS[self.at]
    if not shot or self.t > shot[3] then
        if shot and not self.taken then
            self.taken = true
            love.graphics.captureScreenshot(("screen_%02d_%s.png"):format(self.at, shot[1]))
            self.t = shot[3] - 0.1
        else
            self.at, self.t, self.taken = self.at + 1, 0, false
            if not SHOTS[self.at] then print("finished", self.at - 1 .. " screenshots") love.event.quit() return {} end
            SHOTS[self.at][2](j)
        end
    end
    return {}
end

return Screens
