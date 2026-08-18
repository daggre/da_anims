-- Scenarios that exist only to be driven by da_test (`testrun anims`).
--
-- They live HERE, not in da_test, for the reason the whole resource is shaped this way: a scenario
-- carries real hook functions, and functions do not marshal across an export hop. A test that needs
-- a hook needs the hook to be compiled into da_anims.
--
-- They're prefixed `_test_` and carry no `menu`, so they never appear in the player-facing tree.

-- The activation-race test (issue 02). The hook sleeps well past the point where the player will
-- have exited, then calls ctx:exit(). ctx is self-checking against the activationId it was made
-- for, so the late call must be DROPPED — not exit whatever run happens to be current by then.
--
-- This is the case a run-scoped token would miss: the run outlives the scenario, so a stale hook
-- from banjo_sit could otherwise exit banjo_song.
da_anims.scenario("_test_stale_hook", {
    name = "[test] stale hook",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role   = "idle",
            anims  = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            -- Fires at t=0 of the idle, sleeps 5s, then tries to steer. By then the test has
            -- exited this run and started another.
            events = {
                { at = 0, run = function(ctx)
                    Citizen.CreateThread(function()
                        Citizen.Wait(5000)
                        _ENV.__anims_test_staleFired = true
                        _ENV.__anims_test_staleValid = ctx:valid()
                        ctx:exit()      -- must be a no-op: this activation is long gone
                    end)
                end },
            },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- A second scenario to start after the first has exited, so the stale ctx:exit() above has
-- something it could wrongly kill.
da_anims.scenario("_test_bystander", {
    name = "[test] bystander",
    -- A REAL dict. It was `amb_rest@world_human_hand_on_hip@male_a`, which does not exist — so this
    -- fixture tasked nothing and the lifecycle tests that lean on it were exercising a run whose
    -- anims never played. Caught by `everyRowDictLoads` (issue 12), which is the whole point of it.
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- The transition prop diff (issue 04). Three scenarios sharing a run:
--
--   _test_prop_a  declares { ledger, pencil }
--   _test_prop_b  declares { ledger }           <- ledger KEPT (in both), pencil DROPPED (old only)
--   _test_prop_c  declares { pencil }           <- pencil is NEW here, ledger dropped
--
-- The run OUTLIVES the scenario, which is the whole reason the diff exists: banjo_sit -> banjo_song
-- must not put the banjo away and take it straight back out. The diff derives entirely from
-- declarations the author already writes — no group concept, no new field.
da_anims.scenario("_test_prop_a", {
    name  = "[test] props A",
    dict  = "amb_work@world_human_write_notebook@male_a",
    props = { ledger = { propset = "Ledger" }, pencil = { propset = "Pencil" } },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_lf", flag = Flag.MoveHigh } },
            props = {
                { prop = "ledger", at = 0, attach = "Ledger" },
                { prop = "pencil", at = 0, attach = "Pencil" },
            },
            await = 600,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
            menu  = {
                { fidget = "to_b", key = "1", label = "[test] to B" },
                { fidget = "to_c", key = "2", label = "[test] to C" },
            },
        },
        to_b = { role = "transition", to = "_test_prop_b", await = 200, anims = {} },
        to_c = { role = "transition", to = "_test_prop_c", await = 200, anims = {} },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.MoveHigh } },
            await = 300,
        },
    },
})

da_anims.scenario("_test_prop_b", {
    name  = "[test] props B (keeps the ledger)",
    dict  = "amb_work@world_human_write_notebook@male_a",
    props = { ledger = { propset = "Ledger" } },

    states = {
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
        },
        -- Somewhere in B that ISN'T its idle, so "arrived where the player picked" is
        -- distinguishable from "landed on the idle" (anims `transitionArrivesAtThePick`).
        wave = {
            role  = "fidget",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHigh } },
            await = 400,
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.MoveHigh } },
            await = 300,
        },
    },
})

da_anims.scenario("_test_prop_c", {
    name  = "[test] props C (ledger goes away, pencil arrives)",
    dict  = "amb_work@world_human_write_notebook@male_a",
    props = { pencil = { propset = "Pencil" } },

    states = {
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
            props = { { prop = "pencil", at = 0, attach = "Pencil" } },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.MoveHigh } },
            await = 300,
        },
    },
})

-- Throwing a prop away ON THE WAY OUT. The whole gesture — flick it, let it land, then it's gone —
-- is one row, and it has a race in it the exit is the only place that can hit: `await` ending the
-- run fires `releaseRun`, which DELETES every prop the run owns. A cigarette flicked at 2800ms with
-- a 4300ms exit was therefore cut out of the air a second and a half after it left the hand, and
-- `settle = 5000` was a lie. The detach hands ownership to the settle thread now.
--
-- Short numbers on purpose (throw at 100, run ends at 300, settles by ~900) so the test costs a
-- second, not the ten the real cigarette would.
da_anims.scenario("_test_throw", {
    name  = "[test] throws its prop on exit",
    dict  = "amb_work@world_human_write_notebook@male_a",
    props = { pencil = { propset = "Pencil" } },

    states = {
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
            props = { { prop = "pencil", at = 0, attach = "Pencil" } },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.MoveHigh } },
            props = { { prop = "pencil", at = 100,
                        detach = { velocity = 0.5, settle = 600, discard = true } } },
            await = 300,
        },
    },
})

