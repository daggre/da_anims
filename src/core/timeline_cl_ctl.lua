-- The timeline (issue 03). A state owns a timeline, not an animation.
--
-- Three tracks — anims, props, events — fired in offset order by ONE driver thread per activation.
-- The two conflated da_xanims fields separate here:
--
--   hold   how long the ANIM plays   (-1 = natural end / forever)     was `animDuration`
--   await  how long the QUEUE blocks before advancing                 was `duration`
--
-- A row whose `hold` outlives the state's `await` IS fire-and-forget: it's recorded in the layer
-- set, reported live by `/anims state`, and stopped at cleanup. Nothing stopped layers in
-- da_xanims, which is why stacked anims leaked.
--
-- On cancel/transition the driver thread EXITS. Pending rows are therefore unreachable, not
-- guarded — nobody writes a check, the absence of the thread IS the check. That is the fix for the
-- nine hand-written `if info.exit then return info end` guards in ranchTools.lua.
local Core = AnimsCore

local Timeline = {}
Core.timeline = Timeline

-- ===================== who owns a dict =====================
--
-- The RUN does, for as long as it lasts. A dict is requested once and handed back once, at cleanup.
--
-- It has to be owned by something with a lifetime, because the alternative — request it, task the
-- anim, hand it straight back — breaks the moment two rows share a dict: the second row releases a
-- dict the first row's anim is still playing out of. That reads in game as the second row STOPPING the
-- animation instead of playing one, and a looping full-body row is where you see it, because it's the
-- row that was supposed to still be there.
--
-- `da_anim.ped` (da_lib) now releases only dicts it loaded itself, so anything already resident —
-- everything a state preloads — stays ours until `Run.finish` gives it back.
local function holdDict(dict)
    local run = Core.run.current
    if not run or not dict then return end
    run.dicts = run.dicts or {}
    run.dicts[dict] = true
end

-- Hand back every dict this run asked for. Called from Run.finish, after the layers are stopped —
-- nothing is playing out of them by then.
Timeline.releaseDicts = function(run)
    for dict in pairs(run.dicts or {}) do RemoveAnimDict(dict) end
    run.dicts = nil
end

local function loadDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    holdDict(dict)
    local cutoff = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dict) do
        Citizen.Wait(0)
        if GetGameTimer() > cutoff then
            log.error("anims: anim dict never loaded (bad name?): " .. tostring(dict))
            return false
        end
    end
    return true
end

-- Row values can be BINDINGS rather than literals: `rate = { from = "args.skill", min = .8, max = 1.4 }`.
-- Values are data so a builder can round-trip them; hooks are side effects only. The engine never
-- reads a hook's return value — that was the AnimInfo race.
local function resolve(value, run)
    if type(value) ~= "table" or not value.from then return value end

    local src = run
    for part in value.from:gmatch("[^%.]+") do
        src = type(src) == "table" and src[part] or nil
    end
    if src == nil then return value.default end

    local n = tonumber(src)
    if n == nil then
        -- A binding does not have to be a number. The stew's bowl is whichever one the item said it
        -- was (`args.propset` = "Cobbler"), and that is a name, not a quantity. A binding that
        -- declares min/max is asking to be a number, so a non-numeric one there is still an error.
        if value.min or value.max then return value.default end
        return src
    end

    if value.min and n < value.min then n = value.min end
    if value.max and n > value.max then n = value.max end
    return n
end

-- ===================== how long is this anim? =====================
--
-- `GetAnimDuration(dict, anim)` answers in SECONDS, as a float. It needs the dict LOADED — on a cold
-- dict it answers 0, which is indistinguishable from a typo'd anim name, so the load below is not
-- optional and this must be called from a coroutine.
--
-- This is the number the whole resource was missing. Issue 12 had to run a throwaway probe to time
-- the banjo chain by hand; every other config guessed, or inherited a guess from da_xanims. Cached
-- per dict+anim: the answer is a property of the asset and cannot change at runtime.
local lengths = {}   -- "dict|anim" -> ms, or `false` for "asked, and the engine doesn't know"

