-- Banjo. Tier 3 of the port (issue 10) — and THE ACCEPTANCE TEST FOR THE ENGINE.
--
-- The gate, stated in the issue: `banjo_sit` must lose its scaffold chain
--
--     sit_1  ->  sit_1_upper_delay  ->  sit_1_upper  ->  sit_1_upper_idle  ->  pre_idle_sit_base
--
-- — five states that are not menu-addressable, not meaningfully interruptible, and exist purely to
-- schedule offsets — and become ONE state with three anim rows, and look the same in game. If it
-- can't, the timeline model is wrong and we want to know now.
--
-- It can. Here is the whole chain, with the offsets it was spelling by hand:
--
--   state              starts at   what it was doing
--   sit_1                    0ms   full-body: sit down holding the banjo (9.5s of anim)
--   sit_1_upper_delay      100ms   upper: hold the banjo like you're walking (2s)   <- a DELAY state
--   sit_1_upper           2100ms   upper: settle it into your lap (4.5s)
--   sit_1_upper_idle      6600ms   upper: the seated banjo pose (1s)                <- a HANDOFF
--   pre_idle_sit_base     7600ms   full-body: the seated base loop                  <- the IDLE's row
--
-- The last two aren't rows of the ENTER at all — they're the idle's two layers, reached by walking
-- a chain of `next` pointers. So the enter is three rows and the idle is the two rows it always
-- was: one full-body and one upper-body, which per ADR-0013 is exactly what a ped can hold.
--
-- THE MUSIC (Phase 2) lives in src/data/music_cl.lua, and the answer it records is that a song is a
-- TIMELINE, not a queue: `Music.install(states, "banjo", "sit")` adds one fidget per song (rows at
-- cumulative offsets, an events row for the audio, an onEnd that stops it) and returns the two menu
-- folders. Upstream's `idle_song` and `idle_loop` were never idles — they were submenus.

