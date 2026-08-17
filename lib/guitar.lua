-- Guitar. Tier 3 of the port (issue 10) — the banjo's twin, and a useful contrast.
--
-- The banjo's sit is the scaffold-chain monster (five states to schedule four offsets, see
-- banjo.lua). The guitar's sit is NOT: one full-body anim, one idle, eight fidgets. Same instrument
-- shape, same menu, wildly different config — which is what happens when a scenario grows by
-- accretion. Both are the same three states here.
--
-- THE MUSIC (Phase 2): see src/data/music_cl.lua. `song` / `nosoundsong` parked you in a second and
-- third idle — which in guitar_sit play the BYTE-IDENTICAL anim to the first one. They were
-- submenus, and they are submenus now: `Music.install` returns two menu folders and adds one fidget
-- per song (a timeline) and per style (a timeline with a loop region).

Propset.Guitar = {
    objectHash = `mp006_p_guitar02x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
    SitHoldFemale = {
        objectHash = `mp006_p_guitar02x`,
        bone       = "PH_R_Hand",
        position   = vec3(0.0, 0.0, 0.0),
        rotation   = vec3(4.0, -2.0, 0.0),
    },
    StandHoldFemale = {
        objectHash = `mp006_p_guitar02x`,
        bone       = "PH_R_Hand",
        position   = vec3(0.0, 0.0, 0.0),
        rotation   = vec3(4.5, 0.0, 0.0),
    },
}

local WANDER  = "amb_wander@world_human_guitar_wander@male_a@base"
local SIT     = "amb_misc@world_human_sit_guitar@male_a"
local PICKUP  = "amb_misc@world_human_guitar_pickup@male_a"
local CHAIR   = "amb_misc@prop_human_seat_chair@guitar@male_a"
local PLAYING = "amb_misc@world_human_guitar@sober@playing@male_a"

-- ===================== THE SIT-DOWN (issue 12) =====================
--
-- The guitar had the SAME defect as the banjo and two of its own. See banjo.lua for the shape of
-- it: a transition lands on the target's IDLE and skips its `enter`, so a sit-down authored into
-- `guitar_sit.enter` never plays on the path players take. The bridge was `anims = {}`.
--
-- The guitar's own two:
--
--   1. `guitar_sit.enter` named `amb_misc@world_human_sit_guitar@male_a@stand_enter` — a dict that
--      DOES NOT EXIST. The probe couldn't load it (issue 12). Faithfully ported from upstream,
--      where it was equally dead, and equally invisible: upstream never played its `enter` either,
--      because you always arrive from the `guitar` scenario. The real anim is in
--      `@stand_enter_withprop`, which is what upstream's `sit` TRANSITION played.
--   2. The female sit-hold re-attach was ported at 4800ms (the banjo's number). Upstream's guitar
--      waits 7800 — a different motion, a different moment the guitar reaches the lap.
--
-- The guitar's sit is ONE full-body row played to its natural end (9467ms, measured), no layers —
-- which is why it was the contrast in the first place. It is only "simple" because nobody ever
-- accreted onto it.
local function sitDownAnims()
    return {
        { dict = SIT .. "@stand_enter_withprop", anim = "enter_back_rf", hold = -1, blendIn = 1.0, clearLayers = true },
    }
end

local function sitDownProps()
    return {
        { prop = "guitar", at = 0,    attach = "Guitar" },
        { prop = "guitar", at = 7800, attach = "Guitar.SitHoldFemale", when = { isMale = false } },
    }
end

da_anims.scenario("guitar", {
    name  = "Pick up Guitar",
    menu  = { music = { key = "g" } },
    when  = { has_guitar = true },
    props = { guitar = { propset = "Guitar" } },

    states = {
        enter = {
            role  = "enter",
            anims = {
                { at = 0,    dict = PICKUP .. "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 },
                { at = 1200, dict = PICKUP .. "@stand_exit_withprop", anim = "exit_front" },
            },
            props = {
                { prop = "guitar", at = 1200, attach = "Guitar" },
                { prop = "guitar", at = 1250, dict = PICKUP .. "@stand_exit_withprop",
                  anim = "exit_front_guitar" },
                { prop = "guitar", at = 1300, attach = "Guitar.StandHoldFemale",
                  when = { isMale = false } },
            },
            await = 2600,
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = WANDER, anim = "base", flag = Flag.MoveHighLoop,
                        taskFilter = "rightarmonly_filter" } },
            guard = { canRun = false, canClimb = false },
            menu  = {
                { fidget = "sit",        key = "s", label = "Sit With Guitar" },
                { fidget = "stand_play", key = "f", label = "Stand and Play"  },
                { fidget = "set_down",   key = "d", label = "Set Down"        },
            },
        },

        -- The bridge carries the sit-down (issue 12). No `await`: the queue blocks until the
        -- primary row finishes on its own, which for a one-row sit is exactly right — you land on
        -- the seated idle the frame the sit-down ends.
        sit = {
            role  = "transition",
            to    = "guitar_sit",
            anims = sitDownAnims(),
            props = sitDownProps(),
        },

        stand_play = {
            role  = "transition",
            to    = "guitar_stand",
            anims = { { dict = CHAIR .. "@stand_enter_withprop", anim = "enter_front_lf",
                        flag = Flag.MoveHigh, hold = -1, blendIn = 1.2 } },
            props = { { prop = "guitar", at = 1000, attach = "Guitar.StandHoldFemale",
                        when = { isMale = false } } },
            await = 3000,
        },
        set_down = {
            role = "fidget",
            await = 4268,
            anims = {
                {
                    dict = "amb_misc@world_human_guitar_putdown@male_a@stand_enter_withprop",
                    anim = "enter_back_rf",
                    hold = 10,
                    flag = Flag.Move,
                },
                {
                    dict = "amb_misc@world_human_guitar_putdown@male_a@stand_enter_withprop",
                    anim = "enter_back_rf",
                },
                {
                    at = 2946,
                    dict = "amb_misc@world_human_guitar_putdown@male_a@stand_exit",
                    anim = "exit_front",
                    blendIn = 0.5,
                },
            },
            props = { { at = 3027, prop = "guitar", detach = { settle = 5000 } } },
            next = "exit",
        },
        exit = {
            role = "exit",
            await = 550,
            anims = { { dict = "amb_work@world_human_pitch_fork_putdown@male_a@stand_exit", anim = "exit_front",
                flag = Flag.Move, blendIn = 0.9, blendOut = 0.9, }, },
            props = { { at = 300, prop = "guitar", detach = { discard = true, settle = 5000 } } },
        }
    },
})

local sitStates = {
        -- Only reached COLD (`/anims play guitar_sit`, or the root menu). Arriving from the
        -- `guitar` idle is a transition, and it carries these same rows — so both paths sit the
        -- same way.
        enter = {
            role  = "enter",
            anims = sitDownAnims(),
            props = sitDownProps(),
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false, canRide = false },
            menu  = {},   -- filled in below, once the music has contributed its folders
        },

        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },

        shift_weight = {
            role  = "fidget",
            anims = { { dict = "ai_gestures@instruments@guitar@seated@80bpm",
                        anim = "shifting_weight_01" } },
        },

        stand_up = {
            role  = "transition",
            to    = "guitar",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            await = 3800,
        },

        exit = {
            role = "exit",
            await = 4192,
            anims = {
                { at = 0, dict = "@stand_exit_withprop", anim = "exit_front" },
                {
                    at = 3134,
                    dict = "amb_work@world_human_pitch_fork_putdown@male_a@stand_exit",
                    anim = "exit_front",
                    flag = Flag.Move,
                    blendIn = 0.9,
                    blendOut = 0.9,
                },
            },
            props = {
                {
                    at = 3450,
                    prop = "guitar",
                    detach = { discard = true, distance = -0.1, settle = 5000, velocity = -1 },
                },
            },
        },
}

local sitMusic = Music.install(sitStates, "guitar", "sit")

sitStates.idle.menu = {
    { fidget = "a_a",          key = "s", label = "Scratch Cheek"           },
    { fidget = "a_b",          key = "r", label = "Cough Right"             },
    { fidget = "a_c",          key = "c", label = "Clear Throat"            },
    { fidget = "a_d",          key = "w", label = "Inspect Guitar"          },
    { fidget = "a_e",          key = "m", label = "Adjust and Mute Strings" },
    { fidget = "a_f",          key = "b", label = "Stretch Back and Neck"   },
    { fidget = "a_g",          key = "z", label = "Crack Knuckles"          },
    { fidget = "a_h",          key = "a", label = "Adjust and Settle"       },
    { fidget = "shift_weight", key = "q", label = "Shift Weight"            },
    sitMusic[1],
    sitMusic[2],
    { fidget = "stand_up",     key = "u", label = "Stand Up"                },
}

da_anims.scenario("guitar_sit", {
    name   = "Sit With Guitar",
    -- menu   = { music = { key = "s" } },
    when   = { has_guitar = true },
    dict   = SIT,
    props  = { guitar = { propset = "Guitar" } },
    states = sitStates,
})

-- ===================== STAND AND PLAY =====================

local standStates = {
    enter = {
        role  = "enter",
        anims = { { dict = CHAIR .. "@stand_enter_withprop", anim = "enter_front_lf",
                    flag = Flag.MoveHigh, hold = -1, blendIn = 1.2 } },
        props = {
            { prop = "guitar", at = 0,    attach = "Guitar" },
            { prop = "guitar", at = 1000, attach = "Guitar.StandHoldFemale", when = { isMale = false } },
        },
        await = 3000,
        next  = "idle",
    },

    idle = {
        role  = "idle",
        anims = { { dict = PLAYING .. "@base", anim = "base", flag = Flag.MoveHighLoop } },
        guard = { canRun = false, canJump = false, canClimb = false },
        menu  = {},
    },

    hold = {
        role  = "transition",
        to    = "guitar",
        anims = { { dict = CHAIR .. "@stand_exit_withprop", anim = "exit_front",
                    flag = Flag.MoveHigh } },
        props = { { prop = "guitar", at = 1000, attach = "Guitar" } },
        await = 2000,
    },

    exit = {
        role  = "exit",
        anims = { { dict = CHAIR .. "@stand_exit_withprop", anim = "exit_front",
                    flag = Flag.MoveHigh } },
        props = {
            { prop = "guitar", at = 1000, attach = "Guitar" },
            { at = 3000, prop = "guitar", detach = { discard = true, settle = 5000 } },
        },
        await = 3200,
    },
}

local standMusic = Music.install(standStates, "guitar", "stand")

standStates.idle.menu = {
    standMusic[1],
    standMusic[2],
    { fidget = "hold", key = "h", label = "Hold Guitar" },
}

da_anims.scenario("guitar_stand", {
    name   = "Stand and Play",
    when   = { has_guitar = true, onMount = allow },
    props  = { guitar = { propset = "Guitar" } },
    states = standStates,
})
