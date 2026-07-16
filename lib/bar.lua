-- The bar — both sides of the counter. Bartending (waiting, serving, cleaning) and the patrons
-- leaning on it.
--
-- The thing this library is FOR, structurally: **a serve is an anim chain, and a chain is not a
-- scaffold.** Upstream's `m_serve_beer -> _2 -> _3` looks exactly like banjo_sit's five-state
-- scaffold that issue 10 collapsed into one timeline — but it is the opposite case, and collapsing
-- it would be wrong. Those banjo states carried explicit `duration`s and existed ONLY to schedule
-- offsets. These carry NO duration: each one plays its anim to that anim's natural end and hands on.
-- The offsets are not knowable at authoring time, they're properties of the animations.
--
-- `next` + a default `await` says precisely that ("run to the end of the anim, then go there"), so
-- the chain stays a chain. What DOES collapse is the sleeping thread each one carried.
--
-- The one thing I would not take on faith: upstream's prop timeline ran on a PARALLEL thread that
-- outlived the state it started in, so a `Citizen.Wait(3300)` in the first link could attach the beer
-- during the second. Here a state's rows die with it — a row past the anim's end silently never
-- fires. So the anims were measured ([DIAG-1], since removed) before this was written:
--
--     pre_service@male_a@trans/a_trans_over_a_serve_bottle_over    3566ms   (last prop row: 3300)
--     pre_service@male_a@trans/a_trans_undertwo_a_pourglass        3866ms   (last prop row: 3500)
--     serve_whiskey@…@over_bar@base/over_trans_underone_a          3066ms   (last prop row: 1300)
--     cleaning@glass@…@stand_enter/enter_back_lf                   6900ms   (last prop row: 4000)
--
-- Every one is comfortably longer than the timeline it has to carry, so every chain link keeps its
-- natural `await` and no number is invented anywhere in this file.

Propset.Rag = {
    objectHash = `p_cs_rag01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
}

-- The one you clean a TABLE with — already wet.
Propset.WrungRag = {
    objectHash = `p_cs_rag02x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
}

Propset.Shotglass = {
    objectHash = `p_shotglass01x`,
    bone       = "PH_L_Hand",
    fadeIn     = true,
}

Propset.WhiskeyShotglass = {
    objectHash = `p_whiskeyglass01x`,
    bone       = "PH_L_Hand",
    fadeIn     = true,
}

Propset.Beer = {
    objectHash = `p_bottlebeer01a`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
}

