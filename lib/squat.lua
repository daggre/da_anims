-- Squatting / kneeling scenarios. Tier 1 of the port (issue 10) — ZERO Lua functions.
--
-- Only three of the seven upstream squat scenarios are here. The other four are DEFERRED, and not
-- because they're tedious: they need a prop capability the engine doesn't have yet. See the note at
-- the bottom of this file.

da_anims.scenario("kneel_attend_injured", {
    name = "Tend to Body",
    menu = { squat = { key = "b" } },
    dict = "script_story@ntv3@ig@ig12_nativewapitireaction_p2",
    states = {
        enter = {
            role = "enter",
            next = "idle",
            anims = { { anim = "enter_native_female", blendIn = 1 } },
        },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            anims = { { anim = "loop_native_female", flag = Flag.Loop } },
        },
        exit = {
            role = "exit",
            await = 3497,
            anims = { { anim = "exit_native_female", blendOut = 0.7 } },
        },
    },
})

da_anims.scenario("inspect_tracks", {
    name = "Inspect Tracks",
    menu = { squat = { key = "z" } },
    dict = "script_rc@prsn@ig@ig2_inspecttracks",
    states = {
        enter = {
            role = "enter",
            next = "idle",
            nextBlendIn = 0.5,
            await = 1512,
            anims = { { anim = "ig2_inspect_tracks_charles", blendIn = 1, blendOut = 0.5 } },
        },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            menu = {
                { fidget = "a_a", key = "w", label = "Touch Ground" },
                { fidget = "a_b", key = "d", label = "Scan Right" },
                { fidget = "a_c", key = "a", label = "Scan Left" },
            },
            anims = { { anim = "ig2_inspect_idle_charles", flag = Flag.Loop } },
        },
        a_a = { role = "fidget", await = 11528, anims = { { anim = "ig2_inspect_idle_04_charles" } } },
        a_b = { role = "fidget", anims = { { anim = "ig2_inspect_idle_02_charles" } } },
        a_c = { role = "fidget", await = 5100, anims = { { anim = "ig2_inspect_idle_03_charles" } } },
        exit = {
            role = "exit",
            await = 1100,
            anims = { { anim = "ig2_inspect_idletostand_charles", blendOut = 0.8 } },
        },
    },
})

-- The two river washes. Their one hook was "wait, then drink if you're actually in the water" —
-- now an `effects` row and a `when`, so the option is only offered when it would do something.
da_anims.scenario("world_human_wash_kneel_river_maleb", {
    name = "Wash In River",
    menu = { squat = { key = "w" } },
    dict = "amb_misc@world_human_wash_kneel_river@male_b",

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
                { fidget = "b_a", key = "t", label = "Right Thigh"    },
                { fidget = "b_b", key = "z", label = "Cheeks"         },
                { fidget = "b_c", key = "f", label = "Face"           },
                { fidget = "b_d", key = "e", label = "Right Ear"      },
                { fidget = "b_e", key = "h", label = "Hands"          },
                { fidget = "b_f", key = "w", label = "Eyes"           },
                { fidget = "b_g", key = "q", label = "Fingernails"    },
                { fidget = "b_h", key = "a", label = "Neck"           },
                { fidget = "b_i", key = "r", label = "Rinse Face"     },
                { fidget = "b_j", key = "d", label = "Rinse Mouth"    },
                { fidget = "b_k", key = "s", label = "Drink and Spit",
                  when = { inWater = true } },
                { fidget = "b_l", key = "p", label = "Armpits"        },
            },
        },
        b_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        b_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        b_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        b_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        b_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        b_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        b_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        b_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        b_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        b_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        b_k = { role    = "fidget",
                anims   = { { dict = "@idle_d", anim = "idle_k" } },
                when    = { inWater = true },
                effects = { drink = true } },
        b_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } } },
        exit = {
            role  = "exit",
            await = 1000,
            anims = { { dict = "@stand_exit", anim = "exit_back", blendOut = 1 } },
        },
    },
})

