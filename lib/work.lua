-- Work scenarios. Tier 2 of the port (issue 10) — the ACCEPTANCE TEST for prop timelines:
-- `write_notebook` must port with ZERO `Citizen.Wait` and ZERO `Prop:` calls in its config.
--
-- What it looked like in da_xanims (work.lua), inside an `onTrigger` hook running on its own
-- thread, racing the queue that owned `info`:
--
--     onStart  = function(info) info.prop.ledger = Prop:new(IsPedMale(info.ped) and Propset.Ledger
--                                                            or Propset.Ledger.FemaleGrab)
--                               info.prop.ledger:create() ... end
--     onTrigger = function(info)
--         Citizen.Wait(1000); info.prop.ledger:attach(info.ped)
--         Citizen.Wait(2000); info.prop.ledger:attach(info.ped, Propset.Ledger)
--         Citizen.Wait(1500); info.prop.pencil = Prop:new()
--                             info.prop.pencil:attach(info.ped, Propset.Pencil.Male/Female)
--     end
--
-- Every one of those Waits was scheduling an offset by hand. They're rows now. The engine creates
-- on first attach, moves in place on re-attach, and cleans up whatever the run owns — so there is
-- nothing left for the author to write.

Propset.Clipboard = {
    objectHash = `p_amb_clipboard_01`,
    bone       = "skel_l_hand",
    position   = vec3(0.126, 0.013, 0.125),
    rotation   = vec3(24.0, 98.0, 206.0),
    -- The stub of pencil that goes with it — a named variant, so the config asks for
    -- "Clipboard.Pencil" and never repeats a bone or an offset.
    Pencil = {
        objectHash = `p_pencil01x`,
        bone       = "SKEL_R_Finger13",
        position   = vec3(0.003, -0.004, -0.016),
        rotation   = vec3(50.0, -90.0, 0.0),
    },
}

da_anims.scenario("write_notebook", {
    name = "Write Notebook Walk",
    menu = { work = { key = "e" } },
    dict = "amb_work@world_human_write_notebook@male_a",

    defaults = { flag = Flag.MoveHigh },
    props    = { ledger = { propset = "Ledger" }, pencil = { propset = "Pencil" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_lf", blendIn = 1.0 } },
            props = {
                -- The three hand-scheduled Waits, as three offsets.
                { prop = "ledger", at = 1000, attach = "Ledger.FemaleGrab", when = { isMale = false } },
                { prop = "ledger", at = 1000, attach = "Ledger",            when = { isMale = true  } },
                -- Re-attach with a different propset MOVES IN PLACE — no delete/respawn.
                { prop = "ledger", at = 3000, attach = "Ledger" },
                { prop = "pencil", at = 4500, attach = "Pencil" },
                -- The prop's own animation track (PlayEntityAnim, not TaskPlayAnim).
                { prop = "ledger", at = 1100, dict = "@stand_enter", anim = "enter_back_lf_ledger" },
            },
            await = 5000,
            next  = "idle",
        },

        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
            props = { { prop = "ledger", at = 0, dict = "@base", anim = "base_ledger", loop = true } },
            guard = { canJump = false, canRun = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "1", label = "Pencil Scratch" },
                { fidget = "a_b", key = "2", label = "Bite Pencil"    },
                { fidget = "a_c", key = "3", label = "Lift Pencil"    },
                { fidget = "a_d", key = "a", label = "Thinking"       },
                { fidget = "a_e", key = "w", label = "Look Up"        },
                { fidget = "a_f", key = "q", label = "Look Up Right"  },
                { fidget = "a_g", key = "e", label = "Neck Crack"     },
                { fidget = "a_h", key = "s", label = "Write Things"   },
            },
        },

        -- Every fidget animates the ledger on its own track, at the same offset. The `await` is the
        -- upstream `duration` — these are long, deliberate beats.
        a_a = { role = "fidget", await = 13000,
                anims = { { dict = "@idle_a", anim = "idle_a" } },
                props = { { prop = "ledger", dict = "@idle_a", anim = "idle_a_ledger" } } },
        a_b = { role = "fidget", await = 12500,
                anims = { { dict = "@idle_a", anim = "idle_b" } },
                props = { { prop = "ledger", dict = "@idle_a", anim = "idle_b_ledger" } } },
        a_c = { role = "fidget", await = 7500,
                anims = { { dict = "@idle_a", anim = "idle_c" } },
                props = { { prop = "ledger", dict = "@idle_a", anim = "idle_c_ledger" } } },
        a_d = { role = "fidget", await = 12000,
                anims = { { dict = "@idle_b", anim = "idle_d", blendIn = 1.0 } },
                props = { { prop = "ledger", dict = "@idle_b", anim = "idle_d_ledger" } } },
        a_e = { role = "fidget", await = 10000,
                anims = { { dict = "@idle_b", anim = "idle_e" } },
                props = { { prop = "ledger", dict = "@idle_b", anim = "idle_e_ledger" } } },
        a_f = { role = "fidget", await = 10000,
                anims = { { dict = "@idle_b", anim = "idle_f" } },
                props = { { prop = "ledger", dict = "@idle_b", anim = "idle_f_ledger" } } },
        a_g = { role = "fidget", await = 8500,
                anims = { { dict = "@idle_c", anim = "idle_g" } },
                props = { { prop = "ledger", dict = "@idle_c", anim = "idle_g_ledger" } } },
        a_h = { role = "fidget", await = 11000,
                anims = { { dict = "@idle_c", anim = "idle_h" } },
                props = { { prop = "ledger", dict = "@idle_c", anim = "idle_h_ledger" } } },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            props = {
                { prop = "ledger", at = 0,    dict = "@stand_exit", anim = "exit_front_ledger" },
                { prop = "pencil", at = 1000, discard = true },
                -- Women re-grip the ledger before letting it go.
                { prop = "ledger", at = 2700, attach = "Ledger.FemaleGrab", when = { isMale = false } },
                { prop = "ledger", at = 4000, discard = true },
            },
            await = "auto",
        },
    },
})

