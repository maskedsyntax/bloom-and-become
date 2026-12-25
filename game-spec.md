# Bloom & Become: design

This describes the game as it is now. The specification of the 48-hour jam version is in this file's git history.

## The idea

**What you give outlives you.** The land has gone grey. The player is its last seed, and their light is at once the power that heals the land and the life that keeps them going.

1. **Moving heals.** Colour spreads from every footstep and landing, for free.
2. **Giving costs.** Light wakes flowers, vines, dead trees, creatures and hearts.
3. **Grey land drains, healed land rests.** Healing is therefore also how one survives.
4. **Nothing is lost.** A life that ends becomes a tree. Healed land stays healed. There is no game over.
5. **Few words.** Keys appear over the seed the first time they are useful and go once used. Other hints are one line, shown once.

## Rules

| | |
|---|---|
| Light | 100 to begin with; a life starts at 70% of its maximum. A mote gives 6. |
| Drain | 3.4 a second in fully grey land, rising the more this life has given, so every life ends. The first Sprout of a journey is drained at 45% of that. *Gentle light* halves it. |
| Rest | In healed land, up to half of the maximum. Beside an ancestor tree, all of it. |
| Costs | Flower, vine or knot 8, creature 6, dead tree 12, heart 15, Bloom Burst 22, a fall 10. |
| Forms | Vine at 130 given, Bud at 380, Bloom at 800. |
| Trees | Three sizes, at 0, 280 and 750 given. A life that gave 80 or more offers a choice of two gifts; the largest trees give double. |
| Gifts | Nine kinds, each with a limit (`src/life.lua`). |
| Creatures | Rabbit, fox, owl, frog, swallow, deer. They follow for 75 seconds, at most three at once. |
| Hearts | One ends each stretch of 40 pieces of land. Three knots must be freed first. Healing it restores its whole stretch. |
| Ending | After the fifth heart. From then on every seed can glide from birth. |

## The land

`src/world/chunks.lua` holds handmade pieces. `generator.lua` joins them from a saved seed: a fixed opening that introduces one idea at a time, then the five regions in story order, then the regions shuffled, at other times of day, with pieces visiting from one another.

**Every piece must be crossable in both directions by a newborn Sprout.** Climbing, gliding and gifts only open optional places. The tests search the real movement code to prove this for each piece, and that each knot can be reached.

Saved journeys store piece names and refer to things by position. So:
- only ever add to the end of a piece's `things`;
- never change the length of a piece's `ground`;
- never rename or remove a piece.

## Code

| | |
|---|---|
| `main.lua` | Window, scaling, scene. The picture is 320x180, enlarged by whole numbers. |
| `src/scenes/journey.lua` | The game: giving, taking root, hearts, the ending, saving. |
| `src/menu.lua` | Title, pause, settings, journal. |
| `src/life.lua`, `src/companion.lua` | Rules for a life; creatures. |
| `src/player.lua`, `src/tuning.lua` | Movement, and every number that shapes it. |
| `src/world/` | Land, healing, save files. |
| `src/landscape.lua`, `src/greyshader.lua` | Drawing the journey. |
| `src/audio.lua`, `src/music/` | Effects, and the music, made live in a thread. Its layers join as the land heals. |
| `tools/`, `tests/` | Scripts that make the art and sound; automated players and tests. Not part of the packaged game. |

The simulation runs at a fixed 120 steps a second and reads the player's input from a plain table, so automated players use the same rules as people.

## Files it writes

In LÖVE's save folder: `journey.dat` (the journey, with a checksum), `journey.bak` (the save before it), `journey.old` (one earlier land, set aside by *New land*) and `settings.dat`.
