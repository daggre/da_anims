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
            await = 100,
        },
    },
})

-- ===================== one-shot gestures =====================
--
-- `da_anims.gesture(id, name, tags, cfg)` (see api_cl_ctl) builds the one-anim-no-idle scenario
-- these all are. It runs at load and leaves no function behind in the registered scenario.

local gesture = da_anims.gesture

local ARTHUR = "ai_gestures@arthur@standing@speaker"
local JOHN   = "ai_gestures@john@standing@speaker"
local MALE   = "ai_gestures@gen_male@standing@speaker"
local FEMALE = "ai_gestures@gen_female@standing@speaker"
local BH_R   = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@rt_hand"
local BH_L   = "ai_gestures@gen_male@standing@silent@script@bounty_hunters@lt_hand"

local RIGHT_ARM = "headneckandrightarm_filter"
local LEFT_ARM  = "headneckandleftarm_filter"

-- ----- talk: negative -----

gesture("gesticulate_angry_punctuate1", "Open arms", { talk_negative = "q" }, {
    dict = "ai_gestures@arthur@standing@speaker@rt_hand", anim = "aggressive_punctuate_f_001",
    await = 1000 })

gesture("gesticulate_apology", "My Bad", { talk_negative = "b" }, {
    dict = "ai_gestures@arthur@standing@speaker@rt_hand", anim = "mild_apologies_f_001",
    await = 1000 })

gesture("gesticulate_point_disagree", "Wait, No", { talk_negative = "w" }, {
    dict = "ai_gestures@arthur@standing@speaker@rt_hand@prop_rt", anim = "stern_punctuate_f_001",
    await = 1400 })

gesture("gesture_angry_point", "Angry Point", { talk_negative = "x" }, {
    dict = ARTHUR, anim = "angry_point_r_002", await = 1500, taskFilter = RIGHT_ARM })

gesture("gesture_move_along", "Go Away", { talk_negative = "g" }, {
    dict = ARTHUR, anim = "annoyed_dismiss_l_003", await = 700, taskFilter = LEFT_ARM })

gesture("gesture_subtle_left", "On One Hand", { talk_negative = "1", talk_positive = "1" }, {
    dict = ARTHUR, anim = "confused_punctuate_l_002", await = 1500 })

gesture("gesture_subtle_right", "On The Other Hand", { talk_negative = "2", talk_positive = "2" }, {
    dict = ARTHUR, anim = "confused_punctuate_r_002", await = 1500 })

gesture("gesture_defeated", "Give up", { talk_negative = "a" }, {
    dict = ARTHUR, anim = "frustrated_punctuate_f_006", await = 800 })

-- The handful with no `condition` upstream keep the default gate: on foot only.
gesture("gesture_confused", "Confused", { talk_negative = "z", react = "z" }, {
    dict = "ai_gestures@gen_female@standing@no_english", anim = "guarma_confused_what_f_002",
    await = 800, when = {} })

gesture("gesture_disagree", "Not Part Of This", { talk_negative = "v" }, {
    dict = ARTHUR, anim = "negative_disagree_f_001", await = 2000 })

gesture("gesture_point_self", "Point Self", { talk_negative = "3" }, {
    dict = JOHN, anim = "john_negative_pointself_r_001", await = 2000, taskFilter = RIGHT_ARM })

gesture("gesture_dismiss", "Nod Disbelief", { talk_negative = "d" }, {
    dict = ARTHUR, anim = "frustrated_dismiss_r_001", await = 2100, taskFilter = RIGHT_ARM })

gesture("gesture_pleading", "Explain Pleading", { talk_negative = "4" }, {
    dict = "script_story@trn1@ig@trn1_walk_and_talk",
    anim = "athr_dtch_02_desperate_foolish_dutch", await = 3000 })

gesture("gesticulate_defensive_appease", "Appease", { talk_negative = "e" }, {
    dict = ARTHUR, anim = "defensive_appease_f_001", await = 1100 })

-- ----- talk: positive -----

gesture("gesticulate_neutral_appease", "Hands Explain", { talk_positive = "q" }, {
    dict = ARTHUR, anim = "neutral_appease_f_003", await = 1800 })

gesture("gesticulate_point_defer", "Point Defer", { talk_positive = "d" }, {
    dict = "ai_gestures@arthur@standing@speaker@rt_hand@prop_rt", anim = "neutral_punctuate_r_018",
    await = 1500, taskFilter = RIGHT_ARM })

