-- The run, activation tokens, and hooks (issue 02). This is the issue that kills the AnimInfo race.
--
-- Three lifetimes, three tokens. AnimInfo had NONE of them, which is exactly why it couldn't tell
-- them apart:
--
--   activationId   globally monotonic, one per STATE ENTRY   governs hook validity + timeline rows
--   runId          one per run                               governs prop scoping (the transition diff)
--   (none)         persistent props                          outlive the run entirely
--
-- A run id alone is NOT enough. The run outlives the scenario (a transition preserves it, so the
-- banjo isn't put away and taken back out), so a run-scoped token would let a stale hook from
-- `banjo_sit` exit `banjo_song` — the same race, one level up. Tokens key on the ACTIVATION.
--
-- Steering is a CALL, not a return value: ctx:goto/exit/abort. Hooks return nothing. The engine
-- never reads a hook's return value — reading `gotoIdle`/`gotoExit`/`next`/`exit` back off a
-- mutated-and-returned table was the race.
local Core = AnimsCore

local Run = {}
Core.run = Run

-- ===================== ctx =====================

-- Handed to every hook. Every method is SELF-CHECKING against the activation it was created for: a
-- stale call is a no-op plus a debug line, never a corruption. That's what lets cleanup stop
-- waiting on in-flight hooks (da_xanims spun on a `RunningHooks` set with a 10s timeout).
local function makeCtx(run)
    local activationId = run.activationId

    local ctx = {
        run      = run,
        args     = run.args,      -- plain data from the caller
        data     = run.data,      -- scratch owned by the scenario's hooks; the engine never reads it
        scenario = run.scenario.id,
    }

    function ctx:valid() return run.activationId == activationId end

    local function guardStale(what)
        if run.activationId ~= activationId then
            log.debug(("anims: dropped stale ctx:%s() from activation %d (current %d)")
                :format(what, activationId, run.activationId or -1))
            return true
        end
        return false
    end

    -- The PRD calls this `ctx:goto()`, but `goto` is a reserved word in Lua 5.4 — `ctx:goto(id)`
    -- will not parse at a call site. It's `ctx:go(id)`.
    function ctx:go(stateId)
        if guardStale("go") then return end
        Core.queue.go(stateId)
    end

    function ctx:exit()
        if guardStale("exit") then return end
        Core.queue.exit()
    end

    function ctx:abort()
        if guardStale("abort") then return end
        Core.queue.cancel("abort")
    end

    function ctx:prop(name) return Core.entity.getProp(name) end
    function ctx:actor(name) return Core.entity.getActor(name) end

    return ctx
end

-- ===================== the run =====================

Run.active = function() return Core.run.current end

Run.start = function(scenario, args)
    local runId = Core.nextRunId
    Core.nextRunId = runId + 1

    Core.run.current = {
        runId    = runId,
        scenario = scenario,
        -- `ped` is a FIELD, not a module global. animQueue.lua called PlayerPedId() in a dozen
        -- places and sometimes read AnimInfo.ped instead — they disagree after a respawn.
        ped      = PlayerPedId(),
        args     = args or {},
        data     = {},
        state    = nil,
        activationId = nil,
        layers   = {},
        pending  = {},
        startedAt = GetGameTimer(),
    }
    log.debug("anims: run", runId, "started:", scenario.id)
    return Core.run.current
end

-- `onEnd(ctx, reason)` — "the timeline finished, and why". Fired exactly ONCE per activation, on
-- every way OUT of a state, not just at the end of the run:
--
--   completed    the timeline ran out and the queue advanced
--   interrupted  something else was entered on top of it (a menu pick, ctx:go)
--   guard/exit/abort/…                                    (whatever Run.finish was given)
--
-- It has to be every departure, because a state can own a side effect that must be undone whichever
-- way it ends. A song's audio is the case that forced it: finish the song, pick another option
-- half-way through, or break the guard — the music must stop in all three, and before this it only
-- stopped in the third.
Run.endState = function(run, reason)
    if not run or not run.state or run.stateEnded then return end
    run.stateEnded = true

    local onEnd = run.state.onEnd
    if not onEnd then return end

    local ok, e = pcall(onEnd, run.ctx, reason)
    if not ok then log.error("anims: onEnd errored: " .. tostring(e)) end
end

-- Enter a state: a NEW activation. Everything keyed to the old one — the driver thread, the guard,
-- any in-flight hook's ctx — becomes stale at this line, with no cleanup call needed.
Run.activate = function(run, state)
    -- ===================== the per-edge blend override =====================
    --
    -- `nextBlendIn` on the state we are LEAVING, spent on the state we are entering. This is
    -- da_xanims' `nextBlendInSpeed`, which the port dropped: upstream set it per transition, so how
    -- hard the target idle blended in depended on WHERE YOU CAME FROM.
    --
    -- It exists because `blendIn` is declared by the ARRIVING state and one number cannot serve two
    -- paths in. A slow, weighty `enter` wants the idle to ease in under it (0.75); the fidget that
    -- flicks back to that same idle a second later wants it snapped on (3.0), or the fidget's own
    -- blendOut is overtaken by a blendIn that crawls and the ped visibly floats between poses.
    -- Whichever value the idle declares is wrong for one of those two edges. So the SOURCE gets to
    -- override it: `enter` says `nextBlendIn = 0.75`, the idle keeps its fast `blendIn`, and the
    -- fidget path is untouched.
    --
    -- Captured HERE, not in the queue, because every way into a state comes through activate — the
    -- queue's advance, a cross-scenario transition landing on the target's idle, a menu pick, a
    -- hook's ctx:go. The edge is only knowable at the moment `run.state` is replaced.
    --
    -- ONE activation, then gone: the next activate() overwrites it (with nil, unless that state also
    -- declared one), so it cannot leak past the handoff it was authored for.
    local leaving = run.state
    run.forcedBlendIn = leaving and leaving.nextBlendIn or nil

    -- The editor's preview seeds the FIRST arrival, where there is no state to have left: previewing
    -- an idle cold still has to look like the idle you'd have blended into from the enter, or the
    -- author tunes a blend they'll never see. `Queue.preview` sets this from the predecessor it
    -- already reconstructs props from; consumed by the first activation and never seen again.
    if run.forcedBlendIn == nil then run.forcedBlendIn = run.seedBlendIn end
    run.seedBlendIn = nil

    -- Leaving the previous state. If the queue advanced normally it has already reported
    -- `completed`; anything else that lands here is an interruption.
    Run.endState(run, "interrupted")

    run.activationId = Core.nextActivation()
    run.state        = state
    run.stateEnded   = false
    run.stateStarted = GetGameTimer()
    run.fired        = 0
    run.loops        = 0
    run.ctx          = makeCtx(run)
    run.guardArmed   = nil
    return run.activationId
end

-- Stop what this run started. ONE cleanup implementation — the guard, `/anims reset`, a normal exit
-- and a death all come through here.
Run.finish = function(reason, opts)
    local run = Core.run.current
    if not run then return end
    opts = opts or {}

    -- Invalidate first. Every driver thread, guard thread and hook ctx keyed to this activation is
    -- dead from this assignment on, so nothing can race the teardown below.
    run.activationId = Core.nextActivation()

    -- onEnd still runs, with the ctx it was authored against — but that ctx is now stale, so its
    -- steering calls (ctx:go/exit/abort) are no-ops. A cleanup hook cannot resurrect the run.
    Run.endState(run, reason)

    -- Stop each row with its own blendOut (ADR-0013). NOT ClearPedTasks — that would skip the
    -- blend and snap every live row.
    Core.timeline.stopLayers(run)

    -- Then hand the streamer back every anim dict this run asked for. Held for the whole run rather
    -- than released after each TaskPlayAnim, because two rows sharing a dict would otherwise release
    -- it out from under each other — see holdDict in timeline_cl_ctl.
    Core.timeline.releaseDicts(run)

    if opts.dropProps then
        for _, name in ipairs(Core.entity.propNames()) do
            Core.entity.detachProp(name, { velocity = 0.8 })
        end
    end
    Core.entity.releaseRun(run.runId)

    Core.run.current = nil
    log.debug("anims: run", run.runId, "ended:", reason)
end

-- The escape hatch, and the one teardown that assumes NOTHING.
--
-- Every path above is a graceful one: `finish` returns early when `Core.run.current` is nil, and
-- `stopLayers` blends out only the layers the run table knows about. Both are correct right up until
-- the run table is the thing that's wrong — a resource restart drops it while the player's
-- TaskPlayAnim keeps playing, and then there is no run to finish, no layers to stop, and no way out.
-- The player is simply stuck in an animation with a script that no longer believes it started one.
--
-- So this one talks to the PED, not to the bookkeeping: whatever the engine thinks is running, stop
-- it. ClearPedTasksImmediately, not a blend — this is the "I am stuck" path, and a graceless snap
-- out of an animation beats a graceful stay in it.
Run.forceStop = function()
    local ped = PlayerPedId()

    -- Orphan every thread still holding an activationId, whether or not a run exists to invalidate.
    -- The driver, guard and hook threads all check theirs against the current one and bail.
    local run = Core.run.current
    Core.nextActivation()
    Core.run.current = nil

    -- The dicts that run asked for go back too: this path drops the run table, and the streamer
    -- would otherwise hold them for the rest of the session with nobody left to release them.
    if run then Core.timeline.releaseDicts(run) end

    ClearPedTasksImmediately(ped)
    ClearPedSecondaryTask(ped)

    -- Props/actors are the other half of a leak, and discarding them deletes rather than drops:
    -- a dropped prop from a run nobody remembers is litter.
    Core.entity.clearAll()

    log.info("anims: force stopped")
end

-- Resource stop: the player keeps whatever task they were playing when the script vanished, so
-- clear it. (Props and actors are deleted by the entity controller's own handler.)
AddEventHandler("onResourceStop", function(res)
    if res ~= GetCurrentResourceName() then return end
    local ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    ClearPedSecondaryTask(ped)
end)

Core.run.current = nil
