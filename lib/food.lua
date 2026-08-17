-- Food and drink. Tier 4, and the chunk that needed the engine to grow — three times, each time
-- because the config was reaching for something the game already does and da_anims had never wired.
--
--   EXPRESSIONS. An apple visibly gets eaten. A stew bowl visibly empties. That's a DOF morph on the
--   prop's model, and `da_obj.expression` has been sitting in da_lib the whole time — da_anims just
--   never reached it, so eating had to live in hooks. It's a prop row now:
--
--       { prop = "apple", at = 4500, expression = { add = 0.2 } }     one bite
--       { prop = "bowl",  at = 3100, expression = 0.25 }              a quarter left
--
--   The value lives on the PROP, not the run, because that's whose state it is: a half-eaten apple
--   is half-eaten whatever the queue is doing. Which is what makes `add` work — a bite doesn't have
--   to know how many bites came before it, and upstream's `info.apple.currentResource` bookkeeping,
--   copy-pasted into every fidget of every fruit, is gone.
--
--   HUNGER AND THIRST are the FRAMEWORK's, not the game's: there is no hunger attribute core to
--   write, only an inventory that knows what a meal is worth. `effects = { hunger = 3 }`.
--
--   ARGS-DRIVEN PROPS. Most of this file is not menu-driven at all — it's what happens when you USE
--   an item, and the item says what it is (`args.propset = "Cobbler"`). So one stew scenario serves
--   six stews: the bowl is declared `propset = "Bowl"` and the row binds the variant
--   (`attach = { from = "args.propset", default = "Stew" }`).
--
-- And one race the engine had, which this chunk is what found: `onEnd` fires on a COMPLETED state so
-- that "the apple is finished, stop eating" can be decided once the last bite has actually played —
-- but Queue.advance then walked on to the idle anyway, dragging the run back out of the exit the hook
-- had just asked for. Fixed in the queue; it is why the bite fidgets can steer from `onEnd` at all.

-- ===================== propsets =====================

Propset.Canteen = {
    Fill = {
        objectHash = `p_canteen01x`, bone = "SKEL_R_Hand",
        position = vec3(0.07, -0.02, -0.13), rotation = vec3(31.0, 16.0, 1.0),
    },
    Drink = {
        objectHash = `p_canteen01x`, bone = "SKEL_R_Hand",
        position = vec3(0.02, 0.04, -0.12), rotation = vec3(46.0, 76.0, 16.0),
    },
}

-- `expression` is the DOF the timeline drives as you eat it. `Throw` is the wind-up grip — the same
-- fruit, held to be thrown rather than bitten.
Propset.Apple = {
    objectHash = `s_bit_apple01x`, bone = "PH_R_Hand",
    position = vec3(-0.04, 0.02, 0.06), rotation = vec3(91.0, 0.0, 76.0),
    expression = { type = 0, DOF_Name = "meat_filet_bite" },
    Throw = {
        objectHash = `s_bit_apple01x`, bone = "SKEL_R_Finger12",
        position = vec3(0.01, -0.055, 0.05), rotation = vec3(16.0, 176.0, 201.0),
        expression = { type = 0, DOF_Name = "meat_filet_bite" },
    },
}

Propset.Pear = {
    objectHash = `s_bit_pear_02x`, bone = "PH_R_Hand",
    position = vec3(-0.04, 0.02, 0.06), rotation = vec3(91.0, 0.0, 76.0),
    expression = { type = 0, DOF_Name = "meat_filet_bite" },
    Throw = {
        objectHash = `s_bit_pear_02x`, bone = "SKEL_R_Finger12",
        position = vec3(0.01, -0.055, 0.05), rotation = vec3(16.0, 176.0, 201.0),
        expression = { type = 0, DOF_Name = "meat_filet_bite" },
    },
}

