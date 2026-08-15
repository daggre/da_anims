-- Smoking. Tier 4 of the port — and the case that shows what the events/props tracks are FOR.
--
-- Upstream every one of these scenarios carried an `onTrigger` like this:
--
--     onTrigger = function(info)
--         info.prop.cigarette = Prop:new()
--         API.consume("cig", info.args)
--         Citizen.Wait(950)
--         info.prop.cigarette:attach(info.ped, Propset.Cigarette)
--         Citizen.Wait(1050)
--         info.prop.cigarette:attach(info.ped, Propset.Cigarette.Mouth)
--         Citizen.Wait(3000)
--         info.prop.cigarette:attach(info.ped, Propset.Cigarette)
--         return info
--     end,
--
-- That is a TIMELINE, hand-written as a sleeping thread. The waits are cumulative, so the offsets
-- were already in there — spelled as addition. It becomes four rows:
--
--     props  = { { at = 950,  attach = "Cigarette"       },
--                { at = 2000, attach = "Cigarette.Mouth" },     <- 950 + 1050
--                { at = 5000, attach = "Cigarette"       } }    <- 2000 + 3000
--     events = { { at = 0, run = consumeCig } }
--
-- And the `Citizen.Wait` inside a hook — which the PRD calls an anti-pattern, because a hook that
-- sleeps is a hook that can still be running when the run it belongs to is gone — is simply not
-- expressible any more. A cancelled row is unreachable (its driver thread exited), not guarded.
--
-- The four masc scenarios are ONE cigarette, four postures. They share an identical enter (light
-- it) and exit (drop it), and differ only in the idle they park on and the fidgets they offer —
-- which is why the enter and exit are built once, below, and why a/c/d transition freely between
-- each other WITHOUT putting the cigarette out (the run outlives the scenario; the prop diff sees
-- `cigarette` declared by both sides and leaves it alone).
--
-- The whole upstream file is here now: four masc postures, three fem, the lean, two cigars and three
-- pipe stances. Two things the second half needed that the first didn't, both of which turned out to
-- be things the engine already had:
--
--   * IsPedMale left the configs. The pipe branched on it at SEVEN attach sites
--     (`Conditions.Check({ isMale = true }) and "MalePuff" or "FemalePuff"`), and the cigar had two
--     more. A propset's `female` sub-table is an OVERRIDE the entity registry applies at attach time,
--     so `MalePuff`/`FemalePuff` collapse into one `Puff` that states only the rotation that differs.
--
--   * A transition does NOT have to carry a motion. Issue 12 was a bridge left empty where the
--     sit-down belonged; the inverse is just as real. Upstream's pipe transitions name NO animDict at
--     all, and the fem cross-transitions name the TARGET SCENARIO'S OWN BASE ANIM — neither is a
--     motion, both are "blend into that idle", which is precisely what an empty bridge does here
--     (Queue.transition lands on the target's idle and its rows play). See `blendTo` below.

Propset.Cigarette = {
    objectHash = `p_cigarette01x`,
    bone       = "PH_R_Hand",
    Mouth = {
        objectHash = `p_cigarette01x`, bone = "SKEL_Head",
        position = vec3(-0.017, 0.1, -0.01), rotation = vec3(0.0, 90.0, -90.0),
    },
    FirstFinger = {
        objectHash = `p_cigarette01x`, bone = "SKEL_R_Finger13",
        position = vec3(0.023, -0.01, 0.0), rotation = vec3(0.0, 79.0, 24.0),
    },
    LeftHand = {
        objectHash = `p_cigarette01x`, bone = "SKEL_L_Finger13",
        position = vec3(0.0, -0.01, 0.0), rotation = vec3(0.0, 270.0, 16.0),
    },
    TwoFingers = {
        objectHash = `p_cigarette01x`, bone = "SKEL_R_Finger23",
        position = vec3(0.0, 0.0, -0.015), rotation = vec3(0.0, 0.0, -45.0),
    },
    AloofRightHand = {
        objectHash = `p_cigarette01x`, bone = "SKEL_R_Finger23",
        position = vec3(0.01, -0.01, -0.01), rotation = vec3(0.0, 11.0, 265.0),
    },
    SassyRightHand = {
        objectHash = `p_cigarette01x`, bone = "SKEL_R_Finger23",
        position = vec3(-0.005, -0.005, -0.012), rotation = vec3(0.0, -30.0, 289.0),
    },
    LeanExit = {
        objectHash = `p_cigarette01x`, bone = "SKEL_R_Finger13",
        position = vec3(0.02, -0.01, 0.0), rotation = vec3(0.0, 105.0, 0.0),
    },
}

Propset.Matchstick = {
    objectHash = `p_matchstick01x`,
    bone       = "SKEL_R_Finger13",
    position   = vec3(0.01, -0.01, 0.0),
    rotation   = vec3(0.0, 105.0, 0.0),
}

-- Upstream: Cigar.MaleHand / Cigar.FemaleHand / Cigar.MaleMouth / Cigar.FemaleMouth, picked by an
-- `isMale` branch inside a hook. The two Mouth entries were BYTE-IDENTICAL, so that variant has no
-- override at all — a cigar sits in a mouth the same way regardless.
Propset.Cigar = {
    Hand = {
        objectHash = `p_cigar02x`,
        bone       = "SKEL_R_Finger13",
        position   = vec3(0.013, -0.015, 0.038),
        rotation   = vec3(97.0, -7.0, 25.0),
        female = {
            position = vec3(0.013, -0.018, 0.011),
            rotation = vec3(115.0, -7.0, 25.0),
        },
    },
    Mouth = {
        objectHash = `p_cigar02x`,
        bone       = "SKEL_Head",
        position   = vec3(-0.035, 0.147, -0.01),
        rotation   = vec3(0.0, 0.0, 14.0),
    },
}

-- Same collapse, and the one that pays: the pipe's three poses were SIX propsets, and every single
-- attach site in the three pipe scenarios re-derived the sex to choose between them. Only the
-- rotation ever differed — the model, the bone and the position are the same in all six.
Propset.Pipe = {
    HandIdle = {
        objectHash = `p_pipe01x`,
        bone       = "SKEL_R_Finger13",
        position   = vec3(0.01, -0.03, 0.0),
        rotation   = vec3(-160.0, 30.0, -28.0),
        female     = { rotation = vec3(-170.0, 30.0, -40.0) },
    },
    Puff = {
        objectHash = `p_pipe01x`,
        bone       = "SKEL_R_Finger13",
        position   = vec3(0.01, -0.03, 0.0),
        rotation   = vec3(-140.0, 22.0, -27.0),
        female     = { rotation = vec3(-175.0, 19.0, -35.0) },
    },
    Think = {
        objectHash = `p_pipe01x`,
        bone       = "SKEL_R_Finger13",
        position   = vec3(0.01, -0.03, 0.0),
        rotation   = vec3(-160.0, 30.0, -50.0),
        female     = { rotation = vec3(-155.0, 30.0, -65.0) },
    },
}

local RIGHT_ARM  = "bonemask_head_neck_and_r_arm"   -- AnimConfig.TaskFilter.RightArm
local RIGHT_HAND = "grip_r_only_filter"             -- AnimConfig.TaskFilter.RightHand

local ENTER = "amb_rest@world_human_smoking@male_c@stand_enter"
local EXIT  = "amb_rest@world_human_smoking@male_a@stand_exit"
local MASC_A = "amb_rest@world_human_smoking@male_a"
local MASC_C = "amb_rest@world_human_smoking@male_c"
local MASC_D = "amb_rest@world_human_smoking@male_d"
local MASC_B = "amb_rest@world_human_smoking@nervous_stressed@male_b"
local LEAN     = "amb_rest_lean@world_human_lean@wall@male_a"
local LEAN_SMK = "amb_rest_lean@world_human_lean@wall@smoking@male_a"

-- The composite item keywords. The engine has `has_cigarette`, `has_rolledcigarette`, … as raw item
-- keywords; these are the three questions the configs actually ask.
da_anims.conditions({
    hasAnyCig      = function(d) return d.items.cigarette ~= nil
                                     or d.items.rolledcigarette ~= nil
                                     or d.items.cannabis ~= nil end,
    hasPipeTobacco = function(d) return d.items.pipetobacco ~= nil
                                     or d.items.finetobacco ~= nil end,
})

-- Lighting one. Identical across all four masc postures, so it is written once.
--
-- Fresh tables per call: four scenarios register these rows, and a shared table would be one config
-- object in four registries.
local function lightUp()
    return {
        anims = { { dict = ENTER, anim = "enter_back_rf", blendIn = 1.0 } },
        props = {
            { prop = "cigarette", at = 950,  attach = "Cigarette"       },
            { prop = "cigarette", at = 2000, attach = "Cigarette.Mouth" },
            { prop = "cigarette", at = 5000, attach = "Cigarette"       },
        },
        -- The only thing in here that is genuinely a side effect, so the only thing left in a hook.
        events = { { at = 0, run = function(ctx) API.consume("cig", ctx.args) end } },
        await  = 6000,
    }
end

-- Putting it out. Upstream each exit also hand-called
-- `StopAnimTask(ped, <this scenario's base>, "base", 1.0)` to kill the idle layer it was leaving.
-- That's the ENGINE's job now — cleanup stops every live row with its own blendOut (ADR-0013) —
-- so the line dies with the hook that held it.
--
-- `discard` NESTS INSIDE `detach`. It reads like a detail and it is the difference between the
-- cigarette being flicked away and the cigarette ceasing to exist in your fingers: the timeline
-- checks `row.discard` first, so a row carrying both takes the delete branch and the throw never
-- runs. The registry now refuses that spelling outright.
local function stubOut(blendIn)
    return {
        anims = { { dict = EXIT, anim = "exit_back", blendIn = blendIn or 1.2 } },
        props = {
            { prop = "cigarette", at = 200,  attach = "Cigarette" },
            { prop = "cigarette", at = 2800,
              detach = { velocity = -1.0, settle = 5000, discard = true } },
        },
        await = 4300,
    }
end

-- A transition that carries NO motion of its own — the change of posture IS the target idle blending
-- in over the top. Every fem cross-transition and every pipe transition is one of these upstream:
-- the pipe's name no animDict at all, and the fem ones name the target scenario's own `base` anim,
-- which is not a bridge, it's the destination.
--
-- This is the exact inverse of issue 12, so it is worth being loud about which is which: if the
-- transition is a MOTION (standing up, sitting down, taking the banjo off your back), the rows go on
-- the bridge, because Queue.transition skips the target's `enter` and nothing else will ever play
-- them. If it is a BLEND, the bridge is genuinely empty and the target's idle does the work — its
-- own anim row takes the body, and its `at = 0` prop row re-seats whatever is in your hand, which is
-- all these upstream transitions used their onTrigger for.
local function blendTo(scenario)
    return { role = "transition", to = scenario, anims = {}, await = false }
end

local function cigScenario(id, cfg)
    local enter = lightUp()
    local exit  = stubOut(cfg.exitBlend)

    local states = {
        enter = {
            role  = "enter",
            anims = enter.anims,
            props = enter.props,
            events = enter.events,
            await = enter.await,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = cfg.idle,
            -- Re-seat it in the hand on arrival: a fidget that moved the cigarette to two fingers
            -- or the mouth has to put it back, and the idle is where every fidget returns to. One
            -- row here replaces the `onTrigger` every upstream idle carried.
            props = { { prop = "cigarette", at = 0, attach = "Cigarette" } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = cfg.menu,
        },
        exit = {
            role  = "exit",
            anims = exit.anims,
            props = exit.props,
            await = exit.await or "auto",
        },
    }

    for stateId, st in pairs(cfg.states) do states[stateId] = st end

    da_anims.scenario(id, {
        name   = cfg.name,
        menu   = { cigarette = { key = cfg.key } },
        when   = cfg.when,
        props  = { cigarette = { propset = "Cigarette" } },
        states = states,
    })
end

-- ===================== ARMS DOWN =====================

cigScenario("smoke_masc_a", {
    name = "Arms Down",
    key  = "d",
    when = { hasAnyCig = true },
    idle = { { dict = MASC_A .. "@base", anim = "base", flag = Flag.MoveHighLoop,
               blendIn = 1.0, taskFilter = RIGHT_HAND } },
    menu = {
        { fidget = "two_fingers",  key = "f", label = "Two fingers"          },
        { fidget = "tap_cherry",   key = "t", label = "Tap Cherry"           },
        { fidget = "deep_inhale",  key = "d", label = "Draw Long"            },
        { fidget = "smokey_wave",  key = "w", label = "Smokey Wave"          },
        { fidget = "smoke_basic",  key = "q", label = "Smoke"                },
        { fidget = "look_right",   key = "r", label = "Look Right"           },
        { fidget = "to_slouch",    key = "a", label = "Transition to Slouch" },
        { fidget = "to_stern",     key = "s", label = "Transition to Stern"  },
    },
    states = {
        two_fingers = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = {
                { prop = "cigarette", at = 300,  attach = "Cigarette.TwoFingers" },
                { prop = "cigarette", at = 6300, attach = "Cigarette" },
            },
        },
        tap_cherry = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        deep_inhale = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = {
                { prop = "cigarette", at = 0,    attach = "Cigarette.TwoFingers" },
                { prop = "cigarette", at = 3800, attach = "Cigarette"            },
                { prop = "cigarette", at = 4200, attach = "Cigarette.Mouth"      },
                { prop = "cigarette", at = 6300, attach = "Cigarette.TwoFingers" },
            },
        },
        smokey_wave = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette.TwoFingers" } },
        },
        smoke_basic = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        look_right = {
            role  = "fidget",
            anims = { { dict = MASC_A .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },

        -- The cigarette is declared by BOTH scenarios, so the prop diff keeps it lit and in your
        -- hand across the move. Nobody authors that.
        to_slouch = {
            role  = "transition",
            to    = "smoke_masc_c",
            anims = { { dict = MASC_A .. "@trans", anim = "trans_a_c", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette" } },
        },
        to_stern = {
            role  = "transition",
            to    = "smoke_masc_d",
            anims = { { dict = MASC_A .. "@trans", anim = "trans_a_d", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette" } },
        },
    },
})

-- ===================== SLOUCH =====================

cigScenario("smoke_masc_c", {
    name = "Slouch",
    key  = "s",
    when = { hasAnyCig = true, has_matchbook = true },
    idle = { { dict = MASC_C .. "@base", anim = "base", flag = Flag.MoveHighLoop, blendIn = 1.0 } },
    menu = {
        { fidget = "smoke_tap",    key = "t", label = "Smoke and Tap"           },
        { fidget = "tap_cherry",   key = "v", label = "Tap Cherry"              },
        { fidget = "stretch_arm",  key = "w", label = "Stretch Arm"             },
        { fidget = "swat_fly",     key = "f", label = "Swat Fly"                },
        { fidget = "bug_neck",     key = "n", label = "Bug on Neck"             },
        { fidget = "smash_bug",    key = "q", label = "Smash Bug Neck"          },
        { fidget = "long_drag",    key = "e", label = "Long Drag"               },
        { fidget = "to_arms_down", key = "a", label = "Transition to Arms Down" },
        { fidget = "to_stern",     key = "d", label = "Transition to Stern"     },
    },
    states = {
        smoke_tap = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        tap_cherry = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        stretch_arm = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        swat_fly = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        bug_neck = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        smash_bug = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_c", anim = "idle_g", flag = Flag.MoveHigh } },
        },
        long_drag = {
            role  = "fidget",
            anims = { { dict = MASC_C .. "@idle_c", anim = "idle_h", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },

        to_arms_down = {
            role  = "transition",
            to    = "smoke_masc_a",
            anims = { { dict = MASC_C .. "@trans", anim = "trans_c_a", flag = Flag.MoveHigh } },
            props = { { prop = "cigarette", at = 1000, attach = "Cigarette.TwoFingers" } },
        },
        to_stern = {
            role  = "transition",
            to    = "smoke_masc_d",
            anims = { { dict = MASC_C .. "@trans", anim = "trans_c_d", flag = Flag.MoveHigh } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette" } },
        },
    },
})

-- ===================== STERN =====================

cigScenario("smoke_masc_d", {
    name = "Stern",
    key  = "t",
    when = { hasAnyCig = true, has_matchbook = true },
    idle = { { dict = MASC_D .. "@base", anim = "base", flag = Flag.MoveHighLoop,
               blendIn = 1.0, taskFilter = RIGHT_ARM } },
    menu = {
        { fidget = "distracted",   key = "d", label = "Distracted"              },
        { fidget = "spit",         key = "s", label = "Spit"                    },
        { fidget = "bored_look",   key = "q", label = "Bored Look Left"         },
        { fidget = "cover_mouth",  key = "m", label = "Cover Mouth"             },
        { fidget = "long_drag",    key = "v", label = "Long Drag"               },
        { fidget = "cough",        key = "g", label = "Cough"                   },
        { fidget = "scowl",        key = "f", label = "Scowl"                   },
        { fidget = "wipe_shirt",   key = "w", label = "Wipe Shirt"              },
        { fidget = "to_arms_down", key = "a", label = "Transition to Arms Down" },
        { fidget = "to_slouch",    key = "t", label = "Transition to Slouch"    },
    },
    states = {
        distracted = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        spit = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh } },
        },
        bored_look = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        cover_mouth = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh } },
        },
        long_drag = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        cough = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        scowl = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_c", anim = "idle_g", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        wipe_shirt = {
            role  = "fidget",
            anims = { { dict = MASC_D .. "@idle_c", anim = "idle_h", flag = Flag.MoveHigh } },
        },

        to_arms_down = {
            role  = "transition",
            to    = "smoke_masc_a",
            anims = { { dict = MASC_D .. "@trans", anim = "d_trans_a", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        to_slouch = {
            role  = "transition",
            to    = "smoke_masc_c",
            anims = { { dict = MASC_D .. "@trans", anim = "d_trans_c", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
            props = {
                { prop = "cigarette", at = 1000, attach = "Cigarette.Mouth" },
                { prop = "cigarette", at = 3350, attach = "Cigarette"       },
            },
        },
    },
})

-- ===================== NERVOUS =====================
--
-- Standalone: upstream gave it no transitions in or out of the other three, and it keeps none.

cigScenario("smoke_masc_b", {
    name = "Nervous",
    key  = "n",
    when = { hasAnyCig = true },
    idle = { { dict = MASC_B .. "@base", anim = "base", flag = Flag.MoveHighLoop, blendIn = 1.0 } },
    menu = {
        { fidget = "quick_drag",   key = "n", label = "Quick Drag"        },
        { fidget = "drag_tap",     key = "l", label = "Drag, Tap, Wobble" },
        { fidget = "feet",         key = "f", label = "Nervous Feet"      },
        { fidget = "look_around",  key = "r", label = "Look Around"       },
        { fidget = "look_lr",      key = "q", label = "Look Left Right"   },
        { fidget = "wobble",       key = "w", label = "Wobble"            },
        { fidget = "check_shoe",   key = "s", label = "Check Shoe"        },
        { fidget = "look_left_tap", key = "t", label = "Look Left Tap"    },
    },
    states = {
        quick_drag = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh } },
        },
        look_around = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh } },
        },
        look_lr = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh } },
        },
        wobble = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh } },
        },
        check_shoe = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_b", anim = "idle_e" } },
        },
        look_left_tap = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        drag_tap = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_c", anim = "idle_g", flag = Flag.MoveHigh,
                        blendOut = 0.15 } },
        },
        -- The one fidget upstream gave an explicit duration and blend pair. `await` is the queue's
        -- block; the anim runs to its own end.
        feet = {
            role  = "fidget",
            anims = { { dict = MASC_B .. "@idle_c", anim = "idle_h",
                        blendIn = 2.0, blendOut = 0.3 } },
            await = 6500,
        },
    },
})