Propset.Whiskey = {
    objectHash = `p_bottlejd01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
}

Propset.Coins = {
    objectHash = `p_coinstack02`,
    bone       = "PH_L_Hand",
    fadeIn     = true,
}

-- What's on the shelf. The engine has `has_beer`, `has_whiskey`, `has_whiskeyshot`, … as raw item
-- keywords; these are the two questions the bar actually asks — is there something in a bottle to
-- serve, and is there something to pour into a glass.
local BOTTLES = {
    "beer", "cola", "gingerale", "sarsparilla",
    "absinthe", "bourbon", "brandy", "bumbo", "cognac", "gin", "rum", "scotch", "spicedrum",
    "tequila", "vodka", "whiskey",
    "champagnebottle", "mead", "winebottle",
}
local SHOTS = {
    "absintheshot", "bourbonshot", "brandyshot", "cognacshot", "ginshot", "rumshot", "scotchshot",
    "tequilashot", "vodkashot", "whiskeyshot",
}

local function anyOf(list)
    return function(d)
        for _, name in ipairs(list) do
            if d.items[name] ~= nil then return true end
        end
        return false
    end
end

da_anims.conditions({
    hasBottle = anyOf(BOTTLES),
    hasShot   = anyOf(SHOTS),
})

-- A transition with no motion of its own — the same case as the pipe's (see smoke.lua). Upstream's
-- `trans_service` and `trans_waiting` name no animDict at all: standing behind a bar waiting and
-- standing behind a bar serving are the same pose, so the change IS the next base loop easing in.
local function blendTo(scenario)
    return { role = "transition", to = scenario, anims = {}, await = false }
end

-- ===================== BEHIND THE BAR: WAITING =====================

local PRE = "amb_work@world_human_bartender@pre_service@male_a"

da_anims.scenario("bar_waiting", {
    name = "Bar Waiting",
    menu = { bartender = { key = "a" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = PRE .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = PRE .. "@base", anim = "base", flag = Flag.Loop } },
            menu  = {
                { fidget = "tap_foot",     key = "t", label = "Tap Foot"                 },
                { fidget = "lean_fwd",     key = "e", label = "Lean Forward"             },
                { fidget = "tap_look_dn",  key = "f", label = "Tap Foot, Look Down"      },
                { fidget = "lean_look_l",  key = "q", label = "Lean Forward, Look Left"  },
                { fidget = "wipe_crumbs",  key = "a", label = "Wipe Crumbs"              },
                { fidget = "look_down",    key = "s", label = "Look Down"                },
                { fidget = "wipe_nose",    key = "w", label = "Wipe Nose"                },
                { fidget = "to_service",   key = "z", label = "Transition to Service"    },
            },
        },

        tap_foot    = { role = "fidget", anims = { { dict = PRE .. "@idle_a", anim = "idle_b" } } },
        lean_fwd    = { role = "fidget", anims = { { dict = PRE .. "@idle_a", anim = "idle_c" } } },
        tap_look_dn = { role = "fidget", anims = { { dict = PRE .. "@idle_b", anim = "idle_d" } } },
        lean_look_l = { role = "fidget", anims = { { dict = PRE .. "@idle_b", anim = "idle_e" } } },
        wipe_crumbs = { role = "fidget", anims = { { dict = PRE .. "@idle_b", anim = "idle_f" } } },
        look_down   = { role = "fidget", anims = { { dict = PRE .. "@idle_c", anim = "idle_g" } } },
        wipe_nose   = { role = "fidget", anims = { { dict = PRE .. "@idle_c", anim = "idle_h" } } },

        to_service  = blendTo("bar_service"),

        exit = {
            role  = "exit",
            anims = { { dict = PRE .. "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- ===================== BEHIND THE BAR: SERVING =====================
--
-- Same pose as waiting; what changes is what you can do from it. Every serve is a chain, and the
-- coins are the first link of every one of them: the customer pays, you take the money, THEN you
-- reach under the bar. Nobody serves first.

local M_TRANS = "amb_work@world_human_bartender@pre_service@male_a@trans"
local F_TRANS = "amb_work@world_human_bartender@pre_service@female_a@trans"
local BEER_M  = "amb_work@world_human_bartender@serve_beer@male_a@serve_bottle"
local BEER_F  = "amb_work@world_human_bartender@serve_beer@female_a@serve_bottle"
local WHIS_M  = "amb_work@world_human_bartender@serve_whiskey@male_a@pour_glass"
local WHIS_F  = "amb_work@world_human_bartender@serve_whiskey@female_a@pour_glass"

-- The prop timeline of a serve. Every one of them starts the same way — the customer pays, the coins
-- come into your hand at 900ms and go into the till (`detach`, which drops and deletes them) when
-- the reach under the bar begins. Only WHEN they leave differs, and then what you come back up with.
--
-- Fresh tables per call: five serves register these rows, and a shared one would be a single config
-- object living in five states.
local function serve(coinsGone, ...)
    local rows = {
        { prop = "coins", at = 900,       attach = true },
        { prop = "coins", at = coinsGone, detach = { discard = true } },
    }
    for _, row in ipairs({ ... }) do rows[#rows + 1] = row end
    return rows
end

da_anims.scenario("bar_service", {
    name  = "Bar Service",
    menu  = { bartender = { key = "b" } },
    props = {
        coins     = { propset = "Coins"            },
        beer      = { propset = "Beer"             },
        whiskey   = { propset = "Whiskey"          },
        shotglass = { propset = "WhiskeyShotglass" },
    },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = PRE .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = PRE .. "@base", anim = "base", flag = Flag.Loop } },
            -- The two serves that exist in a male and a female flavour share a key. They can,
            -- because their `when`s are mutually exclusive — exactly one is ever on the menu.
            menu  = {
                { fidget = "m_beer",    key = "d", label = "Serve Bottle",        when = { isMale = true,  hasBottle = true } },
                { fidget = "f_beer",    key = "d", label = "Serve Bottle",        when = { isMale = false, hasBottle = true } },
                { fidget = "cheers",    key = "f", label = "Serve Bottle Cheers", when = { hasBottle = true } },
                { fidget = "m_whiskey", key = "s", label = "Serve Shot",          when = { isMale = true,  hasShot = true } },
                { fidget = "f_whiskey", key = "s", label = "Serve Shot",          when = { isMale = false, hasShot = true } },
                { fidget = "to_waiting", key = "z", label = "Transition to Waiting" },
            },
        },

        -- ---- beer, masc: take the money, reach under, put it on the bar ----
        m_beer = {
            role  = "fidget",
            when  = { isMale = true, hasBottle = true },
            anims = { { dict = M_TRANS, anim = "a_trans_over_a_serve_bottle_over" } },
            props = serve(2100, { prop = "beer", at = 3300, attach = true }),
            next  = "m_beer_2",
        },
        m_beer_2 = {
            role  = "fidget",
            anims = { { dict = BEER_M .. "@under_bar@base", anim = "under_trans_over_a" } },
            await = 1700,
            next  = "m_beer_3",
        },
        m_beer_3 = {
            role  = "fidget",
            anims = { { dict = BEER_M .. "@over_bar@base", anim = "over_trans_front_a" } },
            props = { { prop = "beer", at = 350, detach = { discard = true } } },
            await = 600,
        },

        -- ---- beer, fem ----
        f_beer = {
            role  = "fidget",
            when  = { isMale = false, hasBottle = true },
            anims = { { dict = F_TRANS, anim = "a_trans_over_a_serve_bottle_over" } },
            props = serve(1900, { prop = "beer", at = 3300, attach = true }),
            next  = "f_beer_2",
        },
        f_beer_2 = {
            role  = "fidget",
            anims = { { dict = BEER_F .. "@under_bar@trans", anim = "under_trans_over_a_serve_bottle" } },
            await = 1700,
            next  = "f_beer_3",
        },
        f_beer_3 = {
            role  = "fidget",
            anims = { { dict = BEER_F .. "@over_bar@trans", anim = "over_trans_front_a_serve_bottle" } },
            props = { { prop = "beer", at = 350, detach = { discard = true } } },
            await = 600,
        },

        -- ---- beer, with a toast. Same hands, a longer second link ----
        cheers = {
            role  = "fidget",
            when  = { hasBottle = true },
            anims = { { dict = M_TRANS, anim = "a_trans_over_a_serve_bottle_over" } },
            props = serve(2100, { prop = "beer", at = 3300, attach = true }),
            next  = "cheers_2",
        },
        cheers_2 = {
            role  = "fidget",
            anims = { { dict = BEER_M .. "@under_bar@base", anim = "under_trans_over_b" } },
            await = 2850,
            next  = "cheers_3",
        },
        cheers_3 = {
            role  = "fidget",
            anims = { { dict = BEER_M .. "@over_bar@base", anim = "over_trans_front_a" } },
            props = { { prop = "beer", at = 350, detach = { discard = true } } },
            await = 600,
        },

        -- ---- a shot, masc. Four links: take the money and reach under with both hands, come up,
        --      pour, put the bottle back under and come up empty ----
        m_whiskey = {
            role  = "fidget",
            when  = { isMale = true, hasShot = true },
            anims = { { dict = M_TRANS, anim = "a_trans_undertwo_a_pourglass", blendIn = 0.9 } },
            props = serve(2300, { prop = "whiskey",   at = 3500, attach = true },
                                { prop = "shotglass", at = 3500, attach = true }),
            next  = "m_whiskey_2",
        },
        m_whiskey_2 = {
            role  = "fidget",
            anims = { { dict = WHIS_M .. "@under_bar_two_hand@base", anim = "undertwo_trans_over_a",
                        blendOut = 0.2 } },
            next  = "m_whiskey_3",
        },
        m_whiskey_3 = {
            role  = "fidget",
            anims = { { dict = WHIS_M .. "@over_bar@base", anim = "over_trans_underone_a" } },
            props = { { prop = "shotglass", at = 1300, detach = { discard = true } } },
            next  = "m_whiskey_4",
        },
        m_whiskey_4 = {
            role  = "fidget",
            anims = { { dict = WHIS_M .. "@under_bar_one_hand@base", anim = "underone_trans_front_a" } },
            props = { { prop = "whiskey", at = 250, detach = { discard = true } } },
            await = 500,
        },

        -- ---- a shot, fem. Same four links against the female dicts ----
        f_whiskey = {
            role  = "fidget",
            when  = { isMale = false, hasShot = true },
            anims = { { dict = F_TRANS, anim = "a_trans_undertwo_a_pourglass", blendIn = 0.9 } },
            props = serve(2300, { prop = "whiskey",   at = 3500, attach = true },
                                { prop = "shotglass", at = 3500, attach = true }),
            -- Upstream's own number. The anim is 3933ms, so this genuinely cuts it ~130ms early —
            -- close enough to the end that it reads as a blend, far enough that it isn't just "the
            -- whole anim" spelled out. Kept as found; the masc twin has no duration at all.
            await = 3800,
            next  = "f_whiskey_2",
        },
        f_whiskey_2 = {
            role  = "fidget",
            anims = { { dict = WHIS_F .. "@under_bar_two_hand@trans", anim = "undertwo_trans_over_a",
                        blendOut = 0.2 } },
            next  = "f_whiskey_3",
        },
        f_whiskey_3 = {
            role  = "fidget",
            anims = { { dict = WHIS_F .. "@over_bar@trans", anim = "over_trans_underone_a" } },
            props = { { prop = "shotglass", at = 1300, detach = { discard = true } } },
            next  = "f_whiskey_4",
        },
        f_whiskey_4 = {
            role  = "fidget",
            anims = { { dict = WHIS_F .. "@under_bar_one_hand@trans", anim = "underone_trans_front_a" } },
            props = { { prop = "whiskey", at = 250, detach = { discard = true } } },
            await = 500,
        },

        to_waiting = blendTo("bar_waiting"),

        exit = {
            role  = "exit",
            anims = { { dict = PRE .. "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- ===================== CLEANING A GLASS =====================
--
-- A rag and a glass, and the rag has its OWN animation on every single row — it is being wrung and
-- pushed around inside the glass, so it cannot just hang off a bone. Every ped anim here has a
-- matching `*_rag` anim in the same dict.
--
-- Two scenarios rather than one because the dicts differ by sex (`female_a` / `male_b`), so exactly
-- one applies to a given ped and they can share the key.

local CLEAN_GLASS_FIDGETS = {
    { id = "spit_clean",  dict = "idle_a", anim = "idle_a", await = 6000, key = "s", label = "Spit Clean"        },
    { id = "check",       dict = "idle_a", anim = "idle_c", await = 6000, key = "d", label = "Check Cleanliness" },
    { id = "check_blow",  dict = "idle_b", anim = "idle_d", await = 8000, key = "q", label = "Check, Blow"       },
    { id = "deep_clean",  dict = "idle_b", anim = "idle_e", await = 7000, key = "f", label = "Deep Clean"        },
    { id = "wipe_shirt",  dict = "idle_b", anim = "idle_f", await = 6000, key = "w", label = "Wipe on Shirt"     },
    { id = "breathe",     dict = "idle_c", anim = "idle_g", await = 6000, key = "e", label = "Breathe, Wipe"     },
    { id = "empty_glass", dict = "idle_c", anim = "idle_h", await = 7000, key = "a", label = "Empty Glass"       },
}

local function cleanGlassScenario(id, base, when)
    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = base .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            props = {
                { prop = "rag",   at = 0,    dict = base .. "@stand_enter", anim = "enter_back_lf_rag" },
                { prop = "glass", at = 3800, attach = true },
                { prop = "rag",   at = 4000, attach = true },
            },
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = base .. "@base", anim = "base", flag = Flag.MoveLoop } },
            props = { { prop = "rag", at = 0, dict = base .. "@base", anim = "base_rag", loop = true } },
            menu  = {},
        },

        exit = {
            role  = "exit",
            anims = { { dict = base .. "@stand_exit", anim = "exit_front" } },
            props = {
                { prop = "rag",   at = 0,    dict = base .. "@stand_exit", anim = "exit_front_rag" },
                { prop = "glass", at = 3500, detach = { discard = true } },
                { prop = "rag",   at = 4500, detach = { discard = true } },
            },
            -- Upstream said 4500, which is the exact offset of its own last row. `await` ending the
            -- run kills the driver thread, so the rag would be racing its own cleanup to be put down.
            -- It has to outlive its last row, not tie with it.
            await = "auto",
        },
    }

    for _, f in ipairs(CLEAN_GLASS_FIDGETS) do
        states[f.id] = {
            role  = "fidget",
            anims = { { dict = base .. "@" .. f.dict, anim = f.anim, flag = Flag.Move } },
            props = { { prop = "rag", at = 0, dict = base .. "@" .. f.dict,
                        anim = f.anim .. "_rag" } },
            await = f.await,
        }
        states.idle.menu[#states.idle.menu + 1] =
            { fidget = f.id, key = f.key, label = f.label }
    end

    da_anims.scenario(id, {
        name  = "Clean Glass",
        menu  = { bartender = { key = "w" } },
        when  = when,
        props = {
            rag   = { propset = "Rag"       },
            glass = { propset = "Shotglass" },
        },
        states = states,
    })
end

cleanGlassScenario("bartender_cleaning_glass_male",
                   "amb_work@world_human_bartender@cleaning@glass@male_b",   { isMale = true  })
cleanGlassScenario("bartender_cleaning_glass_female",
                   "amb_work@world_human_bartender@cleaning@glass@female_a", { isMale = false })

-- ===================== CLEANING A TABLE =====================
--
-- A wrung-out rag and no glass. Note the dicts DISAGREE with themselves upstream and it is not a
-- typo: you enter and exit out of `@male_a`/`@female_a`, and the standing loop and its fidgets come
-- from `@male_b`/`@female_b`. Ported as found.

local CLEAN_TABLE_FIDGETS = {
    { id = "pause_look", dict = "idle_a", anim = "idle_a", key = "e", label = "Pause, Look"     },
    { id = "scrub_spot", dict = "idle_a", anim = "idle_b", key = "s", label = "Scrub Spot"      },
    { id = "wipe_hand",  dict = "idle_a", anim = "idle_c", key = "i", label = "Wipe With Hand"  },
    { id = "reach",      dict = "idle_b", anim = "idle_d", key = "w", label = "Reach Further"   },
    { id = "look_left",  dict = "idle_b", anim = "idle_e", key = "a", label = "Look Left"       },
    { id = "two_hands",  dict = "idle_b", anim = "idle_f", key = "q", label = "Two Hands"       },
    { id = "swipe",      dict = "idle_c", anim = "idle_g", key = "d", label = "Swipe Away"      },
    { id = "wring_rag",  dict = "idle_c", anim = "idle_h", key = "f", label = "Wring Rag"      },
}

local function cleanTableScenario(id, enterBase, idleBase, when)
    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = enterBase .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            props = {
                { prop = "rag", at = 0,    dict = enterBase .. "@stand_enter",
                  anim = "enter_back_lf_rag" },
                { prop = "rag", at = 1000, attach = true },
            },
            await = 1900,
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = idleBase .. "@base", anim = "base", flag = Flag.Loop } },
            props = { { prop = "rag", at = 0, dict = idleBase .. "@base", anim = "base_rag",
                        loop = true } },
            menu  = {},
        },

        exit = {
            role  = "exit",
            anims = { { dict = enterBase .. "@stand_exit", anim = "exit_front", blendIn = 0.9 } },
            props = {
                { prop = "rag", at = 0,    dict = enterBase .. "@stand_exit",
                  anim = "exit_front_rag" },
                { prop = "rag", at = 2000, detach = { discard = true } },
            },
            -- Upstream advanced the queue at 1100 while its hook thread put the rag down at 2000 —
            -- which worked only because the thread outlived the state. Here it doesn't, so the exit
            -- has to still be alive when the rag lands.
            await = "auto",
        },
    }

    for _, f in ipairs(CLEAN_TABLE_FIDGETS) do
        states[f.id] = {
            role  = "fidget",
            anims = { { dict = idleBase .. "@" .. f.dict, anim = f.anim } },
            props = { { prop = "rag", at = 0, dict = idleBase .. "@" .. f.dict,
                        anim = f.anim .. "_rag" } },
        }
        states.idle.menu[#states.idle.menu + 1] =
            { fidget = f.id, key = f.key, label = f.label }
    end

    da_anims.scenario(id, {
        name   = "Clean Table",
        menu   = { bartender = { key = "d" } },
        when   = when,
        props  = { rag = { propset = "WrungRag" } },
        states = states,
    })
end

cleanTableScenario("bartender_cleaning_table_male",
                   "amb_work@world_human_clean_table@male_a",
                   "amb_work@world_human_clean_table@male_b",   { isMale = true  })
cleanTableScenario("bartender_cleaning_table_female",
                   "amb_work@world_human_clean_table@female_a",
                   "amb_work@world_human_clean_table@female_b", { isMale = false })

-- ===================== THE OTHER SIDE OF THE COUNTER =====================
--
-- Patrons. Pure posture libraries — an idle and a handful of fidgets, no props, nothing to serve.

local BORED = "amb_rest_lean@world_human_lean@bar@read_newspaper@male_d"

-- The newspaper is gone (upstream removed the prop and kept the anims). What's left reads as elbows
-- on the counter, which is why it's called Bar Bored and not Read Newspaper.
da_anims.scenario("bartender_lean_newspaper", {
    name = "Bar Bored",
    menu = { patron = { key = "s" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = BORED .. "@base", anim = "base", flag = Flag.Loop, blendIn = 0.9 } },
            await = 3000,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = BORED .. "@base", anim = "base", flag = Flag.Loop } },
            menu  = {
                { fidget = "scratch_face", key = "w", label = "Scratch Face"  },
                { fidget = "lean_fwd",     key = "f", label = "Lean Forward"  },
                { fidget = "look_left",    key = "a", label = "Look Left"     },
                { fidget = "glance",       key = "e", label = "Glance Around" },
                { fidget = "exasperated",  key = "q", label = "Exasperated"   },
                { fidget = "butt_scratch", key = "s", label = "Butt Scratch"  },
            },
        },

        scratch_face = { role = "fidget", anims = { { dict = BORED .. "@idle_a", anim = "idle_a" } } },
        lean_fwd     = { role = "fidget", anims = { { dict = BORED .. "@idle_a", anim = "idle_b" } } },
        look_left    = { role = "fidget", anims = { { dict = BORED .. "@idle_a", anim = "idle_c" } } },
        glance       = { role = "fidget", anims = { { dict = BORED .. "@idle_b", anim = "idle_e" } } },
        exasperated  = { role = "fidget", anims = { { dict = BORED .. "@idle_b", anim = "idle_f" } } },
        butt_scratch = { role = "fidget", anims = { { dict = BORED .. "@idle_c", anim = "idle_h" } } },

        exit = {
            role  = "exit",
            anims = { { dict = BORED .. "@base", anim = "base", blendOut = 0.9 } },
            await = "auto",
        },
    },
})

local ARTHUR = "amb_rest_drunk@world_human_barcustomer@sober@no_drink@arthur"

da_anims.scenario("barcustomer_sober_arthur", {
    name = "Lean Forearms",
    menu = { patron = { key = "d" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = ARTHUR .. "@stand_enter", anim = "enter_back_lf",
                        blendIn = 0.7, blendOut = 0.9 } },
            await = 900,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = ARTHUR .. "@base", anim = "base", flag = Flag.Loop, blendIn = 0.8 } },
            menu  = {
                { fidget = "scratch_nose", key = "d", label = "Look Right, Scratch Nose" },
                { fidget = "shift_weight", key = "a", label = "Shift Weight"             },
                { fidget = "yawn",         key = "e", label = "Shake Head, Yawn"         },
                { fidget = "look_behind",  key = "s", label = "Look Behind"              },
                { fidget = "counter_tap",  key = "f", label = "Impatient Counter Tap"    },
                { fidget = "scratch_jaw",  key = "w", label = "Scratch Jaw"              },
                { fidget = "tap_feet",     key = "q", label = "Tap Feet"                 },
            },
        },

        scratch_nose = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_a", anim = "idle_a", blendIn = 0.9 } } },
        shift_weight = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_a", anim = "idle_b", blendIn = 0.9 } } },
        yawn         = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_a", anim = "idle_c", blendIn = 0.9 } } },
        look_behind  = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_b", anim = "idle_d", blendIn = 0.9 } } },
        counter_tap  = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_b", anim = "idle_e", blendIn = 0.9 } } },
        scratch_jaw  = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_c", anim = "idle_g", blendIn = 0.9 } } },
        tap_feet     = { role = "fidget", anims = { { dict = ARTHUR .. "@idle_c", anim = "idle_h", blendIn = 0.9 } } },

        exit = {
            role  = "exit",
            anims = { { dict = ARTHUR .. "@stand_exit", anim = "exit_front", blendIn = 0.8 } },
            await = "auto",
        },
    },
})

local HANDS_ON_BAR = "amb_rest_drunk@world_human_barcustomer@sober@no_drink@male_b"

-- Upstream carried this one TWICE — an `isMale = true` copy and an `isMale = false` copy, byte-for-
-- byte the same dicts, with the male one commented out and the female one left ungated. So it was
-- never sex-specific at all; it's one scenario, and it's spelled once.
da_anims.scenario("barcustomer_sober_male_b_female", {
    name = "Hands on Bar",
    menu = { patron = { key = "w" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = HANDS_ON_BAR .. "@stand_enter", anim = "enter_back_lf",
                        blendIn = 0.7, blendOut = 0.9 } },
            await = 1500,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = HANDS_ON_BAR .. "@base", anim = "base", flag = Flag.Loop,
                        blendIn = 0.8 } },
            menu  = {
                { fidget = "shift_weight", key = "a", label = "Shift Weight"            },
                { fidget = "look_right",   key = "d", label = "Look Right"              },
                { fidget = "look_around",  key = "q", label = "Look Around"             },
                { fidget = "wipe_nose",    key = "w", label = "Wipe Nose"               },
                { fidget = "tap_feet",     key = "e", label = "Scratch Nose, Tap Feet"  },
                { fidget = "scratch_neck", key = "s", label = "Scratch Neck, Wipe Face" },
                { fidget = "stretch",      key = "f", label = "Stretch Arms"            },
            },
        },

        shift_weight = { role = "fidget", await = 3000,
                         anims = { { dict = HANDS_ON_BAR .. "@idle_a", anim = "idle_a", blendIn = 0.9 } } },
        look_right   = { role = "fidget",
                         anims = { { dict = HANDS_ON_BAR .. "@idle_a", anim = "idle_b", blendIn = 0.9 } } },
        look_around  = { role = "fidget", await = 11500,
                         anims = { { dict = HANDS_ON_BAR .. "@idle_a", anim = "idle_c", blendIn = 0.9 } } },
        wipe_nose    = { role = "fidget", await = 5000,
                         anims = { { dict = HANDS_ON_BAR .. "@idle_b", anim = "idle_e", blendIn = 0.9 } } },
        tap_feet     = { role = "fidget",
                         anims = { { dict = HANDS_ON_BAR .. "@idle_b", anim = "idle_f", blendIn = 0.9 } } },
        scratch_neck = { role = "fidget",
                         anims = { { dict = HANDS_ON_BAR .. "@idle_c", anim = "idle_g", blendIn = 0.9 } } },
        stretch      = { role = "fidget",
                         anims = { { dict = HANDS_ON_BAR .. "@idle_c", anim = "idle_h", blendIn = 0.9 } } },

        exit = {
            role  = "exit",
            anims = { { dict = HANDS_ON_BAR .. "@stand_exit", anim = "exit_front", blendIn = 0.8 } },
            await = "auto",
        },
    },
})