Propset.Bread = {
    objectHash = `s_bit_bread06`, bone = "PH_R_Hand",
    position = vec3(-0.01, 0.0, 0.0), rotation = vec3(0.0, 0.0, 30.0),
    expression = { type = 0, DOF_Name = "Meat_Filet_Bite" },
    Throw = {
        objectHash = `s_bit_bread06`, bone = "SKEL_R_Finger12",
        position = vec3(0.01, -0.055, 0.045), rotation = vec3(6.0, 186.0, 166.0),
        expression = { type = 0, DOF_Name = "Meat_Filet_Bite" },
    },
}

Propset.CannedGoods = {
    objectHash = `s_cornedbeef01x`, bone = "PH_R_Hand", fadeIn = true,
    -- The two-handed grip you open it with, before it settles into the hand to be eaten from.
    Hold = {
        objectHash = `s_cornedbeef01x`, bone = "SKEL_R_HAND", fadeIn = true,
        position = vec3(0.07, -0.01, -0.05), rotation = vec3(-53.0, 84.0, 0.0),
    },
}

-- Six stews, and the spoon that matches each. The variant names line up with `Bowl` on purpose —
-- `args.propset` picks BOTH, so an item saying "Cobbler" gets the cobbler dish and its spoon.
Propset.Spoon = {
    Empty    = { objectHash = `p_spoon01x`,          bone = "PH_R_Hand" },
    Stew     = { objectHash = `p_beefstew_spoon01x`, bone = "PH_R_Hand", fadeIn = true },
    Cobbler  = { objectHash = `p_beefstew_spoon01x`, bone = "PH_R_Hand", fadeIn = true },
    Cabbage  = { objectHash = `p_beefstew_spoon01x`, bone = "PH_R_Hand", fadeIn = true },
    Porridge = { objectHash = `p_beefstew_spoon01x`, bone = "PH_R_Hand", fadeIn = true },
    FishStew = { objectHash = `p_fishstew_spoon01x`, bone = "PH_R_Hand", fadeIn = true },
    Bisque   = { objectHash = `p_lobster_spoon01x`,  bone = "PH_R_Hand", fadeIn = true },
}

local STEW_FILL = { type = 0, DOF_Name = "stew_fill" }

