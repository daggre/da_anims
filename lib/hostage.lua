-- Hostage / surrender poses. Tier 3 of the port (issue 10).
--
-- This is the file the PRD points at when it says transitions are "a directed graph with arbitrary
-- edges, declared on the source" — not a group, not a mutually-reachable set. Upstream had already
-- arrived at the one-idle shape by hand: seven separate entries, each with a single idle, wired to
-- each other by `animLibName`. It ports almost literally.
--
--   handsup  <->  handsup_high  <->  handsup_relax        (and handsup/high -> hands_on_head_kneel,
--                                                           which has no edge back)
--   hands_tied  <->  hands_tied_kneel  <->  hands_tied_sit
--
-- Only four of the seven appear in the menu. The rest are reachable ONLY through a transition —
-- you don't pick "hands up, but higher" from a folder, you're already standing there with your
-- hands up and you raise them.
--
-- Two of the tied bridges are scaffold chains in miniature — going from kneeling to sitting means
-- standing up FIRST, then sitting down, which upstream spelled as a transition state that pointed
-- at another state that pointed at the idle. Here it's one state with two anim rows.

local HOSTAGE = "mini_hostage"
local BUSTED  = "mech_busted@unapproved"
local HANDSUP = "mech_loco_f@generic@reaction@handsup@unarmed@normal"
local TOUGH   = "mech_loco_m@generic@reaction@handsup@unarmed@tough"
local HIGH    = "script_proc@robberies@shop@rhodes@gunsmith@inside_upstairs"

-- ===================== hands up =====================

da_anims.scenario("handsup", {
    name = "Hands Up",
    menu = { hostage = { key = "h" } },
    when = { onMount = allow },
    dict = "mech_loco_f@generic@reaction@handsup@unarmed@normal",
    defaults = { flag = Flag.MoveHigh },
    states = {
        enter = {
            role = "enter",
            next = "idle",
            anims = { { anim = "intro", blendIn = 1, rate = 0.7 } },
        },
        idle = {
            role = "idle",
            menu = {
                { fidget = "trans_relax", key = "r", label = "Relax" },
                { fidget = "trans_high", key = "h", label = "High" },
                { fidget = "trans_handshead", key = "z", label = "Hands On Head Kneel" },
            },
            anims = { { anim = "loop", flag = Flag.MoveHighLoop } },
        },
        trans_handshead = {
            role = "transition",
            to = "hands_on_head_kneel",
            await = 3500,
            anims = {
                {
                    dict = "mech_busted@unapproved",
                    anim = "idle_2_hands_up",
                    flag = 0,
                    blendIn = 1.4,
                },
                {
                    at = 2013,
                    dict = "mech_busted@unapproved",
                    anim = "idle_a",
                    flag = Flag.Move,
                    blendIn = 1.4,
                },
            },
        },
        trans_high = {
            role = "transition",
            to = "handsup_high",
            nextBlendIn = 0.75,
            anims = {
                {
                    dict = HIGH,
                    anim = "handsup_register_owner",
                    blendIn = 0.7,
                },
            },
            await = 50,
        },
        trans_relax = {
            role = "transition",
            to = "handsup_relax",
            anims = {
                {
                    dict = "mech_loco_m@generic@reaction@handsup@unarmed@tough",
                    anim = "loop",
                    blendIn = 0.7,
                },
            },
        },
        exit = { role = "exit", await = 1000, anims = { { anim = "outro", blendIn = 1, rate = 1.3 } } },
    },
})

-- Reachable only from `handsup` / `handsup_relax` — no `menu`, so it never shows in the tree.
da_anims.scenario("handsup_high", {
    name = "Hands Up High",
    when = { onMount = allow },
    dict = HANDSUP,

    defaults = { flag = Flag.MoveHigh },

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "intro", blendIn = 1.0, rate = 0.7 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = HIGH, anim = "handsup_register_owner", flag = Flag.MoveHighLoop } },
            menu  = {
                { fidget = "trans_relax",     key = "r", label = "Relax"               },
                { fidget = "trans_handsup",   key = "a", label = "Close"               },
                { fidget = "trans_handshead", key = "z", label = "Hands On Head Kneel" },
            },
        },
        trans_relax = {
            role  = "transition", to = "handsup_relax",
            anims = { { dict = TOUGH, anim = "loop", blendIn = 0.7 } },
            await = 100,
            nextBlendIn = 0.5,
        },
        trans_handsup = {
            role  = "transition", to = "handsup",
            anims = { { anim = "loop", blendIn = 0.7 } },
            await = 100,
            nextBlendIn = 0.5,
        },
        trans_handshead = {
            role  = "transition", to = "hands_on_head_kneel",
            anims = { { dict = BUSTED, anim = "idle_2_hands_up", blendIn = 1.4, flag = 0 } },
            await = 2800,
        },
        exit = {
            role  = "exit",
            anims = { { anim = "outro", blendIn = 1.0, rate = 1.3 } },
            await = "auto",
        },
    },
})

da_anims.scenario("handsup_relax", {
    name = "Hands Up Tough",
    when = { onMount = allow },
    dict = TOUGH,

    defaults = { flag = Flag.MoveHigh },

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "intro", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "loop", flag = Flag.MoveHighLoop } },
            menu  = {
                { fidget = "trans_high",    key = "h", label = "High"  },
                { fidget = "trans_handsup", key = "a", label = "Close" },
            },
        },
        trans_high = {
            role  = "transition", to = "handsup_high",
            anims = { { dict = HIGH, anim = "handsup_register_owner", blendIn = 0.7 } },
        },
        trans_handsup = {
            role  = "transition", to = "handsup",
            anims = { { dict = HANDSUP, anim = "loop", blendIn = 0.7 } },
        },
        exit = {
            role  = "exit",
            anims = { { anim = "outro", blendIn = 1.0 } },
            await = "auto",
        },
    },
})

