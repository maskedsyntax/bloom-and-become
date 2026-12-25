<p align="center">
  <img src="assets/sprites/logo_rounded.png" width="180" alt="Bloom & Become Logo">
</p>

<h1 align="center">Bloom & Become</h1>

<p align="center">
  <strong>A calm, endless platformer about healing a dying world. What you give outlives you.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/LÖVE-v11.5-%23e6328e.svg?style=flat&logo=love" alt="LÖVE">
  <img src="https://img.shields.io/badge/Lua-%232C2D72.svg?style=flat&logo=lua&logoColor=white" alt="Lua">
  <img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="License">
  <img src="https://img.shields.io/badge/Platform-macOS%20%7C%20Windows%20%7C%20Linux-lightgrey.svg" alt="Platform">
</p>

<p align="center">
  <img src="assets/screenshots/gameplay.png" alt="Bloom & Become gameplay screenshot">
</p>

The land has gone grey and silent. You are its last seed. Your light brings back its colour, its creatures and its music, but it is also your life: healing always means giving some of yourself away. When a life ends it takes root as a tree that stands forever, and the next seed falls from its branches with a gift.

There are no scores, timers or game overs. Play for five minutes or for hours.

<p align="center">
  <img src="assets/screenshots/title.png" width="49%" alt="Title screen over a healed Meadow">
  <img src="assets/screenshots/journal.png" width="49%" alt="The journal, open at its flowers">
</p>

## Play

Install [LÖVE 11.5](https://love2d.org), then run `love .` in this folder. On Windows you can also drag the folder onto `love.exe`. `scripts/package-macos-app.sh` builds a macOS app.

| | Keyboard | Gamepad |
|---|---|---|
| Move, climb | A D W S or arrows | Left stick or d-pad |
| Jump (hold to leap higher, or to glide) | Space, W or Up | A |
| Give light; Bloom Burst when fully grown | E or X | X |
| Take root (hold) | Q | Y |
| Journal | Tab | Back |
| Rest (pause) | Esc or P | Start |
| Fullscreen / music on and off | F11 / M | |

The journey saves itself. Settings has separate volumes for music and sounds, and **Gentle light**, which halves how fast grey land drains you.

## What is out there

- An endless land in five regions: Meadow, Hollow Wood, Marsh, Windy Cliffs and Snowfield. They later return in new orders and at other times of day.
- Four forms to grow through in each life: Sprout, Vine (climbs), Bud (glides) and Bloom (Bloom Burst).
- Six creatures that travel with you, each helping in its own way.
- Withered hearts to free. The first five each hold a memory, and together they bring the story to its ending. The journey then goes on.

The game began as an entry for a 48-hour game jam with the theme *Evolution*.

## Working on it

| | |
|---|---|
| `bash tests/all.sh` | Every test, about a minute (Git Bash on Windows; pass the path to `lovec` if it is elsewhere) |
| `lovec . --demo` | Plays itself and saves screenshots |
| `lovec . --demo --tour 1` | A short look at region 1 to 5; 6 is night and the ending |
| `lovec . --screens` | Photographs the title, lessons and menus |
| `lovec tools/art`, `lovec tools/audio` | Redraws the sprites, remakes the sounds |

[game-spec.md](game-spec.md) describes the design and how the code is laid out.

## Credits
See [CREDITS.md](CREDITS.md).