Propset.Bowl = {
    -- Not a stew — the bowl you swap to before throwing it away. Several of the dishes below have no
    -- physics on their model, so tossing one drops a bowl that just hangs in the air; upstream found
    -- that and swapped in this one first. It's a workaround, and it's still a workaround.
    EmptyNoFade = { objectHash = `p_beefstew01x`, bone = "PH_L_Hand" },

    Stew     = { objectHash = `p_beefstew01x`,       bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
    Cobbler  = { objectHash = `p_peach_cobbler01x`,  bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
    Cabbage  = { objectHash = `p_bacon_cabbage01x`,  bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
    Porridge = { objectHash = `p_wheat_milk01x`,     bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
    FishStew = { objectHash = `p_fishstew01x`,       bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
    Bisque   = { objectHash = `p_lobster_bisque01x`, bone = "PH_L_Hand", fadeIn = true, expression = STEW_FILL },
}

-- ===================== conditions =====================

-- What counts as somewhere to drink from. A pump, a well, a ladle barrel, a wash barrel.
local WATER_SOURCES = {
    [`p_waterpump01x`]           = true,
    [`p_wellpumpnbx01x`]         = true,
    [`p_barrelladle1x_culture`]  = true,
    [`p_barrelladle1x_hobo`]     = true,
    [`p_barrelladle1x_military`] = true,
    [`p_barrelladle1x_savage`]   = true,
    [`p_barrelladle1x_survivor`] = true,
    [`p_barrel_wash01x`]         = true,
    [`p_barrel_ladle01x`]        = true,
    [`s_gen_barrelhalf02x`]      = true,
    [`p_barrelhalf02x`]          = true,
}

-- The canteen's water level is ITEM METADATA, and metadata is a framework thing. The Default adapter
-- has no inventory to hold any (it reports "you have one of everything" and nothing more), so a read
-- there returns UNKNOWN — and unknown has to mean yes, or the canteen is unusable on any server
-- without a real inventory. Upstream said the same thing, more bluntly:
-- `if API.framework == "Default" then return true end`.
--
-- Returns nil (no canteen), -1 (a canteen, no metadata to read) or 0..100.
local function canteenWater(d)
    local entries = d.items.canteen
    if not entries then return nil end
    for _, item in pairs(entries) do
        if type(item) == "table" and item.info and item.info.water ~= nil then
            return tonumber(item.info.water) or 0
        end
    end
    return -1
end

da_anims.conditions({
    -- Standing in a river counts, and so does standing at a pump. NOTE: this one is not free — it's
    -- the only keyword in the batch that sweeps entities. It runs once per compute (the batch is
    -- cached for 250ms), not once per scenario that asks.
    atWaterSource = function(d)
        if IsEntityInWater(d.ped) == 1 then return true end
        local near = da_util.GetEntitiesNearPoint(GetEntityCoords(d.ped), 1.8, function(e)
            return WATER_SOURCES[GetEntityModel(e)] ~= nil
        end)
        return near ~= nil and #near > 0
    end,

    canteenNotFull = function(d)
        local w = canteenWater(d)
        if w == nil then return false end
        return w < 0 or w < 100
    end,
    canteenHasWater = function(d)
        local w = canteenWater(d)
        if w == nil then return false end
        return w < 0 or w >= 20
    end,
})

-- ===================== the item-driven side =====================
--
-- Most of this file is not reached from the menu. It's what happens when you USE an item, and the
-- item hands the run its `args`: what to consume, how much it's worth, which stew it is. These three
-- read that, and they are the only genuine side effects left in the file.

local function consumeArgs(ctx)
    if ctx.args and ctx.args.name then API.consume(ctx.args.name, ctx.args) end
end

local function fed(ctx, share)
    local amount = (ctx.args and ctx.args.increaseAmount) or 5
    API.eat(amount * (share or 1.0))
end

-- ===================== eating a whole piece of fruit =====================
--
-- Apple, pear and bread are ONE timeline. They share every dict (all three play out of
-- `world_human_eat_apple`, bread included — the prop anims are even still called `*_apple`), and
-- differ only in what's in your hand, what it's worth, and which fidgets upstream gave them.
--
-- Five bites finishes it, which used to be four lines of arithmetic per fidget carried in the run
-- (`currentResource`, `totalResource`, `resourcePerBite`, `hungerPerBite`). It's `{ add = 0.2 }` on a
-- prop row and a shared `onEnd` now, because "how eaten is this apple" is the APPLE's business.

local EAT = "amb_misc@world_human_eat_apple@male_a"
local THROW = "amb_camp@world_camp_jack_throws_rocks_ledge@idle_a"
local ARM = "headneckandrightarm_filter"

local BITE = 1.0 / 5

-- The decision that ends the meal, and the reason `onEnd` fires on a completed state at all: you can
-- only know the apple is gone once the bite that finished it has actually played. Fires on the
-- fidget, not the idle, so the ped finishes chewing and then puts the core away.
local function stopWhenEaten(prop)
    return function(ctx, reason)
        if reason ~= "completed" then return end
        if da_anims.propExpression(prop) >= 1.0 then ctx:exit() end
    end
end

-- One bite: the prop anim for this fidget, and the bite itself at the moment the ped's mouth reaches
-- the fruit.
local function biteState(prop, dict, anim, propAnim, at, cfg)
    cfg = cfg or {}
    return {
        role  = "fidget",
        anims = { { dict = dict, anim = anim, flag = Flag.MoveHigh,
                    taskFilter = cfg.taskFilter } },
        props = {
            { prop = prop, at = 0,  dict = dict, anim = propAnim },
            { prop = prop, at = at, expression = { add = BITE } },
        },
        effects = { hunger = cfg.hunger },
        await   = cfg.await,
        onEnd   = stopWhenEaten(prop),
    }
end

local function fruitScenario(id, cfg)
    local prop = cfg.prop

    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = EAT .. "@enter", anim = "enter", flag = Flag.MoveHigh, blendIn = 1.0 } },
            props = { { prop = prop, at = 1300, attach = true } },
            events = { { at = 1300, run = function(ctx) API.consume(cfg.item, ctx.args) end } },
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = EAT .. "@base", anim = "base", flag = Flag.MoveHighLoop,
                        taskFilter = "rightarm_nospine_filter" } },
            -- The fruit turns in your hand while you stand there. A prop anim, looping — which the
            -- registry used to drop on the floor (it rebuilt prop rows field by field and `loop` was
            -- not one of the fields it copied), so this played once and froze.
            props = { { prop = prop, at = 0, dict = EAT .. "@base", anim = "base_apple", loop = true } },
            menu  = cfg.menu,
        },

        -- Throwing it away instead of finishing it. Upstream made this an `exit`, which it cannot be
        -- here (a scenario has one exit, and the menu can only point at a fidget) — but it also
        -- shouldn't be: the throw IS the goodbye, so it must NOT be followed by the ordinary exit
        -- anim putting away a fruit that is now thirty feet away. It's a fidget that aborts, and
        -- abort is precisely "stop, clean up, no exit anim".
        throw = {
            role  = "fidget",
            anims = { { dict = THROW, anim = "idle_c", flag = Flag.MoveHigh, blendIn = 0.5,
                        taskFilter = cfg.throwFilter } },
            props = {
                { prop = prop, at = 500, attach = cfg.propset .. ".Throw" },
                { prop = prop, at = 500 + cfg.throwAt,
                  detach = { velocity = 3.0, angle = -1, distance = cfg.throwDist,
                             settle = 10000, discard = true } },
            },
            await = 3200,
            onEnd = function(ctx, reason)
                if reason == "completed" then ctx:abort() end
            end,
        },

        exit = {
            role  = "exit",
            anims = { { dict = EAT .. "@exit", anim = "exit", flag = Flag.MoveHigh,
                        taskFilter = ARM } },
            props = { { prop = prop, at = 650,
                        detach = { velocity = -1.0, settle = 5000, discard = true } } },
        },
    }

    for stateId, st in pairs(cfg.states) do states[stateId] = st end

    da_anims.scenario(id, {
        name   = cfg.name,
        menu   = { food = { key = cfg.key } },
        when   = cfg.when,
        props  = { [prop] = { propset = cfg.propset } },
        states = states,
    })