-- ===================== LEAN BACK AND SMOKE =====================
--
-- The richest enter in the file: TWO props. You strike a match, light the cigarette off it, and
-- throw the match away — and the match is a scenario-scoped prop that is discarded halfway through
-- the enter, which upstream needed a `Prop.Detach` with a completion callback inside a sleeping
-- hook to express. Here it's a row.
--
-- It lives in two folders (`cigarette` and `lean_back`) because it genuinely is both.

da_anims.scenario("lean_smoke_a", {
    name  = "Lean Back Smoke",
    menu  = { cigarette = { key = "q" }, lean_back = { key = "s" } },
    when  = { hasAnyCig = true, has_matchbook = true },
    props = {
        cigarette  = { propset = "Cigarette"  },
        matchstick = { propset = "Matchstick" },
    },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = LEAN .. "@trans", anim = "a_trans_smoking_a", blendIn = 1.0 } },
            props = {
                { prop = "matchstick", at = 3000, attach = "Matchstick"            },
                { prop = "cigarette",  at = 3200, attach = "Cigarette.LeftHand"    },
                { prop = "cigarette",  at = 4500, attach = "Cigarette.Mouth"       },
                -- The match, thrown away. 3000+200+1300+3900.
                { prop = "matchstick", at = 8400,
                  detach = { velocity = -1.0, settle = 3000, discard = true } },
                { prop = "cigarette",  at = 10600, attach = "Cigarette"            },
                { prop = "cigarette",  at = 11400, attach = "Cigarette.TwoFingers" },
            },
            events = { { at = 0, run = function(ctx) API.consume("cig", ctx.args) end } },
            next   = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = LEAN_SMK .. "@base", anim = "base", flag = Flag.Loop } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette.TwoFingers" } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "drag",  key = "d", label = "Drag"       },
                { fidget = "flick", key = "f", label = "Flick Ash"  },
            },
        },

        drag = {
            role  = "fidget",
            anims = { { dict = LEAN_SMK .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },
        flick = {
            role  = "fidget",
            anims = { { dict = LEAN_SMK .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh,
                        taskFilter = RIGHT_ARM } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = LEAN_SMK .. "@trans", anim = "smoking_a_trans_a" } },
            props = {
                { prop = "cigarette", at = 0,    attach = "Cigarette.LeanExit" },
                { prop = "cigarette", at = 5900,
                  detach = { velocity = -1.0, settle = 5000, discard = true } },
            },
            await = "auto",
        },
    },
})

