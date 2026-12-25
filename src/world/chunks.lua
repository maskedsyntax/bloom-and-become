-- Handmade pieces of land. The generator joins them end to end.
--
-- ground: one character per tile column. "0" is level with the start of the piece,
-- "1".."9" are that many tiles higher, "a".."i" that many lower, "_" is a gap.
-- Every piece starts and ends with at least 3 flat tiles, so any two can meet.
-- level: 0 rest, 1 easy, 2 medium, 3 hard.
--
-- Every piece must be crossable both ways by a newborn Sprout, using at most the
-- bounce flowers in it. Vines, trees and gliding only ever open optional places.
-- tests/run.lua proves this for each piece.
--
-- things: { kind, x, height above level 0 (where it matters), ... }
--   plat w | cap (a flower that is always awake) | lily (2 wide, sinks underfoot)
--   draft, height it rises to, w | wind, -1 or 1, w, from height, to height | ice w
-- A piece with a region appears there, and later as a guest in other regions.
-- The first level 1 piece of a region is the one that introduces it.
-- Saved journeys refer to things by position, so only ever add to the end of a list,
-- and never change how long a piece is.
return {
    { id = "start", level = 0, once = true, ground = "000000000000000000000",
        things = { { "oak", 7 }, { "bush", 2, 1 }, { "mote", 11, 1 }, { "mote", 13, 1 }, { "mote", 15, 2 }, { "bush", 17, 2 } } },

    { id = "glade", level = 0, ground = "000011111111000000",
        things = { { "oak", 7 }, { "bush", 13, 1 }, { "mote", 3, 2 }, { "mote", 10, 3 }, { "rabbit", 9 } } },
    { id = "orchard", level = 0, ground = "00000001111110000000000",
        things = { { "oak", 4 }, { "oak", 17 }, { "bush", 10, 2 }, { "mote", 9, 3 }, { "mote", 11, 3 }, { "mote", 14, 2 } } },
    { id = "stone", level = 0, rare = true, ground = "0000011111111100000",
        things = { { "stone", 9 }, { "bush", 5, 1 }, { "bush", 12, 2 }, { "mote", 3, 1 }, { "mote", 15, 1 } } },
    { id = "warren", level = 0, ground = "0000111100001111100000",
        things = { { "rabbit", 10 }, { "bush", 8, 1 }, { "bush", 17, 2 }, { "mote", 6, 3 }, { "mote", 14, 3 } } },

    { id = "rolling", level = 1, ground = "0001112222211110000",
        things = { { "mote", 4, 3 }, { "mote", 8, 4 }, { "mote", 13, 3 }, { "bush", 9, 2 } } },
    { id = "small_gap", level = 1, ground = "0000000__0000000",
        things = { { "mote", 7, 2 }, { "mote", 8, 2.4 }, { "mote", 12, 1 }, { "bush", 3, 1 } } },
    { id = "stairs_up", level = 1, ground = "00001111222233333",
        things = { { "mote", 5, 3 }, { "mote", 9, 4 }, { "mote", 13, 5 } } },
    { id = "stairs_down", level = 1, ground = "0000aaaabbbbcccccc",
        things = { { "mote", 4, 1 }, { "mote", 8, 0 }, { "mote", 12, -1 }, { "bush", 14, 2 } } },
    { id = "ledge", level = 1, ground = "0000000444444400000000",
        things = { { "flower", 4 }, { "flower", 16 }, { "mote", 5, 4 }, { "mote", 9, 5 }, { "mote", 12, 5 }, { "bush", 9, 2 } } },
    { id = "lookout", level = 1, ground = "0000000000000000000",
        things = { { "vine", 7, 7 }, { "plat", 8, 6, 5 }, { "mote", 9, 7 }, { "mote", 11, 7 }, { "mote", 10, 8.4 }, { "mote", 15, 1 }, { "bush", 2, 2 } } },
    { id = "old_tree", level = 1, ground = "0000000000000000000",
        things = { { "tree", 9 }, { "mote", 7, 3 }, { "mote", 11, 5 }, { "mote", 7, 7 }, { "mote", 9, 9 }, { "mote", 3, 1 } } },
    { id = "valley", level = 1, ground = "00000bbbbbbbbbb000000",
        things = { { "mote", 6, 2 }, { "mote", 9, 2.4 }, { "mote", 12, 2 }, { "mote", 10, -1 }, { "bush", 11, 1 } } },
    { id = "cliff_up", level = 1, ground = "0000000044444444",
        things = { { "flower", 5 }, { "mote", 6, 4 }, { "mote", 11, 5 }, { "bush", 12, 1 } } },
    { id = "cliff_down", level = 1, ground = "00000000dddddddd",
        things = { { "flower", 10 }, { "mote", 9, 0.5 }, { "mote", 14, -3 } } },

    { id = "hops", level = 2, ground = "0000___000___00000",
        things = { { "mote", 5, 2.4 }, { "mote", 8, 1 }, { "mote", 11, 2.4 } } },
    { id = "big_gap", level = 2, ground = "000000____000000",
        things = { { "mote", 7, 2.5 }, { "mote", 8, 2.5 } } },
    { id = "pillars", level = 2, ground = "0000_111__22__111_0000",
        things = { { "mote", 6, 3 }, { "mote", 10, 4 }, { "mote", 14, 3 } } },
    { id = "stepping_boughs", level = 2, ground = "0000_________0000",
        things = { { "plat", 5, 1, 2 }, { "plat", 8, 2, 2 }, { "plat", 11, 1, 1 }, { "mote", 5, 2.4 }, { "mote", 8, 3.6 }, { "mote", 11, 2.4 } } },
    { id = "tree_gap", level = 2, ground = "0000000000__0000000__0000",
        things = { { "tree", 5 }, { "vine", 15, 6 }, { "plat", 16, 5, 3 }, { "mote", 3, 3 }, { "mote", 5, 9 }, { "mote", 17, 6 }, { "mote", 20, 2 } } },

    { id = "broken_ridge", level = 3, ground = "0000__222__4444__222__0000",
        things = { { "mote", 7, 4 }, { "mote", 12, 6 }, { "mote", 13, 6 }, { "mote", 18, 4 } } },
    { id = "leaps", level = 3, ground = "00000____00____000000",
        things = { { "mote", 6, 2.5 }, { "mote", 9, 1 }, { "mote", 12, 2.5 }, { "bush", 17, 1 } } },
    { id = "high_road", level = 3, ground = "0000000444__444__444400000000",
        things = { { "flower", 4 }, { "flower", 24 }, { "mote", 8, 6 }, { "mote", 13, 6 }, { "mote", 18, 6 }, { "mote", 10, 6.5 } } },
    { id = "crossing", level = 3, ground = "0000__0000__000__111__0000",
        things = { { "mote", 5, 2.4 }, { "mote", 10, 2.4 }, { "mote", 15, 3 }, { "mote", 18, 3 } } },

    -- Hollow Wood: glowcaps, and boughs above boughs
    { id = "wood_caps", region = "wood", level = 1, ground = "0000000000000000000",
        things = { { "cap", 4 }, { "plat", 5, 4, 3 }, { "cap", 12 }, { "plat", 13, 4, 3 }, { "mote", 6, 5 }, { "mote", 10, 4 }, { "mote", 14, 5 }, { "bush", 9, 2 } } },
    { id = "wood_ladder", region = "wood", level = 2, ground = "000000000000000000",
        things = { { "plat", 4, 2, 3 }, { "plat", 8, 4, 3 }, { "plat", 4, 6, 3 }, { "plat", 9, 8, 3 }, { "mote", 5, 3 }, { "mote", 9, 5 }, { "mote", 5, 7 }, { "mote", 10, 9 }, { "mote", 11, 9 }, { "tree", 14 } } },
    { id = "wood_chain", region = "wood", level = 3, ground = "0000____00____00____0000",
        things = { { "cap", 8 }, { "cap", 15 }, { "mote", 6, 3 }, { "mote", 11, 4 }, { "mote", 12, 4 }, { "mote", 17, 3 } } },
    { id = "wood_hollow", region = "wood", level = 2, ground = "00000cccccccc00000",
        things = { { "cap", 6 }, { "cap", 11 }, { "mote", 7, 1 }, { "mote", 9, -1.5 }, { "mote", 10, 1 }, { "bush", 9, 1 } } },
    { id = "wood_canopy", region = "wood", level = 2, ground = "0000000_______0000000",
        things = { { "plat", 9, 2, 3 }, { "plat", 7, 4, 2 }, { "plat", 12, 4, 2 }, { "mote", 8, 5 }, { "mote", 10, 3 }, { "mote", 12, 5 } } },
    { id = "wood_rest", region = "wood", level = 0, ground = "000011111111110000",
        things = { { "oak", 6 }, { "rabbit", 10 }, { "bush", 12, 1 }, { "mote", 3, 2 }, { "mote", 14, 2 } } },

    -- Marsh: lily pads that will not hold you for long
    { id = "marsh_pads", region = "marsh", level = 1, ground = "00000______00000",
        things = { { "lily", 6, 0 }, { "lily", 9, 0 }, { "mote", 6, 2 }, { "mote", 9, 2 }, { "bush", 2, 1 } } },
    { id = "marsh_long", region = "marsh", level = 2, ground = "0000____________0000",
        things = { { "lily", 5, 0 }, { "lily", 8, 0 }, { "lily", 11, 0 }, { "lily", 14, 0 }, { "mote", 6, 2.4 }, { "mote", 10, 2.4 }, { "mote", 13, 2.4 } } },
    { id = "marsh_steps", region = "marsh", level = 2, ground = "0000____22____0000",
        things = { { "lily", 5, 0 }, { "lily", 11, 0 }, { "mote", 6, 2 }, { "mote", 9, 4 }, { "mote", 12, 2 } } },
    { id = "marsh_reeds", region = "marsh", level = 1, ground = "00000bbb__bbb__bbb00000",
        things = { { "mote", 6, 0 }, { "mote", 9, 0.5 }, { "mote", 14, 0.5 }, { "bush", 11, 2 } } },
    { id = "marsh_high", region = "marsh", level = 3, ground = "0000___________0000",
        things = { { "lily", 5, 0 }, { "plat", 8, 2, 3 }, { "lily", 12, 0 }, { "mote", 6, 2 }, { "mote", 9, 4 }, { "mote", 10, 4 }, { "mote", 13, 2 } } },
    { id = "marsh_rest", region = "marsh", level = 0, ground = "000001111111000000",
        things = { { "oak", 7 }, { "rabbit", 10 }, { "bush", 14, 2 }, { "mote", 4, 2 }, { "mote", 12, 2 } } },

    -- Windy Cliffs: rising air that carries even a Sprout
    { id = "cliffs_lift", region = "cliffs", level = 1, ground = "000000005555555",
        things = { { "draft", 5, 7, 3 }, { "mote", 6, 3 }, { "mote", 6, 5 }, { "mote", 7, 7 }, { "mote", 11, 6 } } },
    { id = "cliffs_drop", region = "cliffs", level = 1, ground = "0000000eeeeeeee",
        things = { { "draft", 7, 2, 3 }, { "mote", 8, 1 }, { "mote", 9, -2 }, { "mote", 12, -4 } } },
    { id = "cliffs_tailwind", region = "cliffs", level = 2, ground = "00000___00___00000",
        things = { { "wind", 4, 1, 10, 0, 5 }, { "mote", 6, 2.4 }, { "mote", 11, 2.4 }, { "bush", 15, 2 } } },
    { id = "cliffs_headwind", region = "cliffs", level = 3, ground = "0000___000___00000",
        things = { { "wind", 3, -1, 11, 0, 5 }, { "mote", 5, 2.4 }, { "mote", 8, 2 }, { "mote", 11, 2.4 } } },
    { id = "cliffs_spires", region = "cliffs", level = 3, ground = "0000___333___333___0000",
        things = { { "draft", 4, 6, 3 }, { "draft", 10, 8, 3 }, { "draft", 16, 6, 3 }, { "mote", 5, 4 }, { "mote", 11, 6 }, { "mote", 11, 8 }, { "mote", 17, 4 } } },
    { id = "cliffs_rest", region = "cliffs", level = 0, ground = "000011111111110000",
        things = { { "oak", 7 }, { "rabbit", 11 }, { "bush", 5, 2 }, { "mote", 3, 2 }, { "mote", 14, 2 } } },

    -- Snowfield: ice lends you speed, and speed carries you further
    { id = "snow_slide", region = "snow", level = 1, ground = "0000000000000000000",
        things = { { "ice", 4, 11 }, { "mote", 6, 1 }, { "mote", 9, 1 }, { "mote", 12, 1 }, { "mote", 15, 2 } } },
    { id = "snow_leap", region = "snow", level = 2, ground = "0000000000______0000000000",
        things = { { "ice", 2, 8 }, { "ice", 16, 8 }, { "mote", 6, 1 }, { "mote", 12, 2.6 }, { "mote", 13, 2.6 }, { "mote", 19, 1 } } },
    { id = "snow_steps", region = "snow", level = 2, ground = "00001111___1111___11110000",
        things = { { "ice", 5, 3 }, { "ice", 11, 4 }, { "ice", 18, 3 }, { "mote", 9, 3.4 }, { "mote", 13, 2 }, { "mote", 16, 3.4 } } },
    { id = "snow_islands", region = "snow", level = 3, ground = "000000000_____1111111_____000000000",
        things = { { "ice", 2, 7 }, { "ice", 14, 7 }, { "ice", 26, 7 }, { "mote", 11, 3 }, { "mote", 12, 3 }, { "mote", 17, 2 }, { "mote", 22, 3 }, { "mote", 23, 3 } } },
    { id = "snow_drifts", region = "snow", level = 1, ground = "000011112222111100000",
        things = { { "ice", 8, 4 }, { "mote", 5, 3 }, { "mote", 10, 4 }, { "mote", 14, 3 }, { "bush", 17, 1 } } },
    { id = "snow_rest", region = "snow", level = 0, ground = "000011111111110000",
        things = { { "oak", 7 }, { "rabbit", 11 }, { "bush", 5, 2 }, { "mote", 3, 2 }, { "mote", 14, 2 } } },

    -- Where one region becomes the next
    { id = "gate", gate = true, rare = true, level = 0, ground = "0000000000000000",
        things = { { "arch", 8 }, { "bush", 3, 1 }, { "bush", 13, 2 }, { "mote", 7, 2 }, { "mote", 9, 2 } } },

    -- Withered hearts: free the three knots, then give the heart your light
    { id = "heart_meadow", heart = "meadow", rare = true, level = 3, ground = "00000044440000001111111100000__222__000000",
        things = { { "heart", 19 }, { "flower", 5 }, { "flower", 11 }, { "plat", 23, 3, 2 }, { "plat", 26, 5, 3 },
            { "knot", 8, 4 }, { "knot", 27, 5 }, { "knot", 32, 2 }, { "mote", 7, 6 }, { "mote", 24, 5 }, { "mote", 30, 3.4 }, { "mote", 38, 1 } } },
    { id = "heart_wood", heart = "wood", rare = true, level = 3, ground = "000000000000111111111000000__0000____0000000",
        things = { { "heart", 16 }, { "cap", 4 }, { "plat", 5, 4, 3 }, { "plat", 9, 6, 3 }, { "cap", 22 }, { "plat", 23, 4, 3 }, { "cap", 32 }, { "plat", 34, 4, 3 },
            { "knot", 10, 6 }, { "knot", 24, 4 }, { "knot", 35, 4 }, { "mote", 6, 5 }, { "mote", 28, 2.6 }, { "mote", 29, 2.6 }, { "mote", 40, 1 } } },
    { id = "heart_marsh", heart = "marsh", rare = true, level = 3, ground = "0000000________1111111_________000000______000000",
        things = { { "heart", 18 }, { "lily", 8, 0 }, { "plat", 9, 2, 2 }, { "lily", 12, 0 }, { "lily", 23, 0 }, { "plat", 25, 2, 2 }, { "plat", 27, 4, 2 }, { "lily", 28, 0 },
            { "lily", 38, 0 }, { "lily", 41, 0 }, { "plat", 39, 2, 2 }, { "knot", 9, 2 }, { "knot", 28, 4 }, { "knot", 40, 2 }, { "mote", 13, 2 }, { "mote", 24, 3 }, { "mote", 34, 1 } } },
    { id = "heart_cliffs", heart = "cliffs", rare = true, level = 3, ground = "000000001111111110000____000____000000",
        things = { { "heart", 12 }, { "draft", 2, 8, 2 }, { "plat", 4, 6, 3 }, { "draft", 21, 7, 4 }, { "plat", 25, 5, 3 }, { "draft", 28, 9, 4 }, { "plat", 32, 7, 3 },
            { "knot", 5, 6 }, { "knot", 26, 5 }, { "knot", 33, 7 }, { "mote", 3, 5 }, { "mote", 23, 5 }, { "mote", 30, 6 }, { "mote", 18, 1 } } },
    { id = "heart_snow", heart = "snow", rare = true, level = 3, ground = "0000000000______1111111110000000000______000000",
        things = { { "heart", 20 }, { "ice", 2, 8 }, { "ice", 26, 9 }, { "plat", 12, 2, 2 }, { "flower", 27 }, { "plat", 28, 4, 3 }, { "plat", 37, 2, 2 },
            { "knot", 12, 2 }, { "knot", 29, 4 }, { "knot", 38, 2 }, { "mote", 5, 1 }, { "mote", 14, 4 }, { "mote", 33, 1 }, { "mote", 36, 3 } } },
}