end

fruitScenario("eat_apple", {
    name = "Eat Apple", key = "a", item = "apple",
    prop = "apple", propset = "Apple",
    when = { has_apple = true },
    throwAt = 2300, throwDist = 20,
    menu = {
        { fidget = "wipe_shirt", key = "w", label = "Wipe on Shirt"       },
        { fidget = "wipe_pants", key = "z", label = "Wipe on Pants, Bite" },
        { fidget = "bite",       key = "b", label = "Bite"                },
        { fidget = "pick_seed",  key = "s", label = "Pick Out Seed"       },
        { fidget = "throw",      key = "t", label = "Throw Apple"         },
    },
    states = {
        wipe_shirt = biteState("apple", EAT .. "@idle_a", "idle_a", "idle_a_apple", 4500,
                               { hunger = 2 }),
        wipe_pants = biteState("apple", EAT .. "@idle_a", "idle_c", "idle_c_apple", 4500,
                               { hunger = 2, taskFilter = ARM }),
        bite       = biteState("apple", EAT .. "@idle_b", "idle_d", "idle_d_apple", 4000,
                               { hunger = 2, taskFilter = ARM, await = 6000 }),
        pick_seed  = biteState("apple", EAT .. "@idle_b", "idle_f", "idle_f_apple", 6000,
                               { hunger = 2, taskFilter = ARM }),
    },
})

