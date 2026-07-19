-- The queue (issue 04): roles, one idle, cross-scenario transitions.
--
-- Roles are EXPLICIT. This replaces `IsStateType`, which did
-- `string.sub(name, 1, #"idle") == "idle"` — so state ids *had* to be spelled `idle_a`/`exit_front`,
-- and `exit_` needed a special case to not look like `exit`.
local Core = AnimsCore

local Queue = {}
Core.queue = Queue

local function enter(run, state)
    local activationId = Core.run.activate(run, state)

    -- Preview inheritance: the FIRST state a preview enters carries in the props its skipped
    -- predecessors would have left. Establish them here, before this state's own prop rows fire, so
    -- an exit that detaches an inherited prop finds it already on the ped. Consumed once per run.
    if run.establishCarried then
        local carried = run.establishCarried
        run.establishCarried = nil
        Core.timeline.establishProps(run, carried)
    end

    if state.guard then Core.guard.arm(run, state) end
    if state.effects then Core.applyEffects(state.effects) end

    Core.timeline.play(run, state, function()
        -- Guard the advance too: the state may have been left (exit, transition, guard break)
        -- while its timeline was still running.
        if run.activationId ~= activationId then return end
        Queue.advance(run, state)
    end)
end

-- Where a state goes when its `await` elapses. This is the whole role table, in code.
function Queue.advance(run, state)
    local s = run.scenario

    if state.role == "idle" then
        return   -- park. The menu opens from here; the guard is watching.
    end

    -- Everything below LEAVES this state, and it leaves it because its timeline ran out. That's
    -- `completed` — Run.activate would otherwise call it an interruption.
    --
    -- The hook can STEER from in here, and that is the whole point of `onEnd` firing on a completed
    -- state: "the apple is finished, stop eating" is a decision you can only make once the last bite
    -- has actually played. So if the hook moved the run itself (ctx:exit / ctx:go), this advance is
    -- stale — walking on to the idle would drag the run back out of the exit the hook just started,
    -- one line after it asked for it.
    local activationId = run.activationId
    Core.run.endState(run, "completed")
    if run.activationId ~= activationId then return end

    if state.role == "exit" then
        Core.run.finish("completed")
        return
    end

    if state.role == "transition" then
        Queue.transition(run, state)
        return
    end

    -- enter / fidget
    local nextId = state.next
    if not nextId then
        -- A fidget returns to the idle. There is exactly ONE, so nothing has to guess — the old
        -- `_, animInfo.idle = next(animLib.idles)` picked an ARBITRARY hash key.
        nextId = s.idleId
    end

    if not nextId then
        -- A scenario with only an enter runs it and ends.
        Core.run.finish("completed")
        return
    end

    enter(run, s.states[nextId])
end

-- Bridge to a SIBLING scenario. The run OUTLIVES the scenario — banjo_sit -> banjo_song must not
-- put the banjo away and take it back out.
function Queue.transition(run, state)
    local target = Core.get(state.to)
    if not target then
        log.error("anims: transition to unknown scenario '" .. tostring(state.to) .. "'")
        Core.run.finish("abort")
        return
    end
    if not target.idle then
        log.error("anims: transition target '" .. target.id .. "' has no idle")
        Core.run.finish("abort")
        return
    end

    -- The prop diff. Compare DECLARED prop names: in both -> keep attached, untouched (the banjo);
    -- old only -> detach + delete; new only -> the target's timeline attaches it. No group concept
    -- and no new field — it falls out of declarations the author already writes, and it handles
    -- what a group can't: banjo_sit -> smoke puts the banjo away and produces a cigarette with
    -- nobody authoring that.
    Core.entity.diffProps(run.scenario.props, target.props)

    run.scenario = target
    -- Arrive at the IDLE. The target's `enter` is skipped — you're already sitting.
    enter(run, target.idle)
end

-- Where this run will COME TO REST if nothing else happens — not where it is right now.
--
-- The menu has to ask this. Open it mid-fidget and "the current state" is the fidget, which has no
-- menu of its own, so the player gets dumped at the root — even though a second later they'll be
-- back on the idle they just came from. The menu should offer the options they're about to have.
-- (da_xanims did the same walk in `getFinalAnim`.)
--
-- Returns the scenario and state it settles on, or nil if the run is ending (an exit settles
-- nowhere — the root menu is then the right answer).
Queue.destination = function(run)
    local scenario, state = run.scenario, run.state
    if not state then return nil end

    local seen = {}
    while state do
        if state.role == "exit" then return nil end
        if state.role == "idle" then return scenario, state end

        if state.role == "transition" then
            -- A transition lands on the TARGET's idle, and the target is a different scenario —
            -- so the menu it should show is the target's, not the one we're leaving.
            local target = Core.get(state.to)
            if not target or not target.idle then return nil end
            return target, target.idle
        end

        -- enter / fidget: follow `next`, or fall back to the one idle.
        if seen[state.id] then return nil end   -- a config cycle; don't spin
        seen[state.id] = true

        local nextId = state.next or scenario.idleId
        state = nextId and scenario.states[nextId] or nil
    end
    return nil
