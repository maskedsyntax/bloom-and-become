function love.conf(t)
    local headless = false
    for _, a in ipairs(arg or {}) do
        if a == "--test" then headless = true end
    end

    t.identity = "bloom-and-become"
    t.version = "11.5"
    t.console = false
    t.window.title = "Bloom & Become"
    t.window.width = 1280
    t.window.height = 720
    t.window.minwidth = 640
    t.window.minheight = 360
    t.window.resizable = true
    t.window.vsync = 1

    if headless then
        t.modules.window = false
        t.modules.graphics = false
        t.modules.audio = false
    end
end