-- ===================== THE FEM CIGARETTE POSTURES =====================
--
-- Three stances that transition freely between each other, the same shape as the masc four: one
-- cigarette, identical enter and exit (so `cigScenario` builds them), differing only in the idle
-- they park on and the fidgets they offer.
--
-- Upstream did NOT gate these on sex, and neither do they here. The cigars below ARE sex-gated,
-- because there the ANIM DICTS are different (male@unarmed@upper vs female@unarmed@upper) and one
-- ped can only play one of them. These share every dict with nothing but the pose to tell them
-- apart, so gating them would be inventing a rule upstream never had.
--
-- The cross-transitions a->c, b->c, c->a and c->b are BLENDS (see `blendTo`): upstream gave them
-- the target's own `base` anim, which is the destination pose, not a motion between poses. a->b and
-- b->a are real trans anims and keep their bridge.
--
-- The only departure from upstream: it keyed the cross-transitions on the digits 1/2/3, which sit
-- oddly in a letter-driven trie. They're letters here; nothing else moved.

local FEM_A = "amb_rest@world_human_smoking@female_a"
local FEM_B = "amb_rest@world_human_smoking@female_b"
local FEM_C = "amb_rest@world_human_smoking@female_c"

-- ===================== SASSY =====================

cigScenario("smoke_fem_a", {
    name      = "Sassy",
    key       = "y",
    when      = { hasAnyCig = true, has_matchbook = true },
    exitBlend = 1.0,
    idle = { { dict = FEM_A .. "@base", anim = "base", flag = Flag.MoveHighLoop, blendIn = 1.0 } },
    menu = {
        { fidget = "thinking",    key = "e", label = "Thinking"               },
        { fidget = "smoke",       key = "w", label = "Smoke"                  },
        { fidget = "glance_left", key = "q", label = "Glance Left"            },
        { fidget = "absent",      key = "a", label = "Absentminded"           },
        { fidget = "sway",        key = "s", label = "Sway"                   },
        { fidget = "look_at_cig", key = "f", label = "Look at Cig"            },
        { fidget = "dismissive",  key = "z", label = "Dismissive"             },
        { fidget = "to_aloof",    key = "b", label = "Transition to Aloof"    },
        { fidget = "to_focused",  key = "c", label = "Transition to Focused"  },
    },
    states = {
        thinking = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh } },
        },
        smoke = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh } },
        },
        glance_left = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh } },
        },
        absent = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh } },
        },
        sway = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh } },
        },
        look_at_cig = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        dismissive = {
            role  = "fidget",
            anims = { { dict = FEM_A .. "@idle_c", anim = "idle_h", flag = Flag.MoveHigh } },
        },

        -- A real trans anim, so the rows go on the bridge. The cigarette moves to the sassy grip for
        -- the crossing; the target's idle re-seats it on arrival.
        to_aloof = {
            role  = "transition",
            to    = "smoke_fem_b",
            anims = { { dict = FEM_A .. "@trans", anim = "a_trans_b", flag = Flag.MoveHigh } },
            props = { { prop = "cigarette", at = 0, attach = "Cigarette.SassyRightHand" } },
        },
        to_focused = blendTo("smoke_fem_c"),
    },
})

