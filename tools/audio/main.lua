-- Rebuilds the sound effects and nature loops: `lovec tools/audio`. Music is played live by src/music.
function love.load()
    local root = love.filesystem.getSource():gsub("\\", "/"):gsub("/tools/audio/?$", "")
    require("sfx")(root .. "/assets/audio/sfx")
    love.event.quit()
end