da_anims.scenario("world_human_wash_kneel_river_femaleb", {
    name = "Wash in River Engrossed",
    menu = { squat = { key = "e" } },
    dict = "amb_misc@world_human_wash_kneel_river@female_b",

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
                { fidget = "b_a", key = "t", label = "Brush Teeth"            },
                { fidget = "b_b", key = "r", label = "Rinse Mouth"            },
                { fidget = "b_c", key = "s", label = "Splash Face"            },
                { fidget = "b_d", key = "d", label = "Drink Water",
                  when = { inWater = true } },
                { fidget = "b_e", key = "h", label = "Cheeks and Collarbone"  },
                { fidget = "b_f", key = "n", label = "Upper Arms"             },
                { fidget = "b_g", key = "a", label = "Face and Neck"          },
                { fidget = "b_i", key = "f", label = "Face and Neck"          },
                { fidget = "b_j", key = "q", label = "Face and Arms"          },
                { fidget = "b_k", key = "e", label = "Face, Neck and Ears"    },
                { fidget = "b_l", key = "w", label = "Neck Thorough"          },
            },
        },
        b_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        b_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        b_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        b_d = { role    = "fidget",
                anims   = { { dict = "@idle_b", anim = "idle_d" } },
                when    = { inWater = true },
                effects = { drink = true } },
        b_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        b_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        b_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        b_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        b_i = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_i" } } },
        b_j = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_j" } } },
        b_k = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_k" } } },
        b_l = { role = "fidget", anims = { { dict = "@idle_d", anim = "idle_l" } } },
        exit = {
            role  = "exit",
            await = 1100,
            anims = { { dict = "@walk_exit", anim = "exit_back", blendOut = 1 } },
        },
    },
})

-- ===================== tending a fire (tier 2) =====================
--
-- The pair that forced two engine features, because a config could not express either one:
--
--   `spawn`  puts the log ON THE GROUND, frozen, at arm's length — you reach for it, you don't
--            conjure it into your fist. Upstream: Prop:new(propset, GetOffsetFromEntity(...)),
--            :create(), FreezeEntityPosition(true), and later Freeze(false) before attaching.
--
--   the throw on `detach`  puts the log IN the fire and the poker on the pile, rather than dropping
--            them at your feet. Upstream: Prop.Detach(p, { forceWait = 3500, distance = 1.8,
--            angle = 15 }) — launch along a heading, wait for it to settle, delete it.
--
-- Both used to live inside `onTrigger` hooks, on their own threads, with five `Citizen.Wait`s
-- between them, mutating the same `info.prop` table the queue was reading. They're rows now.

Propset.Firewood = {
    objectHash = `p_woodpiece01x`,
    bone       = "SKEL_R_Hand",
    fadeIn     = true,
    position   = vec3(0.09, 0.0, -0.13),
    rotation   = vec3(15.0, 46.0, -29.0),
}

Propset.Firepoker = {
    objectHash = `p_stickfirepoker01x`,
    bone       = "SKEL_R_Finger13",
    fadeIn     = true,
    position   = vec3(0.07, -0.02, 0.1),
    rotation   = vec3(0.0, 205.0, 0.0),
}

-- Where the log lies before you pick it up: polar, so it lands beside you whichever way you face.
local LOG_ON_GROUND = { angle = 133.5, dist = 0.708, z = -1.0, rotation = vec3(2, 80, 233) }
-- ...and where it goes: forward and slightly right, into the fire.
local INTO_THE_FIRE = { distance = 1.8, angle = 15, settle = 3500, discard = true }