-- ===================== ALOOF =====================

cigScenario("smoke_fem_b", {
    name      = "Aloof",
    key       = "a",
    when      = { hasAnyCig = true },
    exitBlend = 1.0,
    idle = { { dict = FEM_B .. "@base", anim = "base", flag = Flag.MoveHighLoop, blendIn = 1.0 } },
    menu = {
        { fidget = "sway",          key = "s", label = "Sway"                  },
        { fidget = "smoke",         key = "w", label = "Smoke"                 },
        { fidget = "sway_smoke",    key = "a", label = "Sway and Smoke"        },
        { fidget = "smoke_sway",    key = "d", label = "Smoke and Sway"        },
        { fidget = "tap_cherry",    key = "t", label = "Tap Cherry"            },
        { fidget = "tap_cherry_lo", key = "p", label = "Tap Cherry Low"        },
        { fidget = "wipe_hip",      key = "z", label = "Wipe Hip"              },
        { fidget = "look_right",    key = "e", label = "Look Right"            },
        { fidget = "to_sassy",      key = "q", label = "Transition to Sass"    },
        { fidget = "to_focused",    key = "c", label = "Transition to Focused" },
    },
    states = {
        sway = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh } },
        },
        smoke = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh } },
        },
        sway_smoke = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh } },
        },
        smoke_sway = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh } },
        },
        tap_cherry = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh } },
        },
        tap_cherry_lo = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        wipe_hip = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_c", anim = "idle_g", flag = Flag.MoveHigh } },
        },
        look_right = {
            role  = "fidget",
            anims = { { dict = FEM_B .. "@idle_c", anim = "idle_h", flag = Flag.MoveHigh } },
        },

        to_sassy = {
            role  = "transition",
            to    = "smoke_fem_a",
            anims = { { dict = FEM_B .. "@trans", anim = "b_trans_a", flag = Flag.MoveHigh } },
            props = { { prop = "cigarette", at = 200, attach = "Cigarette" } },
        },
        to_focused = blendTo("smoke_fem_c"),
    },
})