gesture("gesture_thank", "Thank you!", { talk_positive = "t" }, {
    dict = MALE, anim = "thank_you_f_002", await = 2000 })

gesture("gesture_punctuate1", "Punctuate Quick", { talk_positive = "w" }, {
    dict = ARTHUR, anim = "positive_punctuate_r_010", await = 700, taskFilter = RIGHT_ARM })

gesture("gesture_pointdown", "Point Down", { talk_positive = "a" }, {
    dict = ARTHUR, anim = "stern_pointdown_l_001", await = 1000, taskFilter = LEFT_ARM })

gesture("gesture_lefthand", "Explain Left", { talk_positive = "e" }, {
    dict = ARTHUR, anim = "stern_punctuate_l_002", await = 2000, taskFilter = LEFT_ARM })

gesture("gesture_righthand", "Explain Right", { talk_positive = "r" }, {
    dict = ARTHUR, anim = "stern_punctuate_r_002", await = 2000, taskFilter = RIGHT_ARM })

gesture("gesture_right_tilthead", "Gesture Right Linger", { talk_positive = "z" }, {
    dict = ARTHUR, anim = "stern_punctuate_r_006", await = 1500, taskFilter = RIGHT_ARM })

-- The long one: seven seconds of walk-and-talk, and the only gesture on plain `Move` (it keeps the
-- lower spine, so the walk reads differently).
gesture("longgesture_finger_right", "Right Pointer Long", { talk_positive = "v" }, {
    dict = "script_story@sen1@ig@ig1_walk_to_horses", anim = "josiah_walk'n'talk",
    await = 7000, flag = Flag.Move, taskFilter = RIGHT_ARM, when = {} })

-- ----- react -----

gesture("react_disgusted", "Scowl Scoff", { react = "x" }, {
    dict = "ai_react@react_look_layers@base_emotions@generic@male_a@idle_b", anim = "idle_e",
    await = 4000 })

gesture("gesture_shrug", "Shrug", { react = "s", talk_negative = "s" }, {
    dict = JOHN, anim = "john_neutral_shrug_f_001", await = 1000 })

gesture("gesture_shrug_stern", "Stern Shrug", { react = "t", talk_negative = "t" }, {
    dict = FEMALE, anim = "stern_shrug_f_001", await = 400 })

gesture("gesture_disbelief", "Disbelief", { react = "d" }, {
    dict = ARTHUR, anim = "frustrated_disbelieve_l_001", await = 400 })

-- No `await`: the queue blocks until the anim itself finishes (the default), which is the honest
-- answer for a nod nobody timed.
gesture("gesture_nod_positive", "Nod Agree", { react = "n" }, {
    dict = MALE, anim = "positive_nod_f_001" })

gesture("gesture_headshake_empathetic", "Head Shake", { react = "q" }, {
    dict = MALE, anim = "empathise_headshake_f_001", await = 2300, taskFilter = "headonly_filter" })

gesture("gesture_stop", "Stop", { react = "f" }, {
    dict = "ai_gestures@gen_male@standing@silent", anim = "silent_defensive_punctuate_l_002",
    await = 1000, taskFilter = LEFT_ARM })

gesture("shush", "Shush", { react = "r" }, {
    dict = "script_mp@emotes@hush_your_mouth@male@unarmed@full", anim = "fullbody_alt_2",
    await = 1000, when = {} })

-- ----- signals -----

gesture("signal_stop_point_r", "Stop, Point", { signal_right = "s" }, {
    dict = BH_R, anim = "bh_that_way_l_001", await = 2500, taskFilter = RIGHT_ARM })

-- Same anim as above, cut short: the point never lands, so it reads as a flat "stop".
gesture("signal_stop_r", "Stop", { signal_right = "x" }, {
    dict = BH_R, anim = "bh_that_way_l_001", await = 750, taskFilter = RIGHT_ARM })

gesture("signal_point_r", "Point", { signal_right = "e" }, {
    dict = BH_R, anim = "bh_that_way_l_002", await = 1800, taskFilter = RIGHT_ARM })

gesture("signal_stop_point_l", "Stop, Point", { signal_left = "s" }, {
    dict = BH_L, anim = "bh_that_way_r_001", await = 2500, taskFilter = LEFT_ARM })

