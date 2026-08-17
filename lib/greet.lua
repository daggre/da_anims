-- Greetings: waves, hat tips, salutes. Tier 1 of the port (issue 10) — ZERO Lua functions.
--
-- Fifteen one-shot gestures, every one of them an upper-body layer you can throw while walking or
-- riding (`onMount = allow`, which `da_anims.gesture` supplies by default). Three folders under
-- `gesture`: wave, greet, salute.

-- ===================== wave =====================

da_anims.scenario("greet_subtle_left", {
    name = "Subtle Wave Left",
    menu = { wave = { key = "z" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1200,
            anims = {
                {
                    anim = "greet_bored_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("greet_subtle_right", {
    name = "Subtle Wave Right",
    menu = { wave = { key = "x" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1200,
            anims = {
                {
                    anim = "greet_bored_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("greet_cocky_left", {
    name = "Wave Low Left",
    menu = { wave = { key = "a" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1600,
            anims = {
                {
                    anim = "greet_cocky_l_003",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("greet_cocky_right", {
    name = "Wave Low Right",
    menu = { wave = { key = "d" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1400,
            anims = {
                {
                    anim = "greet_cocky_r_003",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("wave_left", {
    name = "Wave Left",
    menu = { wave = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1200,
            anims = {
                {
                    anim = "greet_happy_l_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandleftarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("wave_right", {
    name = "Wave Right",
    menu = { wave = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 1300,
            anims = {
                {
                    anim = "greet_happy_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- The no_hat variant of the hat tip: hand comes up, but there's nothing to touch, so it reads as a
-- nod with a wave.
da_anims.scenario("nod_wave_right", {
    name = "Nod And Wave",
    menu = { wave = { key = "w" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@no_hat",
    states = {
        enter = {
            role = "enter",
            await = 2400,
            anims = {
                {
                    anim = "greet_hat_tip_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- ===================== greet =====================

da_anims.scenario("ack_chin_up", {
    name = "Chin Up",
    menu = { greet = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1600,
            anims = {
                {
                    anim = "aknwoledge_tough_chin_up_f_001",
                    flag = Flag.MoveHigh,
                    blendIn = 0.8,
                    taskFilter = "headandneckonly_filter",
                },
            },
        },
    },
})

da_anims.scenario("hat_tip_slow", {
    name = "Tip Hat",
    menu = { greet = { key = "t" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2200,
            anims = {
                {
                    anim = "greet_hat_tip_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- Same anim and the same 1700ms as hat_tip_slow. Upstream shipped both under separate keys and they
-- are, today, indistinguishable — kept at parity rather than quietly deleted.
da_anims.scenario("hat_tip_quick", {
    name = "Tip Hat Casual",
    menu = { greet = { key = "r" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker",
    states = {
        enter = {
            role = "enter",
            await = 2200,
            anims = {
                {
                    anim = "greet_hat_tip_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

-- The one gesture on plain UpperBody rather than MoveHigh: head and neck only, 200ms — a nod so
-- small it doesn't need the spine mask.
da_anims.scenario("greet_subtle_nod", {
    name = "Nod Once",
    menu = { greet = { key = "g" } },
    when = { onMount = allow },
    dict = "ai_gestures@arthur@standing@speaker@no_hat",
    states = {
        enter = {
            role = "enter",
            await = 1100,
            anims = {
                {
                    anim = "greet_hat_tip_l_004",
                    flag = Flag.UpperBody,
                    blendIn = 1,
                    taskFilter = "headandneckonly_filter",
                },
            },
        },
    },
})

-- ===================== salute =====================

da_anims.scenario("salute_point", {
    name = "Salute Point",
    menu = { salute = { key = "e" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1800,
            anims = {
                {
                    anim = "silent_casual_salute_r_001",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("salute_brim", {
    name = "Salute Hat Brim",
    menu = { salute = { key = "b" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1600,
            anims = {
                {
                    anim = "silent_casual_salute_r_002",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("salute_look_down", {
    name = "Salute Casual",
    menu = { salute = { key = "q" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1300,
            anims = {
                {
                    anim = "silent_casual_salute_r_003",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})

da_anims.scenario("salute_hat_touch", {
    name = "Salute Touch",
    menu = { salute = { key = "t" } },
    when = { onMount = allow },
    dict = "ai_gestures@gen_male@standing@silent",
    states = {
        enter = {
            role = "enter",
            await = 1800,
            anims = {
                {
                    anim = "silent_neutral_hat_tip_r_004",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
        },
    },
})