Timeline.animLength = function(dict, anim)
    if not dict or not anim then return nil end

    local key = dict .. "|" .. anim
    local hit = lengths[key]
    if hit ~= nil then return hit or nil end

    if not loadDict(dict) then
        lengths[key] = false
        return nil
    end

    local ms = math.floor(((tonumber(GetAnimDuration(dict, anim)) or 0) * 1000) + 0.5)
    if ms <= 0 then
        log.warn(("anims: GetAnimDuration knows nothing about '%s / %s' — bad anim name?")
            :format(dict, anim))
        lengths[key] = false
        return nil
    end

    lengths[key] = ms
    return ms
end

-- The row whose length the state's timing hangs off: the first FULL-BODY row, or failing that the
-- first row at all. This is what `await = "auto"` MEASURES.
local function primaryRow(state)
    for _, r in ipairs(state.anims) do
        if not Core.isLayerFlag(r.flag) then return r end
    end
    return state.anims[1]
end

-- The row a state with NO `await` waits on, which is a different question — and the one that had the
-- wrong answer.
--
-- It has to be the LAST row to start, because a state cannot be over while it still has rows
-- scheduled. This used to be `primaryRow`: the first full-body row IN CONFIG ORDER, which is neither
-- the first nor the last in time as soon as rows are authored (or edited in the timeline) out of
-- order. A real fidget with rows at 0, 2010, 8671 and 23162 hung its timing on the 8671 row purely
-- because it was typed third — so the state ended when that clip finished, around 11 seconds, the
-- 23-second row NEVER FIRED, and cleanup blended out everything still playing.
--
-- From the outside that reads exactly like "replaying the anim later in the state doesn't play, it
-- stops what's playing" — and giving the state any explicit `await` past the end makes it vanish,
-- because an explicit await never consults this at all.
--
-- A LOOPING row never ends, so it can't be what we wait for. If every row loops there is nothing to
-- wait on and the first row (plus the 30s cutoff below) is as good an answer as any.
--
-- Ties go to the later-authored row, and only the poll path uses this — `auto` still measures the
-- primary row, because it answers "how long is this animation", not "when is this state over".
local function pollRow(state)
    local pick = nil
    for _, r in ipairs(state.anims) do
        if not Core.isLoopFlag(r.flag) and (not pick or (r.at or 0) >= (pick.at or 0)) then
            pick = r
        end
    end
    return pick or state.anims[1]
end

-- ===================== the anims track =====================

-- Defaults MATCH `da_anim.ped` (da_lib), which is what every da_xanims anim was played through and
-- what therefore looked right in game. Getting these wrong shows up as a GAP between anims: a
-- slower blend-in starts the next anim from nothing, and a hard blend-out snaps the last one off
-- rather than easing it under its successor.
--
-- In particular `blendOut` is passed as da_lib passes it — POSITIVE. The hand-rolled TaskPlayAnim
-- here used to send `-blendOut` at a default of 2.0, so every row in the resource blended out four
-- times harder than upstream, and with the opposite sign. (The per-row `blendOut` that ADR-0013
-- measured is the one on `StopAnimTask` — the CANCEL path, `stopLayer` below. Different call,
-- different argument; they were being conflated.)
local BLEND_IN_DEFAULT  = 3.0
local BLEND_OUT_DEFAULT = 0.5

-- Stop one row with its own blendOut. Per ADR-0013 StopAnimTask isolates a single layer, so this
-- leaves the other rows playing.
local function stopLayer(layer)
    if layer.ped and DoesEntityExist(layer.ped) then
        -- `+ 0.0`: the blend-out is a FLOAT parameter and this one comes from a config, where
        -- `blendOut = 1` is an integer in Lua 5.4. The native takes it either way and blends
        -- wrong for the integer, so it is re-floated here the same way da_anim.ped does it.
        StopAnimTask(layer.ped, layer.dict, layer.anim, (tonumber(layer.blendOut) or 2.0) + 0.0)
    end
end

