-- Medical: bandaging yourself up, and the injuries you carry around afterwards.
--
-- Almost all of it is posture — an idle and a few fidgets — so most of it is data. Two things in here
-- are worth knowing about:
--
--   * SOME OF THESE SCENARIOS HAVE NO EXIT, and that is deliberate rather than missing. Upstream
--     spelled it `exit = {}` and `exit = { animDict = "", anim = "" }`, which are both an exit that
--     plays nothing. A limp doesn't have an outro — you just stop limping. A scenario with no `exit`
--     state ends cleanly (Queue.exit finishes the run), so the honest translation is to not declare
--     one.
--
--   * THE SIT-DOWN IS A MOTION, so its rows go on the BRIDGE. `injured_left_leg -> injured_leg_sit`
--     is issue 12 exactly: Queue.transition lands on the target's idle and skips its `enter`, so if
--     the bridge were empty the ped would snap from standing into sitting on the ground. The
--     stand-up transitions out of the sit are the same in reverse. The limp<->walk transitions, by
--     contrast, name the target's OWN idle anim — those are blends, and their bridges are empty.

local BANDAGE = "mini_games@story@mob4@heal_jules@bandage@arthur"
local TEND    = "amb_camp@world_camp_fire_crouch@tend@male_a"
local SIT     = "amb_rest_sit@world_human_sit_ground@male_c"

local function blendTo(scenario)
    return { role = "transition", to = scenario, anims = {}, await = false }
end

-- Sitting down on the ground, and getting back up. Both are real motion, so both are written once
-- and put wherever the run can reach them — on a bridge AND on the cold-start enter, so the two
-- paths look the same (the lesson of issue 12).
local function sitDown()
    return { { dict = SIT .. "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } }
end
local function standUp()
    return { { dict = SIT .. "@stand_exit", anim = "exit_front", blendIn = 1.0 } }
end

-- ===================== BANDAGING =====================

da_anims.scenario("medical_bandage", {
    name = "Bandage Kneeling",
    menu = { medical = { key = "k" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = TEND .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            await = 2400,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = BANDAGE, anim = "bandage_slow", flag = Flag.Loop, blendIn = 0.6 } },
        },
        exit = {
            role  = "exit",
            anims = { { dict = TEND .. "@stand_exit", anim = "exit_front", blendIn = 0.6 } },
            await = "auto",
        },
    },
})

-- The standing version is an UPPER-BODY layer throughout — you can walk while you wrap your arm.
da_anims.scenario("medical_bandage_standing", {
    name = "Bandage Standing",
    menu = { medical = { key = "b" } },
    dict = BANDAGE,

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "bandage_enter", flag = Flag.UpperBody, blendIn = 1.0 } },
            await = 2400,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "bandage_jules_idle2", flag = Flag.UpperBody | Flag.Loop,
                        blendIn = 1.0 } },
            menu  = {
                { fidget = "bandage",     key = "b", label = "Bandage"       },
                { fidget = "bandage_wet", key = "s", label = "Bandage Noisy" },
            },
        },
        bandage     = { role = "fidget",
                        anims = { { anim = "bandage_slow", flag = Flag.UpperBody } } },
        bandage_wet = { role = "fidget",
                        anims = { { anim = "bandage_sweep_full", flag = Flag.UpperBody } } },
        -- No exit. Upstream's was `exit = {}` — you simply stop bandaging.
    },
})

-- ===================== A BUSTED ARM =====================
--
-- One anim, held. It's a movement style, not an action: you walk around like this until you stop.

local function injuredLimb(id, name, key, dict, move)
    da_anims.scenario(id, {
        name = name,
        menu = { injured = { key = key } },
        dict = dict,
        states = {
            enter = {
                role  = "enter",
                anims = { { anim = "idle_intro", blendIn = 1.0, flag = move and Flag.Move or nil } },
                next  = "idle",
            },
            idle = {
                role  = "idle",
                anims = { { anim = "idle", flag = move and Flag.MoveLoop or Flag.Loop } },
            },
            exit = {
                role  = "exit",
                anims = { { anim = "idle", flag = move and Flag.Move or nil } },
                await = "auto",
            },
        },
    })
