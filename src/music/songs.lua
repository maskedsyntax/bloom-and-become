-- Five songs, one for each region, written as plain data and played live by engine.lua.
-- Chords are names ("Bm7"), or { bass, tones... } in MIDI notes. Melodies are bars of "note:beats"; "-" rests.
-- `shift` moves the game's own sounds, which are tuned to D, into the song's key.
local Songs = {}

-- Layers join the music between these two amounts of healing.
Songs.LAYERS = {
    { "pad", 0.04, 0.25 }, { "melody", 0.18, 0.40 }, { "harp", 0.35, 0.58 },
    { "bass", 0.50, 0.70 }, { "bells", 0.62, 0.82 }, { "perc", 0.74, 0.94 },
}

---------------------------------------------------------------- Meadow: "What the Seed Remembers"
-- bass note, then chord tones
local D, DF, G, B, A = { 38, 62, 66, 69, 76 }, { 42, 62, 66, 69, 74 }, { 43, 62, 66, 67, 71 }, { 47, 62, 66, 69, 73 }, { 45, 61, 64, 69, 71 }
local E, F, AS = { 40, 62, 64, 67, 71 }, { 42, 61, 64, 66, 69 }, { 45, 62, 64, 69, 71 }
local CHORDS = {
    D, DF, G, G, B, A, G, AS,
    D, DF, G, G, B, A, G, D,
    E, F, G, A, B, G, E, AS,
}

local MELODY = {
    { 1, 0, 69, 1 }, { 1, 1, 74, 1 }, { 1, 2, 78, 1.5 }, { 1, 3.5, 76, .5 }, { 2, 0, 74, 2 }, { 2, 2, 69, 2 },
    { 3, 0, 71, 1 }, { 3, 1, 74, 1 }, { 3, 2, 76, 1.5 }, { 3, 3.5, 74, .5 }, { 4, 0, 71, 3 },
    { 5, 0, 69, 1 }, { 5, 1, 74, 1 }, { 5, 2, 78, 1.5 }, { 5, 3.5, 81, .5 }, { 6, 0, 76, 2 }, { 6, 2, 73, 2 },
    { 7, 0, 74, 1 }, { 7, 1, 71, 1 }, { 7, 2, 69, 1 }, { 7, 3, 71, 1 }, { 8, 0, 69, 3 },

    { 9, 0, 69, 1 }, { 9, 1, 74, 1 }, { 9, 2, 78, 1.5 }, { 9, 3.5, 76, .5 }, { 10, 0, 74, 2 }, { 10, 2, 69, 1 }, { 10, 3, 74, 1 },
    { 11, 0, 71, 1 }, { 11, 1, 74, 1 }, { 11, 2, 76, 1.5 }, { 11, 3.5, 78, .5 }, { 12, 0, 79, 3 },
    { 13, 0, 78, 1 }, { 13, 1, 81, 1 }, { 13, 2, 83, 1.5 }, { 13, 3.5, 81, .5 }, { 14, 0, 81, 2 }, { 14, 2, 76, 2 },
    { 15, 0, 74, 1.5 }, { 15, 1.5, 76, .5 }, { 15, 2, 78, 1 }, { 15, 3, 76, 1 }, { 16, 0, 74, 3.5 },

    { 17, 0, 79, 1.5 }, { 17, 1.5, 78, .5 }, { 17, 2, 76, 2 }, { 18, 0, 73, 1 }, { 18, 1, 76, 1 }, { 18, 2, 78, 2 },
    { 19, 0, 74, 1.5 }, { 19, 1.5, 76, .5 }, { 19, 2, 78, 2 }, { 20, 0, 76, 3 },
    { 21, 0, 78, 1.5 }, { 21, 1.5, 76, .5 }, { 21, 2, 74, 2 }, { 22, 0, 71, 1 }, { 22, 1, 74, 1 }, { 22, 2, 79, 2 },
    { 23, 0, 78, 1 }, { 23, 1, 76, 1 }, { 23, 2, 74, 1 }, { 23, 3, 71, 1 }, { 24, 0, 76, 2 }, { 24, 2, 69, 1.5 },
}