-- The clipboard. Same shape, two props, and the pencil arrives FIRST — you're already holding it
-- when the board comes up.
--
-- Six more fidgets (`inspect_bedding`, `inspect_waterTrough`, `inspect_fence`, …) are NOT here:
-- they're gated on `inAnimalStall` / `interactWaterTrough` / `inspectFence` and their bodies call
-- `DoRanchJob`. Both halves belong to da_ranching — the keywords move to the plugin that owns them
-- (issue 06) and the interact lookup arrives with da_interact (Phase 2). Today, in da_xanims, every
-- one of those keywords silently evaluates FALSE anyway (GetInteractData returns empty tables), so
-- nothing here is lost that currently works.
da_anims.scenario("WorldHumanClipboard", {
    name = "Clipboard",
    menu = { work = { key = "q" } },
    dict = "amb_work@world_human_clipboard@male_a",

    defaults = { flag = Flag.MoveHigh },
    props    = { nubpencil = { propset = "Clipboard.Pencil" }, clipboard = { propset = "Clipboard" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_back_rf" } },
            props = {
                { prop = "nubpencil", at = 0,    attach = "Clipboard.Pencil" },
                { prop = "clipboard", at = 1000, attach = "Clipboard"        },
            },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
            guard = { canJump = false, canRun = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "w", label = "Look Up"    },
                { fidget = "a_b", key = "d", label = "Look Right" },
                { fidget = "a_c", key = "q", label = "Distracted" },
                { fidget = "b_d", key = "a", label = "Look Left"  },
                { fidget = "b_e", key = "r", label = "Relax"      },
                { fidget = "b_f", key = "s", label = "Stretch"    },
                { fidget = "c_g", key = "1", label = "Count"      },
                { fidget = "c_h", key = "e", label = "Wary"       },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        b_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        b_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        b_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        c_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        c_h = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_h" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            props = {
                { prop = "clipboard", at = 2500, discard = true },
                { prop = "nubpencil", at = 2500, discard = true },
            },
            await = "auto",
        },
    },
})

-- Ragdoll: no animation at all, just a state you're held in. It's the one scenario whose whole
-- content is an EVENT — there's nothing to declare, so this is what a hook is legitimately for.
--
-- The loop asks `ctx:valid()` every tick, so it stops the moment the run ends (exit, guard break,
-- another scenario starting). da_xanims tracked the same thing with `info.ragdoll = true` and a
-- flag its exit hook had to remember to clear — a hook cleaning up after a hook.
local function keepRagdolled(ctx)
    Citizen.CreateThread(function()
        while ctx:valid() do
            SetPedToRagdoll(ctx.run.ped, 2000, 3000, 0, false, false, false)
            Citizen.Wait(500)
            ResetPedRagdollTimer(ctx.run.ped)
        end
    end)
end

da_anims.scenario("ragdoll", {
    name = "Ragdoll",
    menu = { root = { key = "r" } },
    -- The one scenario that opts out of the ENTIRE deny list: you can flop over mounted, armed,
    -- aiming, swimming, sprinting, as an animal. Falling over is always available.
    when = {
        isAnimal = allow, isSwimming = allow, isAiming = allow, onMount = allow,
        hasWeapon = allow, hasPrimaryWeapon = allow, hasSecondaryWeapon = allow,
        isSprinting = allow, isMountSprinting = allow,
    },

    states = {
        enter = {
            role  = "enter",
            anims = {},
            await = false,   -- don't block: the idle is where the ragdoll lives
            next  = "idle",
        },
        idle = {
            role   = "idle",
            anims  = {},
            events = { { at = 0, run = keepRagdolled } },
        },
        exit = { role = "exit", anims = {} },
    },
})
