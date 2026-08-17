-- Talking / signalling gestures. Tier 1 of the port (issue 10) — ZERO Lua functions.
--
-- Almost every scenario here is ONE anim: a scenario with only an `enter` runs it and ends. No
-- idle, no exit, no guard. That's the whole config.
--
-- They're the reason the default-deny list and the `allow` wildcard exist. A gesture is an
-- upper-body layer: you can throw it while walking, while mounted, with a gun in your hand — so
-- each one opts `onMount` out of the deny list. da_xanims wrote that as
-- `condition = function() return Conditions.Check({ onMount = allow }) end` on all forty-odd of
-- them. Here it's one line of data.

local MOUNTED = { onMount = allow }

-- ===================== the pointer (root) =====================

-- The one scenario that lives at the ROOT of the menu, not in a folder — you point often enough
-- that a drill-in would be an insult. It's also the only gesture here with an idle: the arm STAYS
-- up until you exit, held by a right-arm-only filter so the rest of you keeps walking.
da_anims.scenario("point", {
    name = "Point",
    menu = { root = { key = "x" } },
    when = MOUNTED,
    dict = "ai_react@point@base",

    defaults = { flag = Flag.MoveHigh, taskFilter = "headneckandrightarm_filter" },

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "point_fwd", blendIn = 1.6 } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "point_fwd", flag = Flag.MoveLoop,
                        taskFilter = "rightarmonly_filter" } },
        },
        exit = {
            role  = "exit",
            anims = { { anim = "point_fwd", blendOut = 1.6 } },
            await = "auto",
        },
    },
})

-- ===================== one-shot gestures =====================
--
-- `da_anims.gesture(id, name, tags, cfg)` (see api_cl_ctl) builds the one-anim-no-idle scenario
-- these all are. It runs at load and leaves no function behind in the registered scenario.

-- ----- talk: negative -----