Songs.meadow = {
    bpm = 84, beats = 4, shift = 0, chords = CHORDS, melody = MELODY, bells = { { 2, 3, 81 }, { 4, 1.5, 86 }, { 4, 2.5, 83 }, { 4, 3.5, 81 }, { 6, 3.5, 85 }, { 8, 1, 86 }, { 8, 2, 88 }, { 8, 3, 81 },
        { 10, 1.5, 86 }, { 12, 1, 86 }, { 12, 2, 83 }, { 12, 3, 79 }, { 14, 1, 88 }, { 16, 1, 86 }, { 16, 1.5, 88 }, { 16, 2, 90 }, { 16, 3, 93 },
        { 18, 3.5, 85 }, { 20, 1, 85 }, { 20, 2, 88 }, { 20, 3, 81 }, { 22, 3, 86 }, { 24, 1, 83 }, { 24, 3, 88 } },
    harp = { { 0, -2 }, { .5, 3 }, { 1, 4 }, { 1.5, 5 }, { 2, 4 }, { 2.5, 3 }, { 3, 4 }, { 3.5, 2 } },
    bass = { { 0, 0, 2.6, 0.6 }, { 2.5, 12, 1.4, 0.34 } },
    perc = { { 0, "thump", 0.42 }, { 2.5, "thump", 0.26 }, { 1, "tap", 0.13 }, { 3, "tap", 0.13 }, shake = 0.5 },
}

