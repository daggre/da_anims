-- Panning for gold, and one oilfield repair. Two small libraries that share nothing except being
-- work you do with a tool in your hand.
--
-- The pan is the interesting one. Two things:
--
--   * TWO PANS, ONE PROPSET. Upstream carried `Propset.GoldPan` and `Propset.GoldPanM` — genuinely
--     different MODELS, not just different offsets — and picked between them with an `isMale` check
--     inside a hook, then threaded the choice through the run (`info.propset.pan`) so that every
--     later attach could re-read it. A `female` override handles all of that: it can override the
--     objectHash, so the whole mechanism collapses into data and the run carries nothing.
--
--   * HOW MUCH GOLD IS IN THIS WATER is a property of the RIVER, looked up once when you kneel down.
--     That's a genuine side effect (a native call and a notify), so it stays a hook — but it's one
--     hook at one offset, not a value smeared through five states.

Propset.GoldPan = {
    objectHash = `p_miningpan01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
    -- A different pan model entirely, and the offsets that go with it.
    female = { objectHash = `s_miningpan01x`, position = vec3(0.05, -0.01, 0.01) },

    -- The pan moves to the left hand for the sifting part of the cycle.
    LeftHand = {
        objectHash = `p_miningpan01x`,
        bone       = "PH_L_Hand",
        fadeIn     = true,
        female = { objectHash = `s_miningpan01x`, position = vec3(-0.01, 0.028, 0.02) },
    },
}

-- Which rivers have gold in them, and how much. The hashes are RDR3's water-body ids.
local GOLD_WATER = {
    [-49694339]   = { name = "Arroyo de la Vibora",  amount = 20 },
    [650214731]   = { name = "Beartooth Beck",       amount = 40 },
    [370072007]   = { name = "Dakota River",         amount = 30 },
    [-1229593481] = { name = "Kamassa River",        amount = 30 },
    [-2040708515] = { name = "Lannahechee River",    amount = 0  },
    [-1410384421] = { name = "Little Creek River",   amount = 4  },
    [-1308233316] = { name = "Lower Montana River",  amount = 20 },
    [-1504425495] = { name = "San Luis River",       amount = 3  },
    [-1781130443] = { name = "Upper Montana River",  amount = 20 },
    [1245451421]  = { name = "Deadboot Creek",       amount = 40 },
    [469159176]   = { name = "Dewberry Creek",       amount = 0  },
    [-1276586360] = { name = "Hawks Eye Creek",      amount = 6  },
    [2005774838]  = { name = "Ringneck Creek",       amount = 0  },
    [-218679770]  = { name = "Spider Gorge",         amount = 30 },
    [-1287619521] = { name = "Stillwater Creek",     amount = 12 },
    [-261541730]  = { name = "Whinyard Strait",      amount = 40 },
}

local GET_WATER_BODY = 0x43AD8FC02B429D33   -- (coords, type) -> water body hash. 3 = river, 7 = creek.

-- Read the river once, when you kneel. `ctx.gold` is then what's left in this spot for this run.
local function readTheWater(ctx)
    local coords = GetEntityCoords(PlayerPedId())
    local hash = Citizen.InvokeNative(GET_WATER_BODY, coords, 3)
    if not hash then hash = Citizen.InvokeNative(GET_WATER_BODY, coords, 7) end

    local water = hash and GOLD_WATER[hash]
    ctx.gold = water and water.amount or 0
    if water then log.debug("anims: panning", water.name, "gold:", ctx.gold) end

    if ctx.gold == 0 then
        API.notify("There probably isn't any gold here", "error")
    end
end

-- One turn of the pan. Upstream rolled for gold in `onFinish` — after the last of the four steps had
-- played, so you can't skip the animation and keep the payout. Same here, and for the same reason.
local function washTheGravel(ctx, reason)
    if reason ~= "completed" then return end

    local gold = ctx.gold or 0
    if gold <= 1 then
        API.notify("This spot is panned out", "error")
        return
    end

    local amount = math.random(1, math.min(6, math.max(gold, 1)))
    local roll   = math.random(1, 100)

    if roll <= 3 then
        API.addItem("goldnugget", 1)
    elseif roll <= 75 then
        API.addItem("goldflake", amount)
        ctx.gold = gold - amount
    elseif gold < 3 then
        API.notify("This spot is panned out", "error")
    else
        API.notify("No color showing this time", "info")
    end
end

local PANNING = "script_re@gold_panner@gold_success"
local KNEEL   = "amb_work@world_human_farmer_weeding@male_a"
local HOLSTER = "mech_inventory@item@_templates@cylinder@d12_h6-7_inspecty@offhand@base"

da_anims.scenario("goldpan_kneeling", {
    name  = "Pan For Gold",
    menu  = { work = { key = "g" } },
    when  = { has_goldpan = true, inWater = true },
    props = { pan = { propset = "GoldPan" } },

    states = {
        enter = {
            role   = "enter",
            anims  = { { dict = KNEEL .. "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            events = { { at = 0, run = readTheWater } },
            await  = 4500,
            next   = "kneel",
        },

        -- Down on one knee, holding the pose while you fetch the pan out.
        kneel = {
            role  = "fidget",
            anims = { { dict = KNEEL .. "@base", anim = "base", flag = Flag.Loop, hold = -1 } },
            await = 100,
            next  = "equip",
        },
        equip = {
            role  = "fidget",
            anims = { { dict = "mech_inventory@equip@fallback@base@satchel_item@rh@cylinder@" ..
                               "d6-5_h1-5_inspectz@offhand", anim = "unholster",
                        flag = Flag.Move, blendIn = 1.0 } },
            props = { { prop = "pan", at = 2000, attach = true } },
            -- Upstream advanced at 1500 while its hook thread produced the pan at 2000 — which only
            -- worked because the thread outlived the state. Here a state's rows die with it, so the
            -- equip has to still be running when the pan appears.
            await = 2100,
            next  = "pan_1",
        },

        idle = {
            role  = "idle",
            anims = { { dict = PANNING, anim = "panning_idle", flag = Flag.MoveLoop } },
            menu  = { { fidget = "pan_1", key = "g", label = "Pan For Gold" } },
        },

        -- The cycle: scoop, sift, pick through it, and see what you got. Four steps, and the roll for
        -- gold is on the last one.
        pan_1 = {
            role  = "fidget",
            anims = { { dict = PANNING, anim = "panning_idle_02", flag = Flag.Move, blendIn = 1.0 } },
            props = {
                { prop = "pan", at = 0,    dict = PANNING, anim = "panning_idle_02_pan" },
                { prop = "pan", at = 2700, attach = "GoldPan.LeftHand" },
            },
            await = 5500,
            next  = "pan_2",
        },
        pan_2 = {
            role  = "fidget",
            anims = { { dict = PANNING, anim = "panning_idle", flag = Flag.MoveLoop } },
            props = {
                { prop = "pan", at = 0, dict = PANNING, anim = "panning_idle_pan" },
                -- Back into the right hand. Upstream put this 5700ms into the SCOOP — 200ms past the
                -- 5500 at which that step hands over — and got away with it only because its prop
                -- thread outlived the state that started it. It belongs to the sift; it is written
                -- where it actually happens.
                { prop = "pan", at = 200, attach = true },
            },
            await = 4000,
            next  = "pan_3",
        },
        pan_3 = {
            role  = "fidget",
            anims = { { dict = PANNING, anim = "pile_of_nothing", flag = Flag.Move, blendIn = 1.0 } },
            props = { { prop = "pan", at = 0, dict = PANNING, anim = "pile_of_nothing_pan" } },
            next  = "pan_4",
        },
        pan_4 = {
            role  = "fidget",
            anims = { { dict = PANNING, anim = "panning_idle", flag = Flag.Move } },
            await = 400,
            onEnd = washTheGravel,
        },

        exit = {
            role  = "exit",
            anims = {
                { at = 0,    dict = HOLSTER, anim = "holster", flag = Flag.Move, rate = 0.02 },
                { at = 1000, dict = KNEEL .. "@stand_exit", anim = "exit_front", blendIn = 1.0 },
            },
            props = { { prop = "pan", at = 700, discard = true } },
            await = "auto",
        },
    },
})

-- ===================== OILFIELD =====================
--
-- One scenario, and it never appears in a menu — it's started by the oilfield job with `args`, and it
-- hammers until the thing is fixed. The repair value lives in `args`, which is the run's, so the
-- state can loop on itself and still count.

Propset.Hammer = {
    objectHash = `p_hammer01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
}

