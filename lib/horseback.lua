-- Horseback scenarios. Tier 2 of the port (issue 10).
--
-- These are the first scenarios with a real `when` gate: they exist only while mounted, so on foot
-- the whole `horseback` tag is condition-filtered out and PRUNED from the menu — you never see an
-- empty folder you can open and stare at.
--
-- The idle carries the one hook here, and it's the honest kind: a continuous stamina drain that
-- has to bail out when you run dry. It shows the ctx contract doing its job — the loop asks
-- `ctx:valid()` before every tick, so when the player leaves (or the guard breaks the run, or a
-- transition happens) the hook simply stops. It cannot steer a run it no longer belongs to.

local function drainStamina(ctx)
    Citizen.CreateThread(function()
        while ctx:valid() do
            Citizen.Wait(300)
            if not ctx:valid() then return end

            local ped = ctx.run.ped
            local stamina = tonumber(Citizen.InvokeNative(0x36731AC041289BB1, ped, 1)) or 0
            if stamina < 5 then
                -- Out of stamina: fall out of the cover pose.
                SetPedToRagdoll(ped, 2000, 3000, 0, false, false, false)
                Citizen.Wait(5)
                ctx:exit()
                Citizen.Wait(100)
                ResetPedRagdollTimer(ped)
                return
            end
            Citizen.InvokeNative(0xC6258F41D86676E0, ped, 1, math.ceil(stamina - 3))
        end
    end)
end

local function duck(id, name, key, dict)
    da_anims.scenario(id, {
        name = name,
        menu = { horseback = { key = key } },
        when = { onMount = true },
        dict = dict,

        states = {
            enter = {
                role  = "enter",
                anims = { { anim = "intro", blendIn = 1.0 } },
                next  = "idle",
            },
            idle = {
                role   = "idle",
                anims  = { { anim = "move", flag = Flag.Loop, blendIn = 1.0 } },
                events = { { at = 0, run = drainStamina } },
            },
            exit = {
                role  = "exit",
                anims = { { anim = "outro", rate = 0.03 } },
                await = 800,
            },
        },
    })
end

-- These share one dict per scenario, so every row's dict is the scenario's (an empty suffix).
duck("horse_duckleft",  "Duck Left",  "a", "veh_horseback@seat_saddle@male@cover@walk@left")
duck("horse_duckright", "Duck Right", "d", "veh_horseback@seat_saddle@male@cover@walk@right")

-- The two ride-and-talk gestures. They live in the `react` and `talk_positive` folders rather than
-- `horseback` — a player looking for "nod yes" looks under gestures, not under the horse — but they
-- only exist in the saddle, so the deny list stays and `onMount` is flipped to true rather than
-- opened up with `allow`.
local RIDENTALK = "ai_gestures@script_story@ridentalk"

da_anims.gesture("ridentalk_pos_nodding", "Nod Yes", { react = "5" }, {
    dict = RIDENTALK, anim = "positive_nodding_002", await = 1200,
    flag = Flag.Move, taskFilter = "headandneckonly_filter",
    when = { onMount = true } })

da_anims.gesture("ridentalk_pos_punct_2", "Agree Right Hand", { talk_positive = "f" }, {
    dict = RIDENTALK, anim = "positive_punctuate_002", await = 2000,
    flag = Flag.Move,
    when = { onMount = true } })