-- ===================== FOCUSED =====================
--
-- No trans anims exist out of this one at all — upstream reached both of its exits by naming the
-- target's base anim. So both of its transitions are blends, and it is the clearest case in the file
-- that an empty bridge is sometimes the honest translation.

cigScenario("smoke_fem_c", {
    name      = "Focused",
    key       = "f",
    when      = { hasAnyCig = true },
    exitBlend = 1.0,
    idle = { { dict = FEM_C .. "@base", anim = "base", flag = Flag.MoveHighLoop, blendIn = 1.2 } },
    menu = {
        { fidget = "fan_hand",     key = "f", label = "Fan With Hand"       },
        { fidget = "scowl",        key = "s", label = "Scowl"               },
        { fidget = "look_nails",   key = "e", label = "Look at Nails"       },
        { fidget = "twirl_hair",   key = "t", label = "Twirl Hair"          },
        { fidget = "long_drag",    key = "d", label = "Long Drag"           },
        { fidget = "short_drag",   key = "q", label = "Short Drag"          },
        { fidget = "frustrated",   key = "a", label = "Frustrated"          },
        { fidget = "smoke",        key = "w", label = "Smoke"               },
        { fidget = "to_sassy",     key = "z", label = "Transition to Sassy" },
        { fidget = "to_aloof",     key = "b", label = "Transition to Aloof" },
    },
    states = {
        fan_hand = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh } },
        },
        scowl = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh } },
        },
        look_nails = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh } },
        },
        twirl_hair = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_b", anim = "idle_d", flag = Flag.MoveHigh } },
        },
        long_drag = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_b", anim = "idle_e", flag = Flag.MoveHigh } },
        },
        short_drag = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_b", anim = "idle_f", flag = Flag.MoveHigh } },
        },
        frustrated = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_c", anim = "idle_g", flag = Flag.MoveHigh } },
        },
        smoke = {
            role  = "fidget",
            anims = { { dict = FEM_C .. "@idle_c", anim = "idle_h", flag = Flag.MoveHigh } },
        },

        to_sassy = blendTo("smoke_fem_a"),
        to_aloof = blendTo("smoke_fem_b"),
    },
})

