-- Standing scenarios. Tier 1 of the port (issue 10) — and the ACCEPTANCE TEST for the config
-- design: there must be ZERO Lua functions in this file. If a stand variant needs a closure, the
-- config shape is wrong and it gets fixed before anything harder is ported.
--
-- What used to be spread across `enter`/`exit`/`idles`/`animations` with a magic `transitions` map
-- is now one `states` table where every entry declares its `role`. The scenario-level `dict` is
-- hoisted, so each row names only its `@suffix` — that was the single most-repeated line in
-- da_xanims.
--
-- Every scenario here is gated by the default-deny list (condition_cl_ctl): not mounted, not
-- swimming, no weapon drawn. None of them says so, and that is the point — da_xanims' configs were
-- written against the same defaults.

da_anims.scenario("generic_standing", {
    name = "Right Foot Forward",
    menu = { stand = { key = "t" } },
    dict = "amb_generic@world_human_generic_standing@rf_fwd@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            await = 400,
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
            await = "auto",
        },
    },
})

da_anims.scenario("stand_badass", {
    name = "Thumbs In Beltloops",
    menu = { stand = { key = "q" } },
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            -- Fidgets and transitions share one list and one keyspace: a player picking an option
            -- doesn't care which it is. `exit` is auto-appended by the menu (issue 08).
            menu  = {
                { fidget = "a_a", key = "a", label = "Look Around"    },
                { fidget = "a_b", key = "w", label = "Wipe Nose"      },
                { fidget = "a_c", key = "g", label = "Adjust Gunbelt" },
                { fidget = "a_d", key = "f", label = "Fidget"         },
                { fidget = "a_e", key = "s", label = "Stretch Clap"   },
                { fidget = "a_f", key = "q", label = "Crack Knuckles" },
                { fidget = "a_g", key = "d", label = "Look Down"      },
                { fidget = "a_h", key = "r", label = "Rub Chin"       },
            },
        },

        -- Fidgets play once and return to the idle. They don't name a `next` — there is exactly
        -- one idle, so nothing has to guess (da_xanims picked it with `next(animLib.idles)`, an
        -- arbitrary hash key).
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

-- stand_hand_hip and stand_hands_at_back are a PAIR: each carries a transition state that bridges
-- to the other (`a_trans_b` / `b_trans_a`). That's the directed graph from the PRD — declared on
-- the source, one edge each way. In the menu the bridge sits in the same list as the fidgets.
da_anims.scenario("stand_hand_hip", {
    name = "Hand On Hip",
    menu = { stand = { key = "h" } },
    dict = "amb_misc@world_human_stand_waiting@male_a",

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
                { fidget = "a_a",       key = "z", label = "Glance Down"          },
                { fidget = "a_b",       key = "a", label = "Look Left"            },
                { fidget = "a_c",       key = "t", label = "Scratch Thigh"        },
                { fidget = "a_d",       key = "q", label = "Scratch Neck"         },
                { fidget = "a_e",       key = "s", label = "Slouch"               },
                { fidget = "a_f",       key = "d", label = "Look Right"           },
                { fidget = "a_g",       key = "r", label = "Spit Right"           },
                { fidget = "trans_a_b", key = "b", label = "Stand Hands At Back"  },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        -- `a_h` (Spit Front) exists in the dict but had its key commented out upstream, so it was
        -- unreachable. Kept as a state — `/anims play stand_hand_hip a_h` reaches it — but it stays
        -- out of the menu until someone picks a key for it.
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },

        trans_a_b = {
            role  = "transition",
            to    = "stand_hands_at_back",
            anims = { { dict = "@trans", anim = "a_trans_b" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("stand_hands_at_back", {
    name = "Stand Hands At Back",
    menu = { stand = { key = "b" } },
    dict = "amb_misc@world_human_stand_waiting@male_b",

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
                { fidget = "a_b",       key = "1", label = "Fidget Clap"       },
                { fidget = "a_c",       key = "s", label = "Scratch Neck"      },
                { fidget = "a_d",       key = "q", label = "Scratch Chin"      },
                { fidget = "a_e",       key = "a", label = "Cross Arms"        },
                { fidget = "a_f",       key = "2", label = "Fidget Clap Twice" },
                { fidget = "trans_b_a", key = "h", label = "Stand Hand On Hip" },
            },
        },
        -- a_a / a_g / a_h were keyless upstream (commented out) — see stand_hand_hip's a_h.
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },

        trans_b_a = {
            role  = "transition",
            to    = "stand_hand_hip",
            anims = { { dict = "@trans", anim = "b_trans_a" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("stand_crossarms_sass", {
    name = "Crossed Arms Sass",
    menu = { stand = { key = "x" } },
    dict = "amb_misc@world_human_stand_waiting@female_a",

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
                { fidget = "a_a", key = "r", label = "Roll Shoulders"      },
                { fidget = "a_b", key = "d", label = "Look Right"          },
                { fidget = "a_c", key = "s", label = "Scratch Shoulder"    },
                { fidget = "a_d", key = "c", label = "Cough Two Hands"     },
                { fidget = "a_e", key = "b", label = "Rock Back And Forth" },
                { fidget = "a_f", key = "w", label = "Stretch"             },
                { fidget = "a_g", key = "z", label = "Kick Dirt Off Shoe"  },
                { fidget = "a_h", key = "f", label = "Inspect Fingernails" },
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

-- The one stand scenario whose idle lives in a DIFFERENT dict than its enter/exit (an mp_lobby
-- pose). The row's `dict` is absolute, not an `@suffix` — which is exactly the case the `@`
-- convention has to leave room for.
da_anims.scenario("stand_crossarms_relaxed", {
    name = "Relaxed Crossed Arms",
    menu = { stand = { key = "z" } },
    dict = "amb_misc@world_human_stare_stoic@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0, flag = Flag.Move } },
            await = 500,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "mp_lobby@standard@standing@mp_male_c@base", anim = "base",
                        flag = Flag.MoveLoop } },
            guard = { canRun = false, canJump = false, canClimb = false },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.Move } },
            await = "auto",
        },
    },
})

da_anims.scenario("stand_crossarms", {
    name = "Cross Arms",
    menu = { stand = { key = "v" } },
    dict = "amb_misc@world_human_stare_stoic@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "d", label = "Kick Dirt"      },
                { fidget = "a_b", key = "q", label = "Cough"          },
                { fidget = "a_c", key = "s", label = "Spit Left"      },
                { fidget = "a_d", key = "a", label = "Scratch Cheek"  },
                { fidget = "a_e", key = "w", label = "Rub Chin"       },
                { fidget = "a_f", key = "e", label = "Scratch Ear"    },
                { fidget = "a_g", key = "z", label = "Crack Knuckles" },
                { fidget = "a_h", key = "h", label = "Hands On Hips"  },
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

da_anims.scenario("shy_hold_wrist", {
    name = "Hold Wrist Shy",
    menu = { stand = { key = "d" } },
    dict = "amb_misc@world_human_stare_stoic@female_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "e", label = "Look Straight"        },
                { fidget = "a_b", key = "a", label = "Look Around"          },
                { fidget = "a_c", key = "s", label = "Stretch Shoulders"    },
                -- The one per-option condition in the whole file, and it's data now: the anim only
                -- reads right on a female ped. `condition = function() ... end` is gone.
                { fidget = "a_d", key = "z", label = "Fidget Hands",
                  when = { isMale = false } },
                { fidget = "a_e", key = "f", label = "Look at Fingernails"  },
                { fidget = "a_f", key = "w", label = "Wipe Hands"           },
                { fidget = "a_g", key = "b", label = "Shoulders Back"       },
                { fidget = "a_h", key = "h", label = "Hands On Hips"        },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } },
                when = { isMale = false } },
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

da_anims.scenario("wait_impatient_sass", {
    name = "Sassy Impatient",
    menu = { stand = { key = "s" } },
    dict = "amb_misc@world_human_waiting_impatient@female_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "s", label = "Shrug"                },
                { fidget = "a_b", key = "d", label = "Look Down"            },
                { fidget = "a_c", key = "a", label = "Look Around"          },
                { fidget = "a_d", key = "h", label = "Fidget Hands"         },
                { fidget = "a_e", key = "q", label = "Scratch Nose"         },
                { fidget = "a_f", key = "r", label = "Look Right, Tap Thigh"},
                { fidget = "a_g", key = "t", label = "Tap Thigh"            },
                { fidget = "a_h", key = "f", label = "Fidgety"              },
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

da_anims.scenario("wait_impatient_swing_arms", {
    name = "Swing Arms",
    menu = { stand = { key = "a" } },
    dict = "amb_misc@world_human_waiting_impatient@male_b",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "d", label = "Look Down"            },
                { fidget = "a_b", key = "q", label = "Look Left"            },
                { fidget = "a_c", key = "a", label = "Look Around"          },
                { fidget = "a_d", key = "s", label = "Shake Head"           },
                { fidget = "a_e", key = "f", label = "Frustrated Searching" },
                { fidget = "a_f", key = "h", label = "Hands On Hips"        },
                { fidget = "a_g", key = "e", label = "Scratch Neck"         },
                { fidget = "a_h", key = "c", label = "Cross Arms"           },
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
            anims = { { dict = "@stand_exit", anim = "exit_front", blendIn = 1.0 } },
            await = "auto",
        },
    },
})

da_anims.scenario("wait_impatient_wrist_front", {
    name = "Hold Wrist Front",
    menu = { stand = { key = "f" } },
    dict = "amb_misc@world_human_waiting_impatient@male_d",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "a", label = "Look Left"         },
                { fidget = "a_b", key = "f", label = "Frustrated"        },
                { fidget = "a_c", key = "q", label = "Look Left Far"     },
                { fidget = "a_d", key = "w", label = "Rock Forward"      },
                { fidget = "a_e", key = "d", label = "Look Right"        },
                { fidget = "a_f", key = "s", label = "Stretch Shoulders" },
                { fidget = "a_g", key = "h", label = "Shake Head"        },
                { fidget = "a_h", key = "z", label = "Adjust Right Leg"  },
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

da_anims.scenario("wait_hands_on_hips", {
    name = "Both Hands On Hips",
    menu = { stand = { key = "2" } },
    dict = "amb_rest@world_human_sternguy@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "r", label = "Look Right"       },
                { fidget = "a_b", key = "h", label = "Drop Right Hand"  },
                { fidget = "a_c", key = "d", label = "Look Down"        },
                { fidget = "a_d", key = "s", label = "Spit Left"        },
                { fidget = "a_e", key = "c", label = "Scratch Cheek"    },
                { fidget = "a_f", key = "q", label = "Scratch Nose"     },
                { fidget = "a_g", key = "t", label = "Twist Left"       },
                { fidget = "a_h", key = "e", label = "Scratch Neck"     },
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

-- An upper-body-only pose: the player keeps walking, one hand rests on the revolver. The exit is
-- the SAME anim as the idle, played once with a fast blend — that's how the arm comes back down.
da_anims.scenario("hand_on_revolver", {
    name = "Rest Hand On Revolver",
    menu = { stand = { key = "r" } },
    dict = "mp_lobby@standard@standing@mp_male_d@base",

    defaults = { taskFilter = "headneckandrightarm_filter" },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "amb_misc@world_human_stand_waiting@male_b@stand_enter",
                        anim = "enter_back_lf", blendIn = 1.0, taskFilter = false } },
            await = 1000,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "base", flag = Flag.MoveLoop } },
            guard = { canRun = false, canJump = false, canClimb = false },
        },
        exit = {
            role  = "exit",
            anims = { { anim = "base", flag = Flag.Move, blendIn = 1.0, blendOut = 1.0 } },
            await = "auto",
        },
    },
})