end

-- ===================== public entry points =====================

-- `play(id, stateId, args)`. Entering a scenario while one is running exits the active one first —
-- a RULE OF THE QUEUE, not a special case buried in an event handler.
-- `opts.ignoreWhen` skips the availability gate — the editor previews a scenario whether or not its
-- `when` currently passes (you author it where it can't yet trigger). Normal play never sets it.
Queue.play = function(scenarioId, stateId, args, opts)
    local s = Core.get(scenarioId)
    if not s then
        log.error("anims: no scenario '" .. tostring(scenarioId) .. "'")
        return false
    end

    local ignoreWhen = opts and opts.ignoreWhen

    if not ignoreWhen and s.when and not Core.condition.check(s.when) then
        log.debug("anims: scenario '" .. scenarioId .. "' is not available right now (`when` failed)")
        return false
    end

    local state = stateId and s.states[stateId] or s.enter or s.idle
    if not state then
        log.error("anims: scenario '" .. scenarioId .. "' has no state '" .. tostring(stateId) .. "'")
        return false
    end
    if not ignoreWhen and state.when and not Core.condition.check(state.when) then
        log.debug("anims: state '" .. state.id .. "' is not available right now (`when` failed)")
        return false
    end

    local run = Core.run.current
    if run and run.scenario.id == scenarioId then
        -- Same scenario: this is a fidget/transition pick from the menu, not a re-entry.
        enter(run, state)
        return true
    end

    -- Exiting the active run first means waiting for its exit timeline, so this leg needs a thread.
    Citizen.CreateThread(function()
        if Core.run.current then
            Queue.exit()
            Core.waitForIdleQueue()
        end
        local run = Core.run.start(s, args)
        -- Only the editor's preview sets this (Queue.carriedStates); normal play leaves it nil.
        if opts and opts.establishCarried then run.establishCarried = opts.establishCarried end
        enter(run, state)
    end)
    return true
end

-- Editor preview: play a state the way you'd REACH it in game, not from a cold jump.
--
-- A fidget is meant to LAYER over the idle — many are upper-body only and rely on the idle's
-- full-body loop to hold the lower body. Jumping straight into such a fidget from a fresh run leaves
-- the legs on the game's default idle (or nothing). So establish the idle first, let its base row
-- task onto the ped, then `go` onto it — which is exactly what picking a fidget from the menu does
-- (entering a state does NOT stop the previous state's layers, so the idle persists underneath).
--
-- Every other role plays from where it naturally starts.
-- The predecessor states whose props a previewed state INHERITS — the ones you'd have passed
-- through in game but a direct jump skips. `enter` starts cold. An idle or fidget assumes what
-- `enter` left (the fidget path replays the idle by PLAYING it, so only `enter` is missing). An exit
-- or transition assumes the whole enter->idle history. Returns nil when nothing is inherited, and
-- the ordering (enter before idle) is the replay order establishProps needs.
Queue.carriedStates = function(s, state)
    if not state or state.role == "enter" then return nil end
    local out = {}
    if s.enter then out[#out + 1] = s.enter end
    if (state.role == "exit" or state.role == "transition") and s.idle then
        out[#out + 1] = s.idle
    end
    return out[1] and out or nil
end

Queue.preview = function(scenarioId, stateId, opts)
    local s = Core.get(scenarioId)
    if not s then return false end
    local state = stateId and s.states[stateId] or nil

    -- Reconstruct the props the target inherits, and hand them to whichever state's `enter` runs
    -- first (the idle for a fidget, else the target itself) — see enter() and establishProps.
    local playOpts = {
        ignoreWhen       = opts and opts.ignoreWhen,
        establishCarried = Queue.carriedStates(s, state),
    }

    if state and state.role == "fidget" and s.idleId and s.idleId ~= stateId then
        Citizen.CreateThread(function()
            if not Queue.play(scenarioId, s.idleId, nil, playOpts) then return end
            -- Wait for the idle run to be live and its base row to have tasked; entering the fidget
            -- makes the idle's driver thread stale, so its rows must have fired before we jump.
            local deadline = GetGameTimer() + 3000
            while GetGameTimer() < deadline do
                local run = Core.run.current
                if run and run.scenario.id == scenarioId and run.state and run.state.id == s.idleId then
                    break
                end
                Citizen.Wait(10)
            end
            Citizen.Wait(120)
            Queue.go(stateId)
        end)
        return true
    end

    return Queue.play(scenarioId, stateId, nil, playOpts)
end

-- Jump to another state of the CURRENT scenario. This is what a hook's ctx:go() calls.
Queue.go = function(stateId)
    local run = Core.run.current
    if not run then return false end
    local state = run.scenario.states[stateId]
    if not state then
        log.error("anims: goto unknown state '" .. tostring(stateId) .. "'")
        return false
    end
    enter(run, state)
    return true
end

-- Graceful: play the current scenario's exit. Exit always runs the CURRENT scenario's exit, which
-- after a transition is the target's — not the one you started in.
Queue.exit = function()
    local run = Core.run.current
    if not run then return false end

    local exitState = run.scenario.exit
    if not exitState then
        Core.run.finish("exit")
        return true
    end
    enter(run, exitState)
    return true
end

-- Hard: stop, clean up, no exit anim. A committed state may declare an `onAbort` timeline — a short
-- "get me out of this gracefully" sequence, opt-in, only for the states that need it (banjo_sit's
-- 6.6s enter). `stand` and `lean` never think about it.
Queue.cancel = function(reason)
    local run = Core.run.current
    if not run then return false end

    local state = run.state
    if state and state.onAbort then
        local abortState = run.scenario.states[state.onAbort]
        if abortState then
            enter(run, abortState)
            return true
        end
    end

    Core.run.finish(reason or "interrupted")
    return true
end

-- Used by `play` when it has to exit an active run first: block until the exit's cleanup lands, so
-- the new run doesn't start on top of the old one's props.
Core.waitForIdleQueue = function()
    local cutoff = GetGameTimer() + 5000
    while Core.run.current and GetGameTimer() < cutoff do
        Citizen.Wait(50)
    end
    if Core.run.current then
        log.warn("anims: previous run did not exit in time — forcing cleanup")
        Core.run.finish("interrupted")
    end
end

-- `changeCore` was a hook; it's declarative now: `effects = { stamina = -10, health = 5 }`.
-- Values are DELTAS, matching what AnimUtil.AdjustStaminaCore did (read, add, write back).
local CORE_INDEX = { health = 0, stamina = 1, deadeye = 2 }
local GET_ATTRIBUTE_CORE = 0x36731AC041289BB1
local SET_ATTRIBUTE_CORE = 0xC6258F41D86676E0
local CHANGE_ENTITY_HEALTH = 0x835F131E7DC8F97A

Core.applyEffects = function(effects)
    local ped = PlayerPedId()
    for core, delta in pairs(effects) do
        local idx = CORE_INDEX[core]

        -- `drink = true` is the one non-core effect: it hands off to the framework's thirst
        -- (API.drink), which is what the river-wash "Drink and Spit" fidget did inside an onTrigger
        -- hook. Declarative here, so squat.lua keeps its zero-functions guarantee.
        if core == "drink" then
            if delta and API and API.drink then API.drink() end

        -- Food and water are the FRAMEWORK's, not the game's — there is no hunger attribute core to
        -- write, only an inventory that knows what a meal is worth. `changeCore = { Hunger = 15/5 }`
        -- upstream, which is what every bite of bread was.
        elseif core == "hunger" then
            if API and API.eat then API.eat(delta) end
        elseif core == "thirst" then
            if API and API.drink then API.drink(delta) end

        -- `hp` and `health` are NOT the same thing and it matters here: `health` is the attribute
        -- CORE (the inner ring that drains), while eating something rotten takes actual HEALTH.
        -- Upstream reached them through two different natives and the distinction was real, so it
        -- keeps two names rather than quietly redefining the one that already exists.
        elseif core == "hp" then
            Citizen.InvokeNative(CHANGE_ENTITY_HEALTH, ped, delta + 0.0)

        elseif not idx then
            log.warn("anims: unknown effect '" .. tostring(core) .. "'")
        else
            local cur = tonumber(Citizen.InvokeNative(GET_ATTRIBUTE_CORE, ped, idx)) or 0
            Citizen.InvokeNative(SET_ATTRIBUTE_CORE, ped, idx, math.ceil(cur + delta))
        end
    end
end