-- `onEnd` STEERING a completed state. The hook is documented as firing on every departure, including
-- a clean one — which is the only way to say "that was the last bite of the apple, stop eating",
-- because you cannot know it until the bite has played. But Queue.advance used to walk on to the idle
-- immediately afterwards, dragging the run straight back out of the exit the hook had just started,
-- one line after it asked for it. The run would then park on the idle forever, holding a prop it had
-- already thrown away.
da_anims.scenario("_test_steer", {
    name  = "[test] onEnd steers a completed state",
    dict  = "amb_work@world_human_write_notebook@male_a",

    states = {
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHighLoop } },
        },
        last = {
            role  = "fidget",
            anims = { { dict = "@base", anim = "base", flag = Flag.MoveHigh } },
            await = 300,
            onEnd = function(ctx, reason)
                if reason == "completed" then ctx:exit() end
            end,
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front", flag = Flag.MoveHigh } },
            await = 300,
        },
    },
})

-- The two things the MUSIC system needed and the timeline could not do (Phase 2). Both are engine
-- primitives, so they're proved on a scenario with a 900ms cycle instead of a 134-second song.
--
--   1. `onEnd(ctx, reason)` on EVERY departure, not just at run end. A song owns an audio stream
--      that must stop whether the song finishes, is interrupted by the next menu pick, or the run
--      is torn down. It only ever fired on teardown before.
--   2. `loop = { from = <ms> }` — a loop REGION on the timeline. An endless instrument style plays
--      its intro once and then repeats its body forever; a timeline is finite.
da_anims.scenario("_test_music", {
    name = "[test] onEnd + loop region",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            menu  = {
                { fidget = "short", key = "1", label = "[test] short" },
                -- A FOLDER: the thing thirteen songs need, and the thing upstream faked by
                -- inventing a second idle.
                { folder = "songs", key = "f", label = "[test] songs", options = {
                    { fidget = "song",  key = "a", label = "[test] song"  },
                    { fidget = "style", key = "b", label = "[test] style" },
                } },
            },
        },

        -- A short fidget that reports how it ended. `completed` when its own await elapses;
        -- `interrupted` when something else is entered on top of it.
        song = {
            role  = "fidget",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop, hold = -1 } },
            await = 1500,
            onEnd = function(_, reason) _ENV.__anims_test_endReason = reason end,
        },

        short = {
            role  = "fidget",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop, hold = -1 } },
            await = 200,
        },

        -- Three rows, a 900ms cycle, rewinding to 300ms: row 1 is the "intro" and plays once.
        style = {
            role  = "fidget",
            anims = {
                { at = 0,   dict = "@base", anim = "base", flag = Flag.Loop, hold = -1 },
                { at = 300, dict = "ai_gestures@instruments@banjo@seated@male@normal",
                            anim = "banjo_base", flag = Flag.MoveLoop, hold = -1 },
                { at = 600, dict = "amb_wander@world_human_banjo_wander@male_a@base",
                            anim = "base", flag = Flag.MoveHighLoop, hold = -1 },
            },
            await = 900,
            loop  = { from = 300 },
        },

        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- A three-row timeline on one state: a full-body primary plus two upper-body layers that supersede
-- each other over time. This is banjo_sit's five-state scaffold in miniature — proving the collapse
-- the whole timeline model exists to enable (issue 03).
da_anims.scenario("_test_layers", {
    name = "[test] layered timeline",
    dict = "amb_misc@world_human_sit_guitar@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = {
                { at = 0,    dict = "@base", anim = "base", flag = Flag.Loop, hold = -1 },
                { at = 300,  dict = "ai_gestures@instruments@banjo@seated@male@normal",
                             anim = "banjo_base", flag = Flag.MoveLoop, hold = -1 },
                { at = 1200, dict = "amb_wander@world_human_banjo_wander@male_a@base",
                             anim = "base", flag = Flag.MoveHighLoop, hold = -1,
                             taskFilter = "rightarm_nospine_filter" },
            },
            -- The queue advances on `await`, NOT on the layers: rows whose `hold` outlives it are
            -- fire-and-forget, tracked in the layer set, and stopped at cleanup.
            await = 2000,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            await = 300,
        },
    },
})