-- ===================== `clearLayers` =====================
--
-- Take the ped's upper-body layer down before this row starts.
--
-- A ped holds one full-body row and one upper-body row (ADR-0013), and they are independent: a new
-- full-body row replaces the full-body one and leaves the layer alone. That's the whole point most of
-- the time — a base loop under a fidget is the core pattern — but it has no answer for "stop layering
-- now", so a LOOPING upper-body row played on forever, over the top of whatever full-body row came
-- next. The workaround was to author a throwaway 10ms upper-body row purely to take the slot and end,
-- evicting the loop by side effect. That's a hack standing in for a missing verb.
--
-- `clearLayers = true` is the verb. It stops the layers this RUN started, each with its own blendOut,
-- so they ease out instead of being snapped off by a blanket ClearPedSecondaryTask — and it leaves
-- the full-body row underneath untouched, because StopAnimTask addresses one clip.
--
-- Only what the run started: the engine stops what it can account for, and a layer it never tasked
-- belongs to whoever did.
local function clearLayers(run, ped)
    local kept = {}
    for _, layer in ipairs(run.layers) do
        if layer.isLayer and layer.ped == ped then stopLayer(layer) else kept[#kept + 1] = layer end
    end
    run.layers = kept
end

local function playAnimRow(run, row)
    local ped = Core.entity.target(row.actor, run.ped)
    if not ped or not DoesEntityExist(ped) then
        _ENV.__anims_lastError = ("no ped for row %s (run.ped=%s exists=%s)")
            :format(tostring(row.anim), tostring(run.ped), tostring(ped and DoesEntityExist(ped)))
        return
    end
    if not loadDict(row.dict) then
        _ENV.__anims_lastError = ("dict never loaded: %s"):format(tostring(row.dict))
        return
    end

    local hold     = resolve(row.hold, run)
    local blendIn  = resolve(row.blendIn, run)  or BLEND_IN_DEFAULT
    local blendOut = resolve(row.blendOut, run) or BLEND_OUT_DEFAULT
    local rate     = resolve(row.rate, run)     or 0.0

    -- The per-edge override: the state we came FROM said how hard this state should blend in
    -- (`nextBlendIn` — see Run.activate). It applies to the ARRIVAL rows, `at = 0`, because those are
    -- the ones cross-fading with the outgoing state's last frame. A row scheduled later in the
    -- timeline is a beat of its own and keeps the blend it declared — where the player came from
    -- stopped mattering seconds ago.
    if run.forcedBlendIn and (row.at or 0) == 0 then
        blendIn = resolve(run.forcedBlendIn, run) or blendIn
    end

    -- Clear BEFORE tasking, so the layer is already on its way out as this row blends in rather than
    -- fighting it for a frame.
    if row.clearLayers then clearLayers(run, ped) end

    da_anim.ped(ped, row.dict, row.anim, {
        blendIn  = blendIn,
        blendOut = blendOut,
        duration = hold or -1,
        flags    = row.flag or 0,
        rate     = rate,
        ikFlags  = row.ikFlags or 0,
        filter   = row.taskFilter or false,
    })

    -- The layer set. Every row we started, so cleanup can stop exactly what we started — with
    -- that row's own blendOut (ADR-0013: a blanket ClearPedTasks would skip the blend and snap
    -- every live row).
    --
    -- The row's RAW blendOut (nil if it didn't say), not the play default: `stopLayer` has its own
    -- default because it's a different native taking a differently-scaled argument.
    run.layers[#run.layers + 1] = {
        ped = ped, dict = row.dict, anim = row.anim,
        blendOut = resolve(row.blendOut, run), actor = row.actor,
        startedAt = GetGameTimer(),
        -- Which slot this row occupies, so `clearLayers` can take down the upper-body ones without
        -- touching the full-body row underneath.
        isLayer = Core.isLayerFlag(row.flag),
        -- The blendIn this row was ACTUALLY played with, override included. Nothing in the engine
        -- reads it back — it's for `/anims state` and for a test to assert on, because a blend is
        -- otherwise only observable by watching the ped.
        blendIn = blendIn,
    }
end

Timeline.stopLayers = function(run)
    for _, layer in ipairs(run.layers) do stopLayer(layer) end
    run.layers = {}
end

-- What's REALLY on the ped, versus what we think is — the check `/anims state` prints.
Timeline.layerIsPlaying = function(layer)
    if not layer.ped or not DoesEntityExist(layer.ped) then return false end
    return IsEntityPlayingAnim(layer.ped, layer.dict, layer.anim, 3)