da_anims.scenario("world_camp_fire_tend_sit_add_logs", {
    name = "Tend Fire",
    menu = { fire = { key = "t" }, squat = { key = "t" } },
    dict = "amb_camp@world_camp_fire_tend_sit@add_logs@male_a",
    props = { firepoker = { propset = "Firepoker" }, log = { propset = "Firewood" } },
    states = {
        enter = { role = "enter", next = "idle", anims = { { dict = "@enter", anim = "enter_front" } } },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            menu = {
                { fidget = "add_logs", key = "q", label = "Add Log" },
                { fidget = "trans_a_poke", key = "w", label = "Transition to Poke Fire" },
                { fidget = "a_a", key = "n", label = "Scratch Neck" },
                { fidget = "a_b", key = "b", label = "Wipe Brow" },
                { fidget = "a_c", key = "s", label = "Stretch" },
                { fidget = "a_d", key = "e", label = "Swat Smoke" },
            },
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        add_logs = {
            role = "fidget",
            await = 5500,
            anims = {
                {
                    dict = "amb_camp@world_camp_fire_tend_sit@poke_fire@male_a@transition_add_logs",
                    anim = "transition_add_logs_alt",
                    blendIn = 0.3,
                    blendOut = 0.6,
                },
            },
            props = {
                {
                    at = 0,
                    prop = "log",
                    spawn = LOG_ON_GROUND },
                {
                    at = 751,
                    prop = "firepoker",
                    detach = { angle = 10, discard = true, distance = 0.7, settle = 3500 },
                },
                { at = 3600, prop = "log", attach = "Firewood" },
                {
                    at = 5450,
                    prop = "log",
                    detach = INTO_THE_FIRE,
                },
            },
        },
        trans_a_poke = {
            role = "transition",
            to = "world_camp_fire_tend_sit_poke_fire",
            anims = { { dict = "@transition_poke_fire", anim = "transition_poke_fire" } },
            props = { { at = 2600, prop = "firepoker", attach = "Firepoker" } },
        },
        exit = {
            role = "exit",
            await = 3831,
            anims = { { dict = "@exit", anim = "exit_back", blendIn = 1, blendOut = 0.5 } },
        },
    },
})

da_anims.scenario("world_camp_fire_tend_sit_poke_fire", {
    name = "Poke Fire",
    menu = { fire = { key = "f" }, squat = { key = "f" } },
    dict = "amb_camp@world_camp_fire_tend_sit@poke_fire@male_a",
    props = { firepoker = { persist = true, propset = "Firepoker" }, log = { propset = "Firewood" } },
    states = {
        enter = {
            role = "enter",
            next = "idle",
            await = 5510,
            anims = {
                {
                    at = 0,
                    dict = "amb_camp@world_camp_fire_tend_sit@add_logs@male_a@enter",
                    anim = "enter_front",
                    blendIn = 1,
                },
                {
                    at = 1501,
                    dict = "amb_camp@world_camp_fire_tend_sit@add_logs@male_a@transition_poke_fire",
                    anim = "transition_poke_fire",
                    blendIn = 1,
                },
            },
            props = { { at = 3800, prop = "firepoker", attach = "Firepoker" } },
        },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            menu = {
                { fidget = "trans_logs", key = "t", label = "Transition to Tend Fire" },
                { fidget = "poke_a", key = "b", label = "Blow On Fire" },
                { fidget = "poke_b", key = "q", label = "Prod Fire" },
                { fidget = "poke_c", key = "s", label = "Smokey Fire" },
                { fidget = "poke_d", key = "e", label = "Prod and Look" },
            },
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
        },
        poke_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        poke_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        poke_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        poke_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        trans_logs = {
            role = "transition",
            to = "world_camp_fire_tend_sit_add_logs",
            await = 5600,
            anims = {
                {
                    dict = "@transition_add_logs",
                    anim = "transition_add_logs_alt",
                    blendIn = 0.7,
                },
            },
            props = {
                { at = 0, prop = "log", spawn = LOG_ON_GROUND },
                {
                    at = 751,
                    prop = "firepoker",
                    detach = { angle = 10, discard = true, distance = 0.7, settle = 3500 },
                },
                { at = 3500, prop = "log", attach = "Firewood" },
                {
                    at = 5500,
                    prop = "log",
                    detach = INTO_THE_FIRE,
                },
            },
        },
        exit = {
            role = "exit",
            await = 5645,
            anims = { { dict = "@exit", anim = "exit_back", blendIn = 1, blendOut = 0.6 } },
            props = {
                {
                    at = 564,
                    prop = "firepoker",
                    detach = { angle = 15, discard = true, distance = 1.2, settle = 13500 },
                },
            },
        },
    },
})