end

injuredLimb("injured_left_arm",  "Left Arm",  "a",
            "mech_loco_m@generic@injured@unarmed@left_arm@idle",  true)
injuredLimb("injured_right_arm", "Right Arm", "d",
            "mech_loco_m@generic@injured@unarmed@right_arm@idle", true)

-- ===================== A BUSTED LEG =====================
--
-- The legs get a whole little state machine, because a limp has somewhere to go: you can stand still
-- with it, walk on it, or sit down. `_walk` is the SAME dict and the SAME anim as the standing limp —
-- what differs is the Move flag, i.e. whether the game lets you drive the ped around underneath it.
-- That's why the limp<->walk transitions are blends: there is no motion between them, only a flag.
--
-- Upstream gave `_walk` no tag and no key, so it isn't in the menu — it's reachable only from the
-- limp it belongs to. Kept.

local function injuredLeg(id, name, key, dict, opts)
    opts = opts or {}
    local move = opts.move

    local states = {
        enter = {
            role  = "enter",
            anims = { { anim = "idle_intro", blendIn = 1.0, flag = move and Flag.Move or nil } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "idle", flag = move and Flag.MoveLoop or Flag.Loop } },
            menu  = {
                { fidget = "to_other", key = move and "s" or "w",
                  label = move and "Transition to Stand" or "Transition to Walk" },
                { fidget = "to_sit",   key = "t", label = "Transition to Sit" },
            },
        },
        to_other = blendTo(opts.other),

        -- A real motion, so the rows live on the bridge (issue 12).
        to_sit = {
            role  = "transition",
            to    = "injured_leg_sit",
            anims = sitDown(),
            await = 3800,
        },

        exit = {
            role  = "exit",
            anims = { { anim = "idle", flag = move and Flag.Move or nil } },
            await = "auto",
        },
    }

    -- NOT `opts.hidden and nil or { ... }`: in Lua `x and nil` IS nil, so the `or` immediately takes
    -- the other branch and the hidden scenarios get a menu entry with a nil key — which the tag tree
    -- then indexes by, and dies on.
    local menu
    if not opts.hidden then menu = { injured = { key = key } } end

    da_anims.scenario(id, {
        name   = name,
        menu   = menu,
        dict   = dict,
        states = states,
    })
end

injuredLeg("injured_left_leg",  "Left Leg",  "z",
           "mech_loco_m@generic@injured@unarmed@left_leg@idle",
           { other = "injured_left_leg_walk" })
injuredLeg("injured_right_leg", "Right Leg", "x",
           "mech_loco_m@generic@injured@unarmed@right_leg@idle",
           { other = "injured_right_leg_walk" })

injuredLeg("injured_left_leg_walk",  "Left Leg (Walking)",  nil,
           "mech_loco_m@generic@injured@unarmed@left_leg@idle",
           { other = "injured_left_leg",  move = true, hidden = true })
injuredLeg("injured_right_leg_walk", "Right Leg (Walking)", nil,
           "mech_loco_m@generic@injured@unarmed@right_leg@idle",
           { other = "injured_right_leg", move = true, hidden = true })

-- Sitting on the ground with the bad leg out in front of you. Both ways out are the stand-up motion,
-- so both bridges carry it.
da_anims.scenario("injured_leg_sit", {
    name = "Left Leg Sitting",
    menu = { injured = { key = "t" } },

    states = {
        enter = {
            role  = "enter",
            anims = sitDown(),
            await = 3800,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "script_re@animal_mauling", anim = "pain_idle_victim",
                        flag = Flag.Loop } },
            menu  = {
                { fidget = "to_stand", key = "s", label = "Transition to Stand" },
                { fidget = "to_walk",  key = "w", label = "Transition to Walk"  },
            },
        },
        to_stand = { role = "transition", to = "injured_left_leg",
                     anims = standUp(), await = 4000 },
        to_walk  = { role = "transition", to = "injured_left_leg_walk",
                     anims = standUp(), await = 4000 },
        exit = {
            role  = "exit",
            anims = standUp(),
            await = "auto",
        },
    },
})

-- ===================== ON THE GROUND =====================

