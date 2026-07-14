-- The public API, in two forms.
--
-- IN-PROCESS (this runtime): overwrite the facade's forwarding stub with direct calls. Scenario
-- configs live inside da_anims and carry real hook functions — those cannot cross an export hop, so
-- `da_anims.scenario(...)` must be a plain Lua call. This file loads after anims_cl.lua, so it wins.
--
-- EXPORTED (every other resource): the same surface, minus registration. `args` is plain data only.
local Core = AnimsCore

local Anims = {}

-- Registration — in-process only, by necessity (hooks are functions).
Anims.scenario   = function(id, cfg) return da_anims_scenario(id, cfg) end
Anims.conditions = function(defs) return Core.condition.add(defs) end

-- Where tags hang in the menu (src/data/tag_cl.lua). A plugin adds its own folder the same way.
Anims.tags = function(defs)
    for tag, cfg in pairs(defs) do
        if Core.tags[tag] then
            log.error("anims: tag '" .. tag .. "' is already declared")
        else
            Core.tags[tag] = cfg
        end
    end
end

-- A one-shot gesture: one anim, one state, no idle and no exit — it runs and it ends. Two thirds
-- of the base library is this shape (every wave, nod, salute and hand signal), so it gets a
-- constructor rather than forty hand-spelled `states = { enter = { role = "enter", ... } }` blocks.
--
-- It builds a config and registers it. The registered scenario holds no function — which is what
-- the tier-1 "no Lua functions" gate is actually about.
--
--   da_anims.gesture("wave_left", "Wave Left", { wave = "q" },
--                    { dict = ARTHUR, anim = "greet_happy_l_001", await = 800,
--                      taskFilter = "headneckandleftarm_filter" })
--
-- `when` defaults to `{ onMount = allow }`: a gesture is an upper-body layer, so the saddle is no
-- reason to hide it. Pass `when = {}` for one that really is on-foot-only.
Anims.gesture = function(id, name, tags, cfg)
    local menu = {}
    for tag, key in pairs(tags) do menu[tag] = { key = key } end

    return da_anims_scenario(id, {
        name = name,
        menu = menu,
        when = cfg.when or { onMount = da_condition.allow },
        dict = cfg.dict,
        states = {
            enter = {
                role  = "enter",
                await = cfg.await,
                anims = { {
                    anim       = cfg.anim,
                    flag       = cfg.flag or Flag.MoveHigh,
                    blendIn    = cfg.blendIn or 1.0,
                    blendOut   = cfg.blendOut,
                    taskFilter = cfg.taskFilter,
                } },
            },
        },
    })
end

-- Playback.
Anims.play        = function(scenarioId, stateId, args) return Core.queue.play(scenarioId, stateId, args) end
Anims.exit        = function() return Core.queue.exit() end
Anims.cancel      = function() return Core.queue.cancel("interrupted") end
-- `cancel` is still a graceful stop and needs a run to cancel. `forceStop` needs nothing: it clears
-- the ped's tasks whatever the bookkeeping says. Exposed because "get me out of this" is something
-- another resource may need to do too (a death handler, a teleport, an admin tool).
Anims.forceStop   = function() return Core.run.forceStop() end
Anims.releaseProp = function(name) return Core.entity.discardProp(name) end

-- How far along a prop's expression is (0..1) — "how much of this apple is gone". The timeline
-- accumulates it a bite at a time; the only thing that has to READ it is the decision to stop eating,
-- which is a genuine decision and so is a hook.
Anims.propExpression = function(name) return Core.entity.propExpression(name) end

