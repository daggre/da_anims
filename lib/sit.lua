-- Sitting scenarios. Tier 2 of the port (issue 10).
--
-- Three shapes in here:
--   * plain ground sits (no props, no hooks — tier-1 material that happens to live in this file)
--   * a transition PAIR (`legoutkneeup` <-> `figurefour`), each declaring its edge to the other
--   * `sit_read_news`, a full prop timeline: the paper appears, animates on its own track through
--     every fidget, and is put away on the way out
--
-- Upstream, the two book-reading sits (`sit_read_legs_right`, `sit_read_legs_crossed`) play the
-- `_withprop` anims but declare NO prop at all and carry no tag — so they're mimed, in a menu
-- nobody can open. They're ported with the book they were always missing, under `sit`.

Propset.Book = {
    objectHash = `p_book02x`,
    bone       = "PH_L_Hand",
    fadeIn     = true,
}

-- ===================== ground sits =====================

da_anims.scenario("world_human_sit_ground_legoutkneeup", {
    name = "Knee Up",
    menu = { sit = { key = "k" } },
    dict = "amb_rest_sit@world_human_sit_ground@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a",       key = "g", label = "Glance Up"              },
                { fidget = "a_b",       key = "f", label = "Look Forward"           },
                { fidget = "a_c",       key = "a", label = "Adjust Arm"             },
                { fidget = "a_e",       key = "e", label = "Look at Fingernails"    },
                { fidget = "a_f",       key = "s", label = "Look Right Spit Left"   },
                { fidget = "a_g",       key = "h", label = "Look at Hand"           },
                { fidget = "a_h",       key = "q", label = "Scratch Neck"           },
                { fidget = "a_i",       key = "b", label = "Lean Back Adjust"       },
                { fidget = "a_j",       key = "w", label = "Wipe Hands"             },
                { fidget = "a_l",       key = "d", label = "Lean Back Twist Adjust" },
                { fidget = "trans_a_c", key = "4", label = "Transition to Figure Four" },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        a_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },
        a_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } } },

        trans_a_c = {
            role  = "transition",
            to    = "world_human_sit_ground_figurefour",
            anims = { { dict = "@trans", anim = "a_trans_c" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", blendIn = 1.0 } },
            await = "auto",
        },
    },
})

da_anims.scenario("world_human_sit_ground_figurefour", {
    name = "Figure Four",
    menu = { sit = { key = "4" } },
    dict = "amb_rest_sit@world_human_sit_ground@male_c",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "c_a",       key = "g", label = "Glance Up"                },
                { fidget = "c_b",       key = "q", label = "Look Left"                },
                { fidget = "c_c",       key = "f", label = "Warm Hands Forward"       },
                { fidget = "c_d",       key = "a", label = "Adjust"                   },
                { fidget = "c_e",       key = "b", label = "Brush Off Thigh"          },
                { fidget = "c_f",       key = "r", label = "Lean Right"               },
                { fidget = "c_g",       key = "t", label = "Scratch Thigh"            },
                { fidget = "c_h",       key = "n", label = "Wipe Nose"                },
                { fidget = "c_i",       key = "e", label = "Wipe Eyes"                },
                { fidget = "c_j",       key = "z", label = "Adjust and Stretch"       },
                { fidget = "c_k",       key = "w", label = "Wipe Hands"               },
                { fidget = "c_l",       key = "s", label = "Look Right Scratch Cheek" },
                { fidget = "trans_c_a", key = "1", label = "Transition to Knee Up"    },
            },
        },
        c_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        c_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        c_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        c_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        c_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        c_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        c_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        c_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        c_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        c_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        c_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },
        c_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } } },

        trans_c_a = {
            role  = "transition",
            to    = "world_human_sit_ground_legoutkneeup",
            anims = { { dict = "@trans", anim = "c_trans_a" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", blendIn = 1.0 } },
            await = "auto",
        },
    },
})