da_anims.scenario("gesticulate_angry_punctuate1", {
    name = "Open arms",
    menu = { talk_negative = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@rt_hand",
    states = {
        enter = {
            role = "enter",
            await = 943,
            anims = {
                {
                    anim = "aggressive_punctuate_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesticulate_apology", {
    name = "My Bad",
    menu = { talk_negative = { key = "b" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@rt_hand",
    states = {
        enter = {
            role = "enter",
            await = 1638,
            anims = {
                {
                    anim = "mild_apologies_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 0.9,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesticulate_point_disagree", {
    name = "Wait, No",
    menu = { talk_negative = { key = "w" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@rt_hand@prop_rt",
    states = {
        enter = {
            role = "enter",
            await = 1800,
            anims = {
                {
                    anim = "stern_punctuate_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesture_angry_point", {
    name = "Angry Point",
    menu = { talk_negative = { key = "x" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2000,
            anims = {
                {
                    anim = "angry_point_r_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_move_along", {
    name = "Go Away",
    menu = { talk_negative = { key = "g" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 920,
            anims = {
                {
                    anim = "annoyed_dismiss_l_003",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.5,
                    taskFilter = "upperbodyfeathered_norightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_subtle_left", {
    name = "On One Hand",
    menu = { talk_negative = { key = "1" }, talk_positive = { key = "1" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2200,
            anims = {
                {
                    anim = "confused_punctuate_l_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.8,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_subtle_right", {
    name = "On The Other Hand",
    menu = { talk_negative = { key = "2" }, talk_positive = { key = "2" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1700,
            anims = {
                {
                    anim = "confused_punctuate_r_002",
                    flag = Flag.MoveHigh,
                    blendIn = 0.7,
                    blendOut = 0.9,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_defeated", {
    name = "Give up",
    menu = { talk_negative = { key = "a" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1003,
            anims = {
                {
                    anim = "frustrated_punctuate_f_006",
                    flag = Flag.MoveHigh,
                    blendIn = 0.7,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesture_confused", {
    name = "Confused",
    menu = { react = { key = "z" }, talk_negative = { key = "z" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_female@standing@no_english",
    states = {
        enter = {
            role = "enter",
            await = 748,
            anims = {
                {
                    anim = "guarma_confused_what_f_002",
                    flag = Flag.MoveHigh,
                    blendIn = 0.7,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesture_disagree", {
    name = "Not Part Of This",
    menu = { talk_negative = { key = "c" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2805,
            anims = {
                {
                    anim = "negative_disagree_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                },
            },
        },
    },
})

da_anims.scenario("gesture_point_self", {
    name = "Point Self",
    menu = { talk_negative = { key = "3" } },
    when = { onMount = allow },
    dict = "ai_gestures@john@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2771,
            anims = {
                {
                    anim = "john_negative_pointself_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 0.6,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_dismiss", {
    name = "Nod Disbelief",
    menu = { talk_negative = { key = "d" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 3275,
            anims = {
                {
                    anim = "frustrated_dismiss_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                    taskFilter = "upperbodyfeathered_noleftarm_partialhead_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_pleading", {
    name = "Explain Pleading",
    menu = { talk_negative = { key = "4" } },
    when = { onMount = allow },
    dict = "script_story@trn1@ig@trn1_walk_and_talk",
    states = {
        enter = {
            role = "enter",
            await = 3886,
            anims = {
                {
                    anim = "athr_dtch_02_desperate_foolish_dutch",
                    flag = Flag.MoveHigh,
                    blendIn = 0.7,
                    blendOut = 0.4,
                },
                {
                    at = 1894,
                    anim = "athr_dtch_02_desperate_foolish_dutch",
                    flag = Flag.MoveHigh,
                    blendIn = 0.7,
                    blendOut = 1.1,
                },
            },
        },
    },
})

da_anims.scenario("gesticulate_defensive_appease", {
    name = "Appease",
    menu = { talk_negative = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 926,
            anims = {
                {
                    anim = "defensive_appease_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.5,
                },
            },
        },
    },
})

-- The long one: seven seconds of walk-and-talk, and the only gesture on plain `Move` (it keeps the
-- lower spine, so the walk reads differently).
da_anims.scenario("longgesture_finger_right", {
    name = "Right Pointer Long",
    menu = { talk_negative = { key = "v" } },
    when = { onMount = allow},
    dict = "script_story@sen1@ig@ig1_walk_to_horses",
    states = {
        enter = {
            role = "enter",
            await = 7700,
            anims = {
                {
                    anim = "josiah_walk'n'talk",
                    flag = Flag.Move,
                    blendIn = 1,
                    blendOut = 0.7,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- ----- talk: positive -----

da_anims.scenario("gesticulate_neutral_appease", {
    name = "Hands Explain",
    menu = { talk_positive = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2300,
            anims = { { anim = "neutral_appease_f_003", flag = Flag.MoveHigh, blendIn = 1 } },
        },
    },
})

da_anims.scenario("gesticulate_point_defer", {
    name = "Point Defer",
    menu = { talk_positive = { key = "d" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@rt_hand@prop_rt",
    states = {
        enter = {
            role = "enter",
            await = 1400,
            anims = {
                {
                    anim = "neutral_punctuate_r_018",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_thank", {
    name = "Thank you!",
    menu = { talk_positive = { key = "t" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2600,
            anims = { { anim = "thank_you_f_002", flag = Flag.MoveHigh, blendIn = 1, blendOut = 0.5 } },
        },
    },
})

da_anims.scenario("gesture_punctuate1", {
    name = "Punctuate Quick",
    menu = { talk_positive = { key = "w" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1000,
            anims = {
                {
                    anim = "positive_punctuate_r_010",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_pointdown", {
    name = "Point Down",
    menu = { talk_positive = { key = "a" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = { auto = 0.4 },
            anims = {
                {
                    anim = "stern_pointdown_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_lefthand", {
    name = "Explain Left",
    menu = { talk_positive = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2700,
            anims = {
                {
                    anim = "stern_punctuate_l_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.8,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_righthand", {
    name = "Explain Right",
    menu = { talk_positive = { key = "r" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2700,
            anims = {
                {
                    anim = "stern_punctuate_r_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.8,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_right_tilthead", {
    name = "Gesture Right Linger",
    menu = { talk_positive = { key = "z" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2300,
            anims = {
                {
                    anim = "stern_punctuate_r_006",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- ----- react -----

da_anims.scenario("gesture_shrug", {
    name = "Shrug",
    menu = { react = { key = "s" }, talk_negative = { key = "s" } },
    when = { onMount = allow },
    dict = "ai_gestures@john@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 800,
            anims = {
                {
                    anim = "john_neutral_shrug_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                },
            },
        },
    },
})

da_anims.scenario("gesture_shrug_stern", {
    name = "Stern Shrug",
    menu = { react = { key = "t" }, talk_negative = { key = "t" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_female@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 839,
            anims = {
                {
                    anim = "stern_shrug_f_001",
                    flag = Flag.Move,
                    blendIn = 0.9,
                    blendOut = 0.7,
                    taskFilter = "upperbodyfixup_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_disbelief", {
    name = "Disbelief",
    menu = { react = { key = "d" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 3394,
            anims = {
                {
                    anim = "frustrated_disbelieve_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                    taskFilter = "headandneckonly_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_nod_positive", {
    name = "Nod Agree",
    menu = { react = { key = "n" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1329,
            anims = {
                {
                    anim = "positive_nod_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 0.9,
                    blendOut = 1.5,
                    taskFilter = "headandneckonly_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_headshake_empathetic", {
    name = "Head Shake",
    menu = { react = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 3400,
            anims = {
                {
                    anim = "empathise_headshake_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.7,
                    taskFilter = "headandneckonly_filter",
                },
            },
        },
    },
})

da_anims.scenario("gesture_stop", {
    name = "Stop",
    menu = { react = { key = "f" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1800,
            anims = {
                {
                    anim = "silent_defensive_punctuate_l_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("shush", {
    name = "Shush",
    menu = { react = { key = "r" } },
    when = { onMount = allow},
    dict = "script_mp@emotes@hush_your_mouth@male@unarmed@full",
    states = {
        enter = {
            role = "enter",
            await = 1300,
            anims = { { anim = "fullbody_alt_2", flag = Flag.MoveHigh, blendIn = 1, blendOut = 1.1 } },
        },
    },
})

-- ----- signals -----

da_anims.scenario("signal_stop_point_r", {
    name = "Stop, Point",
    menu = { signal_right = { key = "s" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@rt_hand",
    states = {
        enter = {
            role = "enter",
            await = 3100,
            anims = {
                {
                    anim = "bh_that_way_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 1.2,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("signal_stop_r", {
    name = "Stop",
    menu = { signal_right = { key = "x" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@rt_hand",
    states = {
        enter = {
            role = "enter",
            await = 1100,
            anims = {
                {
                    anim = "bh_that_way_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("signal_point_r", {
    name = "Point",
    menu = { signal_right = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@rt_hand",
    states = {
        enter = {
            role = "enter",
            await = 2800,
            anims = {
                {
                    anim = "bh_that_way_l_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 1.2,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("signal_come_here", {
    name = "Come Here",
    menu = { signal_right = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@john@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1300,
            anims = {
                {
                    anim = "john_neutral_comehere_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("herding_point_right", {
    name = "Point Right",
    menu = { signal_right = { key = "1" } },
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@right",
    when = { onMount = allow },
    states = {
        enter = {
            role = "enter",
            await = 2466,
            anims = {
                {
                    anim = "right_hand_point_01",
                    flag = Flag.MoveHigh,
                    blendIn = 0.9,
                    blendOut = 0.9,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- Upstream also had `hasPrimaryLongarm = false` on this one (don't wave a rifle around to signal
-- "onward"). That keyword doesn't exist yet — issue 06 deletes da_xanims' hard-coded weapon-hash
-- tables and re-derives the categories from da_lib/data, which arrives with tier 3. Until then the
-- signal is offered whatever you're holding.
da_anims.scenario("signal_onward", {
    name = "Forward, High",
    menu = { signal_right = { key = "t" } },
    when = { hasPrimaryWeapon = allow, hasSecondaryWeapon = allow, hasWeapon = allow, onMount = allow },
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@front",
    states = {
        enter = {
            role = "enter",
            await = 1100,
            anims = {
                {
                    anim = "right_hand_point_01",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("left_hand_whip", {
    name = "Forward, Low",
    menu = { signal_right = { key = "f" } },
    when = { onMount = true },
    dict = "veh_horseback@seat_saddle@generic@herding@whip@1h@front",
    states = {
        enter = {
            role = "enter",
            await = 1400,
            anims = {
                {
                    anim = "left_hand_whip_01",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 1.2,
                    taskFilter = "bonemask_head_neck_and_arms",
                },
            },
        },
    },
})

da_anims.scenario("signal_stop_point_l", {
    name = "Stop, Point",
    menu = { signal_left = { key = "s" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@lt_hand",
    states = {
        enter = {
            role = "enter",
            await = 3100,
            anims = {
                {
                    anim = "bh_that_way_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 1.2,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("signal_stop_l", {
    name = "Halt",
    menu = { signal_left = { key = "z" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@lt_hand",
    states = {
        enter = {
            role = "enter",
            await = 1100,
            anims = {
                {
                    anim = "bh_that_way_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("signal_point_l", {
    name = "Point",
    menu = { signal_left = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@lt_hand",
    states = {
        enter = {
            role = "enter",
            await = 3125,
            anims = {
                {
                    anim = "bh_that_way_r_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    blendOut = 0.9,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("herding_point_left", {
    name = "Point Left",
    menu = { signal_left = { key = "1" } },
    when = { onMount = allow },
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@left",
    states = {
        enter = {
            role = "enter",
            await = 6212,
            anims = {
                {
                    anim = "left_hand_point_01",
                    flag = Flag.MoveHigh,
                    blendIn = 0.9,
                    blendOut = 0.9,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

-- ===================== rock paper scissors =====================

local RPS = "script_mp@emotes@rock_paper_scissors@male@unarmed@full"

da_anims.scenario("rps_rock", {
    name = "Rock",
    menu = { rock_paper_scissors = { key = "r" } },
    when = { onMount = allow },
    dict = "script_mp@emotes@rock_paper_scissors@male@unarmed@full",
    states = {
        enter = {
            role = "enter",
            await = 3000,
            anims = { { anim = "fullbody", flag = Flag.MoveHigh, blendIn = 1 } },
        },
    },
})

da_anims.scenario("rps_paper", {
    name = "Paper",
    menu = { rock_paper_scissors = { key = "q" } },
    when = { onMount = allow },
    dict = "script_mp@emotes@rock_paper_scissors@male@unarmed@full",
    states = {
        enter = {
            role = "enter",
            await = 3000,
            anims = { { anim = "fullbody_alt1", flag = Flag.MoveHigh, blendIn = 1 } },
        },
    },
})

da_anims.scenario("rps_scissors", {
    name = "Scissors",
    menu = { rock_paper_scissors = { key = "s" } },
    when = { onMount = allow },
    dict = "script_mp@emotes@rock_paper_scissors@male@unarmed@full",
    states = {
        enter = {
            role = "enter",
            await = 2900,
            anims = { { anim = "fullbody_alt2", flag = Flag.MoveHigh, blendIn = 1 } },
        },
    },
})

-- "Ready" is a scenario with NO animation at all — its enter and exit are empty and its idle just
-- parks you somewhere the in-scenario menu is the three throws. It's a menu that happens to be a
-- scenario, and it ports without a special case because an empty timeline is a legal timeline.
da_anims.scenario("rps", {
    name = "Ready",
    menu = { rock_paper_scissors = { key = "z" } },
    when = { onMount = allow },
    dict = "script_mp@emotes@rock_paper_scissors@male@unarmed@full",
    states = {
        enter = { role = "enter", next = "idle", anims = {} },
        idle = {
            role = "idle",
            await = 1,
            menu = {
                { fidget = "rock", key = "r", label = "Rock" },
                { fidget = "paper", key = "q", label = "Paper" },
                { fidget = "scissors", key = "s", label = "Scissors" },
            },
            anims = { { anim = "", flag = Flag.MoveHigh, clearLayers = true } },
        },
        paper = {
            role = "fidget",
            await = 3000,
            anims = { { anim = "fullbody_alt1", flag = Flag.MoveHigh, blendIn = 2, blendOut = 1 } },
        },
        rock = {
            role = "fidget",
            await = 3000,
            anims = { { anim = "fullbody", flag = Flag.MoveHigh, blendIn = 2, blendOut = 1 } },
        },
        scissors = {
            role = "fidget",
            await = 2900,
            anims = { { anim = "fullbody_alt2", flag = Flag.MoveHigh, blendIn = 2, blendOut = 1 } },
        },
        exit = { role = "exit", anims = {} },
    },
})