-- ===================== CIGARS =====================
--
-- Sex-gated, and here that IS the right call: the two scenarios are the SAME timeline against two
-- different dicts (male@unarmed@upper / female@unarmed@upper), so exactly one of them can ever apply
-- to a given ped. They share the key "s" in the `cigar` folder for that reason — mutually exclusive
-- `when`s, one visible option.
--
-- Every row lives in the one dict, so it goes on the SCENARIO (`dict = ...`) and no row repeats it.
--
-- The exit is upstream's two states — `action_alt2` (a last long drag) then `outro` (the toss) — as
-- ONE timeline with two anim rows. Upstream needed a second state because `next` was the only way it
-- could schedule anything; here 2000ms is just an offset.

local CIGAR_ARM  = "headneckandrightarm_filter"
local CIGAR_IDLE = "rightarm_nospine_filter"

local function cigarScenario(id, cfg)
    da_anims.scenario(id, {
        name  = cfg.name,
        menu  = { cigar = { key = "s" } },
        when  = cfg.when,
        dict  = cfg.dict,
        props = { cigar = { propset = "Cigar" } },

        states = {
            enter = {
                role  = "enter",
                anims = { { anim = "intro", flag = Flag.Move, blendIn = 1.0 } },
                props = {
                    { prop = "cigar", at = 0,    attach = "Cigar.Hand"  },
                    { prop = "cigar", at = 1000, attach = "Cigar.Mouth" },
                    { prop = "cigar", at = 3600, attach = "Cigar.Hand"  },
                },
                events = { { at = 0, run = function(ctx) API.consume("cigar", ctx.args) end } },
                -- No `await`: upstream gave the enter no duration either, so the queue blocks until
                -- the intro anim actually ends rather than on a number somebody guessed.
                next  = "idle",
            },

            idle = {
                role  = "idle",
                anims = { { anim = "loop", flag = Flag.MoveHighLoop, taskFilter = CIGAR_IDLE } },
                props = { { prop = "cigar", at = 0, attach = "Cigar.Hand" } },
                guard = { canRun = false, canJump = false, canClimb = false },
                menu  = {
                    { fidget = "blow_smoke", key = "w", label = "Blow Smoke Up"        },
                    { fidget = "inspect",    key = "d", label = "Smoke Inspect Cigar"  },
                    { fidget = "long_drag",  key = "q", label = "Long Drag Tap Cherry" },
                },
            },

            blow_smoke = {
                role  = "fidget",
                anims = { { anim = "action", flag = Flag.MoveHigh, taskFilter = CIGAR_ARM } },
            },
            inspect = {
                role  = "fidget",
                anims = { { anim = "action_alt1", flag = Flag.MoveHigh, taskFilter = CIGAR_ARM } },
            },
            long_drag = {
                role  = "fidget",
                anims = { { anim = "action_alt2", flag = Flag.MoveHigh, taskFilter = CIGAR_ARM } },
            },

            exit = {
                role  = "exit",
                anims = {
                    { at = 0,    anim = "action_alt2", flag = Flag.MoveHigh, taskFilter = CIGAR_ARM },
                    { at = 2000, anim = "outro", flag = Flag.MoveHigh, taskFilter = CIGAR_ARM,
                      blendIn = 1.0 },
                },
                -- The toss: away from the body and off to the right. 2000 + 1650, upstream's offsets.
                props = {
                    { prop = "cigar", at = 3650, detach = { velocity = -3.0, angle = 273,
                                                            distance = 2.0, settle = 5000,
                                                            discard = true } },
                },
                -- Past the last row on purpose. `await` ending the run KILLS the driver thread, so an
                -- exit that finishes before its own toss row never throws anything — it just deletes
                -- the cigar out of your hand. Upstream's 3500 (2000 + 1500) did exactly that.
                await = "auto",
            },
        },
    })