end

-- ===================== the props track =====================

-- A declaration's model, as a hash. The new shape puts `model` on the declaration (a prop id has
-- exactly one model, forever); authored as a name string, it's hashed here. A number is already a
-- hash and passes through. Legacy declarations carry `propset` instead and never reach this.
local function declModel(decl)
    local m = decl.model
    return type(m) == "string" and GetHashKey(m) or m
end

local function runPropRow(run, row)
    local decl = run.scenario.props[row.prop]
    if not decl then return end

    -- `expression` is not one of the exclusive actions below — it RIDES one. Upstream spelled
    -- "produce the bowl, full" as an attach followed by an expression call, and putting those on two
    -- rows at the same offset would leave their order to table.sort, which is not stable. So a row
    -- may attach AND express, and the expression lands after whatever the row did.
    local function express()
        if row.expression ~= nil then
            Core.entity.expressProp(row.prop, resolve(row.expression, run))
        end
    end

    local opts = { scope = decl.persist and "persistent" or "scenario", runId = run.runId }

    if row.spawn then
        -- Put it in the world, not in a hand: `spawn = { angle = 133.5, dist = 0.708, z = -1.0 }`
        -- is the log on the ground next to the fire, waiting to be picked up by a later attach row.
        -- The model comes from the declaration — `model` in the new shape, else a legacy `propset`.
        local spec = type(row.spawn) == "table" and row.spawn or {}
        local ref = spec.propset or decl.propset
        if not ref and decl.model then ref = { objectHash = declModel(decl), fadeIn = row.fadeIn } end
        Core.entity.spawnProp(row.prop, ref, spec, opts)
    elseif row.discard then
        Core.entity.discardProp(row.prop)
        return   -- nothing left to express on
    elseif row.detach then
        Core.entity.detachProp(row.prop, type(row.detach) == "table" and row.detach or {})
    elseif row.attach then
        local target = Core.entity.target(decl.actor, run.ped)
        local a = row.attach
        -- INLINE placement (the new shape): a table with bone/offset/rotation and no `from`. The
        -- model is the declaration's (fixed), the placement is the row's — no propset in sight. A
        -- bone/grip change mid-life is just another attach row with a different placement.
        if type(a) == "table" and a.from == nil then
            Core.entity.attachProp(row.prop, {
                objectHash = declModel(decl),
                bone       = a.bone,
                position   = a.position,
                rotation   = a.rotation,
                fadeIn     = row.fadeIn, -- applies only when this attach creates the prop
            }, target, opts)
        else
            -- LEGACY: a propset ref ("Banjo.SitHoldFemale"), `true` for the declared default, or a
            -- BINDING naming a variant of the declared propset — one stew scenario serving six stews
            -- (`attach = { from = "args.propset", default = "Stew" }` -> "Bowl.Cobbler").
            local ref = a
            if type(ref) == "table" then
                local variant = resolve(ref, run)
                ref = variant and (decl.propset .. "." .. tostring(variant)) or decl.propset
            elseif ref == true then
                ref = decl.propset
            end
            Core.entity.attachProp(row.prop, ref, target, opts)
        end
    elseif row.anim then
        Core.entity.animProp(row.prop, row.dict, row.anim, row)
    end

    express()
end