-- The per-edge blend override (`nextBlendIn`). Two paths arrive at the SAME idle:
--
--   enter -> idle    the enter forces a slow 0.5, because it's a weighty pose the idle should ease
--                    in under rather than snap on top of
--   fidget -> idle   nothing forces anything, so the idle blends in at the 8.0 it declares
--
-- One `blendIn` on the idle cannot serve both, which is the whole reason the field exists. The test
-- reads the blend each arrival was actually played with off the layer set.
da_anims.scenario("_test_blend", {
    name = "[test] per-edge blend override",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 300,
            next  = "idle",
            -- The whole point: the idle arrives at 0.5 from HERE, and at its own 8.0 from anywhere
            -- else.
            nextBlendIn = 0.5,
        },
        idle = {
            role  = "idle",
            anims = {
                { dict = "@base", anim = "base", flag = Flag.Loop, blendIn = 8.0 },
                -- A LATER row, to prove the override is scoped to the arrival: `at > 0` is a beat of
                -- its own and keeps the blend it declared, however you got into the state. A
                -- different anim from the row above, so the test can tell the two layers apart.
                { at = 400, dict = "@idle_a", anim = "idle_b", flag = Flag.MoveHigh, blendIn = 2.0,
                  taskFilter = "rightarm_nospine_filter" },
            },
        },
        wave = {
            role  = "fidget",
            anims = { { dict = "@idle_a", anim = "idle_a", flag = Flag.MoveHigh } },
            await = 300,
            next  = "idle",
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- TWO ROWS, ONE DICT — the shape that exposed the dict-lifetime bug.
--
-- A state where a later row plays out of a dict an earlier row already used. `da_anim.ped` used to
-- hand the dict back to the streamer after every TaskPlayAnim, so the second row released a dict the
-- first row's anim was still playing out of: the later row read as STOPPING the animation rather than
-- playing one, and the full-body loop underneath went with it.
--
-- Deliberately mirrors a real authored state (a drunk-dancing fidget): a looping full-body base that
-- has to survive the whole state, plus two upper-body rows seconds apart out of one dict.
da_anims.scenario("_test_dict_reuse", {
    name = "[test] one dict, two rows",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = {
                -- The full-body loop that must still be playing at the end. `hold = -1` (the default)
                -- and Flag.Loop: nothing about this row should ever end on its own.
                { at = 0,   dict = "@base", anim = "base", flag = Flag.Loop },
                -- Two upper-body rows out of ONE dict, far enough apart that the streamer has had
                -- every chance to reclaim it in between.
                { at = 300,  dict = "@idle_a", anim = "idle_a", flag = Flag.MoveHigh },
                { at = 1500, dict = "@idle_a", anim = "idle_b", flag = Flag.MoveHigh },
            },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- A LATE ROW IN A STATE WITH NO `await` — the poll bug.
--
-- With no `await` the queue blocks by polling one row until its clip ends. It polled `primaryRow`:
-- the first full-body row IN CONFIG ORDER. Author rows out of order — which the timeline editor does
-- routinely, and which a hand-written config does whenever you append a beat — and that row is
-- neither the first nor the last in time. The state then ended when THAT clip finished, before the
-- later rows had fired at all, and cleanup blended out everything still playing.
--
-- Shaped like the fidget that surfaced it: the row the old rule would have watched is deliberately
-- listed FIRST and ends early, while the row that matters plays much later.
da_anims.scenario("_test_late_row", {
    name = "[test] a row after the poll would have ended",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            menu  = { { fidget = "late", key = "1", label = "[test] late row" } },
        },
        -- NO `await`: this is the state the poll governs. The full-body row is listed first and is
        -- short; the row the test watches for fires 2.5s later.
        late = {
            role  = "fidget",
            anims = {
                { at = 0,    dict = "@idle_a", anim = "idle_a" },
                { at = 2500, dict = "@idle_b", anim = "idle_d", flag = Flag.MoveHigh },
            },
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})

-- `clearLayers`: a full-body row interrupting a LOOPING upper-body one.
--
-- The two slots are independent (ADR-0013), so a full-body row replaces the full-body slot and leaves
-- the layer running — which for a looping layer means forever, over the top of everything that
-- follows. Authors were evicting it by hand with a throwaway 10ms upper-body row.
--
--   loop_layer   an upper-body loop that will never stop on its own
--   takeover     a full-body row with `clearLayers`, which must take it down
da_anims.scenario("_test_clear_layers", {
    name = "[test] clearLayers",
    dict = "amb_rest@world_human_badass@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter", anim = "enter_back_rf" } },
            await = 200,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = {
                { at = 0, dict = "@base", anim = "base", flag = Flag.Loop },
                -- The layer that never ends by itself.
                { at = 200, dict = "@idle_a", anim = "idle_a", flag = Flag.MoveHighLoop },
            },
            menu = { { fidget = "takeover", key = "1", label = "[test] take over" } },
        },
        -- A full-body row that says "no more layering". Without `clearLayers` the loop above rides
        -- straight over it.
        takeover = {
            role  = "fidget",
            anims = { { at = 0, dict = "@idle_b", anim = "idle_d", clearLayers = true } },
            await = 1200,
        },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit", anim = "exit_front" } },
            await = 200,
        },
    },
})