end

cigarScenario("smoke_cigar_masc", {
    name = "Standing",
    dict = "script_mp@emotes@smoke_cigar@male@unarmed@upper",
    when = { isMale = true,  has_cigar = true, has_matchbook = true },
})

cigarScenario("smoke_cigar_fem", {
    name = "Standing",
    dict = "script_mp@emotes@smoke_cigar@female@unarmed@upper",
    when = { isMale = false, has_cigar = true, has_matchbook = true },
})

-- ===================== THE PIPE =====================
--
-- Three stances — arm at side, hand behind back, arms crossed — that all share one enter, one exit
-- and one set of three fidgets. What differs is the base pose you park in and how softly you blend
-- between them.
--
-- ALL SIX of its transitions are blends. Upstream's `trans_h`, `trans_e` and `trans_b` name no
-- animDict at all: there is no anim for moving your free hand behind your back while smoking, so the
-- posture change simply IS the next base loop easing in. `blendTo` is the honest spelling of that.
--
-- The idle re-seats the pipe at `at = 0`, which is why the fidgets that move it (Puff, Think) never
-- have to put it back — and why the six upstream transitions, whose onTrigger did nothing but
-- re-attach HandIdle, need no rows at all.
--
-- ONE THING DID NOT SURVIVE THE TRANSLATION, and it's worth knowing before someone watches this and
-- calls it a bug. Upstream set `nextBlendInSpeed` per transition, so how hard the target idle blended
-- in depended on WHERE YOU CAME FROM: into `smoke_pipe_h` that was 0.75 from a cold enter, 0.8 from
-- `smoke_pipe`, 0.5 from `smoke_pipe_e`. Here the idle declares ONE `blendIn` and every path in gets
-- it (0.75) — which is the cold-enter value, so what's missing is only the two transition edges.
--
-- The ENGINE can express this again: `nextBlendIn` on the state you're LEAVING overrides the arrival
-- blend of the state you're entering, for that one handoff (see run_cl_ctl's Run.activate). Restoring
-- these would be `nextBlendIn = 0.8` on smoke_pipe's `to_behind_back` and `0.5` on
-- smoke_pipe_e's — the numbers are upstream's, in plugin/smoking/lib/smoking_cl.lua. Left as-is until
-- someone watches the three poses side by side and decides the 0.5–0.8 spread reads.

local PIPE_TRANS = "amb_wander@code_human_smoking_wander@male_b@trans"
local PIPE_IDLE  = "amb_rest@world_human_smoking@male_b"
local PIPE_ARM   = "headneckandrightarm_filter"
local PIPE_HAND  = "rightarm_nospine_filter"

-- Fresh tables per call — three scenarios register these, and a shared table would be one config
-- object in three registries.
local function pipeFidgets(blend)
    return {
        puff = {
            role  = "fidget",
            anims = { { dict = PIPE_IDLE .. "@idle_a", anim = "idle_a", flag = Flag.MoveHigh,
                        blendIn = blend.puff, blendOut = blend.out, taskFilter = PIPE_ARM } },
            props = { { prop = "pipe", at = 0, attach = "Pipe.Puff" } },
        },
        think = {
            role  = "fidget",
            anims = { { dict = PIPE_IDLE .. "@idle_a", anim = "idle_b", flag = Flag.MoveHigh,
                        blendIn = blend.think, blendOut = blend.out } },
            props = { { prop = "pipe", at = 0, attach = "Pipe.Think" } },
        },
        tamp = {
            role  = "fidget",
            anims = { { dict = PIPE_IDLE .. "@idle_a", anim = "idle_c", flag = Flag.MoveHigh,
                        blendIn = blend.tamp, blendOut = blend.out } },
        },
    }