-- ===================== throwing =====================
--
-- Deferred in Phase 1 on the theory that "the rock is a projectile with a flight, and the engine's
-- `detach` is a put-it-down-hard". THAT WAS WRONG, and the port is the proof: upstream's throw is
--
--     Prop.Detach(rock, { velocity = 10.0, angle = -2, distance = 25 })
--
-- and `Prop:detach` implements it as `SetEntityVelocity(x, y, velocity)` with `x,y` from
-- `TranslateCartesian(distance, heading - angle)` — the identical three lines the entity registry's
-- `detach` row already runs. `distance` was never a distance; it's the horizontal speed. So the
-- engine owed this nothing: no launch primitive, no target. It's a prop row.
--
-- The one thing that did NOT survive is upstream's random skip angle
-- (`math.min(math.random(-30,5), math.random(-20,5))`) — a config is data, and dice are not data.
-- The skip throws at a fixed shallow angle. If we want variance it belongs in the schema as a
-- range, not as a closure in a tier-1 file.

Propset.Rock = {
    -- Held in the fingers, not the palm — it's the throwing grip.
    Throw = {
        objectHash = `p_rockthrow01x`,
        bone       = "SKEL_R_Finger12",
        position   = vec3(0.01, -0.06, 0.03),
        rotation   = vec3(6.0, 186.0, 0.0),
    },
}

da_anims.scenario("throw_rock", {
    name  = "Throw a Rock",
    menu  = { squat = { key = "r" } },
    props = { rock = { propset = "Rock.Throw" } },

    states = {
        -- Upstream: enter -> kneel_to_stand -> pickup_rock, three states to schedule two offsets.
        enter = {
            role  = "enter",
            anims = {
                { at = 0,    dict = "script_common@shared_scenarios@kneel@rummage@male_a@stand_enter",
                  anim = "enter_back_lf" },
                { at = 2300, dict = "ai_react@breakouts@player@kneel_r_down@slow",
                  anim = "breakout_slow_front", hold = 1000, blendIn = 1.0 },
                { at = 2500, dict = "amb_camp@world_camp_jack_throws_rocks_ledge@idle_a",
                  anim = "idle_c", flag = Flag.Move, blendIn = 1.0 },
            },
            props = { { prop = "rock", at = 2700, attach = true } },
            await = 2900,
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { {
                dict = "amb_misc@world_human_eat_apple@male_a@base",
                anim = "base",
                flag = Flag.MoveLoop,
                taskFilter = "headneckandrightarm_filter",
            } },
            guard = { canRun = false, canClimb = false },
            menu  = {
                { fidget = "throw", key = "t", label = "Throw Rock" },
                { fidget = "skip",  key = "s", label = "Skip Rock"  },
            },
        },

        -- The launch: a detach row with a heading and a speed. `discard` deletes it once it stops.
        throw = {
            role  = "fidget",
            anims = { { dict = "amb_camp@world_camp_jack_throws_rocks_ledge@idle_a", anim = "idle_c",
                        flag = Flag.Move, blendIn = 0.5 } },
            props = {
                { prop = "rock", at = 500,  attach = true },
                { prop = "rock", at = 2800, detach = { velocity = 10.0, angle = -2, distance = 25,
                                                       settle = 1000, discard = true } },
            },
            await = 3200,
            next  = "exit",
        },

        skip = {
            role  = "fidget",
            anims = { { dict = "amb_misc@world_human_skip_rocks@male_a@wip_base", anim = "wip_base",
                        flag = Flag.Move, blendIn = 0.5 } },
            props = { { prop = "rock", at = 1600, detach = { velocity = 1.7, angle = -12,
                                                             distance = 25, settle = 1000,
                                                             discard = true } } },
            await = 2200,
            next  = "exit",
        },

        exit = {
            role  = "exit",
            anims = { {
                dict = "amb_misc@world_human_eat_apple@male_a@exit",
                anim = "exit",
                taskFilter = "headneckandrightarm_filter",
                flag = Flag.Move,
            } },
            props = { { prop = "rock", at = 650, detach = { velocity = 0.2, settle = 600,
                discard = true } } },
            await = "auto",
        },
    },
})

-- STILL DEFERRED, with reasons:
--
--   throw_snowball
--     Gated on `inSnow`, which no longer exists: per the PRD (§8) "am I in the snow?" has no entity
--     to act on, so it wants a polyzone CONDITION provider (`inSnowZone`) that doesn't exist yet.
--     Until it does, the keyword is absent and the scenario would never appear anyway.