fruitScenario("eat_pear", {
    name = "Eat Pear", key = "p", item = "pear",
    prop = "pear", propset = "Pear",
    when = { has_pear = true },
    throwAt = 2300, throwDist = 20,
    menu = {
        { fidget = "wipe_shirt", key = "w", label = "Wipe on Shirt"       },
        { fidget = "wipe_pants", key = "z", label = "Wipe on Pants, Bite" },
        { fidget = "bite",       key = "b", label = "Bite"                },
        { fidget = "pick_seed",  key = "s", label = "Pick Out Seed"       },
        { fidget = "throw",      key = "t", label = "Throw Pear"          },
    },
    states = {
        wipe_shirt = biteState("pear", EAT .. "@idle_a", "idle_a", "idle_a_apple", 4500,
                               { hunger = 2 }),
        wipe_pants = biteState("pear", EAT .. "@idle_a", "idle_c", "idle_c_apple", 4500,
                               { hunger = 2, taskFilter = ARM }),
        bite       = biteState("pear", EAT .. "@idle_b", "idle_d", "idle_d_apple", 4000,
                               { hunger = 2, taskFilter = ARM, await = 6000 }),
        pick_seed  = biteState("pear", EAT .. "@idle_b", "idle_f", "idle_f_apple", 6000,
                               { hunger = 2, taskFilter = ARM }),
    },
})

-- Bread is worth more per bite (15/5, not 10/5) and upstream gave it only two of the four fidgets —
-- you don't pick a seed out of a bread roll.
fruitScenario("eat_breadroll", {
    name = "Eat Bread", key = "b", item = "bread",
    prop = "bread", propset = "Bread",
    when = { has_bread = true },
    throwAt = 2200, throwDist = 15, throwFilter = ARM,
    menu = {
        { fidget = "bite",      key = "b", label = "Bite"          },
        { fidget = "pick_dirt", key = "s", label = "Pick off dirt" },
        { fidget = "throw",     key = "t", label = "Throw Bread"   },
    },
    states = {
        bite      = biteState("bread", EAT .. "@idle_b", "idle_d", "idle_d_apple", 4000,
                              { hunger = 3, taskFilter = ARM, await = 6000 }),
        pick_dirt = biteState("bread", EAT .. "@idle_b", "idle_f", "idle_f_apple", 6000,
                              { hunger = 3, taskFilter = ARM }),
    },
})

-- ===================== the quick ones =====================
--
-- A snack is: take it out, eat it, done. No idle, no choice, no prop — one enter that runs straight
-- into the exit. Item-driven (`args.name` says what it was), and it works in the saddle.

local SNACK_OUT = "mech_inventory@item@_templates@book@w15-8_h20-6@unarmed@base"
local SNACK_EAT = "mech_inventory@eating@multi_bite@wedge_a4-2_b0-75_w8_h9-4_eat_cheese"
local CYLINDER  = "mech_inventory@item@_templates@cylinder@d12_h6-7_inspecty@offhand@base"

local function snack(id, name, menu, effects)
    da_anims.scenario(id, {
        name = name,
        menu = menu,
        when = { onMount = allow },
        states = {
            enter = {
                role  = "enter",
                anims = { { dict = SNACK_OUT, anim = "unholster", flag = Flag.MoveHigh,
                            blendIn = 1.0 } },
                events  = { { at = 600, run = consumeArgs } },
                effects = effects,
                await   = 1000,
                next    = "exit",
            },
            exit = {
                role  = "exit",
                anims = { { dict = SNACK_EAT, anim = "quick_right_hand", flag = Flag.MoveHigh,
                            blendIn = 1.0, taskFilter = ARM } },
                events = { { at = 0, run = function(ctx) fed(ctx) end } },
                await  = 1900,
            },
        },
    })
end

snack("eat_generic", "Eat Snack", { food = { key = "e" } })

-- Same anim, and it takes fifty HEALTH off you. Deliberately has no menu entry: nobody chooses to
-- eat something rotten, an item does it to them.
--
-- `hp`, not `health` — they are different things and upstream reached them through different natives.
-- `health` is the attribute CORE (the ring that drains); this is the health you actually lose.
snack("eat_rotten", "Eat Rotten Food", nil, { hp = -50 })