-- The odd one out: its enter/exit are male_c's, but the idle and every fidget live in male_b's dict.
-- Upstream had it that way, and the pose it lands in is male_b's cross-legged sit — so the rows say
-- so, absolutely, instead of the scenario dict.
da_anims.scenario("world_human_sit_ground_crisscross", {
    name = "Cross Legs",
    menu = { sit = { key = "x" } },
    dict = "amb_rest_sit@world_human_sit_ground@male_b",
    states = {
        enter = {
            role = "enter",
            next = "idle",
            nextBlendIn = 0.5,
            await = 3700,
            anims = {
                {
                    dict = "amb_rest_sit@world_human_sit_ground@male_c@stand_enter",
                    anim = "enter_back_rf",
                    blendIn = 2,
                    blendOut = 0.5,
                },
            },
        },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            menu = {
                { fidget = "b_a", key = "1", label = "Cover Mouth" },
                { fidget = "b_b", key = "2", label = "Hand Near Face" },
                { fidget = "b_c", key = "3", label = "Swat Fly" },
                { fidget = "b_d", key = "4", label = "Swat Bug Thigh" },
                { fidget = "b_e", key = "5", label = "Rest Hand Face" },
                { fidget = "b_f", key = "f", label = "Adjust" },
                { fidget = "b_g", key = "g", label = "Slight Adjust" },
                { fidget = "b_h", key = "h", label = "Itch Right Cheek" },
            },
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
        },
        b_a = { role = "fidget", await = 7100, anims = { { dict = "@idle_a", anim = "idle_a" } } },
        b_b = { role = "fidget", await = 6000, anims = { { dict = "@idle_a", anim = "idle_b" } } },
        b_c = { role = "fidget", await = 14500, anims = { { dict = "@idle_a", anim = "idle_c" } } },
        b_d = { role = "fidget", await = 9900, anims = { { dict = "@idle_b", anim = "idle_d" } } },
        b_e = { role = "fidget", await = 13000, anims = { { dict = "@idle_b", anim = "idle_e" } } },
        b_f = { role = "fidget", await = 7400, anims = { { dict = "@idle_b", anim = "idle_f" } } },
        b_g = { role = "fidget", await = 2850, anims = { { dict = "@idle_c", anim = "idle_g" } } },
        b_h = { role = "fidget", await = 6900, anims = { { dict = "@idle_c", anim = "idle_h" } } },
        exit = {
            role = "exit",
            await = "auto",
            anims = {
                {
                    dict = "amb_rest_sit@world_human_sit_ground@male_c@stand_exit",
                    anim = "exit_front",
                    blendIn = 0.5,
                },
            },
        },
    },
})

da_anims.scenario("sit_hopeless", {
    name = "Hopeless",
    menu = { sit = { key = "h" } },
    dict = "amb_rest_sit@world_human_depressed_sit_ground@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@enter", anim = "enter", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "b", label = "Pinch Brow"        },
                { fidget = "a_b", key = "a", label = "Toss Away"         },
                { fidget = "a_c", key = "f", label = "Bury Face In Arm"  },
                { fidget = "a_d", key = "t", label = "Throw Rock"        },
                { fidget = "a_e", key = "q", label = "Look Left"         },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@exit", anim = "exit" } },
            await = "auto",
        },
    },
})

da_anims.scenario("sit_angry", {
    name = "Angry",
    menu = { sit = { key = "a" } },
    dict = "amb_rest_sit@world_human_depressed_sit_ground@male_b",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@enter", anim = "enter", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "s", label = "Swat"                 },
                { fidget = "a_b", key = "d", label = "Pound Dirt"           },
                { fidget = "a_c", key = "f", label = "Kick Frustrated"      },
                { fidget = "a_d", key = "q", label = "Shake Head, Look Up"  },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@exit", anim = "exit" } },
            await = "auto",
        },
    },
})