da_anims.scenario("hands_on_gunbelt", {
    name = "Rest Hands On Gunbelt",
    menu = { stand = { key = "g" } },
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            await = 400,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "mp_lobby@standard@standing@mp_male_b@base", anim = "base",
                        flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", blendIn = 1.0 } },
            await = "auto",
        },
    },
})

-- Enter, idle and exit are all the same row — the pose IS the anim. With the dict hoisted, each
-- state is one line.
da_anims.scenario("lean_on_leg_up", {
    name = "Lean on Leg Up",
    menu = { stand = { key = "e" } },
    dict = "mp_lobby@standard@standing@mp_male_e@base",

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "base", blendIn = 1.0 } },
            await = 400,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
        },
        exit = {
            role  = "exit",
            anims = { { anim = "base", blendOut = 1.0 } },
            await = "auto",
        },
    },
})

-- The male/female pair. Two scenarios, one key, mutually exclusive `when` — the trie allows a
-- shared key when BOTH holders carry a condition, so exactly one of these is ever in the menu.
-- da_xanims wrote the same split with two `condition = function() ... end` closures.
da_anims.scenario("warm_by_fire", {
    name = "Warm By Fire",
    menu = { stand = { key = "w" }, fire = { key = "w" } },
    when = { isMale = true },
    dict = "amb_camp@world_human_fire_stand@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "a", label = "Look Around"        },
                { fidget = "a_c", key = "s", label = "Sway Hips"          },
                { fidget = "a_d", key = "w", label = "Warm Feet"          },
                { fidget = "a_e", key = "d", label = "Sway Side to Side"  },
                { fidget = "a_f", key = "h", label = "Stretch Hips"       },
                { fidget = "a_g", key = "z", label = "Face Left"          },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("warm_by_fire_f", {
    name = "Warm By Fire",
    menu = { stand = { key = "w" }, fire = { key = "w" } },
    when = { isMale = false },
    dict = "amb_camp@world_human_fire_stand@female_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "b", label = "Blow on Hands"          },
                { fidget = "a_b", key = "c", label = "Cough"                  },
                { fidget = "a_c", key = "s", label = "Scuff Right Shoe"       },
                { fidget = "a_d", key = "q", label = "Scratch Neck"           },
                { fidget = "a_e", key = "a", label = "Lean Away, Swat"        },
                { fidget = "a_f", key = "f", label = "Swat Air, Cover Face"   },
                { fidget = "a_g", key = "w", label = "Warm Hands Over Fire"   },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})