-- Canned goods: it comes out in a two-handed grip, settles into the hand, and the can is thrown away
-- when it's empty. The can has its own animation, played ON the prop, in step with the ped's.
da_anims.scenario("eat_generic_can", {
    name  = "Eat Canned Goods",
    menu  = { food = { key = "c" } },
    when  = { onMount = allow },
    props = { can = { propset = "CannedGoods" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = CYLINDER, anim = "unholster", flag = Flag.MoveHigh, blendIn = 1.0 } },
            props  = { { prop = "can", at = 600, attach = "CannedGoods.Hold" } },
            events = { { at = 600, run = consumeArgs } },
            next   = "exit",
        },
        exit = {
            role = "exit",
            await = 2850,
            anims = {
                {
                    dict = "mech_inventory@eating@canned_food@cylinder@d8-2_h10-5",
                    anim = "right_hand",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
            props = {
                {
                    at = 0,
                    prop = "can",
                    dict = "mech_inventory@eating@canned_food@cylinder@d8-2_h10-5",
                    anim = "right_hand_can",
                },
                { at = 1000, prop = "can", attach = true },
                {
                    at = 2801,
                    prop = "can",
                    detach = { angle = 105, discard = true, distance = 3, settle = 10000, velocity = -1 },
                },
            },
            events = { { at = 0, run = function(ctx) fed(ctx) end } },
        },
    },
})

-- ===================== stew =====================
--
-- The one that earned the expression track. Upstream's exit held a `while` loop inside a hook —
-- `while stewAmount > 0 do stewAmount = stewAmount - 0.15; bowl:expression(stewAmount);
-- Citizen.Wait(500) end` — a timeline written as a sleeping thread, again. It's five rows.
--
-- Hunger is paid in two halves, and the reason is anti-cheat: upstream banked the first half when the
-- intro FINISHED, "to prevent player from skipping anim". Kept, and kept for the same reason.
local STEW = "mech_inventory@eating@stew"

da_anims.scenario("eat_generic_stew", {
    name  = "Eat Stew",
    menu  = { food = { key = "s" } },
    when  = { onMount = allow },
    props = {
        bowl  = { propset = "Bowl"  },
        spoon = { propset = "Spoon" },
    },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = CYLINDER, anim = "unholster", flag = Flag.MoveHigh, blendIn = 1.0 } },
            await = 660,
            next  = "eat",
            onEnd = function(ctx, reason)
                if reason == "completed" then consumeArgs(ctx) end
            end,
        },

        eat = {
            role  = "fidget",
            anims = { { dict = STEW, anim = "intro", flag = Flag.MoveHigh, blendIn = 2.0 } },
            props = {
                { prop = "bowl",  at = 300, attach = { from = "args.propset", default = "Stew" },
                  expression = 1.0 },
                { prop = "spoon", at = 600, attach = { from = "args.propset", default = "Stew" } },
                { prop = "bowl",  at = 1100, expression = 0.9 },
            },
            next  = "exit",
            onEnd = function(ctx, reason)
                if reason == "completed" then fed(ctx, 0.5) end
            end,
        },

        exit = {
            role  = "exit",
            anims = { { dict = STEW, anim = "eat_finish_discard", flag = Flag.MoveHigh,
                        blendIn = 1.0 } },
            props = {
                { prop = "bowl",  at = 600,  expression = 0.7 },
                { prop = "spoon", at = 1100, attach = "Spoon.Empty" },
                { prop = "bowl",  at = 2100, expression = 0.55 },
                { prop = "bowl",  at = 2600, expression = 0.40 },
                { prop = "bowl",  at = 3100, expression = 0.25 },
                { prop = "bowl",  at = 3600, expression = 0.10 },
                { prop = "bowl",  at = 4100, expression = 0.0  },
                { prop = "bowl",  at = 4600, attach = "Bowl.EmptyNoFade" },
                { prop = "bowl",  at = 5000, detach = { velocity = -0.3, angle = 105, distance = 2.5,
                                                        settle = 10000, discard = true } },
                { prop = "spoon", at = 5500, detach = { velocity = -1.0, angle = 115, distance = 3.0,
                                                        settle = 10000, discard = true } },
            },
            events = { { at = 4600, run = function(ctx) fed(ctx, 0.5) end } },
            await  = "auto",
        },
    },
})

-- ===================== drinking =====================