gesture("signal_stop_l", "Halt", { signal_left = "z" }, {
    dict = BH_L, anim = "bh_that_way_r_001", await = 750, taskFilter = LEFT_ARM })

gesture("signal_point_l", "Point", { signal_left = "e" }, {
    dict = BH_L, anim = "bh_that_way_r_002", await = 1800, taskFilter = LEFT_ARM })

gesture("signal_come_here", "Come Here", { signal_right = "q" }, {
    dict = JOHN, anim = "john_neutral_comehere_r_001", await = 1000, taskFilter = RIGHT_ARM })

gesture("nod_point_back_right", "Nod Back Right", { signal_right = "d" }, {
    dict = MALE, anim = "neutral_nod_br_001", await = 500, taskFilter = RIGHT_ARM, when = {} })

gesture("nod_point_back_left", "Nod Back Left", { signal_left = "d" }, {
    dict = MALE, anim = "neutral_nod_bl_001", await = 500, taskFilter = LEFT_ARM, when = {} })

-- The herding signals are saddle anims. They play on foot too (upstream allowed it), and they're
-- what you actually use to move cattle.
gesture("herding_point_right", "Point Right", { signal_right = "1" }, {
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@right", anim = "right_hand_point_01",
    blendIn = 0.5, taskFilter = RIGHT_ARM })

gesture("herding_point_left", "Point Left", { signal_left = "1" }, {
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@left", anim = "left_hand_point_01",
    blendIn = 0.5, taskFilter = LEFT_ARM })

-- Upstream also had `hasPrimaryLongarm = false` on this one (don't wave a rifle around to signal
-- "onward"). That keyword doesn't exist yet — issue 06 deletes da_xanims' hard-coded weapon-hash
-- tables and re-derives the categories from da_lib/data, which arrives with tier 3. Until then the
-- signal is offered whatever you're holding.
gesture("signal_onward", "Forward, High", { signal_right = "t" }, {
    dict = "veh_horseback@seat_saddle@generic@herding@point@1h@front", anim = "right_hand_point_01",
    await = 500, taskFilter = RIGHT_ARM,
    when = { onMount = allow, hasWeapon = allow,
             hasPrimaryWeapon = allow, hasSecondaryWeapon = allow } })

gesture("left_hand_whip", "Forward, Low", { signal_right = "f" }, {
    dict = "veh_horseback@seat_saddle@generic@herding@whip@1h@front", anim = "left_hand_whip_01",
    await = 800, taskFilter = "bonemask_head_neck_and_arms",
    when = { onMount = true } })

-- ===================== rock paper scissors =====================

local RPS = "script_mp@emotes@rock_paper_scissors@male@unarmed@full"

gesture("rps_rock",     "Rock",     { rock_paper_scissors = "r" }, { dict = RPS, anim = "fullbody"      })
gesture("rps_paper",    "Paper",    { rock_paper_scissors = "q" }, { dict = RPS, anim = "fullbody_alt1" })
gesture("rps_scissors", "Scissors", { rock_paper_scissors = "s" }, { dict = RPS, anim = "fullbody_alt2" })

-- "Ready" is a scenario with NO animation at all — its enter and exit are empty and its idle just
-- parks you somewhere the in-scenario menu is the three throws. It's a menu that happens to be a
-- scenario, and it ports without a special case because an empty timeline is a legal timeline.
da_anims.scenario("rps", {
    name = "Ready",
    menu = { rock_paper_scissors = { key = "z" } },
    when = MOUNTED,
    dict = RPS,

    states = {
        enter = { role = "enter", anims = {}, next = "idle" },
        idle  = {
            role  = "idle",
            anims = {},
            menu  = {
                { fidget = "rock",     key = "r", label = "Rock"     },
                { fidget = "paper",    key = "q", label = "Paper"    },
                { fidget = "scissors", key = "s", label = "Scissors" },
            },
        },
        rock     = { role = "fidget", anims = { { anim = "fullbody",      flag = Flag.MoveHigh } } },
        paper    = { role = "fidget", anims = { { anim = "fullbody_alt1", flag = Flag.MoveHigh } } },
        scissors = { role = "fidget", anims = { { anim = "fullbody_alt2", flag = Flag.MoveHigh } } },
        exit     = { role = "exit",   anims = {} },
    },
})