local HAMMER = "amb_work@world_human_hammer@wall@male_a"

da_anims.scenario("oilfield_hammer_nail", {
    name  = "Hammer Nail",
    props = { hammer = { propset = "Hammer" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = HAMMER .. "@stand_enter", anim = "enter_back_rf" } },
            props = { { prop = "hammer", at = 400, attach = true } },
            next  = "hammer",
        },

        -- Swing, swing, swing. Each pass adds 20 to the repair; at 100 it's done and the run exits
        -- itself — from `onEnd`, so the swing you're in the middle of finishes first.
        hammer = {
            role  = "fidget",
            anims = { { dict = HAMMER .. "@trans", anim = "base_trans_base" } },
            next  = "hammer",
            onEnd = function(ctx, reason)
                if reason ~= "completed" then return end
                local args = ctx.args or {}
                args.repairValue = math.min(100, (args.repairValue or 0) + 20)
                log.debug("anims: oilfield repair at", args.repairValue)
                if args.repairValue >= 100 then ctx:exit() end
            end,
        },

        exit = {
            role  = "exit",
            anims = { { dict = HAMMER .. "@stand_exit", anim = "exit_front", blendIn = 2.2 } },
            props = { { prop = "hammer", at = 3000, detach = { discard = true } } },
            await = "auto",
        },
    },
})