-- Preview reconstruction. A previewed state that isn't `enter` INHERITS the props its skipped
-- predecessors would have left on the ped — the lantern `enter` lit, the bowl the idle produced.
-- `states` is that ordered predecessor list (enter, then idle); replay their prop rows so the
-- surviving props are already attached before the target's own timeline runs. Notes:
--   * `anim` rows are skipped — they animate a prop, they don't establish one, and firing a prop
--     anim with no matching ped anim underneath just looks wrong.
--   * fade-in is suppressed — an inherited prop was lit a state ago; it should simply BE there, not
--     be seen to materialise at preview start.
--   * we REPLAY rather than fold: a spawn later discarded within the same predecessor nets out to
--     "gone" for free, exactly as it would have in game.
Timeline.establishProps = function(run, states)
    if not states then return end
    local names = {}
    for _, st in ipairs(states) do names[#names + 1] = st.id end
    log.debug("anims: preview establishing carried props from", table.concat(names, ", "))
    for _, st in ipairs(states) do
        for _, row in ipairs(st.propRows or {}) do
            if row.anim == nil then
                log.spam("anims: establish", st.id, "prop", row.prop, "action",
                    row.spawn and "spawn" or row.attach and "attach"
                    or row.detach and "detach" or row.discard and "discard" or "?")
                if row.fadeIn ~= nil then
                    local copy = {}
                    for k, v in pairs(row) do copy[k] = v end
                    copy.fadeIn = nil
                    runPropRow(run, copy)
                else
                    runPropRow(run, row)
                end
            end
        end
    end
end

-- ===================== the events track: `lookup` =====================
--
-- PHASE TWO of the two-phase target check. The condition already gated the menu ("a trough is
-- somewhere near you") — but that was true when the menu OPENED, and the player has since walked
-- three metres and picked an option. This row resolves the ACTUAL target, at fire time, and it is
-- the authoritative one. A single pre-enter resolve would be gating on stale information.
--
--     events = {
--         { at = 0,    lookup = "waterTrough", into = "trough", onFail = "abort" },
--         { at = 3000, lookup = "waterTrough",                  onFail = "exit"  },   -- re-verify
--         { at = 4000, run = fillTrough },                                            -- consequence
--     },
--
-- `into` binds the resolved instance onto the run's ctx, where a later `run` row reads it
-- (`ctx.trough.entity`). A lookup with no `into` is a pure re-verification: it just has to succeed.
--
-- `onFail` is an AUTHORING choice, not an engine policy — anti-exploit versus forgiving differs per
-- scenario, and the engine has no business deciding which a trough is:
--
--   abort  nothing played, bail clean (the t=0 case: you never started)
--   exit   run the exit timeline (you're mid-animation; put the bucket down)
--   idle   go back to the idle — well-defined, there's exactly one
--   skip   carry on regardless
--
-- This is what replaces `onStart` acquiring a world target and bailing on nil, and the nine
-- hand-written `if info.exit then return info end` guards in ranchTools.lua. A cancelled row is
-- UNREACHABLE (its driver thread is gone), not guarded.
local function runLookupRow(run, row)
    local kind = row.kind or "interact"
    local hit  = da_interact.lookup(kind, row.lookup, row.radius)

    if hit then
        if row.into then run.ctx[row.into] = hit end
        return true
    end

    local onFail = row.onFail or "abort"
    log.debug(("anims: lookup '%s %s' found nothing -> %s"):format(kind, tostring(row.lookup), onFail))

    if onFail == "skip" then return true end
    if onFail == "exit" then
        run.ctx:exit()
    elseif onFail == "idle" then
        run.ctx:go(run.scenario.idleId)
    else
        run.ctx:abort()
    end
    return false
end

-- ===================== await = "auto" =====================
--
-- `await` is not a delay. When it elapses the state ends, and on a one-shot gesture that means the
-- run finishes and `stopLayers` blends every row out — so **`await` is a hard cutoff on the anim**.
--
-- da_xanims' `duration` was not that. It was passed to TaskPlayAnim as the play duration AND used as
-- the queue wait, and a monitor loop re-tasked the anim whenever it stopped playing. Porting those
-- hand-set numbers across as `await` gave them a meaning they never carried, which is why a 600ms
-- wave now blends out halfway through a 2-second animation.
--
-- So don't guess the number: MEASURE it. `await = "auto"` reads the primary row's real length and
-- hands control back slightly BEFORE the natural end, which is the house preference — the blend
-- eases you into player control instead of pinning you in place through the tail of an exit.
--
--   await = "auto"                    length - 250ms (the default trim)
--   await = { auto = true, trim = 0 } the full natural length
--   await = { auto = 0.8 }            80% through — the banjo handoff (issue 12), where the idle's
--                                     loop takes over the settle rather than waiting it out
--
-- `at` is added back on: a row that starts 400ms in doesn't finish until 400ms later than its length.
local AUTO_TRIM = 250
local AUTO_MIN  = 150   -- never advance so early the anim has barely begun

Timeline.isAuto = function(await)
    return await == "auto" or (type(await) == "table" and await.auto ~= nil)
end

-- Returns ms, or nil if the engine couldn't tell us — in which case the caller falls back to the
-- poll, which is slower but always works.
Timeline.resolveAuto = function(state)
    -- A LOOPING row has no natural end — its length is one cycle — so it can't be what `auto`
    -- measures. Prefer the first non-looping row (full-body first, as always); if every row loops,
    -- there's nothing to measure and the caller falls back to the poll.
    local row = primaryRow(state)
    if row and Core.isLoopFlag(row.flag) then
        row = nil
        for _, r in ipairs(state.anims) do
            if not Core.isLoopFlag(r.flag) then row = r break end
        end
    end
    if not row then return nil end

    local len = Timeline.animLength(row.dict, row.anim)
    if not len then return nil end

    local spec  = state.await
    local trim  = AUTO_TRIM
    local scale = nil

    if type(spec) == "table" then
        if type(spec.auto) == "number" then scale = spec.auto end
        if spec.scale then scale = spec.scale end
        if spec.trim  then trim  = spec.trim end
    end

    local ms = scale and (len * scale) or (len - trim)
    return math.max(math.floor((row.at or 0) + ms), AUTO_MIN)
end

-- ===================== the driver =====================

-- Rows in offset order, one thread, one activation. `onDone` fires when the state's `await`
-- elapses — NOT when the last row does, because a fire-and-forget row outlives the state.
Timeline.play = function(run, state, onDone)
    local activationId = run.activationId

    -- The activation is the unit of validity. Every check below is against this id, so a stale
    -- thread from a finished state can't touch the next one.
    local function stale() return run.activationId ~= activationId end

    -- Build one ordered row list across the three tracks.
    local rows = {}
    for _, r in ipairs(state.anims)    do rows[#rows + 1] = { at = r.at, kind = "anim",  row = r } end
    for _, r in ipairs(state.propRows) do rows[#rows + 1] = { at = r.at, kind = "prop",  row = r } end
    for _, r in ipairs(state.events)   do rows[#rows + 1] = { at = r.at or 0, kind = "event", row = r } end
    table.sort(rows, function(a, b) return a.at < b.at end)

    run.pending = rows
    local startedAt = GetGameTimer()

    -- PRELOAD every dict this state will need, now, on its own thread. A row loads its dict at fire
    -- time, and if the dict is cold that load happens INSIDE the row's slot — the anim starts late
    -- by however long the stream took, which is a gap the timeline never asked for. A song crosses
    -- dicts mid-timeline (the 120bpm intro, then the 80bpm body), so this is not hypothetical.
    -- `loadDict` at fire time stays as the safety net.
    Citizen.CreateThread(function()
        local seen = {}
        for _, r in ipairs(state.anims) do
            if r.dict and not seen[r.dict] then
                seen[r.dict] = true
                RequestAnimDict(r.dict)
                holdDict(r.dict)   -- the run holds it until cleanup; see holdDict
            end
        end
    end)

    -- The LOOP REGION (`loop = { from = <ms> }`). A timeline is finite; an endless instrument style
    -- is not — upstream spelled "play forever" by pointing the last anim's `next` back at row 2,
    -- skipping the intro. That's a loop marker on a timeline, so it's one field, not a queue
    -- primitive: after the cycle (the state's `await`) elapses, the driver rewinds to `from` and
    -- replays every row at or after it. A looping state never advances the queue — it parks like an
    -- idle until the player picks something else, and the menu still resolves to the destination
    -- idle (Queue.destination follows `next`), so there's always a way out.
    local loop     = state.loop
    local loopFrom = loop and (loop.from or 0) or nil
    local cycle    = loop and state.await or nil

    local firstOfCycle = 1
    if loop then
        for i, entry in ipairs(rows) do
            if entry.at >= loopFrom then firstOfCycle = i break end
        end
    end

    local function fire(i, entry, epoch)
        local waitFor = (epoch + entry.at) - GetGameTimer()
        if waitFor > 0 then Citizen.Wait(waitFor) end
        if stale() then return false end   -- cancelled: the pending rows are simply unreachable

        local row = entry.row
        -- A row can carry its own `when` — which is how IsPedMale leaves the hook bodies
        -- (`{ prop = "banjo", attach = "Banjo.SitHoldFemale", when = { isMale = false } }`).
        -- pcall'd per row: one bad row must not kill the driver and silently strand every row
        -- behind it. The error is stashed where da_test can read it, because a client-side Lua
        -- error is invisible from the server console.
        local ok, e = pcall(function()
            if row.when ~= nil and not Core.condition.check(row.when) then return end
            if entry.kind == "anim" then
                playAnimRow(run, row)
            elseif entry.kind == "prop" then
                runPropRow(run, row)
            elseif entry.kind == "event" then
                if row.lookup then
                    if not runLookupRow(run, row) then return end
                end
                if row.run then row.run(run.ctx) end
            end
        end)
        if not ok then
            _ENV.__anims_lastError = ("%s row %d (%s): %s")
                :format(entry.kind, i, tostring(row.anim or row.prop or "event"), tostring(e))
            log.error("anims: " .. _ENV.__anims_lastError)
        end
        run.fired = i
        return true
    end

    Citizen.CreateThread(function()
        local epoch = startedAt
        local first = 1

        while true do
            for i = first, #rows do
                if not fire(i, rows[i], epoch) then return end
            end
            if not loop then return end

            -- Play out the tail of the cycle, then rewind. The new epoch is shifted so that the row
            -- sitting AT `from` fires the instant the old cycle ends — no seam.
            local tail = (epoch + cycle) - GetGameTimer()
            if tail > 0 then Citizen.Wait(tail) end
            if stale() then return end

            epoch = epoch + (cycle - loopFrom)
            first = firstOfCycle
            run.loops = (run.loops or 0) + 1
        end
    end)

    -- The queue blocks on `await`, independently of the rows — that's the whole point of splitting
    -- hold from await.
    Citizen.CreateThread(function()
        local await = state.await

        -- A looping state's `await` is its CYCLE, not its end: it never advances on its own.
        if loop then return end

        -- "auto": resolve against the anim's measured length. Falls back to the poll below if the
        -- engine can't tell us — a bad anim name shouldn't hang the state forever.
        if Timeline.isAuto(await) then
            await = Timeline.resolveAuto(state)
            if not await then
                log.warn(("anims: state '%s' asked for await = auto, but the anim's length is " ..
                    "unknown — falling back to polling"):format(state.id))
            end
        end

        if await == false then
            -- advance immediately; the rows keep playing behind us
        elseif type(await) == "number" then
            local elapsed = GetGameTimer() - startedAt
            if await > elapsed then Citizen.Wait(await - elapsed) end
        else
            -- Default: block until the state's LAST row finishes (pollRow — not the primary row, and
            -- not config order). Poll IsEntityPlayingAnim, with a settle window first: the anim isn't
            -- reported as playing the instant it's tasked, so polling immediately would read "already
            -- finished" and fall straight through.
            --
            -- Waiting for `watch.at` before polling is also what guarantees every earlier row has
            -- fired — the state can't be declared over with rows still on the clock.
            local watch = pollRow(state)

            if watch then
                Citizen.Wait((watch.at or 0) + 100)
                local ped = Core.entity.target(watch.actor, run.ped)
                local cutoff = GetGameTimer() + 30000   -- a looping row would otherwise block forever
                while not stale()
                    and DoesEntityExist(ped)
                    and IsEntityPlayingAnim(ped, watch.dict, watch.anim, 3)
                    and GetGameTimer() < cutoff do
                    -- 5ms, not 50. This poll runs out the clock on an anim with no `await`, and
                    -- whatever it overshoots by is DEAD AIR: the anim has already ended, and the
                    -- next state's first row hasn't been tasked yet. At 50ms that's up to three
                    -- frames of the ped standing there between every fidget and the idle it
                    -- returns to. da_xanims polled at 5.
                    Citizen.Wait(5)
                end
            end
        end

        if stale() then return end
        if onDone then onDone() end
    end)
end
