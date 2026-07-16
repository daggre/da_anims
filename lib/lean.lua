-- Leaning scenarios. Tier 1 of the port (issue 10) — ZERO Lua functions in this file, including
-- the three scenarios that carry props (newspaper, whittling, sharpening a knife). Those were
-- `onStart` + `onTrigger` hooks with hand-written `Citizen.Wait`s in da_xanims; here they're prop
-- rows on a timeline, which is the whole point of issue 03.
--
-- Four tags, because a lean needs something to lean ON and the direction matters:
--   lean_front  railings, counters, barrels   lean_back   walls, tables
--   lean_left   posts on your left            lean_right  posts on your right
--
-- Where an upstream config gave two menu options the SAME key, the second one is called out below
-- and moved to a free key. da_xanims resolved those collisions by hash order — whichever one Lua
-- happened to walk first got the key and the other silently vanished from the menu.

Propset.Newspaper = {
    objectHash = `p_cs_newspaper_03x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
    -- NOT a `female` auto-override: the timeline moves the paper between these two poses at
    -- specific offsets (grab it, then settle into the read), so the config picks them by name.
    FemaleRead = {
        objectHash = `p_cs_newspaper_03x`,
        bone       = "PH_R_Hand",
        fadeIn     = true,
        position   = vec3(-0.07, 0.0, 0.005),
    },
    FemaleGrab = {
        objectHash = `p_cs_newspaper_03x`,
        bone       = "PH_R_Hand",
        fadeIn     = true,
        position   = vec3(0.0, 0.0, 0.0),
    },
}

Propset.Knife2 = {
    objectHash = `p_knife02x`,
    bone       = "SKEL_R_Hand",
    position   = vec3(0.12, 0.1, -0.04),
    rotation   = vec3(1.0, 3.0, -29.0),
}

Propset.WhittleWood = {
    objectHash = `p_woodwhittle01x`,
    bone       = "PH_L_Hand",
}

Propset.SharpeningStone = {
    objectHash = `p_sharpeningstone01x`,
    bone       = "PH_L_Hand",
}

-- ===================== railings (lean_front) =====================

da_anims.scenario("lean_railing_male_a", {
    name = "Two Hands On Railing",
    menu = { lean_front = { key = "r" } },
    dict = "amb_rest_lean@world_human_lean@railing@male_a",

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
                { fidget = "a_a",       key = "a", label = "Look Left"           },
                { fidget = "a_b",       key = "d", label = "Look Right"          },
                { fidget = "a_c",       key = "q", label = "Look Up Left"        },
                { fidget = "a_d",       key = "w", label = "Look Right"          },
                { fidget = "a_f",       key = "t", label = "React Right"         },
                { fidget = "a_i",       key = "z", label = "Scratch Neck"        },
                { fidget = "a_j",       key = "s", label = "Scratch Chin"        },
                { fidget = "trans_a_b", key = "e", label = "Transition to Elbows"},
            },
        },
        -- The unnamed, keyless idles from the dict. Upstream declared them and never wired a key;
        -- they stay reachable by `/anims play <scenario> <state>`.
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        a_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },
        a_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } } },
        a_m = { role = "fidget", anims = { { dict = "@idle_e", anim = "idle_m" } } },

        trans_a_b = {
            role  = "transition",
            to    = "lean_railing_male_b",
            anims = { { dict = "@trans", anim = "a_trans_b" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_railing_male_b", {
    name = "Elbows On Railing",
    menu = { lean_front = { key = "e" } },
    dict = "amb_rest_lean@world_human_lean@railing@male_b",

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
                { fidget = "a_a",       key = "1", label = "Look Left"           },
                { fidget = "a_b",       key = "2", label = "Look Right"          },
                { fidget = "a_c",       key = "3", label = "Look Back Left"      },
                { fidget = "a_d",       key = "4", label = "Look Around"         },
                { fidget = "a_e",       key = "q", label = "React Right"         },
                { fidget = "a_f",       key = "w", label = "Adjust Feet"         },
                { fidget = "a_g",       key = "e", label = "Wipe Face"           },
                { fidget = "a_h",       key = "r", label = "Scratch Back"        },
                { fidget = "a_i",       key = "t", label = "Look Down, Left"     },
                { fidget = "a_k",       key = "u", label = "Stretch Arms"        },
                { fidget = "trans_b_a", key = "h", label = "Transition to Hands" },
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
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        a_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },

        -- The bridge back lives in male_a's `trans` dict, not this scenario's — the pair shares one
        -- set of transition anims. An absolute dict, not an `@suffix`.
        trans_b_a = {
            role  = "transition",
            to    = "lean_railing_male_a",
            anims = { { dict = "amb_rest_lean@world_human_lean@railing@male_a@trans",
                        anim = "b_trans_a" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_railing_male_c", {
    name = "Left Elbow Railing",
    menu = { lean_front = { key = "w" } },
    dict = "amb_rest_lean@world_human_lean@railing@male_c",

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
                { fidget = "a_a", key = "s", label = "Cough, Scratch Cheek" },
                { fidget = "a_c", key = "c", label = "Cough"                },
                { fidget = "a_d", key = "f", label = "Lean Forward"         },
                { fidget = "a_e", key = "w", label = "Chin"                 },
                { fidget = "a_f", key = "z", label = "Look Left"            },
                { fidget = "a_g", key = "q", label = "Nod Left"             },
                { fidget = "a_h", key = "a", label = "Stretch Arm"          },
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

da_anims.scenario("lean_railing_male_d", {
    name = "Right Elbow Railing",
    menu = { lean_front = { key = "t" } },
    dict = "amb_rest_lean@world_human_lean@railing@male_d",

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
                { fidget = "a_a", key = "t", label = "Clear Throat" },
                { fidget = "a_b", key = "d", label = "Glance Right" },
                { fidget = "a_c", key = "b", label = "Stretch Back" },
                { fidget = "a_d", key = "a", label = "Stretch Arm"  },
                { fidget = "a_e", key = "q", label = "Scratch Neck" },
                { fidget = "a_f", key = "r", label = "Look Around"  },
                { fidget = "a_g", key = "s", label = "Spit"         },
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

da_anims.scenario("lean_railing_female_a", {
    name = "Elbows On Railing (F)",
    menu = { lean_front = { key = "s" } },
    dict = "amb_rest_lean@world_human_lean@railing@female_a",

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
                { fidget = "a_b",       key = "t", label = "Subtle Adjust"          },
                { fidget = "a_c",       key = "a", label = "Look Left"              },
                { fidget = "a_d",       key = "d", label = "Look Right"             },
                { fidget = "a_e",       key = "s", label = "Scratch Cheek"          },
                { fidget = "a_f",       key = "r", label = "Hands On Railing"       },
                { fidget = "a_g",       key = "q", label = "Look Around"            },
                { fidget = "a_h",       key = "e", label = "Rub Eye"                },
                { fidget = "a_i",       key = "z", label = "Cough"                  },
                { fidget = "a_j",       key = "w", label = "Adjust"                 },
                { fidget = "trans_a_b", key = "f", label = "Transition Right Elbow" },
            },
        },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },

        trans_a_b = {
            role  = "transition",
            to    = "lean_railing_female_b",
            anims = { { dict = "@trans", anim = "a_trans_b" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_railing_female_b", {
    name = "Right Elbow Railing (F)",
    menu = { lean_front = { key = "a" } },
    dict = "amb_rest_lean@world_human_lean@railing@female_b",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a",       key = "w", label = "Look Around"          },
                { fidget = "a_b",       key = "a", label = "Look Left"            },
                { fidget = "a_c",       key = "q", label = "Glance Left"          },
                { fidget = "a_d",       key = "g", label = "Glance Down Right"    },
                { fidget = "a_e",       key = "b", label = "Glance Back Left"     },
                { fidget = "a_f",       key = "r", label = "Glance Back Right"    },
                { fidget = "a_g",       key = "s", label = "Lean Back"            },
                { fidget = "a_h",       key = "d", label = "Look Down Right"      },
                { fidget = "a_i",       key = "h", label = "Hand To Brow"         },
                { fidget = "a_j",       key = "z", label = "Cough"                },
                { fidget = "a_k",       key = "t", label = "Stretch Shoulders"    },
                { fidget = "trans_b_a", key = "e", label = "Transition To Elbows" },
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
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        a_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        a_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },

        trans_b_a = {
            role  = "transition",
            to    = "lean_railing_female_a",
            anims = { { dict = "@trans", anim = "b_trans_a" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_left" } },
            await = "auto",
        },
    },
})

-- The prop scenario of tier 1, and the reason it belongs here rather than in tier 2: it needed
-- `onStart` (create the paper), `onTrigger` (Wait 1400, attach; Wait 600, re-attach for a female
-- ped) and a second `onTrigger` on the exit. All four Waits are prop rows now, and `IsPedMale` is
-- a row's `when`.
da_anims.scenario("lean_barrel_newspaper", {
    name  = "Lean Newspaper",
    menu  = { lean_front = { key = "q" } },
    dict  = "amb_rest_lean@world_human_lean@barrel@read_newspaper@male_a",
    props = { newspaper = { propset = "Newspaper" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_front_lf", blendIn = 1.0 } },
            props = {
                { prop = "newspaper", at = 1400, attach = "Newspaper" },
                -- A woman shifts her grip once the paper is up.
                { prop = "newspaper", at = 2000, attach = "Newspaper.FemaleRead",
                  when = { isMale = false } },
                -- After the attach, not with it: the paper has to exist before it can animate,
                -- and two rows at the SAME offset have no guaranteed order.
                { prop = "newspaper", at = 1450, dict = "@stand_enter_withprop",
                  anim = "enter_front_lf_newspaper" },
            },
            await = 6500,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            props = { { prop = "newspaper", at = 0, dict = "@base", anim = "base_newspaper",
                        loop = true } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "s", label = "Point Read"       },
                { fidget = "a_b", key = "w", label = "Scratch Forehead" },
                { fidget = "a_c", key = "e", label = "Shake Head"       },
                { fidget = "a_d", key = "q", label = "Nod Head"         },
                { fidget = "a_e", key = "a", label = "Scratch Face"     },
                { fidget = "a_f", key = "d", label = "Quiet Cough"      },
                { fidget = "a_g", key = "1", label = "Re-adjust Lean"   },
                { fidget = "a_h", key = "c", label = "Scratch, Point"   },
            },
        },

        -- Every fidget animates the paper too — its own track, its own anim, same offsets.
        a_a = { role = "fidget", await = 8000,
                anims = { { dict = "@idle_a", anim = "idle_a" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_a_newspaper" } } },
        a_b = { role = "fidget", await = 5000,
                anims = { { dict = "@idle_a", anim = "idle_b" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_b_newspaper" } } },
        a_c = { role = "fidget", await = 5000,
                anims = { { dict = "@idle_a", anim = "idle_c" } },
                props = { { prop = "newspaper", dict = "@idle_a", anim = "idle_c_newspaper" } } },
        a_d = { role = "fidget", await = 8000,
                anims = { { dict = "@idle_b", anim = "idle_d" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_d_newspaper" } } },
        a_e = { role = "fidget", await = 6500,
                anims = { { dict = "@idle_b", anim = "idle_e" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_e_newspaper" } } },
        a_f = { role = "fidget", await = 7000,
                anims = { { dict = "@idle_b", anim = "idle_f" } },
                props = { { prop = "newspaper", dict = "@idle_b", anim = "idle_f_newspaper" } } },
        a_g = { role = "fidget", await = 11000,
                anims = { { dict = "@idle_c", anim = "idle_g" } },
                props = { { prop = "newspaper", dict = "@idle_c", anim = "idle_g_newspaper" } } },
        a_h = { role = "fidget", await = 8000,
                anims = { { dict = "@idle_c", anim = "idle_h" } },
                props = { { prop = "newspaper", dict = "@idle_c", anim = "idle_h_newspaper" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            props = {
                { prop = "newspaper", at = 0, dict = "@stand_exit_withprop",
                  anim = "exit_front_newspaper" },
                -- She re-grips before letting it go, exactly as the old exit hook did.
                { prop = "newspaper", at = 1500, attach = "Newspaper.FemaleGrab",
                  when = { isMale = false } },
                { prop = "newspaper", at = 2800, discard = true },
            },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_counter_browse", {
    name = "Right Hand Counter",
    menu = { lean_front = { key = "d" } },
    dict = "amb_misc@world_human_shop_browse_counter@male_a",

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
                { fidget = "a_a", key = "w", label = "Nod, Look Around"       },
                { fidget = "a_b", key = "t", label = "Tap Fingers, Look Left" },
                { fidget = "a_c", key = "d", label = "Look Down"              },
                { fidget = "a_d", key = "s", label = "Sigh"                   },
                { fidget = "a_e", key = "b", label = "Brush Off"              },
                { fidget = "a_f", key = "q", label = "Look Back Left"         },
                { fidget = "a_g", key = "f", label = "Lean Forward, Look"     },
                { fidget = "a_h", key = "z", label = "Lean Forward, Look Down"},
                { fidget = "a_i", key = "l", label = "Lean Forward, Point"    },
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
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- ===================== walls (lean_back / lean_right) =====================

-- Three wall poses form a small directed graph: a ↔ c, a ↔ d, c ↔ d. Every edge is a transition
-- state, declared on the source — which is the shape the PRD asks for (not a "group").
da_anims.scenario("lean_wall_male_a", {
    name = "Cross Ankles",
    menu = { lean_back = { key = "a" } },
    dict = "amb_rest_lean@world_human_lean@wall@male_a",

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
                { fidget = "a_b",       key = "r", label = "Look Right"            },
                { fidget = "a_c",       key = "q", label = "Look Left"             },
                { fidget = "a_e",       key = "w", label = "Scratch Chin"          },
                { fidget = "a_f",       key = "s", label = "Scratch Neck"          },
                { fidget = "a_g",       key = "e", label = "Look Right, Scratch Jaw" },
                { fidget = "a_h",       key = "c", label = "Crack Knuckles"        },
                { fidget = "trans_a_c", key = "b", label = "Transition Hands Belt" },
                { fidget = "trans_a_d", key = "d", label = "Transition to Beltloop"},
            },
        },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },

        trans_a_c = { role = "transition", to = "lean_wall_male_c",
                      anims = { { dict = "@trans", anim = "a_trans_c" } } },
        trans_a_d = { role = "transition", to = "lean_wall_male_d",
                      anims = { { dict = "@trans", anim = "a_trans_d" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_wall_male_b", {
    name = "Slouch",
    menu = { lean_right = { key = "s" } },
    dict = "amb_rest_lean@world_human_lean@wall@male_b",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_frontright", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "l", label = "Look Around, Think"     },
                { fidget = "a_b", key = "w", label = "Look Around"            },
                { fidget = "a_c", key = "a", label = "Look Left"              },
                { fidget = "a_d", key = "d", label = "Look Right, Scratch Jaw"},
                { fidget = "a_e", key = "s", label = "Stretch, Touch Chin"    },
                { fidget = "a_f", key = "b", label = "Scratch Back"           },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@walk_exit", anim = "exit_frontleft" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_wall_male_c", {
    name = "Hold Belt",
    menu = { lean_back = { key = "b" } },
    dict = "amb_rest_lean@world_human_lean@wall@male_c",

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
                { fidget = "a_a",       key = "w", label = "Look Up"                 },
                { fidget = "a_b",       key = "r", label = "Look Up And Right"       },
                { fidget = "a_d",       key = "q", label = "Scratch Chin"            },
                { fidget = "a_e",       key = "s", label = "Spit"                    },
                { fidget = "a_f",       key = "e", label = "Scratch Neck"            },
                -- Upstream gave a_g the same key as a_b ("r"), so one of the two never appeared.
                { fidget = "a_g",       key = "a", label = "Look Right, Scratch Jaw" },
                { fidget = "trans_c_a", key = "v", label = "Transition Cross Ankles" },
                { fidget = "trans_c_d", key = "b", label = "Transition to Beltloop"  },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },

        trans_c_a = { role = "transition", to = "lean_wall_male_a",
                      anims = { { dict = "@trans", anim = "c_trans_a" } } },
        trans_c_d = { role = "transition", to = "lean_wall_male_d",
                      anims = { { dict = "@trans", anim = "c_trans_d" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_wall_male_d", {
    name = "Left Hand Belt",
    menu = { lean_back = { key = "d" } },
    dict = "amb_rest_lean@world_human_lean@wall@male_d",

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
                { fidget = "a_a",       key = "r", label = "Glance Right"            },
                { fidget = "a_b",       key = "z", label = "Look Around"             },
                { fidget = "a_c",       key = "a", label = "Look Around Slowly"      },
                { fidget = "a_e",       key = "c", label = "Scratch Neck"            },
                { fidget = "a_f",       key = "s", label = "Stretch Shoulders"       },
                { fidget = "a_g",       key = "e", label = "Cough"                   },
                { fidget = "a_h",       key = "q", label = "Wipe Nose"               },
                { fidget = "a_i",       key = "w", label = "Glance Right"            },
                { fidget = "trans_d_a", key = "v", label = "Transition Cross Ankles" },
                { fidget = "trans_d_c", key = "b", label = "Transition Hands Belt"   },
            },
        },
        a_a = { role = "fidget", await = 3000, anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        a_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },

        trans_d_a = { role = "transition", to = "lean_wall_male_a",
                      anims = { { dict = "@trans", anim = "d_trans_a" } } },
        trans_d_c = { role = "transition", to = "lean_wall_male_c",
                      anims = { { dict = "@trans", anim = "d_trans_c" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_wall_female_a", {
    name = "Hands Crossed Front (F)",
    menu = { lean_left = { key = "f" } },
    dict = "amb_rest_lean@world_human_lean@wall@female_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_front_lf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a",       key = "z", label = "Cover Mouth"             },
                { fidget = "a_b",       key = "s", label = "Scratch Arm"             },
                { fidget = "a_c",       key = "a", label = "Adjust"                  },
                { fidget = "a_d",       key = "w", label = "React Front"             },
                { fidget = "a_e",       key = "r", label = "Lean Forward"            },
                { fidget = "a_f",       key = "f", label = "Fidget Hand, Hat"        },
                { fidget = "a_g",       key = "g", label = "Glance"                  },
                { fidget = "a_h",       key = "d", label = "Look Right, Adjust"      },
                -- Upstream gave this the same key as a_e ("r"); moved so both are reachable.
                { fidget = "trans_a_b", key = "t", label = "Transition to Face Right"},
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", await = 1500, anims = { { dict = "@idle_c", anim = "idle_g" } } },
        a_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },

        trans_a_b = { role = "transition", to = "lean_wall_female_b",
                      anims = { { dict = "@trans", anim = "a_trans_b" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_wall_female_b", {
    name = "Right Shoulder",
    menu = { lean_back = { key = "z" } },
    dict = "amb_rest_lean@world_human_lean@wall@female_b",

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
                { fidget = "a_a",       key = "a", label = "Scratch Left Arm"          },
                { fidget = "a_e",       key = "d", label = "Scratch Right Arm"         },
                { fidget = "a_f",       key = "s", label = "Sigh"                      },
                { fidget = "trans_b_a", key = "f", label = "Face Left, Hands Crossed"  },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },

        trans_b_a = { role = "transition", to = "lean_wall_female_a",
                      anims = { { dict = "@trans", anim = "b_trans_a" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- Two props, staggered: the knife arrives, then the stick 50ms behind it. Two `Citizen.Wait`s in
-- an onTrigger hook upstream; two offsets here.
da_anims.scenario("lean_wall_whittle", {
    name  = "Whittle",
    menu  = { lean_back = { key = "w" } },
    dict  = "amb_rest_lean@world_human_lean@wall@whittle@male_d",
    props = { knife = { propset = "Knife2" }, stick = { propset = "WhittleWood" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_back_rf", blendIn = 1.0 } },
            props = {
                { prop = "knife", at = 2000, attach = "Knife2"       },
                { prop = "stick", at = 2050, attach = "WhittleWood"  },
            },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "t", label = "Turn Item"        },
                { fidget = "a_b", key = "w", label = "Whittle Knot"     },
                { fidget = "a_c", key = "z", label = "Cut And Examine"  },
                { fidget = "a_d", key = "e", label = "Examine Close"    },
                { fidget = "a_e", key = "a", label = "Examine, Cut Knot"},
                { fidget = "a_f", key = "q", label = "Examine Quick"    },
                { fidget = "a_g", key = "s", label = "Look Up"          },
                { fidget = "a_h", key = "d", label = "Whittle Detailed" },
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
            props = {
                { prop = "knife", at = 1800, discard = true },
                { prop = "stick", at = 4300, discard = true },
            },
            await = "auto",
        },
    },
})

da_anims.scenario("lean_table_sharpen_knife", {
    name  = "Sit Back Sharpen Knife",
    menu  = { lean_back = { key = "x" } },
    dict  = "amb_rest_lean@world_human_lean@table@sharpen_knife@male_a",
    props = { stone = { propset = "SharpeningStone" }, knife = { propset = "Knife2" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            props = {
                { prop = "stone", at = 100,  attach = "SharpeningStone" },
                { prop = "knife", at = 1100, attach = "Knife2"          },
            },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "q", label = "Quick Look"    },
                { fidget = "a_b", key = "a", label = "Look, Spit"    },
                { fidget = "a_c", key = "z", label = "Quick Tip"     },
                { fidget = "a_d", key = "t", label = "Spit, Test"    },
                { fidget = "a_e", key = "w", label = "Spit Top"      },
                { fidget = "a_f", key = "e", label = "Examine Long"  },
                { fidget = "a_g", key = "s", label = "Spit On Stone" },
                { fidget = "a_h", key = "m", label = "Examine Close" },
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
            props = {
                { prop = "knife", at = 4200, discard = true },
                { prop = "stone", at = 5100, discard = true },
            },
            await = "auto",
        },
    },
})

-- ===================== posts (lean_left / lean_right) =====================

da_anims.scenario("lean_post_female_a", {
    name = "Right Hand Hip",
    menu = { lean_left = { key = "h" } },
    dict = "amb_rest_lean@world_human_lean@post@left@female_a",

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
                { fidget = "a_a", key = "d", label = "Glance Down"          },
                { fidget = "a_b", key = "l", label = "Look Boot, Brush Thigh" },
                { fidget = "a_c", key = "h", label = "Look Down At Hand"    },
                { fidget = "a_d", key = "b", label = "Look Boot"            },
                { fidget = "a_e", key = "e", label = "Examine Right Arm"    },
                { fidget = "a_f", key = "t", label = "Brush Right Thigh"    },
                { fidget = "a_g", key = "s", label = "Scratch Neck"         },
                { fidget = "a_h", key = "a", label = "Look Around"          },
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

da_anims.scenario("lean_post_male_a", {
    name = "Cross Arms",
    menu = { lean_left = { key = "a" } },
    when = { isMale = true },
    dict = "amb_rest_lean@world_human_lean@post@left@male_a",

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
                { fidget = "a_a", key = "c", label = "Cough"                  },
                { fidget = "a_b", key = "e", label = "Examine Hands"          },
                { fidget = "a_c", key = "b", label = "Brush Arms"             },
                { fidget = "a_d", key = "h", label = "Check Hands, Feet"      },
                { fidget = "a_e", key = "q", label = "Look Right Left Nosy"   },
                { fidget = "a_f", key = "g", label = "Cough, Brush Off Gloves"},
                { fidget = "a_g", key = "s", label = "Spit"                   },
                { fidget = "a_h", key = "w", label = "Stretch"                },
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

da_anims.scenario("lean_post_male_b", {
    name = "Left Arm On High Post",
    menu = { lean_left = { key = "q" } },
    dict = "amb_rest_lean@world_human_lean@post@left@hand_planted@male_b",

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
                { fidget = "a_a", key = "d", label = "Glance Down" },
                { fidget = "a_b", key = "a", label = "Adjust"      },
                { fidget = "a_c", key = "h", label = "Rotate Hips" },
                { fidget = "a_d", key = "f", label = "Lean Forward"},
                { fidget = "a_e", key = "q", label = "Glance Left" },
                { fidget = "a_f", key = "c", label = "Cough"       },
                { fidget = "a_g", key = "w", label = "Wipe Nose"   },
                { fidget = "a_h", key = "b", label = "Brush Arm"   },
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

da_anims.scenario("lean_post_right_female_a", {
    name = "Left Hand Hip",
    menu = { lean_right = { key = "h" } },
    dict = "amb_rest_lean@world_human_lean@post@right@female_a",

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
                { fidget = "a_a", key = "s", label = "Shake Hair"                },
                { fidget = "a_b", key = "q", label = "Look Left Sway"            },
                { fidget = "a_c", key = "c", label = "Scratch Neck"              },
                { fidget = "a_d", key = "e", label = "Examine Left Arm"          },
                { fidget = "a_e", key = "t", label = "Brush Thigh"               },
                { fidget = "a_f", key = "f", label = "Press Foot"                },
                { fidget = "a_g", key = "b", label = "Examine Boot, Brush Thigh" },
                { fidget = "a_h", key = "a", label = "Look Around, Look Hand"    },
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

da_anims.scenario("lean_post_right_male_a", {
    name = "Cross Arms",
    menu = { lean_right = { key = "a" } },
    dict = "amb_rest_lean@world_human_lean@post@right@male_a",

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
                { fidget = "a_a", key = "d", label = "Glance Right"        },
                { fidget = "a_b", key = "r", label = "Glance Left, Right"  },
                { fidget = "a_c", key = "c", label = "Cough"               },
                { fidget = "a_d", key = "h", label = "Check Hands, Feet"   },
                { fidget = "a_e", key = "q", label = "Look Left Right Nosy"},
                { fidget = "a_f", key = "s", label = "Spit"                },
                { fidget = "a_g", key = "w", label = "Stretch"             },
                { fidget = "a_h", key = "a", label = "Face Left"           },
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

da_anims.scenario("lean_post_right_male_b", {
    name = "Right Arm On High Post",
    menu = { lean_right = { key = "q" } },
    dict = "amb_rest_lean@world_human_lean@post@right@hand_planted@male_b",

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
                { fidget = "a_a", key = "d", label = "Glance Down" },
                { fidget = "a_b", key = "a", label = "Adjust"      },
                { fidget = "a_c", key = "h", label = "Rotate Hips" },
                { fidget = "a_d", key = "f", label = "Lean Forward"},
                { fidget = "a_e", key = "q", label = "Glance Left" },
                { fidget = "a_f", key = "c", label = "Cough"       },
                { fidget = "a_g", key = "w", label = "Wipe Nose"   },
                { fidget = "a_h", key = "b", label = "Brush Arm"   },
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

-- ===================== the one that was waiting on the weapon keywords =====================
--
-- `lean_wall_check_pistol` was deferred because its gate is a WEAPON CATEGORY question, and the
-- category keywords didn't exist. They do now (issue 06 derives them from `dat.weapon`'s groups
-- instead of da_xanims' 250 lines of hand-listed hashes), so the gate that needed a closure is
-- three keys of data:
--
--   `hasPrimaryShortarm` — a revolver or a pistol in the hand. Upstream spelled the same thing as
--   `hasWeapon and hasPrimaryWeapon and not hasPrimaryLongarm`, which also says yes to a knife.
--
-- What did NOT come across: upstream's enter hook called `AnimUtil.DisableFiring(true)` and
-- `AnimUtil.EquipWeapon(2)` (re-draw the sidearm from the right hip). Neither survived the port of
-- `weapons.lua` either — every inspection scenario there dropped them — so this stays consistent
-- with its fifteen siblings rather than reintroducing a hook into a tier-1 file for one scenario.
-- If firing-suppression comes back it belongs in the GUARD (a continuous condition), not in a hook.
da_anims.scenario("lean_wall_check_pistol", {
    name = "Examine Pistol",
    menu = { lean_back = { key = "g" } },
    when = { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryShortarm = true },
    dict = "amb_rest_lean@world_human_lean@wall@check_pistol@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_front_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            -- `allowWeapon`: the whole scenario is about the gun in your hand, so the guard's
            -- default "a drawn weapon breaks the idle" would end the run on the first frame.
            guard = { canRun = false, canJump = false, canClimb = false, allowWeapon = true },
            menu  = {
                { fidget = "a_a", key = "r", label = "Rotate"                 },
                { fidget = "a_b", key = "c", label = "Check Sights Two Hands" },
                { fidget = "a_c", key = "a", label = "Aim One Hand"           },
                { fidget = "a_d", key = "q", label = "Quick Sight Check"      },
                { fidget = "a_e", key = "s", label = "Brush, Spit"            },
                { fidget = "a_f", key = "b", label = "Brush"                  },
                { fidget = "a_g", key = "d", label = "Look Right"             },
                { fidget = "a_h", key = "e", label = "Look Right, Show"       },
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