---------------------------------------------------------------- Hollow Wood: "Lantern Under Leaves"
Songs.wood = {
    bpm = 66, beats = 3, shift = 0, lead = "flute",
    chords = "Bm Bm GM7 GM7 Em7 Em7 F#m F#m  Bm Bm GM7 A D D A A  Em7 G D A GM7 Em7 F#m F#m",
    melody = [[B4:2 D5:1 | F#5:2 E5:1 | D5:2 B4:1 | A4:3 | G4:1 B4:1 E5:1 | D5:2 B4:1 | C#5:2 A4:1 | F#4:3 |
        B4:2 D5:1 | F#5:1 G5:1 F#5:1 | D5:2 E5:1 | C#5:3 | D5:1 F#5:1 A5:1 | G5:1 F#5:1 D5:1 | E5:2 C#5:1 | E5:3 |
        G5:2 F#5:1 | E5:1 D5:1 B4:1 | A4:2 D5:1 | C#5:2 E5:1 | D5:2 B4:1 | G4:2 B4:1 | A4:2 F#4:1 | F#4:2 -:1]],
    harp = { { 0, -2 }, { 1, 3 }, { 1.5, 4 }, { 2, 5 }, { 2.5, 4 } },
    bass = { { 0, 0, 2.6, 0.6 } },
    chimes = { { 1.5, 5 }, { 2, 4 }, every = 2 },
    perc = { { 0, "thump", 0.34 }, { 1, "tap", 0.10 }, { 2, "tap", 0.14 }, shake = 1 },
}

---------------------------------------------------------------- Marsh: "Slow Water"
Songs.marsh = {
    bpm = 72, beats = 4, shift = 5,
    chords = "G Em7 C D  G Em7 Am7 D7sus  CM7 Bm7 Am7 G  C CM7 D7sus D",
    melody = [[B4:1.5 D5:.5 G5:2 | E5:1.5 D5:.5 B4:2 | C5:1 E5:1 G5:1.5 E5:.5 | D5:3 -:1 |
        B4:1.5 D5:.5 G5:1.5 A5:.5 | B5:1.5 A5:.5 G5:1 E5:1 | C5:1 E5:1 A5:1 G5:1 | A5:3 -:1 |
        G5:2 E5:1 C5:1 | D5:2 B4:2 | C5:1.5 D5:.5 E5:1 A4:1 | B4:3 -:1 |
        E5:1.5 F#5:.5 G5:2 | B5:1 A5:1 G5:1 E5:1 | D5:1 E5:1 G5:1 A5:1 | F#5:2 D5:1 -:1]],
    harp = { { 0, -2 }, { .67, 4 }, { 1, 5 }, { 2, 3 }, { 2.67, 4 }, { 3, 5 }, { 3.67, 4 } },
    bass = { { 0, 0, 1.6, 0.6 }, { 1.67, 0, 0.6, 0.3 }, { 2, 7, 1.6, 0.42 } },
    chimes = { { 2.67, 5 }, { 3, 4 }, { 3.67, 3 }, every = 2 },
    perc = { { 0, "thump", 0.40 }, { 1.67, "thump", 0.22 }, { 1, "tap", 0.14 }, { 3, "tap", 0.14 }, { 2.67, "tap", 0.08 }, shake = 1 },
}

---------------------------------------------------------------- Windy Cliffs: "Further Than the Birds" (six quick beats)
Songs.cliffs = {
    bpm = 168, beats = 6, shift = -5,
    chords = "A A D E  A F#m D E  A A D E  F#m D E E  D E C#m7 F#m  Bm7 D E E",
    melody = [[A4:1 C#5:1 E5:1 A5:2 G#5:1 | E5:3 C#5:3 | D5:1 F#5:1 A5:1 F#5:2 D5:1 | E5:5 -:1 |
        A4:1 C#5:1 E5:1 A5:2 B5:1 | C#6:3 A5:3 | F#5:2 A5:1 F#5:1 E5:1 D5:1 | B4:5 -:1 |
        A4:1 C#5:1 E5:1 A5:2 G#5:1 | E5:3 C#5:3 | D5:1 F#5:1 A5:1 B5:2 A5:1 | G#5:3 E5:3 |
        F#5:2 E5:1 C#5:3 | D5:2 F#5:1 A5:3 | G#5:2 F#5:1 E5:2 B4:1 | E5:5 -:1 |
        F#5:3 A5:3 | G#5:3 B5:3 | C#6:2 B5:1 G#5:3 | A5:5 -:1 |
        D5:2 F#5:1 B5:3 | A5:2 F#5:1 D5:3 | E5:2 F#5:1 G#5:2 B5:1 | E5:4 -:2]],
    harp = { { 0, -2 }, { 1, 3 }, { 2, 4 }, { 3, 5 }, { 4, 4 }, { 5, 3 } },
    bass = { { 0, 0, 2.8, 0.6 }, { 3, 7, 2.6, 0.42 } },
    chimes = { { 3, 4 }, { 4, 5 }, every = 2 },
    perc = { { 0, "thump", 0.44 }, { 3, "thump", 0.28 }, { 2, "tap", 0.10 }, { 5, "tap", 0.13 }, shake = 1 },
}

---------------------------------------------------------------- Snowfield: "The Last Lamp"
Songs.snow = {
    bpm = 60, beats = 4, shift = 3, lead = "bell",
    chords = "Fadd9 C Dm7 Bbadd9  F C Bb C7sus  Dm7 Am7 Bb F  Gm7 F Bb C",
    melody = [[A4:2 C5:2 | G5:3 E5:1 | F5:2 D5:1 C5:1 | D5:4 | A4:1 C5:1 F5:2 | G5:2 E5:2 | D5:1 F5:1 A5:2 | G5:4 |
        F5:2 A5:2 | C6:2 G5:1 E5:1 | D5:2 F5:2 | C5:4 | Bb4:1 D5:1 G5:2 | A5:2 F5:1 C5:1 | D5:1 F5:1 Bb5:1 A5:1 | G5:3 -:1]],
    harp = { { 0, -2 }, { 1, 4 }, { 1.5, 5 }, { 2, 3 }, { 3, 4 } },
    bass = { { 0, 0, 3.4, 0.6 } },
    chimes = { { 1, 4 }, { 1.5, 5 }, { 2.5, 3 }, every = 2 },
    perc = { { 0, "thump", 0.3 }, { 2, "tap", 0.07 }, shake = 1 },
}

---------------------------------------------------------------- turning notation into notes
local LETTER = { C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 }
local QUALITY = { [""] = { 0, 4, 7 }, m = { 0, 3, 7 }, m7 = { 0, 3, 7, 10 }, M7 = { 0, 4, 7, 11 }, add9 = { 0, 2, 4, 7 }, ["7sus"] = { 0, 5, 7, 10 } }

local function pitch(letter, mark) return LETTER[letter] + (mark == "#" and 1 or mark == "b" and -1 or 0) end

local function chordOf(name)
    local letter, mark, quality = name:match("^(%u)([#b]?)(.*)$")
    local root = pitch(letter, mark) % 12
    local tones = {}
    for _, interval in ipairs(assert(QUALITY[quality], name)) do tones[#tones + 1] = 61 + (root + interval - 61) % 12 end
    table.sort(tones)
    if #tones == 3 then tones[4] = tones[1] + 12 end
    return { 36 + root, unpack(tones) }
end

-- Every note of a song, in order: { beat, layer, instrument, midi, beats long, loudness }
function Songs.notes(song)
    local out = {}
    local function note(...) out[#out + 1] = { ... } end
    local chords = song.chords
    if type(chords) == "string" then
        local list = {}
        for name in chords:gmatch("%S+") do list[#list + 1] = chordOf(name) end
        chords = list
    end

    local melody = song.melody
    if type(melody) == "string" then
        local list, bar = {}, 0
        for text in melody:gmatch("[^|]+") do
            bar = bar + 1
            local beat = 0
            for name, len in text:gmatch("(%S+):(%S+)") do
                len = tonumber(len)
                local letter, mark, octave = name:match("^(%u)([#b]?)(%d)$")
                if letter then list[#list + 1] = { bar, beat, 12 * (octave + 1) + pitch(letter, mark), len } end
                beat = beat + len
            end
            assert(beat == song.beats, ("bar %d has %g beats"):format(bar, beat))
        end
        assert(bar == #chords, "melody and chords differ in length")
        melody = list
    end
    for _, m in ipairs(melody) do
        local at, strong = (m[1] - 1) * song.beats + m[2], m[2] == 0 and 0.06 or 0
        if song.lead == "flute" then
            note(at, "melody", "flute", m[3], m[4], 0.30 + strong)
            note(at, "melody", "kalimba", m[3], 2, 0.16)
        elseif song.lead == "bell" then
            note(at, "melody", "bell", m[3], 3, 0.26 + strong)
            note(at, "melody", "kalimba", m[3], 2, 0.26)
        else
            note(at, "melody", "kalimba", m[3], 2, 0.42 + strong)
            note(at, "melody", "flute", m[3], m[4], 0.11)
        end
    end
    for _, b in ipairs(song.bells or {}) do note((b[1] - 1) * song.beats + b[2], "bells", "bell", b[3], 3, 0.26) end

    for bar, c in ipairs(chords) do
        local from = (bar - 1) * song.beats
        for i = 2, 5 do note(from, "pad", "pad", c[i] - 12, song.beats, 0.2) end
        for i, h in ipairs(song.harp) do
            if not (bar % 8 == 0 and i > #song.harp * 0.6) then -- breathe at the end of a phrase
                note(from + h[1], "harp", "harp", h[2] < 0 and c[-h[2]] - 12 or c[h[2]], 3, h[1] == 0 and 0.34 or 0.21)
            end
        end
        for _, b in ipairs(song.bass) do note(from + b[1], "bass", "bass", c[1] + b[2], b[3], b[4]) end
        if song.chimes and bar % song.chimes.every == 0 then
            for _, b in ipairs(song.chimes) do note(from + b[1], "bells", "bell", c[b[2]] + 12, 3, 0.24) end
        end
        for _, p in ipairs(song.perc) do note(from + p[1], "perc", p[2], 0, 0, p[3]) end
        for beat = 0, song.beats - 0.01, song.perc.shake do
            note(from + beat, "perc", "shaker", 0, 0, beat % 1 == 0 and 0.09 or 0.17)
        end
    end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    return out, #chords * song.beats
end

return Songs