local WRITHE = "ai_combat@damage@writhe"

da_anims.scenario("injured_writhe", {
    name = "Writhe",
    menu = { injured = { key = "w" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "ai_combat@damage@normal_pistol@to_injured",
                        anim = "normal_to_injured", blendIn = 0.4 } },
            await = 200,
            next  = "going_down",
        },
        -- Hitting the dirt. A real motion between the enter and the idle, so it's its own step.
        going_down = {
            role  = "fidget",
            anims = { { dict = "ai_combat@damage@injured_pistol@to_writhe", anim = "variation_a",
                        blendIn = 0.7 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = WRITHE .. "@base", anim = "writhe_loop", flag = Flag.Loop } },
            menu  = {
                { fidget = "hold_abs",   key = "a", label = "Hold Abs Onto Knees"    },
                { fidget = "brace",      key = "g", label = "Brace Against Ground"   },
                { fidget = "clench",     key = "c", label = "Clench"                 },
                { fidget = "rocking",    key = "r", label = "Rocking Knees and Back" },
                { fidget = "hold_leg",   key = "z", label = "Hold Left Leg"          },
                { fidget = "hold_face",  key = "f", label = "Hold Face"              },
            },
        },

        hold_abs  = { role = "fidget", anims = { { dict = WRITHE .. "@idle_a", anim = "writhe_idle_a" } } },
        brace     = { role = "fidget", anims = { { dict = WRITHE .. "@idle_a", anim = "writhe_idle_b" } } },
        clench    = { role = "fidget", anims = { { dict = WRITHE .. "@idle_a", anim = "writhe_idle_c" } } },
        rocking   = { role = "fidget", anims = { { dict = WRITHE .. "@idle_b", anim = "writhe_idle_d" } } },
        hold_leg  = { role = "fidget", anims = { { dict = WRITHE .. "@idle_b", anim = "writhe_idle_e" } } },
        hold_face = { role = "fidget", anims = { { dict = WRITHE .. "@idle_b", anim = "writhe_idle_f" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "amb_rest@world_human_sleep_ground@pillow@female_a@stand_exit",
                        anim = "exit_right", blendIn = 0.3 } },
            await = "auto",
        },
    },
})

-- ===================== WINCING =====================
--
-- Upper-body pain fidgets you carry while walking around. None of them has an exit; you just stop.

local PAIN_N = "mech_loco_m@character@arthur@fidgets@injured@normal@unarmed"
local PAIN_A = "mech_loco_m@character@arthur@fidgets@injured@action@unarmed"

da_anims.scenario("injured_pain_back", {
    name = "Back Pain",
    menu = { injured = { key = "b" } },
    dict = PAIN_A,
    states = {
        enter = { role = "enter", next = "idle",
                  anims = { { anim = "pain_back", flag = Flag.Move, blendIn = 1.0 } } },
        idle  = { role = "idle",
                  anims = { { anim = "pain_back", flag = Flag.MoveLoop } } },
    },
})

da_anims.scenario("injured_pain_side", {
    name = "Pain Right Side",
    menu = { injured = { key = "r" } },
    dict = PAIN_N,
    states = {
        enter = { role = "enter", await = 2500, next = "idle",
                  anims = { { anim = "pain_03", flag = Flag.Move, blendIn = 1.0 } } },
        idle  = { role = "idle",
                  anims = { { anim = "pain_03", flag = Flag.MoveLoop, blendOut = 2.0 } } },
    },
})

-- The only one with no idle at all: it re-plays its own wince forever. Upstream chained the state to
-- itself (`next = "pain_stomach"`), which is a loop spelled as a cycle in the queue, and it's still
-- the clearest way to say it.
da_anims.scenario("injured_pain_stomach", {
    name = "Pain Stomach",
    menu = { injured = { key = "s" } },
    dict = PAIN_N,
    states = {
        enter = { role = "enter", await = 1500, next = "wince",
                  anims = { { anim = "pain_01", flag = Flag.Move, blendIn = 1.0 } } },
        wince = { role = "fidget", await = 1500, next = "wince",
                  anims = { { anim = "pain_01", flag = Flag.Move, blendIn = 1.0 } } },
    },
})
