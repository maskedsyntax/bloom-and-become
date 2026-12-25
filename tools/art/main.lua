-- Redraws every sprite: run `lovec tools/art` from the project folder.
function love.load()
    local root = love.filesystem.getSource():gsub("\\", "/"):gsub("/tools/art/?$", "")
    local dir = root .. "/assets/sprites"
    require("hero")(dir .. "/player")
    require("land")(dir)
    require("living")(dir)
    require("font").write(root .. "/assets/fonts/bloom")
    require("title")(dir .. "/title.png")
    print("sprites written to " .. dir)
    love.event.quit()
end