local BUCKET_DRINK = "amb_rest_drunk@world_human_bucket_drink@ground@male_a"

-- Kneel at a pump or a river and drink from your hands. Free water, so it's gated on actually being
-- at a water source — and that gate is checked again every time the idle is re-entered, because the
-- thirst is paid there.
da_anims.scenario("squat_drink", {
    name = "Drink Water",
    -- It's both: something you do with water, and something you do while crouched.
    menu = { food = { key = "d" }, squat = { key = "d" } },
    when = { atWaterSource = true, isRunning = false },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = BUCKET_DRINK .. "@stand_enter", anim = "enter_back_lf",
                        blendIn = 1.0 } },
            await = 2000,
            next  = "drink",
        },

        idle = {
            role  = "idle",
            anims = { { dict = BUCKET_DRINK .. "@base", anim = "base", flag = Flag.Loop } },
            -- Every return to the idle is a swallow. `drink = true` hands off to the framework's
            -- thirst, which is exactly what the upstream idle's onTrigger did.
            effects = { drink = true },
            menu = {
                { fidget = "drink",      key = "d", label = "Drink Water"            },
                { fidget = "rub_eyes",   key = "r", label = "Rub Eyes"               },
                { fidget = "wring",      key = "w", label = "Wring Hands"            },
                { fidget = "wipe_face",  key = "f", label = "Wipe Face, Wring Hands" },
                { fidget = "quick_sips", key = "q", label = "Quick Sips"             },
            },
        },

        drink      = { role = "fidget",
                       anims = { { dict = BUCKET_DRINK .. "@idle_a", anim = "idle_a" } } },
        rub_eyes   = { role = "fidget",
                       anims = { { dict = BUCKET_DRINK .. "@idle_a", anim = "idle_b" } } },
        wring      = { role = "fidget",
                       anims = { { dict = BUCKET_DRINK .. "@idle_b", anim = "idle_d" } } },
        wipe_face  = { role = "fidget",
                       anims = { { dict = BUCKET_DRINK .. "@idle_c", anim = "idle_g" } } },
        quick_sips = { role = "fidget",
                       anims = { { dict = BUCKET_DRINK .. "@idle_c", anim = "idle_h" } } },

        exit = {
            role  = "exit",
            anims = { { dict = BUCKET_DRINK .. "@stand_exit", anim = "exit_front" } },
            await = "auto",
        },
    },
})

-- Filling the canteen has NO idle — it isn't something you sit in, it's something that happens: take
-- the canteen out, bend down, fill it, put it away. Upstream spelled the filling as an `idle` with a
-- duration and a `next`, which is not an idle, it's a step with a length.

local function refill(ctx)
    local item = ctx.args
    if not item and API.getItems then
        local found = API.getItems(function(i)
            return i.name == "canteen" and (not i.info or i.info.water ~= 100)
        end)
        if found and next(found) then item = found[1] end
    end
    if not item then return end
    API.setItemMetadata(item, { water = 100 })
    API.notify("Canteen refilled", "success")
end

da_anims.scenario("fill_canteen", {
    name = "Fill Canteen",
    menu = { food = { key = "j" } },
    when = { atWaterSource = true, canteenNotFull = true, isRunning = false },
    props = { canteen = { propset = "Canteen" } },
    states = {
        enter = {
            role = "enter",
            next = "bend_down",
            await = 600,
            anims = {
                {
                    dict = "mech_inventory@item@_templates@cylinder@d12_h6-7_inspecty@offhand@base",
                    anim = "unholster",
                    blendIn = 1,
                },
            },
            props = { { at = 600, prop = "canteen", attach = "Canteen.Fill" } },
        },
        bend_down = {
            role = "fidget",
            next = "filling",
            anims = {
                {
                    dict = "amb_player@world_player_chore@bucket_pick_up@male_a@stand_enter",
                    anim = "enter_back_rf",
                    blendIn = 1,
                },
            },
        },
        filling = {
            role = "fidget",
            next = "exit",
            await = 4000,
            anims = {
                {
                    dict = "amb_player@world_player_chore@bucket_pick_up@male_a@base",
                    anim = "base",
                    flag = Flag.Loop,
                },
            },
            events = { { at = 1000, run = refill } },
        },
        exit = {
            role = "exit",
            await = 1500,
            anims = {
                {
                    at = 0,
                    dict = "amb_player@world_player_chore@bucket_put_down@male_a@stand_exit",
                    anim = "exit_front",
                },
                {
                    at = 800,
                    dict = "mech_inventory@item@_templates@cylinder@d12_h6-7_inspecty@offhand@base",
                    anim = "holster",
                    blendIn = 2,
                    rate = 0.02,
                },
            },
            props = { { at = 1380, prop = "canteen", discard = true } },
        },
    },
})