-- The run, for the debug dump. Plain data — it crosses an export boundary.
Anims.state = function()
    local run = Core.run.current
    if not run then return nil end

    local layers = {}
    for _, l in ipairs(run.layers) do
        layers[#layers + 1] = {
            dict = l.dict, anim = l.anim, actor = l.actor,
            startedAt = l.startedAt,
            -- What's REALLY on the ped, versus what we think is.
            playing = Core.timeline.layerIsPlaying(l),
        }
    end

    local entities = {}
    for name, p in pairs(Core.entity.propList()) do
        entities[#entities + 1] = {
            kind = "prop", name = name, entity = p.entity, scope = p.scope,
            bone = p.bone, attached = p.attachedTo ~= nil, runId = p.runId,
            model = p.propset and p.propset.objectHash,
        }
    end
    for name, a in pairs(Core.entity.actorList()) do
        entities[#entities + 1] = {
            kind = "actor", name = name, entity = a.entity, scope = a.scope,
            model = a.model, runId = a.runId,
        }
    end

    return {
        runId        = run.runId,
        scenario     = run.scenario.id,
        state        = run.state and run.state.id,
        role         = run.state and run.state.role,
        activationId = run.activationId,
        elapsed      = GetGameTimer() - run.startedAt,
        stateElapsed = run.stateStarted and (GetGameTimer() - run.stateStarted) or 0,
        firedRows    = run.fired,
        pendingRows  = math.max(#(run.pending or {}) - (run.fired or 0), 0),
        -- How many times a `loop` state has rewound to its loop mark. 0 for everything else.
        loops        = run.loops or 0,
        guard        = run.guardArmed,
        layers       = layers,
        entities     = entities,
    }
end

-- Registered scenarios, for `/anims list` and for da_test. Plain data.
Anims.list = function()
    local out = {}
    for _, id in ipairs(Core.list()) do
        local s = Core.get(id)
        local states = {}
        for stateId, st in pairs(s.states) do states[stateId] = st.role end
        out[#out + 1] = {
            id = id, name = s.name,
            -- Where the scenario hangs in the tag tree, and on which key. A test has to be able to
            -- see this: two scenarios visible to the same ped cannot hold the same key, and that is
            -- a property of the PAIR, not of either one.
            menu = s.menu,
            available = (not s.when) or Core.condition.check(s.when),
            -- The GATE, not the config's `when`: the default-deny list with the scenario's own keys
            -- laid over it. What the menu and `play` actually ask, so a test can assert on it.
            when   = s.when,
            states = states,
            idleId = s.idleId,
            props  = s.props,
        }
    end
    return out
end

-- Test-only escape hatch: read a global the _test_ scenarios' hooks set, so da_test can observe
-- whether a stale hook actually fired and whether its ctx still considered itself valid.
-- Wrapped in a table because a bare nil marshals across an export as NO VALUE, which a caller
-- can't tell apart from "the export isn't there".
Anims.probe = function(name) return { v = _ENV[name] } end
Anims.probeClear = function(name) _ENV[name] = nil end

-- What the REGISTRY thinks a state's timeline is, after normalization. Separates "the rows were
-- dropped at registration" from "the rows failed at play time".
Anims.rows = function(scenarioId, stateId)
    local s = Core.get(scenarioId)
    if not s then return nil end
    local st = s.states[stateId]
    if not st then return nil end

    local anims = {}
    for _, r in ipairs(st.anims) do
        anims[#anims + 1] = { at = r.at, dict = r.dict, anim = r.anim, flag = r.flag, hold = r.hold }
    end
    -- The prop rows as DATA, so a test can assert on how a prop leaves the hand — a throw and a
    -- silent delete are one keystroke apart in a config and look nothing alike in game.
    local props = {}
    for _, r in ipairs(st.propRows) do
        props[#props + 1] = {
            at = r.at, prop = r.prop, attach = r.attach, discard = r.discard,
            expression = r.expression, anim = r.anim, loop = r.loop,
            spawn = r.spawn ~= nil,
            detach = r.detach and {
                velocity = r.detach.velocity, distance = r.detach.distance,
                angle = r.detach.angle, settle = r.detach.settle, discard = r.detach.discard,
            } or nil,
        }
    end
    return {
        anims  = anims,
        props  = props,
        nAnims = #st.anims,
        nProps = #st.propRows,
        nEvents = #st.events,
        await  = st.await,
        role   = st.role,
        loop   = st.loop,
        hasOnEnd = st.onEnd ~= nil,
        -- Plain data (fidget/scenario/folder + key + label), so a test can assert on the menu a
        -- state offers without having to own the item its scenario is gated on.
        menu   = st.menu,
    }
end

exports("animsRows", function(s, st) return Anims.rows(s, st) end)

exports("animsMenuTree",   function()
    -- pcall'd: a client-side error inside the build is invisible from the server console, and the
    -- bare export failure ("nil") says nothing about what actually broke.
    local ok, res = pcall(function() return Core.menu.tree() end)
    if not ok then
        log.error("anims: menu build failed: " .. tostring(res))
        return { error = tostring(res) }
    end
    return res
end)
exports("animsMenuHide",   function(id, on) Core.menu.hide(id, on) end)
exports("animsMenuHideTag", function(tag, on) Core.menu.hideTag(tag, on) end)
exports("animsMenuRekey",  function(id, key) Core.menu.rekey(id, key) end)
exports("animsMenuReset",  function() Core.menu.resetPrefs() end)

-- The whole condition batch, computed fresh. If a keyword calls a native that doesn't exist, it
-- shows up here as nil instead of quietly poisoning every `when` in the resource.
exports("animsConditions", function()
    local ok, res = pcall(function()
        Core.condition.evict()
        return Core.condition.fetch()
    end)
    if not ok then return { __error = tostring(res) } end
    return res
end)

-- How often the condition batch actually recomputed, and what it cost — the numbers PRD open
-- question 1 (`ctime = 250`) has to be settled against.
exports("animsCondStats",      function() return Core.condStats() end)
exports("animsCondStatsReset", function() return Core.condStatsReset() end)

exports("animsList",       function() return Anims.list() end)
exports("animsProbe",      function(n) return Anims.probe(n) end)
exports("animsProbeClear", function(n) return Anims.probeClear(n) end)

exports("animsPlay",        function(s, st, args) return Anims.play(s, st, args) end)
exports("animsExit",        function() return Anims.exit() end)
exports("animsCancel",      function() return Anims.cancel() end)
exports("animsForceStop",   function() return Anims.forceStop() end)
exports("animsState",       function() return Anims.state() end)
exports("animsReleaseProp", function(name) return Anims.releaseProp(name) end)
exports("animsPropExpression", function(name) return Anims.propExpression(name) end)

_ENV.da_anims = Anims