da_anims.scenario("sit_exhausted", {
    name = "Exhausted",
    menu = { sit = { key = "e" } },
    dict = "amb_rest_sit@world_human_sit_back@exhausted@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_front_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "1", label = "Move Head Side to Side" },
                { fidget = "a_b", key = "2", label = "Breath Deeply"          },
                { fidget = "a_c", key = "3", label = "Scratch Cheek"          },
                { fidget = "a_d", key = "4", label = "Scratch Neck"           },
                { fidget = "a_e", key = "q", label = "Spit Right"             },
                { fidget = "a_f", key = "w", label = "Rub Eyes"               },
                { fidget = "a_g", key = "e", label = "Scratch Chin"           },
                { fidget = "a_h", key = "r", label = "Rub Chin"               },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- Four poses with no fidgets at all: enter, sit, exit. With the dict hoisted they're nine lines.
local function plainSit(id, name, key, dict, enterAnim, exitAwait)
    da_anims.scenario(id, {
        name = name,
        menu = { sit = { key = key } },
        dict = dict,
        states = {
            enter = {
                role  = "enter",
                anims = { { dict = "@stand_enter", anim = enterAnim, blendIn = 1.0 } },
                next  = "idle",
            },
            idle = {
                role  = "idle",
                anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
                guard = { canRun = false, canJump = false, canClimb = false },
            },
            exit = {
                role  = "exit",
                anims = { { dict = "@stand_exit", anim = "exit_front" } },
                await = exitAwait or "auto",
            },
        },
    })
end

plainSit("sit_legs_straight", "Legs Straight", "w",
         "amb_generic@world_human_generic_sit_ground@legs_down@female_a", "enter_back_rf")
plainSit("sit_legs_bent_front", "Legs Bent Front", "s",
         "amb_generic@world_human_generic_sit_ground@legs_up@female_a", "enter_back_rf")
plainSit("sit_right_leg_under", "Right Leg Under", "r",
         "amb_generic@world_human_generic_sit_ground@lf_fwd@male_a", "enter_back_rf")
plainSit("sit_left_leg_under", "Left Leg Under", "q",
         "amb_generic@world_human_generic_sit_ground@rf_fwd@male_a", "enter_front_rf")

da_anims.scenario("sit_crate_clean_boots", {
    name = "Clean Boots",
    menu = { sit = { key = "d" } },
    dict = "amb_rest_sit@prop_human_seat_crate@clean_boots@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_front_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "s", label = "Examine Sole"   },
                { fidget = "a_b", key = "t", label = "Examine Toe"    },
                { fidget = "a_c", key = "f", label = "Wipe Forehead"  },
                { fidget = "a_d", key = "w", label = "Whip Rag"       },
                { fidget = "a_e", key = "r", label = "Spit On Rag"    },
                { fidget = "a_f", key = "h", label = "Hold Foot"      },
                { fidget = "a_g", key = "d", label = "Dust Off"       },
                { fidget = "a_h", key = "b", label = "Brush Off"      },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("kneel_attend_injured", {
    name = "Tend to Body",
    menu = { squat = { key = "b" } },
    dict = "script_story@ntv3@ig@ig12_nativewapitireaction_p2",

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "enter_native_female", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "loop_native_female", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
        },
        exit = {
            role  = "exit",
            anims = { { anim = "exit_native_female" } },
            await = "auto",
        },
    },
})

-- ===================== reading (prop timelines) =====================

-- The two book sits. Upstream plays the `_withprop` enter with no prop in sight — the book row here
-- is the fix, not an embellishment.
local function readBook(id, name, key, dict, exitDict)
    local fidgets = { "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l" }
    local keys    = { "1", "2", "3", "4", "q", "w", "e", "r", "t", "y", "u", "i" }
    local idleOf  = { a = "a", b = "a", c = "a", d = "b", e = "b", f = "b",
                      g = "c", h = "c", i = "c", j = "d", k = "d", l = "d" }

    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_back_rf", blendIn = 1.0 } },
            props = { { prop = "book", at = 1000, attach = "Book" } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {},
        },
        exit = {
            role  = "exit",
            anims = { { dict = exitDict, anim = "exit_front" } },
            props = { { prop = "book", at = 1500, discard = true } },
            await = "auto",
        },
    }

    for i, letter in ipairs(fidgets) do
        local stateId = "a_" .. letter
        states[stateId] = {
            role  = "fidget",
            anims = { { dict = "@idle_" .. idleOf[letter], anim = "idle_" .. letter } },
        }
        -- Upstream never named these, so neither do we — the id is the label.
        states.idle.menu[i] = { fidget = stateId, key = keys[i], label = "Idle " .. letter:upper() }
    end

    da_anims.scenario(id, {
        name  = name,
        menu  = { sit = { key = key } },
        dict  = dict,
        props = { book = { propset = "Book" } },
        states = states,
    })
end

readBook("sit_read_legs_right", "Read Book Legs Right", "b",
         "amb_rest_sit@world_human_sit_ground@read_book@female_a",
         "@stand_exit_withprop")
readBook("sit_read_legs_crossed", "Read Legs Crossed", "z",
         "amb_rest_sit@world_human_sit_ground@read_book@male_a",
         "@stand_exit")

-- The newspaper sit: the paper has its own animation on every single state, which is exactly what
-- the props TRACK is for. Upstream this was an `onStart` hook plus a `prop = { newspaper = {...} }`
-- block on each anim — two mechanisms doing one job.
da_anims.scenario("sit_read_news", {
    name  = "Read Newspaper",
    menu  = { sit = { key = "n" } },
    dict  = "amb_rest_sit@world_human_sit_ground@reading@newspaper@male_a",
    props = { newspaper = { propset = "Newspaper" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_back_lf", blendIn = 1.0 } },
            props = {
                { prop = "newspaper", at = 0,   attach = "Newspaper" },
                { prop = "newspaper", at = 100, dict = "@stand_enter_withprop",
                  anim = "enter_back_lf_newspaper" },
            },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            props = { { prop = "newspaper", dict = "@base", anim = "base_newspaper", loop = true } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_c", key = "s", label = "Scooch"           },
                { fidget = "a_d", key = "q", label = "Look Close"       },
                { fidget = "a_e", key = "z", label = "Look Low"         },
                { fidget = "a_f", key = "e", label = "Point at Story"   },
                { fidget = "a_g", key = "a", label = "Adjust Paper"     },
                { fidget = "a_h", key = "r", label = "Roll Neck"        },
                { fidget = "a_i", key = "n", label = "Nod"              },
                { fidget = "a_j", key = "f", label = "Read With Finger" },
                { fidget = "a_k", key = "h", label = "Shake out Hand"   },
                { fidget = "a_l", key = "w", label = "Wipe Face"        },
            },
        },

        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_a_newspaper" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_b_newspaper" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_c_newspaper" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_d_newspaper" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_e_newspaper" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_f_newspaper" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } },
                props = { { prop = "newspaper", dict = "@idle_c", anim = "idle_g_newspaper" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } },
                props = { { prop = "newspaper", dict = "@idle_c", anim = "idle_h_newspaper" } } },
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } },
                props = { { prop = "newspaper", dict = "@idle_c", anim = "idle_i_newspaper" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } },
                props = { { prop = "newspaper", dict = "@idle_d", anim = "idle_j_newspaper" } } },
        a_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } },
                props = { { prop = "newspaper", dict = "@idle_d", anim = "idle_k_newspaper" } } },
        a_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } },
                props = { { prop = "newspaper", dict = "@idle_d", anim = "idle_l_newspaper" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            props = {
                { prop = "newspaper", at = 0,    dict = "@stand_exit_withprop",
                  anim = "exit_front_newspaper" },
                { prop = "newspaper", at = 4200, discard = true },
            },
            await = "auto",
        },
    },
})