-- Drinking from the canteen empties it, twenty at a time, and it is the one scenario in the file that
-- has to WRITE item metadata as it goes. When it runs dry it stops itself — from `onEnd`, so the
-- mouthful you're in the middle of still finishes.
local function swallow(ctx, reason)
    if reason ~= "completed" then return end

    local item = ctx.canteen
    if not item and API.getItems then
        local found = API.getItems(function(i) return i.name == "canteen" end)
        if found and next(found) then item = found[1] end
        ctx.canteen = item
    end
    API.drink()

    -- No inventory to read (the Default adapter): the water is notional, so drink forever.
    if not (item and item.info and item.info.water) then return end

    local left = math.max((tonumber(item.info.water) or 0) - 20, 0)
    item.info.water = left
    API.setItemMetadata(item, { water = left })

    if left < 1 then
        API.notify("This canteen is empty", "error")
        ctx:exit()
    end
end

da_anims.scenario("drink_canteen", {
    name = "Drink Canteen",
    menu = { food = { key = "w" } },
    when = { canteenHasWater = true, has_canteen = true, isRunning = false, onMount = allow },
    props = { canteen = { model = "p_canteen01x", propset = "Canteen" } },
    states = {
        enter = {
            role = "enter",
            next = "drink",
            await = 1000,
            anims = {
                {
                    dict = "mech_inventory@item@_templates@cylinder@d8-2_h10-5_inspecty@offhand@base",
                    anim = "unholster",
                    flag = Flag.MoveHigh,
                    blendIn = 1,
                },
            },
            props = {
                {
                    at = 900,
                    prop = "canteen",
                    attach = {
                        bone = "skel_r_hand",
                        position = vec3(0.0371, -0.0474, -0.1114),
                        rotation = vec3(26.21, 32.85, 5.73),
                    },
                },
            },
        },
        idle = {
            role = "idle",
            menu = {
                { fidget = "drink", key = "d", label = "Drink" },
                { fidget = "swish", key = "s", label = "Drink, Swish" },
            },
            anims = {
                {
                    dict = "amb_rest_drunk@world_human_drinking@male_a@base",
                    anim = "base",
                    flag = Flag.MoveHighLoop,
                    taskFilter = "rightarm_nospine_filter",
                },
            },
        },
        drink = {
            role = "fidget",
            await = 4700,
            anims = {
                {
                    dict = "amb_rest_drunk@world_human_drinking@male_a@idle_a",
                    anim = "idle_a",
                    flag = Flag.MoveHigh,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
            onEnd = swallow,
        },
        swish = {
            role = "fidget",
            await = 12100,
            anims = {
                {
                    dict = "amb_rest_drunk@world_human_drinking@male_a@idle_a",
                    anim = "idle_c",
                    flag = Flag.MoveHigh,
                    taskFilter = "headneckandrightarm_filter",
                },
            },
            onEnd = swallow,
        },
        exit = {
            role = "exit",
            await = 1200,
            anims = {
                {
                    dict = "mech_inventory@item@_templates@cylinder@d8-2_h10-5_inspecty@offhand@base",
                    anim = "holster",
                    flag = Flag.MoveHigh,
                    blendIn = 2,
                    rate = 0.02,
                },
            },
            props = { { at = 900, prop = "canteen", discard = true } },
        },
    },
})