Propset.Banjo = {
    objectHash = `mp005_p_mp_banjo01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
    -- Not a `female` auto-override: the timeline moves the banjo between these at specific
    -- offsets (it sits differently in a woman's lap than it hangs in her hand), so the rows name
    -- them.
    SitHoldFemale = {
        objectHash = `mp005_p_mp_banjo01x`,
        bone       = "PH_R_Hand",
        position   = vec3(0.0, 0.0, 0.0),
        rotation   = vec3(2.0, -3.0, 0.0),
    },
    StandHoldFemale = {
        objectHash = `mp005_p_mp_banjo01x`,
        bone       = "PH_R_Hand",
        position   = vec3(0.0, 0.0, 0.0),
        rotation   = vec3(2.0, -4.0, 0.0),
    },
}

local WANDER    = "amb_wander@world_human_banjo_wander@male_a@base"
local SEATED    = "ai_gestures@instruments@banjo@seated@male@normal"
local SIT       = "amb_misc@world_human_sit_guitar@male_a"
local CHAIR     = "amb_misc@prop_human_seat_chair@banjo@male_a"
local PICKUP    = "amb_misc@world_human_banjo_pickup@male_a"
local PUTDOWN   = "amb_misc@world_human_banjo_putdown@male_a"

-- ===================== THE SIT-DOWN (issue 12) =====================
--
-- THE BUG THIS FIXES. A transition lands the run on the target's IDLE and skips its `enter`
-- (Queue.transition — "you're already sitting"). That rule is right for banjo_sit -> banjo_song,
-- and it is exactly wrong for banjo -> banjo_sit, where the transition IS the sitting down. The
-- port left the bridge empty (`anims = {}, await = false`) and put the sit-down in banjo_sit's
-- `enter` — so on the path a player actually takes (the `banjo` idle, "Sit With Banjo") the whole
-- timeline was UNREACHABLE and the ped snapped from standing into the seated pose. It only ever
-- played from a cold `/anims play banjo_sit`. The PRD said it: a transition's TIMELINE is the
-- bridge. So the sit-down lives on the bridge, and the cold-start `enter` gets the same rows —
-- both paths, one motion.
--
-- THE OFFSETS ARE MEASURED, not inherited. `GetAnimDuration` on every anim in the chain (probe,
-- issue 12) says:
--
--   SIT@stand_enter_withprop / enter_back_rf   9467ms   the whole sit-down, full body
--   WANDER / base                              6000ms   carrying it, upper body (a loop)
--   CHAIR@stand_enter_withprop / enter_left_rf 5633ms   settling it into the lap, upper body
--   SEATED / banjo_base                        4633ms   the seated banjo pose (a loop)
--   SIT@base / base                            3000ms   the seated base loop, full body
--
-- So upstream's `animDuration = 9500` on the sit was never a timing decision — it's just the length
-- of the anim, spelled out. It's `hold = -1` (play to your natural end) and always was.
--
-- The handoff is the thing that has to be right: at `await` the idle's full-body `base` loop
-- REPLACES the sit-down, which by then is 7.6s into its 9.5s. Sitting down is 80% of the anim; the
-- rest is a settle the base loop takes over. Cut it earlier and the base pose lands while the ped
-- is still lowering — which is what 6600 (the mechanical port's await) was doing.
local SIT_DOWN_MS = 7600

-- Fresh tables per call: two scenarios register these rows, and a shared table would be one config
-- object in two registries. Dicts are absolute for the same reason — a leading `@` resolves against
-- the *scenario's* default dict, and these rows live in scenarios with different ones.
local function sitDownAnims()
    return {
        -- Full body: sit down holding the banjo. Runs to its natural end (9.5s) and is superseded
        -- by the idle's base loop at SIT_DOWN_MS.
        { at = 0,    dict = SIT .. "@stand_enter_withprop", anim = "enter_back_rf",
          hold = -1, blendIn = 1.0 },
        -- Upper body: hold the banjo the way you hold it walking. A bridge — you are still on your
        -- feet at 100ms.
        { at = 100,  dict = WANDER, anim = "base",
          flag = Flag.MoveHighLoop, hold = 2000 },
        -- Upper body: bring it down and settle it into your lap, as the legs fold under you.
        { at = 2100, dict = CHAIR .. "@stand_enter_withprop", anim = "enter_left_rf",
          flag = Flag.MoveHighLoop, hold = 4500, blendIn = 1.0 },
        -- Upper body: the seated banjo pose — the idle's own layer, blended in a second BEFORE the
        -- queue arrives, so the arms have settled by the time the base loop takes the body. This is
        -- the row the mechanical port lost: it folded this into the idle and fired both at once.
        { at = 6600, dict = SEATED, anim = "banjo_base",
          flag = Flag.MoveHighLoop, hold = -1, blendIn = 1.0 },
    }
end

-- Attach is adoptive: on the bridge the banjo is already in hand (the prop diff kept it), on a cold
-- enter it's created. A woman holds it at a different angle once it's in her lap — 4800ms is where
-- the lap is.
local function sitDownProps()
    return {
        { prop = "banjo", at = 0,    attach = "Banjo" },
        { prop = "banjo", at = 4800, attach = "Banjo.SitHoldFemale", when = { isMale = false } },
    }
end

-- Holding it, on your feet. The banjo prop is declared by BOTH this scenario and banjo_sit, so the
-- transition diff keeps it attached across the move — sitting down does not put the banjo away and
-- take it straight back out. That is the entire reason a run outlives a scenario.
da_anims.scenario("banjo", {
    name  = "Pick up Banjo",
    menu  = { music = { key = "b" } },
    when  = { has_banjo = true },
    props = { banjo = { propset = "Banjo" } },

    states = {
        enter = {
            role  = "enter",
            anims = {
                { at = 0,    dict = PICKUP .. "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 },
                { at = 1200, dict = PICKUP .. "@stand_exit_withprop", anim = "exit_front" },
            },
            props = {
                { prop = "banjo", at = 1200, attach = "Banjo" },
                { prop = "banjo", at = 1250, dict = PICKUP .. "@stand_exit_withprop",
                  anim = "exit_front_banjo" },
                -- A woman carries it at a different angle.
                { prop = "banjo", at = 1300, attach = "Banjo.StandHoldFemale",
                  when = { isMale = false } },
            },
            await = 2600,
            next  = "idle",
        },

        -- The carrying pose is an upper-body layer with a right-arm filter, so you walk around
        -- normally with a banjo in your hand.
        idle = {
            role  = "idle",
            anims = { { dict = WANDER, anim = "base", flag = Flag.MoveHighLoop,
                        taskFilter = "rightarm_nospine_filter" } },
            guard = { canRun = false, canClimb = false },
            menu  = {
                { fidget = "sit",        key = "s", label = "Sit With Banjo" },
                { fidget = "stand_play", key = "f", label = "Stand and Play" },
                { fidget = "set_down",   key = "d", label = "Set Down"       },
            },
        },

        -- The bridge carries the sit-down. It is not a jump — it's the motion (see above).
        sit = {
            role  = "transition",
            to    = "banjo_sit",
            anims = sitDownAnims(),
            props = sitDownProps(),
            await = SIT_DOWN_MS,
        },

        -- Bring it up to playing height, on your feet. The bridge anim is the chair-enter (that's
        -- the one that raises the banjo), held while the transition lands on banjo_stand's idle.
        stand_play = {
            role  = "transition",
            to    = "banjo_stand",
            anims = { { dict = CHAIR .. "@stand_enter_withprop", anim = "enter_front_lf",
                        flag = Flag.MoveHighLoop, hold = -1, blendIn = 1.2 } },
            props = { { prop = "banjo", at = 1000, attach = "Banjo.StandHoldFemale",
                        when = { isMale = false } } },
            await = 3000,
        },

        set_down = {
            role  = "fidget",
            anims = {
                { at = 0,    dict = PUTDOWN .. "@stand_enter_withprop", anim = "enter_back_rf" },
                { at = 2000, dict = PUTDOWN .. "@stand_exit", anim = "exit_front" },
            },
            props = { { prop = "banjo", at = 1900, detach = { velocity = 0.2, settle = 600,
                discard = true } } },
            await = 2600,
            next  = "exit",
        },
        exit = {
            role = "exit",
            await = 750,
            anims = { { dict = "amb_work@world_human_pitch_fork_putdown@male_a@stand_exit", anim = "exit_front",
                flag = Flag.Move, blendIn = 0.9, blendOut = 0.9, }, },
            props = { { at = 500, prop = "banjo", detach = { discard = true, settle = 5000 } } },
        },
    },
})

-- ===================== THE GATE =====================

-- Built as a local table because the music system ADDS to it: one fidget per song and per style,
-- plus the two menu folders they hang in. `states` is data either way — the songs are generated
-- from a duration list, not hand-spelled, exactly as they were upstream (where they generated
-- twenty scaffold STATES each instead of twenty rows).
local sitStates = {
    -- FIVE STATES, ONE TIMELINE — the tier-3 gate. Upstream's sit_1 -> sit_1_upper_delay ->
    -- sit_1_upper -> sit_1_upper_idle -> pre_idle_sit_base was five states that existed purely
    -- to schedule four offsets. Here they're four rows and an `await`, and the `hold`/`await`
    -- split is what makes that expressible: the sit anim plays to its natural 9.5s end while
    -- the queue moves on at 7.6s. As separate states that needed `animDuration` and `duration`
    -- to disagree and a chain of `next` pointers to carry the difference.
    --
    -- Only reached COLD (`/anims play banjo_sit`, or the root menu). Coming from the `banjo`
    -- idle is a transition, and the transition carries these same rows — see sitDownAnims().
    enter = {
        role  = "enter",
        anims = sitDownAnims(),
        props = sitDownProps(),
        await = SIT_DOWN_MS,
        next  = "idle",
    },

    -- One full-body row and one upper-body row — precisely the pair a ped can hold (ADR-0013).
    -- The full-body `base` is what ENDS the sit: it replaces the still-playing sit-down anim at
    -- SIT_DOWN_MS. The seated banjo layer is already on the arms by then (the sit-down's last
    -- row put it there at 6600) and is re-tasked here so a cold enter and a return from a
    -- fidget both land on it.
    idle = {
        role  = "idle",
        anims = {
            { dict = "@base", anim = "base", flag = Flag.Loop, blendIn = 0.8 },
            { dict = SEATED, anim = "banjo_base", flag = Flag.MoveHighLoop, blendIn = 1.0 },
        },
        guard = { canRun = false, canJump = false, canClimb = false, canRide = false },
        -- Filled in below, once the music has contributed its folders.
        menu  = {},
    },

    inspect = {
        role  = "fidget",
        anims = { { dict = CHAIR .. "@idle_d", anim = "idle_k", flag = Flag.MoveHigh } },
    },

    -- Standing back up is the same collapse in reverse: exit_front (full body), the seated
    -- banjo layer holding through it, then the chair exit. Upstream: pre_stand_base ->
    -- pre_stand_delay -> standup.
    stand_up = {
        role  = "transition",
        to    = "banjo",
        anims = {
            { at = 0,    dict = "@stand_exit_withprop", anim = "exit_front", hold = -1 },
            { at = 100,  dict = SEATED, anim = "banjo_base", flag = Flag.MoveHighLoop,
                hold = 1500, blendIn = 1.0 },
            { at = 1600, dict = CHAIR .. "@stand_exit_withprop", anim = "exit_front",
                flag = Flag.MoveHighLoop, hold = 3000 },
        },
        await = 4600,
    },
    exit = {
        role = "exit",
        await = 4761,
        anims = {
            {
                at = 0,
                dict = "@stand_exit_withprop",
                anim = "exit_front",
                hold = -1,
                blendOut = 0.7,
            },
            {
                at = 257,
                dict = "ai_gestures@instruments@banjo@seated@male@normal",
                anim = "banjo_base",
                hold = 1500,
                flag = Flag.MoveHighLoop,
                blendIn = 1,
            },
            {
                at = 1524,
                dict = "amb_misc@prop_human_seat_chair@banjo@male_a@stand_exit_withprop",
                anim = "exit_front",
                hold = 3000,
                flag = Flag.MoveHighLoop,
                blendOut = 0.7,
            },
        },
        props = {
            {
                at = 4628,
                prop = "banjo",
                detach = { discard = true, distance = -0.1, settle = 5000, velocity = -1.5 },
            },
        },
    },
}

-- The songs and the styles, as fidgets of the sit itself: playing one does not change scenario, so
-- the run — and the banjo — is untouched. Upstream needed a scenario per song (thirty of them, two
-- per song) because a song was a state chain and a state chain needs somewhere to live.
local sitMusic = Music.install(sitStates, "banjo", "sit")

sitStates.idle.menu = {
    { fidget = "inspect", key = "a", label = "Inspect Banjo" },
    sitMusic[1],
    sitMusic[2],
    { fidget = "stand_up", key = "s", label = "Stand Up" },
}

da_anims.scenario("banjo_sit", {
    name   = "Sit With Banjo",
    -- menu   = { music = { key = "s" } },
    when   = { has_banjo = true },
    dict   = SIT,
    props  = { banjo = { propset = "Banjo" } },
    states = sitStates,
})

-- ===================== STAND AND PLAY =====================
--
-- Upstream `banjo_stand_play`: three idles (idle_play / idle_song / idle_loop) that all played the
-- same seated banjo layer. One idle here, two folders.
local standStates = {
    -- Only reached by `/anims play banjo_stand` — arriving from the `banjo` idle is a TRANSITION,
    -- which lands on the idle and skips this. It carries the same bridge anim so both paths look
    -- the same.
    enter = {
        role  = "enter",
        anims = { { dict = CHAIR .. "@stand_enter_withprop", anim = "enter_front_lf",
                    flag = Flag.MoveHighLoop, hold = -1, blendIn = 1.2 } },
        props = {
            { prop = "banjo", at = 0,    attach = "Banjo" },
            { prop = "banjo", at = 1000, attach = "Banjo.StandHoldFemale", when = { isMale = false } },
        },
        await = 3000,
        next  = "idle",
    },

    idle = {
        role  = "idle",
        anims = { { dict = SEATED, anim = "banjo_base", flag = Flag.MoveHighLoop, blendIn = 1.0 } },
        guard = { canRun = false, canJump = false, canClimb = false },
        menu  = {},
    },

    -- Back to just carrying it.
    hold = {
        role  = "transition",
        to    = "banjo",
        anims = { { dict = CHAIR .. "@stand_exit_withprop", anim = "exit_front",
                    flag = Flag.MoveHighLoop } },
        props = { { prop = "banjo", at = 1000, attach = "Banjo" } },
        await = 2000,
    },

    -- Same putdown as `banjo`'s: you lower the banjo the same way whatever you were doing with it.
    exit = {
        role = "exit",
        await = 3300,
        anims = {
            {
                dict = "amb_misc@prop_human_seat_chair@banjo@male_a@stand_exit_withprop",
                anim = "exit_front",
                flag = Flag.MoveHigh,
            },
        },
        props = { { at = 3128, prop = "banjo", detach = { discard = true, settle = 5000 } } },
    },
}

local standMusic = Music.install(standStates, "banjo", "stand")

standStates.idle.menu = {
    standMusic[1],
    standMusic[2],
    { fidget = "hold", key = "h", label = "Hold Banjo" },
}

da_anims.scenario("banjo_stand", {
    -- No `menu` placement: you can't stand and play a banjo you aren't holding, and the folder it
    -- would live in is reached from the `banjo` idle anyway.
    name   = "Stand and Play",
    when   = { has_banjo = true, onMount = allow },
    dict   = SIT,
    props  = { banjo = { propset = "Banjo" } },
    states = standStates,
})