end

-- Fresh tables again, for the same reason: three scenarios put these three entries in their idle's
-- menu, and one shared entry table would be one config object living in three registries.
local function pipeMenu(extra)
    local menu = {
        { fidget = "puff",  key = "s", label = "Smoke"           },
        { fidget = "think", key = "q", label = "Think and Smoke" },
        { fidget = "tamp",  key = "t", label = "Tamp Tobacco"    },
    }
    for _, opt in ipairs(extra) do menu[#menu + 1] = opt end
    return menu
end

local function pipeScenario(id, cfg)
    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = PIPE_TRANS, anim = "nopipe_trans_pipe",
                        flag = cfg.enterFlag, blendIn = cfg.enterBlend } },
            props = { { prop = "pipe", at = 0, attach = "Pipe.HandIdle" } },
            events = { { at = 0, run = function(ctx) API.consume("pipetobac", ctx.args) end } },
            await = cfg.enterAwait,
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { cfg.idle },
            props = { { prop = "pipe", at = 0, attach = "Pipe.HandIdle" } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = cfg.menu,
        },

        exit = {
            role  = "exit",
            anims = { { dict = PIPE_TRANS, anim = "pipe_trans_nopipe",
                        flag = Flag.MoveHigh, blendIn = 1.0 } },
            -- Put down, not thrown: upstream called Prop.Detach with no data at all, which dropped
            -- it where it stood and deleted it once it stopped moving.
            props = { { prop = "pipe", at = 5900, detach = { discard = true } } },
            await = "auto",
        },
    }

    for stateId, st in pairs(pipeFidgets(cfg.blend)) do states[stateId] = st end
    for stateId, st in pairs(cfg.states) do states[stateId] = st end

    da_anims.scenario(id, {
        name   = cfg.name,
        menu   = { pipe = { key = cfg.key } },
        when   = cfg.when,
        props  = { pipe = { propset = "Pipe" } },
        states = states,
    })
end

-- ===================== ARM AT SIDE =====================
--
-- The only one of the three that upstream also gated on a matchbook — you strike a match to light
-- it, and the other two are poses you move INTO once it's already lit. Kept as found.

pipeScenario("smoke_pipe", {
    name       = "Arm at Side",
    key        = "a",
    when       = { has_pipe = true, hasPipeTobacco = true, has_matchbook = true },
    enterFlag  = Flag.Move,
    enterBlend = 1.0,
    enterAwait = 7500,
    blend      = { puff = 1.5, think = 1.0 },
    idle = { dict = PIPE_IDLE .. "@base", anim = "base", flag = Flag.MoveHighLoop,
             taskFilter = PIPE_HAND },
    menu = pipeMenu({
        { fidget = "to_behind_back", key = "b", label = "Put Hand Behind Back" },
        { fidget = "to_crossed",     key = "c", label = "Cross Arm"            },
    }),
    states = {
        to_behind_back = blendTo("smoke_pipe_h"),
        to_crossed     = blendTo("smoke_pipe_e"),
    },
})

-- ===================== HAND BEHIND BACK =====================

pipeScenario("smoke_pipe_h", {
    name       = "Hand Behind Back",
    key        = "b",
    when       = { has_pipe = true, hasPipeTobacco = true },
    enterFlag  = Flag.MoveHigh,
    enterBlend = 0.5,
    enterAwait = 6500,
    blend      = { puff = 0.5, think = 0.5, tamp = 0.5, out = 0.5 },
    idle = { dict = "amb_rest@world_human_smoking@pipe@proper@male_d@wip_base", anim = "wip_base",
             flag = Flag.MoveHighLoop, blendIn = 0.75, blendOut = 0.5 },
    menu = pipeMenu({
        { fidget = "to_arm_at_side", key = "a", label = "Put Arm at Side" },
        { fidget = "to_crossed",     key = "c", label = "Cross Arm"       },
    }),
    states = {
        to_arm_at_side = blendTo("smoke_pipe"),
        to_crossed     = blendTo("smoke_pipe_e"),
    },
})

-- ===================== CROSSED ARM =====================

pipeScenario("smoke_pipe_e", {
    name       = "Crossed Arm",
    key        = "x",
    when       = { has_pipe = true, hasPipeTobacco = true },
    enterFlag  = Flag.MoveHigh,
    enterBlend = 0.5,
    enterAwait = 7500,
    blend      = { puff = 0.5, think = 0.5, tamp = 0.5, out = 0.5 },
    idle = { dict = "amb_rest@world_human_smoking@pipe@proper@male_c@wip_base", anim = "wip_base",
             flag = Flag.MoveHighLoop, blendIn = 0.75, blendOut = 0.5 },
    menu = pipeMenu({
        { fidget = "to_behind_back",  key = "b", label = "Put Hand Behind Back" },
        { fidget = "to_arm_at_side",  key = "a", label = "Put Arm at Side"      },
    }),
    states = {
        to_behind_back = blendTo("smoke_pipe_h"),
        to_arm_at_side = blendTo("smoke_pipe"),
    },
})