-- ===================== hands on head =====================

da_anims.scenario("hands_on_head_kneel", {
    name = "Hands On Head Kneel",
    menu = { hostage = { key = "z" } },
    dict = "mech_busted@unapproved",
    states = {
        enter = {
            role = "enter",
            next = "idle",
            nextBlendIn = 0.8,
            await = 4000,
            anims = { { anim = "idle_2_hands_up", blendIn = 1 } },
        },
        idle = {
            role = "idle",
            guard = { canClimb = false, canJump = false, canRun = false },
            anims = { { anim = "idle_a", flag = Flag.Loop } },
            menu  = {
                { fidget = "trans_handsup", key = "s", label = "Stand" },
            },
        },
        trans_handsup = {
            role = "transition",
            to = "handsup",
            await = 1900,
            anims = {
                { anim = "hands_up_2_idle" },
                {
                    at = 72,
                    dict = "mech_loco_f@generic@reaction@handsup@unarmed@normal",
                    anim = "loop",
                    flag = Flag.MoveHigh,
                    blendIn = 0.6,
                },
            },
        },
        exit = {
            role = "exit",
            await = "auto",
            anims = { { anim = "hands_up_2_idle", blendIn = 0.5 } },
        },
    },
})

-- The same anims as the kneel, but layered: you keep walking with your hands on your head.
da_anims.scenario("hands_on_head", {
    name = "Hands On Head",
    menu = { hostage = { key = "x" } },
    dict = "mech_busted@unapproved",
    defaults = { flag = Flag.MoveHigh },
    states = {
        enter = {
            role = "enter",
            next = "idle",
            await = 2800,
            anims = { { anim = "idle_2_hands_up", blendIn = 1 } },
        },
        idle = { role = "idle", anims = { { anim = "idle_a", flag = Flag.MoveHighLoop } } },
        exit = {
            role = "exit",
            await = "auto",
            anims = { { anim = "hands_up_2_idle", blendIn = 0.6 } },
        },
    },
})

-- ===================== hands tied =====================

da_anims.scenario("hands_tied", {
    name = "Hands Tied",
    menu = { hostage = { key = "t" } },
    dict = "mini_hostage",
    states = {
        enter = {
            role = "enter",
            next = "idle",
            await = 1000,
            anims = { { anim = "gped_host_sit_idl", flag = Flag.Move, blendIn = 1 } },
        },
        idle = {
            role = "idle",
            menu = {
                { fidget = "trans_knl", key = "z", label = "Kneel" },
                { fidget = "trans_sit", key = "s", label = "Sit" },
            },
            anims = { { anim = "gped_host_sit_idl", flag = Flag.MoveLoop } },
        },
        trans_knl = {
            role = "transition",
            to = "hands_tied_kneel",
            anims = { { anim = "gped_host_knl_pre", blendIn = 0.7 } },
        },
        trans_sit = {
            role = "transition",
            to = "hands_tied_sit",
            anims = { { anim = "gped_host_sit_pre" } },
        },
        exit = {
            role = "exit",
            await = 500,
            anims = { { anim = "gped_host_sit_pst", flag = Flag.UpperBody, blendOut = 0.65 } },
        },
    },
})

da_anims.scenario("hands_tied_kneel", {
    name = "Hands Tied Kneeling",
    dict = HOSTAGE,

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "gped_host_knl_pre", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "gped_host_knl_idl", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "trans_std", key = "q", label = "Stand" },
                { fidget = "trans_sit", key = "s", label = "Sit"   },
            },
        },
        trans_std = {
            role  = "transition", to = "hands_tied",
            anims = { { anim = "gped_host_knl_stn" } },
        },
        -- Kneeling -> sitting means standing up first. TWO rows on one state; upstream this was
        -- `trans_sit` -> `a_sit` -> `idle_sit`, a scaffold state whose only job was to schedule the
        -- second anim 3s later.
        trans_sit = {
            role  = "transition", to = "hands_tied_sit",
            anims = {
                { at = 0,    anim = "gped_host_knl_stn" },
                { at = 3000, anim = "gped_host_sit_pre" },
            },
            await = 6000,
        },
        exit = {
            role  = "exit",
            anims = { { anim = "gped_host_knl_pst" } },
            await = "auto",
        },
    },
})

da_anims.scenario("hands_tied_sit", {
    name = "Hands Tied Sit",
    dict = HOSTAGE,

    states = {
        enter = {
            role  = "enter",
            anims = { { anim = "gped_host_sit_pre", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "gped_host_sit_idl", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "trans_std", key = "q", label = "Stand" },
                { fidget = "trans_knl", key = "z", label = "Kneel" },
            },
        },
        trans_std = {
            role  = "transition", to = "hands_tied",
            anims = { { anim = "gped_host_sit_stn" } },
        },
        -- Sitting -> kneeling: stand, then kneel. The same collapse, the other way round.
        trans_knl = {
            role  = "transition", to = "hands_tied_kneel",
            anims = {
                { at = 0,    anim = "gped_host_sit_stn" },
                { at = 5500, anim = "gped_host_knl_pre" },
            },
            await = 8000,
        },
        exit = {
            role  = "exit",
            anims = { { anim = "gped_host_sit_pst" } },
            await = "auto",
        },
    },
})
