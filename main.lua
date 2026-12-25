local FixedStep = require("src.fixedstep")
local Input = require("src.input")
local Settings = require("src.settings")

local VIEW_W, VIEW_H = 320, 180

local canvas, input, scene, clock, demo, tourStop, settings
local alpha = 0
local sceneName = "journey"

function love.load(args)
    for i, a in ipairs(args) do
        if a == "--test" then
            love.filesystem.setIdentity("bloom-and-become-test-" .. (args[i + 1] or "all")) -- never a real journey, nor another test's
            local ok = require("tests.run")(args[i + 1])
            love.event.quit(ok and 0 or 1)
            return
        elseif a == "--demo" then
            demo = require("tests.demo") -- plays itself and saves screenshots
        elseif a == "--tour" then
            demo, tourStop = require("tests.tour"), tonumber(args[i + 1])
        elseif a == "--screens" then
            demo = require("tests.screens")
        elseif a == "--testroom" then
            sceneName = "testroom"
        end
    end

    love.graphics.setDefaultFilter("nearest", "nearest")
    love.graphics.setLineStyle("rough")
    canvas = love.graphics.newCanvas(VIEW_W, VIEW_H)
    input = Input.new()
    if demo then
        love.filesystem.setIdentity("bloom-and-become-test")
        love.audio.setVolume(0)
        demo = demo.new(tourStop or sceneName)
    end
    settings = Settings.load(not demo)
    if settings.fullscreen then love.window.setFullscreen(true) end
    local options = demo and demo.options or { title = true }
    options.settings = settings
    scene = require("src.scenes." .. sceneName).new(options)
    clock = FixedStep.new(function(dt)
        scene:step(dt, demo and demo:poll(scene) or input:poll())
        input:consume()
    end)
end

function love.update(dt)
    if scene and not demo then love.mouse.setVisible(scene.menu ~= nil) end
    if clock then alpha = clock:advance(demo and dt * demo.SPEED or dt) end
end

-- Whole-number scaling keeps every pixel the same size.
local function fit()
    local w, h = love.graphics.getDimensions()
    local scale = math.max(1, math.floor(math.min(w / VIEW_W, h / VIEW_H)))
    return scale, math.floor((w - VIEW_W * scale) / 2), math.floor((h - VIEW_H * scale) / 2)
end

function love.draw()
    if not scene then return end
    love.graphics.setCanvas(canvas)
    scene:draw(alpha)
    love.graphics.setCanvas()
    local scale, ox, oy = fit()
    love.graphics.clear(0.10, 0.11, 0.15)
    love.graphics.draw(canvas, ox, oy, 0, scale, scale)
    if scene.drawOverlay then scene:drawOverlay(scale, ox, oy) end
end

function love.keypressed(key, _, isRepeat)
    if isRepeat or not scene then return end
    if key == "escape" and sceneName == "testroom" then
        love.event.quit()
    elseif key == "f11" then
        settings.fullscreen = not love.window.getFullscreen()
        love.window.setFullscreen(settings.fullscreen)
        settings:store()
    else
        input:keypressed(key)
        scene:keypressed(key)
    end
end

function love.gamepadpressed(_, button)
    if input then input:gamepadpressed(button) end
end

local function mouse(x, y, clicked)
    if demo or not (scene and scene.menu) then return end
    local scale, ox, oy = fit()
    scene.menu:mouse((x - ox) / scale, (y - oy) / scale, clicked)
end
function love.mousemoved(x, y)
    mouse(x, y, false)
end
function love.mousepressed(x, y, button) if button == 1 then mouse(x, y, true) end end

-- Looking away should cost nothing.
function love.focus(focused)
    if not focused and not demo and scene and scene.pause then scene:pause() end
end

function love.quit()
    if scene and scene.quit then scene:quit() end
end
