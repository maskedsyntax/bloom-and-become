-- Every number that decides how movement feels lives here.
-- Distances are in game pixels (the screen is 320x180, a tile is 16), times in seconds.
return {
    -- Running
    runSpeed = 108,
    groundAccel = 950,
    groundTurn = 1700,     -- used when pushing against current motion
    groundFriction = 1200,
    airAccel = 760,
    airTurn = 1150,
    airFriction = 380,

    -- Ice: slower to turn and stop, but faster in the end
    iceSpeed = 152,
    iceAccel = 430,
    iceTurn = 520,
    iceFriction = 70,
    carryDrag = 20,        -- speed above a run fades this slowly in the air

    -- Jumping
    jumpSpeed = 236,
    gravity = 660,
    fallGravity = 900,
    maxFall = 235,
    apexSpeed = 34,        -- below this vertical speed, a held jump floats a little
    apexGravity = 0.5,
    jumpCut = 0.42,        -- upward speed kept when jump is released early
    coyoteTime = 0.10,     -- can still jump this long after leaving a ledge
    bufferTime = 0.11,     -- a jump pressed this early still counts on landing
    cornerNudge = 5,       -- slide around a ceiling corner clipped by this much
    ledgeNudge = 4,        -- step onto a ledge missed by this much

    -- Abilities
    glideFall = 42,
    glideBrake = 900,
    climbSpeed = 74,
    climbSideSpeed = 48,
    regrabDelay = 0.22,
    bounceSpeed = 325,

    -- Wind
    updraftSpeed = 105,    -- rise speed while gliding in an updraft
    updraftAccel = 620,
    updraftGravity = 0.33, -- without gliding, a held jump still rises further in it
    windPush = 34,         -- sideways drift in the air
    windPushGlide = 78,    -- sideways drift while gliding
}
